use axum::{
    extract::{Path, State},
    http::StatusCode,
    Json,
};
use serde_json::{json, Value};

use crate::models::{Address, CreateAddressRequest};
use crate::state::AppState;

async fn fetch_addresses(state: &AppState) -> Result<Vec<Address>, sqlx::Error> {
    let rows: Vec<(String, String, String, String, String, String, i64)> = sqlx::query_as(
        "SELECT id, name, phone, line, city, pincode, is_default FROM addresses ORDER BY is_default DESC, rowid ASC",
    )
    .fetch_all(&state.pool)
    .await?;

    Ok(rows
        .into_iter()
        .map(|(id, name, phone, line, city, pincode, is_def)| Address {
            id,
            name,
            phone,
            line,
            city,
            pincode,
            is_default: is_def != 0,
        })
        .collect())
}

pub async fn list_addresses(
    State(state): State<AppState>,
) -> Result<Json<Vec<Address>>, (StatusCode, Json<Value>)> {
    fetch_addresses(&state).await.map(Json).map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to load addresses" })),
        )
    })
}

pub async fn create_address(
    State(state): State<AppState>,
    Json(payload): Json<CreateAddressRequest>,
) -> Result<(StatusCode, Json<Address>), (StatusCode, Json<Value>)> {
    if payload.name.trim().is_empty() || payload.line.trim().is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Name and address line are required" })),
        ));
    }

    let (count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM addresses")
        .fetch_one(&state.pool)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;

    let is_default = payload.is_default || count == 0;
    if is_default {
        let _ = sqlx::query("UPDATE addresses SET is_default = 0")
            .execute(&state.pool)
            .await;
    }

    let now = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_millis())
        .unwrap_or(0);
    let id = format!("addr-{now}");

    let address = Address {
        id: id.clone(),
        name: payload.name.trim().to_string(),
        phone: payload.phone.trim().to_string(),
        line: payload.line.trim().to_string(),
        city: payload.city.trim().to_string(),
        pincode: payload.pincode.trim().to_string(),
        is_default,
    };

    sqlx::query(
        "INSERT INTO addresses (id, name, phone, line, city, pincode, is_default)
         VALUES (?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&address.id)
    .bind(&address.name)
    .bind(&address.phone)
    .bind(&address.line)
    .bind(&address.city)
    .bind(&address.pincode)
    .bind(if address.is_default { 1_i64 } else { 0_i64 })
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to save address" })),
        )
    })?;

    Ok((StatusCode::CREATED, Json(address)))
}

pub async fn set_default(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<Vec<Address>>, (StatusCode, Json<Value>)> {
    let exists: Option<(String,)> = sqlx::query_as("SELECT id FROM addresses WHERE id = ?")
        .bind(&id)
        .fetch_optional(&state.pool)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;

    if exists.is_none() {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Address not found" })),
        ));
    }

    let _ = sqlx::query("UPDATE addresses SET is_default = 0")
        .execute(&state.pool)
        .await;
    let _ = sqlx::query("UPDATE addresses SET is_default = 1 WHERE id = ?")
        .bind(&id)
        .execute(&state.pool)
        .await;

    list_addresses(State(state)).await
}

pub async fn delete_address(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<StatusCode, (StatusCode, Json<Value>)> {
    let result = sqlx::query("DELETE FROM addresses WHERE id = ?")
        .bind(&id)
        .execute(&state.pool)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;

    if result.rows_affected() == 0 {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Address not found" })),
        ));
    }

    let (default_count,): (i64,) =
        sqlx::query_as("SELECT COUNT(*) FROM addresses WHERE is_default = 1")
            .fetch_one(&state.pool)
            .await
            .unwrap_or((1,));
    if default_count == 0 {
        let _ = sqlx::query(
            "UPDATE addresses SET is_default = 1 WHERE rowid = (SELECT MIN(rowid) FROM addresses)",
        )
        .execute(&state.pool)
        .await;
    }

    Ok(StatusCode::NO_CONTENT)
}

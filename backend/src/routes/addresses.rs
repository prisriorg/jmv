use axum::{
    extract::{Path, State},
    http::{HeaderMap, StatusCode},
    Json,
};
use serde_json::{json, Value};

use crate::models::{Address, CreateAddressRequest};
use crate::routes::auth::{random_token, require_user};
use crate::state::AppState;

async fn fetch_user_addresses(state: &AppState, user_id: &str) -> Result<Vec<Address>, sqlx::Error> {
    let rows: Vec<(String, String, String, String, String, String, i64)> = sqlx::query_as(
        "SELECT id, name, phone, line, city, pincode, is_default
         FROM addresses WHERE user_id = ? ORDER BY is_default DESC, rowid ASC",
    )
    .bind(user_id)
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
    headers: HeaderMap,
) -> Result<Json<Vec<Address>>, (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;
    fetch_user_addresses(&state, &user_id)
        .await
        .map(Json)
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to load addresses" })),
            )
        })
}

pub async fn create_address(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<CreateAddressRequest>,
) -> Result<(StatusCode, Json<Address>), (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;

    let name = payload.name.trim();
    let phone = payload.phone.trim();
    let line = payload.line.trim();
    let city = payload.city.trim();
    let pincode = payload.pincode.trim();

    if name.is_empty() || line.is_empty() || city.is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Name, address line, and city are required" })),
        ));
    }
    if phone.len() != 10 || !phone.chars().all(|c| c.is_ascii_digit()) {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter a valid 10-digit phone number" })),
        ));
    }
    if pincode.len() != 6 || !pincode.chars().all(|c| c.is_ascii_digit()) {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter a valid 6-digit pincode" })),
        ));
    }

    let (count,): (i64,) =
        sqlx::query_as("SELECT COUNT(*) FROM addresses WHERE user_id = ?")
            .bind(&user_id)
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
        sqlx::query("UPDATE addresses SET is_default = 0 WHERE user_id = ?")
            .bind(&user_id)
            .execute(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Database error" })),
                )
            })?;
    }

    let id = random_token("addr");
    let address = Address {
        id: id.clone(),
        name: name.to_string(),
        phone: phone.to_string(),
        line: line.to_string(),
        city: city.to_string(),
        pincode: pincode.to_string(),
        is_default,
    };

    sqlx::query(
        "INSERT INTO addresses (id, user_id, name, phone, line, city, pincode, is_default)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&address.id)
    .bind(&user_id)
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
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<Json<Vec<Address>>, (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;

    let exists: Option<(String,)> =
        sqlx::query_as("SELECT id FROM addresses WHERE id = ? AND user_id = ?")
            .bind(&id)
            .bind(&user_id)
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

    sqlx::query("UPDATE addresses SET is_default = 0 WHERE user_id = ?")
        .bind(&user_id)
        .execute(&state.pool)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;
    sqlx::query("UPDATE addresses SET is_default = 1 WHERE id = ? AND user_id = ?")
        .bind(&id)
        .bind(&user_id)
        .execute(&state.pool)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;

    fetch_user_addresses(&state, &user_id)
        .await
        .map(Json)
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })
}

pub async fn delete_address(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<StatusCode, (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;

    let result = sqlx::query("DELETE FROM addresses WHERE id = ? AND user_id = ?")
        .bind(&id)
        .bind(&user_id)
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
        sqlx::query_as("SELECT COUNT(*) FROM addresses WHERE user_id = ? AND is_default = 1")
            .bind(&user_id)
            .fetch_one(&state.pool)
            .await
            .unwrap_or((1,));
    if default_count == 0 {
        let _ = sqlx::query(
            "UPDATE addresses SET is_default = 1
             WHERE rowid = (SELECT MIN(rowid) FROM addresses WHERE user_id = ?)",
        )
        .bind(&user_id)
        .execute(&state.pool)
        .await;
    }

    Ok(StatusCode::NO_CONTENT)
}

use axum::{
    extract::State,
    http::{HeaderMap, StatusCode},
    Json,
};
use serde_json::{json, Value};
use sqlx::{Sqlite, Transaction};

use crate::models::StoreSettingsDto;
use crate::routes::admin::require_admin;
use crate::state::AppState;

impl Default for StoreSettingsDto {
    fn default() -> Self {
        Self {
            delivery_type: "fixed".to_string(),
            delivery_value: 79,
            free_delivery_above: 999,
            gst_enabled: false,
            gst_type: "percent".to_string(),
            gst_value: 5,
        }
    }
}

pub fn compute_charges(
    subtotal: u32,
    discount: u32,
    settings: &StoreSettingsDto,
) -> (u32, u32) {
    let taxable = subtotal.saturating_sub(discount);

    let delivery_fee = if subtotal == 0
        || (settings.free_delivery_above > 0 && subtotal >= settings.free_delivery_above)
    {
        0
    } else if settings.delivery_type == "percent" {
        ((subtotal as u64 * settings.delivery_value as u64 + 50) / 100) as u32
    } else {
        settings.delivery_value
    };

    let gst_amount = if !settings.gst_enabled || taxable == 0 {
        0
    } else if settings.gst_type == "percent" {
        ((taxable as u64 * settings.gst_value as u64 + 50) / 100) as u32
    } else {
        settings.gst_value
    };

    (delivery_fee, gst_amount)
}

pub async fn load_settings_tx(
    tx: &mut Transaction<'_, Sqlite>,
) -> Result<StoreSettingsDto, sqlx::Error> {
    let row: Option<(String, i64, i64, i64, String, i64)> = sqlx::query_as(
        "SELECT delivery_type, delivery_value, free_delivery_above, gst_enabled, gst_type, gst_value
         FROM store_settings WHERE id = 1",
    )
    .fetch_optional(&mut **tx)
    .await?;

    Ok(match row {
        Some((delivery_type, delivery_value, free_delivery_above, gst_enabled, gst_type, gst_value)) => {
            StoreSettingsDto {
                delivery_type,
                delivery_value: delivery_value.max(0) as u32,
                free_delivery_above: free_delivery_above.max(0) as u32,
                gst_enabled: gst_enabled != 0,
                gst_type,
                gst_value: gst_value.max(0) as u32,
            }
        }
        None => StoreSettingsDto::default(),
    })
}

pub async fn get_settings(
    State(state): State<AppState>,
) -> Result<Json<StoreSettingsDto>, (StatusCode, Json<Value>)> {
    let row: Option<(String, i64, i64, i64, String, i64)> = sqlx::query_as(
        "SELECT delivery_type, delivery_value, free_delivery_above, gst_enabled, gst_type, gst_value
         FROM store_settings WHERE id = 1",
    )
    .fetch_optional(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to load settings" })),
        )
    })?;

    Ok(Json(match row {
        Some((delivery_type, delivery_value, free_delivery_above, gst_enabled, gst_type, gst_value)) => {
            StoreSettingsDto {
                delivery_type,
                delivery_value: delivery_value.max(0) as u32,
                free_delivery_above: free_delivery_above.max(0) as u32,
                gst_enabled: gst_enabled != 0,
                gst_type,
                gst_value: gst_value.max(0) as u32,
            }
        }
        None => StoreSettingsDto::default(),
    }))
}

pub async fn update_settings(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<StoreSettingsDto>,
) -> Result<Json<StoreSettingsDto>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;

    let d_type = payload.delivery_type.trim().to_ascii_lowercase();
    let g_type = payload.gst_type.trim().to_ascii_lowercase();
    if d_type != "fixed" && d_type != "percent" {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Delivery type must be 'fixed' or 'percent'" })),
        ));
    }
    if g_type != "fixed" && g_type != "percent" {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "GST type must be 'fixed' or 'percent'" })),
        ));
    }
    if d_type == "percent" && payload.delivery_value > 100 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Delivery percentage must be between 0 and 100" })),
        ));
    }
    if g_type == "percent" && payload.gst_value > 100 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "GST percentage must be between 0 and 100" })),
        ));
    }

    sqlx::query(
        "INSERT INTO store_settings (id, delivery_type, delivery_value, free_delivery_above, gst_enabled, gst_type, gst_value)
         VALUES (1, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET
           delivery_type = excluded.delivery_type,
           delivery_value = excluded.delivery_value,
           free_delivery_above = excluded.free_delivery_above,
           gst_enabled = excluded.gst_enabled,
           gst_type = excluded.gst_type,
           gst_value = excluded.gst_value",
    )
    .bind(&d_type)
    .bind(payload.delivery_value as i64)
    .bind(payload.free_delivery_above as i64)
    .bind(if payload.gst_enabled { 1_i64 } else { 0_i64 })
    .bind(&g_type)
    .bind(payload.gst_value as i64)
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to save settings" })),
        )
    })?;

    Ok(Json(StoreSettingsDto {
        delivery_type: d_type,
        delivery_value: payload.delivery_value,
        free_delivery_above: payload.free_delivery_above,
        gst_enabled: payload.gst_enabled,
        gst_type: g_type,
        gst_value: payload.gst_value,
    }))
}

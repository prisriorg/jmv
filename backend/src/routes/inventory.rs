use axum::{
    extract::{Path, State},
    http::{HeaderMap, StatusCode},
    Json,
};
use chrono::Utc;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};

use crate::routes::admin::require_admin;
use crate::state::AppState;

#[derive(Debug, Deserialize)]
pub struct AdjustStockRequest {
    pub delta: i64,
    #[serde(default)]
    pub reason: Option<String>,
    #[serde(default)]
    pub note: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct UpdateInventorySettingsRequest {
    #[serde(default)]
    pub sku: Option<String>,
    #[serde(default)]
    pub low_stock_threshold: Option<i64>,
    #[serde(default)]
    pub stock: Option<i64>,
    #[serde(default)]
    pub note: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct InventoryLogDto {
    pub id: i64,
    pub product_id: String,
    pub product_name: String,
    pub change_qty: i64,
    pub previous_stock: i64,
    pub new_stock: i64,
    pub reason: String,
    pub note: String,
    pub created_at: String,
}

/// Logs a stock change and triggers a low-stock alert when crossing threshold.
pub async fn record_stock_change(
    state: &AppState,
    product_id: &str,
    delta: i64,
    reason: &str,
    note: &str,
) -> Result<(i64, i64), sqlx::Error> {
    let row: Option<(String, i64, i64)> =
        sqlx::query_as("SELECT name, stock, low_stock_threshold FROM products WHERE id = ?")
            .bind(product_id)
            .fetch_optional(&state.pool)
            .await?;

    let Some((name, prev, threshold)) = row else {
        return Ok((0, 0));
    };

    let next = (prev + delta).max(0);
    let actual_delta = next - prev;

    sqlx::query("UPDATE products SET stock = ? WHERE id = ?")
        .bind(next)
        .bind(product_id)
        .execute(&state.pool)
        .await?;

    let now_label = Utc::now().format("%d %b, %H:%M UTC").to_string();
    sqlx::query(
        "INSERT INTO inventory_logs (product_id, product_name, change_qty, previous_stock, new_stock, reason, note, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(product_id)
    .bind(&name)
    .bind(actual_delta)
    .bind(prev)
    .bind(next)
    .bind(reason)
    .bind(note)
    .bind(&now_label)
    .execute(&state.pool)
    .await?;

    if prev > threshold && next <= threshold {
        let ts = Utc::now().timestamp_millis();
        let _ = sqlx::query(
            "INSERT INTO notifications (id, title, body, time, is_read)
             VALUES (?, ?, ?, 'Just now', 0)",
        )
        .bind(format!("n-low-{product_id}-{ts}"))
        .bind(if next == 0 {
            format!("Out of Stock: {name}")
        } else {
            format!("Low Stock Alert: {name}")
        })
        .bind(format!("Remaining stock: {next} unit(s)."))
        .execute(&state.pool)
        .await;
    }

    Ok((prev, next))
}

pub async fn summary(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;

    let (total_skus, total_units, inventory_value): (i64, i64, i64) = sqlx::query_as(
        "SELECT COUNT(*), COALESCE(SUM(stock), 0), COALESCE(SUM(stock * price), 0) FROM products",
    )
    .fetch_one(&state.pool)
    .await
    .unwrap_or((0, 0, 0));

    let (low_stock,): (i64,) = sqlx::query_as(
        "SELECT COUNT(*) FROM products WHERE stock > 0 AND stock <= low_stock_threshold",
    )
    .fetch_one(&state.pool)
    .await
    .unwrap_or((0,));

    let (out_of_stock,): (i64,) =
        sqlx::query_as("SELECT COUNT(*) FROM products WHERE stock <= 0")
            .fetch_one(&state.pool)
            .await
            .unwrap_or((0,));

    Ok(Json(json!({
        "total_skus": total_skus,
        "total_units": total_units,
        "inventory_value": inventory_value,
        "low_stock_count": low_stock,
        "out_of_stock_count": out_of_stock
    })))
}

pub async fn adjust_stock(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    Json(payload): Json<AdjustStockRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;

    let reason = payload
        .reason
        .as_deref()
        .filter(|s| !s.trim().is_empty())
        .unwrap_or(if payload.delta >= 0 {
            "Restock"
        } else {
            "Manual Adjustment"
        });
    let note = payload.note.as_deref().unwrap_or("");

    let (prev, next) = record_stock_change(&state, &id, payload.delta, reason, note)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to adjust stock" })),
            )
        })?;

    Ok(Json(json!({
        "id": id,
        "previous_stock": prev,
        "stock": next
    })))
}

pub async fn update_settings(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    Json(payload): Json<UpdateInventorySettingsRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;

    let row: Option<(i64,)> = sqlx::query_as("SELECT stock FROM products WHERE id = ?")
        .bind(&id)
        .fetch_optional(&state.pool)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;
    let Some((current_stock,)) = row else {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Product not found" })),
        ));
    };

    if let Some(sku) = &payload.sku {
        let _ = sqlx::query("UPDATE products SET sku = ? WHERE id = ?")
            .bind(sku.trim())
            .bind(&id)
            .execute(&state.pool)
            .await;
    }
    if let Some(thresh) = payload.low_stock_threshold {
        let _ = sqlx::query("UPDATE products SET low_stock_threshold = ? WHERE id = ?")
            .bind(thresh.max(0))
            .bind(&id)
            .execute(&state.pool)
            .await;
    }
    if let Some(target_stock) = payload.stock {
        let delta = target_stock.max(0) - current_stock;
        if delta != 0 {
            let note = payload.note.as_deref().unwrap_or("Stock count updated");
            let _ = record_stock_change(&state, &id, delta, "Stock Count", note).await;
        }
    }

    Ok(Json(json!({ "id": id, "updated": true })))
}

pub async fn list_logs(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Vec<InventoryLogDto>>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;

    let rows: Vec<(i64, String, String, i64, i64, i64, String, String, String)> = sqlx::query_as(
        "SELECT id, product_id, product_name, change_qty, previous_stock, new_stock, reason, note, created_at
         FROM inventory_logs ORDER BY id DESC LIMIT 50",
    )
    .fetch_all(&state.pool)
    .await
    .unwrap_or_default();

    Ok(Json(
        rows.into_iter()
            .map(
                |(
                    id,
                    product_id,
                    product_name,
                    change_qty,
                    previous_stock,
                    new_stock,
                    reason,
                    note,
                    created_at,
                )| InventoryLogDto {
                    id,
                    product_id,
                    product_name,
                    change_qty,
                    previous_stock,
                    new_stock,
                    reason,
                    note,
                    created_at,
                },
            )
            .collect(),
    ))
}

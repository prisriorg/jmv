use axum::{
    extract::{Path, State},
    http::StatusCode,
    Json,
};
use serde_json::{json, Value};

use crate::models::{CreateOrderRequest, OrderItem, OrderRecord};
use crate::state::AppState;

async fn load_order_items(state: &AppState, order_id: &str) -> Vec<OrderItem> {
    let rows: Vec<(String, String, String, i64, i64, String, String)> = sqlx::query_as(
        "SELECT product_id, name, image, price, qty, size, color
         FROM order_items WHERE order_id = ? ORDER BY id ASC",
    )
    .bind(order_id)
    .fetch_all(&state.pool)
    .await
    .unwrap_or_default();

    rows.into_iter()
        .map(|(product_id, name, image, price, qty, size, color)| OrderItem {
            product_id,
            name,
            image: state.config.resolve_image_url(&image),
            price: price as u32,
            qty: qty as u32,
            size,
            color,
        })
        .collect()
}

pub async fn list_orders(
    State(state): State<AppState>,
) -> Result<Json<Vec<OrderRecord>>, (StatusCode, Json<Value>)> {
    let rows: Vec<(
        String,
        String,
        i64,
        i64,
        i64,
        i64,
        i64,
        String,
        String,
        String,
        i64,
    )> = sqlx::query_as(
        "SELECT id, date_label, item_count, subtotal, discount, delivery_fee, total,
                payment_method, address_summary, status, step_index
         FROM orders ORDER BY rowid DESC",
    )
    .fetch_all(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to load orders" })),
        )
    })?;

    let mut orders = Vec::with_capacity(rows.len());
    for (
        id,
        date_label,
        item_count,
        subtotal,
        discount,
        delivery_fee,
        total,
        payment_method,
        address_summary,
        status,
        step_index,
    ) in rows
    {
        let items = load_order_items(&state, &id).await;
        orders.push(OrderRecord {
            id,
            date_label,
            items,
            item_count: item_count as u32,
            subtotal: subtotal as u32,
            discount: discount as u32,
            delivery_fee: delivery_fee as u32,
            total: total as u32,
            payment_method,
            address_summary,
            status,
            step_index: step_index as i32,
        });
    }

    Ok(Json(orders))
}

pub async fn get_order(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<OrderRecord>, (StatusCode, Json<Value>)> {
    let row: Option<(
        String,
        String,
        i64,
        i64,
        i64,
        i64,
        i64,
        String,
        String,
        String,
        i64,
    )> = sqlx::query_as(
        "SELECT id, date_label, item_count, subtotal, discount, delivery_fee, total,
                payment_method, address_summary, status, step_index
         FROM orders WHERE id = ?",
    )
    .bind(&id)
    .fetch_optional(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Database error" })),
        )
    })?;

    let Some((
        oid,
        date_label,
        item_count,
        subtotal,
        discount,
        delivery_fee,
        total,
        payment_method,
        address_summary,
        status,
        step_index,
    )) = row
    else {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Order not found" })),
        ));
    };

    let items = load_order_items(&state, &oid).await;
    Ok(Json(OrderRecord {
        id: oid,
        date_label,
        items,
        item_count: item_count as u32,
        subtotal: subtotal as u32,
        discount: discount as u32,
        delivery_fee: delivery_fee as u32,
        total: total as u32,
        payment_method,
        address_summary,
        status,
        step_index: step_index as i32,
    }))
}

pub async fn create_order(
    State(state): State<AppState>,
    Json(payload): Json<CreateOrderRequest>,
) -> Result<(StatusCode, Json<OrderRecord>), (StatusCode, Json<Value>)> {
    if payload.items.is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Order must contain at least one item" })),
        ));
    }

    let mut order_items = Vec::new();
    let mut subtotal: u32 = 0;
    let mut item_count: u32 = 0;

    for req_item in &payload.items {
        let row: Option<(String, String, String, i64)> =
            sqlx::query_as("SELECT id, name, image, price FROM products WHERE id = ?")
                .bind(&req_item.product_id)
                .fetch_optional(&state.pool)
                .await
                .map_err(|_| {
                    (
                        StatusCode::INTERNAL_SERVER_ERROR,
                        Json(json!({ "error": "Database error" })),
                    )
                })?;

        let Some((pid, name, image, price)) = row else {
            return Err((
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": format!("Unknown product_id: {}", req_item.product_id) })),
            ));
        };

        let qty = req_item.qty.max(1);
        let unit_price = price as u32;
        subtotal += unit_price * qty;
        item_count += qty;
        order_items.push(OrderItem {
            product_id: pid,
            name,
            image,
            price: unit_price,
            qty,
            size: req_item.size.clone(),
            color: req_item.color.clone(),
        });
    }

    let discount = match payload
        .coupon_code
        .as_deref()
        .map(|c| c.trim().to_uppercase())
    {
        Some(code) if !code.is_empty() => {
            let row: Option<(i64, i64)> = sqlx::query_as(
                "SELECT discount_pct, min_order FROM coupons WHERE code = ? AND is_active = 1",
            )
            .bind(&code)
            .fetch_optional(&state.pool)
            .await
            .ok()
            .flatten();
            match row {
                Some((pct, min_order)) if subtotal as i64 >= min_order => {
                    ((subtotal as f64) * (pct as f64) / 100.0).round() as u32
                }
                _ => 0,
            }
        }
        _ => 0,
    };
    let delivery_fee = if subtotal >= 999 { 0 } else { 79 };
    let total = subtotal.saturating_sub(discount) + delivery_fee;

    let (count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM orders")
        .fetch_one(&state.pool)
        .await
        .unwrap_or((0,));
    let id = format!("JMV{}", 1001 + count);

    sqlx::query(
        "INSERT INTO orders (id, date_label, item_count, subtotal, discount, delivery_fee, total,
                             payment_method, address_summary, status, step_index)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&id)
    .bind("Today")
    .bind(item_count as i64)
    .bind(subtotal as i64)
    .bind(discount as i64)
    .bind(delivery_fee as i64)
    .bind(total as i64)
    .bind(&payload.payment_method)
    .bind(&payload.address_summary)
    .bind("Confirmed")
    .bind(0_i64)
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to save order" })),
        )
    })?;

    for item in &mut order_items {
        sqlx::query(
            "INSERT INTO order_items (order_id, product_id, name, image, price, qty, size, color)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
        )
        .bind(&id)
        .bind(&item.product_id)
        .bind(&item.name)
        .bind(&item.image)
        .bind(item.price as i64)
        .bind(item.qty as i64)
        .bind(&item.size)
        .bind(&item.color)
        .execute(&state.pool)
        .await
        .ok();
        let _ = crate::routes::inventory::record_stock_change(
            &state,
            &item.product_id,
            -(item.qty as i64),
            "Sale",
            &format!("Order {id}"),
        )
        .await;
        item.image = state.config.resolve_image_url(&item.image);
    }

    sqlx::query(
        "INSERT INTO notifications (id, title, body, time, is_read)
         VALUES (?, ?, ?, ?, 0)",
    )
    .bind(format!("n-order-{id}"))
    .bind(format!("Order Confirmed ({id})"))
    .bind(format!(
        "{item_count} item(s) • ₹{total} via {}.",
        payload.payment_method
    ))
    .bind("Just now")
    .execute(&state.pool)
    .await
    .ok();

    Ok((
        StatusCode::CREATED,
        Json(OrderRecord {
            id,
            date_label: "Today".to_string(),
            items: order_items,
            item_count,
            subtotal,
            discount,
            delivery_fee,
            total,
            payment_method: payload.payment_method,
            address_summary: payload.address_summary,
            status: "Confirmed".to_string(),
            step_index: 0,
        }),
    ))
}

pub async fn cancel_order(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<OrderRecord>, (StatusCode, Json<Value>)> {
    let res = sqlx::query("UPDATE orders SET status = 'Cancelled', step_index = -1 WHERE id = ?")
        .bind(&id)
        .execute(&state.pool)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;

    if res.rows_affected() == 0 {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Order not found" })),
        ));
    }

    // Restore stock for cancelled order items
    let restored = load_order_items(&state, &id).await;
    for it in restored {
        let _ = crate::routes::inventory::record_stock_change(
            &state,
            &it.product_id,
            it.qty as i64,
            "Order Cancelled",
            &format!("Restored from {id}"),
        )
        .await;
    }

    let now = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_millis())
        .unwrap_or(0);
    sqlx::query(
        "INSERT INTO notifications (id, title, body, time, is_read)
         VALUES (?, ?, ?, ?, 0)",
    )
    .bind(format!("n-cancel-{id}-{now}"))
    .bind(format!("Order Cancelled ({id})"))
    .bind(format!("Your order {id} has been cancelled."))
    .bind("Just now")
    .execute(&state.pool)
    .await
    .ok();

    get_order(State(state), Path(id)).await
}

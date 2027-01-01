use axum::{
    extract::{Path, State},
    http::{HeaderMap, StatusCode},
    Json,
};
use chrono::Utc;
use serde_json::{json, Value};
use sqlx::{Sqlite, Transaction};

use crate::models::{CreateOrderRequest, OrderItem, OrderRecord};
use crate::routes::auth::{random_token, require_user};
use crate::state::AppState;

const MAX_QTY_PER_LINE: u32 = 20;
const PAYMENT_COD: &str = "Cash on Delivery";

async fn load_order_items(state: &AppState, order_id: &str) -> Result<Vec<OrderItem>, sqlx::Error> {
    let rows: Vec<(String, String, String, i64, i64, String, String)> = sqlx::query_as(
        "SELECT product_id, name, image, price, qty, size, color
         FROM order_items WHERE order_id = ? ORDER BY id ASC",
    )
    .bind(order_id)
    .fetch_all(&state.pool)
    .await?;

    Ok(rows
        .into_iter()
        .map(|(product_id, name, image, price, qty, size, color)| OrderItem {
            product_id,
            name,
            image: state.config.resolve_image_url(&image),
            price: price as u32,
            qty: qty as u32,
            size,
            color,
        })
        .collect())
}

async fn hydrate_orders(
    state: &AppState,
    rows: Vec<(
        String,
        String,
        i64,
        i64,
        i64,
        i64,
        i64,
        i64,
        String,
        String,
        String,
        i64,
    )>,
) -> Result<Vec<OrderRecord>, sqlx::Error> {
    let mut orders = Vec::with_capacity(rows.len());
    for (
        id,
        date_label,
        item_count,
        subtotal,
        discount,
        delivery_fee,
        gst_amount,
        total,
        payment_method,
        address_summary,
        status,
        step_index,
    ) in rows
    {
        let items = load_order_items(state, &id).await?;
        orders.push(OrderRecord {
            id,
            date_label,
            items,
            item_count: item_count as u32,
            subtotal: subtotal as u32,
            discount: discount as u32,
            delivery_fee: delivery_fee as u32,
            gst_amount: gst_amount as u32,
            total: total as u32,
            payment_method,
            address_summary,
            status,
            step_index: step_index as i32,
        });
    }
    Ok(orders)
}

pub async fn fetch_all_orders(state: &AppState) -> Result<Vec<OrderRecord>, sqlx::Error> {
    let rows = sqlx::query_as(
        "SELECT id, date_label, item_count, subtotal, discount, delivery_fee, gst_amount, total,
                payment_method, address_summary, status, step_index
         FROM orders ORDER BY rowid DESC",
    )
    .fetch_all(&state.pool)
    .await?;
    hydrate_orders(state, rows).await
}

pub async fn list_orders(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Vec<OrderRecord>>, (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;

    let rows = sqlx::query_as(
        "SELECT id, date_label, item_count, subtotal, discount, delivery_fee, gst_amount, total,
                payment_method, address_summary, status, step_index
         FROM orders WHERE user_id = ? ORDER BY rowid DESC",
    )
    .bind(&user_id)
    .fetch_all(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to load orders" })),
        )
    })?;

    hydrate_orders(&state, rows)
        .await
        .map(Json)
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to load order items" })),
            )
        })
}

async fn fetch_user_order(
    state: &AppState,
    user_id: &str,
    id: &str,
) -> Result<OrderRecord, (StatusCode, Json<Value>)> {
    let row: Option<(
        String,
        String,
        i64,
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
        "SELECT id, date_label, item_count, subtotal, discount, delivery_fee, gst_amount, total,
                payment_method, address_summary, status, step_index
         FROM orders WHERE id = ? AND user_id = ?",
    )
    .bind(id)
    .bind(user_id)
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
        gst_amount,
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

    let items = load_order_items(state, &oid).await.map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to load order items" })),
        )
    })?;

    Ok(OrderRecord {
        id: oid,
        date_label,
        items,
        item_count: item_count as u32,
        subtotal: subtotal as u32,
        discount: discount as u32,
        delivery_fee: delivery_fee as u32,
        gst_amount: gst_amount as u32,
        total: total as u32,
        payment_method,
        address_summary,
        status,
        step_index: step_index as i32,
    })
}

pub async fn get_order(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<Json<OrderRecord>, (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;
    fetch_user_order(&state, &user_id, &id).await.map(Json)
}

async fn next_order_id(tx: &mut Transaction<'_, Sqlite>) -> Result<String, sqlx::Error> {
    let row: (i64,) = sqlx::query_as(
        "UPDATE order_seq SET next_val = next_val + 1 WHERE id = 1 RETURNING next_val - 1",
    )
    .fetch_one(&mut **tx)
    .await?;
    Ok(format!("JMV{}", row.0))
}

pub async fn create_order(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<CreateOrderRequest>,
) -> Result<(StatusCode, Json<OrderRecord>), (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;

    if payload.items.is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Order must contain at least one item" })),
        ));
    }
    if payload.payment_method.trim() != PAYMENT_COD {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Only Cash on Delivery is supported" })),
        ));
    }
    if payload.address_summary.trim().is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Delivery address is required" })),
        ));
    }

    for req_item in &payload.items {
        if req_item.qty == 0 || req_item.qty > MAX_QTY_PER_LINE {
            return Err((
                StatusCode::BAD_REQUEST,
                Json(json!({
                    "error": format!("Quantity per item must be between 1 and {MAX_QTY_PER_LINE}")
                })),
            ));
        }
    }

    let mut tx = state.pool.begin().await.map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to start order transaction" })),
        )
    })?;

    let mut order_items = Vec::with_capacity(payload.items.len());
    let mut subtotal: u32 = 0;
    let mut item_count: u32 = 0;
    let now_label = Utc::now().format("%d %b, %H:%M UTC").to_string();

    for req_item in &payload.items {
        let row: Option<(String, String, String, i64, i64, i64)> = sqlx::query_as(
            "SELECT id, name, image, price, stock, low_stock_threshold FROM products WHERE id = ?",
        )
        .bind(&req_item.product_id)
        .fetch_optional(&mut *tx)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;

        let Some((pid, name, image, price, prev_stock, threshold)) = row else {
            let _ = tx.rollback().await;
            return Err((
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": format!("Unknown product: {}", req_item.product_id) })),
            ));
        };

        let qty = req_item.qty;
        let qty_i64 = qty as i64;
        if price < 0 {
            let _ = tx.rollback().await;
            return Err((
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Invalid product price" })),
            ));
        }
        let unit_price = price as u32;

        // Atomic conditional stock decrement inside the transaction prevents overselling
        let stock_res =
            sqlx::query("UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?")
                .bind(qty_i64)
                .bind(&pid)
                .bind(qty_i64)
                .execute(&mut *tx)
                .await
                .map_err(|_| {
                    (
                        StatusCode::INTERNAL_SERVER_ERROR,
                        Json(json!({ "error": "Database error while updating stock" })),
                    )
                })?;

        if stock_res.rows_affected() == 0 {
            let _ = tx.rollback().await;
            return Err((
                StatusCode::CONFLICT,
                Json(json!({
                    "error": format!("Insufficient stock for {name} (available: {prev_stock})")
                })),
            ));
        }

        let line_total = unit_price.checked_mul(qty).ok_or_else(|| {
            (
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": "Order amount overflow" })),
            )
        })?;
        subtotal = subtotal.checked_add(line_total).ok_or_else(|| {
            (
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": "Order subtotal overflow" })),
            )
        })?;
        item_count = item_count.checked_add(qty).ok_or_else(|| {
            (
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": "Item count overflow" })),
            )
        })?;

        order_items.push((
            OrderItem {
                product_id: pid,
                name,
                image,
                price: unit_price,
                qty,
                size: req_item.size.clone(),
                color: req_item.color.clone(),
            },
            prev_stock,
            prev_stock - qty_i64,
            threshold,
        ));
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
            .fetch_optional(&mut *tx)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Database error" })),
                )
            })?;
            match row {
                Some((pct, min_order)) if subtotal as i64 >= min_order && pct > 0 && pct <= 90 => {
                    ((subtotal as u64 * pct as u64 + 50) / 100) as u32
                }
                _ => 0,
            }
        }
        _ => 0,
    };

    let store_settings = crate::routes::settings::load_settings_tx(&mut tx)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to load store settings" })),
            )
        })?;
    let (delivery_fee, gst_amount) =
        crate::routes::settings::compute_charges(subtotal, discount, &store_settings);
    let total = subtotal
        .checked_sub(discount)
        .unwrap_or(0)
        .checked_add(gst_amount)
        .and_then(|v| v.checked_add(delivery_fee))
        .ok_or_else(|| {
            (
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": "Order total overflow" })),
            )
        })?;

    let id = next_order_id(&mut tx).await.map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to generate order ID" })),
        )
    })?;

    sqlx::query(
        "INSERT INTO orders (id, user_id, date_label, item_count, subtotal, discount, delivery_fee, gst_amount, total,
                             payment_method, address_summary, status, step_index)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Confirmed', 0)",
    )
    .bind(&id)
    .bind(&user_id)
    .bind("Today")
    .bind(item_count as i64)
    .bind(subtotal as i64)
    .bind(discount as i64)
    .bind(delivery_fee as i64)
    .bind(gst_amount as i64)
    .bind(total as i64)
    .bind(PAYMENT_COD)
    .bind(payload.address_summary.trim())
    .execute(&mut *tx)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to save order" })),
        )
    })?;

    let mut response_items = Vec::with_capacity(order_items.len());
    for (mut item, prev_stock, next_stock, threshold) in order_items {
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
        .execute(&mut *tx)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to save order item" })),
            )
        })?;

        sqlx::query(
            "INSERT INTO inventory_logs (product_id, product_name, change_qty, previous_stock, new_stock, reason, note, created_at)
             VALUES (?, ?, ?, ?, ?, 'Sale', ?, ?)",
        )
        .bind(&item.product_id)
        .bind(&item.name)
        .bind(-(item.qty as i64))
        .bind(prev_stock)
        .bind(next_stock)
        .bind(format!("Order {id}"))
        .bind(&now_label)
        .execute(&mut *tx)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to write inventory log" })),
            )
        })?;

        if prev_stock > threshold && next_stock <= threshold {
            let alert_title = if next_stock == 0 {
                format!("Out of Stock: {}", item.name)
            } else {
                format!("Low Stock Alert: {}", item.name)
            };
            sqlx::query(
                "INSERT INTO notifications (id, user_id, title, body, time, is_read)
                 VALUES (?, 'admin', ?, ?, 'Just now', 0)",
            )
            .bind(random_token("n-low"))
            .bind(alert_title)
            .bind(format!("Remaining stock: {next_stock} unit(s)."))
            .execute(&mut *tx)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Failed to create stock alert" })),
                )
            })?;
        }

        item.image = state.config.resolve_image_url(&item.image);
        response_items.push(item);
    }

    sqlx::query(
        "INSERT INTO notifications (id, user_id, title, body, time, is_read)
         VALUES (?, ?, ?, ?, 'Just now', 0)",
    )
    .bind(format!("n-order-{id}"))
    .bind(&user_id)
    .bind(format!("Order Confirmed ({id})"))
    .bind(format!("{item_count} item(s) • ₹{total} via {PAYMENT_COD}."))
    .execute(&mut *tx)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to create order notification" })),
        )
    })?;

    tx.commit().await.map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to commit order" })),
        )
    })?;

    Ok((
        StatusCode::CREATED,
        Json(OrderRecord {
            id,
            date_label: "Today".to_string(),
            items: response_items,
            item_count,
            subtotal,
            discount,
            delivery_fee,
            gst_amount,
            total,
            payment_method: PAYMENT_COD.to_string(),
            address_summary: payload.address_summary.trim().to_string(),
            status: "Confirmed".to_string(),
            step_index: 0,
        }),
    ))
}

pub async fn cancel_order(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<Json<OrderRecord>, (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;

    let mut tx = state.pool.begin().await.map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to start cancel transaction" })),
        )
    })?;

    let existing: Option<(String,)> =
        sqlx::query_as("SELECT status FROM orders WHERE id = ? AND user_id = ?")
            .bind(&id)
            .bind(&user_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Database error" })),
                )
            })?;

    let Some((status,)) = existing else {
        let _ = tx.rollback().await;
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Order not found" })),
        ));
    };

    if status != "Confirmed" && status != "Packed" {
        let _ = tx.rollback().await;
        return Err((
            StatusCode::CONFLICT,
            Json(json!({ "error": format!("Cannot cancel an order in '{status}' state") })),
        ));
    }

    // Guarded atomic update ensures stock is restored at most once even under concurrent cancels
    let upd = sqlx::query(
        "UPDATE orders SET status = 'Cancelled', step_index = -1
         WHERE id = ? AND user_id = ? AND status IN ('Confirmed', 'Packed')",
    )
    .bind(&id)
    .bind(&user_id)
    .execute(&mut *tx)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Database error" })),
        )
    })?;

    if upd.rows_affected() == 0 {
        let _ = tx.rollback().await;
        return Err((
            StatusCode::CONFLICT,
            Json(json!({ "error": "Order was already cancelled or shipped" })),
        ));
    }

    let items: Vec<(String, i64)> =
        sqlx::query_as("SELECT product_id, qty FROM order_items WHERE order_id = ?")
            .bind(&id)
            .fetch_all(&mut *tx)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Database error" })),
                )
            })?;

    let now_label = Utc::now().format("%d %b, %H:%M UTC").to_string();
    for (pid, qty) in items {
        let row: Option<(String, i64)> =
            sqlx::query_as("SELECT name, stock FROM products WHERE id = ?")
                .bind(&pid)
                .fetch_optional(&mut *tx)
                .await
                .map_err(|_| {
                    (
                        StatusCode::INTERNAL_SERVER_ERROR,
                        Json(json!({ "error": "Database error" })),
                    )
                })?;
        if let Some((pname, prev)) = row {
            let next = prev.saturating_add(qty);
            sqlx::query("UPDATE products SET stock = ? WHERE id = ?")
                .bind(next)
                .bind(&pid)
                .execute(&mut *tx)
                .await
                .map_err(|_| {
                    (
                        StatusCode::INTERNAL_SERVER_ERROR,
                        Json(json!({ "error": "Database error" })),
                    )
                })?;
            sqlx::query(
                "INSERT INTO inventory_logs (product_id, product_name, change_qty, previous_stock, new_stock, reason, note, created_at)
                 VALUES (?, ?, ?, ?, ?, 'Order Cancelled', ?, ?)",
            )
            .bind(&pid)
            .bind(&pname)
            .bind(qty)
            .bind(prev)
            .bind(next)
            .bind(format!("Restored from {id}"))
            .bind(&now_label)
            .execute(&mut *tx)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Database error" })),
                )
            })?;
        }
    }

    sqlx::query(
        "INSERT INTO notifications (id, user_id, title, body, time, is_read)
         VALUES (?, ?, ?, ?, 'Just now', 0)",
    )
    .bind(random_token("n-cancel"))
    .bind(&user_id)
    .bind(format!("Order Cancelled ({id})"))
    .bind(format!("Your order {id} has been cancelled."))
    .execute(&mut *tx)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Database error" })),
        )
    })?;

    tx.commit().await.map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to commit cancellation" })),
        )
    })?;

    fetch_user_order(&state, &user_id, &id).await.map(Json)
}

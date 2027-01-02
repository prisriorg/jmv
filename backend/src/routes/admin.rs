use axum::{
    extract::{Path, State},
    http::{HeaderMap, StatusCode},
    Json,
};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};

use crate::models::Product;
use crate::state::AppState;

#[derive(Debug, Deserialize)]
pub struct AdminLoginRequest {
    pub password: String,
}

const ADMIN_SESSION_TTL_SECS: i64 = 24 * 60 * 60; // 24 hours
const ADMIN_RATE_WINDOW_SECS: i64 = 5 * 60; // 5 minutes
const ADMIN_MAX_FAILED_ATTEMPTS: usize = 5;

pub async fn require_admin(
    state: &AppState,
    headers: &HeaderMap,
) -> Result<(), (StatusCode, Json<Value>)> {
    let Some(token) = crate::routes::auth::extract_bearer_token(headers) else {
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Admin login required" })),
        ));
    };
    let now = crate::routes::auth::now_unix();
    let row: Option<(i64,)> =
        sqlx::query_as("SELECT expires_at FROM admin_sessions WHERE token = ?")
            .bind(token)
            .fetch_optional(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Database error" })),
                )
            })?;
    match row {
        Some((expires_at,)) if expires_at > now => Ok(()),
        Some(_) => {
            let _ = sqlx::query("DELETE FROM admin_sessions WHERE token = ?")
                .bind(token)
                .execute(&state.pool)
                .await;
            Err((
                StatusCode::UNAUTHORIZED,
                Json(json!({ "error": "Admin session expired" })),
            ))
        }
        None => Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Invalid admin session" })),
        )),
    }
}

pub async fn login(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<AdminLoginRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let client_key = headers
        .get("cf-connecting-ip")
        .or_else(|| headers.get("x-forwarded-for"))
        .and_then(|v| v.to_str().ok())
        .map(|s| s.split(',').next().unwrap_or("global").trim().to_string())
        .unwrap_or_else(|| "global".to_string());
    let now = crate::routes::auth::now_unix();

    {
        let mut attempts = state.admin_login_attempts.lock().unwrap();
        let entry = attempts.entry(client_key.clone()).or_default();
        entry.retain(|ts| now - *ts < ADMIN_RATE_WINDOW_SECS);
        if entry.len() >= ADMIN_MAX_FAILED_ATTEMPTS {
            return Err((
                StatusCode::TOO_MANY_REQUESTS,
                Json(json!({ "error": "Too many failed attempts. Please try again later." })),
            ));
        }
    }

    if payload.password != state.config.admin_password {
        let mut attempts = state.admin_login_attempts.lock().unwrap();
        attempts.entry(client_key).or_default().push(now);
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Invalid admin password" })),
        ));
    }

    {
        let mut attempts = state.admin_login_attempts.lock().unwrap();
        attempts.remove(&client_key);
    }

    let token = crate::routes::auth::random_token("jmv-adm");
    let expires_at = now + ADMIN_SESSION_TTL_SECS;
    sqlx::query("INSERT INTO admin_sessions (token, created_at, expires_at) VALUES (?, ?, ?)")
        .bind(&token)
        .bind(now)
        .bind(expires_at)
        .execute(&state.pool)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to create session" })),
            )
        })?;
    Ok(Json(json!({ "token": token })))
}

pub async fn logout(State(state): State<AppState>, headers: HeaderMap) -> StatusCode {
    if let Some(token) = headers
        .get("authorization")
        .and_then(|v| v.to_str().ok())
        .and_then(|s| s.strip_prefix("Bearer "))
        .map(str::trim)
    {
        let _ = sqlx::query("DELETE FROM admin_sessions WHERE token = ?")
            .bind(token)
            .execute(&state.pool)
            .await;
    }
    StatusCode::NO_CONTENT
}

#[derive(Debug, Deserialize)]
pub struct VariantInput {
    pub name: String,
    pub color_hex: String,
    pub image: String,
}

#[derive(Debug, Deserialize)]
pub struct CreateProductRequest {
    pub name: String,
    pub category: String,
    pub image: String,
    pub price: u32,
    pub mrp: u32,
    #[serde(default)]
    pub sku: Option<String>,
    #[serde(default)]
    pub stock: Option<i64>,
    #[serde(default)]
    pub low_stock_threshold: Option<i64>,
    #[serde(default)]
    pub images: Vec<String>,
    #[serde(default)]
    pub variants: Vec<VariantInput>,
}

#[derive(Debug, Deserialize)]
pub struct UpdateOrderStatusRequest {
    pub status: String,
}

#[derive(Debug, Serialize)]
pub struct CouponDto {
    pub code: String,
    pub discount_pct: i64,
    pub min_order: i64,
    pub is_active: bool,
}

#[derive(Debug, Deserialize)]
pub struct CreateCouponRequest {
    pub code: String,
    pub discount_pct: i64,
    #[serde(default)]
    pub min_order: i64,
}

#[derive(Debug, Deserialize)]
pub struct CreateNotificationRequest {
    pub title: String,
    pub body: String,
}

#[derive(Debug, Deserialize)]
pub struct CreateCategoryRequest {
    pub name: String,
    #[serde(default)]
    pub image: Option<String>,
    #[serde(default)]
    pub sort_order: Option<i64>,
}

pub async fn stats(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let (total_products,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM products")
        .fetch_one(&state.pool)
        .await
        .unwrap_or((0,));
    let (total_orders,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM orders")
        .fetch_one(&state.pool)
        .await
        .unwrap_or((0,));
    let (new_orders,): (i64,) =
        sqlx::query_as("SELECT COUNT(*) FROM orders WHERE status IN ('Confirmed','Packed')")
            .fetch_one(&state.pool)
            .await
            .unwrap_or((0,));
    let (shipping_orders,): (i64,) = sqlx::query_as(
        "SELECT COUNT(*) FROM orders WHERE status IN ('Shipped','Out for Delivery')",
    )
    .fetch_one(&state.pool)
    .await
    .unwrap_or((0,));
    let (finished_orders,): (i64,) =
        sqlx::query_as("SELECT COUNT(*) FROM orders WHERE status = 'Delivered'")
            .fetch_one(&state.pool)
            .await
            .unwrap_or((0,));
    let (cancelled_orders,): (i64,) =
        sqlx::query_as("SELECT COUNT(*) FROM orders WHERE status = 'Cancelled'")
            .fetch_one(&state.pool)
            .await
            .unwrap_or((0,));
    let (revenue,): (i64,) =
        sqlx::query_as("SELECT COALESCE(SUM(total), 0) FROM orders WHERE status != 'Cancelled'")
            .fetch_one(&state.pool)
            .await
            .unwrap_or((0,));
    let (customers,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM addresses")
        .fetch_one(&state.pool)
        .await
        .unwrap_or((0,));
    let (active_coupons,): (i64,) =
        sqlx::query_as("SELECT COUNT(*) FROM coupons WHERE is_active = 1")
            .fetch_one(&state.pool)
            .await
            .unwrap_or((0,));

    let active_orders = (total_orders - cancelled_orders).max(0);
    let avg_order = if active_orders > 0 {
        revenue / active_orders
    } else {
        0
    };

    Ok(Json(json!({
        "total_products": total_products,
        "total_orders": total_orders,
        "new_orders": new_orders,
        "shipping_orders": shipping_orders,
        "finished_orders": finished_orders,
        "cancelled_orders": cancelled_orders,
        "total_revenue": revenue,
        "avg_order_value": avg_order,
        "total_customers": customers,
        "active_coupons": active_coupons,
        "r2_enabled": state.config.r2_public_base_url.is_some(),
        "r2_bucket": state.config.r2_bucket
    })))
}

pub async fn create_product(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<CreateProductRequest>,
) -> Result<(StatusCode, Json<Product>), (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    if payload.name.trim().is_empty() || payload.price == 0 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Product name and valid price are required" })),
        ));
    }

    let mrp = payload.mrp.max(payload.price);
    let discount_pct = (((mrp - payload.price) as f64) * 100.0 / (mrp as f64)).round() as u32;
    let now = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_millis())
        .unwrap_or(0);
    let id = format!("p-{now}");
    let image = if payload.image.trim().is_empty() {
        "assets/images/p1.png".to_string()
    } else {
        payload.image.trim().to_string()
    };

    let images_clean: Vec<String> = payload
        .images
        .iter()
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .collect();
    let images_json = serde_json::to_string(&images_clean).unwrap_or_else(|_| "[]".to_string());

    let sku = payload
        .sku
        .as_deref()
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(str::to_string)
        .unwrap_or_else(|| format!("JMV-{}", &id[id.len().saturating_sub(4)..]));
    let stock = payload.stock.unwrap_or(20).max(0);
    let low_stock_threshold = payload.low_stock_threshold.unwrap_or(5).max(0);

    sqlx::query(
        "INSERT INTO products (id, name, category, image, price, mrp, discount_pct, sku, stock, low_stock_threshold, images)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&id)
    .bind(payload.name.trim())
    .bind(payload.category.trim())
    .bind(&image)
    .bind(payload.price as i64)
    .bind(mrp as i64)
    .bind(discount_pct as i64)
    .bind(&sku)
    .bind(stock)
    .bind(low_stock_threshold)
    .bind(&images_json)
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to create product" })),
        )
    })?;

    let mut saved_variants = Vec::new();
    for v in &payload.variants {
        if v.name.trim().is_empty() {
            continue;
        }
        let v_img = if v.image.trim().is_empty() {
            image.clone()
        } else {
            v.image.trim().to_string()
        };
        let v_hex = if v.color_hex.trim().is_empty() {
            "#6B0A1E".to_string()
        } else {
            v.color_hex.trim().to_string()
        };
        let _ = sqlx::query(
            "INSERT INTO product_variants (product_id, name, color_hex, image)
             VALUES (?, ?, ?, ?)",
        )
        .bind(&id)
        .bind(v.name.trim())
        .bind(&v_hex)
        .bind(&v_img)
        .execute(&state.pool)
        .await;
        saved_variants.push(crate::models::ProductVariant {
            name: v.name.trim().to_string(),
            color_hex: v_hex,
            image: state.config.resolve_image_url(&v_img),
        });
    }

    if stock > 0 {
        let now_label = chrono::Utc::now().format("%d %b, %H:%M UTC").to_string();
        let _ = sqlx::query(
            "INSERT INTO inventory_logs (product_id, product_name, change_qty, previous_stock, new_stock, reason, note, created_at)
             VALUES (?, ?, ?, 0, ?, 'Initial Stock', 'Added with product', ?)",
        )
        .bind(&id)
        .bind(payload.name.trim())
        .bind(stock)
        .bind(stock)
        .bind(&now_label)
        .execute(&state.pool)
        .await;
    }

    Ok((
        StatusCode::CREATED,
        Json(Product {
            id: id.clone(),
            name: payload.name.trim().to_string(),
            category: payload.category.trim().to_string(),
            image: state.config.resolve_image_url(&image),
            price: payload.price,
            mrp,
            discount_pct,
            sku,
            stock,
            low_stock_threshold,
            images: images_clean
                .into_iter()
                .map(|s| state.config.resolve_image_url(&s))
                .collect(),
            variants: saved_variants,
        }),
    ))
}

pub async fn update_product(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    Json(payload): Json<CreateProductRequest>,
) -> Result<Json<Product>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    if payload.name.trim().is_empty() || payload.price == 0 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Product name and valid price are required" })),
        ));
    }

    let mrp = payload.mrp.max(payload.price);
    let discount_pct = (((mrp - payload.price) as f64) * 100.0 / (mrp as f64)).round() as u32;
    let image = payload.image.trim().to_string();

    let images_clean: Vec<String> = payload
        .images
        .iter()
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .collect();
    let images_json = serde_json::to_string(&images_clean).unwrap_or_else(|_| "[]".to_string());

    let prev_inv: Option<(String, i64, i64)> =
        sqlx::query_as("SELECT sku, stock, low_stock_threshold FROM products WHERE id = ?")
            .bind(&id)
            .fetch_optional(&state.pool)
            .await
            .ok()
            .flatten();
    let (prev_sku, prev_stock, prev_thresh) = prev_inv.unwrap_or_default();
    let sku = payload
        .sku
        .as_deref()
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(str::to_string)
        .unwrap_or(prev_sku);
    let target_stock = payload.stock.unwrap_or(prev_stock).max(0);
    let low_stock_threshold = payload.low_stock_threshold.unwrap_or(prev_thresh).max(0);

    let res = sqlx::query(
        "UPDATE products SET name = ?, category = ?, image = ?, price = ?, mrp = ?, discount_pct = ?, sku = ?, low_stock_threshold = ?, images = ?
         WHERE id = ?",
    )
    .bind(payload.name.trim())
    .bind(payload.category.trim())
    .bind(&image)
    .bind(payload.price as i64)
    .bind(mrp as i64)
    .bind(discount_pct as i64)
    .bind(&sku)
    .bind(low_stock_threshold)
    .bind(&images_json)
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
            Json(json!({ "error": "Product not found" })),
        ));
    }

    let _ = sqlx::query("DELETE FROM product_variants WHERE product_id = ?")
        .bind(&id)
        .execute(&state.pool)
        .await;

    let mut saved_variants = Vec::new();
    for v in &payload.variants {
        if v.name.trim().is_empty() {
            continue;
        }
        let v_img = if v.image.trim().is_empty() {
            image.clone()
        } else {
            v.image.trim().to_string()
        };
        let v_hex = if v.color_hex.trim().is_empty() {
            "#6B0A1E".to_string()
        } else {
            v.color_hex.trim().to_string()
        };
        let _ = sqlx::query(
            "INSERT INTO product_variants (product_id, name, color_hex, image)
             VALUES (?, ?, ?, ?)",
        )
        .bind(&id)
        .bind(v.name.trim())
        .bind(&v_hex)
        .bind(&v_img)
        .execute(&state.pool)
        .await;
        saved_variants.push(crate::models::ProductVariant {
            name: v.name.trim().to_string(),
            color_hex: v_hex,
            image: state.config.resolve_image_url(&v_img),
        });
    }

    if payload.stock.is_some() {
        let delta = target_stock - prev_stock;
        if delta != 0 {
            let _ = crate::routes::inventory::record_stock_change(
                &state,
                &id,
                delta,
                "Stock Count",
                "Updated in product editor",
            )
            .await;
        }
    }

    Ok(Json(Product {
        id,
        name: payload.name.trim().to_string(),
        category: payload.category.trim().to_string(),
        image: state.config.resolve_image_url(&image),
        price: payload.price,
        mrp,
        discount_pct,
        sku,
        stock: target_stock,
        low_stock_threshold,
        images: images_clean
            .into_iter()
            .map(|s| state.config.resolve_image_url(&s))
            .collect(),
        variants: saved_variants,
    }))
}

pub async fn delete_product(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<StatusCode, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let res = sqlx::query("DELETE FROM products WHERE id = ?")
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
            Json(json!({ "error": "Product not found" })),
        ));
    }
    Ok(StatusCode::NO_CONTENT)
}

pub async fn update_order_status(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    Json(payload): Json<UpdateOrderStatusRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let status = payload.status.trim();
    let step_index: i64 = match status {
        "Confirmed" => 0,
        "Packed" => 1,
        "Shipped" => 2,
        "Out for Delivery" => 3,
        "Delivered" => 4,
        "Cancelled" => -1,
        _ => {
            return Err((
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": "Invalid order status" })),
            ));
        }
    };

    let now = crate::routes::auth::now_unix();
    let (old_status, user_id): (String, String) =
        sqlx::query_as("SELECT status, user_id FROM orders WHERE id = ?")
            .bind(&id)
            .fetch_optional(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Database error" })),
                )
            })?
            .ok_or_else(|| {
                (
                    StatusCode::NOT_FOUND,
                    Json(json!({ "error": "Order not found" })),
                )
            })?;

    let mut tx = state.pool.begin().await.map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Database error" })),
        )
    })?;

    let res = sqlx::query("UPDATE orders SET status = ?, step_index = ? WHERE id = ? AND status = ?")
        .bind(status)
        .bind(step_index)
        .bind(&id)
        .bind(&old_status)
        .execute(&mut *tx)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;

    if res.rows_affected() == 0 {
        let _ = tx.rollback().await;
        return Err((
            StatusCode::CONFLICT,
            Json(json!({ "error": "Order status changed concurrently" })),
        ));
    }

    // Restore stock exactly once when transitioning into Cancelled from a non-Cancelled state
    if old_status != "Cancelled" && status == "Cancelled" {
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
        let now_label = chrono::Utc::now().format("%d %b, %H:%M UTC").to_string();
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
                .bind(format!("Order {id} cancelled by admin"))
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
    }

    sqlx::query(
        "INSERT INTO notifications (id, user_id, title, body, time, is_read)
         VALUES (?, ?, ?, ?, 'Just now', 0)",
    )
    .bind(format!("n-status-{id}-{now}-{}", crate::routes::auth::random_token("n")))
    .bind(&user_id)
    .bind(format!("Order {status} ({id})"))
    .bind(format!("Your order {id} status is now {status}."))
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
            Json(json!({ "error": "Database error" })),
        )
    })?;

    Ok(Json(json!({
        "id": id,
        "status": status,
        "step_index": step_index
    })))
}

pub async fn list_coupons(State(state): State<AppState>) -> Json<Vec<CouponDto>> {
    let rows: Vec<(String, i64, i64, i64)> =
        sqlx::query_as("SELECT code, discount_pct, min_order, is_active FROM coupons ORDER BY rowid DESC")
            .fetch_all(&state.pool)
            .await
            .unwrap_or_default();
    Json(
        rows.into_iter()
            .map(|(code, discount_pct, min_order, is_active)| CouponDto {
                code,
                discount_pct,
                min_order,
                is_active: is_active != 0,
            })
            .collect(),
    )
}

pub async fn create_coupon(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<CreateCouponRequest>,
) -> Result<(StatusCode, Json<CouponDto>), (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let code = payload.code.trim().to_uppercase();
    if code.is_empty() || payload.discount_pct <= 0 || payload.discount_pct > 90 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Valid code and discount (1–90%) required" })),
        ));
    }

    sqlx::query(
        "INSERT INTO coupons (code, discount_pct, min_order, is_active)
         VALUES (?, ?, ?, 1)
         ON CONFLICT(code) DO UPDATE SET discount_pct = excluded.discount_pct, min_order = excluded.min_order, is_active = 1",
    )
    .bind(&code)
    .bind(payload.discount_pct)
    .bind(payload.min_order.max(0))
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to save coupon" })),
        )
    })?;

    Ok((
        StatusCode::CREATED,
        Json(CouponDto {
            code,
            discount_pct: payload.discount_pct,
            min_order: payload.min_order.max(0),
            is_active: true,
        }),
    ))
}

pub async fn toggle_coupon(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(code): Path<String>,
) -> Result<StatusCode, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let res = sqlx::query(
        "UPDATE coupons SET is_active = CASE WHEN is_active = 1 THEN 0 ELSE 1 END WHERE code = ?",
    )
    .bind(code.trim().to_uppercase())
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
            Json(json!({ "error": "Coupon not found" })),
        ));
    }
    Ok(StatusCode::NO_CONTENT)
}

pub async fn delete_coupon(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(code): Path<String>,
) -> Result<StatusCode, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let res = sqlx::query("DELETE FROM coupons WHERE code = ?")
        .bind(code.trim().to_uppercase())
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
            Json(json!({ "error": "Coupon not found" })),
        ));
    }
    Ok(StatusCode::NO_CONTENT)
}

pub async fn admin_list_orders(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Vec<crate::models::OrderRecord>>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    crate::routes::orders::fetch_all_orders(&state)
        .await
        .map(Json)
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to load orders" })),
            )
        })
}

pub async fn admin_list_addresses(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Vec<crate::models::Address>>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let rows: Vec<(String, String, String, String, String, String, i64)> = sqlx::query_as(
        "SELECT id, name, phone, line, city, pincode, is_default FROM addresses ORDER BY rowid DESC",
    )
    .fetch_all(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to load addresses" })),
        )
    })?;
    Ok(Json(
        rows.into_iter()
            .map(|(id, name, phone, line, city, pincode, is_def)| crate::models::Address {
                id,
                name,
                phone,
                line,
                city,
                pincode,
                is_default: is_def != 0,
            })
            .collect(),
    ))
}

pub async fn admin_list_notifications(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Vec<crate::models::AppNotification>>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let rows: Vec<(String, String, String, String, i64)> = sqlx::query_as(
        "SELECT id, title, body, time, is_read FROM notifications ORDER BY rowid DESC LIMIT 100",
    )
    .fetch_all(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to load notifications" })),
        )
    })?;
    Ok(Json(
        rows.into_iter()
            .map(|(id, title, body, time, is_read)| crate::models::AppNotification {
                id,
                title,
                body,
                time,
                is_read: is_read != 0,
            })
            .collect(),
    ))
}

pub async fn create_notification(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<CreateNotificationRequest>,
) -> Result<StatusCode, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    if payload.title.trim().is_empty() || payload.body.trim().is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Title and message are required" })),
        ));
    }
    let now = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_millis())
        .unwrap_or(0);
    sqlx::query(
        "INSERT INTO notifications (id, title, body, time, is_read)
         VALUES (?, ?, ?, 'Just now', 0)",
    )
    .bind(format!("n-admin-{now}"))
    .bind(payload.title.trim())
    .bind(payload.body.trim())
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to send notification" })),
        )
    })?;
    Ok(StatusCode::CREATED)
}

pub async fn create_category(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<CreateCategoryRequest>,
) -> Result<StatusCode, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let name = payload.name.trim();
    if name.is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Category name is required" })),
        ));
    }
    let (count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM categories")
        .fetch_one(&state.pool)
        .await
        .unwrap_or((0,));
    let image = payload.image.as_deref().unwrap_or("").trim().to_string();
    let sort_order = payload.sort_order.unwrap_or(count);
    sqlx::query(
        "INSERT INTO categories (name, sort_order, image) VALUES (?, ?, ?)
         ON CONFLICT(name) DO UPDATE SET sort_order = excluded.sort_order, image = excluded.image",
    )
    .bind(name)
    .bind(sort_order)
    .bind(&image)
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to add category" })),
        )
    })?;
    Ok(StatusCode::CREATED)
}

pub async fn update_category(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(old_name): Path<String>,
    Json(payload): Json<CreateCategoryRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let new_name = payload.name.trim();
    if new_name.is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Category name is required" })),
        ));
    }
    let image = payload.image.as_deref().unwrap_or("").trim().to_string();
    let existing: Option<(i64,)> =
        sqlx::query_as("SELECT sort_order FROM categories WHERE name = ?")
            .bind(&old_name)
            .fetch_optional(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Database error" })),
                )
            })?;
    let Some((current_order,)) = existing else {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Category not found" })),
        ));
    };
    let sort_order = payload.sort_order.unwrap_or(current_order);

    if new_name != old_name {
        sqlx::query("UPDATE categories SET name = ?, sort_order = ?, image = ? WHERE name = ?")
            .bind(new_name)
            .bind(sort_order)
            .bind(&image)
            .bind(&old_name)
            .execute(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::BAD_REQUEST,
                    Json(json!({ "error": "Category name already exists or invalid" })),
                )
            })?;
        let _ = sqlx::query("UPDATE products SET category = ? WHERE category = ?")
            .bind(new_name)
            .bind(&old_name)
            .execute(&state.pool)
            .await;
    } else {
        sqlx::query("UPDATE categories SET sort_order = ?, image = ? WHERE name = ?")
            .bind(sort_order)
            .bind(&image)
            .bind(&old_name)
            .execute(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Failed to update category" })),
                )
            })?;
    }

    Ok(Json(json!({
        "name": new_name,
        "sort_order": sort_order,
        "image": if image.is_empty() { String::new() } else { state.config.resolve_image_url(&image) }
    })))
}

pub async fn delete_category(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(name): Path<String>,
) -> Result<StatusCode, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;
    let _ = sqlx::query("DELETE FROM categories WHERE name = ?")
        .bind(&name)
        .execute(&state.pool)
        .await;
    Ok(StatusCode::NO_CONTENT)
}

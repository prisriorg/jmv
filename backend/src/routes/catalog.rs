use axum::{
    extract::{Path, Query, State},
    http::StatusCode,
    Json,
};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};

use crate::models::{Product, ProductVariant};
use crate::state::AppState;

#[derive(Debug, Serialize)]
pub struct CategoryDto {
    pub name: String,
    pub image: String,
    pub sort_order: i64,
    pub product_count: i64,
}

#[derive(Debug, Deserialize)]
pub struct ProductQuery {
    pub category: Option<String>,
    pub q: Option<String>,
    pub sort: Option<String>,
}

pub async fn list_categories(
    State(state): State<AppState>,
) -> Result<Json<Vec<String>>, (StatusCode, Json<Value>)> {
    let rows: Vec<(String,)> =
        sqlx::query_as("SELECT name FROM categories ORDER BY sort_order ASC")
            .fetch_all(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Failed to load categories" })),
                )
            })?;
    Ok(Json(rows.into_iter().map(|(n,)| n).collect()))
}

pub async fn list_category_details(
    State(state): State<AppState>,
) -> Result<Json<Vec<CategoryDto>>, (StatusCode, Json<Value>)> {
    let rows: Vec<(String, String, i64, i64)> = sqlx::query_as(
        "SELECT c.name, COALESCE(c.image, ''), c.sort_order, COUNT(p.id)
         FROM categories c
         LEFT JOIN products p ON p.category = c.name
         GROUP BY c.name
         ORDER BY c.sort_order ASC, c.name ASC",
    )
    .fetch_all(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to load categories" })),
        )
    })?;

    Ok(Json(
        rows.into_iter()
            .map(|(name, image, sort_order, product_count)| CategoryDto {
                name,
                image: if image.is_empty() {
                    String::new()
                } else {
                    state.config.resolve_image_url(&image)
                },
                sort_order,
                product_count,
            })
            .collect(),
    ))
}

pub async fn list_products(
    State(state): State<AppState>,
    Query(query): Query<ProductQuery>,
) -> Result<Json<Vec<Product>>, (StatusCode, Json<Value>)> {
    let rows: Vec<(String, String, String, String, i64, i64, i64, String, i64, i64, String)> =
        sqlx::query_as("SELECT id, name, category, image, price, mrp, discount_pct, sku, stock, low_stock_threshold, COALESCE(images, '[]') FROM products")
            .fetch_all(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Failed to load products" })),
                )
            })?;

    let var_rows: Vec<(String, String, String, String)> =
        sqlx::query_as("SELECT product_id, name, color_hex, image FROM product_variants ORDER BY id ASC")
            .fetch_all(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Failed to load variants" })),
                )
            })?;

    let mut items: Vec<Product> = rows
        .into_iter()
        .map(|(id, name, category, image, price, mrp, discount_pct, sku, stock, low_stock_threshold, images_json)| {
            let variants = var_rows
                .iter()
                .filter(|(pid, _, _, _)| pid == &id)
                .map(|(_, vname, hex, vimg)| ProductVariant {
                    name: vname.clone(),
                    color_hex: hex.clone(),
                    image: state.config.resolve_image_url(vimg),
                })
                .collect();
            let images: Vec<String> = serde_json::from_str::<Vec<String>>(&images_json)
                .unwrap_or_default()
                .into_iter()
                .filter(|s| !s.trim().is_empty())
                .map(|s| state.config.resolve_image_url(&s))
                .collect();
            Product {
                id,
                name,
                category,
                image: state.config.resolve_image_url(&image),
                price: price as u32,
                mrp: mrp as u32,
                discount_pct: discount_pct as u32,
                sku,
                stock,
                low_stock_threshold,
                images,
                variants,
            }
        })
        .filter(|p| {
            if let Some(cat) = &query.category {
                if !cat.is_empty() && !p.category.eq_ignore_ascii_case(cat) {
                    return false;
                }
            }
            if let Some(q) = &query.q {
                let needle = q.trim().to_lowercase();
                if !needle.is_empty()
                    && !p.name.to_lowercase().contains(&needle)
                    && !p.category.to_lowercase().contains(&needle)
                {
                    return false;
                }
            }
            true
        })
        .collect();

    if let Some(sort) = query.sort.as_deref() {
        match sort {
            "price_asc" => items.sort_by_key(|p| p.price),
            "price_desc" => items.sort_by(|a, b| b.price.cmp(&a.price)),
            "discount" => items.sort_by(|a, b| b.discount_pct.cmp(&a.discount_pct)),
            _ => {}
        }
    }

    Ok(Json(items))
}

pub async fn get_product(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<Product>, (StatusCode, Json<Value>)> {
    let row: Option<(String, String, String, String, i64, i64, i64, String, i64, i64, String)> = sqlx::query_as(
        "SELECT id, name, category, image, price, mrp, discount_pct, sku, stock, low_stock_threshold, COALESCE(images, '[]') FROM products WHERE id = ?",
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

    let Some((pid, name, category, image, price, mrp, discount_pct, sku, stock, low_stock_threshold, images_json)) = row else {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Product not found" })),
        ));
    };

    let var_rows: Vec<(String, String, String)> = sqlx::query_as(
        "SELECT name, color_hex, image FROM product_variants WHERE product_id = ? ORDER BY id ASC",
    )
    .bind(&pid)
    .fetch_all(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Database error" })),
        )
    })?;

    let variants = var_rows
        .into_iter()
        .map(|(vname, hex, vimg)| ProductVariant {
            name: vname,
            color_hex: hex,
            image: state.config.resolve_image_url(&vimg),
        })
        .collect();

    let images: Vec<String> = serde_json::from_str::<Vec<String>>(&images_json)
        .unwrap_or_default()
        .into_iter()
        .filter(|s| !s.trim().is_empty())
        .map(|s| state.config.resolve_image_url(&s))
        .collect();

    Ok(Json(Product {
        id: pid,
        name,
        category,
        image: state.config.resolve_image_url(&image),
        price: price as u32,
        mrp: mrp as u32,
        discount_pct: discount_pct as u32,
        sku,
        stock,
        low_stock_threshold,
        images,
        variants,
    }))
}

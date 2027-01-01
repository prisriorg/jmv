use axum::{
    routing::{delete, get, patch, post, put},
    Router,
};

use crate::state::AppState;

pub mod addresses;
pub mod admin;
pub mod auth;
pub mod catalog;
pub mod health;
pub mod inventory;
pub mod media;
pub mod notifications;
pub mod orders;
pub mod settings;
pub mod upload;

pub fn api_router() -> Router<AppState> {
    Router::new()
        .route("/health", get(health::health))
        .route("/media/config", get(media::media_config))
        .route("/settings", get(settings::get_settings))
        .route("/admin/settings", put(settings::update_settings))
        .route("/coupons", get(admin::list_coupons))
        .route("/admin/login", post(admin::login))
        .route("/admin/logout", post(admin::logout))
        .route("/admin/upload", post(upload::upload_image))
        .route("/admin/inventory/summary", get(inventory::summary))
        .route("/admin/inventory/logs", get(inventory::list_logs))
        .route("/admin/inventory/:id/adjust", post(inventory::adjust_stock))
        .route("/admin/inventory/:id/settings", put(inventory::update_settings))
        .route("/admin/stats", get(admin::stats))
        .route("/admin/products", post(admin::create_product))
        .route(
            "/admin/products/:id",
            put(admin::update_product).delete(admin::delete_product),
        )
        .route("/admin/orders", get(admin::admin_list_orders))
        .route("/admin/orders/:id/status", patch(admin::update_order_status))
        .route("/admin/addresses", get(admin::admin_list_addresses))
        .route(
            "/admin/notifications",
            get(admin::admin_list_notifications).post(admin::create_notification),
        )
        .route(
            "/admin/coupons",
            get(admin::list_coupons).post(admin::create_coupon),
        )
        .route("/admin/coupons/:code/toggle", patch(admin::toggle_coupon))
        .route("/admin/coupons/:code", delete(admin::delete_coupon))
        .route("/admin/categories", post(admin::create_category))
        .route(
            "/admin/categories/:name",
            put(admin::update_category).delete(admin::delete_category),
        )
        .route("/auth/send-otp", post(auth::send_otp))
        .route("/auth/verify-otp", post(auth::verify_otp))
        .route("/auth/logout", post(auth::logout))
        .route("/account/delete", post(auth::delete_account))
        .route("/categories", get(catalog::list_categories))
        .route("/categories/details", get(catalog::list_category_details))
        .route("/products", get(catalog::list_products))
        .route("/products/:id", get(catalog::get_product))
        .route(
            "/addresses",
            get(addresses::list_addresses).post(addresses::create_address),
        )
        .route("/addresses/:id/default", put(addresses::set_default))
        .route("/addresses/:id", delete(addresses::delete_address))
        .route("/orders", get(orders::list_orders).post(orders::create_order))
        .route("/orders/:id", get(orders::get_order))
        .route("/orders/:id/cancel", post(orders::cancel_order))
        .route("/notifications", get(notifications::list_notifications))
        .route("/notifications/read-all", post(notifications::mark_all_read))
}

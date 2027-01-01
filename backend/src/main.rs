mod config;
mod db;
mod models;
mod routes;
mod seed;
mod state;

use std::net::SocketAddr;
use axum::{extract::DefaultBodyLimit, response::Html, routing::get, Router};
use tower_http::cors::{Any, CorsLayer};

use crate::config::Config;
use crate::state::AppState;

async fn landing_page() -> Html<&'static str> {
    Html(include_str!("../static/landing.html"))
}

async fn admin_panel() -> Html<&'static str> {
    Html(include_str!("../static/admin.html"))
}

async fn legal_page() -> Html<&'static str> {
    Html(include_str!("../static/legal.html"))
}

pub fn build_app(state: AppState) -> Router {
    let cors = CorsLayer::new()
        .allow_origin(Any)
        .allow_methods(Any)
        .allow_headers(Any);

    Router::new()
        .route("/", get(landing_page))
        .route("/admin", get(admin_panel))
        .route("/admin/", get(admin_panel))
        .route("/privacy", get(legal_page))
        .route("/terms", get(legal_page))
        .route("/returns", get(legal_page))
        .route("/delete-account", get(legal_page))
        .nest("/api", routes::api_router())
        .layer(DefaultBodyLimit::max(12 * 1024 * 1024))
        .layer(cors)
        .with_state(state)
}

#[tokio::main]
async fn main() {
    let _ = dotenvy::dotenv();
    let config = Config::from_env();
    let pool = db::init_db(&config.database_url)
        .await
        .expect("failed to initialize SQLite database");

    let addr = SocketAddr::from(([0, 0, 0, 0], config.port));
    let state = AppState::new(pool, config);
    let app = build_app(state);

    println!("JMV Rust backend listening on http://{addr}");
    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect("failed to bind TCP listener");
    axum::serve(listener, app)
        .await
        .expect("server exited unexpectedly");
}

#[cfg(test)]
mod tests {
    use super::*;
    use axum::http::HeaderMap;
    use axum::Json;
    use crate::models::{CreateOrderItem, CreateOrderRequest, VerifyOtpRequest};

    async fn test_state() -> AppState {
        let pool = db::init_db("sqlite::memory:").await.unwrap();
        let cfg = Config {
            port: 0,
            database_url: "sqlite::memory:".to_string(),
            r2_account_id: None,
            r2_bucket: "test".to_string(),
            r2_public_base_url: None,
            r2_access_key_id: None,
            r2_secret_access_key: None,
            admin_password: "test-admin-password".to_string(),
            allow_demo_otp: true,
        };
        AppState::new(pool, cfg)
    }

    async fn login_user(state: &AppState, phone: &str) -> HeaderMap {
        let Json(resp) = routes::auth::verify_otp(
            axum::extract::State(state.clone()),
            Json(VerifyOtpRequest {
                phone: phone.to_string(),
                otp: "1234".to_string(),
            }),
        )
        .await
        .unwrap();
        let mut h = HeaderMap::new();
        h.insert(
            "authorization",
            format!("Bearer {}", resp.token).parse().unwrap(),
        );
        h
    }

    fn cod_order(pid: &str, qty: u32) -> CreateOrderRequest {
        CreateOrderRequest {
            items: vec![CreateOrderItem {
                product_id: pid.to_string(),
                qty,
                size: "M".to_string(),
                color: "Maroon".to_string(),
            }],
            payment_method: "Cash on Delivery".to_string(),
            address_summary: "Test User • 9876543210 • Line 1, City - 110001".to_string(),
            coupon_code: None,
        }
    }

    #[tokio::test]
    async fn no_token_returns_401() {
        let state = test_state().await;
        let empty = HeaderMap::new();
        let r1 = routes::orders::list_orders(axum::extract::State(state.clone()), empty.clone())
            .await;
        assert_eq!(r1.unwrap_err().0, axum::http::StatusCode::UNAUTHORIZED);

        let r2 =
            routes::addresses::list_addresses(axum::extract::State(state.clone()), empty.clone())
                .await;
        assert_eq!(r2.unwrap_err().0, axum::http::StatusCode::UNAUTHORIZED);

        let r3 = routes::notifications::list_notifications(
            axum::extract::State(state.clone()),
            empty.clone(),
        )
        .await;
        assert_eq!(r3.unwrap_err().0, axum::http::StatusCode::UNAUTHORIZED);

        let r4 = routes::auth::delete_account(axum::extract::State(state), empty).await;
        assert_eq!(r4.unwrap_err().0, axum::http::StatusCode::UNAUTHORIZED);
    }

    #[tokio::test]
    async fn user_a_cannot_see_or_cancel_user_b_order() {
        let state = test_state().await;
        let h_a = login_user(&state, "9111111111").await;
        let h_b = login_user(&state, "9222222222").await;

        let (_, Json(order_b)) = routes::orders::create_order(
            axum::extract::State(state.clone()),
            h_b,
            Json(cod_order("1", 1)),
        )
        .await
        .unwrap();

        let get_res = routes::orders::get_order(
            axum::extract::State(state.clone()),
            h_a.clone(),
            axum::extract::Path(order_b.id.clone()),
        )
        .await;
        assert_eq!(get_res.unwrap_err().0, axum::http::StatusCode::NOT_FOUND);

        let cancel_res = routes::orders::cancel_order(
            axum::extract::State(state),
            h_a,
            axum::extract::Path(order_b.id),
        )
        .await;
        assert_eq!(cancel_res.unwrap_err().0, axum::http::StatusCode::NOT_FOUND);
    }

    #[tokio::test]
    async fn huge_qty_is_rejected() {
        let state = test_state().await;
        let h = login_user(&state, "9333333333").await;
        let res = routes::orders::create_order(
            axum::extract::State(state),
            h,
            Json(cod_order("1", 9999)),
        )
        .await;
        assert_eq!(res.unwrap_err().0, axum::http::StatusCode::BAD_REQUEST);
    }

    #[tokio::test]
    async fn cancelling_twice_restores_stock_once() {
        let state = test_state().await;
        let h = login_user(&state, "9444444444").await;

        let (before,): (i64,) = sqlx::query_as("SELECT stock FROM products WHERE id = '1'")
            .fetch_one(&state.pool)
            .await
            .unwrap();

        let (_, Json(order)) = routes::orders::create_order(
            axum::extract::State(state.clone()),
            h.clone(),
            Json(cod_order("1", 3)),
        )
        .await
        .unwrap();

        let (after_order,): (i64,) = sqlx::query_as("SELECT stock FROM products WHERE id = '1'")
            .fetch_one(&state.pool)
            .await
            .unwrap();
        assert_eq!(after_order, before - 3);

        let first_cancel = routes::orders::cancel_order(
            axum::extract::State(state.clone()),
            h.clone(),
            axum::extract::Path(order.id.clone()),
        )
        .await;
        assert!(first_cancel.is_ok());

        let second_cancel = routes::orders::cancel_order(
            axum::extract::State(state.clone()),
            h,
            axum::extract::Path(order.id),
        )
        .await;
        assert_eq!(second_cancel.unwrap_err().0, axum::http::StatusCode::CONFLICT);

        let (final_stock,): (i64,) = sqlx::query_as("SELECT stock FROM products WHERE id = '1'")
            .fetch_one(&state.pool)
            .await
            .unwrap();
        assert_eq!(final_stock, before);
    }

    #[tokio::test]
    async fn ordering_works_after_account_delete() {
        let state = test_state().await;
        let h1 = login_user(&state, "9555555555").await;

        let (_, Json(o1)) = routes::orders::create_order(
            axum::extract::State(state.clone()),
            h1.clone(),
            Json(cod_order("1", 1)),
        )
        .await
        .unwrap();

        let del = routes::auth::delete_account(axum::extract::State(state.clone()), h1).await;
        assert!(del.is_ok());

        let h2 = login_user(&state, "9555555555").await;
        let (_, Json(o2)) = routes::orders::create_order(
            axum::extract::State(state),
            h2,
            Json(cod_order("1", 1)),
        )
        .await
        .unwrap();
        assert_ne!(o1.id, o2.id);
    }
}

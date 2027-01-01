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

#[tokio::main]
async fn main() {
    let _ = dotenvy::dotenv();
    let config = Config::from_env();
    let pool = db::init_db(&config.database_url)
        .await
        .expect("failed to initialize SQLite database");

    let addr = SocketAddr::from(([0, 0, 0, 0], config.port));
    let state = AppState::new(pool, config);

    let cors = CorsLayer::new()
        .allow_origin(Any)
        .allow_methods(Any)
        .allow_headers(Any);

    let app = Router::new()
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
        .with_state(state);

    println!("JMV Rust backend listening on http://{addr}");
    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect("failed to bind TCP listener");
    axum::serve(listener, app)
        .await
        .expect("server exited unexpectedly");
}

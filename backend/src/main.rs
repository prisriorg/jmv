mod config;
mod db;
mod models;
mod routes;
mod seed;
mod state;

use std::net::SocketAddr;
use axum::{response::Html, routing::get, Router};
use tower_http::cors::{Any, CorsLayer};

use crate::config::Config;
use crate::state::AppState;

async fn admin_panel() -> Html<&'static str> {
    Html(include_str!("../static/admin.html"))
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
        .route("/", get(admin_panel))
        .route("/admin", get(admin_panel))
        .route("/admin/", get(admin_panel))
        .nest("/api", routes::api_router())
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

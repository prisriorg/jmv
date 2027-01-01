use axum::{extract::State, Json};
use serde_json::{json, Value};

use crate::state::AppState;

/// Reports Cloudflare R2 media configuration status without exposing secrets.
pub async fn media_config(State(state): State<AppState>) -> Json<Value> {
    Json(json!({
        "provider": "cloudflare-r2",
        "bucket": state.config.r2_bucket,
        "public_base_url": state.config.r2_public_base_url,
        "r2_enabled": state.config.r2_public_base_url.is_some()
    }))
}

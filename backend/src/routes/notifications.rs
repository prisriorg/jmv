use axum::{extract::State, http::StatusCode, Json};
use serde_json::{json, Value};

use crate::models::AppNotification;
use crate::state::AppState;

pub async fn list_notifications(
    State(state): State<AppState>,
) -> Result<Json<Vec<AppNotification>>, (StatusCode, Json<Value>)> {
    let rows: Vec<(String, String, String, String, i64)> = sqlx::query_as(
        "SELECT id, title, body, time, is_read FROM notifications ORDER BY rowid DESC",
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
            .map(|(id, title, body, time, is_read)| AppNotification {
                id,
                title,
                body,
                time,
                is_read: is_read != 0,
            })
            .collect(),
    ))
}

pub async fn mark_all_read(State(state): State<AppState>) -> StatusCode {
    match sqlx::query("UPDATE notifications SET is_read = 1")
        .execute(&state.pool)
        .await
    {
        Ok(_) => StatusCode::NO_CONTENT,
        Err(_) => StatusCode::INTERNAL_SERVER_ERROR,
    }
}

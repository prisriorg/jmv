use axum::{
    extract::State,
    http::{HeaderMap, StatusCode},
    Json,
};
use serde_json::{json, Value};

use crate::models::AppNotification;
use crate::routes::auth::require_user;
use crate::state::AppState;

/// Returns broadcast notifications (user_id = '') plus this user's own notifications,
/// with read state tracked per user in `notification_reads`.
pub async fn list_notifications(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Vec<AppNotification>>, (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;

    let rows: Vec<(String, String, String, String, i64)> = sqlx::query_as(
        "SELECT n.id, n.title, n.body, n.time,
                CASE WHEN nr.notification_id IS NOT NULL THEN 1 ELSE 0 END AS user_read
         FROM notifications n
         LEFT JOIN notification_reads nr
           ON nr.notification_id = n.id AND nr.user_id = ?
         WHERE n.user_id = '' OR n.user_id = ?
         ORDER BY n.rowid DESC",
    )
    .bind(&user_id)
    .bind(&user_id)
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

pub async fn mark_all_read(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<StatusCode, (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;

    sqlx::query(
        "INSERT OR IGNORE INTO notification_reads (user_id, notification_id)
         SELECT ?, id FROM notifications WHERE user_id = '' OR user_id = ?",
    )
    .bind(&user_id)
    .bind(&user_id)
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to mark notifications read" })),
        )
    })?;

    Ok(StatusCode::NO_CONTENT)
}

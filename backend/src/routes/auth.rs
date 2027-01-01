use axum::{
    extract::State,
    http::{HeaderMap, StatusCode},
    Json,
};
use rand::RngCore;
use serde_json::{json, Value};
use sqlx::SqlitePool;

use crate::models::{SendOtpRequest, VerifyOtpRequest, VerifyOtpResponse};
use crate::state::AppState;

pub const USER_SESSION_TTL_SECS: i64 = 30 * 24 * 60 * 60; // 30 days

pub fn random_token(prefix: &str) -> String {
    let mut bytes = [0u8; 32];
    rand::rngs::OsRng.fill_bytes(&mut bytes);
    format!("{prefix}-{}", hex::encode(bytes))
}

pub fn now_unix() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_secs() as i64)
        .unwrap_or(0)
}

pub fn extract_bearer_token(headers: &HeaderMap) -> Option<&str> {
    headers
        .get("authorization")
        .and_then(|v| v.to_str().ok())
        .and_then(|s| s.strip_prefix("Bearer "))
        .map(str::trim)
        .filter(|s| !s.is_empty())
}

/// Validates the user session token and returns the authenticated user_id (10-digit phone).
pub async fn require_user(
    state: &AppState,
    headers: &HeaderMap,
) -> Result<String, (StatusCode, Json<Value>)> {
    let Some(token) = extract_bearer_token(headers) else {
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Authentication required" })),
        ));
    };

    let now = now_unix();
    let row: Option<(String, i64)> =
        sqlx::query_as("SELECT user_id, expires_at FROM user_sessions WHERE token = ?")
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
        Some((user_id, expires_at)) if expires_at > now => Ok(user_id),
        Some(_) => {
            let _ = sqlx::query("DELETE FROM user_sessions WHERE token = ?")
                .bind(token)
                .execute(&state.pool)
                .await;
            Err((
                StatusCode::UNAUTHORIZED,
                Json(json!({ "error": "Session expired" })),
            ))
        }
        None => Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Invalid session" })),
        )),
    }
}

/// Single pluggable OTP verification point so a real SMS provider can be dropped in later.
pub async fn verify_otp_code(
    pool: &SqlitePool,
    phone: &str,
    otp: &str,
    allow_demo_otp: bool,
) -> Result<bool, sqlx::Error> {
    if allow_demo_otp && otp == "1234" {
        return Ok(true);
    }

    let saved: Option<(String,)> = sqlx::query_as("SELECT code FROM otp_codes WHERE phone = ?")
        .bind(phone)
        .fetch_optional(pool)
        .await?;

    Ok(saved.map(|(code,)| code == otp).unwrap_or(false))
}

pub async fn send_otp(
    State(state): State<AppState>,
    Json(payload): Json<SendOtpRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let digits = payload.phone.trim();
    if digits.len() != 10 || !digits.chars().all(|c| c.is_ascii_digit()) {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter a valid 10-digit mobile number" })),
        ));
    }

    let code = if state.config.allow_demo_otp {
        "1234".to_string()
    } else {
        let mut buf = [0u8; 4];
        rand::rngs::OsRng.fill_bytes(&mut buf);
        let n = (u32::from_be_bytes(buf) % 9000) + 1000;
        n.to_string()
    };

    sqlx::query(
        "INSERT INTO otp_codes (phone, code) VALUES (?, ?)
         ON CONFLICT(phone) DO UPDATE SET code = excluded.code",
    )
    .bind(digits)
    .bind(&code)
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to store OTP" })),
        )
    })?;

    if state.config.allow_demo_otp {
        Ok(Json(json!({
            "message": "OTP sent successfully",
            "phone": format!("+91 {digits}"),
            "demo_otp": code
        })))
    } else {
        Ok(Json(json!({
            "message": "OTP sent successfully",
            "phone": format!("+91 {digits}")
        })))
    }
}

pub async fn verify_otp(
    State(state): State<AppState>,
    Json(payload): Json<VerifyOtpRequest>,
) -> Result<Json<VerifyOtpResponse>, (StatusCode, Json<Value>)> {
    let digits = payload.phone.trim();
    let otp = payload.otp.trim();

    if digits.len() != 10 || !digits.chars().all(|c| c.is_ascii_digit()) {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter a valid 10-digit mobile number" })),
        ));
    }
    if otp.len() != 4 || !otp.chars().all(|c| c.is_ascii_digit()) {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter a valid 4-digit OTP" })),
        ));
    }

    let valid = verify_otp_code(&state.pool, digits, otp, state.config.allow_demo_otp)
        .await
        .map_err(|_| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;

    if !valid {
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Invalid OTP" })),
        ));
    }

    let _ = sqlx::query("DELETE FROM otp_codes WHERE phone = ?")
        .bind(digits)
        .execute(&state.pool)
        .await;

    let token = random_token("jmv-usr");
    let created_at = now_unix();
    let expires_at = created_at + USER_SESSION_TTL_SECS;

    sqlx::query(
        "INSERT INTO user_sessions (token, user_id, created_at, expires_at) VALUES (?, ?, ?, ?)",
    )
    .bind(&token)
    .bind(digits)
    .bind(created_at)
    .bind(expires_at)
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to create session" })),
        )
    })?;

    Ok(Json(VerifyOtpResponse {
        token,
        phone: format!("+91 {digits}"),
    }))
}

pub async fn logout(State(state): State<AppState>, headers: HeaderMap) -> StatusCode {
    if let Some(token) = extract_bearer_token(&headers) {
        let _ = sqlx::query("DELETE FROM user_sessions WHERE token = ?")
            .bind(token)
            .execute(&state.pool)
            .await;
    }
    StatusCode::NO_CONTENT
}

/// Identifies the user strictly from the session token and deletes their account
/// and associated data inside a single transaction.
pub async fn delete_account(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user(&state, &headers).await?;

    let mut tx = state.pool.begin().await.map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to start deletion transaction" })),
        )
    })?;

    let run = async {
        sqlx::query("DELETE FROM otp_codes WHERE phone = ?")
            .bind(&user_id)
            .execute(&mut *tx)
            .await?;
        sqlx::query("DELETE FROM user_sessions WHERE user_id = ?")
            .bind(&user_id)
            .execute(&mut *tx)
            .await?;
        sqlx::query("DELETE FROM notification_reads WHERE user_id = ?")
            .bind(&user_id)
            .execute(&mut *tx)
            .await?;
        sqlx::query("DELETE FROM notifications WHERE user_id = ?")
            .bind(&user_id)
            .execute(&mut *tx)
            .await?;
        sqlx::query("DELETE FROM addresses WHERE user_id = ?")
            .bind(&user_id)
            .execute(&mut *tx)
            .await?;
        sqlx::query(
            "DELETE FROM order_items WHERE order_id IN (SELECT id FROM orders WHERE user_id = ?)",
        )
        .bind(&user_id)
        .execute(&mut *tx)
        .await?;
        sqlx::query("DELETE FROM orders WHERE user_id = ?")
            .bind(&user_id)
            .execute(&mut *tx)
            .await?;
        Ok::<(), sqlx::Error>(())
    }
    .await;

    if run.is_err() {
        let _ = tx.rollback().await;
        return Err((
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to delete account data" })),
        ));
    }

    tx.commit().await.map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to commit account deletion" })),
        )
    })?;

    Ok(Json(json!({ "deleted": true })))
}

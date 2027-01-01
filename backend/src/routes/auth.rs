use axum::{extract::State, http::StatusCode, Json};
use serde_json::{json, Value};

use crate::models::{SendOtpRequest, SendOtpResponse, VerifyOtpRequest, VerifyOtpResponse};
use crate::state::AppState;

pub async fn send_otp(
    State(state): State<AppState>,
    Json(payload): Json<SendOtpRequest>,
) -> Result<Json<SendOtpResponse>, (StatusCode, Json<Value>)> {
    let digits = payload.phone.trim();
    if digits.len() != 10 || !digits.chars().all(|c| c.is_ascii_digit()) {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter a valid 10-digit mobile number" })),
        ));
    }

    let demo_otp = "1234".to_string();
    sqlx::query(
        "INSERT INTO otp_codes (phone, code) VALUES (?, ?)
         ON CONFLICT(phone) DO UPDATE SET code = excluded.code",
    )
    .bind(digits)
    .bind(&demo_otp)
    .execute(&state.pool)
    .await
    .map_err(|_| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Failed to store OTP" })),
        )
    })?;

    Ok(Json(SendOtpResponse {
        message: "OTP sent successfully".to_string(),
        phone: format!("+91 {digits}"),
        demo_otp,
    }))
}

pub async fn verify_otp(
    State(state): State<AppState>,
    Json(payload): Json<VerifyOtpRequest>,
) -> Result<Json<VerifyOtpResponse>, (StatusCode, Json<Value>)> {
    let digits = payload.phone.trim();
    let otp = payload.otp.trim();

    if otp.len() != 4 || !otp.chars().all(|c| c.is_ascii_digit()) {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter a valid 4-digit OTP" })),
        ));
    }

    let saved: Option<(String,)> =
        sqlx::query_as("SELECT code FROM otp_codes WHERE phone = ?")
            .bind(digits)
            .fetch_optional(&state.pool)
            .await
            .map_err(|_| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": "Database error" })),
                )
            })?;

    let valid = saved
        .map(|(code,)| code == otp || otp == "1234")
        .unwrap_or(otp == "1234");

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

    Ok(Json(VerifyOtpResponse {
        token: format!("jmv-demo-token-{digits}"),
        phone: format!("+91 {digits}"),
    }))
}

#[derive(serde::Deserialize)]
pub struct DeleteAccountRequest {
    pub phone: String,
}

pub async fn delete_account(
    State(state): State<AppState>,
    Json(payload): Json<DeleteAccountRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let digits: String = payload
        .phone
        .chars()
        .filter(|c| c.is_ascii_digit())
        .collect();
    let tail = if digits.len() >= 10 {
        &digits[digits.len() - 10..]
    } else {
        digits.as_str()
    };
    if tail.len() != 10 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Valid phone number is required" })),
        ));
    }

    let pattern = format!("%{tail}%");

    let _ = sqlx::query("DELETE FROM otp_codes WHERE phone = ?")
        .bind(tail)
        .execute(&state.pool)
        .await;

    let _ = sqlx::query("DELETE FROM addresses WHERE phone LIKE ?")
        .bind(&pattern)
        .execute(&state.pool)
        .await;

    let _ = sqlx::query("DELETE FROM order_items WHERE order_id IN (SELECT id FROM orders WHERE address_summary LIKE ?)")
        .bind(&pattern)
        .execute(&state.pool)
        .await;

    let _ = sqlx::query("DELETE FROM orders WHERE address_summary LIKE ?")
        .bind(&pattern)
        .execute(&state.pool)
        .await;

    Ok(Json(json!({ "deleted": true })))
}

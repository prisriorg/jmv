use axum::{
    extract::State,
    http::{HeaderMap, StatusCode},
    Json,
};
use base64::{engine::general_purpose::STANDARD as BASE64, Engine};
use chrono::Utc;
use hmac::{Hmac, Mac};
use serde::Deserialize;
use serde_json::{json, Value};
use sha2::{Digest, Sha256};

use crate::routes::admin::require_admin;
use crate::state::AppState;

type HmacSha256 = Hmac<Sha256>;

#[derive(Debug, Deserialize)]
pub struct UploadImageRequest {
    pub filename: String,
    pub data_base64: String,
    #[serde(default)]
    pub content_type: Option<String>,
}

fn hmac_sha256(key: &[u8], data: &[u8]) -> Vec<u8> {
    let mut mac = HmacSha256::new_from_slice(key).expect("HMAC accepts any key length");
    mac.update(data);
    mac.finalize().into_bytes().to_vec()
}

fn sha256_hex(data: &[u8]) -> String {
    let mut hasher = Sha256::new();
    hasher.update(data);
    hex::encode(hasher.finalize())
}

fn sanitize_stem(name: &str) -> String {
    let stem = name
        .rsplit_once('.')
        .map(|(s, _)| s)
        .unwrap_or(name);
    let cleaned: String = stem
        .chars()
        .map(|c| if c.is_ascii_alphanumeric() { c.to_ascii_lowercase() } else { '-' })
        .collect();
    let trimmed = cleaned.trim_matches('-');
    if trimmed.is_empty() { "item".to_string() } else { trimmed.chars().take(36).collect() }
}

/// Uploads a live-transcoded WebP image straight to Cloudflare R2 via AWS SigV4.
pub async fn upload_image(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<UploadImageRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    require_admin(&state, &headers).await?;

    let (Some(account_id), Some(access_key), Some(secret_key), Some(public_base)) = (
        state.config.r2_account_id.as_deref(),
        state.config.r2_access_key_id.as_deref(),
        state.config.r2_secret_access_key.as_deref(),
        state.config.r2_public_base_url.as_deref(),
    ) else {
        return Err((
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": "Image storage is not configured" })),
        ));
    };

    let raw_b64 = payload
        .data_base64
        .split_once(',')
        .map(|(_, data)| data)
        .unwrap_or(&payload.data_base64);

    let bytes = BASE64.decode(raw_b64.trim()).map_err(|_| {
        (
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Invalid image data" })),
        )
    })?;

    if bytes.is_empty() || bytes.len() > 8 * 1024 * 1024 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Image must be under 8 MB" })),
        ));
    }

    let now = Utc::now();
    let amz_date = now.format("%Y%m%dT%H%M%SZ").to_string();
    let date_stamp = now.format("%Y%m%d").to_string();
    let ts_ms = now.timestamp_millis();
    let stem = sanitize_stem(&payload.filename);
    let content_type = payload
        .content_type
        .as_deref()
        .unwrap_or("image/webp");
    let ext = if content_type.contains("webp") {
        "webp"
    } else if content_type.contains("png") {
        "png"
    } else {
        "jpg"
    };
    let object_key = format!("products/{ts_ms}-{stem}.{ext}");
    let bucket = &state.config.r2_bucket;
    let host = format!("{account_id}.r2.cloudflarestorage.com");
    let canonical_uri = format!("/{bucket}/{object_key}");
    let endpoint = format!("https://{host}{canonical_uri}");
    let cache_control = "public, max-age=31536000, immutable";

    let payload_hash = sha256_hex(&bytes);
    let canonical_headers = format!(
        "cache-control:{cache_control}\ncontent-type:{content_type}\nhost:{host}\nx-amz-content-sha256:{payload_hash}\nx-amz-date:{amz_date}\n"
    );
    let signed_headers = "cache-control;content-type;host;x-amz-content-sha256;x-amz-date";
    let canonical_request = format!(
        "PUT\n{canonical_uri}\n\n{canonical_headers}\n{signed_headers}\n{payload_hash}"
    );

    let scope = format!("{date_stamp}/auto/s3/aws4_request");
    let string_to_sign = format!(
        "AWS4-HMAC-SHA256\n{amz_date}\n{scope}\n{}",
        sha256_hex(canonical_request.as_bytes())
    );

    let k_date = hmac_sha256(format!("AWS4{secret_key}").as_bytes(), date_stamp.as_bytes());
    let k_region = hmac_sha256(&k_date, b"auto");
    let k_service = hmac_sha256(&k_region, b"s3");
    let k_signing = hmac_sha256(&k_service, b"aws4_request");
    let signature = hex::encode(hmac_sha256(&k_signing, string_to_sign.as_bytes()));

    let auth_header = format!(
        "AWS4-HMAC-SHA256 Credential={access_key}/{scope}, SignedHeaders={signed_headers}, Signature={signature}"
    );

    let client = reqwest::Client::new();
    let res = client
        .put(&endpoint)
        .header("Host", &host)
        .header("Content-Type", content_type)
        .header("Cache-Control", cache_control)
        .header("x-amz-content-sha256", &payload_hash)
        .header("x-amz-date", &amz_date)
        .header("Authorization", auth_header)
        .body(bytes.clone())
        .send()
        .await
        .map_err(|_| {
            (
                StatusCode::BAD_GATEWAY,
                Json(json!({ "error": "Failed to upload image" })),
            )
        })?;

    if !res.status().is_success() {
        return Err((
            StatusCode::BAD_GATEWAY,
            Json(json!({ "error": format!("Storage rejected upload ({})", res.status()) })),
        ));
    }

    let public_url = format!("{public_base}/{object_key}");
    Ok(Json(json!({
        "url": public_url,
        "size": bytes.len(),
        "content_type": content_type
    })))
}

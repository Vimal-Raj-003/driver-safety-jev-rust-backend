use crate::AppState;
use axum::{
    extract::{Query, State},
    http::{HeaderMap, StatusCode},
    Json,
};
use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use sqlx::FromRow;
use std::sync::Arc;

#[derive(Debug, Clone, Serialize, FromRow)]
pub struct AppRemoteConfigRow {
    pub singleton_key: String,
    pub config_version: i32,
    pub app_title: String,
    pub primary_color_hex: String,
    pub accent_color_hex: String,
    pub live_banner_enabled: bool,
    pub live_banner_title: String,
    pub live_banner_message: String,
    pub live_banner_type: String,
    pub drowsiness_alert_subtitle: String,
    pub distraction_alert_subtitle: String,
    pub sos_countdown_sec: i32,
    pub speed_limit_day_kmh: i32,
    pub speed_limit_night_kmh: i32,
    pub voice_guidance_enabled: bool,
    pub audio_warnings_enabled: bool,
    pub auto_accident_detection: bool,
    pub night_amber_ring_enabled: bool,
    pub maintenance_mode: bool,
    pub latest_app_version: String,
    pub min_supported_version: String,
    pub apk_download_url: String,
    pub release_notes: String,
    pub ota_channel: String,
    pub updated_at: DateTime<Utc>,
}

#[derive(Debug, Deserialize)]
pub struct AppConfigQuery {
    pub client_version: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct UpdateAppConfigRequest {
    pub app_title: Option<String>,
    pub primary_color_hex: Option<String>,
    pub accent_color_hex: Option<String>,
    pub live_banner_enabled: Option<bool>,
    pub live_banner_title: Option<String>,
    pub live_banner_message: Option<String>,
    pub live_banner_type: Option<String>,
    pub drowsiness_alert_subtitle: Option<String>,
    pub distraction_alert_subtitle: Option<String>,
    pub sos_countdown_sec: Option<i32>,
    pub speed_limit_day_kmh: Option<i32>,
    pub speed_limit_night_kmh: Option<i32>,
    pub voice_guidance_enabled: Option<bool>,
    pub audio_warnings_enabled: Option<bool>,
    pub auto_accident_detection: Option<bool>,
    pub night_amber_ring_enabled: Option<bool>,
    pub maintenance_mode: Option<bool>,
    pub latest_app_version: Option<String>,
    pub min_supported_version: Option<String>,
    pub apk_download_url: Option<String>,
    pub release_notes: Option<String>,
    pub ota_channel: Option<String>,
}

fn parse_semver_tuple(ver: &str) -> (u32, u32, u32) {
    let clean = ver
        .trim()
        .trim_start_matches('v')
        .split('+')
        .next()
        .unwrap_or("0.0.0")
        .split('-')
        .next()
        .unwrap_or("0.0.0");
    let mut parts = clean.split('.').map(|p| p.parse::<u32>().unwrap_or(0));
    (
        parts.next().unwrap_or(0),
        parts.next().unwrap_or(0),
        parts.next().unwrap_or(0),
    )
}

fn is_version_lower(current: &str, target: &str) -> bool {
    parse_semver_tuple(current) < parse_semver_tuple(target)
}

fn constant_time_eq(a: &[u8], b: &[u8]) -> bool {
    if a.len() != b.len() {
        return false;
    }
    let mut diff = 0u8;
    for (x, y) in a.iter().zip(b.iter()) {
        diff |= x ^ y;
    }
    diff == 0
}

fn format_config_payload(row: &AppRemoteConfigRow, client_version: Option<&str>) -> Value {
    let client_ver = client_version.unwrap_or(&row.latest_app_version);
    let force_update_required = is_version_lower(client_ver, &row.min_supported_version);
    let soft_update_available =
        force_update_required || is_version_lower(client_ver, &row.latest_app_version);

    json!({
        "config_version": row.config_version,
        "updated_at": row.updated_at,
        "theme": {
            "app_title": row.app_title,
            "primary_color_hex": row.primary_color_hex,
            "accent_color_hex": row.accent_color_hex,
        },
        "banner": {
            "enabled": row.live_banner_enabled,
            "title": row.live_banner_title,
            "message": row.live_banner_message,
            "type": row.live_banner_type,
        },
        "texts": {
            "drowsiness_alert_subtitle": row.drowsiness_alert_subtitle,
            "distraction_alert_subtitle": row.distraction_alert_subtitle,
        },
        "safety_tuning": {
            "sos_countdown_sec": row.sos_countdown_sec,
            "speed_limit_day_kmh": row.speed_limit_day_kmh,
            "speed_limit_night_kmh": row.speed_limit_night_kmh,
        },
        "feature_flags": {
            "voice_guidance_enabled": row.voice_guidance_enabled,
            "audio_warnings_enabled": row.audio_warnings_enabled,
            "auto_accident_detection": row.auto_accident_detection,
            "night_amber_ring_enabled": row.night_amber_ring_enabled,
            "maintenance_mode": row.maintenance_mode,
        },
        "ota_update": {
            "client_version": client_ver,
            "latest_app_version": row.latest_app_version,
            "min_supported_version": row.min_supported_version,
            "soft_update_available": soft_update_available,
            "force_update_required": force_update_required,
            "apk_download_url": row.apk_download_url,
            "release_notes": row.release_notes,
            "ota_channel": row.ota_channel,
        }
    })
}

/// GET /api/app-config?client_version=1.0.0
/// Server-Driven UI + Live Feature Flag + OTA Version Check polled by Flutter & Web clients.
pub async fn get_app_config(
    State(state): State<Arc<AppState>>,
    Query(query): Query<AppConfigQuery>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let row: AppRemoteConfigRow = sqlx::query_as::<_, AppRemoteConfigRow>(
        "SELECT * FROM app_remote_config WHERE singleton_key = 'global'",
    )
    .fetch_one(&state.pool)
    .await
    .map_err(|e| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": format!("Failed to read app config: {}", e) })),
        )
    })?;

    Ok(Json(format_config_payload(
        &row,
        query.client_version.as_deref(),
    )))
}

/// PUT /api/app-config
/// Instant live update endpoint (requires `x-admin-key` matching `ADMIN_CONFIG_KEY` env var).
pub async fn update_app_config(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Json(req): Json<UpdateAppConfigRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let configured_key = state.config.admin_config_key.as_deref().ok_or_else(|| {
        (
            StatusCode::SERVICE_UNAVAILABLE,
            Json(json!({
                "error": "ADMIN_CONFIG_KEY is not configured on the server."
            })),
        )
    })?;

    let provided_key = headers
        .get("x-admin-key")
        .and_then(|v| v.to_str().ok())
        .unwrap_or("");

    if !constant_time_eq(provided_key.as_bytes(), configured_key.as_bytes()) {
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Invalid or missing x-admin-key header." })),
        ));
    }

    let current: AppRemoteConfigRow = sqlx::query_as::<_, AppRemoteConfigRow>(
        "SELECT * FROM app_remote_config WHERE singleton_key = 'global'",
    )
    .fetch_one(&state.pool)
    .await
    .map_err(|e| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": format!("Database error: {}", e) })),
        )
    })?;

    let sos_sec = req
        .sos_countdown_sec
        .unwrap_or(current.sos_countdown_sec)
        .clamp(5, 60);
    let day_speed = req
        .speed_limit_day_kmh
        .unwrap_or(current.speed_limit_day_kmh)
        .clamp(40, 160);
    let night_speed = req
        .speed_limit_night_kmh
        .unwrap_or(current.speed_limit_night_kmh)
        .clamp(30, 140);

    let updated: AppRemoteConfigRow = sqlx::query_as::<_, AppRemoteConfigRow>(
        r#"
        UPDATE app_remote_config
        SET config_version = config_version + 1,
            app_title = $1,
            primary_color_hex = $2,
            accent_color_hex = $3,
            live_banner_enabled = $4,
            live_banner_title = $5,
            live_banner_message = $6,
            live_banner_type = $7,
            drowsiness_alert_subtitle = $8,
            distraction_alert_subtitle = $9,
            sos_countdown_sec = $10,
            speed_limit_day_kmh = $11,
            speed_limit_night_kmh = $12,
            voice_guidance_enabled = $13,
            audio_warnings_enabled = $14,
            auto_accident_detection = $15,
            night_amber_ring_enabled = $16,
            maintenance_mode = $17,
            latest_app_version = $18,
            min_supported_version = $19,
            apk_download_url = $20,
            release_notes = $21,
            ota_channel = $22,
            updated_at = NOW()
        WHERE singleton_key = 'global'
        RETURNING *
        "#,
    )
    .bind(req.app_title.unwrap_or(current.app_title))
    .bind(req.primary_color_hex.unwrap_or(current.primary_color_hex))
    .bind(req.accent_color_hex.unwrap_or(current.accent_color_hex))
    .bind(req.live_banner_enabled.unwrap_or(current.live_banner_enabled))
    .bind(req.live_banner_title.unwrap_or(current.live_banner_title))
    .bind(req.live_banner_message.unwrap_or(current.live_banner_message))
    .bind(req.live_banner_type.unwrap_or(current.live_banner_type))
    .bind(
        req.drowsiness_alert_subtitle
            .unwrap_or(current.drowsiness_alert_subtitle),
    )
    .bind(
        req.distraction_alert_subtitle
            .unwrap_or(current.distraction_alert_subtitle),
    )
    .bind(sos_sec)
    .bind(day_speed)
    .bind(night_speed)
    .bind(
        req.voice_guidance_enabled
            .unwrap_or(current.voice_guidance_enabled),
    )
    .bind(
        req.audio_warnings_enabled
            .unwrap_or(current.audio_warnings_enabled),
    )
    .bind(
        req.auto_accident_detection
            .unwrap_or(current.auto_accident_detection),
    )
    .bind(
        req.night_amber_ring_enabled
            .unwrap_or(current.night_amber_ring_enabled),
    )
    .bind(req.maintenance_mode.unwrap_or(current.maintenance_mode))
    .bind(req.latest_app_version.unwrap_or(current.latest_app_version))
    .bind(
        req.min_supported_version
            .unwrap_or(current.min_supported_version),
    )
    .bind(req.apk_download_url.unwrap_or(current.apk_download_url))
    .bind(req.release_notes.unwrap_or(current.release_notes))
    .bind(req.ota_channel.unwrap_or(current.ota_channel))
    .fetch_one(&state.pool)
    .await
    .map_err(|e| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": format!("Failed to update app config: {}", e) })),
        )
    })?;

    Ok(Json(json!({
        "ok": true,
        "message": "Live app configuration updated. All connected apps will sync automatically.",
        "config": format_config_payload(&updated, None)
    })))
}

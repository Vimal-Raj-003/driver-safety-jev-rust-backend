use crate::handlers::{
    app_config, dashboard, jev, mobile_preview, sos, trip, user, voice, whatsapp_auth,
};
use crate::safety::evaluate_safety;
use crate::AppState;
use axum::{
    extract::{Query, State},
    http::{header, StatusCode},
    response::IntoResponse,
    routing::{delete, get, post},
    Json, Router,
};
use serde::Deserialize;
use serde_json::{json, Value};
use std::sync::Arc;

#[derive(Debug, Deserialize)]
pub struct SafetyQuery {
    pub speed_kmh: Option<f64>,
    pub lux: Option<f64>,
    pub hour: Option<u32>,
}

async fn asset_logo() -> impl IntoResponse {
    (
        StatusCode::OK,
        [(header::CONTENT_TYPE, "image/jpeg")],
        include_bytes!("../assets/images/driveguard_logo.jpg").as_slice(),
    )
}

async fn asset_hero_sedan() -> impl IntoResponse {
    (
        StatusCode::OK,
        [(header::CONTENT_TYPE, "image/jpeg")],
        include_bytes!("../assets/images/hero_sedan_front.jpg").as_slice(),
    )
}

async fn asset_highway_rear() -> impl IntoResponse {
    (
        StatusCode::OK,
        [(header::CONTENT_TYPE, "image/jpeg")],
        include_bytes!("../assets/images/highway_car_rear.jpg").as_slice(),
    )
}

async fn health_check(State(state): State<Arc<AppState>>) -> Json<Value> {
    let db_ok = sqlx::query("SELECT 1").execute(&state.pool).await.is_ok();
    Json(json!({
        "status": if db_ok { "ok" } else { "degraded" },
        "service": "driver-safety-rust-backend",
        "database_connected": db_ok,
        "driveguard_mobile_app_url": format!("{}/app", state.config.public_base_url),
        "features": [
            "driveguard_ui_integrated",
            "jwt_auth",
            "driver_deep_focus_seat_lock",
            "anti_false_sleep_head_turn_occlusion_guard",
            "one_minute_backward_head_turn_forward_alarm",
            "multi_signal_biometric_rules_ear_mar_perclos_pitch",
            "jev_closed_loop_beep_awake_reset_and_family_sos",
            "morning_vs_night_strict_safety",
            "vision_mode_glare_guard_215",
            "live_speed_monitoring",
            "auto_family_call_and_112_sos",
            "offline_blackbox_queue_sync",
            "dead_zone_signal_lost_watchdog",
            "live_family_openstreetmap_dashboard",
            "server_driven_ui_and_ota_config"
        ]
    }))
}

async fn evaluate_safety_preview(Query(q): Query<SafetyQuery>) -> Json<Value> {
    let rules = evaluate_safety(q.speed_kmh.unwrap_or(0.0), q.lux, q.hour);
    Json(json!(rules))
}

pub fn create_router(state: Arc<AppState>) -> Router {
    Router::new()
        // DriveGuard UI + Embedded DriveGuard Image Assets
        .route("/", get(mobile_preview::mobile_app_simulator_page))
        .route("/app", get(mobile_preview::mobile_app_simulator_page))
        .route("/live-cam", get(mobile_preview::mobile_app_simulator_page))
        .route("/assets/images/driveguard_logo.jpg", get(asset_logo))
        .route("/assets/images/hero_sedan_front.jpg", get(asset_hero_sedan))
        .route("/assets/images/highway_car_rear.jpg", get(asset_highway_rear))
        .route("/health", get(health_check))
        .route(
            "/api/app-config",
            get(app_config::get_app_config).put(app_config::update_app_config),
        )
        .route("/api/safety/evaluate", get(evaluate_safety_preview))
        // Auth & Driver Emergency Profile (WhatsApp OTP + Email SES OTP + Zero-Default Profiles)
        .route("/whatsapp-link", get(whatsapp_auth::whatsapp_sender_link_page))
        .route("/api/auth/whatsapp/status", get(whatsapp_auth::whatsapp_sender_status))
        .route("/api/auth/whatsapp/pair-sender", post(whatsapp_auth::pair_configured_whatsapp_sender))
        .route("/api/auth/phone/direct", post(whatsapp_auth::direct_phone_auth))
        .route("/api/auth/whatsapp/send-otp", post(whatsapp_auth::send_whatsapp_otp))
        .route("/api/auth/whatsapp/verify-otp", post(whatsapp_auth::verify_whatsapp_otp))
        .route("/api/auth/email/send-otp", post(whatsapp_auth::send_email_otp))
        .route("/api/auth/email/verify-otp", post(whatsapp_auth::verify_email_otp))
        .route("/api/auth/forgot-password/send-otp", post(whatsapp_auth::forgot_password_send_otp))
        .route("/api/auth/forgot-password/reset", post(whatsapp_auth::forgot_password_reset))
        .route("/api/auth/register", post(user::register))
        .route("/api/auth/login", post(user::login))
        .route("/api/profile", get(user::get_profile).put(user::update_profile))
        .route("/api/profile/account", delete(user::delete_account))
        .route("/api/profile/contacts", post(user::add_contact))
        .route(
            "/api/profile/contacts/:id/primary",
            post(user::set_primary_contact),
        )
        .route("/api/profile/contacts/:id", delete(user::delete_contact))
        // Driver Deep-Focus Lock & JEV Closed-Loop Sleep + Head-Turn Engine
        .route("/api/driver-focus/lock", post(jev::lock_driver_focus))
        .route("/api/jev/evaluate", post(jev::evaluate_with_jev))
        .route(
            "/api/jev/:alert_id/ack-awake",
            post(jev::acknowledge_driver_awake),
        )
        .route(
            "/api/jev/:alert_id/escalate-sos",
            post(jev::escalate_unresponsive_to_family_sos),
        )
        // Hands-Free Whisper / Speech Voice Command Engine
        .route("/api/voice/command", post(voice::process_voice_command))
        // Travel, Speed, Night/Morning Vision & Live Telemetry
        .route("/api/trips", get(trip::list_trips))
        .route("/api/trips/start", post(trip::start_trip))
        .route("/api/trips/:id/telemetry", post(trip::update_telemetry))
        .route("/api/trips/:id/end", post(trip::end_trip))
        .route("/api/trips/:id/status", get(trip::get_trip_live_status))
        // Direct SOS Trigger, Offline Black-Box Recovery & History
        .route("/api/sos/trigger", post(sos::trigger_sos))
        .route("/api/sos/offline-sync", post(sos::sync_offline_blackbox))
        .route("/api/sos/:id/resolve", post(sos::resolve_sos))
        .route("/api/sos/history", get(sos::list_sos_history))
        .route("/api/sos/:id/public", get(sos::get_public_incident))
        // Google Play Store Compliance Pages (Privacy Policy, Terms, Web Account Deletion)
        .route("/privacy", get(dashboard::privacy_policy_page))
        .route("/terms", get(dashboard::terms_of_service_page))
        .route("/delete-account", get(dashboard::delete_account_web_page))
        // Live Family Monitoring & Emergency SOS Map Pages (OpenStreetMap)
        .route("/monitor/:trip_id", get(dashboard::live_family_monitor_page))
        .route("/track/:incident_id", get(dashboard::emergency_sos_track_page))
        .with_state(state)
}

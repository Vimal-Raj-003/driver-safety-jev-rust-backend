use crate::safety::SafetyEvaluation;
use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use uuid::Uuid;

// ============================================================================
// User & Emergency Contact Models
// ============================================================================

#[derive(Debug, Clone, Serialize, FromRow)]
pub struct User {
    pub id: Uuid,
    pub full_name: String,
    pub mobile_number: String,
    #[serde(skip_serializing)]
    pub password_hash: String,
    pub vehicle_number: String,
    pub blood_group: String,
    pub preferred_emergency_number: String,
    #[sqlx(default)]
    pub email: String,
    #[sqlx(default)]
    pub vehicle_type: String,
    #[sqlx(default)]
    pub vehicle_model: String,
    #[sqlx(default)]
    pub avatar_index: i32,
    #[sqlx(default)]
    pub face_registered: bool,
    #[sqlx(default)]
    pub profile_completed: bool,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize, FromRow)]
pub struct EmergencyContact {
    pub id: Uuid,
    pub user_id: Uuid,
    pub contact_name: String,
    pub relation: String,
    pub phone_number: String,
    pub telegram_chat_id: Option<String>,
    pub is_primary: bool,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Deserialize)]
pub struct EmergencyContactInput {
    pub contact_name: String,
    pub relation: Option<String>,
    pub phone_number: String,
    pub telegram_chat_id: Option<String>,
    pub is_primary: Option<bool>,
}

#[derive(Debug, Deserialize)]
pub struct RegisterRequest {
    pub full_name: String,
    pub mobile_number: String,
    pub password: String,
    pub vehicle_number: Option<String>,
    pub blood_group: Option<String>,
    pub preferred_emergency_number: Option<String>,
    pub primary_contact: Option<EmergencyContactInput>,
}

#[derive(Debug, Deserialize)]
pub struct LoginRequest {
    pub mobile_number: Option<String>,
    pub identifier: Option<String>,
    pub password: String,
}

#[derive(Debug, Deserialize)]
pub struct UpdateProfileRequest {
    pub full_name: Option<String>,
    pub mobile_number: Option<String>,
    pub email: Option<String>,
    pub password: Option<String>,
    pub vehicle_type: Option<String>,
    pub vehicle_model: Option<String>,
    pub vehicle_number: Option<String>,
    pub blood_group: Option<String>,
    pub avatar_index: Option<i32>,
    pub face_registered: Option<bool>,
}

#[derive(Debug, Deserialize)]
pub struct ForgotPasswordSendOtpRequest {
    pub identifier: String,
}

#[derive(Debug, Deserialize)]
pub struct ForgotPasswordResetRequest {
    pub identifier: String,
    pub otp_code: String,
    pub new_password: String,
}

#[derive(Debug, Deserialize)]
pub struct WhatsAppSendOtpRequest {
    pub mobile_number: String,
}

#[derive(Debug, Deserialize)]
pub struct WhatsAppVerifyOtpRequest {
    pub mobile_number: String,
    pub otp_code: String,
}

#[derive(Debug, Deserialize)]
pub struct EmailSendOtpRequest {
    pub email: String,
}

#[derive(Debug, Deserialize)]
pub struct EmailVerifyOtpRequest {
    pub email: String,
    pub otp_code: String,
}

#[derive(Debug, Serialize)]
pub struct WhatsAppVerifyOtpResponse {
    pub token: String,
    pub user: User,
    pub emergency_contacts: Vec<EmergencyContact>,
    pub offline_ready_profile: OfflineProfileBundle,
    pub is_new_user: bool,
    pub needs_profile_setup: bool,
}

#[derive(Debug, Serialize)]
pub struct AuthResponse {
    pub token: String,
    pub user: User,
    pub emergency_contacts: Vec<EmergencyContact>,
    pub offline_ready_profile: OfflineProfileBundle,
}

#[derive(Debug, Serialize)]
pub struct OfflineProfileBundle {
    pub driver_name: String,
    pub driver_mobile: String,
    pub vehicle_number: String,
    pub blood_group: String,
    pub national_emergency_dial: String,
    pub primary_family_phone: Option<String>,
    pub primary_family_name: Option<String>,
}

// ============================================================================
// Driver Deep-Focus Lock & JEV Alert Models
// ============================================================================

#[derive(Debug, Clone, Serialize, FromRow)]
pub struct DriverFocusSession {
    pub id: Uuid,
    pub trip_id: Uuid,
    pub user_id: Uuid,
    pub driver_face_signature: String,
    pub seat_zone: String,
    pub face_confidence: f64,
    pub total_faces_in_cabin: i32,
    pub passengers_ignored: i32,
    pub deep_focus_locked: bool,
    pub vision_pipeline: String,
    pub locked_at: DateTime<Utc>,
}

#[derive(Debug, Deserialize)]
pub struct DriverFocusLockRequest {
    pub trip_id: Uuid,
    pub driver_face_signature: String,
    pub seat_zone: Option<String>,
    pub face_confidence: Option<f64>,
    pub total_faces_in_cabin: Option<i32>,
    pub passengers_ignored: Option<i32>,
    pub vision_pipeline: Option<String>,
    pub ambient_light_lux: Option<f64>,
    pub client_local_hour: Option<u32>,
}

#[derive(Debug, Clone, Serialize, FromRow)]
pub struct JevAlertRow {
    pub id: Uuid,
    pub trip_id: Option<Uuid>,
    pub user_id: Uuid,
    pub driver_focus_locked: bool,
    pub eye_closed_sec: f64,
    pub ear_value: f64,
    pub mar_value: f64,
    pub perclos_pct: f64,
    pub head_pitch_deg: f64,
    pub head_yaw_deg: f64,
    pub head_turn_back_sec: f64,
    pub speed_kmh: f64,
    pub latitude: f64,
    pub longitude: f64,
    pub safety_mode: String,
    pub vision_mode: String,
    pub matched_rules: String,
    pub jev_decision: String,
    pub loop_state: String,
    pub sos_incident_id: Option<Uuid>,
    pub created_at: DateTime<Utc>,
    pub resolved_at: Option<DateTime<Utc>>,
}

#[derive(Debug, Deserialize)]
pub struct JevAwakeAckRequest {
    pub alarm_turned_off_by_driver: bool,
    /// Current live EAR from camera when driver presses OFF (>= 0.22 proves eyes are open!)
    pub current_ear_value: f64,
}

#[derive(Debug, Deserialize)]
pub struct JevEscalateSosRequest {
    pub latitude: Option<f64>,
    pub longitude: Option<f64>,
    pub speed_kmh: Option<f64>,
    pub notes: Option<String>,
}

// ============================================================================
// Trip, Speed, Vision Mode & Monitoring Models
// ============================================================================

#[derive(Debug, Clone, Serialize, FromRow)]
pub struct Trip {
    pub id: Uuid,
    pub user_id: Uuid,
    pub status: String,
    pub safety_mode: String,
    pub vision_mode: String,
    pub current_speed_kmh: f64,
    pub max_speed_kmh: f64,
    pub overspeed_count: i32,
    pub drowsiness_warning_count: i32,
    pub fatigue_score: i32,
    pub ambient_light_lux: f64,
    pub last_lat: Option<f64>,
    pub last_lng: Option<f64>,
    pub last_heartbeat_at: DateTime<Utc>,
    pub watchdog_alerted: bool,
    pub started_at: DateTime<Utc>,
    pub ended_at: Option<DateTime<Utc>>,
}

#[derive(Debug, Deserialize)]
pub struct StartTripRequest {
    pub latitude: f64,
    pub longitude: f64,
    pub ambient_light_lux: Option<f64>,
    pub vision_mode: Option<String>,
    pub client_local_hour: Option<u32>,
}

#[derive(Debug, Serialize)]
pub struct StartTripResponse {
    pub trip: Trip,
    pub safety_rules: SafetyEvaluation,
    pub family_live_monitor_url: String,
}

#[derive(Debug, Deserialize)]
pub struct TelemetryHeartbeatRequest {
    pub latitude: f64,
    pub longitude: f64,
    pub speed_kmh: f64,
    pub ambient_light_lux: Option<f64>,
    pub vision_mode: Option<String>,
    pub eye_open_probability: Option<f64>,
    pub ear_value: Option<f64>,
    pub mar_value: Option<f64>,
    pub perclos_pct: Option<f64>,
    pub head_pitch_deg: Option<f64>,
    pub head_yaw_deg: Option<f64>,
    pub head_turn_back_sec: Option<f64>,
    pub yawn_detected: Option<bool>,
    pub driver_focus_locked: Option<bool>,
    pub fatigue_score: Option<i32>,
    pub drowsiness_warning_triggered: Option<bool>,
    pub client_local_hour: Option<u32>,
}

#[derive(Debug, Clone, Serialize, FromRow)]
pub struct TelemetryLog {
    pub id: Uuid,
    pub trip_id: Uuid,
    pub user_id: Uuid,
    pub latitude: f64,
    pub longitude: f64,
    pub speed_kmh: f64,
    pub safety_mode: String,
    pub vision_mode: String,
    pub ambient_light_lux: f64,
    pub eye_open_probability: f64,
    pub ear_value: f64,
    pub mar_value: f64,
    pub perclos_pct: f64,
    pub head_pitch_deg: f64,
    pub head_yaw_deg: f64,
    pub head_turn_back_sec: f64,
    pub yawn_detected: bool,
    pub driver_focus_locked: bool,
    pub fatigue_score: i32,
    pub is_overspeed: bool,
    pub is_offline_synced: bool,
    pub recorded_at: DateTime<Utc>,
}

// ============================================================================
// SOS Incident & Offline Black-Box Sync Models
// ============================================================================

#[derive(Debug, Clone, Serialize, FromRow)]
pub struct SosIncident {
    pub id: Uuid,
    pub user_id: Uuid,
    pub trip_id: Option<Uuid>,
    pub incident_type: String,
    pub safety_mode: String,
    pub latitude: f64,
    pub longitude: f64,
    pub speed_kmh: f64,
    pub google_maps_url: String,
    pub emergency_dial_number: String,
    pub was_offline_queued: bool,
    pub status: String,
    pub notes: String,
    pub triggered_at: DateTime<Utc>,
    pub resolved_at: Option<DateTime<Utc>>,
}

#[derive(Debug, Deserialize)]
pub struct SosTriggerRequest {
    pub trip_id: Option<Uuid>,
    pub incident_type: Option<String>,
    pub latitude: f64,
    pub longitude: f64,
    pub speed_kmh: Option<f64>,
    pub ambient_light_lux: Option<f64>,
    pub client_local_hour: Option<u32>,
    pub notes: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct SosTriggerResponse {
    pub incident: SosIncident,
    pub live_tracking_url: String,
    pub google_maps_url: String,
    pub apk_immediate_actions: ApkEmergencyActions,
    pub notified_contacts: Vec<String>,
}

#[derive(Debug, Serialize)]
pub struct ApkEmergencyActions {
    pub auto_dial_number: String,
    pub secondary_family_dial: Option<String>,
    pub offline_sms_recipients: Vec<String>,
    pub preformatted_sms_text: String,
    pub activate_strobe_flashlight: bool,
    pub max_siren_alarm: bool,
}

#[derive(Debug, Deserialize)]
pub struct OfflineQueuedEvent {
    pub event_type: String,
    pub trip_id: Option<Uuid>,
    pub latitude: f64,
    pub longitude: f64,
    pub speed_kmh: Option<f64>,
    pub ambient_light_lux: Option<f64>,
    pub notes: Option<String>,
    pub recorded_at: Option<DateTime<Utc>>,
}

#[derive(Debug, Deserialize)]
pub struct OfflineSyncBatchRequest {
    pub events: Vec<OfflineQueuedEvent>,
}

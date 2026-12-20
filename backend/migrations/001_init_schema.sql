-- ============================================================================
-- Driver Drowsiness, Deep-Focus Lock, JEV Rule Engine & SOS Safety Schema
-- Tables:
--   1. users                  (Driver details, vehicle, blood group)
--   2. emergency_contacts     (Wife / family emergency numbers)
--   3. trips                  (Active/completed travel sessions, speed, night mode)
--   4. driver_focus_sessions  (Deep-Focus Lock on WHO is driving vs passengers)
--   5. telemetry_logs         (Speed, GPS, EAR, MAR, PERCLOS, Head Pitch, Vision Mode)
--   6. jev_alerts             (JEV Rule Verifier: 2-3s Eye Close -> Beep -> Awake Reset / SOS)
--   7. sos_incidents          (Family Call + 112 + Offline Black-Box + Signal Watchdog)
--   8. alert_notifications    (Audit log of Family Call/SMS/Telegram SOS dispatches)
-- ============================================================================

CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    mobile_number VARCHAR(20) UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    vehicle_number VARCHAR(30) NOT NULL DEFAULT '',
    blood_group VARCHAR(10) NOT NULL DEFAULT '',
    preferred_emergency_number VARCHAR(20) NOT NULL DEFAULT '112',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS emergency_contacts (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    contact_name VARCHAR(120) NOT NULL,
    relation VARCHAR(50) NOT NULL DEFAULT 'Family',
    phone_number VARCHAR(20) NOT NULL,
    telegram_chat_id VARCHAR(64),
    is_primary BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_emergency_contacts_user_id ON emergency_contacts(user_id);

CREATE TABLE IF NOT EXISTS trips (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    status VARCHAR(30) NOT NULL DEFAULT 'driving',
    safety_mode VARCHAR(30) NOT NULL DEFAULT 'morning_day',
    vision_mode VARCHAR(30) NOT NULL DEFAULT 'day_normal',
    current_speed_kmh DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    max_speed_kmh DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    overspeed_count INTEGER NOT NULL DEFAULT 0,
    drowsiness_warning_count INTEGER NOT NULL DEFAULT 0,
    fatigue_score INTEGER NOT NULL DEFAULT 0,
    ambient_light_lux DOUBLE PRECISION NOT NULL DEFAULT 100.0,
    last_lat DOUBLE PRECISION,
    last_lng DOUBLE PRECISION,
    last_heartbeat_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    watchdog_alerted BOOLEAN NOT NULL DEFAULT FALSE,
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ended_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_trips_user_status ON trips(user_id, status);
CREATE INDEX IF NOT EXISTS idx_trips_active_heartbeat ON trips(status, last_heartbeat_at);

CREATE TABLE IF NOT EXISTS driver_focus_sessions (
    id UUID PRIMARY KEY,
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    driver_face_signature VARCHAR(128) NOT NULL,
    seat_zone VARCHAR(40) NOT NULL DEFAULT 'driver_primary_roi',
    face_confidence DOUBLE PRECISION NOT NULL DEFAULT 0.98,
    total_faces_in_cabin INTEGER NOT NULL DEFAULT 1,
    passengers_ignored INTEGER NOT NULL DEFAULT 0,
    deep_focus_locked BOOLEAN NOT NULL DEFAULT TRUE,
    vision_pipeline VARCHAR(80) NOT NULL DEFAULT 'mediapipe_opencv_insightface',
    locked_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_driver_focus_trip ON driver_focus_sessions(trip_id, locked_at DESC);

CREATE TABLE IF NOT EXISTS telemetry_logs (
    id UUID PRIMARY KEY,
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    speed_kmh DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    safety_mode VARCHAR(30) NOT NULL,
    vision_mode VARCHAR(30) NOT NULL,
    ambient_light_lux DOUBLE PRECISION NOT NULL DEFAULT 100.0,
    eye_open_probability DOUBLE PRECISION NOT NULL DEFAULT 1.0,
    fatigue_score INTEGER NOT NULL DEFAULT 0,
    is_overspeed BOOLEAN NOT NULL DEFAULT FALSE,
    is_offline_synced BOOLEAN NOT NULL DEFAULT FALSE,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE telemetry_logs ADD COLUMN IF NOT EXISTS ear_value DOUBLE PRECISION NOT NULL DEFAULT 0.34;
ALTER TABLE telemetry_logs ADD COLUMN IF NOT EXISTS mar_value DOUBLE PRECISION NOT NULL DEFAULT 0.14;
ALTER TABLE telemetry_logs ADD COLUMN IF NOT EXISTS perclos_pct DOUBLE PRECISION NOT NULL DEFAULT 0.0;
ALTER TABLE telemetry_logs ADD COLUMN IF NOT EXISTS head_pitch_deg DOUBLE PRECISION NOT NULL DEFAULT 0.0;
ALTER TABLE telemetry_logs ADD COLUMN IF NOT EXISTS yawn_detected BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE telemetry_logs ADD COLUMN IF NOT EXISTS driver_focus_locked BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE telemetry_logs ADD COLUMN IF NOT EXISTS head_yaw_deg DOUBLE PRECISION NOT NULL DEFAULT 0.0;
ALTER TABLE telemetry_logs ADD COLUMN IF NOT EXISTS head_turn_back_sec DOUBLE PRECISION NOT NULL DEFAULT 0.0;

CREATE INDEX IF NOT EXISTS idx_telemetry_trip_recorded ON telemetry_logs(trip_id, recorded_at DESC);

CREATE TABLE IF NOT EXISTS sos_incidents (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    trip_id UUID REFERENCES trips(id) ON DELETE SET NULL,
    incident_type VARCHAR(50) NOT NULL,
    safety_mode VARCHAR(30) NOT NULL DEFAULT 'morning_day',
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    speed_kmh DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    google_maps_url TEXT NOT NULL,
    emergency_dial_number VARCHAR(20) NOT NULL DEFAULT '112',
    was_offline_queued BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(30) NOT NULL DEFAULT 'active',
    notes TEXT NOT NULL DEFAULT '',
    triggered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_sos_incidents_user_id ON sos_incidents(user_id, triggered_at DESC);

CREATE TABLE IF NOT EXISTS jev_alerts (
    id UUID PRIMARY KEY,
    trip_id UUID REFERENCES trips(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    driver_focus_locked BOOLEAN NOT NULL DEFAULT TRUE,
    eye_closed_sec DOUBLE PRECISION NOT NULL,
    ear_value DOUBLE PRECISION NOT NULL,
    mar_value DOUBLE PRECISION NOT NULL,
    perclos_pct DOUBLE PRECISION NOT NULL,
    head_pitch_deg DOUBLE PRECISION NOT NULL,
    speed_kmh DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    latitude DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    longitude DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    safety_mode VARCHAR(30) NOT NULL,
    vision_mode VARCHAR(30) NOT NULL,
    matched_rules TEXT NOT NULL,
    jev_decision VARCHAR(50) NOT NULL,
    loop_state VARCHAR(40) NOT NULL,
    sos_incident_id UUID REFERENCES sos_incidents(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_jev_alerts_trip_state ON jev_alerts(trip_id, loop_state, created_at DESC);
ALTER TABLE jev_alerts ADD COLUMN IF NOT EXISTS head_yaw_deg DOUBLE PRECISION NOT NULL DEFAULT 0.0;
ALTER TABLE jev_alerts ADD COLUMN IF NOT EXISTS head_turn_back_sec DOUBLE PRECISION NOT NULL DEFAULT 0.0;

CREATE TABLE IF NOT EXISTS alert_notifications (
    id UUID PRIMARY KEY,
    incident_id UUID NOT NULL REFERENCES sos_incidents(id) ON DELETE CASCADE,
    contact_name VARCHAR(120) NOT NULL,
    contact_phone VARCHAR(20) NOT NULL,
    channel VARCHAR(30) NOT NULL,
    message_body TEXT NOT NULL,
    delivery_status VARCHAR(30) NOT NULL DEFAULT 'queued',
    sent_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Expand phone columns & user profile fields for WhatsApp OTP + Zero-Default User Profiles
ALTER TABLE users ALTER COLUMN mobile_number TYPE VARCHAR(32);
ALTER TABLE emergency_contacts ALTER COLUMN phone_number TYPE VARCHAR(32);
ALTER TABLE alert_notifications ALTER COLUMN contact_phone TYPE VARCHAR(32);

ALTER TABLE users ADD COLUMN IF NOT EXISTS email VARCHAR(160) NOT NULL DEFAULT '';
ALTER TABLE users ADD COLUMN IF NOT EXISTS vehicle_type VARCHAR(80) NOT NULL DEFAULT '';
ALTER TABLE users ADD COLUMN IF NOT EXISTS vehicle_model VARCHAR(120) NOT NULL DEFAULT '';
ALTER TABLE users ADD COLUMN IF NOT EXISTS avatar_index INTEGER NOT NULL DEFAULT 0;
ALTER TABLE users ADD COLUMN IF NOT EXISTS face_registered BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE users ADD COLUMN IF NOT EXISTS profile_completed BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE IF NOT EXISTS whatsapp_otp_codes (
    id UUID PRIMARY KEY,
    phone_number VARCHAR(32) NOT NULL,
    otp_code VARCHAR(10) NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    delivery_channel VARCHAR(40) NOT NULL DEFAULT 'whatsapp',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_whatsapp_otp_phone ON whatsapp_otp_codes(phone_number, created_at DESC);
ALTER TABLE whatsapp_otp_codes ALTER COLUMN phone_number TYPE VARCHAR(180);

-- ============================================================================
-- 9. app_remote_config (Amazon/Flipkart/Instagram-style Server-Driven UI & OTA)
-- ============================================================================
CREATE TABLE IF NOT EXISTS app_remote_config (
    singleton_key VARCHAR(32) PRIMARY KEY DEFAULT 'global',
    config_version INTEGER NOT NULL DEFAULT 1,
    app_title VARCHAR(80) NOT NULL DEFAULT 'DriveGuard',
    primary_color_hex VARCHAR(16) NOT NULL DEFAULT '#1E78F0',
    accent_color_hex VARCHAR(16) NOT NULL DEFAULT '#F59E0B',
    live_banner_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    live_banner_title VARCHAR(140) NOT NULL DEFAULT '',
    live_banner_message TEXT NOT NULL DEFAULT '',
    live_banner_type VARCHAR(24) NOT NULL DEFAULT 'info',
    drowsiness_alert_subtitle TEXT NOT NULL DEFAULT 'Prolonged eye closure detected. Wake up and stay focused!',
    distraction_alert_subtitle TEXT NOT NULL DEFAULT 'Your gaze left the forward lane while moving. Keep eyes on the road!',
    sos_countdown_sec INTEGER NOT NULL DEFAULT 10,
    speed_limit_day_kmh INTEGER NOT NULL DEFAULT 100,
    speed_limit_night_kmh INTEGER NOT NULL DEFAULT 80,
    voice_guidance_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    audio_warnings_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    auto_accident_detection BOOLEAN NOT NULL DEFAULT TRUE,
    night_amber_ring_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    maintenance_mode BOOLEAN NOT NULL DEFAULT FALSE,
    latest_app_version VARCHAR(32) NOT NULL DEFAULT '1.0.0',
    min_supported_version VARCHAR(32) NOT NULL DEFAULT '1.0.0',
    apk_download_url TEXT NOT NULL DEFAULT 'https://driveguard.vimsenterprise.com/downloads/driveguard-latest.apk',
    release_notes TEXT NOT NULL DEFAULT 'Live safety rules & UI enhancements.',
    ota_channel VARCHAR(32) NOT NULL DEFAULT 'production',
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO app_remote_config (singleton_key)
VALUES ('global')
ON CONFLICT (singleton_key) DO NOTHING;

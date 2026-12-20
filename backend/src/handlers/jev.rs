use crate::auth::require_user_id;
use crate::jev::{verify_sleep_rules, JevEvaluationInput};
use crate::models::{
    DriverFocusLockRequest, DriverFocusSession, EmergencyContact, JevAlertRow, JevAwakeAckRequest,
    JevEscalateSosRequest, SosIncident, User,
};
use crate::notifier::{
    build_google_maps_url, build_sms_alert_message, dispatch_emergency_alerts,
};
use crate::safety::evaluate_safety;
use crate::AppState;
use axum::{
    extract::{Path, State},
    http::{HeaderMap, StatusCode},
    Json,
};
use serde_json::{json, Value};
use std::sync::Arc;
use uuid::Uuid;

/// POST /api/driver-focus/lock
/// Step 1 of Flow: Locks deep camera focus onto WHO is driving the car (Driver Seat Primary ROI + Face Signature)
/// and ignores co-passengers or back-seat passengers who may be sleeping.
pub async fn lock_driver_focus(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Json(req): Json<DriverFocusLockRequest>,
) -> Result<(StatusCode, Json<Value>), (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let total_faces = req.total_faces_in_cabin.unwrap_or(1).max(1);
    let passengers_ignored = req.passengers_ignored.unwrap_or((total_faces - 1).max(0));
    let seat_zone = req
        .seat_zone
        .unwrap_or_else(|| "driver_primary_roi".to_string());
    let confidence = req.face_confidence.unwrap_or(0.98);
    let pipeline = req
        .vision_pipeline
        .unwrap_or_else(|| "mediapipe_opencv_insightface".to_string());

    let session: DriverFocusSession = sqlx::query_as::<_, DriverFocusSession>(
        r#"
        INSERT INTO driver_focus_sessions
            (id, trip_id, user_id, driver_face_signature, seat_zone, face_confidence,
             total_faces_in_cabin, passengers_ignored, deep_focus_locked, vision_pipeline)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, TRUE, $9)
        RETURNING *
        "#,
    )
    .bind(Uuid::new_v4())
    .bind(req.trip_id)
    .bind(user_id)
    .bind(req.driver_face_signature.trim())
    .bind(&seat_zone)
    .bind(confidence)
    .bind(total_faces)
    .bind(passengers_ignored)
    .bind(&pipeline)
    .fetch_one(&state.pool)
    .await
    .map_err(internal_err)?;

    let safety_rules = evaluate_safety(0.0, req.ambient_light_lux, req.client_local_hour);

    Ok((
        StatusCode::CREATED,
        Json(json!({
            "focus_session": session,
            "active_sleep_rules": safety_rules,
            "message": format!(
                "Deep-Focus locked onto Driver ({:.0}% match) in '{}'. Ignoring {} passenger face(s). Continuous sleep-rule analysis active.",
                confidence * 100.0,
                seat_zone,
                passengers_ignored
            )
        })),
    ))
}

/// POST /api/jev/evaluate
/// Step 2 & 3 of Flow: When eyes close for > 2 to 3 seconds (or Night 1.0-1.2s) / pre-sleep signals occur,
/// Vision sends biometrics to JEV. JEV verifies all sleep rules and triggers the 2-second Beep Sound Alarm!
pub async fn evaluate_with_jev(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Json(req): Json<JevEvaluationInput>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let result = verify_sleep_rules(&req);
    let alert_id = Uuid::new_v4();
    let matched_str = result.matched_rules.join(" | ");

    let saved_alert: JevAlertRow = sqlx::query_as::<_, JevAlertRow>(
        r#"
        INSERT INTO jev_alerts
            (id, trip_id, user_id, driver_focus_locked, eye_closed_sec, ear_value, mar_value,
             perclos_pct, head_pitch_deg, head_yaw_deg, head_turn_back_sec, speed_kmh,
             latitude, longitude, safety_mode, vision_mode, matched_rules, jev_decision, loop_state)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19)
        RETURNING *
        "#,
    )
    .bind(alert_id)
    .bind(req.trip_id)
    .bind(user_id)
    .bind(req.driver_focus_locked)
    .bind(req.eye_closed_sec)
    .bind(req.ear_value)
    .bind(req.mar_value.unwrap_or(0.14))
    .bind(req.perclos_pct.unwrap_or(0.0))
    .bind(req.head_pitch_deg.unwrap_or(0.0))
    .bind(req.head_yaw_deg.unwrap_or(0.0))
    .bind(req.head_turn_back_sec.unwrap_or(0.0))
    .bind(req.speed_kmh.unwrap_or(0.0))
    .bind(req.latitude)
    .bind(req.longitude)
    .bind(&result.safety_context.safety_mode)
    .bind(&result.safety_context.recommended_vision_mode)
    .bind(&matched_str)
    .bind(&result.jev_decision)
    .bind(&result.loop_state)
    .fetch_one(&state.pool)
    .await
    .map_err(internal_err)?;

    if let Some(tid) = req.trip_id {
        let warn_inc = if result.jev_decision == "TRIGGER_BEEP_ALARM"
            || result.jev_decision == "PRE_SLEEP_CAUTION_BEEP"
        {
            1
        } else {
            0
        };
        let _ = sqlx::query(
            r#"
            UPDATE trips
            SET safety_mode = $1,
                vision_mode = $2,
                current_speed_kmh = $3,
                max_speed_kmh = GREATEST(max_speed_kmh, $3),
                drowsiness_warning_count = drowsiness_warning_count + $4,
                fatigue_score = $5,
                last_lat = $6,
                last_lng = $7,
                last_heartbeat_at = NOW(),
                watchdog_alerted = FALSE
            WHERE id = $8 AND user_id = $9
            "#,
        )
        .bind(&result.safety_context.safety_mode)
        .bind(&result.safety_context.recommended_vision_mode)
        .bind(req.speed_kmh.unwrap_or(0.0))
        .bind(warn_inc)
        .bind(result.calculated_fatigue_score)
        .bind(req.latitude)
        .bind(req.longitude)
        .bind(tid)
        .bind(user_id)
        .execute(&state.pool)
        .await;
    }

    Ok(Json(json!({
        "jev_alert_id": saved_alert.id,
        "verification": result,
        "next_loop_endpoints": {
            "if_driver_turns_off_alarm_and_wakes_up": format!("/api/jev/{}/ack-awake", saved_alert.id),
            "if_alarm_not_dismissed_and_still_asleep": format!("/api/jev/{}/escalate-sos", saved_alert.id)
        }
    })))
}

/// POST /api/jev/:alert_id/ack-awake
/// Step 3A of Flow: Driver turns OFF the Beep Alarm -> System verifies driver's eyes are actually open (awake!)
/// and immediately resets & resumes the exact same Deep-Focus Monitoring loop!
pub async fn acknowledge_driver_awake(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Path(alert_id): Path<Uuid>,
    Json(req): Json<JevAwakeAckRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let alert: JevAlertRow = sqlx::query_as::<_, JevAlertRow>(
        "SELECT * FROM jev_alerts WHERE id = $1 AND user_id = $2",
    )
    .bind(alert_id)
    .bind(user_id)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_err)?
    .ok_or_else(|| {
        (
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "JEV alert session not found" })),
        )
    })?;

    // Guard against sleepy tap with closed eyes: verify EAR >= 0.22!
    let eyes_genuinely_open = req.current_ear_value >= 0.22;
    if !req.alarm_turned_off_by_driver || !eyes_genuinely_open {
        return Ok(Json(json!({
            "jev_alert_id": alert.id,
            "awake_recognized": false,
            "stop_beep_alarm": false,
            "loop_state": "ALARM_STILL_RINGING",
            "message": format!(
                "Driver eyes still appear droopy/closed (EAR={:.3} < 0.22). Keep Beep Alarm ringing; escalate to Family SOS if unresponsive!",
                req.current_ear_value
            )
        })));
    }

    sqlx::query(
        "UPDATE jev_alerts SET loop_state = 'AWAKE_RESUMED', resolved_at = NOW() WHERE id = $1",
    )
    .bind(alert.id)
    .execute(&state.pool)
    .await
    .map_err(internal_err)?;

    if let Some(tid) = alert.trip_id {
        let _ = sqlx::query(
            "UPDATE trips SET status = 'driving', fatigue_score = GREATEST(fatigue_score - 35, 15), last_heartbeat_at = NOW() WHERE id = $1 AND user_id = $2",
        )
        .bind(tid)
        .bind(user_id)
        .execute(&state.pool)
        .await;
    }

    Ok(Json(json!({
        "jev_alert_id": alert.id,
        "awake_recognized": true,
        "stop_beep_alarm": true,
        "loop_state": "MONITORING_RESUMED",
        "resume_deep_focus_analysis": true,
        "verified_ear": req.current_ear_value,
        "message": "Driver turned OFF alarm and JEV confirmed eyes are WIDE OPEN (Awake). Counters reset — resuming continuous Deep-Focus Driver Sleep Analysis!"
    })))
}

/// POST /api/jev/:alert_id/escalate-sos
/// Step 3B of Flow: Driver did NOT turn off the Beep Alarm and did NOT wake up!
/// Immediately triggers SOS Alert + Direct Family Phone Call (Wife/Family) + 112 + Live Location Map!
pub async fn escalate_unresponsive_to_family_sos(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Path(alert_id): Path<Uuid>,
    Json(req): Json<JevEscalateSosRequest>,
) -> Result<(StatusCode, Json<Value>), (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let alert: JevAlertRow = sqlx::query_as::<_, JevAlertRow>(
        "SELECT * FROM jev_alerts WHERE id = $1 AND user_id = $2",
    )
    .bind(alert_id)
    .bind(user_id)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_err)?
    .ok_or_else(|| {
        (
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "JEV alert session not found" })),
        )
    })?;

    let user: User = sqlx::query_as::<_, User>("SELECT * FROM users WHERE id = $1")
        .bind(user_id)
        .fetch_one(&state.pool)
        .await
        .map_err(internal_err)?;

    let contacts: Vec<EmergencyContact> = sqlx::query_as::<_, EmergencyContact>(
        "SELECT * FROM emergency_contacts WHERE user_id = $1 ORDER BY is_primary DESC, created_at DESC",
    )
    .bind(user.id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_err)?;

    let lat = req.latitude.unwrap_or(alert.latitude);
    let lng = req.longitude.unwrap_or(alert.longitude);
    let speed = req.speed_kmh.unwrap_or(alert.speed_kmh);
    let google_maps_url = build_google_maps_url(lat, lng);
    let incident_id = Uuid::new_v4();

    let notes = req.notes.unwrap_or_else(|| {
        format!(
            "JEV AUTO-SOS ESCALATION: Driver eyes closed {:.2}s (EAR {:.3}), Beep Alarm rang, driver did NOT turn off alarm or wake up!",
            alert.eye_closed_sec, alert.ear_value
        )
    });

    let incident: SosIncident = sqlx::query_as::<_, SosIncident>(
        r#"
        INSERT INTO sos_incidents
            (id, user_id, trip_id, incident_type, safety_mode, latitude, longitude, speed_kmh,
             google_maps_url, emergency_dial_number, was_offline_queued, status, notes)
        VALUES ($1, $2, $3, 'jev_unresponsive_family_sos', $4, $5, $6, $7, $8, $9, FALSE, 'active', $10)
        RETURNING *
        "#,
    )
    .bind(incident_id)
    .bind(user.id)
    .bind(alert.trip_id)
    .bind(&alert.safety_mode)
    .bind(lat)
    .bind(lng)
    .bind(speed)
    .bind(&google_maps_url)
    .bind(&user.preferred_emergency_number)
    .bind(&notes)
    .fetch_one(&state.pool)
    .await
    .map_err(internal_err)?;

    sqlx::query(
        "UPDATE jev_alerts SET loop_state = 'SOS_ESCALATED', sos_incident_id = $1, resolved_at = NOW() WHERE id = $2",
    )
    .bind(incident.id)
    .bind(alert.id)
    .execute(&state.pool)
    .await
    .map_err(internal_err)?;

    if let Some(tid) = alert.trip_id {
        let _ = sqlx::query(
            "UPDATE trips SET status = 'sos_active', last_lat = $1, last_lng = $2, current_speed_kmh = $3, last_heartbeat_at = NOW() WHERE id = $4",
        )
        .bind(lat)
        .bind(lng)
        .bind(speed)
        .bind(tid)
        .execute(&state.pool)
        .await;
    }

    let live_tracking_url = format!("{}/track/{}", state.config.public_base_url, incident.id);
    let notified_contacts =
        dispatch_emergency_alerts(&state.pool, &state.config, &user, &contacts, &incident).await;

    let primary_family = contacts.first();
    let family_call_number = primary_family.map(|c| c.phone_number.clone());
    let family_call_name = primary_family.map(|c| c.contact_name.clone());
    let sms_recipients: Vec<String> = contacts.iter().map(|c| c.phone_number.clone()).collect();
    let sms_text = build_sms_alert_message(&user, &incident, &live_tracking_url);

    Ok((
        StatusCode::CREATED,
        Json(json!({
            "jev_alert_id": alert.id,
            "loop_state": "SOS_ESCALATED",
            "incident": incident,
            "live_tracking_url": live_tracking_url,
            "google_maps_url": google_maps_url,
            "family_and_emergency_call_action": {
                "auto_call_family_first": true,
                "zero_touch_auto_direct_call": true,
                "unresponsive_timeout_sec": 10,
                "from_driver_mobile": user.mobile_number,
                "family_contact_name": family_call_name,
                "call_family_number": family_call_number,
                "auto_location_transferred": true,
                "fallback_national_emergency_112": user.preferred_emergency_number,
                "offline_sms_recipients": sms_recipients,
                "preformatted_sms_text": sms_text,
                "keep_max_siren_and_strobe_on": true
            },
            "notified_contacts": notified_contacts
        })),
    ))
}

fn internal_err(e: sqlx::Error) -> (StatusCode, Json<Value>) {
    (
        StatusCode::INTERNAL_SERVER_ERROR,
        Json(json!({ "error": format!("Database error: {}", e) })),
    )
}

use crate::auth::require_user_id;
use crate::models::{
    ApkEmergencyActions, EmergencyContact, OfflineSyncBatchRequest, SosIncident, SosTriggerRequest,
    SosTriggerResponse, User,
};
use crate::notifier::{
    build_google_maps_url, build_sms_alert_message, cancel_active_emergency_calls,
    dispatch_emergency_alerts,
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

/// POST /api/sos/trigger
/// Main SOS endpoint called when driver does not dismiss Drowsiness Alarm within countdown
/// (8s at Night / 15s in Day), or on Crash Impact / Manual SOS button.
pub async fn trigger_sos(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Json(req): Json<SosTriggerRequest>,
) -> Result<(StatusCode, Json<SosTriggerResponse>), (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let user: User = sqlx::query_as::<_, User>("SELECT * FROM users WHERE id = $1")
        .bind(user_id)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_err)?
        .ok_or_else(|| {
            (
                StatusCode::NOT_FOUND,
                Json(json!({ "error": "Driver account not found" })),
            )
        })?;

    let contacts: Vec<EmergencyContact> = sqlx::query_as::<_, EmergencyContact>(
        "SELECT * FROM emergency_contacts WHERE user_id = $1 ORDER BY is_primary DESC, created_at DESC",
    )
    .bind(user.id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_err)?;

    let speed = req.speed_kmh.unwrap_or(0.0);
    let safety = evaluate_safety(speed, req.ambient_light_lux, req.client_local_hour);
    let incident_type = req
        .incident_type
        .unwrap_or_else(|| "sleep_unresponsive".to_string());
    let google_maps_url = build_google_maps_url(req.latitude, req.longitude);
    let incident_id = Uuid::new_v4();

    let incident: SosIncident = sqlx::query_as::<_, SosIncident>(
        r#"
        INSERT INTO sos_incidents
            (id, user_id, trip_id, incident_type, safety_mode, latitude, longitude, speed_kmh,
             google_maps_url, emergency_dial_number, was_offline_queued, status, notes)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, FALSE, 'active', $11)
        RETURNING *
        "#,
    )
    .bind(incident_id)
    .bind(user.id)
    .bind(req.trip_id)
    .bind(&incident_type)
    .bind(&safety.safety_mode)
    .bind(req.latitude)
    .bind(req.longitude)
    .bind(speed)
    .bind(&google_maps_url)
    .bind(&user.preferred_emergency_number)
    .bind(req.notes.unwrap_or_default())
    .fetch_one(&state.pool)
    .await
    .map_err(internal_err)?;

    if let Some(tid) = req.trip_id {
        let _ = sqlx::query(
            "UPDATE trips SET status = 'sos_active', last_lat = $1, last_lng = $2, current_speed_kmh = $3, last_heartbeat_at = NOW() WHERE id = $4 AND user_id = $5",
        )
        .bind(req.latitude)
        .bind(req.longitude)
        .bind(speed)
        .bind(tid)
        .bind(user.id)
        .execute(&state.pool)
        .await;
    }

    let live_tracking_url = format!("{}/track/{}", state.config.public_base_url, incident.id);
    let notified_contacts =
        dispatch_emergency_alerts(&state.pool, &state.config, &user, &contacts, &incident).await;

    let primary_family_dial = contacts.first().map(|c| c.phone_number.clone());
    let offline_sms_recipients: Vec<String> =
        contacts.iter().map(|c| c.phone_number.clone()).collect();
    let preformatted_sms_text = build_sms_alert_message(&user, &incident, &live_tracking_url);

    let default_auto_dial = primary_family_dial
        .clone()
        .unwrap_or_else(|| user.preferred_emergency_number.clone());

    let apk_immediate_actions = ApkEmergencyActions {
        auto_dial_number: default_auto_dial, // Defaults directly to Emergency Family Contact (Wife), fallback 112
        secondary_family_dial: primary_family_dial,
        offline_sms_recipients,
        preformatted_sms_text,
        activate_strobe_flashlight: true,
        max_siren_alarm: true,
    };

    Ok((
        StatusCode::CREATED,
        Json(SosTriggerResponse {
            incident,
            live_tracking_url,
            google_maps_url,
            apk_immediate_actions,
            notified_contacts,
        }),
    ))
}

/// POST /api/sos/offline-sync
/// Black-Box No-Signal Recovery Endpoint!
/// When the phone travels through a 0-signal forest/ghat zone and regains even 1 bar of internet,
/// Flutter uploads all queued offline GPS breadcrumbs & SOS events here in one batch.
pub async fn sync_offline_blackbox(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Json(batch): Json<OfflineSyncBatchRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let user: User = sqlx::query_as::<_, User>("SELECT * FROM users WHERE id = $1")
        .bind(user_id)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_err)?
        .ok_or_else(|| {
            (
                StatusCode::NOT_FOUND,
                Json(json!({ "error": "Driver not found" })),
            )
        })?;

    let contacts: Vec<EmergencyContact> = sqlx::query_as::<_, EmergencyContact>(
        "SELECT * FROM emergency_contacts WHERE user_id = $1 ORDER BY is_primary DESC",
    )
    .bind(user.id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_err)?;

    let mut synced_telemetry = 0usize;
    let mut synced_sos_ids = Vec::new();

    for ev in batch.events {
        let speed = ev.speed_kmh.unwrap_or(0.0);
        let safety = evaluate_safety(speed, ev.ambient_light_lux, None);

        if ev.event_type == "sos_incident" {
            let maps_url = build_google_maps_url(ev.latitude, ev.longitude);
            let inc_id = Uuid::new_v4();
            let notes = format!(
                "[OFFLINE BLACK-BOX SYNCED] {}",
                ev.notes.unwrap_or_else(|| "Recorded while device had no network signal".to_string())
            );

            let incident: SosIncident = sqlx::query_as::<_, SosIncident>(
                r#"
                INSERT INTO sos_incidents
                    (id, user_id, trip_id, incident_type, safety_mode, latitude, longitude, speed_kmh,
                     google_maps_url, emergency_dial_number, was_offline_queued, status, notes, triggered_at)
                VALUES ($1, $2, $3, 'offline_blackbox_sync', $4, $5, $6, $7, $8, $9, TRUE, 'active', $10, COALESCE($11, NOW()))
                RETURNING *
                "#,
            )
            .bind(inc_id)
            .bind(user.id)
            .bind(ev.trip_id)
            .bind(&safety.safety_mode)
            .bind(ev.latitude)
            .bind(ev.longitude)
            .bind(speed)
            .bind(&maps_url)
            .bind(&user.preferred_emergency_number)
            .bind(&notes)
            .bind(ev.recorded_at)
            .fetch_one(&state.pool)
            .await
            .map_err(internal_err)?;

            dispatch_emergency_alerts(&state.pool, &state.config, &user, &contacts, &incident).await;
            synced_sos_ids.push(incident.id);
        } else if let Some(tid) = ev.trip_id {
            let _ = sqlx::query(
                r#"
                INSERT INTO telemetry_logs
                    (id, trip_id, user_id, latitude, longitude, speed_kmh, safety_mode, vision_mode,
                     ambient_light_lux, eye_open_probability, fatigue_score, is_overspeed, is_offline_synced, recorded_at)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, 1.0, 0, $10, TRUE, COALESCE($11, NOW()))
                "#,
            )
            .bind(Uuid::new_v4())
            .bind(tid)
            .bind(user.id)
            .bind(ev.latitude)
            .bind(ev.longitude)
            .bind(speed)
            .bind(&safety.safety_mode)
            .bind(&safety.recommended_vision_mode)
            .bind(ev.ambient_light_lux.unwrap_or(100.0))
            .bind(safety.is_overspeed)
            .bind(ev.recorded_at)
            .execute(&state.pool)
            .await;

            synced_telemetry += 1;
        }
    }

    Ok(Json(json!({
        "status": "synced",
        "synced_telemetry_count": synced_telemetry,
        "synced_sos_incident_ids": synced_sos_ids
    })))
}

/// POST /api/sos/:id/resolve
pub async fn resolve_sos(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Path(incident_id): Path<Uuid>,
) -> Result<Json<SosIncident>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let incident: SosIncident = sqlx::query_as::<_, SosIncident>(
        r#"
        UPDATE sos_incidents
        SET status = 'resolved', resolved_at = NOW()
        WHERE id = $1 AND user_id = $2
        RETURNING *
        "#,
    )
    .bind(incident_id)
    .bind(user_id)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_err)?
    .ok_or_else(|| {
        (
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "SOS incident not found" })),
        )
    })?;

    // Immediately cut / hang up any ongoing emergency call & restore active driving monitoring!
    cancel_active_emergency_calls(&state.pool, &state.config, incident.id).await;
    if let Some(tid) = incident.trip_id {
        let _ = sqlx::query(
            "UPDATE trips SET status = 'driving', last_heartbeat_at = NOW() WHERE id = $1 AND user_id = $2",
        )
        .bind(tid)
        .bind(user_id)
        .execute(&state.pool)
        .await;
    }

    Ok(Json(incident))
}

/// GET /api/sos/history
pub async fn list_sos_history(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
) -> Result<Json<Vec<SosIncident>>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let incidents: Vec<SosIncident> = sqlx::query_as::<_, SosIncident>(
        "SELECT * FROM sos_incidents WHERE user_id = $1 ORDER BY triggered_at DESC LIMIT 50",
    )
    .bind(user_id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_err)?;

    Ok(Json(incidents))
}

/// GET /api/sos/:id/public (Public JSON endpoint powering Emergency Live Map Page)
pub async fn get_public_incident(
    State(state): State<Arc<AppState>>,
    Path(incident_id): Path<Uuid>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let incident: SosIncident =
        sqlx::query_as::<_, SosIncident>("SELECT * FROM sos_incidents WHERE id = $1")
            .bind(incident_id)
            .fetch_optional(&state.pool)
            .await
            .map_err(internal_err)?
            .ok_or_else(|| {
                (
                    StatusCode::NOT_FOUND,
                    Json(json!({ "error": "Incident not found" })),
                )
            })?;

    let driver_info: Option<(String, String, String, String)> = sqlx::query_as(
        "SELECT full_name, mobile_number, vehicle_number, blood_group FROM users WHERE id = $1",
    )
    .bind(incident.user_id)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_err)?;

    let (name, mobile, vehicle, blood) = driver_info.unwrap_or_default();

    Ok(Json(json!({
        "incident": incident,
        "driver": {
            "name": name,
            "mobile": mobile,
            "vehicle_number": vehicle,
            "blood_group": blood
        }
    })))
}

fn internal_err(e: sqlx::Error) -> (StatusCode, Json<Value>) {
    (
        StatusCode::INTERNAL_SERVER_ERROR,
        Json(json!({ "error": format!("Database error: {}", e) })),
    )
}

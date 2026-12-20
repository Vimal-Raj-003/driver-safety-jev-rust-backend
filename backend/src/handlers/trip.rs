use crate::auth::require_user_id;
use crate::models::{
    StartTripRequest, StartTripResponse, TelemetryHeartbeatRequest, TelemetryLog, Trip,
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

pub async fn start_trip(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Json(req): Json<StartTripRequest>,
) -> Result<(StatusCode, Json<StartTripResponse>), (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let safety_rules = evaluate_safety(0.0, req.ambient_light_lux, req.client_local_hour);
    let vision_mode = req
        .vision_mode
        .unwrap_or_else(|| safety_rules.recommended_vision_mode.clone());
    let lux = req.ambient_light_lux.unwrap_or(120.0);

    let _ = sqlx::query(
        "UPDATE trips SET status = 'completed', ended_at = NOW() WHERE user_id = $1 AND status = 'driving'",
    )
    .bind(user_id)
    .execute(&state.pool)
    .await;

    let trip_id = Uuid::new_v4();
    let trip: Trip = sqlx::query_as::<_, Trip>(
        r#"
        INSERT INTO trips
            (id, user_id, status, safety_mode, vision_mode, current_speed_kmh, max_speed_kmh,
             ambient_light_lux, last_lat, last_lng, last_heartbeat_at)
        VALUES ($1, $2, 'driving', $3, $4, 0.0, 0.0, $5, $6, $7, NOW())
        RETURNING *
        "#,
    )
    .bind(trip_id)
    .bind(user_id)
    .bind(&safety_rules.safety_mode)
    .bind(&vision_mode)
    .bind(lux)
    .bind(req.latitude)
    .bind(req.longitude)
    .fetch_one(&state.pool)
    .await
    .map_err(internal_err)?;

    let family_live_monitor_url = format!("{}/monitor/{}", state.config.public_base_url, trip.id);

    Ok((
        StatusCode::CREATED,
        Json(StartTripResponse {
            trip,
            safety_rules,
            family_live_monitor_url,
        }),
    ))
}

pub async fn update_telemetry(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Path(trip_id): Path<Uuid>,
    Json(req): Json<TelemetryHeartbeatRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let safety_rules = evaluate_safety(req.speed_kmh, req.ambient_light_lux, req.client_local_hour);
    let vision_mode = req
        .vision_mode
        .unwrap_or_else(|| safety_rules.recommended_vision_mode.clone());
    let lux = req.ambient_light_lux.unwrap_or(100.0);
    let eye_prob = req.eye_open_probability.unwrap_or(0.95);
    let ear = req.ear_value.unwrap_or(0.32);
    let mar = req.mar_value.unwrap_or(0.14);
    let perclos = req.perclos_pct.unwrap_or(0.0);
    let pitch = req.head_pitch_deg.unwrap_or(0.0);
    let yaw = req.head_yaw_deg.unwrap_or(0.0);
    let turn_sec = req.head_turn_back_sec.unwrap_or(0.0);
    let yawn = req.yawn_detected.unwrap_or(mar >= 0.50);
    let driver_locked = req.driver_focus_locked.unwrap_or(true);

    let fatigue = req.fatigue_score.unwrap_or(0).clamp(0, 100);
    let overspeed_inc = if safety_rules.is_overspeed { 1 } else { 0 };
    let drowsy_inc = if req.drowsiness_warning_triggered.unwrap_or(false) || yawn || pitch <= -14.0
    {
        1
    } else {
        0
    };

    let trip: Trip = sqlx::query_as::<_, Trip>(
        r#"
        UPDATE trips
        SET safety_mode = $1,
            vision_mode = $2,
            current_speed_kmh = $3,
            max_speed_kmh = GREATEST(max_speed_kmh, $3),
            overspeed_count = overspeed_count + $4,
            drowsiness_warning_count = drowsiness_warning_count + $5,
            fatigue_score = $6,
            ambient_light_lux = $7,
            last_lat = $8,
            last_lng = $9,
            last_heartbeat_at = NOW(),
            watchdog_alerted = FALSE,
            status = CASE WHEN status = 'signal_lost' THEN 'driving' ELSE status END
        WHERE id = $10 AND user_id = $11
        RETURNING *
        "#,
    )
    .bind(&safety_rules.safety_mode)
    .bind(&vision_mode)
    .bind(req.speed_kmh)
    .bind(overspeed_inc)
    .bind(drowsy_inc)
    .bind(fatigue)
    .bind(lux)
    .bind(req.latitude)
    .bind(req.longitude)
    .bind(trip_id)
    .bind(user_id)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_err)?
    .ok_or_else(|| {
        (
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Trip not found for this user" })),
        )
    })?;

    sqlx::query(
        r#"
        INSERT INTO telemetry_logs
            (id, trip_id, user_id, latitude, longitude, speed_kmh, safety_mode, vision_mode,
             ambient_light_lux, eye_open_probability, ear_value, mar_value, perclos_pct,
             head_pitch_deg, head_yaw_deg, head_turn_back_sec, yawn_detected, driver_focus_locked,
             fatigue_score, is_overspeed, is_offline_synced)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, FALSE)
        "#,
    )
    .bind(Uuid::new_v4())
    .bind(trip.id)
    .bind(user_id)
    .bind(req.latitude)
    .bind(req.longitude)
    .bind(req.speed_kmh)
    .bind(&safety_rules.safety_mode)
    .bind(&vision_mode)
    .bind(lux)
    .bind(eye_prob)
    .bind(ear)
    .bind(mar)
    .bind(perclos)
    .bind(pitch)
    .bind(yaw)
    .bind(turn_sec)
    .bind(yawn)
    .bind(driver_locked)
    .bind(fatigue)
    .bind(safety_rules.is_overspeed)
    .execute(&state.pool)
    .await
    .map_err(internal_err)?;

    Ok(Json(json!({
        "trip": trip,
        "safety_rules": safety_rules,
    })))
}

pub async fn end_trip(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Path(trip_id): Path<Uuid>,
) -> Result<Json<Trip>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let trip: Trip = sqlx::query_as::<_, Trip>(
        r#"
        UPDATE trips
        SET status = 'completed', current_speed_kmh = 0.0, ended_at = NOW()
        WHERE id = $1 AND user_id = $2
        RETURNING *
        "#,
    )
    .bind(trip_id)
    .bind(user_id)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_err)?
    .ok_or_else(|| {
        (
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Trip not found" })),
        )
    })?;

    Ok(Json(trip))
}

/// GET /api/trips
/// Lists recorded driving sessions for Trip History & Today's Driving Summary.
pub async fn list_trips(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
) -> Result<Json<Vec<Trip>>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let trips: Vec<Trip> = sqlx::query_as::<_, Trip>(
        "SELECT * FROM trips WHERE user_id = $1 ORDER BY started_at DESC LIMIT 30",
    )
    .bind(user_id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_err)?;

    Ok(Json(trips))
}

pub async fn get_trip_live_status(
    State(state): State<Arc<AppState>>,
    Path(trip_id): Path<Uuid>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let trip: Trip = sqlx::query_as::<_, Trip>("SELECT * FROM trips WHERE id = $1")
        .bind(trip_id)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_err)?
        .ok_or_else(|| {
            (
                StatusCode::NOT_FOUND,
                Json(json!({ "error": "Trip not found" })),
            )
        })?;

    let driver_info: Option<(String, String, String, String)> = sqlx::query_as(
        "SELECT full_name, mobile_number, vehicle_number, blood_group FROM users WHERE id = $1",
    )
    .bind(trip.user_id)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_err)?;

    let recent_trail: Vec<TelemetryLog> = sqlx::query_as::<_, TelemetryLog>(
        "SELECT * FROM telemetry_logs WHERE trip_id = $1 ORDER BY recorded_at DESC LIMIT 25",
    )
    .bind(trip.id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_err)?;

    let (driver_name, driver_mobile, vehicle_number, blood_group) =
        driver_info.unwrap_or_default();

    Ok(Json(json!({
        "trip": trip,
        "driver": {
            "name": driver_name,
            "mobile": driver_mobile,
            "vehicle_number": vehicle_number,
            "blood_group": blood_group
        },
        "recent_trail": recent_trail
    })))
}

fn internal_err(e: sqlx::Error) -> (StatusCode, Json<Value>) {
    (
        StatusCode::INTERNAL_SERVER_ERROR,
        Json(json!({ "error": format!("Database error: {}", e) })),
    )
}

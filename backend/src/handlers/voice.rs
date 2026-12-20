use crate::auth::require_user_id;
use crate::AppState;
use axum::{
    extract::State,
    http::{HeaderMap, StatusCode},
    Json,
};
use serde::Deserialize;
use serde_json::{json, Value};
use std::sync::Arc;
use uuid::Uuid;

#[derive(Debug, Deserialize)]
pub struct VoiceCommandRequest {
    /// Transcribed text from Open-Source Whisper (whisper-tiny / sherpa-onnx) or Speech Engine
    pub transcript: String,
    pub active_alert_id: Option<Uuid>,
    pub trip_id: Option<Uuid>,
}

/// POST /api/voice/command
/// Hands-free Voice Command Intent Engine for Whisper / On-Device Speech transcripts.
/// Supports natural English & Tamil/Tanglish voice phrases while driving:
/// - "I am awake" / "awake" / "stop" / "okay" / "muzhichiten" -> Dismisses alarm & resumes monitoring
/// - "help" / "sos" / "emergency" / "call family" / "call wife" -> Triggers immediate SOS & Family Call
/// - "stop trip" / "end trip" -> Ends active driving session
pub async fn process_voice_command(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Json(req): Json<VoiceCommandRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;
    let text = req.transcript.trim().to_lowercase();

    let is_sos = text.contains("sos")
        || text.contains("help")
        || text.contains("emergency")
        || text.contains("call family")
        || text.contains("call wife")
        || text.contains("accident")
        || text.contains("உதவி");

    let is_awake = text.contains("awake")
        || text.contains("alert")
        || text.contains("i am ok")
        || text.contains("i'm ok")
        || text.contains("okay")
        || text.contains("stop alarm")
        || text == "stop"
        || text.contains("muzhich")
        || text.contains("முழிச்");

    let is_end_trip =
        text.contains("stop trip") || text.contains("end trip") || text.contains("stop driving");

    if is_sos {
        return Ok(Json(json!({
            "recognized_intent": "TRIGGER_SOS",
            "spoken_reply": "Emergency SOS activated. Alerting your family now.",
            "transcript": req.transcript
        })));
    }

    if is_awake {
        if let Some(alert_id) = req.active_alert_id {
            let _ = sqlx::query(
                "UPDATE jev_alerts SET loop_state = 'AWAKE_RESUMED', resolved_at = NOW() WHERE id = $1 AND user_id = $2",
            )
            .bind(alert_id)
            .bind(user_id)
            .execute(&state.pool)
            .await;
        }
        return Ok(Json(json!({
            "recognized_intent": "DISMISS_ALARM_AWAKE",
            "spoken_reply": "Thank you. Stay safe and alert on the road.",
            "transcript": req.transcript
        })));
    }

    if is_end_trip {
        if let Some(tid) = req.trip_id {
            let _ = sqlx::query(
                "UPDATE trips SET status = 'completed', current_speed_kmh = 0.0, ended_at = NOW() WHERE id = $1 AND user_id = $2",
            )
            .bind(tid)
            .bind(user_id)
            .execute(&state.pool)
            .await;
        }
        return Ok(Json(json!({
            "recognized_intent": "STOP_TRIP",
            "spoken_reply": "Trip ended safely.",
            "transcript": req.transcript
        })));
    }

    Ok(Json(json!({
        "recognized_intent": "NO_ACTION",
        "spoken_reply": "",
        "transcript": req.transcript
    })))
}

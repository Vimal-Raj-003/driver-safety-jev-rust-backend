use crate::safety::{evaluate_safety, SafetyEvaluation};
use serde::{Deserialize, Serialize};

/// Biometric Telemetry Packet sent to JEV (Judgment & Evaluation Verifier)
/// from the on-device OpenCV + MediaPipe + InsightFace Vision Pipeline.
#[derive(Debug, Clone, Deserialize)]
pub struct JevEvaluationInput {
    pub trip_id: Option<uuid::Uuid>,
    pub driver_focus_locked: bool,
    pub seat_zone: Option<String>,
    pub driver_face_confidence: Option<f64>,
    pub passengers_ignored: Option<i32>,
    /// Continuous duration (seconds) driver's eyes stayed closed while facing road
    pub eye_closed_sec: f64,
    /// Eye Aspect Ratio (Safe: 0.28 - 0.46, Closed: < 0.20)
    pub ear_value: f64,
    /// Mouth Aspect Ratio (Safe: 0.10 - 0.22, Yawn: >= 0.50)
    pub mar_value: Option<f64>,
    pub yawn_duration_sec: Option<f64>,
    pub perclos_pct: Option<f64>,
    /// Vertical head nod angle in degrees (Nod <= -14.0, Microsleep Drop <= -20.0)
    pub head_pitch_deg: Option<f64>,
    /// Horizontal head turn angle in degrees (0 = road ahead, |yaw| >= 35 = turned side/backward talking!)
    pub head_yaw_deg: Option<f64>,
    /// Continuous seconds driver has kept head turned backward/sideways talking
    pub head_turn_back_sec: Option<f64>,
    /// True if eyes disappeared from camera view ONLY because head turned backward/sideways
    pub eyes_occluded_by_head_turn: Option<bool>,
    pub speed_kmh: Option<f64>,
    pub ambient_light_lux: Option<f64>,
    pub max_eye_roi_pixel: Option<u8>,
    /// Per-lens specular headlight reflection intensity (0-255; >= 215 indicates high-beam glare on lens)
    pub left_eye_glare_px: Option<u8>,
    pub right_eye_glare_px: Option<u8>,
    /// True when both eyeglass lenses have extreme glare or dark mirror sunglasses hide eyelids
    pub both_eyes_occluded_by_glare_or_sunglasses: Option<bool>,
    /// Duration (seconds) driver's head stayed dropped downward (pitch <= -14 deg)
    pub head_nod_duration_sec: Option<f64>,
    pub client_local_hour: Option<u32>,
    pub latitude: f64,
    pub longitude: f64,
}

#[derive(Debug, Clone, Serialize)]
pub struct BeepAlarmInstruction {
    pub trigger_beep_alarm: bool,
    pub alarm_sound_pattern: String,
    pub beep_duration_sec: u32,
    pub vibration_enabled: bool,
    pub screen_wake_prompt: String,
    pub escalate_to_sos_after_sec: u32,
}

#[derive(Debug, Clone, Serialize)]
pub struct JevVerificationResult {
    pub jev_decision: String,
    pub loop_state: String,
    pub rules_verified_ok: bool,
    pub matched_rules: Vec<String>,
    pub calculated_fatigue_score: i32,
    pub safety_context: SafetyEvaluation,
    pub beep_alarm: BeepAlarmInstruction,
    pub explanation: String,
}

/// Core JEV Rule Verification Engine:
/// 1. Ensures Deep-Focus Lock is on the actual Car Driver (ignores sleeping passengers).
/// 2. ANTI-FALSE-SLEEP HEAD-TURN GUARD:
///    - When driver turns backward/sideways to talk (`|head_yaw_deg| >= 35°` or `eyes_occluded_by_head_turn`),
///      NEVER mistake occluded eyes for "Eyes Closed / Sleeping"!
///    - If turned backward <= 60 seconds: suppress sleep alarm and track turn duration.
///    - If turned backward > 60 seconds (> 1 minute!): trigger distinct `TRIGGER_TURN_FORWARD_ALARM`
///      ("முன்னாடி திரும்புங்க! Look Forward at the Road!").
/// 3. Evaluates the 5 physiological sleep rules when facing forward (2-3s Eye Closure, EAR, PERCLOS, MAR Yawn, Head Pitch).
pub fn verify_sleep_rules(input: &JevEvaluationInput) -> JevVerificationResult {
    let speed = input.speed_kmh.unwrap_or(0.0);
    let safety = evaluate_safety(speed, input.ambient_light_lux, input.client_local_hour);

    let seat_zone = input
        .seat_zone
        .clone()
        .unwrap_or_else(|| "driver_primary_roi".to_string());
    let face_conf = input.driver_face_confidence.unwrap_or(0.95);
    let mar = input.mar_value.unwrap_or(0.14);
    let yawn_sec = input.yawn_duration_sec.unwrap_or(0.0);
    let perclos = input.perclos_pct.unwrap_or(0.0);
    let pitch = input.head_pitch_deg.unwrap_or(0.0);
    let yaw = input.head_yaw_deg.unwrap_or(0.0);
    let turn_back_sec = input.head_turn_back_sec.unwrap_or(0.0);
    let occluded_by_turn = input.eyes_occluded_by_head_turn.unwrap_or(false);

    // 1. Deep-Focus Driver Seat Guard: Never trigger alarm for a sleeping passenger!
    if !input.driver_focus_locked || seat_zone != "driver_primary_roi" || face_conf < 0.55 {
        return JevVerificationResult {
            jev_decision: "IGNORE_NON_DRIVER_FACE".to_string(),
            loop_state: "MONITORING".to_string(),
            rules_verified_ok: false,
            matched_rules: vec!["DRIVER_DEEP_FOCUS_GUARD_REJECTED_PASSENGER".to_string()],
            calculated_fatigue_score: 0,
            beep_alarm: BeepAlarmInstruction {
                trigger_beep_alarm: false,
                alarm_sound_pattern: "none".to_string(),
                beep_duration_sec: 0,
                vibration_enabled: false,
                screen_wake_prompt: String::new(),
                escalate_to_sos_after_sec: safety.sos_countdown_sec,
            },
            explanation: "Face outside Driver Primary ROI or low driver confidence; sleeping passengers ignored.".to_string(),
            safety_context: safety,
        };
    }

    let mut matched_rules = Vec::new();
    let mut fatigue_score: f64 = 5.0;

    if let Some(ignored) = input.passengers_ignored {
        if ignored > 0 {
            matched_rules.push(format!(
                "DEEP_DRIVER_FOCUS_LOCKED_IGNORED_{}_PASSENGERS",
                ignored
            ));
        }
    }

    // 2. Head-Turn / Looking-Back Analysis (Anti-False-Sleep Guard + >60s Turn-Forward Alarm!)
    let is_head_turned_back_or_side =
        yaw.abs() >= 35.0 || occluded_by_turn || (turn_back_sec > 0.0 && yaw.abs() >= 28.0);

    if is_head_turned_back_or_side {
        matched_rules.push(format!(
            "HEAD_TURN_EYE_OCCLUSION_GUARD_NO_FALSE_SLEEP (yaw={:.1} deg, turn_sec={:.1}s)",
            yaw, turn_back_sec
        ));

        if turn_back_sec > 60.0 {
            matched_rules.push(format!(
                "BACKWARD_HEAD_TURN_EXCEEDED_60_SEC ({:.1}s > 60.0s)",
                turn_back_sec
            ));
            return JevVerificationResult {
                jev_decision: "TRIGGER_TURN_FORWARD_ALARM".to_string(),
                loop_state: "TURN_FORWARD_ALARM_RINGING".to_string(),
                rules_verified_ok: true,
                matched_rules,
                calculated_fatigue_score: 45,
                beep_alarm: BeepAlarmInstruction {
                    trigger_beep_alarm: true,
                    alarm_sound_pattern: "look_forward_road_attention_alarm".to_string(),
                    beep_duration_sec: 2,
                    vibration_enabled: true,
                    screen_wake_prompt: "முன்னாடி திரும்புங்க! (Head turned back > 1 min — Look Forward at the Road!)".to_string(),
                    escalate_to_sos_after_sec: 20,
                },
                explanation: format!(
                    "Driver head turned backward/sideways (yaw {:.0}°) for {:.0}s (> 60s limit)! Triggering 'Look Forward at Road' alarm (NOT classified as sleep).",
                    yaw, turn_back_sec
                ),
                safety_context: safety,
            };
        } else {
            return JevVerificationResult {
                jev_decision: "HEAD_TURNED_SUPPRESS_SLEEP_ALARM".to_string(),
                loop_state: "MONITORING_HEAD_TURN".to_string(),
                rules_verified_ok: true,
                matched_rules,
                calculated_fatigue_score: 12,
                beep_alarm: BeepAlarmInstruction {
                    trigger_beep_alarm: false,
                    alarm_sound_pattern: "none".to_string(),
                    beep_duration_sec: 0,
                    vibration_enabled: false,
                    screen_wake_prompt: String::new(),
                    escalate_to_sos_after_sec: safety.sos_countdown_sec,
                },
                explanation: format!(
                    "Driver turned head (yaw {:.0}°) for {:.1}s (<= 60s) to talk/glance. False eye-closed sleep alarm SUPPRESSED! Will alert only if turned > 60s.",
                    yaw, turn_back_sec
                ),
                safety_context: safety,
            };
        }
    }

    // Glare Guard & Asymmetric Eyeglass Reflection Handling (>= 215 pixel intensity)
    let left_glare = input.left_eye_glare_px.unwrap_or(0);
    let right_glare = input.right_eye_glare_px.unwrap_or(0);
    let max_px = input
        .max_eye_roi_pixel
        .unwrap_or_else(|| left_glare.max(right_glare));
    let both_occluded = input
        .both_eyes_occluded_by_glare_or_sunglasses
        .unwrap_or(left_glare >= 220 && right_glare >= 220);
    let nod_sec = input.head_nod_duration_sec.unwrap_or(0.0);

    if max_px >= safety.glare_clamp_pixel_guard {
        matched_rules.push(format!("HEADLIGHT_GLARE_CLAMP_ACTIVE (px={})", max_px));
    }
    if (left_glare >= 215) ^ (right_glare >= 215) {
        matched_rules.push("ASYMMETRIC_SINGLE_LENS_GLARE_CLEAN_EYE_BACKUP".to_string());
    }

    let is_eye_narrow = input.ear_value <= safety.ear_closed_threshold;

    // Backup when BOTH lenses are blinded by oncoming high-beam OR dark mirror sunglasses hide eyes:
    // Uses sustained Head-Nod Drop (pitch <= -14.0 deg for >= 1.0s) to trigger "Be Alert!" without missing sleep!
    let glare_or_sunglasses_head_nod_sleep =
        both_occluded && pitch <= safety.head_pitch_nod_deg && nod_sec >= 1.0;
    if glare_or_sunglasses_head_nod_sleep {
        matched_rules.push(format!(
            "FULL_GLARE_OR_SUNGLASSES_HEAD_NOD_BACKUP_TRIGGERED (pitch={:.1} deg, {:.2}s)",
            pitch, nod_sec
        ));
        fatigue_score += 75.0;
    }

    let meets_closure_duration =
        is_eye_narrow && input.eye_closed_sec >= safety.eye_closure_alarm_sec;
    if meets_closure_duration {
        matched_rules.push(format!(
            "EYE_CLOSED_DURATION_EXCEEDED ({:.2}s >= {:.2}s, EAR={:.3})",
            input.eye_closed_sec, safety.eye_closure_alarm_sec, input.ear_value
        ));
        fatigue_score += 65.0;
    }

    if is_eye_narrow && input.eye_closed_sec >= 1.0 {
        matched_rules.push(format!(
            "CRITICAL_1_SEC_SLEEP_CONFIRMED ({:.2}s)",
            input.eye_closed_sec
        ));
        fatigue_score += 20.0;
    }

    if perclos >= safety.perclos_danger_pct {
        matched_rules.push(format!("HIGH_PERCLOS_FATIGUE ({:.1}%)", perclos));
        fatigue_score += (perclos * 0.4).min(30.0);
    }

    let severe_head_drop = pitch <= -20.0 && is_eye_narrow;
    if pitch <= safety.head_pitch_nod_deg {
        matched_rules.push(format!("HEAD_NOD_PITCH_DROP ({:.1} deg)", pitch));
        fatigue_score += if pitch <= -20.0 { 30.0 } else { 18.0 };
    }

    let is_yawning = mar >= safety.mar_yawn_threshold && yawn_sec >= 1.8;
    if is_yawning {
        matched_rules.push(format!(
            "PRE_SLEEP_SUSTAINED_YAWN (MAR={:.2}, {:.1}s)",
            mar, yawn_sec
        ));
        fatigue_score += 25.0;
    }

    let final_fatigue = (fatigue_score.round() as i32).clamp(0, 100);

    if meets_closure_duration || severe_head_drop || glare_or_sunglasses_head_nod_sleep {
        JevVerificationResult {
            jev_decision: "TRIGGER_BEEP_ALARM".to_string(),
            loop_state: "ALARM_RINGING".to_string(),
            rules_verified_ok: true,
            matched_rules,
            calculated_fatigue_score: final_fatigue.max(85),
            beep_alarm: BeepAlarmInstruction {
                trigger_beep_alarm: true,
                alarm_sound_pattern: "be_alert_voice_and_rapid_beep".to_string(),
                beep_duration_sec: 2,
                vibration_enabled: true,
                screen_wake_prompt: "Be Alert! Wake up and watch the road!".to_string(),
                escalate_to_sos_after_sec: safety.sos_countdown_sec,
            },
            explanation: format!(
                "JEV VERIFIED SLEEP: Driver facing road with eyes closed {:.2}s (EAR {:.3}). Triggering immediate 2s Beep Alarm! Waiting {}s for driver to dismiss & open eyes, otherwise escalating to Family Call & SOS.",
                input.eye_closed_sec, input.ear_value, safety.sos_countdown_sec
            ),
            safety_context: safety,
        }
    } else if is_yawning || perclos >= safety.perclos_danger_pct || pitch <= safety.head_pitch_nod_deg {
        JevVerificationResult {
            jev_decision: "PRE_SLEEP_CAUTION_BEEP".to_string(),
            loop_state: "MONITORING".to_string(),
            rules_verified_ok: true,
            matched_rules,
            calculated_fatigue_score: final_fatigue.max(40),
            beep_alarm: BeepAlarmInstruction {
                trigger_beep_alarm: true,
                alarm_sound_pattern: "gentle_double_caution_beep".to_string(),
                beep_duration_sec: 1,
                vibration_enabled: true,
                screen_wake_prompt: "Pre-sleep fatigue detected (Yawn / Head Nod). Stay alert or take a break.".to_string(),
                escalate_to_sos_after_sec: safety.sos_countdown_sec,
            },
            explanation: "Pre-sleep fatigue signal verified by JEV; early caution chime issued while continuing deep-focus monitoring.".to_string(),
            safety_context: safety,
        }
    } else {
        JevVerificationResult {
            jev_decision: "SAFE_CONTINUE_MONITORING".to_string(),
            loop_state: "MONITORING".to_string(),
            rules_verified_ok: true,
            matched_rules: vec!["DRIVER_AWAKE_NORMAL_BLINK_BASELINE".to_string()],
            calculated_fatigue_score: final_fatigue.min(20),
            beep_alarm: BeepAlarmInstruction {
                trigger_beep_alarm: false,
                alarm_sound_pattern: "none".to_string(),
                beep_duration_sec: 0,
                vibration_enabled: false,
                screen_wake_prompt: String::new(),
                escalate_to_sos_after_sec: safety.sos_countdown_sec,
            },
            explanation: "Driver locked in deep focus and alert. Normal eye openness confirmed; continuing monitoring loop.".to_string(),
            safety_context: safety,
        }
    }
}

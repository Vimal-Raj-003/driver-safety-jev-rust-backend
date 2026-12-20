use crate::safety::{evaluate_safety, SafetyEvaluation};
use serde::{Deserialize, Serialize};

/// Biometric Telemetry Packet sent to JEV (Judgment & Evaluation Verifier)
/// from the on-device OpenCV + MediaPipe + InsightFace Vision Pipeline.
#[derive(Debug, Clone, Deserialize)]
pub struct JevEvaluationInput {
    pub trip_id: Option<uuid::Uuid>,
    /// True only when Deep-Focus Lock confirms this face belongs to the Driver Seat ROI
    pub driver_focus_locked: bool,
    /// e.g. "driver_primary_roi" vs "passenger_ignored"
    pub seat_zone: Option<String>,
    /// Face recognition match confidence for the active driver (0.0 - 1.0)
    pub driver_face_confidence: Option<f64>,
    /// Number of non-driver passenger faces ignored in cabin
    pub passengers_ignored: Option<i32>,
    /// Continuous duration (seconds) driver's eyes stayed closed (EAR < 0.20)
    pub eye_closed_sec: f64,
    /// Eye Aspect Ratio (Safe: 0.28 - 0.46, Closed: < 0.20)
    pub ear_value: f64,
    /// Mouth Aspect Ratio (Safe: 0.10 - 0.22, Yawn: >= 0.50)
    pub mar_value: Option<f64>,
    /// Yawn duration in seconds (>= 1.8s = Pre-Sleep Yawn)
    pub yawn_duration_sec: Option<f64>,
    /// Percentage of frames eyes >= 80% closed over rolling window (Danger >= 35%)
    pub perclos_pct: Option<f64>,
    /// Head pitch angle in degrees (Nod <= -14.0, Microsleep Head Drop <= -20.0)
    pub head_pitch_deg: Option<f64>,
    pub speed_kmh: Option<f64>,
    pub ambient_light_lux: Option<f64>,
    pub max_eye_roi_pixel: Option<u8>,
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
    /// Seconds allowed for driver to turn off alarm & open eyes before Auto Family Call + SOS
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
/// 2. Filters out normal human blinks (< 0.30s) and headlight glare false positives.
/// 3. Evaluates the 5 physiological sleep rules (2-3s Eye Closure, EAR, PERCLOS, MAR Yawn, Head Pitch).
/// 4. Commands 2-second Beep Alarm (`TRIGGER_BEEP_ALARM`) when sleep rules are verified!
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
            explanation: "Face outside Driver Primary ROI or low driver confidence; sleeping passengers ignored. Deep-focus scanning continues on driver.".to_string(),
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

    // Glare Guard check from OpenCV report (max_pixel >= 215)
    if let Some(max_px) = input.max_eye_roi_pixel {
        if max_px >= safety.glare_clamp_pixel_guard {
            matched_rules.push("HEADLIGHT_GLARE_CLAMP_ACTIVE_215".to_string());
        }
    }

    // Rule A: Normal blink filter (< 0.30s)
    let is_eye_narrow = input.ear_value <= safety.ear_closed_threshold;

    // Rule B: Primary 2-to-3 Second Continuous Eye Closure Rule (or 1.0-1.2s in Night Strict Mode!)
    let meets_closure_duration =
        is_eye_narrow && input.eye_closed_sec >= safety.eye_closure_alarm_sec;
    if meets_closure_duration {
        matched_rules.push(format!(
            "EYE_CLOSED_DURATION_EXCEEDED ({:.2}s >= {:.2}s, EAR={:.3})",
            input.eye_closed_sec, safety.eye_closure_alarm_sec, input.ear_value
        ));
        fatigue_score += 65.0;
    }

    // Rule C: Explicit 2.0s - 3.0s+ Full Microsleep Confirmation
    if is_eye_narrow && input.eye_closed_sec >= 2.0 {
        matched_rules.push(format!(
            "CRITICAL_2_TO_3_SEC_SLEEP_CONFIRMED ({:.2}s)",
            input.eye_closed_sec
        ));
        fatigue_score += 20.0;
    }

    // Rule D: PERCLOS Eyelid Fatigue (>= 35%)
    if perclos >= safety.perclos_danger_pct {
        matched_rules.push(format!("HIGH_PERCLOS_FATIGUE ({:.1}%)", perclos));
        fatigue_score += (perclos * 0.4).min(30.0);
    }

    // Rule E: Head Nodding / Neck Tone Loss (Pitch <= -14 deg / Microsleep Drop <= -20 deg)
    let severe_head_drop = pitch <= -20.0 && is_eye_narrow;
    if pitch <= safety.head_pitch_nod_deg {
        matched_rules.push(format!("HEAD_NOD_PITCH_DROP ({:.1} deg)", pitch));
        fatigue_score += if pitch <= -20.0 { 30.0 } else { 18.0 };
    }

    // Rule F: Pre-Sleep Sustained Yawning (MAR >= 0.50 for >= 1.8s)
    let is_yawning = mar >= safety.mar_yawn_threshold && yawn_sec >= 1.8;
    if is_yawning {
        matched_rules.push(format!(
            "PRE_SLEEP_SUSTAINED_YAWN (MAR={:.2}, {:.1}s)",
            mar, yawn_sec
        ));
        fatigue_score += 25.0;
    }

    let final_fatigue = (fatigue_score.round() as i32).clamp(0, 100);

    // Final JEV Judgment:
    if meets_closure_duration || severe_head_drop {
        JevVerificationResult {
            jev_decision: "TRIGGER_BEEP_ALARM".to_string(),
            loop_state: "ALARM_RINGING".to_string(),
            rules_verified_ok: true,
            matched_rules,
            calculated_fatigue_score: final_fatigue.max(85),
            beep_alarm: BeepAlarmInstruction {
                trigger_beep_alarm: true,
                alarm_sound_pattern: "high_priority_2sec_rapid_beep_siren".to_string(),
                beep_duration_sec: 2,
                vibration_enabled: true,
                screen_wake_prompt: "WAKE UP! Press OFF and open eyes to confirm you are awake!".to_string(),
                escalate_to_sos_after_sec: safety.sos_countdown_sec,
            },
            explanation: format!(
                "JEV VERIFIED SLEEP: Driver eyes closed {:.2}s (EAR {:.3}). Triggering immediate 2s Beep Alarm! Waiting {}s for driver to dismiss & open eyes, otherwise escalating to Family Call & SOS.",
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

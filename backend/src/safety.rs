use chrono::{Datelike, FixedOffset, Timelike, Utc};
use serde::{Deserialize, Serialize};

/// Automatic Time-of-Day & Day/Night Safety Engine:
/// Predicts Morning / Afternoon / Evening / Night / Late Night automatically
/// from the phone's real local clock + astronomical sunrise/sunset (never a manual toggle,
/// and never falsely labels midday indoor shade as "Night"!).
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SafetyEvaluation {
    /// "morning_day" (Daytime) or "night_strict" (Nighttime extra safety)
    pub safety_mode: String,
    /// Automatic human-friendly time prediction: "Morning" | "Afternoon" | "Evening" | "Night" | "Late Night"
    pub predicted_period: String,
    /// True when phone clock / solar sun position is in Daytime
    pub is_daytime: bool,
    /// True during 23:00 - 05:00 peak microsleep danger hours
    pub is_peak_microsleep_window: bool,
    pub recommended_vision_mode: String,
    pub eye_closure_alarm_sec: f64,
    pub sos_countdown_sec: u32,
    pub speed_limit_kmh: f64,
    pub is_overspeed: bool,
    pub watchdog_timeout_sec: i64,
    pub ear_closed_threshold: f64,
    pub mar_yawn_threshold: f64,
    pub perclos_danger_pct: f64,
    pub head_pitch_nod_deg: f64,
    pub glare_clamp_pixel_guard: u8,
    pub hud_advisory: String,
}

/// Computes approximate local sunrise & sunset hours (in decimal hours, e.g. 6.1 and 18.4)
/// from day-of-year and latitude (defaults to India ~13°N when lat not provided).
pub fn estimate_sunrise_sunset_hours(day_of_year: u32, latitude_deg: f64) -> (f64, f64) {
    let lat_rad = latitude_deg.clamp(-60.0, 60.0).to_radians();
    // Solar declination angle (radians)
    let decl = 23.44_f64.to_radians()
        * ((360.0 / 365.0 * (day_of_year as f64 - 81.0)).to_radians()).sin();
    let cos_omega = (-lat_rad.tan() * decl.tan()).clamp(-0.98, 0.98);
    let half_day_hours = cos_omega.acos().to_degrees() / 15.0;
    let sunrise = (12.0 - half_day_hours).clamp(4.5, 7.5);
    let sunset = (12.0 + half_day_hours).clamp(17.2, 19.8);
    (sunrise, sunset)
}

pub fn evaluate_safety(
    speed_kmh: f64,
    ambient_light_lux: Option<f64>,
    client_local_hour: Option<u32>,
) -> SafetyEvaluation {
    let ist_offset = FixedOffset::east_opt(5 * 3600 + 30 * 60).unwrap();
    let now_ist = Utc::now().with_timezone(&ist_offset);
    let hour = client_local_hour.unwrap_or_else(|| now_ist.hour());
    let minute = if client_local_hour.is_some() {
        15
    } else {
        now_ist.minute()
    };
    let decimal_hour = hour as f64 + (minute as f64 / 60.0);

    let (sunrise_hr, sunset_hr) = estimate_sunrise_sunset_hours(now_ist.ordinal(), 13.08);
    let lux = ambient_light_lux.unwrap_or(120.0);

    // Day vs Night is strictly predicted from real Phone Clock + Solar Sunrise/Sunset!
    // (Indoor room shadow at 12:15 PM will NOT falsely turn Day into Night!)
    let is_daytime = decimal_hour >= sunrise_hr && decimal_hour < sunset_hr;
    let is_night_strict = !is_daytime;
    let is_peak_microsleep_window = !(5..23).contains(&hour);

    let predicted_period = if (5..12).contains(&hour) && is_daytime {
        "Morning".to_string()
    } else if (12..17).contains(&hour) && is_daytime {
        "Afternoon".to_string()
    } else if is_daytime {
        "Evening".to_string()
    } else if is_peak_microsleep_window {
        "Late Night".to_string()
    } else {
        "Night".to_string()
    };

    let safety_mode = if is_night_strict {
        "night_strict".to_string()
    } else {
        "morning_day".to_string()
    };

    // Camera contrast optimization: uses night fill-light only when it is genuinely Night & dark,
    // and uses glare/shadow compensation during shaded daytime without mislabeling Day as Night!
    let recommended_vision_mode = if is_night_strict && lux < 28.0 {
        "night_vision_fill_light".to_string()
    } else if lux < 45.0 {
        "hud_low_glare".to_string()
    } else {
        "day_normal".to_string()
    };

    let speed_limit_kmh = if is_night_strict { 80.0 } else { 100.0 };
    let is_overspeed = speed_kmh > speed_limit_kmh;

    // 1.0-second instant drowsy eye-closure rule (0.85s at Night for extra safety; normal <0.35s blinks ignored)
    let mut eye_closure_alarm_sec = if is_night_strict { 0.85 } else { 1.0 };
    if is_peak_microsleep_window {
        eye_closure_alarm_sec = 0.80;
    }

    // Strict 10-second unresponsive timeout -> automatic zero-touch family call & live location transfer
    let sos_countdown_sec = 10;
    let watchdog_timeout_sec = if is_night_strict { 120 } else { 300 };

    let hud_advisory = if is_overspeed && is_night_strict {
        format!(
            "{} Overspeed ({:.0} km/h > {:.0} km/h)! Extra night safety active.",
            predicted_period, speed_kmh, speed_limit_kmh
        )
    } else if is_overspeed {
        format!(
            "{} Overspeed ({:.0} km/h > {:.0} km/h)! Please reduce speed.",
            predicted_period, speed_kmh, speed_limit_kmh
        )
    } else if is_night_strict {
        format!(
            "Auto-Predicted {}: High-sensitivity {:.1}s eye protection & {}s SOS active.",
            predicted_period, eye_closure_alarm_sec, sos_countdown_sec
        )
    } else {
        format!(
            "Auto-Predicted {}: Standard {:.1}s eye & road protection active.",
            predicted_period, eye_closure_alarm_sec
        )
    };

    SafetyEvaluation {
        safety_mode,
        predicted_period,
        is_daytime,
        is_peak_microsleep_window,
        recommended_vision_mode,
        eye_closure_alarm_sec,
        sos_countdown_sec,
        speed_limit_kmh,
        is_overspeed,
        watchdog_timeout_sec,
        ear_closed_threshold: 0.20,
        mar_yawn_threshold: 0.50,
        perclos_danger_pct: 35.0,
        head_pitch_nod_deg: -14.0,
        glare_clamp_pixel_guard: 215,
        hud_advisory,
    }
}

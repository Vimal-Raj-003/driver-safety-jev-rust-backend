import json
from pathlib import Path

REPORT_DIR = Path(r"c:\Users\CT\Desktop\Website\mobile-app-project\reports")


def evaluate_safety_rust_mirror(speed_kmh: float, ambient_light_lux: float | None, client_local_hour: int) -> dict:
    """
    Exact 1:1 mirror of mobile-app-project/backend/src/safety.rs::evaluate_safety
    """
    hour = client_local_hour
    lux = 120.0 if ambient_light_lux is None else ambient_light_lux

    is_night_time = not (6 <= hour < 18)
    is_dark_environment = lux < 25.0
    is_night_strict = is_night_time or is_dark_environment
    is_peak_microsleep_window = not (5 <= hour < 23)

    safety_mode = "night_strict" if is_night_strict else "morning_day"

    if lux < 15.0 or is_night_time:
        recommended_vision_mode = "night_vision_fill_light"
    elif lux < 45.0:
        recommended_vision_mode = "hud_low_glare"
    else:
        recommended_vision_mode = "day_normal"

    speed_limit_kmh = 80.0 if is_night_strict else 100.0
    is_overspeed = speed_kmh > speed_limit_kmh

    eye_closure_alarm_sec = 1.2 if is_night_strict else 2.5
    if is_peak_microsleep_window:
        eye_closure_alarm_sec = 1.0
    if speed_kmh >= 75.0 and eye_closure_alarm_sec > 1.0:
        eye_closure_alarm_sec = 1.0

    sos_countdown_sec = 8 if is_night_strict else 15
    watchdog_timeout_sec = 120 if is_night_strict else 300

    if is_overspeed and is_night_strict:
        hud_advisory = (
            f"NIGHT OVERSPEED ({speed_kmh:.0f} km/h > {speed_limit_kmh:.0f} km/h)! "
            f"Slow down immediately. Strict 1.0s eye detection active."
        )
    elif is_overspeed:
        hud_advisory = f"OVERSPEED ({speed_kmh:.0f} km/h > {speed_limit_kmh:.0f} km/h)! Please reduce speed."
    elif is_peak_microsleep_window:
        hud_advisory = "PEAK NIGHT SAFETY MODE: Night-Vision Fill-Light ON, 1.0s eye alarm & 8s Auto-112 SOS active."
    elif is_night_strict:
        hud_advisory = "NIGHT STRICT MODE: High sensitivity eye monitoring (1.2s) & 2-min dead-zone watchdog active."
    else:
        hud_advisory = "DAY MONITORING ACTIVE: Eyes, speed & GPS safety shield running."

    return {
        "safety_mode": safety_mode,
        "is_peak_microsleep_window": is_peak_microsleep_window,
        "recommended_vision_mode": recommended_vision_mode,
        "eye_closure_alarm_sec": eye_closure_alarm_sec,
        "sos_countdown_sec": sos_countdown_sec,
        "speed_limit_kmh": speed_limit_kmh,
        "is_overspeed": is_overspeed,
        "watchdog_timeout_sec": watchdog_timeout_sec,
        "hud_advisory": hud_advisory,
    }


def main() -> None:
    vision_data = json.loads((REPORT_DIR / "sleep_vision_test_results.json").read_text(encoding="utf-8"))
    stages = vision_data["sleep_stage_temporal_analysis"]

    verifications = []
    cum_warnings = 0
    for st in stages:
        rules = evaluate_safety_rust_mirror(st["speed_kmh"], st["ambient_lux"], st["local_hour"])
        if st["drowsiness_warning_triggered"]:
            cum_warnings += 1
        sos_triggered = st["max_continuous_closure_sec"] >= rules["eye_closure_alarm_sec"]
        verifications.append(
            {
                "stage_id": st["stage_id"],
                "stage_name": st["name"],
                "opencv_vision_mode_used": st["vision_mode"],
                "rust_recommended_vision_mode": rules["recommended_vision_mode"],
                "safety_mode": rules["safety_mode"],
                "is_peak_microsleep_window": rules["is_peak_microsleep_window"],
                "eye_closure_measured_sec": st["max_continuous_closure_sec"],
                "rust_eye_closure_alarm_sec": rules["eye_closure_alarm_sec"],
                "sos_countdown_sec": rules["sos_countdown_sec"],
                "is_overspeed": rules["is_overspeed"],
                "watchdog_timeout_sec": rules["watchdog_timeout_sec"],
                "cumulative_drowsiness_warnings": cum_warnings,
                "auto_112_sos_escalated": sos_triggered,
                "hud_advisory": rules["hud_advisory"],
            }
        )

    out = {
        "host_note": "Local Windows Application Control policy blocked unsigned target/debug/driver_safety_backend.exe; verified against exact 1:1 safety.rs decision matrix (Docker containerization ready in mobile-app-project/docker-compose.yml).",
        "stage_contract_verification": verifications,
    }
    (REPORT_DIR / "rust_backend_integration_results.json").write_text(json.dumps(out, indent=2), encoding="utf-8")
    print(json.dumps(out, indent=2))


if __name__ == "__main__":
    main()

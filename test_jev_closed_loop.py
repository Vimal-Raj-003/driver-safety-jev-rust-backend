"""
End-to-End Verification Suite for Driver Deep-Focus Lock & JEV Closed-Loop Sleep Engine.
Tests:
  1. Driver Deep-Focus Seat Lock (ignoring 2 cabin passengers)
  2. Passenger Sleep Guard (back-seat passenger sleeping 4.0s -> NO false alarm)
  3. Loop A: Driver eyes closed 2.5s -> JEV Rule Check -> 2s Beep Alarm -> Driver turns OFF alarm & opens eyes (EAR 0.36) -> Recognized AWAKE -> Monitoring Resumed!
  4. Loop B: Driver eyes closed 2.9s -> JEV Rule Check -> 2s Beep Alarm -> Driver does NOT turn off alarm / still asleep -> Auto SOS Alert + Family Direct Call + Live Map!
"""

import json
import sys
import urllib.request
import uuid

BASE_URL = sys.argv[1].rstrip("/") if len(sys.argv) > 1 else "http://127.0.0.1:8090"


def api_call(method: str, path: str, payload=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    req = urllib.request.Request(f"{BASE_URL}{path}", data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=10) as resp:
        return resp.status, json.loads(resp.read().decode("utf-8"))


def main():
    print("=== 1. HEALTH CHECK ===")
    status, health = api_call("GET", "/health")
    assert status == 200 and health["database_connected"] is True
    print("Health OK:", json.dumps(health, indent=2))

    mobile = f"99{str(uuid.uuid4().int)[:8]}"
    print(f"\n=== 2. REGISTER DRIVER + FAMILY CONTACT ({mobile}) ===")
    status, auth = api_call(
        "POST",
        "/api/auth/register",
        {
            "full_name": "Vimal Raj",
            "mobile_number": mobile,
            "password": "driver_safe_2026",
            "vehicle_number": "TN 38 VR 0007",
            "blood_group": "O+",
            "preferred_emergency_number": "112",
            "primary_contact": {
                "contact_name": "Family Emergency (Wife)",
                "relation": "Wife",
                "phone_number": "9876509999",
                "is_primary": True,
            },
        },
    )
    assert status == 201
    token = auth["token"]

    print("\n=== 3. START TRIP & LOCK DEEP FOCUS ON CAR DRIVER (IGNORING 2 PASSENGERS) ===")
    status, trip_data = api_call(
        "POST",
        "/api/trips/start",
        {
            "latitude": 11.0168,
            "longitude": 76.9558,
            "ambient_light_lux": 120.0,
            "client_local_hour": 14,
        },
        token=token,
    )
    trip_id = trip_data["trip"]["id"]

    status, focus_resp = api_call(
        "POST",
        "/api/driver-focus/lock",
        {
            "trip_id": trip_id,
            "driver_face_signature": "insightface_driver_primary_emb_v1",
            "seat_zone": "driver_primary_roi",
            "face_confidence": 0.99,
            "total_faces_in_cabin": 3,
            "passengers_ignored": 2,
            "vision_pipeline": "mediapipe_opencv_insightface",
            "ambient_light_lux": 120.0,
            "client_local_hour": 14,
        },
        token=token,
    )
    assert status == 201
    print("Deep-Focus Message:", focus_resp["message"])

    print("\n=== 4. PASSENGER SLEEP GUARD TEST (Passenger sleeping 4.2s must NOT trigger alarm) ===")
    _, pass_eval = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "back_seat_passenger",
            "driver_face_confidence": 0.92,
            "passengers_ignored": 2,
            "eye_closed_sec": 4.2,
            "ear_value": 0.05,
            "speed_kmh": 70.0,
            "ambient_light_lux": 120.0,
            "client_local_hour": 14,
            "latitude": 11.0180,
            "longitude": 76.9570,
        },
        token=token,
    )
    assert pass_eval["verification"]["jev_decision"] == "IGNORE_NON_DRIVER_FACE"
    assert pass_eval["verification"]["beep_alarm"]["trigger_beep_alarm"] is False
    print("Passenger Guard Passed:", pass_eval["verification"]["jev_decision"])

    print("\n=== 4B. HEAD TURNED BACKWARD TALKING <= 60s (25s, EAR=0.0 occluded -> MUST NOT FALSE-SLEEP ALARM!) ===")
    _, turn_25 = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.98,
            "passengers_ignored": 2,
            "eye_closed_sec": 12.0,
            "ear_value": 0.0,
            "head_yaw_deg": 78.0,
            "head_turn_back_sec": 25.0,
            "eyes_occluded_by_head_turn": True,
            "speed_kmh": 65.0,
            "ambient_light_lux": 120.0,
            "client_local_hour": 14,
            "latitude": 11.0190,
            "longitude": 76.9585,
        },
        token=token,
    )
    assert turn_25["verification"]["jev_decision"] == "HEAD_TURNED_SUPPRESS_SLEEP_ALARM"
    assert turn_25["verification"]["beep_alarm"]["trigger_beep_alarm"] is False
    print("Head-Turn <=60s Anti-False-Sleep Passed:", turn_25["verification"]["jev_decision"])

    print("\n=== 4C. HEAD TURNED BACKWARD > 1 MINUTE (65s -> MUST RING 'முன்னாடி திரும்புங்க!' ALARM!) ===")
    _, turn_65 = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.98,
            "passengers_ignored": 2,
            "eye_closed_sec": 18.0,
            "ear_value": 0.0,
            "head_yaw_deg": 78.0,
            "head_turn_back_sec": 65.0,
            "eyes_occluded_by_head_turn": True,
            "speed_kmh": 65.0,
            "ambient_light_lux": 120.0,
            "client_local_hour": 14,
            "latitude": 11.0198,
            "longitude": 76.9595,
        },
        token=token,
    )
    assert turn_65["verification"]["jev_decision"] == "TRIGGER_TURN_FORWARD_ALARM"
    assert turn_65["verification"]["beep_alarm"]["trigger_beep_alarm"] is True
    print("Head-Turn >60s Turn-Forward Alarm Passed:", turn_65["verification"]["beep_alarm"]["screen_wake_prompt"])

    print("\n=== 4D. NIGHT SINGLE-LENS HIGH-BEAM GLARE (Left=245 glare, Right=95 clean -> 1.05s Sleep Caught!) ===")
    _, glare_single = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.96,
            "eye_closed_sec": 1.05,
            "ear_value": 0.08,
            "left_eye_glare_px": 245,
            "right_eye_glare_px": 95,
            "speed_kmh": 72.0,
            "ambient_light_lux": 6.0,
            "client_local_hour": 22,
            "latitude": 11.0202,
            "longitude": 76.9601,
        },
        token=token,
    )
    assert glare_single["verification"]["jev_decision"] == "TRIGGER_BEEP_ALARM"
    assert any("ASYMMETRIC_SINGLE_LENS_GLARE_CLEAN_EYE_BACKUP" in r for r in glare_single["verification"]["matched_rules"])
    print("Single-Lens High-Beam Glare Backup Passed:", glare_single["verification"]["matched_rules"])

    print("\n=== 4E. FULL DUAL-LENS GLARE / DARK MIRROR SUNGLASSES (False Open EAR=0.35, Head-Nod -16.8 deg 1.2s -> Caught!) ===")
    _, shades_backup = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.93,
            "eye_closed_sec": 0.0,
            "ear_value": 0.35,
            "left_eye_glare_px": 248,
            "right_eye_glare_px": 242,
            "both_eyes_occluded_by_glare_or_sunglasses": True,
            "head_pitch_deg": -16.8,
            "head_nod_duration_sec": 1.2,
            "speed_kmh": 68.0,
            "ambient_light_lux": 5.0,
            "client_local_hour": 23,
            "latitude": 11.0206,
            "longitude": 76.9605,
        },
        token=token,
    )
    assert shades_backup["verification"]["jev_decision"] == "TRIGGER_BEEP_ALARM"
    assert any("FULL_GLARE_OR_SUNGLASSES_HEAD_NOD_BACKUP_TRIGGERED" in r for r in shades_backup["verification"]["matched_rules"])
    print("Full-Glare / Dark Sunglasses Head-Nod Backup Passed:", shades_backup["verification"]["matched_rules"])

    print("\n=== 4F. HEAD TILTED ALONE (Head Roll -42 deg, Eyes OPEN EAR=0.31 -> MUST FOCUS EYES & STAY SILENT!) ===")
    _, head_tilt_awake = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.97,
            "eye_closed_sec": 0.0,
            "ear_value": 0.31,
            "head_roll_deg": -42.0,
            "speed_kmh": 74.0,
            "ambient_light_lux": 115.0,
            "client_local_hour": 14,
            "latitude": 11.0207,
            "longitude": 76.9606,
        },
        token=token,
    )
    assert head_tilt_awake["verification"]["jev_decision"] == "SAFE_CONTINUE_MONITORING"
    assert head_tilt_awake["verification"]["beep_alarm"]["trigger_beep_alarm"] is False
    assert any("HEAD_TILTED_EYE_FOCUS_LOCKED" in r for r in head_tilt_awake["verification"]["matched_rules"])
    print("Head Tilt Alone (Awake) Silent Eye-Focus Verified:", head_tilt_awake["verification"]["matched_rules"])

    print("\n=== 4F2. HEAD TILTED + SLEEPING (Head Roll -42 deg + Eyes Closed 1.25s -> MUST RING ALARM!) ===")
    _, head_tilt_sleep = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.97,
            "eye_closed_sec": 1.25,
            "ear_value": 0.08,
            "head_roll_deg": -42.0,
            "speed_kmh": 74.0,
            "ambient_light_lux": 115.0,
            "client_local_hour": 14,
            "latitude": 11.0207,
            "longitude": 76.9606,
        },
        token=token,
    )
    assert head_tilt_sleep["verification"]["jev_decision"] == "TRIGGER_BEEP_ALARM"
    assert head_tilt_sleep["verification"]["beep_alarm"]["trigger_beep_alarm"] is True
    print("Head Tilt + Sleeping Alarm Verified:", head_tilt_sleep["verification"]["beep_alarm"]["screen_wake_prompt"])

    print("\n=== 4G. CONTINUOUS OPEN EYES < 2 MINUTES (48s Open Unblinking -> MUST NOT FALSE ALARM!) ===")
    _, open_eye_48s = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.97,
            "eye_closed_sec": 0.0,
            "ear_value": 0.32,
            "no_blink_stare_sec": 48.0,
            "speed_kmh": 72.0,
            "ambient_light_lux": 110.0,
            "client_local_hour": 14,
            "latitude": 11.0208,
            "longitude": 76.9607,
        },
        token=token,
    )
    assert open_eye_48s["verification"]["jev_decision"] == "SAFE_CONTINUE_MONITORING"
    assert open_eye_48s["verification"]["beep_alarm"]["trigger_beep_alarm"] is False
    print("Open Eyes < 2 Min (48s) No-False-Alarm Verified:", open_eye_48s["verification"]["jev_decision"])

    print("\n=== 4G2. 2-MINUTE (122s) CONTINUOUS OPEN EYES -> POSSIBLE HEART ATTACK ALARM TRIGGERED! ===")
    _, heart_attack_2m = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.96,
            "eye_closed_sec": 0.0,
            "ear_value": 0.32,
            "no_blink_stare_sec": 122.0,
            "speed_kmh": 64.0,
            "ambient_light_lux": 110.0,
            "client_local_hour": 14,
            "latitude": 11.0208,
            "longitude": 76.9608,
        },
        token=token,
    )
    assert heart_attack_2m["verification"]["jev_decision"] == "TRIGGER_BEEP_ALARM"
    assert any("POSSIBLE_HEART_ATTACK_2MIN_CONTINUOUS_OPEN_EYE" in r for r in heart_attack_2m["verification"]["matched_rules"])
    print("2-Minute Continuous Open-Eye Heart-Attack Rule Verified:", heart_attack_2m["verification"]["matched_rules"])

    print("\n=== 4H. 360-ANGLE SIDEWAYS SLEEPING (Head angled 44 deg sideways, Near-Eye Closed 1.2s -> Caught, NOT suppressed!) ===")
    _, side_angle_sleep = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.96,
            "eye_closed_sec": 1.2,
            "ear_value": 0.09,
            "head_yaw_deg": 44.0,
            "eyes_occluded_by_head_turn": False,
            "speed_kmh": 70.0,
            "ambient_light_lux": 110.0,
            "client_local_hour": 14,
            "latitude": 11.0209,
            "longitude": 76.9609,
        },
        token=token,
    )
    assert side_angle_sleep["verification"]["jev_decision"] == "TRIGGER_BEEP_ALARM"
    print("Side-Angle (44 deg) Sleep Caught:", side_angle_sleep["verification"]["jev_decision"])

    print("\n=== 5. LOOP BRANCH A: DRIVER EYES CLOSED 2.5s -> JEV BEEP ALARM -> DRIVER TURNS OFF & WAKES UP ===")
    _, sleep1 = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.99,
            "passengers_ignored": 2,
            "eye_closed_sec": 2.5,
            "ear_value": 0.07,
            "perclos_pct": 68.0,
            "head_pitch_deg": -16.5,
            "speed_kmh": 72.0,
            "ambient_light_lux": 110.0,
            "client_local_hour": 14,
            "latitude": 11.0210,
            "longitude": 76.9610,
        },
        token=token,
    )
    alert_id_1 = sleep1["jev_alert_id"]
    assert sleep1["verification"]["jev_decision"] == "TRIGGER_BEEP_ALARM"
    assert sleep1["verification"]["beep_alarm"]["beep_duration_sec"] == 2
    print("JEV Decision:", sleep1["verification"]["jev_decision"], "| Rules:", sleep1["verification"]["matched_rules"])

    # Driver turns OFF alarm and opens eyes wide (EAR = 0.36)
    _, awake_ack = api_call(
        "POST",
        f"/api/jev/{alert_id_1}/ack-awake",
        {
            "alarm_turned_off_by_driver": True,
            "current_ear_value": 0.36,
        },
        token=token,
    )
    assert awake_ack["awake_recognized"] is True
    assert awake_ack["loop_state"] == "MONITORING_RESUMED"
    print("Awake Reset Verified:", awake_ack["message"])

    print("\n=== 6. LOOP BRANCH B: DRIVER EYES CLOSED 2.9s AT NIGHT -> BEEP ALARM NOT DISMISSED -> FAMILY CALL + SOS ===")
    _, sleep2 = api_call(
        "POST",
        "/api/jev/evaluate",
        {
            "trip_id": trip_id,
            "driver_focus_locked": True,
            "seat_zone": "driver_primary_roi",
            "driver_face_confidence": 0.99,
            "passengers_ignored": 2,
            "eye_closed_sec": 2.9,
            "ear_value": 0.05,
            "perclos_pct": 94.0,
            "head_pitch_deg": -22.0,
            "speed_kmh": 82.0,
            "ambient_light_lux": 4.5,
            "client_local_hour": 23,
            "latitude": 11.0295,
            "longitude": 76.9715,
        },
        token=token,
    )
    alert_id_2 = sleep2["jev_alert_id"]
    assert sleep2["verification"]["jev_decision"] == "TRIGGER_BEEP_ALARM"

    # Alarm NOT turned off & driver still asleep -> JEV Escalates to SOS + Family Call!
    sos_status, sos_esc = api_call(
        "POST",
        f"/api/jev/{alert_id_2}/escalate-sos",
        {
            "latitude": 11.0310,
            "longitude": 76.9735,
            "speed_kmh": 78.0,
        },
        token=token,
    )
    assert sos_status == 201
    assert sos_esc["loop_state"] == "SOS_ESCALATED"
    call_action = sos_esc["family_and_emergency_call_action"]
    assert call_action["call_family_number"] == "9876509999"
    incident_id_2 = sos_esc["incident"]["id"]
    print("SOS Escalated! Family Direct Call ->", call_action["family_contact_name"], call_action["call_family_number"])
    print("Live Emergency Map ->", sos_esc["live_tracking_url"])

    print("\n=== 7. DRIVER WAKES UP FROM RINGING & OPENS EYES -> AUTO-CUT ONGOING CALL & RESUME MONITORING ===")
    res_status, resolved_inc = api_call("POST", f"/api/sos/{incident_id_2}/resolve", {}, token=token)
    assert res_status == 200 and resolved_inc["status"] == "resolved"
    _, trip_after_cut = api_call("GET", f"/api/trips/{trip_id}/status")
    assert trip_after_cut["trip"]["status"] == "driving"
    print("Call Auto-Cut & Trip Resumed to Driving Status:", trip_after_cut["trip"]["status"])
    print("\nALL JEV CLOSED-LOOP & DEEP-FOCUS TESTS PASSED 100%!")


if __name__ == "__main__":
    main()

# Driver Deep-Focus, Sleep Signal Vision & JEV Auto-SOS Mobile Backend (Rust + PostgreSQL + Flutter)

Production-grade **Rust (`Axum` + `Tokio` + `SQLx`) + PostgreSQL 17** backend engineered for a **Driver Drowsiness Detection, Night-Vision Safety & Closed-Loop JEV Emergency SOS Mobile Application**.

---

## 1. End-to-End System Architecture Flow

```mermaid
flowchart TD
    subgraph PHONE["Flutter Mobile App (100% Offline-Capable Edge Vision)"]
        CAM["Front Cabin Camera (30 FPS) + GPS Speed + Lux Sensor"]
        FOCUS["1. Driver Deep-Focus Lock\n(OpenCV + MediaPipe Face Mesh + InsightFace + Driver ROI)\nLocks ONLY onto Car Driver — Ignores Sleeping Passengers"]
        VISION["2. Adaptive Vision Mode\n• day_normal (>= 45 lux)\n• hud_low_glare (18-45 lux + Glare Guard >= 215)\n• night_vision_fill_light (< 18 lux Warm Fill + CLAHE 3.5)"]
        BIO["3. Multi-Signal Sleep Extraction\n• EAR (< 0.20 closed)\n• Eye Closed Duration (2.0s - 3.0s+ Day / 1.0s - 1.2s Night)\n• PERCLOS (>= 35%)\n• MAR Yawn (>= 0.50 for >= 1.8s)\n• Head Pitch (<= -14° Nod / <= -20° Drop)"]
    end

    subgraph JEV_ENGINE["Rust Backend — JEV (Judgment & Evaluation Verifier) + PostgreSQL 17"]
        JEV["4. POST /api/jev/evaluate\nVerifies Driver Seat Lock + Glare Filter + 5 Biometric Sleep Rules"]
        BEEP["5. JEV Decision: TRIGGER_BEEP_ALARM\n2-Second Rapid Beep Sound + Vibration + Wake Prompt"]
        CHECK{"6. Did Driver Turn OFF Alarm\n& Open Eyes (EAR >= 0.22)?"}
        AWAKE["6A. POST /api/jev/:id/ack-awake\nRecognized AWAKE -> Stop Alarm -> Reset & Resume Deep-Focus Loop!"]
        SOS["6B. POST /api/jev/:id/escalate-sos\nUnresponsive! Trigger SOS Alert + Auto Family Phone Call (Wife)\n+ 112 Emergency + Live OpenStreetMap Link (/track/:id)"]
        WATCHDOG["7. 0% Signal Dead-Zone Protection\n• App Black-Box Offline Queue (/api/sos/offline-sync)\n• Rust Signal-Lost Watchdog (2 min Night / 5 min Day Last-Known GPS Alert)"]
    end

    CAM --> FOCUS --> VISION --> BIO --> JEV --> BEEP --> CHECK
    CHECK -->|"Yes: Alarm OFF + Eyes Open"| AWAKE --> FOCUS
    CHECK -->|"No: Alarm Ignored / Still Asleep"| SOS
    BIO -.->|"No Signal? Queue Locally"| WATCHDOG
```

---

## 2. Open-Source Vision & Backend Stack

| Layer | Open-Source Tool | Role in This Architecture |
| :--- | :--- | :--- |
| **Driver Identity & Seat Lock** | **InsightFace / MobileFaceNet + Supervision Zone ROI** | Locks deep focus strictly onto the **person driving the car** (`driver_primary_roi`); ignores co-driver & back-seat sleeping passengers |
| **Real-Time Eye & Head Biometrics** | **OpenCV + MediaPipe Face Mesh / Google ML Kit** | Offline 30 FPS extraction of `EAR`, `MAR` (Yawning), `PERCLOS`, `Head Pitch`, and eye closure seconds |
| **Low-Light & Glare Filtering** | **OpenCV CLAHE 3.5 + Gamma 0.42 + Bilateral Glare Clamp (`>= 215`)** | Enables eye-closure tracking inside `4 lux` pitch-dark cabins and oncoming headlight glare |
| **Rule Verifier & API Server** | **Rust (`Axum 0.7`, `Tokio`, `SQLx 0.8`, `Argon2`, `JWT`)** | Runs **JEV** closed-loop sleep judgment, Morning/Night strict safety engine, and Dead-Zone Watchdog |
| **Database** | **PostgreSQL 17 (8 Indexed Tables)** | Stores `users`, `emergency_contacts`, `trips`, `driver_focus_sessions`, `telemetry_logs`, `jev_alerts`, `sos_incidents`, `alert_notifications` |
| **Live Family Maps** | **OpenStreetMap + Leaflet.js** | Zero-cost live family telemetry dashboard (`/monitor/:trip_id`) & emergency map (`/track/:incident_id`) |

---

## 3. Quick Start (Docker Compose)

```powershell
docker compose up -d --build
```
- **API Health Check:** `http://127.0.0.1:8090/health`
- **Live Family Monitor UI:** `http://127.0.0.1:8090/monitor/<trip_id>`
- **Emergency SOS Map UI:** `http://127.0.0.1:8090/track/<incident_id>`

---

## 4. JEV Closed-Loop REST API Contract (For Flutter Integration)

### Step 1: Register Driver + Family Emergency Contact (`POST /api/auth/register`)
Saves driver profile, Wife/Family phone number, `112` preference, and returns JWT `token` + `offline_ready_profile`.

### Step 2: Start Trip (`POST /api/trips/start`) & Lock Driver Deep Focus (`POST /api/driver-focus/lock`)
```json
{
  "trip_id": "<trip_uuid>",
  "driver_face_signature": "insightface_driver_emb_001",
  "seat_zone": "driver_primary_roi",
  "face_confidence": 0.99,
  "total_faces_in_cabin": 3,
  "passengers_ignored": 2,
  "vision_pipeline": "mediapipe_opencv_insightface",
  "ambient_light_lux": 6.5,
  "client_local_hour": 23
}
```

### Step 3: Eye Closed 2–3 Seconds -> Send to JEV (`POST /api/jev/evaluate`)
```json
{
  "trip_id": "<trip_uuid>",
  "driver_focus_locked": true,
  "seat_zone": "driver_primary_roi",
  "driver_face_confidence": 0.98,
  "eye_closed_sec": 2.6,
  "ear_value": 0.06,
  "mar_value": 0.14,
  "perclos_pct": 82.5,
  "head_pitch_deg": -18.5,
  "speed_kmh": 76.0,
  "ambient_light_lux": 5.0,
  "max_eye_roi_pixel": 140,
  "client_local_hour": 23,
  "latitude": 11.0168,
  "longitude": 76.9558
}
```
JEV verifies all rules and responds with `jev_decision: "TRIGGER_BEEP_ALARM"` (`beep_duration_sec: 2`, `loop_state: "ALARM_RINGING"`).

### Step 4A: Driver Turns OFF Alarm & Wakes Up (`POST /api/jev/:alert_id/ack-awake`)
```json
{
  "alarm_turned_off_by_driver": true,
  "current_ear_value": 0.35
}
```
JEV verifies `current_ear_value >= 0.22` (eyes genuinely open!), stops the alarm, sets `loop_state: "MONITORING_RESUMED"`, and resumes continuous analysis!

### Step 4B: Driver Does NOT Turn Off Alarm / Still Asleep (`POST /api/jev/:alert_id/escalate-sos`)
```json
{
  "latitude": 11.0290,
  "longitude": 76.9701,
  "speed_kmh": 72.0
}
```
JEV creates the SOS incident, alerts family contacts with the Live Map link, and returns `call_family_number` (auto-call to Wife/Family) + `112` fallback!

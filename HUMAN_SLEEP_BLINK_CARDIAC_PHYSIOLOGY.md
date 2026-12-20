# Human Oculomotor, Sleep, Open-Eye Microsleep & Cardiac Syncope Physiology Specification
**System Reference for DriveGuard 360° PTZ Vision & Rust Safety Engine**

This clinical and automotive Driver Monitoring System (DMS) specification defines the exact physiological signatures that separate **normal human blinking** from **closed-eye microsleep**, **open-eye microsleep (highway hypnosis / dream trance)**, and **acute medical / cardiac emergencies (chest pain, myocardial infarction, syncope)** across any head angle.

---

## 1. Normal Human Blink vs. Drowsy Eyelid Closure

| Physiological State | Eyelid Closure Duration | Blink Rate (per min) | Eyelid Velocity & Gaze Signature | System Reaction |
| :--- | :--- | :--- | :--- | :--- |
| **Normal Spontaneous Blink** | **`100 ms – 350 ms`** (avg `150–220 ms`) | `10 – 20` blinks/min (every `3s – 6s`) | Snappy reflex closure & rapid reopening; active road/mirror saccades | **SAFE:** Reset open-eye timer & record healthy blink heartbeat |
| **Early Fatigue / Heavy Eyelids** | **`400 ms – 840 ms`** | Erratic (`> 25/min` fighting sleep, or `< 6/min` sluggish) | Slow eyelid droop velocity; frequent sustained yawns (`MAR >= 0.52` for `>= 1.8s`) | **PRE-CAUTION:** Status pill turns Amber (`Stay Alert`); burst camera to `22 FPS` |
| **Closed-Eye Microsleep (Day)** | **`>= 1.00 s` (`1000 ms`)** | Collapsed (`0` reopen) | Continuous closure (`EAR < 68%` of personal baseline or `eyeBlink >= 0.44`) | **CRITICAL ALARM:** Immediate high-dB `"Be Alert!"` Siren + `10s` Zero-Touch Auto Family Call |
| **Closed-Eye Microsleep (Night)** | **`>= 0.85 s` (`850 ms`)** | Collapsed (`0` reopen) | Circadian melatonin peak (`18:30 – 06:00`); stricter threshold | **CRITICAL ALARM:** Immediate high-dB `"Be Alert!"` Siren + `10s` Zero-Touch Auto Family Call |

---

## 2. 2-Minute (`120 Seconds`) Continuous Open-Eye Heart-Attack / Medical Freeze Rule ("2 நிமிடம் தொடர்ந்து கண் திறந்திருந்தால் ஹார்ட் அட்டாக் எச்சரிக்கை")

1. **No False Irritation Under 2 Minutes:** Focused highway drivers occasionally suppress blinking for `20–60 seconds` without being asleep or unconscious. Triggering an alarm at `18s` causes human irritation and false alarms.
2. **Strict `120.0 Seconds` (`2 Minutes`) Continuous Unblinking Open-Eye Trigger:**
   - When the driver's eyes remain **continuously open without a single blink (`no_blink_stare_sec >= 120.0s`)**, DriveGuard classifies the state as **`POSSIBLE_HEART_ATTACK_2MIN_CONTINUOUS_OPEN_EYE`** (possible myocardial infarction / acute medical freeze / open-eye unconsciousness).
   - Fires the high-dB `"Be Alert!"` dual-harmonic siren + **10-second Zero-Touch Automatic Family Call & Live GPS Location transfer**.
3. **Mandatory Active-Blink Recovery Rule:** Because the driver's eyes are *already open* during a 2-minute open-eye emergency, the alarm requires **active conscious blinking** (or tapping `"I'm Awake"`) to dismiss and cut any ongoing call.

---

## 3. Head-Tilt Eye-Focus Rule ("தலையை சாய்த்தால் மட்டும் அலாரம் அடிக்கக் கூடாது — சாய்ந்து தூங்கினால் மட்டுமே அலாரம்!")

1. **Never Alarm on Head Tilt Alone:** Drivers naturally tilt or rest their head (`±18°` to `±48°` roll) while driving comfortably. Tilting the head with open, blinking eyes (`HEAD_TILTED_EYE_FOCUS_LOCKED`) produces **ZERO alarm**.
2. **Eye-Centered Counter-Rotation Focus:** Whenever head tilt `|roll| >= 18°` is detected, the vision pipeline centers its rotation pivot directly on the **midpoint between both eyes (`eyeMidX, eyeMidY`)** and counter-rotates by `-roll` so eyelid closure (`EAR` + `eyeBlink`) is tracked accurately at any tilt angle.
3. **Tilted + Sleeping Trigger:** If the driver tilts their head **AND closes their eyes to sleep (`>= 1.15s` Day / `>= 1.00s` Night)**, DriveGuard immediately rings the loud `"Be Alert!"` alarm!

---

## 4. 360°-Style Multi-Angle Virtual-PTZ (Pan-Tilt-Zoom) Face & Eye Tracking

Standard front-camera models fail when the phone is mounted off-axis or the driver leans sideways. DriveGuard implements a **3-Stage Virtual-PTZ Pipeline**:
1. **Near-Eye Perspective Weighting (`0°` to `±62°` Yaw):**
   - Never disables sleep detection on angled/side poses (`|yaw| < 62°`).
   - Dynamically weights the **camera-facing eye at `92%`** when `|yaw| >= 18°` so side-angle sleeping is caught with the same `1.0s` precision as straight-ahead driving.
   - Only classifies `> 65°` upright active turn as "Looking Backward" (suppressing false eye-closure up to `60s`, then alerting `"முன்னாடி திரும்புங்க!"`).
2. **Dynamic Virtual-PTZ Digital Crop & Roll-Deskew (`-45°` to `+45°` Tilt Sweep):**
   - Tracks driver centroid `(cx, cy)` across the entire wide camera sensor.
   - When head roll exceeds `±18°` or upright detection drops a frame, crops a `1.55x` zoomed ROI around the driver's last-known region and **counter-rotates (`-roll` / `±38°` sweep)** before landmark inference — keeping eye & mouth landmarks locked even when leaning sideways on the car window or seat.
3. **Persistent Background Execution Across In-App Navigation Map & Menus:**
   - Once **`Start Driving`** is active, camera stream + PTZ biometric loop + voice listener remain continuously active in the background even while the driver views the **Live Navigation Map** or edits settings inside the app.

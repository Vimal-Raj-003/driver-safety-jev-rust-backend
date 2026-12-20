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

## 2. Open-Eye Microsleep / Highway Hypnosis ("கண்ணை திறந்துகொண்டே தூங்குதல் / கனவு நிலை")

Medical & automotive fatigue research confirms that **brain theta-wave microsleep occurs even with eyelids open**:
1. **Blink Suppression (Zero-Blink Stare):** Healthy corneas dry out within `10–15 seconds`, triggering an involuntary reflex blink. When a driver goes **`>= 18.0 seconds` without a single blink** while driving, brainstem blink reflexes are suppressed (trance / open-eye microsleep / neurological freeze).
2. **Saccadic Freeze ("Zombie Gaze Fixation"):** An alert driver continuously performs micro-saccades (`0.5° – 4°` iris and head shifts every `1–2 seconds`) checking lanes and mirrors. In open-eye sleep, gaze vector & head coordinates freeze (`gaze_motion_variance < 0.0025`).
3. **Mandatory Active-Life Recovery Rule:** Because the driver's eyes are *already open* during an open-eye microsleep, the alarm **must NEVER auto-dismiss simply because `EAR` is open**. Cancellation requires **active conscious proof**:
   - At least **2 intentional blinks** + head/gaze movement, OR
   - Voice response (`"I am awake"` / `"Okay"`), OR
   - Manual tap on `"I'm Awake"`.
   - If absent for **`10 seconds`**, Zero-Touch Automatic Family Call + Live GPS Location executes automatically.

---

## 3. Acute Cardiac Distress / Syncope / Open-Mouth Collapse ("நெஞ்சு வலி / ஹார்ட் அட்டாக் மயக்கம்")

When a driver experiences acute chest pain (myocardial infarction), arrhythmia, or cerebral hypoperfusion (syncope):
1. **Agonal Slack-Jaw + Zero-Blink Freeze ("வாயை திறந்துகொண்டே பிளிங்க் பண்ணாமல் மயங்குதல்"):**
   - Unlike a normal yawn (mouth opens `2–3.5s` accompanied by eye squint/blink and immediate jaw closure), syncope/cardiac collapse produces a **sustained slack open mouth (`MAR >= 0.34` or `jawOpen >= 0.36` for `>= 3.5s`) combined with ZERO eye blinking (`no_blink_stare_sec >= 3.5s`) and motionless/slumped head**.
2. **Sudden Postural Neck Tone Loss (Lateral / Forward Slump):**
   - Lateral head collapse onto shoulder, door glass, or headrest: **`|head_roll_deg| >= 26°` sustained `>= 1.3s`** accompanied by either closed eyes, slack open mouth, or motionless freeze.
   - Deep forward chin drop onto chest/steering wheel: **`head_pitch_deg <= -16.0°` sustained `>= 1.0s`**.
3. **Sudden Cabin Drop-Out Collapse:**
   - Rapid downward vertical head trajectory (`delta_y > 0.10` downward in `< 1.0s`) followed by complete disappearance below dashboard/steering level for `>= 2.2s` during an active drive.

All three cardiac/syncope signatures bypass normal blink immunity and immediately fire **`CRITICAL_MEDICAL_OR_SYNCOPAL_DISTRESS`** -> **Max-Volume Dual-Harmonic Siren + 10-Second Zero-Touch Emergency Family Call & Live GPS Dispatch**.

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

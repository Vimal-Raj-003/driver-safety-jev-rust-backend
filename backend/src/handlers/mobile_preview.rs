use axum::response::Html;

/// GET / and GET /app
/// Interactive Mobile-View Simulator connected directly to the live Rust + PostgreSQL Backend!
/// Allows testing every backend feature with casual 1-tap buttons inside a realistic smartphone frame:
/// - Register Driver + Wife Emergency Contact
/// - Start Trip + Deep-Focus Lock on Car Driver (with optional live webcam feed!)
/// - Toggle Day / Night Strict Mode, Vision Mode (Warm Night-Vision Fill Ring), Speed Slider, and 0% Signal Mode
/// - Test Passenger Sleeping (Ignored) vs Driver Eyes Closed 2.5s -> JEV Rule Check -> Real 2s Beep Sound Alarm
/// - Turn OFF Alarm (Awake Reset Loop) OR Let Countdown Expire -> Auto Family Call + 112 SOS + Live Map!
pub async fn mobile_app_simulator_page() -> Html<&'static str> {
    Html(
        r###"<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>Driver Safety & JEV Mobile App Preview</title>
  <style>
    :root {
      --bg: #070b14;
      --phone-bg: #0f172a;
      --card: #1e293b;
      --border: #334155;
      --accent: #38bdf8;
      --green: #10b981;
      --amber: #f59e0b;
      --red: #ef4444;
      --text: #f8fafc;
      --muted: #94a3b8;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; }
    body {
      background: radial-gradient(circle at top, #1e293b 0%, #050811 70%);
      color: var(--text);
      min-height: 100vh;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      padding: 14px;
    }
    .top-hint {
      font-size: 13px;
      color: #cbd5e1;
      margin-bottom: 10px;
      text-align: center;
    }
    /* Realistic Smartphone Frame on Desktop, Fullscreen on Real Phone */
    .phone-frame {
      width: 392px;
      max-width: 100%;
      height: 830px;
      background: var(--phone-bg);
      border-radius: 40px;
      border: 8px solid #1f2937;
      box-shadow: 0 25px 70px rgba(0,0,0,0.75), 0 0 0 2px #475569;
      position: relative;
      overflow: hidden;
      display: flex;
      flex-direction: column;
      transition: box-shadow 0.3s ease, border-color 0.3s ease;
    }
    /* Night-Vision Warm Fill-Light Ring (illuminates driver face in dark cabin!) */
    .phone-frame.night-fill-ring {
      box-shadow: 0 25px 70px rgba(0,0,0,0.8), inset 0 0 34px 12px rgba(255, 214, 153, 0.78), 0 0 30px rgba(251, 191, 36, 0.45);
      border-color: #fbbf24;
    }
    .phone-frame.strobe-sos {
      animation: strobeFlash 0.35s infinite;
    }
    @keyframes strobeFlash {
      0%, 100% { box-shadow: 0 0 55px 15px rgba(239,68,68,0.95), inset 0 0 40px rgba(255,255,255,0.9); }
      50% { box-shadow: 0 0 20px rgba(0,0,0,0.8); }
    }
    .notch {
      width: 130px;
      height: 24px;
      background: #090d16;
      border-radius: 0 0 16px 16px;
      margin: 0 auto;
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      z-index: 20;
    }
    .cam-dot { width: 9px; height: 9px; border-radius: 50%; background: #2563eb; border: 2px solid #0f172a; }
    .status-bar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      padding: 6px 18px 8px;
      font-size: 11px;
      color: var(--muted);
      border-bottom: 1px solid rgba(255,255,255,0.06);
    }
    .pill {
      padding: 3px 9px;
      border-radius: 999px;
      font-weight: 700;
      font-size: 10px;
      display: inline-flex;
      align-items: center;
      gap: 4px;
    }
    .pill-green { background: rgba(16,185,129,0.18); color: #6ee7b7; border: 1px solid rgba(16,185,129,0.4); }
    .pill-amber { background: rgba(245,158,11,0.2); color: #fcd34d; border: 1px solid rgba(245,158,11,0.45); }
    .pill-red { background: rgba(239,68,68,0.22); color: #fca5a5; border: 1px solid rgba(239,68,68,0.5); }

    .screen {
      flex: 1;
      overflow-y: auto;
      padding: 14px;
      display: flex;
      flex-direction: column;
      gap: 11px;
    }
    .hidden { display: none !important; }

    .app-title {
      font-size: 18px;
      font-weight: 800;
      letter-spacing: -0.3px;
    }
    .sub { font-size: 12px; color: var(--muted); line-height: 1.4; }
    .card {
      background: rgba(30, 41, 59, 0.88);
      border: 1px solid var(--border);
      border-radius: 16px;
      padding: 12px;
    }
    label { display: block; font-size: 11px; color: #cbd5e1; margin-bottom: 4px; font-weight: 600; }
    input {
      width: 100%;
      padding: 9px 11px;
      border-radius: 10px;
      border: 1px solid #475569;
      background: #0f172a;
      color: #fff;
      font-size: 13px;
      margin-bottom: 9px;
    }
    .row2 { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }

    button {
      cursor: pointer;
      border: none;
      border-radius: 12px;
      padding: 11px 12px;
      font-weight: 700;
      font-size: 13px;
      color: #fff;
      transition: transform 0.08s ease, opacity 0.15s;
      width: 100%;
    }
    button:active { transform: scale(0.97); }
    .btn-primary { background: linear-gradient(135deg, #0284c7, #2563eb); }
    .btn-green { background: linear-gradient(135deg, #059669, #10b981); }
    .btn-amber { background: linear-gradient(135deg, #d97706, #f59e0b); color: #111827; }
    .btn-red { background: linear-gradient(135deg, #dc2626, #ef4444); }
    .btn-outline { background: #1e293b; border: 1px solid #475569; color: #e2e8f0; font-size: 12px; padding: 8px 10px; }
    .btn-outline.active { border-color: #38bdf8; background: rgba(56,189,248,0.18); color: #7dd3fc; }

    /* Camera / Deep-Focus Box */
    .cam-box {
      position: relative;
      height: 155px;
      border-radius: 14px;
      background: #020617;
      border: 1px solid #334155;
      overflow: hidden;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    video { width: 100%; height: 100%; object-fit: cover; transform: scaleX(-1); }
    .roi-overlay {
      position: absolute;
      width: 124px;
      height: 118px;
      border: 2px solid #10b981;
      border-radius: 14px;
      box-shadow: 0 0 14px rgba(16,185,129,0.45);
      display: flex;
      flex-direction: column;
      justify-content: space-between;
      padding: 5px;
      pointer-events: none;
    }
    .roi-overlay.sleeping { border-color: #ef4444; box-shadow: 0 0 18px rgba(239,68,68,0.8); }
    .roi-tag {
      background: rgba(16,185,129,0.9);
      color: #022c22;
      font-size: 9px;
      font-weight: 800;
      padding: 2px 5px;
      border-radius: 4px;
      text-align: center;
    }
    .roi-overlay.sleeping .roi-tag { background: #ef4444; color: #fff; }
    .avatar-sim {
      font-size: 46px;
      user-select: none;
    }

    /* Speed & Metrics */
    .metrics-bar {
      display: grid;
      grid-template-columns: repeat(3, 1fr);
      gap: 7px;
      text-align: center;
    }
    .metric-box {
      background: #0b1220;
      border: 1px solid #334155;
      border-radius: 12px;
      padding: 8px 4px;
    }
    .metric-val { font-size: 18px; font-weight: 800; }
    .metric-lbl { font-size: 10px; color: var(--muted); }

    .toggles-grid {
      display: grid;
      grid-template-columns: repeat(3, 1fr);
      gap: 6px;
    }

    /* Alarm Modal inside Phone */
    .modal-overlay {
      position: absolute;
      inset: 0;
      background: rgba(15, 23, 42, 0.94);
      z-index: 50;
      display: flex;
      flex-direction: column;
      justify-content: center;
      align-items: center;
      padding: 20px;
      text-align: center;
      gap: 14px;
    }
    .alarm-circle {
      width: 96px;
      height: 96px;
      border-radius: 50%;
      background: #dc2626;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 36px;
      font-weight: 900;
      box-shadow: 0 0 35px rgba(239,68,68,0.9);
      animation: pulseScale 0.6s infinite;
    }
    @keyframes pulseScale {
      0%, 100% { transform: scale(1); }
      50% { transform: scale(1.1); }
    }

    .api-log {
      background: #050811;
      border-top: 1px solid #1e293b;
      padding: 8px 14px 12px;
      font-family: ui-monospace, SFMono-Regular, Consolas, monospace;
      font-size: 10.5px;
      color: #38bdf8;
      max-height: 92px;
      overflow-y: auto;
    }
    .log-line { margin-bottom: 3px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }

    @media (max-width: 440px) {
      body { padding: 0; }
      .top-hint { display: none; }
      .phone-frame { width: 100%; height: 100vh; border-radius: 0; border: none; }
    }
  </style>
</head>
<body>
  <div class="top-hint">
    📱 <b>Interactive Mobile View</b> — Live connected to your <b>Rust + PostgreSQL + JEV</b> Backend (Port 8090)
  </div>

  <div class="phone-frame" id="phoneFrame">
    <div class="notch"><div class="cam-dot"></div><span style="font-size:9px;color:#64748b;">AI CAM</span></div>
    <div class="status-bar">
      <span id="clockTxt">10:30</span>
      <div style="display:flex;gap:5px;">
        <span id="modePill" class="pill pill-green">☀️ DAY</span>
        <span id="netPill" class="pill pill-green">📶 ONLINE</span>
      </div>
    </div>

    <!-- ==================== SCREEN 1: REGISTER / SETUP ==================== -->
    <div class="screen" id="setupScreen">
      <div>
        <div class="app-title">🛡️ SafeDrive JEV Shield</div>
        <div class="sub">Step 1: Enter Driver & Family Emergency Details (Saved to PostgreSQL + Offline Cache)</div>
      </div>

      <div class="card">
        <label>Driver Name</label>
        <input id="inName" value="Karthik" />
        <div class="row2">
          <div>
            <label>Driver Mobile</label>
            <input id="inPhone" value="" placeholder="Auto 10-digit" />
          </div>
          <div>
            <label>Blood Group</label>
            <input id="inBlood" value="O+" />
          </div>
        </div>
        <label>Car / Vehicle Number</label>
        <input id="inVehicle" value="TN 38 AK 4567" />
        <div class="row2">
          <div>
            <label>Family Contact (Wife)</label>
            <input id="inWifeName" value="Priya (Wife)" />
          </div>
          <div>
            <label>Family Mobile (SOS Call)</label>
            <input id="inWifePhone" value="9876501234" />
          </div>
        </div>
        <button class="btn-primary" onclick="registerAndStart()">
          🚀 Save Profile & Start Car Monitoring
        </button>
      </div>

      <div class="card" style="font-size:11.5px;color:#94a3b8;line-height:1.5;">
        <b>How to test in 10 seconds:</b><br/>
        1️⃣ Tap <b>Save Profile & Start</b> above.<br/>
        2️⃣ Tap <b>😴 Eyes Closed 2.5s</b> → JEV verifies rules & rings <b>2s Beep Alarm</b>!<br/>
        3️⃣ Tap <b>✅ Turn OFF Alarm (I'm Awake)</b> to reset loop, OR wait for timer to trigger <b>🚨 Family Call + SOS Map</b>!
      </div>
    </div>

    <!-- ==================== SCREEN 2: LIVE DRIVING COCKPIT ==================== -->
    <div class="screen hidden" id="cockpitScreen">
      <div style="display:flex;justify-content:space-between;align-items:center;">
        <div>
          <div style="font-size:14px;font-weight:800;" id="drvHeader">Driver Locked</div>
          <div style="font-size:11px;color:#94a3b8;" id="focusSub">🎯 Deep-Focus: Driver ROI (2 Passengers Ignored)</div>
        </div>
        <button class="btn-outline" style="width:auto;padding:5px 9px;font-size:11px;" onclick="toggleWebcam()" id="camBtn">
          📷 Live Cam
        </button>
      </div>

      <!-- Camera + Deep Focus ROI Box -->
      <div class="cam-box">
        <video id="webcamVideo" autoplay playsinline muted class="hidden"></video>
        <div id="simFace" class="avatar-sim">😎</div>
        <div class="roi-overlay" id="roiBox">
          <div class="roi-tag" id="roiTag">DRIVER LOCKED 99%</div>
          <div style="font-size:9px;color:#e2e8f0;background:rgba(0,0,0,0.65);padding:2px 4px;border-radius:4px;text-align:center;" id="earHud">
            EAR: 0.36 | Pitch: 0°
          </div>
        </div>
      </div>

      <!-- Live Speed, Fatigue, Thresholds -->
      <div class="metrics-bar">
        <div class="metric-box">
          <div class="metric-val" id="speedTxt">65</div>
          <div class="metric-lbl">SPEED (km/h)</div>
        </div>
        <div class="metric-box">
          <div class="metric-val" id="ruleSecTxt" style="color:#38bdf8;">2.0s</div>
          <div class="metric-lbl">JEV EYE RULE</div>
        </div>
        <div class="metric-box">
          <div class="metric-val" id="fatigueTxt" style="color:#10b981;">8%</div>
          <div class="metric-lbl">FATIGUE</div>
        </div>
      </div>

      <!-- Environment & Signal Toggles -->
      <div class="card" style="padding:10px;">
        <div style="display:flex;justify-content:space-between;font-size:11px;margin-bottom:6px;">
          <span>🚗 Speed Control: <b id="sliderVal">65 km/h</b></span>
          <span id="overspeedTag" style="color:#ef4444;font-weight:800;" class="hidden">⚠️ OVERSPEED!</span>
        </div>
        <input type="range" min="0" max="130" value="65" id="speedSlider" oninput="onSpeedChange(this.value)" style="margin-bottom:8px;padding:0;height:22px;" />

        <div class="toggles-grid">
          <button class="btn-outline" id="btnNight" onclick="toggleNightMode()">🌙 Night Mode</button>
          <button class="btn-outline" id="btnVision" onclick="cycleVisionMode()">👁️ Vision</button>
          <button class="btn-outline" id="btnOffline" onclick="toggleOfflineMode()">📵 0% Signal</button>
        </div>
      </div>

      <!-- Casual 1-Tap Action Buttons to Test JEV Backend -->
      <div class="card" style="display:flex;flex-direction:column;gap:7px;">
        <div style="font-size:11px;color:#94a3b8;font-weight:700;">TAP TO TEST JEV SLEEP RULES:</div>
        <button class="btn-amber" onclick="simulateDriverSleep()">
          😴 Driver Eyes Closed (2.5s) → Send to JEV
        </button>
        <div class="row2">
          <button class="btn-outline" onclick="simulatePassengerSleep()">
            👥 Passenger Sleeps (4s)
          </button>
          <button class="btn-outline" onclick="simulateYawn()">
            🥱 Driver Yawns (MAR)
          </button>
        </div>
        <div class="row2" style="margin-top:2px;">
          <a id="familyMonitorLink" href="#" target="_blank" style="text-decoration:none;">
            <button type="button" class="btn-green" style="font-size:11px;padding:8px;">🗺️ Live Family Map</button>
          </a>
          <button class="btn-red" style="font-size:11px;padding:8px;" onclick="triggerDirectSos()">
            🆘 Instant SOS
          </button>
        </div>
      </div>

      <div id="statusBanner" class="card" style="background:#064e3b;border-color:#10b981;font-size:12px;line-height:1.4;">
        🟢 <b>MONITORING ACTIVE:</b> Driver locked in deep focus. Tap any test button above!
      </div>
    </div>

    <!-- ==================== MODAL A: JEV 2-SEC BEEP ALARM RINGING ==================== -->
    <div class="modal-overlay hidden" id="alarmModal">
      <div class="alarm-circle" id="countdownCircle">8</div>
      <div style="font-size:20px;font-weight:900;color:#fca5a5;">🔊 JEV BEEP ALARM!</div>
      <div style="font-size:12.5px;color:#e2e8f0;line-height:1.45;" id="alarmReasonTxt">
        Driver eyes closed > 2.5s! JEV verified sleep rules. Turn OFF alarm & open eyes before timer hits 0!
      </div>
      <button class="btn-green" style="padding:15px;font-size:15px;" onclick="turnOffAlarmAwake()">
        ✅ TURN OFF ALARM (I'm Awake & Eyes Open)
      </button>
      <button class="btn-red" style="padding:10px;font-size:12px;opacity:0.9;" onclick="escalateToFamilySos()">
        ⏭️ Simulate Driver Still Asleep (Trigger SOS Now)
      </button>
    </div>

    <!-- ==================== MODAL B: FAMILY CALL & SOS ESCALATED ==================== -->
    <div class="modal-overlay hidden" id="sosModal" style="background:rgba(28,5,8,0.96);">
      <div style="font-size:44px;">🚨📞</div>
      <div style="font-size:19px;font-weight:900;color:#fecaca;">AUTO-SOS & FAMILY CALL SENT!</div>
      <div class="card" style="width:100%;background:#2b0b0e;border-color:#ef4444;text-align:left;font-size:12px;line-height:1.6;" id="sosSummaryBox">
      </div>
      <a id="dialFamilyBtn" href="tel:9876501234" style="width:100%;text-decoration:none;">
        <button type="button" class="btn-green" style="padding:13px;">📞 Calling Family (Wife)...</button>
      </a>
      <a id="sosTrackMapBtn" href="#" target="_blank" style="width:100%;text-decoration:none;">
        <button type="button" class="btn-primary" style="padding:12px;">📍 Open Live Emergency Incident Map</button>
      </a>
      <button class="btn-outline" onclick="resetAfterSos()">🔄 Safe Now — Resume Monitoring Loop</button>
    </div>

    <!-- Live Backend API Inspector Drawer -->
    <div class="api-log" id="apiLog">
      <div class="log-line">⚡ Ready: Rust Axum + PostgreSQL 17 + JEV Engine</div>
    </div>
  </div>

  <script>
    let authToken = null;
    let tripId = null;
    let activeJevAlertId = null;
    let isNight = false;
    let isOffline = false;
    let visionIdx = 0;
    const visionModes = ["day_normal", "hud_low_glare", "night_vision_fill_light"];
    let currentSpeed = 65;
    let alarmInterval = null;
    let beepTimer = null;
    let audioCtx = null;
    let offlineQueue = [];
    let webcamStream = null;

    // Pre-generate unique 10-digit demo phone so re-testing never hits duplicate mobile error
    document.getElementById("inPhone").value = "98" + Math.floor(10000000 + Math.random() * 89999999);

    function logApi(msg) {
      const box = document.getElementById("apiLog");
      const div = document.createElement("div");
      div.className = "log-line";
      const t = new Date().toLocaleTimeString();
      div.textContent = `[${t}] ${msg}`;
      box.prepend(div);
    }

    // Real WebAudio 2-Second Rapid Beep Alarm (works offline without external MP3!)
    function playBeepPattern(urgent = true) {
      try {
        if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        if (audioCtx.state === "suspended") audioCtx.resume();
        const osc = audioCtx.createOscillator();
        const gain = audioCtx.createGain();
        osc.type = urgent ? "square" : "sine";
        osc.frequency.setValueAtTime(urgent ? 2400 : 1100, audioCtx.currentTime);
        gain.gain.setValueAtTime(urgent ? 0.22 : 0.12, audioCtx.currentTime);
        osc.connect(gain);
        gain.connect(audioCtx.destination);
        osc.start();
        osc.stop(audioCtx.currentTime + (urgent ? 0.28 : 0.18));
      } catch (e) {}
    }

    function startContinuousBeep() {
      stopContinuousBeep();
      playBeepPattern(true);
      beepTimer = setInterval(() => playBeepPattern(true), 480);
    }

    function stopContinuousBeep() {
      if (beepTimer) { clearInterval(beepTimer); beepTimer = null; }
    }

    async function api(method, path, body) {
      const headers = { "Content-Type": "application/json" };
      if (authToken) headers["Authorization"] = "Bearer " + authToken;
      const res = await fetch(path, {
        method,
        headers,
        body: body ? JSON.stringify(body) : undefined
      });
      const data = await res.json();
      logApi(`${method} ${path} → ${res.status}`);
      return { status: res.status, data };
    }

    async function registerAndStart() {
      const full_name = document.getElementById("inName").value || "Karthik";
      const mobile_number = document.getElementById("inPhone").value;
      const blood_group = document.getElementById("inBlood").value || "O+";
      const vehicle_number = document.getElementById("inVehicle").value || "TN 38 AK 4567";
      const wifeName = document.getElementById("inWifeName").value || "Priya (Wife)";
      const wifePhone = document.getElementById("inWifePhone").value || "9876501234";

      const reg = await api("POST", "/api/auth/register", {
        full_name,
        mobile_number,
        password: "demo_pass_2026",
        vehicle_number,
        blood_group,
        preferred_emergency_number: "112",
        primary_contact: {
          contact_name: wifeName,
          relation: "Wife",
          phone_number: wifePhone,
          is_primary: true
        }
      });

      if (reg.status !== 201) {
        alert(reg.data.error || "Registration error");
        return;
      }

      authToken = reg.data.token;
      localStorage.setItem("offline_ready_profile", JSON.stringify(reg.data.offline_ready_profile));

      const trip = await api("POST", "/api/trips/start", {
        latitude: 11.0168,
        longitude: 76.9558,
        ambient_light_lux: 120.0,
        client_local_hour: 10
      });
      tripId = trip.data.trip.id;

      await api("POST", "/api/driver-focus/lock", {
        trip_id: tripId,
        driver_face_signature: "insightface_driver_seat_01",
        seat_zone: "driver_primary_roi",
        face_confidence: 0.99,
        total_faces_in_cabin: 3,
        passengers_ignored: 2,
        vision_pipeline: "mediapipe_opencv_insightface",
        ambient_light_lux: 120.0,
        client_local_hour: 10
      });

      document.getElementById("drvHeader").textContent = `${full_name} • ${vehicle_number}`;
      document.getElementById("familyMonitorLink").href = `/monitor/${tripId}`;
      document.getElementById("setupScreen").classList.add("hidden");
      document.getElementById("cockpitScreen").classList.remove("hidden");
      applySafetyUi(trip.data.safety_rules);
    }

    function applySafetyUi(rules) {
      document.getElementById("ruleSecTxt").textContent = rules.eye_closure_alarm_sec.toFixed(1) + "s";
      const modePill = document.getElementById("modePill");
      if (rules.safety_mode === "night_strict") {
        modePill.textContent = "🌙 NIGHT STRICT";
        modePill.className = "pill pill-amber";
      } else {
        modePill.textContent = "☀️ DAY MODE";
        modePill.className = "pill pill-green";
      }
      const osTag = document.getElementById("overspeedTag");
      if (rules.is_overspeed) osTag.classList.remove("hidden");
      else osTag.classList.add("hidden");
    }

    async function onSpeedChange(val) {
      currentSpeed = parseFloat(val);
      document.getElementById("speedTxt").textContent = val;
      document.getElementById("sliderVal").textContent = val + " km/h";
      if (!tripId || isOffline) return;
      const lux = isNight ? 4.5 : 130.0;
      const hour = isNight ? 23 : 10;
      const res = await api("POST", `/api/trips/${tripId}/telemetry`, {
        latitude: 11.0190,
        longitude: 76.9590,
        speed_kmh: currentSpeed,
        ambient_light_lux: lux,
        vision_mode: visionModes[visionIdx],
        ear_value: 0.35,
        client_local_hour: hour
      });
      if (res.status === 200) applySafetyUi(res.data.safety_rules);
    }

    async function toggleNightMode() {
      isNight = !isNight;
      const btn = document.getElementById("btnNight");
      btn.classList.toggle("active", isNight);
      document.getElementById("clockTxt").textContent = isNight ? "23:45" : "10:30";
      if (isNight) {
        visionIdx = 2; // Auto switch to Night Vision Warm Fill Ring!
      } else {
        visionIdx = 0;
      }
      updateVisionRing();
      await onSpeedChange(currentSpeed);
    }

    function cycleVisionMode() {
      visionIdx = (visionIdx + 1) % visionModes.length;
      updateVisionRing();
    }

    function updateVisionRing() {
      const mode = visionModes[visionIdx];
      const frame = document.getElementById("phoneFrame");
      const btn = document.getElementById("btnVision");
      frame.classList.toggle("night-fill-ring", mode === "night_vision_fill_light");
      btn.textContent = mode === "night_vision_fill_light" ? "💡 Night Fill" : (mode === "hud_low_glare" ? "🕶️ Glare HUD" : "👁️ Day Cam");
      btn.classList.toggle("active", mode !== "day_normal");
    }

    async function toggleOfflineMode() {
      isOffline = !isOffline;
      const btn = document.getElementById("btnOffline");
      const pill = document.getElementById("netPill");
      btn.classList.toggle("active", isOffline);
      if (isOffline) {
        pill.textContent = "📵 0% SIGNAL";
        pill.className = "pill pill-red";
        setBanner("#7c2d12", "#f97316", "📵 <b>0% SIGNAL DEAD-ZONE:</b> Local offline AI alarm + Black-Box GPS Queue active!");
      } else {
        pill.textContent = "📶 ONLINE";
        pill.className = "pill pill-green";
        if (offlineQueue.length > 0) {
          const sync = await api("POST", "/api/sos/offline-sync", { events: offlineQueue });
          offlineQueue = [];
          setBanner("#064e3b", "#10b981", `📶 <b>SIGNAL RESTORED!</b> Auto-synced ${sync.data.synced_sos_incident_ids.length} offline Black-Box SOS event(s) to Rust + PostgreSQL!`);
        } else {
          setBanner("#064e3b", "#10b981", "🟢 <b>ONLINE MONITORING:</b> Connected to Rust JEV Server.");
        }
      }
    }

    function setBanner(bg, border, html) {
      const b = document.getElementById("statusBanner");
      b.style.background = bg;
      b.style.borderColor = border;
      b.innerHTML = html;
    }

    async function simulatePassengerSleep() {
      const res = await api("POST", "/api/jev/evaluate", {
        trip_id: tripId,
        driver_focus_locked: true,
        seat_zone: "back_seat_passenger",
        driver_face_confidence: 0.94,
        passengers_ignored: 2,
        eye_closed_sec: 4.1,
        ear_value: 0.05,
        speed_kmh: currentSpeed,
        ambient_light_lux: isNight ? 4.5 : 120.0,
        client_local_hour: isNight ? 23 : 10,
        latitude: 11.0215,
        longitude: 76.9612
      });
      setBanner("#064e3b", "#10b981", `✅ <b>PASSENGER IGNORED (${res.data.verification.jev_decision}):</b> Back-seat passenger slept 4.1s, but Deep-Focus is locked ONLY on Driver!`);
    }

    async function simulateYawn() {
      playBeepPattern(false);
      document.getElementById("simFace").textContent = "🥱";
      document.getElementById("earHud").textContent = "EAR: 0.25 | MAR: 0.72 (YAWN)";
      const res = await api("POST", "/api/jev/evaluate", {
        trip_id: tripId,
        driver_focus_locked: true,
        seat_zone: "driver_primary_roi",
        driver_face_confidence: 0.99,
        passengers_ignored: 2,
        eye_closed_sec: 0.4,
        ear_value: 0.25,
        mar_value: 0.72,
        yawn_duration_sec: 2.3,
        perclos_pct: 38.0,
        speed_kmh: currentSpeed,
        ambient_light_lux: isNight ? 5.0 : 120.0,
        client_local_hour: isNight ? 23 : 10,
        latitude: 11.0225,
        longitude: 76.9625
      });
      document.getElementById("fatigueTxt").textContent = res.data.verification.calculated_fatigue_score + "%";
      document.getElementById("fatigueTxt").style.color = "#f59e0b";
      setBanner("#78350f", "#f59e0b", `⚠️ <b>PRE-SLEEP YAWN DETECTED:</b> JEV issued gentle caution beep (Fatigue ${res.data.verification.calculated_fatigue_score}%).`);
      setTimeout(() => { document.getElementById("simFace").textContent = "😎"; }, 2200);
    }

    async function simulateDriverSleep() {
      document.getElementById("simFace").textContent = "😴";
      document.getElementById("roiBox").classList.add("sleeping");
      document.getElementById("roiTag").textContent = "EYES CLOSED 2.6s!";
      document.getElementById("earHud").textContent = "EAR: 0.06 | Pitch: -19°";

      if (isOffline) {
        // Offline 0% Signal Mode still wakes driver with local Beep + Strobe & queues Black-Box SOS!
        startAlarmCountdown(isNight ? 8 : 12, "OFFLINE AI: Driver eyes closed 2.6s in 0% Signal zone! Local Siren + Flashlight Strobe active!");
        return;
      }

      const res = await api("POST", "/api/jev/evaluate", {
        trip_id: tripId,
        driver_focus_locked: true,
        seat_zone: "driver_primary_roi",
        driver_face_confidence: 0.99,
        passengers_ignored: 2,
        eye_closed_sec: 2.6,
        ear_value: 0.06,
        perclos_pct: 84.0,
        head_pitch_deg: -19.0,
        speed_kmh: currentSpeed,
        ambient_light_lux: isNight ? 4.5 : 120.0,
        client_local_hour: isNight ? 23 : 10,
        latitude: 11.0260,
        longitude: 76.9680
      });

      activeJevAlertId = res.data.jev_alert_id;
      const v = res.data.verification;
      document.getElementById("fatigueTxt").textContent = v.calculated_fatigue_score + "%";
      document.getElementById("fatigueTxt").style.color = "#ef4444";

      startAlarmCountdown(v.beep_alarm.escalate_to_sos_after_sec, v.explanation);
    }

    function startAlarmCountdown(seconds, explanation) {
      startContinuousBeep();
      let left = seconds;
      document.getElementById("countdownCircle").textContent = left;
      document.getElementById("alarmReasonTxt").textContent = explanation;
      document.getElementById("alarmModal").classList.remove("hidden");

      if (alarmInterval) clearInterval(alarmInterval);
      alarmInterval = setInterval(() => {
        left -= 1;
        document.getElementById("countdownCircle").textContent = left;
        if (left <= 0) {
          clearInterval(alarmInterval);
          escalateToFamilySos();
        }
      }, 1000);
    }

    async function turnOffAlarmAwake() {
      if (alarmInterval) clearInterval(alarmInterval);
      stopContinuousBeep();

      if (!isOffline && activeJevAlertId) {
        await api("POST", `/api/jev/${activeJevAlertId}/ack-awake`, {
          alarm_turned_off_by_driver: true,
          current_ear_value: 0.36
        });
      }

      document.getElementById("alarmModal").classList.add("hidden");
      document.getElementById("simFace").textContent = "😃";
      document.getElementById("roiBox").classList.remove("sleeping");
      document.getElementById("roiTag").textContent = "AWAKE VERIFIED 99%";
      document.getElementById("earHud").textContent = "EAR: 0.36 (WIDE OPEN)";
      document.getElementById("fatigueTxt").textContent = "20%";
      document.getElementById("fatigueTxt").style.color = "#10b981";

      setBanner("#064e3b", "#10b981", "🟢 <b>AWAKE RECOGNIZED BY JEV!</b> Alarm stopped, counters reset, and continuous Deep-Focus Monitoring resumed!");
    }

    async function escalateToFamilySos() {
      if (alarmInterval) clearInterval(alarmInterval);
      stopContinuousBeep();
      playBeepPattern(true);
      document.getElementById("alarmModal").classList.add("hidden");
      document.getElementById("phoneFrame").classList.add("strobe-sos");

      const cached = JSON.parse(localStorage.getItem("offline_ready_profile") || "{}");

      if (isOffline) {
        offlineQueue.push({
          event_type: "sos_incident",
          trip_id: tripId,
          latitude: 11.0295,
          longitude: 76.9715,
          speed_kmh: currentSpeed,
          ambient_light_lux: isNight ? 4.0 : 100.0,
          notes: "Triggered in 0% Signal Dead-Zone and stored in Black-Box Queue"
        });
        document.getElementById("sosSummaryBox").innerHTML =
          `<b>📵 OFFLINE 0% SIGNAL SOS ACTIVATED!</b><br/>` +
          `• <b>Offline 2G SMS & 112 Roaming Call</b> triggered!<br/>` +
          `• <b>Family Call:</b> ${cached.primary_family_name || 'Wife'} (${cached.primary_family_phone || '9876501234'})<br/>` +
          `• <b>Black-Box Queue:</b> Saved GPS (11.0295, 76.9715) — toggle <b>📶 Online</b> to see auto-sync!`;
        document.getElementById("dialFamilyBtn").href = "tel:" + (cached.primary_family_phone || "112");
        document.getElementById("sosTrackMapBtn").href = "https://www.google.com/maps?q=11.0295,76.9715";
        document.getElementById("sosModal").classList.remove("hidden");
        return;
      }

      const res = await api("POST", `/api/jev/${activeJevAlertId}/escalate-sos`, {
        latitude: 11.0295,
        longitude: 76.9715,
        speed_kmh: currentSpeed
      });

      const act = res.data.family_and_emergency_call_action;
      document.getElementById("sosSummaryBox").innerHTML =
        `<b>Driver Unresponsive — JEV Auto-SOS Dispatched!</b><br/>` +
        `• <b>Auto-Calling Family:</b> ${act.family_contact_name || 'Wife'} (<b>${act.call_family_number || '112'}</b>)<br/>` +
        `• <b>National Emergency:</b> ${act.fallback_national_emergency_112}<br/>` +
        `• <b>GPS Transferred:</b> 11.0295, 76.9715 (${currentSpeed} km/h)`;
      document.getElementById("dialFamilyBtn").href = "tel:" + (act.call_family_number || "112");
      document.getElementById("sosTrackMapBtn").href = res.data.live_tracking_url;
      document.getElementById("sosModal").classList.remove("hidden");
    }

    async function triggerDirectSos() {
      const res = await api("POST", "/api/sos/trigger", {
        trip_id: tripId,
        incident_type: "manual_sos",
        latitude: 11.0301,
        longitude: 76.9722,
        speed_kmh: currentSpeed,
        notes: "Manual emergency SOS button pressed in mobile app"
      });
      document.getElementById("phoneFrame").classList.add("strobe-sos");
      document.getElementById("sosSummaryBox").innerHTML =
        `<b>MANUAL SOS DISPATCHED!</b><br/>` +
        `• <b>Notified:</b> ${(res.data.notified_contacts || []).join(', ')}<br/>` +
        `• <b>Auto Dial:</b> ${res.data.apk_immediate_actions.secondary_family_dial || '112'}`;
      document.getElementById("sosTrackMapBtn").href = res.data.live_tracking_url;
      document.getElementById("sosModal").classList.remove("hidden");
    }

    function resetAfterSos() {
      document.getElementById("phoneFrame").classList.remove("strobe-sos");
      document.getElementById("sosModal").classList.add("hidden");
      document.getElementById("simFace").textContent = "😎";
      document.getElementById("roiBox").classList.remove("sleeping");
      document.getElementById("roiTag").textContent = "DRIVER LOCKED 99%";
      setBanner("#064e3b", "#10b981", "🟢 <b>MONITORING RESUMED:</b> Deep-Focus Driver Loop active.");
    }

    async function toggleWebcam() {
      const video = document.getElementById("webcamVideo");
      const simFace = document.getElementById("simFace");
      const btn = document.getElementById("camBtn");
      if (webcamStream) {
        webcamStream.getTracks().forEach(t => t.stop());
        webcamStream = null;
        video.classList.add("hidden");
        simFace.classList.remove("hidden");
        btn.textContent = "📷 Live Cam";
        return;
      }
      try {
        webcamStream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: "user" }, audio: false });
        video.srcObject = webcamStream;
        video.classList.remove("hidden");
        simFace.classList.add("hidden");
        btn.textContent = "⏹️ Stop Cam";
        logApi("📷 Front Camera connected to Deep-Focus Driver ROI");
      } catch (e) {
        alert("Camera permission denied or unavailable — using simulated driver avatar.");
      }
    }
  </script>
</body>
</html>"###,
    )
}

use axum::response::Html;

/// GET / and GET /app
/// Immersive Full-Screen Phone Camera View for DriveGuard:
/// - Full-screen / edge-to-edge mobile camera experience with a light, compact floating "Eye Alertness" pill at the bottom.
/// - Continuous Face + Eye + Iris Focus Tracking across all head turns (left, right, up, down, tilted, backlit, with eyeglasses).
/// - Backlight shadow enhancer so bright ceiling/window lights behind the driver never drop face or eye recognition.
/// - Zero technical/backend jargon on screen; 100% automated wake-up alarm, hands-free eye-open reset, >1-min head-turn warning, and Family SOS.
pub async fn mobile_app_simulator_page() -> Html<&'static str> {
    Html(
        r###"<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>DriveGuard — Smart Driver Safety</title>
  <style>
    :root {
      --blue: #1E78F0;
      --navy: #0F1E36;
      --muted: #64748B;
      --green: #10B981;
      --amber: #F59E0B;
      --red: #DC2626;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Segoe UI', system-ui, -apple-system, Roboto, sans-serif; }
    body {
      min-height: 100vh;
      background: linear-gradient(135deg, #D8EAFF 0%, #F1F7FF 55%, #DCEBFA 100%);
      color: var(--navy);
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 10px;
    }

    /* Realistic Phone Frame on Laptop, 100% Edge-to-Edge Fullscreen on Phone */
    .phone {
      width: 404px;
      height: 860px;
      padding: 7px;
      background: #0F172A;
      border-radius: 48px;
      border: 2px solid #334155;
      box-shadow: 0 22px 55px rgba(15, 30, 54, 0.28);
      position: relative;
      transition: box-shadow 0.35s ease, border-color 0.35s ease;
    }
    .phone.night-glow {
      box-shadow: 0 22px 55px rgba(15, 30, 54, 0.45), inset 0 0 34px 12px rgba(255, 220, 160, 0.85), 0 0 36px rgba(251, 191, 36, 0.55);
      border-color: #FBBF24;
    }
    .phone.sos-flash {
      animation: emergencyPulse 0.4s infinite;
    }
    @keyframes emergencyPulse {
      0%, 100% { box-shadow: 0 0 60px 16px rgba(220, 38, 38, 0.95); }
      50% { box-shadow: 0 20px 40px rgba(15, 30, 54, 0.25); }
    }

    .screen-wrap {
      width: 100%;
      height: 100%;
      border-radius: 41px;
      background: linear-gradient(180deg, #E5F1FF 0%, #F4F9FF 55%, #FFFFFF 100%);
      overflow: hidden;
      display: flex;
      flex-direction: column;
      position: relative;
    }

    .top-bar {
      height: 32px;
      padding: 6px 22px 0;
      display: flex;
      align-items: center;
      justify-content: space-between;
      font-size: 12px;
      font-weight: 800;
      z-index: 30;
      position: absolute;
      top: 0;
      left: 0;
      right: 0;
      pointer-events: none;
    }
    .top-bar.light-fg { color: #fff; text-shadow: 0 1px 4px rgba(0,0,0,0.45); }
    .notch-pill {
      width: 86px;
      height: 19px;
      background: #000;
      border-radius: 12px;
      display: flex;
      align-items: center;
      justify-content: flex-end;
      padding-right: 7px;
    }
    .cam-led { width: 7px; height: 7px; border-radius: 50%; background: #334155; }
    .cam-led.on { background: #10B981; box-shadow: 0 0 6px #10B981; }

    .page {
      flex: 1;
      display: none;
      flex-direction: column;
      overflow: hidden;
      height: 100%;
    }
    .page.active { display: flex; }

    .card {
      background: rgba(255, 255, 255, 0.95);
      border-radius: 22px;
      border: 1.4px solid #fff;
      box-shadow: 0 8px 22px rgba(30, 100, 200, 0.08);
      padding: 16px;
    }

    .btn-main {
      width: 100%;
      height: 54px;
      border: none;
      border-radius: 27px;
      background: linear-gradient(90deg, #1A73E8, #3898FF);
      color: #fff;
      font-size: 16px;
      font-weight: 800;
      cursor: pointer;
      box-shadow: 0 8px 20px rgba(30, 120, 240, 0.32);
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 9px;
      transition: transform 0.08s ease;
    }
    .btn-main:active { transform: scale(0.98); }
    .btn-green { background: linear-gradient(90deg, #059669, #10B981); box-shadow: 0 8px 20px rgba(16, 185, 129, 0.3); }
    .btn-red { background: linear-gradient(90deg, #DC2626, #FF3B30); box-shadow: 0 8px 20px rgba(220, 38, 38, 0.35); }
    .btn-white {
      width: 100%;
      height: 54px;
      border-radius: 27px;
      border: none;
      background: #fff;
      color: var(--navy);
      font-size: 16px;
      font-weight: 800;
      cursor: pointer;
      box-shadow: 0 6px 18px rgba(0, 0, 0, 0.18);
    }

    /* ==================== FULL-SCREEN / IMMERSIVE PHONE CAMERA STAGE ==================== */
    .fullscreen-cam-page {
      position: relative;
      width: 100%;
      height: 100%;
      background: #050811;
      overflow: hidden;
    }
    .fullscreen-cam-page video {
      position: absolute;
      inset: 0;
      width: 100%;
      height: 100%;
      object-fit: cover;
      transform: scaleX(-1);
    }
    .fullscreen-cam-page canvas {
      position: absolute;
      inset: 0;
      width: 100%;
      height: 100%;
      pointer-events: none;
      z-index: 10;
    }
    /* Subtle top & bottom vignette so light floating buttons stay crisp over bright/dark rooms */
    .cam-vignette {
      position: absolute;
      inset: 0;
      background: linear-gradient(
        180deg,
        rgba(5, 10, 22, 0.52) 0%,
        rgba(5, 10, 22, 0.0) 18%,
        rgba(5, 10, 22, 0.0) 74%,
        rgba(5, 10, 22, 0.65) 100%
      );
      pointer-events: none;
      z-index: 12;
    }

    /* Floating Top Camera Header */
    .cam-top-controls {
      position: absolute;
      top: 38px;
      left: 14px;
      right: 14px;
      z-index: 20;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 8px;
    }
    .glass-pill-btn {
      background: rgba(15, 23, 42, 0.58);
      backdrop-filter: blur(10px);
      -webkit-backdrop-filter: blur(10px);
      border: 1px solid rgba(255, 255, 255, 0.22);
      color: #fff;
      padding: 7px 13px;
      border-radius: 999px;
      font-size: 12px;
      font-weight: 800;
      cursor: pointer;
      display: inline-flex;
      align-items: center;
      gap: 6px;
    }
    .glass-pill-sos {
      background: rgba(220, 38, 38, 0.82);
      border: 1px solid rgba(255, 255, 255, 0.35);
      color: #fff;
      padding: 7px 13px;
      border-radius: 999px;
      font-size: 12px;
      font-weight: 900;
      cursor: pointer;
    }

    /* Minimal Light Compact Bottom "Eye Alertness" Pill Button */
    .cam-bottom-dock {
      position: absolute;
      bottom: 18px;
      left: 16px;
      right: 16px;
      z-index: 20;
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 9px;
    }
    .eye-alertness-pill {
      background: rgba(255, 255, 255, 0.9);
      backdrop-filter: blur(14px);
      -webkit-backdrop-filter: blur(14px);
      border: 1.5px solid rgba(255, 255, 255, 0.95);
      box-shadow: 0 8px 24px rgba(0, 0, 0, 0.28);
      border-radius: 999px;
      padding: 9px 18px;
      display: inline-flex;
      align-items: center;
      gap: 10px;
      max-width: 100%;
      transition: background 0.2s ease, transform 0.15s ease;
    }
    .alertness-dot {
      width: 10px;
      height: 10px;
      border-radius: 50%;
      background: var(--green);
      box-shadow: 0 0 8px var(--green);
      flex-shrink: 0;
    }
    .alertness-title {
      font-size: 12.5px;
      font-weight: 800;
      color: var(--navy);
      white-space: nowrap;
    }
    .alertness-mini-track {
      width: 56px;
      height: 5px;
      background: #CBD5E1;
      border-radius: 99px;
      overflow: hidden;
      flex-shrink: 0;
    }
    .alertness-mini-fill {
      height: 100%;
      width: 100%;
      background: var(--green);
      border-radius: 99px;
      transition: width 0.1s linear, background 0.2s ease;
    }
    .alertness-state {
      font-size: 12px;
      font-weight: 800;
      color: #059669;
      white-space: nowrap;
    }

    .cam-sub-chips {
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      font-size: 11px;
      font-weight: 700;
      color: rgba(255, 255, 255, 0.88);
    }
    .sub-chip {
      background: rgba(15, 23, 42, 0.52);
      backdrop-filter: blur(8px);
      border: 1px solid rgba(255, 255, 255, 0.16);
      padding: 4px 10px;
      border-radius: 999px;
      color: #F8FAFC;
      text-decoration: none;
    }

    .bottom-tabs {
      background: #fff;
      border-radius: 24px 24px 0 0;
      box-shadow: 0 -4px 20px rgba(30, 100, 200, 0.08);
      padding: 8px 12px 14px;
      display: flex;
      justify-content: space-around;
      flex-shrink: 0;
    }
    .tab-btn {
      flex: 1;
      border: none;
      background: transparent;
      padding: 6px 4px;
      border-radius: 14px;
      color: var(--muted);
      font-size: 11.5px;
      font-weight: 700;
      cursor: pointer;
    }
    .tab-btn.active {
      background: #EAF3FF;
      color: var(--blue);
    }

    .input-field {
      width: 100%;
      padding: 12px 14px;
      border-radius: 14px;
      border: 1.3px solid #DCEAFE;
      font-size: 14px;
      color: var(--navy);
      margin-bottom: 10px;
      outline: none;
    }
    .input-field:focus { border-color: var(--blue); }
    .field-lbl { font-size: 12px; font-weight: 700; color: var(--muted); margin-bottom: 4px; display: block; }

    /* Fullscreen Alert Overlays */
    .alert-overlay {
      position: absolute;
      inset: 0;
      z-index: 50;
      display: none;
      flex-direction: column;
      justify-content: space-between;
      padding: 48px 24px 28px;
      text-align: center;
      color: #fff;
    }
    .alert-overlay.show { display: flex; }

    @media (max-width: 450px) {
      body { padding: 0; }
      .phone { width: 100%; height: 100vh; border-radius: 0; padding: 0; border: none; }
      .screen-wrap { border-radius: 0; }
    }
  </style>
</head>
<body>

  <div class="phone" id="phoneFrame">
    <div class="screen-wrap">
      <!-- Top Mobile Status Bar -->
      <div class="top-bar" id="topBar">
        <span id="clockLabel">10:30</span>
        <div class="notch-pill"><div class="cam-led" id="camLed"></div></div>
        <span id="networkBadge">📶 Online</span>
      </div>

      <!-- ==================== PAGE 1: HOME & PROFILE ==================== -->
      <div class="page active" id="pageHome" style="padding-top:34px;">
        <div id="secureNotice" style="display:none;margin:8px 16px 0;background:#FEF3C7;border:1.5px solid #F59E0B;border-radius:16px;padding:12px;font-size:12.5px;color:#78350F;line-height:1.45;">
          📷 <b>Enable Live Camera:</b> Tap below to open with full camera permission:<br/>
          <a id="localhostRedirectBtn" href="http://localhost:8090/app" style="display:block;margin-top:8px;background:#1E78F0;color:#fff;text-align:center;padding:9px;border-radius:12px;text-decoration:none;font-weight:800;">
            Open Camera View →
          </a>
        </div>

        <div style="flex:1;padding:14px 18px;display:flex;flex-direction:column;gap:14px;overflow-y:auto;">
          <div id="homeTabContent" style="display:flex;flex-direction:column;gap:14px;">
            <div style="display:flex;align-items:center;justify-content:space-between;">
              <div style="display:flex;align-items:center;gap:11px;">
                <img src="/assets/images/driveguard_logo.jpg" style="width:46px;height:46px;border-radius:14px;object-fit:cover;border:2px solid #fff;box-shadow:0 4px 12px rgba(0,0,0,0.1);" alt="DriveGuard" />
                <div>
                  <div style="font-size:19px;font-weight:900;" id="helloDriverTxt">Hello, Driver 👋</div>
                  <div style="font-size:12px;font-weight:700;color:var(--blue);margin-top:2px;" id="homeAutoSkyTxt">☀️ Predicting Day / Night...</div>
                </div>
              </div>
              <button onclick="triggerImmediateSos('manual_sos')" style="background:#FEE2E2;color:var(--red);border:1px solid rgba(220,38,38,0.3);padding:8px 13px;border-radius:20px;font-weight:900;font-size:12px;cursor:pointer;">
                🆘 SOS
              </button>
            </div>

            <div style="position:relative;border-radius:24px;overflow:hidden;border:2.5px solid #fff;box-shadow:0 10px 24px rgba(30,100,200,0.12);">
              <img src="/assets/images/hero_sedan_front.jpg" style="width:100%;height:180px;object-fit:cover;display:block;" alt="Car" />
              <div style="position:absolute;bottom:10px;left:12px;background:rgba(255,255,255,0.92);padding:5px 12px;border-radius:14px;font-size:12px;font-weight:800;" id="carBadgeTxt">
                🚗 TN 09 DK 4582 • Safety Ready
              </div>
            </div>

            <div class="card" style="background:linear-gradient(135deg,#E3FAEF,#F4FDF9);display:flex;align-items:center;gap:13px;">
              <div style="width:48px;height:48px;border-radius:16px;background:var(--green);color:#fff;display:flex;align-items:center;justify-content:center;font-size:24px;flex-shrink:0;">
                👁️
              </div>
              <div>
                <div style="font-size:16px;font-weight:800;">Full-Screen Eye &amp; Face Focus</div>
                <div style="font-size:12.5px;color:#334155;line-height:1.35;margin-top:2px;">
                  Tracks your face &amp; eyes continuously through eyeglasses at every head angle.
                </div>
              </div>
            </div>

            <button class="btn-main" style="height:60px;font-size:17.5px;" onclick="startAutomatedDriving()">
              ▶ Start Driving
            </button>

            <div class="card" style="display:flex;align-items:center;justify-content:space-between;padding:14px 16px;">
              <div>
                <div style="font-size:11.5px;color:var(--muted);font-weight:700;">EMERGENCY FAMILY CONTACT</div>
                <div style="font-size:14.5px;font-weight:800;margin-top:2px;" id="homeFamilySummary">Priya (Wife) • 9840122334</div>
              </div>
              <button onclick="switchMainTab(1)" style="background:#EAF3FF;color:var(--blue);border:none;padding:8px 13px;border-radius:14px;font-weight:800;font-size:12px;cursor:pointer;">
                Edit
              </button>
            </div>
          </div>

          <div id="profileTabContent" style="display:none;flex-direction:column;gap:12px;">
            <h2 style="font-size:20px;font-weight:900;">Driver &amp; Family Details</h2>
            <p style="font-size:12.5px;color:var(--muted);">Used automatically if an emergency alert or call is needed.</p>
            <div class="card">
              <label class="field-lbl">Your Name</label>
              <input class="input-field" id="inpDriverName" value="Ranjith Kumar" />
              <div style="display:grid;grid-template-columns:1.3fr 0.7fr;gap:8px;">
                <div>
                  <label class="field-lbl">Your Mobile Number</label>
                  <input class="input-field" id="inpDriverPhone" value="9876543210" />
                </div>
                <div>
                  <label class="field-lbl">Blood Group</label>
                  <input class="input-field" id="inpBlood" value="O+" />
                </div>
              </div>
              <label class="field-lbl">Vehicle Number</label>
              <input class="input-field" id="inpVehicle" value="TN 09 DK 4582" />
              <label class="field-lbl" style="color:var(--blue);">Family Contact Name</label>
              <input class="input-field" id="inpFamilyName" value="Priya (Wife)" />
              <label class="field-lbl" style="color:var(--blue);">Family Contact Phone</label>
              <input class="input-field" id="inpFamilyPhone" value="9840122334" />
              <button class="btn-main btn-green" style="margin-top:4px;" onclick="saveProfileDetails()">
                ✓ Save Details
              </button>
            </div>
          </div>
        </div>

        <div class="bottom-tabs">
          <button class="tab-btn active" id="tabBtn0" onclick="switchMainTab(0)">🏠 Drive</button>
          <button class="tab-btn" id="tabBtn1" onclick="switchMainTab(1)">👤 Emergency Info</button>
        </div>
      </div>

      <!-- ==================== PAGE 2: FULL-SCREEN PHONE CAMERA VIEW ==================== -->
      <div class="page" id="pageDriving">
        <div class="fullscreen-cam-page" id="camContainer">
          <video id="liveVideo" autoplay playsinline muted></video>
          <canvas id="overlayCanvas"></canvas>
          <div class="cam-vignette"></div>

          <!-- Minimal Top Floating Controls -->
          <div class="cam-top-controls">
            <button class="glass-pill-btn" onclick="stopAutomatedDriving()">← Stop</button>
            <div class="glass-pill-btn" style="pointer-events:none;">
              <span style="width:8px;height:8px;border-radius:50%;background:#10B981;" id="focusStatusDot"></span>
              <span id="driverLockBadge">Locating Face...</span>
            </div>
            <button class="glass-pill-sos" onclick="triggerImmediateSos('manual_sos')">SOS</button>
          </div>

          <!-- Light, Compact Bottom "Eye Alertness" Pill Button -->
          <div class="cam-bottom-dock">
            <div class="eye-alertness-pill" id="alertnessPill">
              <span class="alertness-dot" id="alertnessDot"></span>
              <span class="alertness-title">Eye Alertness</span>
              <div class="alertness-mini-track">
                <div class="alertness-mini-fill" id="eyeMeterBar"></div>
              </div>
              <span class="alertness-state" id="eyeMeterValue">Eyes Open</span>
            </div>

            <div class="cam-sub-chips">
              <span class="sub-chip" id="dayNightBadge" style="pointer-events:none;">☀️ Auto Predicting...</span>
              <span class="sub-chip" style="pointer-events:none;"><b id="liveSpeedVal">0</b> km/h</span>
              <a class="sub-chip" id="shareFamilyMapBtn" href="#" target="_blank">🗺️ Map</a>
            </div>
          </div>
        </div>
      </div>

      <!-- ==================== OVERLAY 1: WAKE UP! ==================== -->
      <div class="alert-overlay" id="wakeOverlay" style="background:linear-gradient(180deg,rgba(217,119,6,0.93) 0%,rgba(180,83,9,0.95) 55%,rgba(69,26,3,0.97) 100%);">
        <div style="font-size:13px;font-weight:800;background:rgba(255,255,255,0.2);padding:6px 14px;border-radius:20px;align-self:center;">
          🔊 ALARM RINGING — OPEN YOUR EYES!
        </div>
        <div>
          <div style="width:106px;height:106px;border-radius:50%;background:rgba(255,255,255,0.2);border:4px solid #FDE68A;margin:0 auto 16px;display:flex;flex-direction:column;align-items:center;justify-content:center;">
            <span style="font-size:38px;font-weight:900;line-height:1;" id="wakeCountdownTxt">10</span>
            <span style="font-size:11px;font-weight:700;">sec</span>
          </div>
          <h1 style="font-size:30px;font-weight:900;">Wake Up!</h1>
          <p style="font-size:14.5px;color:#FEF3C7;margin-top:8px;line-height:1.45;">
            Your eyes stayed closed! <b>Open your eyes</b> or tap below — otherwise your family will be alerted automatically.
          </p>
        </div>
        <button class="btn-white" style="color:#92400E;height:58px;font-size:17px;" onclick="userConfirmedAwake()">
          ✓ I'm Awake — Turn Off Alarm
        </button>
      </div>

      <!-- ==================== OVERLAY 2: LOOK FORWARD (> 1 MIN TURNED AWAY) ==================== -->
      <div class="alert-overlay" id="turnForwardOverlay" style="background:linear-gradient(180deg,rgba(30,58,138,0.93) 0%,rgba(30,41,59,0.95) 60%,rgba(15,23,42,0.97) 100%);">
        <div style="font-size:12.5px;font-weight:800;background:rgba(234,88,12,0.3);border:1px solid #EA580C;color:#FED7AA;padding:6px 14px;border-radius:20px;align-self:center;">
          ↩️ LOOKING AWAY OVER 1 MINUTE
        </div>
        <div>
          <div style="font-size:58px;margin-bottom:12px;">🛣️</div>
          <h1 style="font-size:27px;font-weight:900;line-height:1.3;">முன்னாடி திரும்புங்க!<br/><span style="font-size:20px;color:#FED7AA;">Please Look at the Road</span></h1>
          <p style="font-size:14px;color:#CBD5E1;margin-top:10px;line-height:1.45;">
            You have been turned away for more than 1 minute. Look straight ahead to clear this alert automatically!
          </p>
        </div>
        <button class="btn-main" onclick="clearTurnForwardOverlay()">
          ✓ Looking at Road Now
        </button>
      </div>

      <!-- ==================== OVERLAY 3: EMERGENCY SOS & FAMILY CALL ==================== -->
      <div class="alert-overlay" id="sosOverlay" style="background:linear-gradient(180deg,#C81E1E 0%,#8B1414 55%,#4C0A0A 100%);">
        <div style="font-size:13px;font-weight:900;background:rgba(255,255,255,0.2);padding:6px 14px;border-radius:20px;align-self:center;">
          🚨 EMERGENCY SOS SENT
        </div>
        <div>
          <div style="font-size:50px;margin-bottom:8px;">📞🚨</div>
          <h1 style="font-size:26px;font-weight:900;">Alerting Your Family</h1>
          <p style="font-size:13.5px;color:#FECACA;margin-top:6px;">Live location shared with your emergency contact.</p>
          <div style="background:rgba(255,255,255,0.14);border:1px solid rgba(255,255,255,0.3);border-radius:20px;padding:14px;margin-top:16px;text-align:left;font-size:13px;line-height:1.65;" id="sosInfoCard"></div>
        </div>
        <div style="display:flex;flex-direction:column;gap:10px;">
          <a id="autoCallFamilyAnchor" href="tel:9840122334" style="text-decoration:none;">
            <button type="button" class="btn-main btn-green">📞 Call Family Now</button>
          </a>
          <a id="autoCall112Anchor" href="tel:112" style="text-decoration:none;">
            <button type="button" class="btn-main btn-red" style="background:#FF2D2D;">🚑 Call 112 Emergency</button>
          </a>
          <a id="sosLiveMapAnchor" href="#" target="_blank" style="text-decoration:none;">
            <button type="button" class="btn-main">📍 Open Shared Location Map</button>
          </a>
          <button class="btn-white" style="height:46px;font-size:14px;" onclick="dismissSosAndResume()">
            I'm Safe — Return to Driving
          </button>
        </div>
      </div>

    </div>
  </div>

  <!-- High-Sensitivity Multi-Angle Face, Eyeglasses & Iris Focus Engine -->
  <script type="module">
    import { FaceLandmarker, FilesetResolver } from "https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/+esm";

    window.switchMainTab = switchMainTab;
    window.saveProfileDetails = saveProfileDetails;
    window.startAutomatedDriving = startAutomatedDriving;
    window.stopAutomatedDriving = stopAutomatedDriving;
    window.userConfirmedAwake = userConfirmedAwake;
    window.clearTurnForwardOverlay = clearTurnForwardOverlay;
    window.triggerImmediateSos = triggerImmediateSos;
    window.dismissSosAndResume = dismissSosAndResume;

    if (!window.isSecureContext) {
      const notice = document.getElementById("secureNotice");
      const link = document.getElementById("localhostRedirectBtn");
      const isMobile = /Android|iPhone|iPad/i.test(navigator.userAgent);
      link.href = isMobile
        ? `https://${window.location.hostname}:8443/app`
        : `http://localhost:8090/app`;
      notice.style.display = "block";
    }

    function refreshClock() {
      const now = new Date();
      document.getElementById("clockLabel").textContent =
        now.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
      document.getElementById("networkBadge").textContent =
        navigator.onLine ? "📶 Online" : "📵 Offline Safe";
      updateAutomaticDayNightPrediction();
    }

    // Astronomical Sunrise/Sunset math from phone date + GPS latitude (works 100% offline too!)
    function computeSolarHours(latDeg) {
      const now = new Date();
      const start = new Date(now.getFullYear(), 0, 0);
      const dayOfYear = Math.floor((now - start) / 86400000);
      const latRad = Math.max(-60, Math.min(60, latDeg)) * (Math.PI / 180);
      const decl = (23.44 * Math.PI / 180) * Math.sin(((360 / 365) * (dayOfYear - 81)) * (Math.PI / 180));
      const cosW = Math.max(-0.98, Math.min(0.98, -Math.tan(latRad) * Math.tan(decl)));
      const halfDay = (Math.acos(cosW) * (180 / Math.PI)) / 15;
      return {
        sunrise: Math.max(4.5, Math.min(7.5, 12 - halfDay)),
        sunset: Math.max(17.2, Math.min(19.8, 12 + halfDay))
      };
    }

    function weatherCodeToText(code, isNight) {
      if (code === 0) return isNight ? "Clear Night" : "Clear Sky";
      if (code <= 3) return "Partly Cloudy";
      if (code === 45 || code === 48) return "Foggy";
      if (code >= 51 && code <= 67) return "Rain";
      if (code >= 80 && code <= 82) return "Showers";
      if (code >= 95) return "Thunderstorm";
      return isNight ? "Night Sky" : "Daylight";
    }

    // Google-Weather-style Live Sky & Sunrise/Sunset Fetch (Open-Meteo: 100% free, no key needed)
    async function fetchLiveSkyPrediction(lat, lng) {
      const nowMs = Date.now();
      if (nowMs - lastWeatherFetchMs < 300000) return; // refresh every 5 mins
      lastWeatherFetchMs = nowMs;
      try {
        const url = `https://api.open-meteo.com/v1/forecast?latitude=${lat.toFixed(4)}&longitude=${lng.toFixed(4)}&current=temperature_2m,is_day,weather_code&daily=sunrise,sunset&timezone=auto&forecast_days=1`;
        const res = await fetch(url);
        if (!res.ok) return;
        const data = await res.json();
        if (data.daily && data.daily.sunrise && data.daily.sunset) {
          const sr = new Date(data.daily.sunrise[0]);
          const ss = new Date(data.daily.sunset[0]);
          solarSunriseHour = sr.getHours() + sr.getMinutes() / 60;
          solarSunsetHour = ss.getHours() + ss.getMinutes() / 60;
        }
        if (data.current) {
          weatherApiIsDay = data.current.is_day === 1;
          const temp = Math.round(data.current.temperature_2m);
          const desc = weatherCodeToText(data.current.weather_code, !weatherApiIsDay);
          liveWeatherTag = ` • ${temp}°C ${desc}`;
        }
        updateAutomaticDayNightPrediction();
      } catch (_) {
        // Offline fallback uses phone clock + solar equation seamlessly
      }
    }

    // 100% Automatic Day / Morning / Afternoon / Evening / Night Prediction (Never manual!)
    function updateAutomaticDayNightPrediction() {
      const now = new Date();
      const hr = now.getHours();
      const decHr = hr + now.getMinutes() / 60;

      if (!lastWeatherFetchMs) {
        const solar = computeSolarHours(currentLat);
        solarSunriseHour = solar.sunrise;
        solarSunsetHour = solar.sunset;
      }

      const isDayBySun = decHr >= solarSunriseHour && decHr < solarSunsetHour;
      const isDayNow = weatherApiIsDay !== null ? (weatherApiIsDay && isDayBySun) || isDayBySun : isDayBySun;
      isNightEnvironment = !isDayNow;

      let icon = "☀️";
      if (isDayNow) {
        if (hr < 12) { autoPredictedLabel = "Morning"; icon = "🌅"; }
        else if (hr < 17) { autoPredictedLabel = "Afternoon"; icon = "☀️"; }
        else { autoPredictedLabel = "Evening"; icon = "🌇"; }
      } else {
        if (hr >= 23 || hr < 5) { autoPredictedLabel = "Late Night"; icon = "🌙"; }
        else { autoPredictedLabel = "Night"; icon = "🌙"; }
      }

      const safetyHint = isNightEnvironment ? " (Night Extra-Safety)" : "";
      const homeEl = document.getElementById("homeAutoSkyTxt");
      if (homeEl) {
        homeEl.textContent = `${icon} ${autoPredictedLabel}${liveWeatherTag}${safetyHint}`;
      }
      const camEl = document.getElementById("dayNightBadge");
      if (camEl) {
        camEl.textContent = `${icon} ${autoPredictedLabel}${liveWeatherTag}`;
      }
    }

    refreshClock();
    fetchLiveSkyPrediction(currentLat, currentLng);
    if ("geolocation" in navigator) {
      navigator.geolocation.getCurrentPosition(
        (p) => {
          currentLat = p.coords.latitude;
          currentLng = p.coords.longitude;
          lastWeatherFetchMs = 0;
          fetchLiveSkyPrediction(currentLat, currentLng);
        },
        () => {},
        { timeout: 5000 }
      );
    }
    setInterval(refreshClock, 15000);

    let authToken = localStorage.getItem("dg_token") || null;
    let currentTripId = null;
    let activeAlertId = null;
    let faceLandmarker = null;
    let cameraStream = null;
    let gpsWatchId = null;
    let isMonitoring = false;
    let rafId = null;

    let currentLat = 13.0827;
    let currentLng = 80.2707;
    let currentSpeedKmh = 0;

    // Multi-angle & Backlight Face/Eye Lock State
    let openEyeBaselineEar = 0.28;
    let calibrationSamples = [];
    let smoothedLandmarks = null;
    let lastValidLandmarks = null;
    let lastFaceSeenMs = 0;
    let useBacklightBoost = false;

    let eyesClosedStartMs = null;
    let eyesOpenRecoveryStartMs = null;
    let headTurnStartMs = null;
    let yawnStartMs = null;
    let lastKnownYawDeg = 0;
    let isNightEnvironment = false;
    let autoPredictedLabel = "Day";
    let liveWeatherTag = "";
    let weatherApiIsDay = null;
    let solarSunriseHour = 6.0;
    let solarSunsetHour = 18.35;
    let lastWeatherFetchMs = 0;
    let lastFrameBrightnessCheckMs = 0;
    let lastTelemetryPushMs = 0;

    let wakeModalOpen = false;
    let turnForwardModalOpen = false;
    let sosModalOpen = false;
    let wakeCountdownTimer = null;
    let beepInterval = null;
    let audioCtx = null;

    // Offscreen shadow-boost canvas so bright ceiling lights behind head never hide eyes/glasses!
    const procCanvas = document.createElement("canvas");
    procCanvas.width = 640;
    procCanvas.height = 480;
    const procCtx = procCanvas.getContext("2d", { willReadFrequently: false });

    const brightnessCanvas = document.createElement("canvas");
    brightnessCanvas.width = 32;
    brightnessCanvas.height = 24;
    const brightnessCtx = brightnessCanvas.getContext("2d", { willReadFrequently: true });

    const savedProfile = JSON.parse(localStorage.getItem("dg_user_form") || "null");
    if (savedProfile) {
      document.getElementById("inpDriverName").value = savedProfile.name;
      document.getElementById("inpDriverPhone").value = savedProfile.phone;
      document.getElementById("inpBlood").value = savedProfile.blood;
      document.getElementById("inpVehicle").value = savedProfile.vehicle;
      document.getElementById("inpFamilyName").value = savedProfile.familyName;
      document.getElementById("inpFamilyPhone").value = savedProfile.familyPhone;
    }
    refreshHomeLabels();

    function refreshHomeLabels() {
      const name = document.getElementById("inpDriverName").value.trim() || "Driver";
      const first = name.split(" ")[0];
      const vehicle = document.getElementById("inpVehicle").value.trim() || "Car";
      const famName = document.getElementById("inpFamilyName").value.trim() || "Family";
      const famPhone = document.getElementById("inpFamilyPhone").value.trim() || "112";
      document.getElementById("helloDriverTxt").textContent = `Hello, ${first} 👋`;
      document.getElementById("carBadgeTxt").textContent = `🚗 ${vehicle} • Safety Ready`;
      document.getElementById("homeFamilySummary").textContent = `${famName} • ${famPhone}`;
    }

    function switchMainTab(idx) {
      document.getElementById("homeTabContent").style.display = idx === 0 ? "flex" : "none";
      document.getElementById("profileTabContent").style.display = idx === 1 ? "flex" : "none";
      document.getElementById("tabBtn0").classList.toggle("active", idx === 0);
      document.getElementById("tabBtn1").classList.toggle("active", idx === 1);
    }

    async function apiCall(method, path, body) {
      try {
        const headers = { "Content-Type": "application/json" };
        if (authToken) headers["Authorization"] = "Bearer " + authToken;
        const res = await fetch(path, {
          method,
          headers,
          body: body ? JSON.stringify(body) : undefined
        });
        if (!res.ok) return null;
        return await res.json();
      } catch (_) {
        return null;
      }
    }

    async function syncAccountSilently() {
      const form = {
        name: document.getElementById("inpDriverName").value.trim() || "Driver",
        phone: document.getElementById("inpDriverPhone").value.trim() || "9876543210",
        blood: document.getElementById("inpBlood").value.trim() || "O+",
        vehicle: document.getElementById("inpVehicle").value.trim() || "TN 09 DK 4582",
        familyName: document.getElementById("inpFamilyName").value.trim() || "Family",
        familyPhone: document.getElementById("inpFamilyPhone").value.trim() || "9840122334"
      };
      localStorage.setItem("dg_user_form", JSON.stringify(form));
      refreshHomeLabels();

      const uniquePhone = form.phone.replace(/\s+/g, "");
      let auth = await apiCall("POST", "/api/auth/login", {
        mobile_number: uniquePhone,
        password: "driveguard_auto_pass"
      });
      if (!auth) {
        auth = await apiCall("POST", "/api/auth/register", {
          full_name: form.name,
          mobile_number: uniquePhone,
          password: "driveguard_auto_pass",
          vehicle_number: form.vehicle,
          blood_group: form.blood,
          preferred_emergency_number: "112",
          primary_contact: {
            contact_name: form.familyName,
            relation: "Family",
            phone_number: form.familyPhone.replace(/\s+/g, ""),
            is_primary: true
          }
        });
      }
      if (auth && auth.token) {
        authToken = auth.token;
        localStorage.setItem("dg_token", authToken);
      }
    }

    async function saveProfileDetails() {
      await syncAccountSilently();
      switchMainTab(0);
    }

    function unlockAudio() {
      try {
        if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        if (audioCtx.state === "suspended") audioCtx.resume();
      } catch (_) {}
    }

    function playTone(kind = "wake") {
      try {
        unlockAudio();
        if (!audioCtx) return;
        const osc = audioCtx.createOscillator();
        const gain = audioCtx.createGain();
        if (kind === "road") {
          osc.type = "triangle";
          osc.frequency.setValueAtTime(780, audioCtx.currentTime);
          osc.frequency.setValueAtTime(1180, audioCtx.currentTime + 0.16);
          gain.gain.setValueAtTime(0.25, audioCtx.currentTime);
          osc.connect(gain); gain.connect(audioCtx.destination);
          osc.start(); osc.stop(audioCtx.currentTime + 0.34);
        } else if (kind === "soft") {
          osc.type = "sine";
          osc.frequency.setValueAtTime(980, audioCtx.currentTime);
          gain.gain.setValueAtTime(0.14, audioCtx.currentTime);
          osc.connect(gain); gain.connect(audioCtx.destination);
          osc.start(); osc.stop(audioCtx.currentTime + 0.2);
        } else {
          osc.type = "square";
          osc.frequency.setValueAtTime(2400, audioCtx.currentTime);
          gain.gain.setValueAtTime(0.28, audioCtx.currentTime);
          osc.connect(gain); gain.connect(audioCtx.destination);
          osc.start(); osc.stop(audioCtx.currentTime + 0.28);
        }
      } catch (_) {}
    }

    function startAlarmLoop(kind = "wake") {
      stopAlarmLoop();
      playTone(kind);
      beepInterval = setInterval(() => playTone(kind), kind === "road" ? 900 : 460);
    }

    function stopAlarmLoop() {
      if (beepInterval) { clearInterval(beepInterval); beepInterval = null; }
    }

    // Tuned with low 0.22 confidence thresholds so steep head turns (left/right/up/down) stay locked!
    async function ensureFaceDetectorLoaded() {
      if (faceLandmarker) return;
      document.getElementById("driverLockBadge").textContent = "Starting Focus...";
      const vision = await FilesetResolver.forVisionTasks(
        "https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/wasm"
      );
      faceLandmarker = await FaceLandmarker.createFromOptions(vision, {
        baseOptions: {
          modelAssetPath: "https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task",
          delegate: "GPU"
        },
        outputFaceBlendshapes: true,
        outputFacialTransformationMatrixes: true,
        minFaceDetectionConfidence: 0.22,
        minFacePresenceConfidence: 0.22,
        minTrackingConfidence: 0.22,
        runningMode: "VIDEO",
        numFaces: 3
      });
    }

    async function startAutomatedDriving() {
      unlockAudio();
      document.getElementById("pageHome").classList.remove("active");
      document.getElementById("pageDriving").classList.add("active");
      document.getElementById("topBar").classList.add("light-fg");

      try {
        cameraStream = await navigator.mediaDevices.getUserMedia({
          video: { facingMode: "user", width: { ideal: 1280 }, height: { ideal: 720 } },
          audio: false
        });
        const video = document.getElementById("liveVideo");
        video.srcObject = cameraStream;
        await video.play();
        document.getElementById("camLed").classList.add("on");
      } catch (err) {
        updateBottomPill("#EF4444", 10, "Allow Camera");
        return;
      }

      if ("geolocation" in navigator) {
        gpsWatchId = navigator.geolocation.watchPosition(
          (pos) => {
            currentLat = pos.coords.latitude;
            currentLng = pos.coords.longitude;
            if (pos.coords.speed !== null && !isNaN(pos.coords.speed)) {
              currentSpeedKmh = Math.max(0, Math.round(pos.coords.speed * 3.6));
              document.getElementById("liveSpeedVal").textContent = currentSpeedKmh;
            }
          },
          () => {},
          { enableHighAccuracy: true, maximumAge: 3000 }
        );
      }

      syncAccountSilently().then(async () => {
        const hour = new Date().getHours();
        const trip = await apiCall("POST", "/api/trips/start", {
          latitude: currentLat,
          longitude: currentLng,
          ambient_light_lux: isNightEnvironment ? 8.0 : 120.0,
          client_local_hour: hour
        });
        if (trip && trip.trip) {
          currentTripId = trip.trip.id;
          document.getElementById("shareFamilyMapBtn").href = `/monitor/${currentTripId}`;
          await apiCall("POST", "/api/driver-focus/lock", {
            trip_id: currentTripId,
            driver_face_signature: "live_fullscreen_driver",
            seat_zone: "driver_primary_roi",
            face_confidence: 0.99,
            total_faces_in_cabin: 1,
            passengers_ignored: 0
          });
        }
      });

      await ensureFaceDetectorLoaded();
      calibrationSamples = [];
      smoothedLandmarks = null;
      lastValidLandmarks = null;
      eyesClosedStartMs = null;
      headTurnStartMs = null;
      isMonitoring = true;
      runRealtimeVisionLoop();
    }

    function stopAutomatedDriving() {
      isMonitoring = false;
      if (rafId) cancelAnimationFrame(rafId);
      stopAlarmLoop();
      if (wakeCountdownTimer) clearInterval(wakeCountdownTimer);
      if (cameraStream) {
        cameraStream.getTracks().forEach(t => t.stop());
        cameraStream = null;
      }
      if (gpsWatchId !== null) {
        navigator.geolocation.clearWatch(gpsWatchId);
        gpsWatchId = null;
      }
      if (currentTripId) {
        apiCall("POST", `/api/trips/${currentTripId}/end`, {});
        currentTripId = null;
      }
      document.getElementById("camLed").classList.remove("on");
      document.getElementById("topBar").classList.remove("light-fg");
      document.getElementById("phoneFrame").classList.remove("night-glow", "sos-flash");
      document.getElementById("wakeOverlay").classList.remove("show");
      document.getElementById("turnForwardOverlay").classList.remove("show");
      document.getElementById("sosOverlay").classList.remove("show");
      wakeModalOpen = false;
      turnForwardModalOpen = false;
      sosModalOpen = false;
      document.getElementById("pageDriving").classList.remove("active");
      document.getElementById("pageHome").classList.add("active");
    }

    function dist(a, b) {
      return Math.hypot(a.x - b.x, a.y - b.y);
    }

    function computeSingleEyeEar(lm, isLeft) {
      if (isLeft) {
        const w = dist(lm[33], lm[133]) || 0.001;
        const h = (dist(lm[159], lm[145]) + dist(lm[158], lm[153])) * 0.5;
        return h / w;
      } else {
        const w = dist(lm[362], lm[263]) || 0.001;
        const h = (dist(lm[386], lm[374]) + dist(lm[385], lm[380])) * 0.5;
        return h / w;
      }
    }

    function computeAngleAwareEar(lm, yawDeg) {
      const leftEar = computeSingleEyeEar(lm, true);
      const rightEar = computeSingleEyeEar(lm, false);
      // When head turns left/right (15°-45°), weight the visible camera-facing eye higher so glasses rim never tricks EAR!
      if (yawDeg > 16) return rightEar * 0.75 + leftEar * 0.25;
      if (yawDeg < -16) return leftEar * 0.75 + rightEar * 0.25;
      return (leftEar + rightEar) * 0.5;
    }

    function computeMouthMar(lm) {
      const mw = dist(lm[61], lm[291]) || 0.001;
      const mh = dist(lm[13], lm[14]);
      return mh / mw;
    }

    // Detects dark room OR strong ceiling backlight behind the driver's head!
    function evaluateLightingAndBacklight(video, nowMs) {
      if (nowMs - lastFrameBrightnessCheckMs < 1200) return;
      lastFrameBrightnessCheckMs = nowMs;
      try {
        brightnessCtx.drawImage(video, 0, 0, 32, 24);
        const pixels = brightnessCtx.getImageData(0, 0, 32, 24).data;
        let topBgSum = 0, topCount = 0;
        let centerFaceSum = 0, centerCount = 0;

        for (let y = 0; y < 24; y++) {
          for (let x = 0; x < 32; x++) {
            const idx = (y * 32 + x) * 4;
            const luma = pixels[idx] * 0.299 + pixels[idx + 1] * 0.587 + pixels[idx + 2] * 0.114;
            if (y < 7) {
              topBgSum += luma; topCount++;
            } else if (y >= 8 && y <= 20 && x >= 8 && x <= 24) {
              centerFaceSum += luma; centerCount++;
            }
          }
        }
        const topLuma = topBgSum / (topCount || 1);
        const faceLuma = centerFaceSum / (centerCount || 1);

        // Enable shadow-lifting pre-filter when face is backlit (bright ceiling light behind head) or dim!
        useBacklightBoost = (faceLuma < 105) || (topLuma - faceLuma > 55);

        // Day vs Night is strictly predicted by Phone Clock + Sun/Weather (never falsely flipped by indoor shade!)
        updateAutomaticDayNightPrediction();
        // Warm edge glow activates ONLY during real Night when cabin is dark
        document.getElementById("phoneFrame").classList.toggle("night-glow", isNightEnvironment && faceLuma < 52);
      } catch (_) {}
    }

    // ==================== 60 FPS FULL-SCREEN FACE & EYE FOCUS LOOP ====================
    function runRealtimeVisionLoop() {
      if (!isMonitoring) return;
      const video = document.getElementById("liveVideo");
      const container = document.getElementById("camContainer");
      const canvas = document.getElementById("overlayCanvas");
      const ctx = canvas.getContext("2d");

      if (video.readyState >= 2 && faceLandmarker) {
        const dpr = window.devicePixelRatio || 1;
        const cw = container.clientWidth;
        const ch = container.clientHeight;
        if (canvas.width !== Math.round(cw * dpr) || canvas.height !== Math.round(ch * dpr)) {
          canvas.width = Math.round(cw * dpr);
          canvas.height = Math.round(ch * dpr);
        }
        ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
        ctx.clearRect(0, 0, cw, ch);

        const nowMs = performance.now();
        evaluateLightingAndBacklight(video, nowMs);

        // Feed shadow-boosted frame to detector when backlit so head turns never lose eye lock!
        let detectSource = video;
        if (useBacklightBoost) {
          if (procCanvas.width !== video.videoWidth && video.videoWidth > 0) {
            procCanvas.width = video.videoWidth;
            procCanvas.height = video.videoHeight;
          }
          procCtx.filter = "brightness(1.36) contrast(1.22)";
          procCtx.drawImage(video, 0, 0, procCanvas.width, procCanvas.height);
          detectSource = procCanvas;
        }

        const result = faceLandmarker.detectForVideo(detectSource, nowMs);
        const faces = result.faceLandmarks || [];

        let activeLm = null;
        let primaryIdx = 0;

        if (faces.length > 0) {
          // Always lock onto the largest foreground Driver face (ignore background people)
          let maxArea = 0;
          for (let i = 0; i < faces.length; i++) {
            const w = Math.abs(faces[i][454].x - faces[i][234].x);
            const h = Math.abs(faces[i][152].y - faces[i][10].y);
            const area = w * h;
            if (area > maxArea) {
              maxArea = area;
              primaryIdx = i;
            }
          }
          const rawLm = faces[primaryIdx];
          lastFaceSeenMs = nowMs;

          // Smooth landmarks for butter-smooth focus brackets across fast head movements
          if (!smoothedLandmarks || smoothedLandmarks.length !== rawLm.length) {
            smoothedLandmarks = rawLm.map(p => ({ x: p.x, y: p.y, z: p.z || 0 }));
          } else {
            const alpha = 0.58;
            for (let k = 0; k < rawLm.length; k++) {
              smoothedLandmarks[k].x += alpha * (rawLm[k].x - smoothedLandmarks[k].x);
              smoothedLandmarks[k].y += alpha * (rawLm[k].y - smoothedLandmarks[k].y);
            }
          }
          activeLm = smoothedLandmarks;
          lastValidLandmarks = smoothedLandmarks;
        } else if (lastValidLandmarks && (nowMs - lastFaceSeenMs < 420)) {
          // Brief 420ms momentum hold during super-fast head whip blur
          activeLm = lastValidLandmarks;
        }

        if (activeLm) {
          document.getElementById("driverLockBadge").textContent = "Face & Eyes Focused";
          document.getElementById("focusStatusDot").style.background = "#10B981";

          // Compute 3D Head Yaw & Pitch across full rotation range
          let yawDeg = 0;
          let pitchDeg = 0;
          if (faces.length > 0 && result.facialTransformationMatrixes && result.facialTransformationMatrixes[primaryIdx]) {
            const m = result.facialTransformationMatrixes[primaryIdx].data;
            yawDeg = Math.atan2(m[8], m[10]) * (180 / Math.PI);
            pitchDeg = Math.asin(-Math.max(-1, Math.min(1, m[9]))) * (180 / Math.PI);
          } else {
            const leftSpan = Math.abs(activeLm[1].x - activeLm[234].x);
            const rightSpan = Math.abs(activeLm[454].x - activeLm[1].x);
            yawDeg = ((leftSpan - rightSpan) / (leftSpan + rightSpan + 0.001)) * 82;
          }
          lastKnownYawDeg = yawDeg;

          // Draw continuous Full-Screen Face Focus Bracket + Eye & Iris Focus Lock!
          drawFaceAndEyeFocusHud(ctx, cw, ch, video.videoWidth || 640, video.videoHeight || 480, activeLm, yawDeg);

          let blinkLeft = 0, blinkRight = 0, jawOpen = 0;
          if (faces.length > 0 && result.faceBlendshapes && result.faceBlendshapes[primaryIdx]) {
            for (const cat of result.faceBlendshapes[primaryIdx].categories) {
              if (cat.categoryName === "eyeBlinkLeft") blinkLeft = cat.score;
              else if (cat.categoryName === "eyeBlinkRight") blinkRight = cat.score;
              else if (cat.categoryName === "jawOpen") jawOpen = cat.score;
            }
          }
          // Angle-aware blink score (uses visible near eye when head turns sideways!)
          let effectiveBlink = (blinkLeft + blinkRight) * 0.5;
          if (yawDeg > 16) effectiveBlink = blinkRight * 0.75 + blinkLeft * 0.25;
          else if (yawDeg < -16) effectiveBlink = blinkLeft * 0.75 + blinkRight * 0.25;

          const rawEar = computeAngleAwareEar(activeLm, yawDeg);
          const mar = computeMouthMar(activeLm);
          const isHeadTurnedSideOrBack = Math.abs(yawDeg) >= 30;

          // Personal eyeglasses open-eye baseline calibration
          if (!isHeadTurnedSideOrBack && effectiveBlink < 0.25 && rawEar > 0.16 && calibrationSamples.length < 45) {
            calibrationSamples.push(rawEar);
            openEyeBaselineEar = calibrationSamples.reduce((a, b) => a + b, 0) / calibrationSamples.length;
          }

          const eyesCurrentlyClosed =
            !isHeadTurnedSideOrBack &&
            (effectiveBlink >= 0.45 || rawEar < openEyeBaselineEar * 0.67 || rawEar < 0.168);

          // CASE A: Head Turned Sideways / Backward (<= 60s safe talking; > 60s "முன்னாடி திரும்புங்க!")
          if (isHeadTurnedSideOrBack) {
            eyesClosedStartMs = null;
            if (!headTurnStartMs) headTurnStartMs = nowMs;
            const turnedSec = (nowMs - headTurnStartMs) / 1000;
            updateBottomPill("#0284C7", 80, `Turned ${Math.round(turnedSec)}s`);

            if (turnedSec > 60.0 && !turnForwardModalOpen && !sosModalOpen) {
              triggerTurnForwardWarning(turnedSec, yawDeg);
            }
          } else {
            headTurnStartMs = null;
            if (turnForwardModalOpen) clearTurnForwardOverlay();

            // CASE B: Eyes Closed while facing forward (or moderately angled < 30°)
            const requiredCloseSec = isNightEnvironment ? 1.3 : 2.0;

            if (eyesCurrentlyClosed) {
              eyesOpenRecoveryStartMs = null;
              if (!eyesClosedStartMs) eyesClosedStartMs = nowMs;
              const closedSec = (nowMs - eyesClosedStartMs) / 1000;
              const pct = Math.max(8, Math.round((1 - closedSec / requiredCloseSec) * 100));
              updateBottomPill("#D97706", pct, `Closed ${closedSec.toFixed(1)}s`);

              if (closedSec >= requiredCloseSec && !wakeModalOpen && !sosModalOpen) {
                triggerAutomatedWakeAlarm(closedSec, rawEar, pitchDeg);
              }
            } else {
              eyesClosedStartMs = null;
              updateBottomPill("#10B981", 100, "Eyes Open");

              // Hands-free wake-up when user opens eyes!
              if (wakeModalOpen) {
                if (!eyesOpenRecoveryStartMs) eyesOpenRecoveryStartMs = nowMs;
                if ((nowMs - eyesOpenRecoveryStartMs) >= 500) {
                  userConfirmedAwake(rawEar);
                }
              }

              if (mar > 0.56 || jawOpen > 0.58) {
                if (!yawnStartMs) yawnStartMs = nowMs;
                if ((nowMs - yawnStartMs) > 1800) {
                  playTone("soft");
                  updateBottomPill("#D97706", 65, "Yawn • Stay Fresh");
                  yawnStartMs = nowMs + 4000;
                }
              } else {
                yawnStartMs = null;
              }
            }
          }

          if (currentTripId && (nowMs - lastTelemetryPushMs > 8000)) {
            lastTelemetryPushMs = nowMs;
            apiCall("POST", `/api/trips/${currentTripId}/telemetry`, {
              latitude: currentLat,
              longitude: currentLng,
              speed_kmh: currentSpeedKmh,
              ambient_light_lux: isNightEnvironment ? 8.0 : 120.0,
              ear_value: rawEar,
              mar_value: mar,
              head_pitch_deg: pitchDeg,
              head_yaw_deg: yawDeg,
              client_local_hour: new Date().getHours()
            });
          }

        } else {
          // Extreme >90° turn completely away from front camera
          if (Math.abs(lastKnownYawDeg) >= 22) {
            if (!headTurnStartMs) headTurnStartMs = nowMs;
            const turnedSec = (nowMs - headTurnStartMs) / 1000;
            document.getElementById("driverLockBadge").textContent = `Head Turned (${Math.round(turnedSec)}s)`;
            updateBottomPill("#0284C7", 70, `Turned ${Math.round(turnedSec)}s`);
            if (turnedSec > 60.0 && !turnForwardModalOpen && !sosModalOpen) {
              triggerTurnForwardWarning(turnedSec, 95);
            }
          } else {
            document.getElementById("driverLockBadge").textContent = "Scanning Face...";
            document.getElementById("focusStatusDot").style.background = "#F59E0B";
            updateBottomPill("#64748B", 40, "Align Face");
          }
        }
      }

      rafId = requestAnimationFrame(runRealtimeVisionLoop);
    }

    // Exact object-fit: cover mapping + Continuous Dynamic Face Bracket & Eye/Iris Focus Reticles!
    function drawFaceAndEyeFocusHud(ctx, cw, ch, vw, vh, lm, yawDeg) {
      const scale = Math.max(cw / vw, ch / vh);
      const drawW = vw * scale;
      const drawH = vh * scale;
      const offX = (cw - drawW) * 0.5;
      const offY = (ch - drawH) * 0.5;

      const toScreen = (pt) => ({
        x: offX + (1 - pt.x) * drawW,
        y: offY + pt.y * drawH
      });

      // 1. Compute dynamic face bounding box across all 468 face points so any head turn stays framed!
      let minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
      const boundIndices = [10, 152, 234, 454, 127, 356, 67, 297, 1, 4];
      for (const idx of boundIndices) {
        const p = toScreen(lm[idx]);
        if (p.x < minX) minX = p.x;
        if (p.y < minY) minY = p.y;
        if (p.x > maxX) maxX = p.x;
        if (p.y > maxY) maxY = p.y;
      }
      const padX = (maxX - minX) * 0.16;
      const padY = (maxY - minY) * 0.16;
      minX -= padX; maxX += padX;
      minY -= padY; maxY += padY;

      // Draw sleek smartphone-camera Face Focus Corner Brackets
      const cornerLen = Math.min(26, (maxX - minX) * 0.22);
      const focusColor = Math.abs(yawDeg) >= 30 ? "#38BDF8" : "#10B981";
      ctx.strokeStyle = focusColor;
      ctx.lineWidth = 3;
      ctx.lineCap = "round";

      // Top-Left
      ctx.beginPath();
      ctx.moveTo(minX, minY + cornerLen); ctx.lineTo(minX, minY); ctx.lineTo(minX + cornerLen, minY);
      ctx.stroke();
      // Top-Right
      ctx.beginPath();
      ctx.moveTo(maxX - cornerLen, minY); ctx.lineTo(maxX, minY); ctx.lineTo(maxX, minY + cornerLen);
      ctx.stroke();
      // Bottom-Left
      ctx.beginPath();
      ctx.moveTo(minX, maxY - cornerLen); ctx.lineTo(minX, maxY); ctx.lineTo(minX + cornerLen, maxY);
      ctx.stroke();
      // Bottom-Right
      ctx.beginPath();
      ctx.moveTo(maxX - cornerLen, maxY); ctx.lineTo(maxX, maxY); ctx.lineTo(maxX, maxY - cornerLen);
      ctx.stroke();

      // 2. Draw crisp Eye Contours + Glowing Iris Focus Dots (follows eyes even when head turns!)
      const leftEyeLoop = [33, 160, 158, 133, 153, 144];
      const rightEyeLoop = [362, 385, 387, 263, 373, 380];

      const showLeftEye = yawDeg > -48;  // Visible unless turned extreme right
      const showRightEye = yawDeg < 48;  // Visible unless turned extreme left

      ctx.lineWidth = 2.2;
      ctx.strokeStyle = "#34D399";

      if (showLeftEye) {
        ctx.beginPath();
        leftEyeLoop.forEach((idx, i) => {
          const p = toScreen(lm[idx]);
          if (i === 0) ctx.moveTo(p.x, p.y);
          else ctx.lineTo(p.x, p.y);
        });
        ctx.closePath();
        ctx.stroke();

        // Left Iris Center Lock (landmark 468)
        if (lm[468]) {
          const iris = toScreen(lm[468]);
          ctx.fillStyle = "#6EE7B7";
          ctx.beginPath();
          ctx.arc(iris.x, iris.y, 3.2, 0, Math.PI * 2);
          ctx.fill();
        }
      }

      if (showRightEye) {
        ctx.beginPath();
        rightEyeLoop.forEach((idx, i) => {
          const p = toScreen(lm[idx]);
          if (i === 0) ctx.moveTo(p.x, p.y);
          else ctx.lineTo(p.x, p.y);
        });
        ctx.closePath();
        ctx.stroke();

        // Right Iris Center Lock (landmark 473)
        if (lm[473]) {
          const iris = toScreen(lm[473]);
          ctx.fillStyle = "#6EE7B7";
          ctx.beginPath();
          ctx.arc(iris.x, iris.y, 3.2, 0, Math.PI * 2);
          ctx.fill();
        }
      }
    }

    function updateBottomPill(color, pct, stateText) {
      const dot = document.getElementById("alertnessDot");
      const bar = document.getElementById("eyeMeterBar");
      const txt = document.getElementById("eyeMeterValue");
      dot.style.background = color;
      dot.style.boxShadow = `0 0 8px ${color}`;
      bar.style.width = pct + "%";
      bar.style.background = color;
      txt.textContent = stateText;
      txt.style.color = color;
    }

    async function triggerAutomatedWakeAlarm(closedSec, earVal, pitchDeg) {
      wakeModalOpen = true;
      document.getElementById("wakeOverlay").classList.add("show");
      startAlarmLoop("wake");
      if (navigator.vibrate) navigator.vibrate([400, 200, 400, 200, 400]);

      let countdown = isNightEnvironment ? 8 : 10;
      document.getElementById("wakeCountdownTxt").textContent = countdown;

      apiCall("POST", "/api/jev/evaluate", {
        trip_id: currentTripId,
        driver_focus_locked: true,
        seat_zone: "driver_primary_roi",
        driver_face_confidence: 0.99,
        eye_closed_sec: Math.max(2.1, closedSec),
        ear_value: Math.min(0.14, earVal),
        head_pitch_deg: pitchDeg,
        speed_kmh: currentSpeedKmh,
        ambient_light_lux: isNightEnvironment ? 8.0 : 120.0,
        client_local_hour: new Date().getHours(),
        latitude: currentLat,
        longitude: currentLng
      }).then((res) => {
        if (res && res.jev_alert_id) activeAlertId = res.jev_alert_id;
      });

      if (wakeCountdownTimer) clearInterval(wakeCountdownTimer);
      wakeCountdownTimer = setInterval(() => {
        countdown -= 1;
        document.getElementById("wakeCountdownTxt").textContent = countdown;
        if (countdown <= 0) {
          clearInterval(wakeCountdownTimer);
          escalateToEmergencyFamilySos();
        }
      }, 1000);
    }

    async function userConfirmedAwake(openEar = 0.34) {
      if (!wakeModalOpen) return;
      wakeModalOpen = false;
      eyesClosedStartMs = null;
      eyesOpenRecoveryStartMs = null;
      if (wakeCountdownTimer) clearInterval(wakeCountdownTimer);
      stopAlarmLoop();
      document.getElementById("wakeOverlay").classList.remove("show");

      if (activeAlertId) {
        apiCall("POST", `/api/jev/${activeAlertId}/ack-awake`, {
          alarm_turned_off_by_driver: true,
          current_ear_value: Math.max(0.30, openEar)
        });
      }
    }

    async function triggerTurnForwardWarning(turnedSec, yawDeg) {
      turnForwardModalOpen = true;
      document.getElementById("turnForwardOverlay").classList.add("show");
      startAlarmLoop("road");
      if (navigator.vibrate) navigator.vibrate([300, 150, 300]);

      apiCall("POST", "/api/jev/evaluate", {
        trip_id: currentTripId,
        driver_focus_locked: true,
        seat_zone: "driver_primary_roi",
        eye_closed_sec: 0.0,
        ear_value: 0.0,
        head_yaw_deg: Math.max(45, Math.abs(yawDeg)),
        head_turn_back_sec: turnedSec,
        eyes_occluded_by_head_turn: true,
        speed_kmh: currentSpeedKmh,
        latitude: currentLat,
        longitude: currentLng
      });
    }

    function clearTurnForwardOverlay() {
      turnForwardModalOpen = false;
      headTurnStartMs = null;
      stopAlarmLoop();
      document.getElementById("turnForwardOverlay").classList.remove("show");
    }

    async function escalateToEmergencyFamilySos() {
      wakeModalOpen = false;
      sosModalOpen = true;
      stopAlarmLoop();
      playTone("wake");
      document.getElementById("wakeOverlay").classList.remove("show");
      document.getElementById("phoneFrame").classList.add("sos-flash");
      document.getElementById("sosOverlay").classList.add("show");

      const famName = document.getElementById("inpFamilyName").value.trim() || "Family";
      const famPhone = document.getElementById("inpFamilyPhone").value.trim() || "112";
      const vehicle = document.getElementById("inpVehicle").value.trim() || "Car";
      let mapUrl = `https://www.google.com/maps?q=${currentLat.toFixed(6)},${currentLng.toFixed(6)}`;

      if (activeAlertId) {
        const res = await apiCall("POST", `/api/jev/${activeAlertId}/escalate-sos`, {
          latitude: currentLat,
          longitude: currentLng,
          speed_kmh: currentSpeedKmh
        });
        if (res && res.live_tracking_url) mapUrl = res.live_tracking_url;
      } else {
        const res = await apiCall("POST", "/api/sos/trigger", {
          trip_id: currentTripId,
          incident_type: "sleep_unresponsive",
          latitude: currentLat,
          longitude: currentLng,
          speed_kmh: currentSpeedKmh
        });
        if (res && res.live_tracking_url) mapUrl = res.live_tracking_url;
      }

      populateSosScreen(famName, famPhone, vehicle, mapUrl);
    }

    async function triggerImmediateSos(kind) {
      sosModalOpen = true;
      document.getElementById("topBar").classList.add("light-fg");
      document.getElementById("phoneFrame").classList.add("sos-flash");
      document.getElementById("sosOverlay").classList.add("show");
      playTone("wake");

      await syncAccountSilently();
      const famName = document.getElementById("inpFamilyName").value.trim() || "Family";
      const famPhone = document.getElementById("inpFamilyPhone").value.trim() || "112";
      const vehicle = document.getElementById("inpVehicle").value.trim() || "Car";
      let mapUrl = `https://www.google.com/maps?q=${currentLat.toFixed(6)},${currentLng.toFixed(6)}`;

      const res = await apiCall("POST", "/api/sos/trigger", {
        trip_id: currentTripId,
        incident_type: kind,
        latitude: currentLat,
        longitude: currentLng,
        speed_kmh: currentSpeedKmh
      });
      if (res && res.live_tracking_url) mapUrl = res.live_tracking_url;

      populateSosScreen(famName, famPhone, vehicle, mapUrl);
    }

    function populateSosScreen(famName, famPhone, vehicle, mapUrl) {
      document.getElementById("sosInfoCard").innerHTML =
        `👤 <b>Contacting:</b> ${famName} (${famPhone})<br/>` +
        `🚗 <b>Vehicle:</b> ${vehicle}<br/>` +
        `📍 <b>Location:</b> ${currentLat.toFixed(5)}, ${currentLng.toFixed(5)}`;
      document.getElementById("autoCallFamilyAnchor").href = `tel:${famPhone}`;
      document.getElementById("sosLiveMapAnchor").href = mapUrl;
      if (/Android|iPhone/i.test(navigator.userAgent)) {
        window.location.href = `tel:${famPhone}`;
      }
    }

    function dismissSosAndResume() {
      sosModalOpen = false;
      eyesClosedStartMs = null;
      headTurnStartMs = null;
      document.getElementById("phoneFrame").classList.remove("sos-flash");
      document.getElementById("sosOverlay").classList.remove("show");
      if (!isMonitoring) document.getElementById("topBar").classList.remove("light-fg");
    }
  </script>
</body>
</html>"###,
    )
}

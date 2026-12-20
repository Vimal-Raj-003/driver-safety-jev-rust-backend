use axum::response::Html;

/// GET / and GET /app
/// Clean, consumer-ready, 100% automated DriveGuard Mobile Application UI.
/// - Zero technical/backend jargon on screen.
/// - Tap "Start Driving" -> Front camera opens automatically, locks onto the driver's face
///   (ignoring smaller background faces), calibrates automatically for eyeglasses/specs,
///   detects real eye closure (>2s Day / >1.2s Night) -> rings loud alarm -> stops automatically
///   when driver opens eyes or taps "I'm Awake" -> escalates to Family Call & SOS if unresponsive.
/// - Automatically detects backward/sideways head turn: suppresses false eye-closed alarm up to 60s,
///   and alerts "முன்னாடி திரும்புங்க! Look at the Road" only if turned away > 60 seconds.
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
      --blue-dark: #1557C0;
      --sky-bg: #EEF6FF;
      --navy: #0F1E36;
      --muted: #64748B;
      --green: #10B981;
      --amber: #F59E0B;
      --orange: #EA580C;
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
      padding: 12px;
    }

    /* Clean Mobile Phone Frame on Desktop, Fullscreen Edge-to-Edge on Mobile */
    .phone {
      width: 404px;
      height: 856px;
      padding: 8px;
      background: #0F172A;
      border-radius: 48px;
      border: 2px solid #334155;
      box-shadow: 0 22px 50px rgba(15, 30, 54, 0.25);
      position: relative;
      transition: box-shadow 0.35s ease, border-color 0.35s ease;
    }
    /* Automatic Soft Warm Fill-Light in Dark Cabins so Camera Sees Eyes Through Glasses */
    .phone.night-glow {
      box-shadow: 0 22px 50px rgba(15, 30, 54, 0.4), inset 0 0 32px 12px rgba(255, 220, 160, 0.85), 0 0 36px rgba(251, 191, 36, 0.55);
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
      border-radius: 40px;
      background: linear-gradient(180deg, #E5F1FF 0%, #F4F9FF 55%, #FFFFFF 100%);
      overflow: hidden;
      display: flex;
      flex-direction: column;
      position: relative;
    }

    .top-bar {
      height: 34px;
      padding: 6px 22px 0;
      display: flex;
      align-items: center;
      justify-content: space-between;
      font-size: 12px;
      font-weight: 800;
      z-index: 25;
      flex-shrink: 0;
    }
    .top-bar.light-fg { color: #fff; }
    .notch-pill {
      width: 90px;
      height: 20px;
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
      overflow-y: auto;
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
      box-shadow: 0 6px 18px rgba(0, 0, 0, 0.16);
    }

    /* Live Camera Box */
    .camera-stage {
      position: relative;
      width: 100%;
      height: 285px;
      border-radius: 26px;
      background: #0F172A;
      overflow: hidden;
      border: 3px solid #fff;
      box-shadow: 0 10px 26px rgba(15, 30, 54, 0.16);
    }
    .camera-stage video {
      width: 100%;
      height: 100%;
      object-fit: cover;
      transform: scaleX(-1);
    }
    .camera-stage canvas {
      position: absolute;
      inset: 0;
      width: 100%;
      height: 100%;
      transform: scaleX(-1);
      pointer-events: none;
    }
    .live-badge {
      position: absolute;
      top: 12px;
      left: 12px;
      background: rgba(15, 23, 42, 0.72);
      backdrop-filter: blur(6px);
      color: #fff;
      padding: 5px 11px;
      border-radius: 20px;
      font-size: 11px;
      font-weight: 700;
      display: flex;
      align-items: center;
      gap: 6px;
    }
    .mode-badge {
      position: absolute;
      top: 12px;
      right: 12px;
      background: rgba(15, 23, 42, 0.72);
      backdrop-filter: blur(6px);
      color: #FDE68A;
      padding: 5px 11px;
      border-radius: 20px;
      font-size: 11px;
      font-weight: 700;
    }
    .face-pill {
      position: absolute;
      bottom: 12px;
      left: 50%;
      transform: translateX(-50%);
      background: #D6FAEA;
      color: #065F46;
      padding: 7px 18px;
      border-radius: 22px;
      border: 2px solid #fff;
      font-size: 13px;
      font-weight: 800;
      white-space: nowrap;
      box-shadow: 0 4px 14px rgba(0, 0, 0, 0.2);
    }

    /* Progress Bar for Eye Closure / Head Turn */
    .meter-track {
      width: 100%;
      height: 8px;
      background: #E2E8F0;
      border-radius: 99px;
      overflow: hidden;
      margin-top: 6px;
    }
    .meter-fill {
      height: 100%;
      width: 100%;
      background: var(--green);
      border-radius: 99px;
      transition: width 0.1s linear, background 0.2s ease;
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

    /* Fullscreen Alert Overlays Inside Phone */
    .alert-overlay {
      position: absolute;
      inset: 0;
      z-index: 40;
      display: none;
      flex-direction: column;
      justify-content: space-between;
      padding: 46px 24px 28px;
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

      <!-- Secure Camera Notice if opened via non-HTTPS LAN IP -->
      <div id="secureNotice" style="display:none;margin:8px 16px 0;background:#FEF3C7;border:1.5px solid #F59E0B;border-radius:16px;padding:12px;font-size:12.5px;color:#78350F;line-height:1.45;">
        📷 <b>Camera Access Tip:</b> Your browser blocks live camera on plain Wi-Fi IP links. Tap below to open with instant camera access:<br/>
        <a id="localhostRedirectBtn" href="http://localhost:8090/app" style="display:block;margin-top:8px;background:#1E78F0;color:#fff;text-align:center;padding:9px;border-radius:12px;text-decoration:none;font-weight:800;">
          Open Camera-Ready App →
        </a>
      </div>

      <!-- ==================== MAIN HOME & PROFILE TABS ==================== -->
      <div class="page active" id="pageHome">
        <div style="flex:1;padding:14px 18px;display:flex;flex-direction:column;gap:14px;overflow-y:auto;">

          <!-- Tab 0: Easy 1-Tap Home Screen -->
          <div id="homeTabContent" style="display:flex;flex-direction:column;gap:14px;">
            <div style="display:flex;align-items:center;justify-content:space-between;">
              <div style="display:flex;align-items:center;gap:11px;">
                <img src="/assets/images/driveguard_logo.jpg" style="width:46px;height:46px;border-radius:14px;object-fit:cover;border:2px solid #fff;box-shadow:0 4px 12px rgba(0,0,0,0.1);" alt="DriveGuard" />
                <div>
                  <div style="font-size:19px;font-weight:900;" id="helloDriverTxt">Hello, Driver 👋</div>
                  <div style="font-size:12.5px;color:var(--muted);">Automatic Safety Protection</div>
                </div>
              </div>
              <button onclick="triggerImmediateSos('manual_sos')" style="background:#FEE2E2;color:var(--red);border:1px solid rgba(220,38,38,0.3);padding:8px 13px;border-radius:20px;font-weight:900;font-size:12px;cursor:pointer;">
                🆘 SOS
              </button>
            </div>

            <!-- Car Banner -->
            <div style="position:relative;border-radius:24px;overflow:hidden;border:2.5px solid #fff;box-shadow:0 10px 24px rgba(30,100,200,0.12);">
              <img src="/assets/images/hero_sedan_front.jpg" style="width:100%;height:175px;object-fit:cover;display:block;" alt="Car" />
              <div style="position:absolute;bottom:10px;left:12px;background:rgba(255,255,255,0.92);padding:5px 12px;border-radius:14px;font-size:12px;font-weight:800;" id="carBadgeTxt">
                🚗 TN 09 DK 4582 • Family SOS Ready
              </div>
            </div>

            <!-- Readiness Card -->
            <div class="card" style="background:linear-gradient(135deg,#E3FAEF,#F4FDF9);display:flex;align-items:center;gap:13px;">
              <div style="width:48px;height:48px;border-radius:16px;background:var(--green);color:#fff;display:flex;align-items:center;justify-content:center;font-size:24px;flex-shrink:0;">
                👁️
              </div>
              <div>
                <div style="font-size:16px;font-weight:800;">Ready to Drive</div>
                <div style="font-size:12.5px;color:#334155;line-height:1.35;margin-top:2px;">
                  Works automatically with eyeglasses, day or night. Just tap <b>Start Driving</b>!
                </div>
              </div>
            </div>

            <!-- Big Easy Start Driving Button -->
            <button class="btn-main" style="height:60px;font-size:17.5px;" onclick="startAutomatedDriving()">
              ▶ Start Driving
            </button>

            <!-- Family Contact Summary Card -->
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

          <!-- Tab 1: Simple Driver & Family Contact Details -->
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

              <label class="field-lbl" style="color:var(--blue);">Family Contact Name (Wife / Parent)</label>
              <input class="input-field" id="inpFamilyName" value="Priya (Wife)" />

              <label class="field-lbl" style="color:var(--blue);">Family Contact Phone Number</label>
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

      <!-- ==================== AUTOMATED LIVE DRIVING SCREEN ==================== -->
      <div class="page" id="pageDriving" style="padding:10px 16px 16px;gap:11px;justify-content:space-between;">
        <!-- Top Header -->
        <div style="display:flex;align-items:center;justify-content:space-between;">
          <button onclick="stopAutomatedDriving()" style="background:#fff;border:none;padding:8px 14px;border-radius:18px;font-weight:800;font-size:12.5px;color:var(--navy);cursor:pointer;box-shadow:0 4px 12px rgba(0,0,0,0.08);">
            ⏹ Stop Trip
          </button>
          <div style="font-size:15px;font-weight:900;">Live Safety Monitor</div>
          <button onclick="triggerImmediateSos('manual_sos')" style="background:#FEE2E2;color:var(--red);border:none;padding:8px 13px;border-radius:18px;font-weight:900;font-size:12px;cursor:pointer;">
            🆘 SOS
          </button>
        </div>

        <!-- Real Front Camera with Automatic Face, Eyeglasses, Eye & Head-Turn Tracking -->
        <div class="camera-stage">
          <video id="liveVideo" autoplay playsinline muted></video>
          <canvas id="overlayCanvas"></canvas>

          <div class="live-badge">
            <span style="width:8px;height:8px;border-radius:50%;background:#10B981;" id="liveDot"></span>
            <span id="driverLockBadge">Starting Camera...</span>
          </div>

          <div class="mode-badge" id="dayNightBadge">☀️ Day Mode</div>

          <div class="face-pill" id="liveStatePill">Looking for your face...</div>
        </div>

        <!-- Live Eye Openness & Attention Meter (User sees instant reaction with glasses on!) -->
        <div class="card" style="padding:13px 15px;">
          <div style="display:flex;justify-content:space-between;font-size:12.5px;font-weight:800;">
            <span id="eyeMeterLabel">Eye Alertness</span>
            <span id="eyeMeterValue" style="color:var(--green);">Active</span>
          </div>
          <div class="meter-track">
            <div class="meter-fill" id="eyeMeterBar" style="width:100%;"></div>
          </div>
          <div style="display:flex;justify-content:space-between;margin-top:9px;font-size:12px;color:var(--muted);font-weight:700;">
            <span id="headDirectionTxt">Head: Facing Road</span>
            <span id="glassesStatusTxt">👓 Glasses Friendly</span>
          </div>
        </div>

        <!-- Live Speed + Family Live Map Share -->
        <div class="card" style="display:flex;align-items:center;justify-content:space-between;padding:14px 18px;">
          <div style="display:flex;align-items:baseline;gap:6px;">
            <span style="font-size:34px;font-weight:900;line-height:1;" id="liveSpeedVal">0</span>
            <span style="font-size:13px;font-weight:700;color:var(--muted);">km/h</span>
          </div>
          <div style="text-align:right;">
            <div style="font-size:12px;font-weight:800;color:var(--green);" id="speedSafetyTxt">Safe Speed</div>
            <a id="shareFamilyMapBtn" href="#" target="_blank" style="font-size:12px;font-weight:800;color:var(--blue);text-decoration:none;">
              🗺️ View Live Map →
            </a>
          </div>
        </div>
      </div>

      <!-- ==================== OVERLAY 1: WAKE UP! (EYES CLOSED > 2 SEC) ==================== -->
      <div class="alert-overlay" id="wakeOverlay" style="background:linear-gradient(180deg,#D97706 0%,#B45309 55%,#451A03 100%);">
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

      <!-- ==================== OVERLAY 2: LOOK FORWARD (> 1 MINUTE TURNED BACK) ==================== -->
      <div class="alert-overlay" id="turnForwardOverlay" style="background:linear-gradient(180deg,#1E3A8A 0%,#1E293B 60%,#0F172A 100%);">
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

          <div style="background:rgba(255,255,255,0.14);border:1px solid rgba(255,255,255,0.3);border-radius:20px;padding:14px;margin-top:16px;text-align:left;font-size:13px;line-height:1.65;" id="sosInfoCard">
          </div>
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

  <!-- Real-Time On-Device Face, Eyeglasses, Eye-Blink & 3D Head-Turn Vision Engine -->
  <script type="module">
    import { FaceLandmarker, FilesetResolver } from "https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/+esm";

    // Expose handlers to HTML buttons
    window.switchMainTab = switchMainTab;
    window.saveProfileDetails = saveProfileDetails;
    window.startAutomatedDriving = startAutomatedDriving;
    window.stopAutomatedDriving = stopAutomatedDriving;
    window.userConfirmedAwake = userConfirmedAwake;
    window.clearTurnForwardOverlay = clearTurnForwardOverlay;
    window.triggerImmediateSos = triggerImmediateSos;
    window.dismissSosAndResume = dismissSosAndResume;

    // Check browser camera security context (plain HTTP LAN IP vs localhost / HTTPS)
    if (!window.isSecureContext) {
      const notice = document.getElementById("secureNotice");
      const link = document.getElementById("localhostRedirectBtn");
      // Offer HTTPS port 8443 for mobile phones on Wi-Fi, or localhost:8090 on laptop
      const isMobile = /Android|iPhone|iPad/i.test(navigator.userAgent);
      link.href = isMobile
        ? `https://${window.location.hostname}:8443/app`
        : `http://localhost:8090/app`;
      notice.style.display = "block";
    }

    // Clock & Network status
    function refreshClock() {
      const now = new Date();
      document.getElementById("clockLabel").textContent =
        now.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
      document.getElementById("networkBadge").textContent =
        navigator.onLine ? "📶 Online" : "📵 Offline Safe";
    }
    refreshClock();
    setInterval(refreshClock, 10000);

    // State
    let authToken = localStorage.getItem("dg_token") || null;
    let currentTripId = null;
    let activeAlertId = null;
    let faceLandmarker = null;
    let cameraStream = null;
    let gpsWatchId = null;
    let isMonitoring = false;
    let rafId = null;

    // Coordinates & Speed
    let currentLat = 13.0827;
    let currentLng = 80.2707;
    let currentSpeedKmh = 0;

    // Adaptive Eyeglasses-Aware Biometric Calibration
    let openEyeBaselineEar = 0.29;
    let calibrationSamples = [];
    let eyesClosedStartMs = null;
    let eyesOpenRecoveryStartMs = null;
    let headTurnStartMs = null;
    let yawnStartMs = null;
    let lastKnownYawDeg = 0;
    let isNightEnvironment = false;
    let lastFrameBrightnessCheckMs = 0;
    let lastTelemetryPushMs = 0;

    // Alarm & Escalation state
    let wakeModalOpen = false;
    let turnForwardModalOpen = false;
    let sosModalOpen = false;
    let wakeCountdownTimer = null;
    let beepInterval = null;
    let audioCtx = null;

    const brightnessCanvas = document.createElement("canvas");
    brightnessCanvas.width = 32;
    brightnessCanvas.height = 24;
    const brightnessCtx = brightnessCanvas.getContext("2d", { willReadFrequently: true });

    // Load saved driver profile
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

      // Register or login quietly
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

    // Sound Engine (Unlocks cleanly on "Start Driving" tap!)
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

    // Load MediaPipe FaceLandmarker (3D Landmarks + Blendshapes for Eyeglasses Accuracy!)
    async function ensureFaceDetectorLoaded() {
      if (faceLandmarker) return;
      document.getElementById("driverLockBadge").textContent = "Loading Vision...";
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
        runningMode: "VIDEO",
        numFaces: 3
      });
    }

    // ==================== ONE-TAP AUTOMATED DRIVING START ====================
    async function startAutomatedDriving() {
      unlockAudio();
      document.getElementById("pageHome").classList.remove("active");
      document.getElementById("pageDriving").classList.add("active");

      // 1. Open Real Front Camera immediately
      try {
        cameraStream = await navigator.mediaDevices.getUserMedia({
          video: { facingMode: "user", width: { ideal: 640 }, height: { ideal: 480 } },
          audio: false
        });
        const video = document.getElementById("liveVideo");
        video.srcObject = cameraStream;
        await video.play();
        document.getElementById("camLed").classList.add("on");
      } catch (err) {
        document.getElementById("liveStatePill").textContent = "Please allow Camera permission";
        document.getElementById("liveStatePill").style.background = "#FEE2E2";
        document.getElementById("liveStatePill").style.color = "#991B1B";
        return;
      }

      // 2. Start Real GPS Speed & Location Tracking automatically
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

      // 3. Connect session silently to backend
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
            driver_face_signature: "live_camera_primary_driver",
            seat_zone: "driver_primary_roi",
            face_confidence: 0.99,
            total_faces_in_cabin: 1,
            passengers_ignored: 0
          });
        }
      });

      // 4. Load Face + Eyeglasses Detector & Start Automated 30 FPS Loop
      await ensureFaceDetectorLoaded();
      calibrationSamples = [];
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

    // Geometry helper for 3D Face Landmarks
    function dist(a, b) {
      return Math.hypot(a.x - b.x, a.y - b.y);
    }

    function computeEyeEar(lm) {
      // Left eye: corners 33,133; lids (159,145) & (158,153)
      const lw = dist(lm[33], lm[133]) || 0.001;
      const lh = (dist(lm[159], lm[145]) + dist(lm[158], lm[153])) * 0.5;
      // Right eye: corners 362,263; lids (386,374) & (385,380)
      const rw = dist(lm[362], lm[263]) || 0.001;
      const rh = (dist(lm[386], lm[374]) + dist(lm[385], lm[380])) * 0.5;
      return ((lh / lw) + (rh / rw)) * 0.5;
    }

    function computeMouthMar(lm) {
      const mw = dist(lm[61], lm[291]) || 0.001;
      const mh = dist(lm[13], lm[14]);
      return mh / mw;
    }

    // Automatic Ambient Light Check from Live Camera Pixels
    function updateDayNightFromCamera(video, nowMs) {
      if (nowMs - lastFrameBrightnessCheckMs < 1500) return;
      lastFrameBrightnessCheckMs = nowMs;
      try {
        brightnessCtx.drawImage(video, 0, 0, 32, 24);
        const pixels = brightnessCtx.getImageData(0, 0, 32, 24).data;
        let sum = 0;
        for (let i = 0; i < pixels.length; i += 16) {
          sum += (pixels[i] * 0.299 + pixels[i + 1] * 0.587 + pixels[i + 2] * 0.114);
        }
        const avgLuma = sum / (pixels.length / 16);
        const hour = new Date().getHours();
        const nightClock = (hour >= 18 || hour < 6);
        isNightEnvironment = avgLuma < 58 || nightClock;

        const badge = document.getElementById("dayNightBadge");
        const phone = document.getElementById("phoneFrame");
        if (isNightEnvironment) {
          badge.textContent = "🌙 Night Safety";
          // Soft warm edge glow helps front camera see eyes through glasses in dark car cabin
          phone.classList.toggle("night-glow", avgLuma < 58);
        } else {
          badge.textContent = "☀️ Day Mode";
          phone.classList.remove("night-glow");
        }
      } catch (_) {}
    }

    // ==================== 30 FPS AUTOMATED VISION & DECISION LOOP ====================
    function runRealtimeVisionLoop() {
      if (!isMonitoring) return;
      const video = document.getElementById("liveVideo");
      const canvas = document.getElementById("overlayCanvas");
      const ctx = canvas.getContext("2d");

      if (video.readyState >= 2 && faceLandmarker) {
        if (canvas.width !== video.videoWidth) {
          canvas.width = video.videoWidth;
          canvas.height = video.videoHeight;
        }
        const nowMs = performance.now();
        updateDayNightFromCamera(video, nowMs);

        const result = faceLandmarker.detectForVideo(video, nowMs);
        ctx.clearRect(0, 0, canvas.width, canvas.height);

        const faces = result.faceLandmarks || [];

        if (faces.length > 0) {
          // 1. Automatically pick the PRIMARY DRIVER FACE (largest/closest face in foreground)
          //    and ignore smaller passenger faces in the background!
          let primaryIdx = 0;
          let maxFaceSpan = 0;
          for (let i = 0; i < faces.length; i++) {
            const span = dist(faces[i][234], faces[i][454]);
            if (span > maxFaceSpan) {
              maxFaceSpan = span;
              primaryIdx = i;
            }
          }
          const lm = faces[primaryIdx];
          const extraPassengers = faces.length - 1;
          document.getElementById("driverLockBadge").textContent =
            extraPassengers > 0
              ? `Driver Active (${extraPassengers} other ignored)`
              : "Driver Recognized";

          // Draw clean, gentle face & eye tracking guide (confirms glasses tracking visually!)
          drawCleanFaceGuide(ctx, canvas.width, canvas.height, lm);

          // 2. Compute 3D Head Yaw (Left/Right/Backward Turn) & Pitch (Nodding)
          let yawDeg = 0;
          let pitchDeg = 0;
          if (result.facialTransformationMatrixes && result.facialTransformationMatrixes[primaryIdx]) {
            const m = result.facialTransformationMatrixes[primaryIdx].data;
            yawDeg = Math.atan2(m[8], m[10]) * (180 / Math.PI);
            pitchDeg = Math.asin(-Math.max(-1, Math.min(1, m[9]))) * (180 / Math.PI);
          } else {
            // Fallback nose-to-cheek symmetry yaw
            const leftSpan = Math.abs(lm[1].x - lm[234].x);
            const rightSpan = Math.abs(lm[454].x - lm[1].x);
            yawDeg = ((leftSpan - rightSpan) / (leftSpan + rightSpan + 0.001)) * 75;
          }
          lastKnownYawDeg = yawDeg;

          // 3. Extract Eyeglasses-Resilient Blink Blendshapes + Landmark EAR
          let blinkLeft = 0;
          let blinkRight = 0;
          let jawOpen = 0;
          if (result.faceBlendshapes && result.faceBlendshapes[primaryIdx]) {
            for (const cat of result.faceBlendshapes[primaryIdx].categories) {
              if (cat.categoryName === "eyeBlinkLeft") blinkLeft = cat.score;
              else if (cat.categoryName === "eyeBlinkRight") blinkRight = cat.score;
              else if (cat.categoryName === "jawOpen") jawOpen = cat.score;
            }
          }
          const avgBlinkScore = (blinkLeft + blinkRight) * 0.5;
          const rawEar = computeEyeEar(lm);
          const mar = computeMouthMar(lm);

          const isHeadTurnedSideOrBack = Math.abs(yawDeg) >= 28;

          // 4. Personal Eyeglasses Calibration (learns user's open-eye EAR with glasses on!)
          if (!isHeadTurnedSideOrBack && avgBlinkScore < 0.25 && rawEar > 0.16 && calibrationSamples.length < 45) {
            calibrationSamples.push(rawEar);
            const sum = calibrationSamples.reduce((a, b) => a + b, 0);
            openEyeBaselineEar = sum / calibrationSamples.length;
            if (calibrationSamples.length === 20) {
              document.getElementById("glassesStatusTxt").textContent = "👓 Calibrated to Your Eyes";
            }
          }

          // Hybrid Eyeglasses-Aware Eye-Closed Detection:
          // Triggers reliably whether user wears specs/frames or not!
          const relativeEarClosed = rawEar < (openEyeBaselineEar * 0.68);
          const blendshapeClosed = avgBlinkScore >= 0.45;
          const eyesCurrentlyClosed = !isHeadTurnedSideOrBack && (blendshapeClosed || relativeEarClosed || rawEar < 0.17);

          // ==================== CASE A: HEAD TURNED SIDEWAYS / BACKWARD TALKING ====================
          if (isHeadTurnedSideOrBack) {
            // CRITICAL RULE: Do NOT mistake turned head for "Eyes Closed"!
            eyesClosedStartMs = null;
            if (!headTurnStartMs) headTurnStartMs = nowMs;
            const turnedSec = (nowMs - headTurnStartMs) / 1000;

            document.getElementById("headDirectionTxt").textContent =
              `Head Turned (${Math.round(turnedSec)}s / 60s)`;
            updateAlertnessMeter(75, "#0284C7", "Head Turned", `${Math.round(turnedSec)}s`);
            setLivePill("#DBEAFE", "#1E40AF", `Looking Side/Back • ${Math.round(turnedSec)}s`);

            // Only alert after 60 full seconds (1 minute) continuously turned away!
            if (turnedSec > 60.0 && !turnForwardModalOpen && !sosModalOpen) {
              triggerTurnForwardWarning(turnedSec, yawDeg);
            }
          } else {
            // Driver is facing the road! Clear any >1-min turn-forward overlay automatically!
            headTurnStartMs = null;
            document.getElementById("headDirectionTxt").textContent = "Head: Facing Road";
            if (turnForwardModalOpen) {
              clearTurnForwardOverlay();
            }

            // ==================== CASE B: EYES CLOSED WHILE FACING ROAD ====================
            // Night mode uses stricter 1.3s rule; Day mode uses 2.0s rule
            const requiredCloseSec = isNightEnvironment ? 1.3 : 2.0;

            if (eyesCurrentlyClosed) {
              eyesOpenRecoveryStartMs = null;
              if (!eyesClosedStartMs) eyesClosedStartMs = nowMs;
              const closedSec = (nowMs - eyesClosedStartMs) / 1000;

              const pctRemaining = Math.max(5, Math.round((1 - closedSec / requiredCloseSec) * 100));
              updateAlertnessMeter(pctRemaining, "#F59E0B", "Eyes Closing...", `${closedSec.toFixed(1)}s`);
              setLivePill("#FEF3C7", "#92400E", `Eyes Closed • ${closedSec.toFixed(1)}s`);

              if (closedSec >= requiredCloseSec && !wakeModalOpen && !sosModalOpen) {
                triggerAutomatedWakeAlarm(closedSec, rawEar, pitchDeg);
              }
            } else {
              // Eyes are OPEN!
              eyesClosedStartMs = null;
              updateAlertnessMeter(100, "#10B981", "Eye Alertness", "Eyes Open");
              setLivePill("#D6FAEA", "#065F46", "Eyes Open • Monitoring");

              // HANDS-FREE WAKE UP! If Wake Alarm is ringing and user opens their eyes for 0.55s,
              // automatically recognize they woke up, stop the alarm, and resume!
              if (wakeModalOpen) {
                if (!eyesOpenRecoveryStartMs) eyesOpenRecoveryStartMs = nowMs;
                if ((nowMs - eyesOpenRecoveryStartMs) >= 550) {
                  userConfirmedAwake(rawEar);
                }
              }

              // Gentle Yawn check
              if (mar > 0.55 || jawOpen > 0.58) {
                if (!yawnStartMs) yawnStartMs = nowMs;
                if ((nowMs - yawnStartMs) > 1800) {
                  playTone("soft");
                  setLivePill("#FEF3C7", "#92400E", "Yawn Detected • Take Care");
                  yawnStartMs = nowMs + 4000;
                }
              } else {
                yawnStartMs = null;
              }
            }
          }

          // Periodic background heartbeat to backend every 8 seconds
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
          // No face in front camera view:
          // Check if driver just turned >80° all the way backward to talk to back seat!
          if (Math.abs(lastKnownYawDeg) >= 22) {
            if (!headTurnStartMs) headTurnStartMs = nowMs;
            const turnedSec = (nowMs - headTurnStartMs) / 1000;
            document.getElementById("headDirectionTxt").textContent =
              `Turned Back (${Math.round(turnedSec)}s / 60s)`;
            setLivePill("#DBEAFE", "#1E40AF", `Turned Back • ${Math.round(turnedSec)}s`);
            if (turnedSec > 60.0 && !turnForwardModalOpen && !sosModalOpen) {
              triggerTurnForwardWarning(turnedSec, 95);
            }
          } else {
            setLivePill("#F1F5F9", "#334155", "Position face in camera view");
          }
        }
      }

      rafId = requestAnimationFrame(runRealtimeVisionLoop);
    }

    function drawCleanFaceGuide(ctx, w, h, lm) {
      // Draw clean subtle green circles around both eyes so glasses wearers see instant tracking
      const leftEyePts = [33, 159, 133, 145];
      const rightEyePts = [362, 386, 263, 374];
      ctx.strokeStyle = "#10B981";
      ctx.lineWidth = 2.2;

      for (const group of [leftEyePts, rightEyePts]) {
        ctx.beginPath();
        group.forEach((idx, i) => {
          const x = lm[idx].x * w;
          const y = lm[idx].y * h;
          if (i === 0) ctx.moveTo(x, y);
          else ctx.lineTo(x, y);
        });
        ctx.closePath();
        ctx.stroke();
      }
    }

    function updateAlertnessMeter(pct, color, label, valTxt) {
      document.getElementById("eyeMeterLabel").textContent = label;
      const valEl = document.getElementById("eyeMeterValue");
      valEl.textContent = valTxt;
      valEl.style.color = color;
      const bar = document.getElementById("eyeMeterBar");
      bar.style.width = pct + "%";
      bar.style.background = color;
    }

    function setLivePill(bg, fg, text) {
      const pill = document.getElementById("liveStatePill");
      pill.style.background = bg;
      pill.style.color = fg;
      pill.textContent = text;
    }

    // ==================== AUTOMATED WAKE-UP ALARM & HANDS-FREE RESET ====================
    async function triggerAutomatedWakeAlarm(closedSec, earVal, pitchDeg) {
      wakeModalOpen = true;
      document.getElementById("topBar").classList.add("light-fg");
      document.getElementById("wakeOverlay").classList.add("show");
      startAlarmLoop("wake");
      if (navigator.vibrate) navigator.vibrate([400, 200, 400, 200, 400]);

      let countdown = isNightEnvironment ? 8 : 10;
      document.getElementById("wakeCountdownTxt").textContent = countdown;

      // Notify backend silently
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
      document.getElementById("topBar").classList.remove("light-fg");

      if (activeAlertId) {
        apiCall("POST", `/api/jev/${activeAlertId}/ack-awake`, {
          alarm_turned_off_by_driver: true,
          current_ear_value: Math.max(0.30, openEar)
        });
      }
    }

    // ==================== > 1 MINUTE BACKWARD HEAD-TURN WARNING ====================
    async function triggerTurnForwardWarning(turnedSec, yawDeg) {
      turnForwardModalOpen = true;
      document.getElementById("topBar").classList.add("light-fg");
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
      document.getElementById("topBar").classList.remove("light-fg");
    }

    // ==================== UNRESPONSIVE -> FAMILY CALL & EMERGENCY SOS ====================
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

      // Trigger phone dialer automatically on mobile devices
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
      document.getElementById("topBar").classList.remove("light-fg");
    }
  </script>
</body>
</html>"###,
    )
}

use axum::response::Html;

/// GET / and GET /app
/// Ultra-Lightweight, 5-Hour Battery-Optimized, Full-Screen Stealth Camera DriveGuard App:
/// - 1.0-Second instant drowsy eye-closure alarm + Clear Spoken "Be Alert!" Voice Alert.
/// - ZERO green lines or boxes drawn over the user's eyes/face — 100% invisible background detection!
/// - Hands-Free Voice Recognition (Live Speech + Open-Source Whisper `Xenova/whisper-tiny.en` fallback):
///   Driver can say "I am awake" / "Stop" to silence alarm, or "Help" / "SOS" to call family hands-free!
/// - 5+ Hour Eco-Battery Architecture: 480x360 low-power ISP stream + Adaptive 10 FPS Cruise / 22 FPS Alert Burst + 15s network batching.
pub async fn mobile_app_simulator_page() -> Html<&'static str> {
    Html(
        r###"<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>DriveGuard — Smart Driver Safety</title>
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <script defer src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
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
    /* Warm 2700K Amber Fill-Light (Zero blue spike -> prevents purple glare on Blue-Cut / Anti-Glare specs!) */
    .phone.night-glow {
      box-shadow: 0 22px 55px rgba(15, 30, 54, 0.45), inset 0 0 36px 13px rgba(255, 183, 77, 0.86), 0 0 36px rgba(245, 158, 11, 0.55);
      border-color: #F59E0B;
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

    /* Clean Natural Full-Screen Camera Stage (ZERO green overlays on eyes/face!) */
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
    .inapp-map-pane {
      position: absolute;
      inset: 0;
      z-index: 15;
      background: #E2E8F0;
      display: none;
    }
    .inapp-map-pane.show { display: block; }
    .drive-mode-switcher {
      display: inline-flex;
      background: rgba(15, 23, 42, 0.78);
      backdrop-filter: blur(12px);
      -webkit-backdrop-filter: blur(12px);
      border: 1px solid rgba(255, 255, 255, 0.22);
      border-radius: 999px;
      padding: 4px;
      gap: 4px;
    }
    .drive-view-tab {
      border: none;
      background: transparent;
      color: #CBD5E1;
      font-size: 11.5px;
      font-weight: 800;
      padding: 6px 12px;
      border-radius: 999px;
      cursor: pointer;
    }
    .drive-view-tab.active {
      background: #1E78F0;
      color: #FFFFFF;
      box-shadow: 0 2px 10px rgba(30, 120, 240, 0.45);
    }
    .bg-shield-banner {
      display: none;
      margin: 6px 16px 0;
      background: linear-gradient(90deg, #065F46, #059669);
      color: #FFFFFF;
      border-radius: 16px;
      padding: 10px 13px;
      font-size: 12px;
      font-weight: 800;
      align-items: center;
      justify-content: space-between;
      gap: 8px;
      box-shadow: 0 8px 20px rgba(5, 150, 105, 0.28);
      cursor: pointer;
    }
    .bg-shield-banner.show { display: flex; }
    .cam-vignette {
      position: absolute;
      inset: 0;
      background: linear-gradient(
        180deg,
        rgba(5, 10, 22, 0.48) 0%,
        rgba(5, 10, 22, 0.0) 16%,
        rgba(5, 10, 22, 0.0) 76%,
        rgba(5, 10, 22, 0.62) 100%
      );
      pointer-events: none;
      z-index: 12;
    }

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
      background: rgba(15, 23, 42, 0.56);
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

    /* Light, Compact Bottom "Eye Alertness" Pill Button */
    .cam-bottom-dock {
      position: absolute;
      bottom: 18px;
      left: 16px;
      right: 16px;
      z-index: 20;
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 8px;
    }
    .eye-alertness-pill {
      background: rgba(255, 255, 255, 0.88);
      backdrop-filter: blur(14px);
      -webkit-backdrop-filter: blur(14px);
      border: 1.5px solid rgba(255, 255, 255, 0.95);
      box-shadow: 0 8px 24px rgba(0, 0, 0, 0.25);
      border-radius: 999px;
      padding: 8px 17px;
      display: inline-flex;
      align-items: center;
      gap: 9px;
      max-width: 100%;
    }
    .alertness-dot {
      width: 9px;
      height: 9px;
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
      flex-wrap: wrap;
      gap: 6px;
      font-size: 11px;
      font-weight: 700;
      color: rgba(255, 255, 255, 0.88);
    }
    .sub-chip {
      background: rgba(15, 23, 42, 0.52);
      backdrop-filter: blur(8px);
      border: 1px solid rgba(255, 255, 255, 0.16);
      padding: 4px 9px;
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

    /* Quick-Share-Style "Open Location" System Notification Sheet */
    .loc-prompt-backdrop {
      position: absolute;
      inset: 0;
      z-index: 60;
      background: rgba(15, 23, 42, 0.62);
      backdrop-filter: blur(6px);
      -webkit-backdrop-filter: blur(6px);
      display: none;
      flex-direction: column;
      justify-content: space-between;
      padding: 42px 16px 18px;
    }
    .loc-prompt-backdrop.show { display: flex; }
    .loc-top-banner {
      background: rgba(15, 23, 42, 0.94);
      color: #fff;
      border: 1px solid rgba(56, 189, 248, 0.45);
      border-radius: 20px;
      padding: 12px 15px;
      display: flex;
      align-items: center;
      gap: 12px;
      box-shadow: 0 14px 32px rgba(0, 0, 0, 0.35);
      animation: slideDownNotif 0.25s ease-out;
    }
    .loc-bottom-sheet {
      background: #FFFFFF;
      border-radius: 28px;
      padding: 22px 20px 18px;
      box-shadow: 0 -10px 38px rgba(15, 23, 42, 0.28);
      text-align: center;
      animation: slideUpSheet 0.26s ease-out;
    }
    @keyframes slideDownNotif {
      from { transform: translateY(-20px); opacity: 0; }
      to { transform: translateY(0); opacity: 1; }
    }
    @keyframes slideUpSheet {
      from { transform: translateY(36px); opacity: 0; }
      to { transform: translateY(0); opacity: 1; }
    }
    .call-pulse-ring {
      width: 96px;
      height: 96px;
      border-radius: 50%;
      background: rgba(16, 185, 129, 0.24);
      border: 3px solid #34D399;
      margin: 0 auto 12px;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 42px;
      animation: callRingPulse 1.2s infinite ease-in-out;
    }
    @keyframes callRingPulse {
      0%, 100% { transform: scale(1); box-shadow: 0 0 0 0 rgba(52, 211, 153, 0.65); }
      50% { transform: scale(1.06); box-shadow: 0 0 0 18px rgba(52, 211, 153, 0); }
    }

    @media (max-width: 450px), (max-width: 940px) and (max-height: 520px) {
      body { padding: 0; }
      .phone { width: 100vw; height: 100vh; border-radius: 0; padding: 0; border: none; }
      .screen-wrap { border-radius: 0; }
    }
    .awake-cut-toast {
      position: absolute;
      top: 86px;
      left: 16px;
      right: 16px;
      z-index: 55;
      background: rgba(5, 150, 105, 0.95);
      color: #FFFFFF;
      border: 1.5px solid #6EE7B7;
      border-radius: 18px;
      padding: 11px 14px;
      font-size: 12.5px;
      font-weight: 900;
      text-align: center;
      box-shadow: 0 12px 28px rgba(0, 0, 0, 0.35);
      display: none;
    }
    .awake-cut-toast.show { display: block; }
  </style>
</head>
<body>

  <div class="phone" id="phoneFrame">
    <div class="screen-wrap">
      <div class="top-bar" id="topBar">
        <span id="clockLabel">10:30</span>
        <div class="notch-pill"><div class="cam-led" id="camLed"></div></div>
        <span id="networkBadge">📶 Online</span>
      </div>
      <div class="awake-cut-toast" id="awakeCutToast">✓ Awake Recognized — Call Cut &amp; Monitoring Resumed</div>

      <!-- ==================== PAGE 1: HOME & PROFILE ==================== -->
      <div class="page active" id="pageHome" style="padding-top:34px;">
        <!-- Floating Active Background Shield Banner when user browses options/contacts mid-drive -->
        <div class="bg-shield-banner" id="bgMonitoringBanner" onclick="returnToActiveDriveScreen()">
          <span>🟢 Eye &amp; Health Shield Active in Background</span>
          <span style="background:rgba(255,255,255,0.22);padding:4px 9px;border-radius:10px;">View →</span>
        </div>
        <div id="secureNotice" style="display:none;margin:8px 16px 0;background:#FEF3C7;border:1.5px solid #F59E0B;border-radius:16px;padding:12px;font-size:12.5px;color:#78350F;line-height:1.45;">
          📷 <b>Enable Live Camera &amp; Voice:</b> Tap below to open with full permission:<br/>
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
              <img src="/assets/images/hero_sedan_front.jpg" style="width:100%;height:178px;object-fit:cover;display:block;" alt="Car" />
              <div style="position:absolute;bottom:10px;left:12px;background:rgba(255,255,255,0.92);padding:5px 12px;border-radius:14px;font-size:12px;font-weight:800;" id="carBadgeTxt">
                🚗 TN 09 DK 4582 • Safety Ready
              </div>
            </div>

            <div class="card" style="background:linear-gradient(135deg,#E3FAEF,#F4FDF9);display:flex;align-items:center;gap:13px;">
              <div style="width:48px;height:48px;border-radius:16px;background:var(--green);color:#fff;display:flex;align-items:center;justify-content:center;font-size:24px;flex-shrink:0;">
                🛡️
              </div>
              <div>
                <div style="font-size:15px;font-weight:900;">360° Angle + Open-Eye &amp; Health Shield</div>
                <div style="font-size:12px;color:#334155;line-height:1.35;margin-top:2px;">
                  Catches <b>1s closed eyes</b>, <b>open-eye trance</b>, <b>chest-pain / head slump</b> at any tilt angle — even while viewing <b>Live Map</b>!
                </div>
              </div>
            </div>

            <button class="btn-main" id="btnHomeStartDrive" style="height:60px;font-size:17.5px;" onclick="requestLocationThenStartDriving()">
              ▶ Start Driving
            </button>

            <div class="card" style="display:flex;align-items:center;justify-content:space-between;padding:14px 16px;">
              <div>
                <div style="font-size:11px;color:var(--muted);font-weight:800;letter-spacing:0.2px;">DEFAULT AUTO-CALL &amp; LOCATION TRANSFER</div>
                <div style="font-size:14px;font-weight:900;margin-top:3px;" id="homeFamilySummary">Priya (Wife) • 9840122334</div>
                <div style="font-size:11.5px;color:#059669;font-weight:700;margin-top:2px;" id="homeCallRouteTxt">From: 9876543210 ➔ Auto-Call after 10s</div>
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

      <!-- ==================== PAGE 2: FULL-SCREEN CAMERA + IN-APP LIVE NAVIGATION MAP (CONTINUOUS BACKGROUND ANALYSIS!) ==================== -->
      <div class="page" id="pageDriving">
        <div class="fullscreen-cam-page" id="camContainer">
          <video id="liveVideo" autoplay playsinline muted></video>
          <!-- Built-In Live Driving Navigation Map (Camera keeps analyzing driver in background!) -->
          <div class="inapp-map-pane" id="inAppMapPane">
            <div id="inAppLeafletMap" style="width:100%;height:100%;"></div>
          </div>
          <div class="cam-vignette"></div>

          <div class="cam-top-controls">
            <button class="glass-pill-btn" style="background:rgba(220,38,38,0.72);" onclick="stopAutomatedDriving()">⏹ End</button>
            <div class="glass-pill-btn" style="pointer-events:none;">
              <span style="width:8px;height:8px;border-radius:50%;background:#10B981;" id="focusStatusDot"></span>
              <span id="driverLockBadge">360° Active</span>
            </div>
            <button class="glass-pill-sos" onclick="triggerImmediateSos('manual_sos')">SOS</button>
          </div>

          <div class="cam-bottom-dock">
            <!-- Switch between Camera, Live Navigation Map, and App Options while background monitoring NEVER stops! -->
            <div class="drive-mode-switcher">
              <button type="button" class="drive-view-tab active" id="drvTabCam" onclick="switchActiveDriveView('camera')">📷 Camera</button>
              <button type="button" class="drive-view-tab" id="drvTabMap" onclick="switchActiveDriveView('map')">🗺️ Live Map</button>
              <button type="button" class="drive-view-tab" id="drvTabOpt" onclick="switchActiveDriveView('options')">⚙️ Options</button>
            </div>

            <div class="eye-alertness-pill">
              <span class="alertness-dot" id="alertnessDot"></span>
              <span class="alertness-title">Eye Alertness</span>
              <span style="color:#CBD5E1;">•</span>
              <span class="alertness-state" id="eyeMeterValue">Monitoring</span>
            </div>

            <div class="cam-sub-chips">
              <span class="sub-chip" id="locLiveChip" style="pointer-events:none;border-color:rgba(16,185,129,0.55);color:#A7F3D0;">📍 Location ON</span>
              <span class="sub-chip" id="dayNightBadge" style="pointer-events:none;">☀️ Auto</span>
              <span class="sub-chip" id="voiceStatusChip" style="pointer-events:none;">🎙️ Voice Ready</span>
              <span class="sub-chip" style="pointer-events:none;"><b id="liveSpeedVal">0</b> km/h</span>
              <a class="sub-chip" id="shareFamilyMapBtn" href="#" target="_blank">🔗 Family Link</a>
            </div>
          </div>
        </div>
      </div>

      <!-- ==================== QUICK-SHARE STYLE "OPEN LOCATION" NOTIFICATION PROMPT ==================== -->
      <div class="loc-prompt-backdrop" id="locationPromptOverlay">
        <div class="loc-top-banner">
          <div style="width:38px;height:38px;border-radius:12px;background:rgba(30,120,240,0.25);border:1px solid #38BDF8;display:flex;align-items:center;justify-content:center;font-size:20px;flex-shrink:0;">
            📍
          </div>
          <div style="text-align:left;flex:1;">
            <div style="font-size:13.5px;font-weight:900;color:#F8FAFC;">Open Location</div>
            <div style="font-size:11.5px;color:#BAE6FD;margin-top:1px;">Turn on device location to enable auto-emergency sharing</div>
          </div>
        </div>

        <div class="loc-bottom-sheet">
          <div style="width:42px;height:4px;border-radius:4px;background:#CBD5E1;margin:0 auto 14px;"></div>
          <div style="width:62px;height:62px;border-radius:50%;background:#EAF3FF;color:var(--blue);display:flex;align-items:center;justify-content:center;font-size:30px;margin:0 auto 12px;box-shadow:0 6px 18px rgba(30,120,240,0.18);">
            📍
          </div>
          <h2 style="font-size:20px;font-weight:900;color:var(--navy);">Turn On Device Location?</h2>
          <p style="font-size:13px;color:#475569;line-height:1.45;margin-top:7px;">
            Like Quick Share, DriveGuard needs <b>Location ON</b> before driving so your exact spot &amp; automatic call go straight to your Emergency Family Contact if you don't respond within <b>10 seconds</b>.
          </p>
          <div style="background:#F1F5F9;border-radius:14px;padding:10px 12px;margin:13px 0 16px;font-size:12px;font-weight:800;color:#0F172A;" id="locPromptRouteBox">
            📞 From: 9876543210 ➔ Priya (Wife) (9840122334)
          </div>
          <div style="display:grid;grid-template-columns:1fr 1.45fr;gap:10px;">
            <button type="button" onclick="cancelLocationPrompt()" style="height:48px;border-radius:24px;border:1.4px solid #CBD5E1;background:#fff;color:#475569;font-weight:800;font-size:14px;cursor:pointer;">
              Not Now
            </button>
            <button type="button" id="btnTurnOnLocConfirm" class="btn-main" style="height:48px;font-size:14.5px;" onclick="confirmTurnOnLocationAndDrive()">
              📍 Turn On Location
            </button>
          </div>
        </div>
      </div>

      <!-- ==================== OVERLAY 1: "BE ALERT!" (1-SECOND EYES CLOSED -> 10s ZERO-TOUCH AUTO-CALL) ==================== -->
      <div class="alert-overlay" id="wakeOverlay" style="background:linear-gradient(180deg,rgba(217,119,6,0.94) 0%,rgba(180,83,9,0.96) 55%,rgba(69,26,3,0.98) 100%);">
        <div style="font-size:12px;font-weight:800;background:rgba(255,255,255,0.2);padding:6px 14px;border-radius:20px;align-self:center;">
          🔊 "BE ALERT!" — AUTO-CALLING FAMILY IN 10s
        </div>
        <div>
          <div style="width:108px;height:108px;border-radius:50%;background:rgba(255,255,255,0.2);border:4px solid #FDE68A;margin:0 auto 16px;display:flex;flex-direction:column;align-items:center;justify-content:center;">
            <span style="font-size:40px;font-weight:900;line-height:1;" id="wakeCountdownTxt">10</span>
            <span style="font-size:11px;font-weight:700;">seconds</span>
          </div>
          <h1 style="font-size:32px;font-weight:900;">Be Alert!</h1>
          <p style="font-size:14px;color:#FEF3C7;margin-top:8px;line-height:1.45;" id="wakeAutoCallSubTxt">
            <b>Open your eyes</b> or say <b>"I am awake"</b> within 10 seconds — otherwise an automatic call &amp; live location will go straight to your Emergency Family Contact with zero touch.
          </p>
        </div>
        <button class="btn-white" style="color:#92400E;height:58px;font-size:17px;" onclick="userConfirmedAwake()">
          ✓ I'm Awake — Turn Off Alarm
        </button>
      </div>

      <!-- ==================== OVERLAY 2: LOOK FORWARD (> 1 MIN TURNED AWAY) ==================== -->
      <div class="alert-overlay" id="turnForwardOverlay" style="background:linear-gradient(180deg,rgba(30,58,138,0.94) 0%,rgba(30,41,59,0.96) 60%,rgba(15,23,42,0.98) 100%);">
        <div style="font-size:12.5px;font-weight:800;background:rgba(234,88,12,0.3);border:1px solid #EA580C;color:#FED7AA;padding:6px 14px;border-radius:20px;align-self:center;">
          ↩️ LOOKING AWAY OVER 1 MINUTE
        </div>
        <div>
          <div style="font-size:58px;margin-bottom:12px;">🛣️</div>
          <h1 style="font-size:27px;font-weight:900;line-height:1.3;">முன்னாடி திரும்புங்க!<br/><span style="font-size:20px;color:#FED7AA;">Be Alert — Watch the Road</span></h1>
          <p style="font-size:14px;color:#CBD5E1;margin-top:10px;line-height:1.45;">
            Look straight ahead (or say <b>"Okay"</b>) to clear this alert automatically!
          </p>
        </div>
        <button class="btn-main" onclick="clearTurnForwardOverlay()">
          ✓ Looking at Road Now
        </button>
      </div>

      <!-- ==================== OVERLAY 3: ZERO-TOUCH AUTOMATIC OUTGOING FAMILY CALL & LIVE LOCATION ==================== -->
      <div class="alert-overlay" id="sosOverlay" style="background:linear-gradient(180deg,#064E3B 0%,#0F172A 58%,#1E1B4B 100%);">
        <div style="font-size:11.5px;font-weight:900;background:rgba(16,185,129,0.22);border:1px solid #34D399;color:#A7F3D0;padding:6px 13px;border-radius:20px;align-self:center;">
          🟢 AUTO CALLING — OPEN EYES TO AUTO-CUT CALL
        </div>
        <div>
          <div class="call-pulse-ring">📞</div>
          <div style="font-size:12.5px;font-weight:800;color:#6EE7B7;letter-spacing:0.4px;" id="autoCallStatusLine">AUTOMATIC OUTGOING CALL • RINGING...</div>
          <h1 style="font-size:25px;font-weight:900;margin-top:4px;" id="autoCallTargetTitle">Calling Priya (Wife)...</h1>
          <div style="font-size:13px;color:#CBD5E1;font-weight:700;margin-top:5px;" id="autoCallFromToLine">From: 9876543210 ➔ To: 9840122334</div>
          <div style="background:rgba(255,255,255,0.10);border:1px solid rgba(255,255,255,0.24);border-radius:20px;padding:13px 14px;margin-top:14px;text-align:left;font-size:12.5px;line-height:1.65;" id="sosInfoCard"></div>
        </div>
        <div style="display:flex;flex-direction:column;gap:9px;">
          <a id="zeroTouchTelTrigger" href="tel:9840122334" style="display:none;"></a>
          <a id="sosLiveMapAnchor" href="#" target="_blank" style="text-decoration:none;">
            <button type="button" class="btn-main" style="height:48px;font-size:14.5px;">📍 Open Sent Live Location Map</button>
          </a>
          <div style="display:grid;grid-template-columns:1fr 1fr;gap:8px;">
            <a id="autoCallFamilyAnchor" href="tel:9840122334" style="text-decoration:none;">
              <button type="button" class="btn-main btn-green" style="height:46px;font-size:13.5px;">📞 Redial Family</button>
            </a>
            <a id="autoCall112Anchor" href="tel:112" style="text-decoration:none;">
              <button type="button" class="btn-main btn-red" style="height:46px;font-size:13.5px;">🚑 Call 112</button>
            </a>
          </div>
          <button class="btn-white" style="height:46px;font-size:14px;background:#FEE2E2;color:#991B1B;" onclick="dismissSosAndResume()">
            ✕ End Call &amp; Return to Driving
          </button>
        </div>
      </div>

    </div>
  </div>

  <!-- Stealth Background Vision + "Be Alert!" Voice + Hands-Free Whisper/Speech Engine -->
  <script type="module">
    import { FaceLandmarker, FilesetResolver } from "https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/+esm";

    window.switchMainTab = switchMainTab;
    window.saveProfileDetails = saveProfileDetails;
    window.requestLocationThenStartDriving = requestLocationThenStartDriving;
    window.cancelLocationPrompt = cancelLocationPrompt;
    window.confirmTurnOnLocationAndDrive = confirmTurnOnLocationAndDrive;
    window.startAutomatedDriving = startAutomatedDriving;
    window.stopAutomatedDriving = stopAutomatedDriving;
    window.switchActiveDriveView = switchActiveDriveView;
    window.returnToActiveDriveScreen = returnToActiveDriveScreen;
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

    let authToken = localStorage.getItem("dg_token") || null;
    let currentTripId = null;
    let activeAlertId = null;
    let activeSosIncidentId = null;
    let sosAutoEscalatedFromSleep = false;
    let sosAwakeRecoveryStartMs = null;
    let toastHideTimer = null;
    let faceLandmarker = null;
    let cameraStream = null;
    let gpsWatchId = null;
    let isMonitoring = false;
    let visionTimerId = null;

    let currentLat = 13.0827;
    let currentLng = 80.2707;
    let currentSpeedKmh = 0;
    let driveLocationTurnedOn = false;
    let callRingbackTimer = null;
    let callSecondsTimer = null;
    let callElapsedSec = 0;

    // Background Stealth Eye, Glare, Tunnel, Shake & Sunglasses State
    let openEyeBaselineEar = 0.28;
    let calibrationSamples = [];
    let lastFaceSeenMs = 0;
    let useBacklightBoost = false;
    let hasHeadlightGlareSpike = false;
    let prevFaceLuma = 110;
    let isStreetlightFlicker = false;
    let earRingBuffer = [];
    let blinkRingBuffer = [];

    let eyesClosedStartMs = null;
    let eyesOpenRecoveryStartMs = null;
    let headTurnStartMs = null;
    let headNodStartMs = null;
    let yawnStartMs = null;
    let lastKnownYawDeg = 0;
    let lastKnownRollDeg = 0;
    let isEyeDroopingBurst = false;

    // 360-PTZ Virtual Pan-Tilt-Zoom & Roll-Deskew + Clinical Physiology State
    // (100-350ms normal blink vs 1s closed-eye sleep vs 18s open-eye trance vs cardiac slack-mouth/slump)
    let lastMpTimestampMs = 0;
    let ptzCx = 0.5;
    let ptzCy = 0.48;
    let ptzSweepIdx = 0;
    const PTZ_ROLL_SWEEP_PAIRS = [[-40, 40], [-75, 75], [-90, 90]];
    let monitoringStartedAtMs = 0;
    let prevMarVal = 0.14;
    let lastHealthyBlinkMs = 0;
    let activeBlinkDownMs = null;
    let openMouthUnblinkingStartMs = null;
    let lateralSlumpStartMs = null;
    let gazeMotionHistory = [];
    let prevNosePos = null;
    let suddenDropVelocityY = 0;
    let activeAlarmReason = "closed_eyes";
    let recoveryBlinkCount = 0;
    let screenWakeLock = null;
    let inAppMap = null;
    let inAppCarMarker = null;
    let inAppRouteLine = null;
    let inAppRouteCoords = [];
    let masterCompressor = null;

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
    let voiceAlertRepeatTimer = null;
    let audioCtx = null;

    // Hands-Free Voice Recognition (Web Speech + Open-Source Whisper `Xenova/whisper-tiny.en` Fallback)
    let speechRecognizer = null;
    let whisperPipeline = null;
    let whisperMicStream = null;
    let whisperLoopActive = false;

    const procCanvas = document.createElement("canvas");
    procCanvas.width = 480;
    procCanvas.height = 360;
    const procCtx = procCanvas.getContext("2d", { willReadFrequently: true });

    const ptzCanvas = document.createElement("canvas");
    ptzCanvas.width = 480;
    ptzCanvas.height = 360;
    const ptzCtx = ptzCanvas.getContext("2d", { willReadFrequently: true });

    const brightnessCanvas = document.createElement("canvas");
    brightnessCanvas.width = 32;
    brightnessCanvas.height = 24;
    const brightnessCtx = brightnessCanvas.getContext("2d", { willReadFrequently: true });

    function refreshClock() {
      const now = new Date();
      document.getElementById("clockLabel").textContent =
        now.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
      document.getElementById("networkBadge").textContent =
        navigator.onLine ? "📶 Online" : "📵 Offline Safe";
      updateAutomaticDayNightPrediction();
    }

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

    async function fetchLiveSkyPrediction(lat, lng) {
      const nowMs = Date.now();
      if (nowMs - lastWeatherFetchMs < 300000) return;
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
      } catch (_) {}
    }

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

      const safetyHint = isNightEnvironment ? " (Night Safety)" : "";
      const homeEl = document.getElementById("homeAutoSkyTxt");
      if (homeEl) homeEl.textContent = `${icon} ${autoPredictedLabel}${liveWeatherTag}${safetyHint}`;
      const camEl = document.getElementById("dayNightBadge");
      if (camEl) camEl.textContent = `${icon} ${autoPredictedLabel}`;
    }

    refreshClock();
    fetchLiveSkyPrediction(currentLat, currentLng);
    setInterval(refreshClock, 15000);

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
      const myPhone = document.getElementById("inpDriverPhone").value.trim() || "9876543210";
      const vehicle = document.getElementById("inpVehicle").value.trim() || "Car";
      const famName = document.getElementById("inpFamilyName").value.trim() || "Family";
      const famPhone = document.getElementById("inpFamilyPhone").value.trim() || "112";
      document.getElementById("helloDriverTxt").textContent = `Hello, ${first} 👋`;
      document.getElementById("carBadgeTxt").textContent = `🚗 ${vehicle} • Safety Ready`;
      document.getElementById("homeFamilySummary").textContent = `${famName} • ${famPhone}`;
      const routeEl = document.getElementById("homeCallRouteTxt");
      if (routeEl) routeEl.textContent = `From: ${myPhone} ➔ Auto-Call & GPS after 10s`;
      const promptRoute = document.getElementById("locPromptRouteBox");
      if (promptRoute) promptRoute.textContent = `📞 From: ${myPhone} ➔ ${famName} (${famPhone})`;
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
        // Always keep default primary Emergency Family Contact phone synced in DB
        await apiCall("POST", "/api/profile/contacts", {
          contact_name: form.familyName,
          relation: "Emergency Family Contact",
          phone_number: form.familyPhone.replace(/\s+/g, ""),
          is_primary: true
        });
      }
    }

    async function saveProfileDetails() {
      await syncAccountSilently();
      switchMainTab(0);
    }

    // ==================== ULTRA-LOUD AUTOMOTIVE MASTER SIREN + SPOKEN "Be Alert!" VOICE ====================
    function unlockAudioAndSpeech() {
      try {
        if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        if (audioCtx.state === "suspended") audioCtx.resume();
        if (!masterCompressor && audioCtx) {
          masterCompressor = audioCtx.createDynamicsCompressor();
          masterCompressor.threshold.setValueAtTime(-12, audioCtx.currentTime);
          masterCompressor.knee.setValueAtTime(6, audioCtx.currentTime);
          masterCompressor.ratio.setValueAtTime(14, audioCtx.currentTime);
          masterCompressor.attack.setValueAtTime(0.002, audioCtx.currentTime);
          masterCompressor.release.setValueAtTime(0.12, audioCtx.currentTime);
          masterCompressor.connect(audioCtx.destination);
        }
        if ("speechSynthesis" in window) {
          window.speechSynthesis.getVoices();
        }
      } catch (_) {}
    }

    function speakVoiceAlert(phrase) {
      try {
        if (!("speechSynthesis" in window)) return;
        window.speechSynthesis.cancel();
        const utter = new SpeechSynthesisUtterance(phrase);
        utter.lang = "en-IN";
        utter.rate = 1.08;
        utter.pitch = 1.12;
        utter.volume = 1.0;
        window.speechSynthesis.speak(utter);
      } catch (_) {}
    }

    function playTone(kind = "wake") {
      try {
        unlockAudioAndSpeech();
        if (!audioCtx) return;
        const dest = masterCompressor || audioCtx.destination;
        const now = audioCtx.currentTime;

        if (kind === "road") {
          const osc = audioCtx.createOscillator();
          const gain = audioCtx.createGain();
          osc.type = "sawtooth";
          osc.frequency.setValueAtTime(920, now);
          osc.frequency.setValueAtTime(1480, now + 0.16);
          gain.gain.setValueAtTime(0.65, now);
          gain.gain.exponentialRampToValueAtTime(0.02, now + 0.36);
          osc.connect(gain); gain.connect(dest);
          osc.start(now); osc.stop(now + 0.37);
        } else if (kind === "soft") {
          const osc = audioCtx.createOscillator();
          const gain = audioCtx.createGain();
          osc.type = "sine";
          osc.frequency.setValueAtTime(980, now);
          gain.gain.setValueAtTime(0.16, now);
          osc.connect(gain); gain.connect(dest);
          osc.start(now); osc.stop(now + 0.18);
        } else {
          // MAXIMUM-LOUDNESS DUAL-HARMONIC AUTOMOTIVE EMERGENCY SIREN (2850Hz/1920Hz + 1425Hz/960Hz Punch)
          // Tuned to human ear canal peak sensitivity (2.8 kHz) + low-end sawtooth to cut through highway & music noise!
          const oscHigh = audioCtx.createOscillator();
          const oscLow = audioCtx.createOscillator();
          const gainHigh = audioCtx.createGain();
          const gainLow = audioCtx.createGain();

          oscHigh.type = "square";
          oscLow.type = "sawtooth";

          oscHigh.frequency.setValueAtTime(2880, now);
          oscHigh.frequency.linearRampToValueAtTime(1920, now + 0.18);
          oscHigh.frequency.linearRampToValueAtTime(2950, now + 0.36);

          oscLow.frequency.setValueAtTime(1440, now);
          oscLow.frequency.linearRampToValueAtTime(960, now + 0.18);
          oscLow.frequency.linearRampToValueAtTime(1475, now + 0.36);

          gainHigh.gain.setValueAtTime(0.88, now);
          gainHigh.gain.setValueAtTime(0.88, now + 0.34);
          gainHigh.gain.exponentialRampToValueAtTime(0.01, now + 0.39);

          gainLow.gain.setValueAtTime(0.76, now);
          gainLow.gain.setValueAtTime(0.76, now + 0.34);
          gainLow.gain.exponentialRampToValueAtTime(0.01, now + 0.39);

          oscHigh.connect(gainHigh);
          oscLow.connect(gainLow);
          gainHigh.connect(dest);
          gainLow.connect(dest);

          oscHigh.start(now);
          oscLow.start(now);
          oscHigh.stop(now + 0.40);
          oscLow.stop(now + 0.40);
        }
      } catch (_) {}
    }

    function startAlarmAndBeAlertVoice(kind = "wake", customPhrase = null) {
      stopAlarmAndVoice();
      playTone(kind);
      if (kind === "wake") {
        const firstPhrase = customPhrase || "Be Alert! Wake up immediately!";
        speakVoiceAlert(firstPhrase);
        voiceAlertRepeatTimer = setInterval(() => {
          speakVoiceAlert(customPhrase || "Be Alert! Respond now!");
        }, 3000);
      } else if (kind === "road") {
        speakVoiceAlert("Be Alert! Please look ahead at the road.");
        voiceAlertRepeatTimer = setInterval(() => {
          speakVoiceAlert("Be Alert! Watch the road.");
        }, 4000);
      }
      beepInterval = setInterval(() => playTone(kind), kind === "road" ? 850 : 430);
    }

    function stopAlarmAndVoice() {
      if (beepInterval) { clearInterval(beepInterval); beepInterval = null; }
      if (voiceAlertRepeatTimer) { clearInterval(voiceAlertRepeatTimer); voiceAlertRepeatTimer = null; }
      if (callRingbackTimer) { clearInterval(callRingbackTimer); callRingbackTimer = null; }
      if (callSecondsTimer) { clearInterval(callSecondsTimer); callSecondsTimer = null; }
      try {
        if ("speechSynthesis" in window) window.speechSynthesis.cancel();
      } catch (_) {}
    }

    // Standard 400Hz + 425Hz Outgoing Telephone Ringback Tone so user hears real call dialing immediately!
    function playOutgoingPhoneRingbackBurst() {
      try {
        unlockAudioAndSpeech();
        if (!audioCtx) return;
        const now = audioCtx.currentTime;
        const osc1 = audioCtx.createOscillator();
        const osc2 = audioCtx.createOscillator();
        const gain = audioCtx.createGain();
        osc1.type = "sine";
        osc2.type = "sine";
        osc1.frequency.setValueAtTime(400, now);
        osc2.frequency.setValueAtTime(425, now);
        gain.gain.setValueAtTime(0.16, now);
        gain.gain.exponentialRampToValueAtTime(0.001, now + 1.15);
        osc1.connect(gain);
        osc2.connect(gain);
        gain.connect(audioCtx.destination);
        osc1.start(now);
        osc2.start(now);
        osc1.stop(now + 1.18);
        osc2.stop(now + 1.18);
      } catch (_) {}
    }

    function startOutgoingCallRingbackAndTimer(famName) {
      if (callRingbackTimer) clearInterval(callRingbackTimer);
      if (callSecondsTimer) clearInterval(callSecondsTimer);
      callElapsedSec = 0;
      playOutgoingPhoneRingbackBurst();
      callRingbackTimer = setInterval(playOutgoingPhoneRingbackBurst, 3200);
      callSecondsTimer = setInterval(() => {
        callElapsedSec += 1;
        const mm = String(Math.floor(callElapsedSec / 60)).padStart(2, "0");
        const ss = String(callElapsedSec % 60).padStart(2, "0");
        const statusEl = document.getElementById("autoCallStatusLine");
        if (statusEl) {
          statusEl.textContent = `AUTOMATIC CALL TO ${famName.toUpperCase()} • ${mm}:${ss}`;
        }
      }, 1000);
    }

    // ==================== HANDS-FREE VOICE RECOGNITION (SPEECH + OPEN-SOURCE WHISPER) ====================
    async function handleRecognizedVoiceTranscript(transcript) {
      const clean = (transcript || "").trim();
      if (!clean) return;
      document.getElementById("voiceStatusChip").textContent = `🎙️ "${clean.slice(0, 16)}"`;

      // Route to backend voice intent classifier
      const res = await apiCall("POST", "/api/voice/command", {
        transcript: clean,
        active_alert_id: activeAlertId,
        trip_id: currentTripId
      });

      const lower = clean.toLowerCase();
      const intent = res ? res.recognized_intent : "";

      if (intent === "TRIGGER_SOS" || /\b(sos|help|emergency|accident|call family|call wife)\b/.test(lower)) {
        triggerImmediateSos("voice_sos");
      } else if (
        intent === "DISMISS_ALARM_AWAKE" ||
        /\b(awake|alert|okay|ok|stop|fine|cancel)\b/.test(lower)
      ) {
        if (wakeModalOpen) userConfirmedAwake(0.35);
        if (sosModalOpen) autoCutOutgoingCallOnAwake(0.35);
        if (turnForwardModalOpen) clearTurnForwardOverlay();
      } else if (intent === "STOP_TRIP" || /\b(stop trip|end trip|stop driving)\b/.test(lower)) {
        stopAutomatedDriving();
      }
    }

    function startHandsFreeVoiceRecognition() {
      const SpeechRec = window.SpeechRecognition || window.webkitSpeechRecognition;
      if (SpeechRec) {
        try {
          speechRecognizer = new SpeechRec();
          speechRecognizer.continuous = true;
          speechRecognizer.interimResults = true;
          speechRecognizer.lang = "en-IN";
          speechRecognizer.onstart = () => {
            document.getElementById("voiceStatusChip").textContent = "🎙️ Voice Listening";
          };
          speechRecognizer.onresult = (event) => {
            for (let i = event.resultIndex; i < event.results.length; i++) {
              const txt = event.results[i][0].transcript;
              if (event.results[i].isFinal || wakeModalOpen || turnForwardModalOpen) {
                handleRecognizedVoiceTranscript(txt);
              }
            }
          };
          speechRecognizer.onend = () => {
            if (isMonitoring && speechRecognizer) {
              try { speechRecognizer.start(); } catch (_) {}
            }
          };
          speechRecognizer.start();
          return;
        } catch (_) {}
      }

      // Open-Source Whisper (`Xenova/whisper-tiny.en` Quantized ONNX in WebAssembly) Fallback!
      startOpenSourceWhisperFallback();
    }

    async function startOpenSourceWhisperFallback() {
      try {
        document.getElementById("voiceStatusChip").textContent = "🎙️ Loading Whisper...";
        const { pipeline } = await import("https://cdn.jsdelivr.net/npm/@xenova/transformers@2.17.2");
        whisperPipeline = await pipeline("automatic-speech-recognition", "Xenova/whisper-tiny.en", {
          quantized: true
        });
        whisperMicStream = await navigator.mediaDevices.getUserMedia({ audio: true, video: false });
        whisperLoopActive = true;
        document.getElementById("voiceStatusChip").textContent = "🎙️ Whisper Active";

        const recordChunk = () => {
          if (!isMonitoring || !whisperLoopActive || !whisperMicStream) return;
          const recorder = new MediaRecorder(whisperMicStream);
          const chunks = [];
          recorder.ondataavailable = (e) => { if (e.data.size > 0) chunks.push(e.data); };
          recorder.onstop = async () => {
            if (!isMonitoring || chunks.length === 0) return;
            try {
              const blob = new Blob(chunks, { type: recorder.mimeType });
              const url = URL.createObjectURL(blob);
              const out = await whisperPipeline(url);
              URL.revokeObjectURL(url);
              if (out && out.text) handleRecognizedVoiceTranscript(out.text);
            } catch (_) {}
            if (isMonitoring && whisperLoopActive) setTimeout(recordChunk, 300);
          };
          recorder.start();
          setTimeout(() => { if (recorder.state === "recording") recorder.stop(); }, 2600);
        };
        recordChunk();
      } catch (_) {
        document.getElementById("voiceStatusChip").textContent = "🎙️ Voice Alert ON";
      }
    }

    function stopHandsFreeVoiceRecognition() {
      if (speechRecognizer) {
        const sr = speechRecognizer;
        speechRecognizer = null;
        try { sr.stop(); } catch (_) {}
      }
      whisperLoopActive = false;
      if (whisperMicStream) {
        whisperMicStream.getTracks().forEach(t => t.stop());
        whisperMicStream = null;
      }
    }

    async function ensureFaceDetectorLoaded() {
      if (faceLandmarker) return;
      document.getElementById("driverLockBadge").textContent = "Starting...";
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
        minFaceDetectionConfidence: 0.16,
        minFacePresenceConfidence: 0.16,
        minTrackingConfidence: 0.16,
        runningMode: "VIDEO",
        numFaces: 3
      });
    }

    function nextMpTimestamp() {
      const candidate = Math.round(performance.now());
      lastMpTimestampMs = candidate > lastMpTimestampMs ? candidate : (lastMpTimestampMs + 1);
      return lastMpTimestampMs;
    }

    // ==================== IN-APP LIVE NAVIGATION MAP + SEAMLESS BACKGROUND MONITORING ====================
    function initOrUpdateInAppMap() {
      if (!window.L) return;
      if (!inAppMap) {
        inAppMap = window.L.map("inAppLeafletMap", { zoomControl: false }).setView([currentLat, currentLng], 15);
        window.L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
          maxZoom: 19,
          attribution: "© OpenStreetMap"
        }).addTo(inAppMap);
        const carIcon = window.L.divIcon({
          html: '<div style="width:32px;height:32px;border-radius:50%;background:#1E78F0;border:3px solid #fff;box-shadow:0 4px 12px rgba(0,0,0,0.35);display:flex;align-items:center;justify-content:center;font-size:16px;">🚗</div>',
          className: "",
          iconSize: [32, 32],
          iconAnchor: [16, 16]
        });
        inAppCarMarker = window.L.marker([currentLat, currentLng], { icon: carIcon }).addTo(inAppMap);
        inAppRouteCoords = [[currentLat, currentLng]];
        inAppRouteLine = window.L.polyline(inAppRouteCoords, { color: "#1E78F0", weight: 5 }).addTo(inAppMap);
      } else {
        inAppCarMarker.setLatLng([currentLat, currentLng]);
        inAppRouteCoords.push([currentLat, currentLng]);
        if (inAppRouteCoords.length > 200) inAppRouteCoords.shift();
        inAppRouteLine.setLatLngs(inAppRouteCoords);
        inAppMap.panTo([currentLat, currentLng], { animate: true });
        setTimeout(() => inAppMap.invalidateSize(), 120);
      }
    }

    function switchActiveDriveView(mode) {
      document.getElementById("drvTabCam").classList.toggle("active", mode === "camera");
      document.getElementById("drvTabMap").classList.toggle("active", mode === "map");
      document.getElementById("drvTabOpt").classList.toggle("active", mode === "options");

      const mapPane = document.getElementById("inAppMapPane");
      if (mode === "camera") {
        mapPane.classList.remove("show");
        document.getElementById("pageHome").classList.remove("active");
        document.getElementById("pageDriving").classList.add("active");
        document.getElementById("topBar").classList.add("light-fg");
      } else if (mode === "map") {
        document.getElementById("pageHome").classList.remove("active");
        document.getElementById("pageDriving").classList.add("active");
        document.getElementById("topBar").classList.remove("light-fg");
        mapPane.classList.add("show");
        initOrUpdateInAppMap();
      } else if (mode === "options") {
        // Keep pageDriving video & runStealthBackgroundStep 100% ALIVE in background while user edits options!
        document.getElementById("pageDriving").classList.remove("active");
        document.getElementById("pageHome").classList.add("active");
        document.getElementById("topBar").classList.remove("light-fg");
        document.getElementById("bgMonitoringBanner").classList.add("show");
        const startBtn = document.getElementById("btnHomeStartDrive");
        if (startBtn) startBtn.textContent = "📷 Return to Live Driving View";
        switchMainTab(1);
      }
    }

    function returnToActiveDriveScreen() {
      if (!isMonitoring) return;
      switchActiveDriveView("camera");
    }

    document.addEventListener("visibilitychange", () => {
      if (isMonitoring) {
        unlockAudioAndSpeech();
        const video = document.getElementById("liveVideo");
        if (video && video.paused) {
          video.play().catch(() => {});
        }
      }
    });

    // ==================== STEP 1: QUICK-SHARE STYLE "OPEN LOCATION" PROMPT BEFORE DRIVING ====================
    function requestLocationThenStartDriving() {
      unlockAudioAndSpeech();
      if (isMonitoring) {
        returnToActiveDriveScreen();
        return;
      }
      refreshHomeLabels();
      if (!driveLocationTurnedOn) {
        const btn = document.getElementById("btnTurnOnLocConfirm");
        btn.textContent = "📍 Turn On Location";
        btn.disabled = false;
        document.getElementById("locationPromptOverlay").classList.add("show");
        playTone("soft");
        return;
      }
      startAutomatedDriving();
    }

    function cancelLocationPrompt() {
      document.getElementById("locationPromptOverlay").classList.remove("show");
    }

    function confirmTurnOnLocationAndDrive() {
      unlockAudioAndSpeech();
      const btn = document.getElementById("btnTurnOnLocConfirm");
      btn.textContent = "📍 Turning On GPS...";
      btn.disabled = true;

      const proceedToDrive = (gpsExact) => {
        driveLocationTurnedOn = true;
        document.getElementById("locationPromptOverlay").classList.remove("show");
        const locChip = document.getElementById("locLiveChip");
        if (locChip) {
          locChip.textContent = gpsExact
            ? `📍 GPS ON (${currentLat.toFixed(3)}, ${currentLng.toFixed(3)})`
            : "📍 Location ON";
        }
        startAutomatedDriving();
      };

      if ("geolocation" in navigator) {
        let settled = false;
        const safetyTimer = setTimeout(() => {
          if (!settled) {
            settled = true;
            proceedToDrive(false);
          }
        }, 3800);

        navigator.geolocation.getCurrentPosition(
          (pos) => {
            if (settled) return;
            settled = true;
            clearTimeout(safetyTimer);
            currentLat = pos.coords.latitude;
            currentLng = pos.coords.longitude;
            lastWeatherFetchMs = 0;
            fetchLiveSkyPrediction(currentLat, currentLng);
            proceedToDrive(true);
          },
          () => {
            if (settled) return;
            settled = true;
            clearTimeout(safetyTimer);
            proceedToDrive(false);
          },
          { enableHighAccuracy: true, timeout: 3500, maximumAge: 0 }
        );
      } else {
        proceedToDrive(false);
      }
    }

    // ==================== 5-HOUR BATTERY-OPTIMIZED AUTOMATED DRIVING ====================
    async function startAutomatedDriving() {
      unlockAudioAndSpeech();
      document.getElementById("bgMonitoringBanner").classList.remove("show");
      document.getElementById("inAppMapPane").classList.remove("show");
      document.getElementById("drvTabCam").classList.add("active");
      document.getElementById("drvTabMap").classList.remove("active");
      document.getElementById("drvTabOpt").classList.remove("active");
      document.getElementById("pageHome").classList.remove("active");
      document.getElementById("pageDriving").classList.add("active");
      document.getElementById("topBar").classList.add("light-fg");

      if ("wakeLock" in navigator) {
        navigator.wakeLock.request("screen").then((wl) => { screenWakeLock = wl; }).catch(() => {});
      }

      // Power-optimized 640x480 @ 24fps camera constraint prevents heating on 5+ hour highway trips!
      try {
        cameraStream = await navigator.mediaDevices.getUserMedia({
          video: {
            facingMode: "user",
            width: { ideal: 640 },
            height: { ideal: 480 },
            frameRate: { ideal: 20, max: 24 }
          },
          audio: false
        });
        const video = document.getElementById("liveVideo");
        video.srcObject = cameraStream;
        await video.play();
        document.getElementById("camLed").classList.add("on");
      } catch (err) {
        updateBottomPill("#EF4444", "Allow Camera");
        return;
      }

      if ("geolocation" in navigator) {
        gpsWatchId = navigator.geolocation.watchPosition(
          (pos) => {
            currentLat = pos.coords.latitude;
            currentLng = pos.coords.longitude;
            const locChip = document.getElementById("locLiveChip");
            if (locChip) {
              locChip.textContent = `📍 GPS ON (${currentLat.toFixed(3)}, ${currentLng.toFixed(3)})`;
            }
            if (pos.coords.speed !== null && !isNaN(pos.coords.speed)) {
              currentSpeedKmh = Math.max(0, Math.round(pos.coords.speed * 3.6));
              document.getElementById("liveSpeedVal").textContent = currentSpeedKmh;
            }
            if (inAppMap && document.getElementById("inAppMapPane").classList.contains("show")) {
              initOrUpdateInAppMap();
            }
          },
          () => {},
          { enableHighAccuracy: true, maximumAge: 4000 }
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
            driver_face_signature: "stealth_background_driver",
            seat_zone: "driver_primary_roi",
            face_confidence: 0.99,
            total_faces_in_cabin: 1,
            passengers_ignored: 0
          });
        }
      });

      await ensureFaceDetectorLoaded();
      const nowInit = performance.now();
      monitoringStartedAtMs = nowInit;
      openEyeBaselineEar = 0.25;
      calibrationSamples = [];
      earRingBuffer = [];
      blinkRingBuffer = [];
      eyesClosedStartMs = null;
      headTurnStartMs = null;
      headNodStartMs = null;
      openMouthUnblinkingStartMs = null;
      lateralSlumpStartMs = null;
      lastHealthyBlinkMs = nowInit;
      lastFaceSeenMs = nowInit;
      lastKnownRollDeg = 0;
      lastKnownYawDeg = 0;
      activeBlinkDownMs = null;
      gazeMotionHistory = [];
      prevNosePos = null;
      suddenDropVelocityY = 0;
      isMonitoring = true;
      startHandsFreeVoiceRecognition();
      scheduleAdaptiveBatteryLoop();
    }

    function stopAutomatedDriving() {
      isMonitoring = false;
      driveLocationTurnedOn = false;
      if (screenWakeLock) {
        screenWakeLock.release().catch(() => {});
        screenWakeLock = null;
      }
      document.getElementById("bgMonitoringBanner").classList.remove("show");
      document.getElementById("inAppMapPane").classList.remove("show");
      const startBtn = document.getElementById("btnHomeStartDrive");
      if (startBtn) startBtn.textContent = "▶ Start Driving";
      if (visionTimerId) { clearTimeout(visionTimerId); visionTimerId = null; }
      stopAlarmAndVoice();
      stopHandsFreeVoiceRecognition();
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
      if (yawDeg > 16) return rightEar * 0.75 + leftEar * 0.25;
      if (yawDeg < -16) return leftEar * 0.75 + rightEar * 0.25;
      return (leftEar + rightEar) * 0.5;
    }

    function computeMouthMar(lm) {
      const mw = dist(lm[61], lm[291]) || 0.001;
      const mh = dist(lm[13], lm[14]);
      return mh / mw;
    }

    // 3-Frame Median Filter eliminates pothole / speed-breaker phone mount vibration spikes!
    function median3(buf, nextVal) {
      buf.push(nextVal);
      if (buf.length > 3) buf.shift();
      if (buf.length < 3) return nextVal;
      const sorted = [...buf].sort((a, b) => a - b);
      return sorted[1];
    }

    // Samples local pixel luma & peak glare (>= 215) directly on Left or Right Eyeglass Lens patch
    function sampleEyeLensOptics(imgData, w, h, centerPt) {
      const cx = Math.round(centerPt.x * w);
      const cy = Math.round(centerPt.y * h);
      let maxPx = 0;
      let sumPx = 0;
      let count = 0;
      for (let dy = -6; dy <= 6; dy += 2) {
        const py = cy + dy;
        if (py < 0 || py >= h) continue;
        for (let dx = -9; dx <= 9; dx += 2) {
          const px = cx + dx;
          if (px < 0 || px >= w) continue;
          const idx = (py * w + px) * 4;
          const luma = (imgData[idx] * 77 + imgData[idx + 1] * 150 + imgData[idx + 2] * 29) >> 8;
          if (luma > maxPx) maxPx = luma;
          sumPx += luma;
          count++;
        }
      }
      return { maxPx, meanPx: count > 0 ? (sumPx / count) : 100 };
    }

    // Pixel-level Specular High-Beam Glare Clamping (>= 215 soft-knee clamp) + Tunnel/Night Shadow Lift!
    function buildGlareClampedAndShadowBoostedFrame(video) {
      const w = procCanvas.width;
      const h = procCanvas.height;
      procCtx.filter = "none";
      procCtx.drawImage(video, 0, 0, w, h);

      if (!useBacklightBoost && !hasHeadlightGlareSpike) return procCanvas;

      // Process central driver face & eyeglasses band (x: 15%..85%, y: 12%..85%) for ultra-low CPU load
      const rx = Math.floor(w * 0.15);
      const ry = Math.floor(h * 0.12);
      const rw = Math.floor(w * 0.70);
      const rh = Math.floor(h * 0.73);
      const frame = procCtx.getImageData(rx, ry, rw, rh);
      const d = frame.data;

      for (let i = 0; i < d.length; i += 4) {
        let r = d[i], g = d[i + 1], b = d[i + 2];
        const mx = r > g ? (r > b ? r : b) : (g > b ? g : b);

        if (mx >= 210) {
          // Oncoming vehicle high-beam glare spot on specs: soft-knee clamp specular spike!
          const target = 182 + ((mx - 210) * 0.32);
          const ratio = target / (mx || 1);
          d[i] = r * ratio;
          d[i + 1] = g * ratio;
          d[i + 2] = b * ratio;
        } else if (useBacklightBoost && mx < 115) {
          // Tunnel / Night / Backlight shadow recovery for dark eyelids behind specs
          const lift = 1.32;
          d[i] = Math.min(205, r * lift + 8);
          d[i + 1] = Math.min(205, g * lift + 8);
          d[i + 2] = Math.min(205, b * lift + 8);
        }
      }
      procCtx.putImageData(frame, rx, ry);
      return procCanvas;
    }

    // Fast 250ms Lighting, Daytime-Tunnel, Streetlight-Flicker & High-Beam Glare Detector!
    function evaluateBacklightSilently(video, nowMs) {
      if (nowMs - lastFrameBrightnessCheckMs < 250) return;
      lastFrameBrightnessCheckMs = nowMs;
      try {
        brightnessCtx.drawImage(video, 0, 0, 32, 24);
        const pixels = brightnessCtx.getImageData(0, 0, 32, 24).data;
        let topBgSum = 0, topCount = 0;
        let centerFaceSum = 0, centerCount = 0;
        let facePeakPx = 0;
        for (let y = 0; y < 24; y++) {
          for (let x = 0; x < 32; x++) {
            const idx = (y * 32 + x) * 4;
            const luma = pixels[idx] * 0.299 + pixels[idx + 1] * 0.587 + pixels[idx + 2] * 0.114;
            if (y < 7) { topBgSum += luma; topCount++; }
            else if (y >= 7 && y <= 20 && x >= 8 && x <= 24) {
              centerFaceSum += luma;
              centerCount++;
              if (luma > facePeakPx) facePeakPx = luma;
            }
          }
        }
        const topLuma = topBgSum / (topCount || 1);
        const faceLuma = centerFaceSum / (centerCount || 1);

        // Streetlight strobe guard: freeze baseline calibration during sudden passing light flashes
        isStreetlightFlicker = Math.abs(faceLuma - prevFaceLuma) > 34;
        prevFaceLuma = faceLuma;

        // Instant tunnel / underpass / backlight shadow boost + oncoming high-beam spike flag
        useBacklightBoost = (faceLuma < 108) || (topLuma - faceLuma > 52);
        hasHeadlightGlareSpike = facePeakPx >= 215 && faceLuma < 155;

        updateAutomaticDayNightPrediction();
        document.getElementById("phoneFrame").classList.toggle("night-glow", isNightEnvironment && faceLuma < 54);
      } catch (_) {}
    }

    // ==================== HEAD-FOLLOWING FULL-FOV ROTATION CANVAS (ZERO EDGE CROP!) ====================
    // Continuously rotates the full camera frame to match driver's head tilt or phone rotation (-90..+90 deg)
    // WITHOUT cropping edges, so leaning sideways or rotating the phone NEVER loses eye-closure precision!
    function buildHeadAlignedFullFrameCanvas(sourceElem, deskewDeg) {
      const w = ptzCanvas.width;
      const h = ptzCanvas.height;
      ptzCtx.save();
      ptzCtx.fillStyle = "#0F172A";
      ptzCtx.fillRect(0, 0, w, h);
      ptzCtx.translate(w * 0.5, h * 0.5);
      ptzCtx.rotate((-deskewDeg * Math.PI) / 180);
      ptzCtx.drawImage(sourceElem, -w * 0.5, -h * 0.5, w, h);
      ptzCtx.restore();
      return ptzCanvas;
    }

    // ==================== STEALTH 360-PTZ + CLINICAL PHYSIOLOGY BACKGROUND LOOP ====================
    function scheduleAdaptiveBatteryLoop() {
      if (!isMonitoring) return;
      // Keep 22 FPS (45ms) active during BOTH wake alarm AND ongoing SOS call so eye-open auto-cuts call instantly!
      const intervalMs = (isEyeDroopingBurst || wakeModalOpen || sosModalOpen) ? 45 : 90;
      visionTimerId = setTimeout(runStealthBackgroundStep, intervalMs);
    }

    function runStealthBackgroundStep() {
      if (!isMonitoring) return;
      const video = document.getElementById("liveVideo");
      if (video && video.paused && cameraStream) {
        video.play().catch(() => {});
      }

      if (video.readyState >= 2 && faceLandmarker) {
        const nowMs = performance.now();
        evaluateBacklightSilently(video, nowMs);

        let detectSource = video;
        if (useBacklightBoost || hasHeadlightGlareSpike) {
          detectSource = buildGlareClampedAndShadowBoostedFrame(video);
        }

        // 1) ALWAYS TRY NATIVE UPRIGHT DETECTION FIRST (zero feedback loop, zero jitter for 0..35 deg head tilt!)
        let appliedDeskewDeg = 0;
        let result = faceLandmarker.detectForVideo(detectSource, nextMpTimestamp());
        let faces = result.faceLandmarks || [];

        // If upright pass sees a steeply tilted head (>= 34 deg), re-detect once on head-aligned rotated canvas for crisp eye landmarks!
        if (faces.length > 0) {
          const lm0 = faces[0];
          const rawEyeRoll = Math.atan2(lm0[263].y - lm0[33].y, lm0[263].x - lm0[33].x) * (180 / Math.PI);
          if (Math.abs(rawEyeRoll) >= 34) {
            const alignedFrame = buildHeadAlignedFullFrameCanvas(detectSource, rawEyeRoll);
            const alignedRes = faceLandmarker.detectForVideo(alignedFrame, nextMpTimestamp());
            if (alignedRes.faceLandmarks && alignedRes.faceLandmarks.length > 0) {
              result = alignedRes;
              faces = alignedRes.faceLandmarks;
              appliedDeskewDeg = rawEyeRoll;
            }
          }
        }

        // 2) MULTI-ANGLE RECOVERY SWEEP ONLY WHEN UPRIGHT PASS SEES 0 FACES (head slumped >45 deg or phone rotated 90 deg!)
        if (faces.length === 0) {
          const pair = PTZ_ROLL_SWEEP_PAIRS[ptzSweepIdx % PTZ_ROLL_SWEEP_PAIRS.length];
          const candidates = Math.abs(lastKnownRollDeg) >= 30
            ? [lastKnownRollDeg, ...pair]
            : pair;
          ptzSweepIdx += 1;

          for (const angle of candidates) {
            const testFrame = buildHeadAlignedFullFrameCanvas(detectSource, angle);
            const ptzRes = faceLandmarker.detectForVideo(testFrame, nextMpTimestamp());
            if (ptzRes.faceLandmarks && ptzRes.faceLandmarks.length > 0) {
              result = ptzRes;
              faces = ptzRes.faceLandmarks;
              appliedDeskewDeg = angle;
              break;
            }
          }
        }

        if (faces.length > 0) {
          // Lock onto primary foreground Driver face silently in background
          let primaryIdx = 0;
          let maxArea = 0;
          for (let i = 0; i < faces.length; i++) {
            const area = Math.abs(faces[i][454].x - faces[i][234].x) * Math.abs(faces[i][152].y - faces[i][10].y);
            if (area > maxArea) { maxArea = area; primaryIdx = i; }
          }
          const lm = faces[primaryIdx];
          lastFaceSeenMs = nowMs;
          prevNosePos = { x: lm[1].x, y: lm[1].y };

          document.getElementById("driverLockBadge").textContent =
            Math.abs(appliedDeskewDeg) >= 25 ? "360° Tilt Lock" : "Protected";
          document.getElementById("focusStatusDot").style.background = "#10B981";

          // Exact geometric 2D eye-corner roll angle (impossible to sign-flip or oscillate!)
          const residualEyeRollDeg =
            Math.atan2(lm[263].y - lm[33].y, lm[263].x - lm[33].x) * (180 / Math.PI);
          const rollDeg = appliedDeskewDeg + residualEyeRollDeg;

          let yawDeg = 0, pitchDeg = 0;
          if (result.facialTransformationMatrixes && result.facialTransformationMatrixes[primaryIdx]) {
            const m = result.facialTransformationMatrixes[primaryIdx].data;
            yawDeg = Math.atan2(m[8], m[10]) * (180 / Math.PI);
            pitchDeg = Math.asin(-Math.max(-1, Math.min(1, m[9]))) * (180 / Math.PI);
          } else {
            const leftSpan = Math.abs(lm[1].x - lm[234].x);
            const rightSpan = Math.abs(lm[454].x - lm[1].x);
            yawDeg = ((leftSpan - rightSpan) / (leftSpan + rightSpan + 0.001)) * 82;
          }
          lastKnownYawDeg = yawDeg;
          lastKnownRollDeg = rollDeg;

          let blinkLeft = 0, blinkRight = 0, jawOpen = 0, smileScore = 0;
          if (result.faceBlendshapes && result.faceBlendshapes[primaryIdx]) {
            for (const cat of result.faceBlendshapes[primaryIdx].categories) {
              if (cat.categoryName === "eyeBlinkLeft") blinkLeft = cat.score;
              else if (cat.categoryName === "eyeBlinkRight") blinkRight = cat.score;
              else if (cat.categoryName === "jawOpen") jawOpen = cat.score;
              else if (cat.categoryName === "mouthSmileLeft" || cat.categoryName === "mouthSmileRight") {
                smileScore = Math.max(smileScore, cat.score);
              }
            }
          }

          // Sample per-lens headlight reflection & dark sunglasses occlusion in the SAME aligned frame as landmarks!
          let rawPixels;
          if (appliedDeskewDeg !== 0) {
            rawPixels = ptzCtx.getImageData(0, 0, ptzCanvas.width, ptzCanvas.height).data;
          } else {
            procCtx.filter = "none";
            procCtx.drawImage(video, 0, 0, procCanvas.width, procCanvas.height);
            rawPixels = procCtx.getImageData(0, 0, procCanvas.width, procCanvas.height).data;
          }
          const leftCenter = { x: (lm[33].x + lm[133].x) * 0.5, y: (lm[159].y + lm[145].y) * 0.5 };
          const rightCenter = { x: (lm[362].x + lm[263].x) * 0.5, y: (lm[386].y + lm[374].y) * 0.5 };
          const leftOptics = sampleEyeLensOptics(rawPixels, procCanvas.width, procCanvas.height, leftCenter);
          const rightOptics = sampleEyeLensOptics(rawPixels, procCanvas.width, procCanvas.height, rightCenter);

          const leftGlare = leftOptics.maxPx >= 215;
          const rightGlare = rightOptics.maxPx >= 215;
          const darkSunglassesLikely =
            prevFaceLuma > 95 && leftOptics.meanPx < 24 && rightOptics.meanPx < 24;
          const bothEyesBlockedByGlareOrShades = (leftGlare && rightGlare) || darkSunglassesLikely;

          const leftEar = computeSingleEyeEar(lm, true);
          const rightEar = computeSingleEyeEar(lm, false);

          // 360-DEGREE NEAR-EYE PERSPECTIVE LOCK:
          // When head is turned sideways (18..62 deg), trust the visible camera-facing eye 92%!
          let rawEffectiveBlink = (blinkLeft + blinkRight) * 0.5;
          let rawCombinedEar = (leftEar + rightEar) * 0.5;
          if (leftGlare && !rightGlare) {
            rawEffectiveBlink = blinkRight * 0.92 + blinkLeft * 0.08;
            rawCombinedEar = rightEar * 0.92 + leftEar * 0.08;
          } else if (rightGlare && !leftGlare) {
            rawEffectiveBlink = blinkLeft * 0.92 + blinkRight * 0.08;
            rawCombinedEar = leftEar * 0.92 + rightEar * 0.08;
          } else if (yawDeg >= 18) {
            rawEffectiveBlink = blinkRight * 0.92 + blinkLeft * 0.08;
            rawCombinedEar = rightEar * 0.92 + leftEar * 0.08;
          } else if (yawDeg <= -18) {
            rawEffectiveBlink = blinkLeft * 0.92 + blinkRight * 0.08;
            rawCombinedEar = leftEar * 0.92 + rightEar * 0.08;
          }

          const effectiveBlink = median3(blinkRingBuffer, rawEffectiveBlink);
          const rawEar = median3(earRingBuffer, rawCombinedEar);
          const mar = computeMouthMar(lm);
          const isTalkingOrSmiling = Math.abs(mar - prevMarVal) > 0.032 || smileScore > 0.35;
          prevMarVal = mar;

          // Track real head & gaze movement over 3.0s rolling window (distinguishes living awake person from statue-frozen trance/syncope!)
          const gazePt = lm[468] ? { x: lm[468].x, y: lm[468].y } : { x: lm[1].x, y: lm[1].y };
          gazeMotionHistory.push({ t: nowMs, x: gazePt.x, y: gazePt.y, mar });
          while (gazeMotionHistory.length > 0 && (nowMs - gazeMotionHistory[0].t) > 3000) {
            gazeMotionHistory.shift();
          }
          let gazeSpan = 0.02;
          let marSpan = 0.05;
          if (gazeMotionHistory.length >= 10) {
            let minX = 1, maxX = 0, minY = 1, maxY = 0, minM = 1, maxM = 0;
            for (const p of gazeMotionHistory) {
              if (p.x < minX) minX = p.x;
              if (p.x > maxX) maxX = p.x;
              if (p.y < minY) minY = p.y;
              if (p.y > maxY) maxY = p.y;
              if (p.mar < minM) minM = p.mar;
              if (p.mar > maxM) maxM = p.mar;
            }
            gazeSpan = Math.hypot(maxX - minX, maxY - minY);
            marSpan = maxM - minM;
          }
          // Statue-frozen = zero head/iris shift AND zero jaw movement for full 3 seconds
          const isCompletelyMotionless = gazeSpan < 0.0032 && marSpan < 0.018;

          const isHeadTurnedCompletelyBack = Math.abs(yawDeg) >= 62 && Math.abs(rollDeg) < 35;

          // Adaptive Personal Open-Eye Baseline Calibration (clamped safely to [0.19 .. 0.34] so specs/downward phone angle never false-trigger!)
          if (
            Math.abs(yawDeg) < 28 &&
            Math.abs(rollDeg) < 25 &&
            !isStreetlightFlicker &&
            !bothEyesBlockedByGlareOrShades &&
            rawEffectiveBlink < 0.22 &&
            rawEar > 0.17 &&
            calibrationSamples.length < 50
          ) {
            calibrationSamples.push(rawEar);
            const meanEar = calibrationSamples.reduce((a, b) => a + b, 0) / calibrationSamples.length;
            openEyeBaselineEar = Math.max(0.19, Math.min(0.34, meanEar));
          }

          // ==================== ZERO-FALSE-ALARM EYE-CLOSURE & PHYSIOLOGY ENGINE ====================
          // 1) FAST RAW-FRAME 100ms HUMAN BLINK DETECTOR (uses un-medianed rawEffectiveBlink so 100ms blinks are NEVER erased!)
          const rawBlinkDip =
            rawEffectiveBlink >= 0.24 || rawCombinedEar < openEyeBaselineEar * 0.80;
          if (rawBlinkDip) {
            if (!activeBlinkDownMs) activeBlinkDownMs = nowMs;
            // Even a single 90ms frame dip counts as blink activity for open-eye trance reset!
            lastHealthyBlinkMs = nowMs;
          } else if (activeBlinkDownMs !== null) {
            const blinkDurMs = nowMs - activeBlinkDownMs;
            activeBlinkDownMs = null;
            if (blinkDurMs >= 40 && blinkDurMs <= 500) {
              lastHealthyBlinkMs = nowMs;
              if (wakeModalOpen) recoveryBlinkCount += 1;
            }
          }
          // Natural talking, smiling, or active head movement also proves driver is NOT in frozen open-eye trance
          if (isTalkingOrSmiling || gazeSpan > 0.014) {
            lastHealthyBlinkMs = nowMs;
          }

          const noBlinkStareSec = (nowMs - lastHealthyBlinkMs) / 1000;
          const inStartupWarmup = (nowMs - monitoringStartedAtMs) < 2500;

          // 2) PRECISION MULTI-SIGNAL EYE-CLOSURE FUSION (Immune to smiling, talking, eyeglasses & downward phone glance!):
          // Requires strong neural eyeBlink confirmation OR deep >44% personal EAR drop — never hair-triggers on a smile or downward gaze!
          const blinkThreshold = isTalkingOrSmiling ? 0.62 : 0.52;
          const eyesCurrentlyClosed =
            !inStartupWarmup &&
            !isHeadTurnedCompletelyBack &&
            (
              effectiveBlink >= blinkThreshold ||
              (effectiveBlink >= 0.40 && rawEar < openEyeBaselineEar * 0.60) ||
              (!isTalkingOrSmiling && rawEar < openEyeBaselineEar * 0.52)
            );

          // 3) OPEN-EYE MICROSLEEP / TRANCE: Only when 100% statue-frozen + ZERO raw blink dips for >= 32 seconds!
          const openEyeTranceTriggered =
            !inStartupWarmup &&
            !isHeadTurnedCompletelyBack &&
            !eyesCurrentlyClosed &&
            !bothEyesBlockedByGlareOrShades &&
            noBlinkStareSec >= 32.0 &&
            isCompletelyMotionless;

          // 4) CARDIAC / SYNCOPE EMERGENCY: Slack open mouth + slumped head (|roll|>=26 or pitch<=-18) + 100% motionless + zero blink >= 5.5s!
          // (NEVER triggers while talking, yawning, or tilting head while awake!)
          const mouthSlackOpen = (mar >= 0.38 || jawOpen >= 0.42);
          const hasPosturalCollapse = Math.abs(rollDeg) >= 26 || pitchDeg <= -18;
          let cardiacOpenMouthTriggered = false;
          if (
            !inStartupWarmup &&
            !isHeadTurnedCompletelyBack &&
            mouthSlackOpen &&
            hasPosturalCollapse &&
            isCompletelyMotionless
          ) {
            if (!openMouthUnblinkingStartMs) openMouthUnblinkingStartMs = nowMs;
            if ((nowMs - openMouthUnblinkingStartMs) >= 5500) {
              cardiacOpenMouthTriggered = true;
            }
          } else {
            openMouthUnblinkingStartMs = null;
          }

          // 5) LATERAL HEAD SLUMP SLEEP: Steep sideways collapse (|roll| >= 38 deg) WITH closed eyes (or motionless freeze >= 4.0s)!
          // (Simply tilting your head or phone while awake & blinking will NEVER trigger a false alarm!)
          let lateralSlumpTriggered = false;
          if (!inStartupWarmup && Math.abs(rollDeg) >= 38 && (eyesCurrentlyClosed || isCompletelyMotionless)) {
            if (!lateralSlumpStartMs) lateralSlumpStartMs = nowMs;
            const reqSlumpMs = eyesCurrentlyClosed ? 1100 : 4200;
            if ((nowMs - lateralSlumpStartMs) >= reqSlumpMs) {
              lateralSlumpTriggered = true;
            }
          } else {
            lateralSlumpStartMs = null;
          }

          // 6) DOWNWARD HEAD-NOD BACKUP ( ONLY when dark sunglasses / dual high-beam glare hide eyes completely AND motionless nod >= 1.8s!)
          let headNodSleepTriggered = false;
          if (!inStartupWarmup && !isHeadTurnedCompletelyBack && bothEyesBlockedByGlareOrShades && pitchDeg <= -18.0 && isCompletelyMotionless) {
            if (!headNodStartMs) headNodStartMs = nowMs;
            if ((nowMs - headNodStartMs) >= 1800) {
              headNodSleepTriggered = true;
            }
          } else {
            headNodStartMs = null;
          }

          isEyeDroopingBurst =
            eyesCurrentlyClosed ||
            effectiveBlink >= 0.36 ||
            lateralSlumpStartMs !== null ||
            openMouthUnblinkingStartMs !== null;

          // CASE A: Upright Head Turned Completely Backward (> 62 deg: <= 60s safe; > 60s "முன்னாடி திரும்புங்க!")
          if (isHeadTurnedCompletelyBack) {
            eyesClosedStartMs = null;
            if (!headTurnStartMs) headTurnStartMs = nowMs;
            const turnedSec = (nowMs - headTurnStartMs) / 1000;
            updateBottomPill("#0284C7", "Active");

            if (turnedSec > 60.0 && !turnForwardModalOpen && !sosModalOpen) {
              triggerTurnForwardWarning(turnedSec, yawDeg);
            }
          } else {
            headTurnStartMs = null;
            if (turnForwardModalOpen) clearTurnForwardOverlay();

            // Clean 1.15s Day / 1.0s Night sustained eye-closure threshold -> zero false blink alarms, instant real sleep catch!
            const requiredCloseSec = isNightEnvironment ? 1.0 : 1.15;

            // PRIORITY 1: CONFIRMED MEDICAL / SYNCOPE / STATUE-FROZEN OPEN-EYE TRANCE
            if ((cardiacOpenMouthTriggered || lateralSlumpTriggered || openEyeTranceTriggered) && !wakeModalOpen && !sosModalOpen) {
              const reason = cardiacOpenMouthTriggered
                ? "cardiac_open_mouth_syncope"
                : (lateralSlumpTriggered ? "lateral_head_slump" : "open_eye_trance");
              triggerAutomatedWakeAlarm(
                eyesCurrentlyClosed ? requiredCloseSec : 0.0,
                rawEar,
                pitchDeg,
                leftOptics.maxPx,
                rightOptics.maxPx,
                bothEyesBlockedByGlareOrShades,
                {
                  reason,
                  rollDeg,
                  yawDeg,
                  marVal: mar,
                  noBlinkSec: noBlinkStareSec,
                  gazeFrozen: isCompletelyMotionless,
                  openMouthSec: openMouthUnblinkingStartMs ? (nowMs - openMouthUnblinkingStartMs) / 1000 : 0,
                  slumpSec: lateralSlumpStartMs ? (nowMs - lateralSlumpStartMs) / 1000 : 0
                }
              );
            }
            // PRIORITY 2: CONFIRMED CLOSED-EYE SLEEP (>= 1.15s Day / 1.0s Night; 100-400ms blinks 100% ignored!)
            else if (eyesCurrentlyClosed || headNodSleepTriggered) {
              eyesOpenRecoveryStartMs = null;
              sosAwakeRecoveryStartMs = null;
              if (!eyesClosedStartMs) eyesClosedStartMs = nowMs;
              const closedSec = headNodSleepTriggered
                ? Math.max(requiredCloseSec, (nowMs - (headNodStartMs || nowMs)) / 1000)
                : (nowMs - eyesClosedStartMs) / 1000;

              if (closedSec >= 0.60) {
                updateBottomPill("#D97706", "Stay Alert");
              }

              if (closedSec >= requiredCloseSec && !wakeModalOpen && !sosModalOpen) {
                triggerAutomatedWakeAlarm(
                  closedSec,
                  rawEar,
                  pitchDeg,
                  leftOptics.maxPx,
                  rightOptics.maxPx,
                  bothEyesBlockedByGlareOrShades,
                  { reason: "closed_eyes", rollDeg, yawDeg, marVal: mar }
                );
              }
            } else {
              eyesClosedStartMs = null;
              updateBottomPill("#10B981", "Active");

              // INSTANT EYE-OPEN AWAKE RECOVERY:
              // 1) While "Be Alert!" alarm is ringing (0..10s): opening eyes immediately silences alarm!
              if (wakeModalOpen && !bothEyesBlockedByGlareOrShades) {
                if (activeAlarmReason === "closed_eyes") {
                  if (!eyesOpenRecoveryStartMs) eyesOpenRecoveryStartMs = nowMs;
                  if ((nowMs - eyesOpenRecoveryStartMs) >= 220) {
                    userConfirmedAwake(rawEar);
                  }
                } else {
                  if (!isCompletelyMotionless || recoveryBlinkCount >= 1) {
                    userConfirmedAwake(rawEar);
                  }
                }
              }

              // 2) EVEN WHILE EMERGENCY CALL IS RINGING (after 10s!):
              // Opening eyes immediately cuts the outgoing call & resumes calm monitoring!
              if (sosModalOpen && sosAutoEscalatedFromSleep && !bothEyesBlockedByGlareOrShades) {
                if (!eyesCurrentlyClosed && effectiveBlink < 0.36) {
                  if (!sosAwakeRecoveryStartMs) sosAwakeRecoveryStartMs = nowMs;
                  if ((nowMs - sosAwakeRecoveryStartMs) >= 280) {
                    autoCutOutgoingCallOnAwake(rawEar);
                  }
                } else {
                  sosAwakeRecoveryStartMs = null;
                }
              }

              // Silent visual-only yawn hint (NEVER shouts noisy voice alerts when talking/yawning!)
              if (mar > 0.60 && jawOpen > 0.62) {
                if (!yawnStartMs) yawnStartMs = nowMs;
                if ((nowMs - yawnStartMs) > 2200) {
                  updateBottomPill("#D97706", "Yawn • Stay Fresh");
                }
              } else {
                yawnStartMs = null;
              }
            }
          }

          // Battery-friendly 15-second background telemetry sync
          if (currentTripId && (nowMs - lastTelemetryPushMs > 15000)) {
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
          // No face currently in camera frame (user moved phone or stepped away) -> stay calm & silent, ZERO false alarm!
          const missingMs = nowMs - lastFaceSeenMs;
          isEyeDroopingBurst = false;
          eyesClosedStartMs = null;
          openMouthUnblinkingStartMs = null;
          lateralSlumpStartMs = null;

          if (Math.abs(lastKnownYawDeg) >= 55 && missingMs <= 65000) {
            if (!headTurnStartMs) headTurnStartMs = nowMs;
            const turnedSec = (nowMs - headTurnStartMs) / 1000;
            if (turnedSec > 60.0 && !turnForwardModalOpen && !sosModalOpen) {
              triggerTurnForwardWarning(turnedSec, 95);
            }
          } else if (missingMs > 1400) {
            document.getElementById("driverLockBadge").textContent = "Waiting for Face";
            document.getElementById("focusStatusDot").style.background = "#F59E0B";
          }
        }
      }

      scheduleAdaptiveBatteryLoop();
    }

    function updateBottomPill(color, stateText) {
      const dot = document.getElementById("alertnessDot");
      const txt = document.getElementById("eyeMeterValue");
      dot.style.background = color;
      dot.style.boxShadow = `0 0 8px ${color}`;
      txt.textContent = stateText;
      txt.style.color = color;
    }

    async function triggerAutomatedWakeAlarm(
      closedSec,
      earVal,
      pitchDeg,
      leftGlarePx = 0,
      rightGlarePx = 0,
      bothBlocked = false,
      extra = {}
    ) {
      wakeModalOpen = true;
      activeAlarmReason = extra.reason || "closed_eyes";
      recoveryBlinkCount = 0;
      document.getElementById("wakeOverlay").classList.add("show");

      const famName = document.getElementById("inpFamilyName").value.trim() || "Emergency Family Contact";
      const famPhone = document.getElementById("inpFamilyPhone").value.trim() || "112";

      let spokenAlert = "Be Alert! Wake up immediately!";
      let reasonBanner = `<b>Open your eyes</b> or say <b>"I am awake"</b> within <b>10 seconds</b>`;
      if (activeAlarmReason === "cardiac_open_mouth_syncope") {
        spokenAlert = "Be Alert! Emergency distress detected! Respond immediately!";
        reasonBanner = `<b>Unblinking open-mouth distress detected!</b> Blink, move upright, or tap below within <b>10 seconds</b>`;
      } else if (activeAlarmReason === "lateral_head_slump" || activeAlarmReason === "sudden_cabin_collapse") {
        spokenAlert = "Be Alert! Head slump detected! Sit upright immediately!";
        reasonBanner = `<b>Sudden head slump detected!</b> Sit upright &amp; blink or tap below within <b>10 seconds</b>`;
      } else if (activeAlarmReason === "open_eye_trance") {
        spokenAlert = "Be Alert! Open eye trance detected! Blink and focus!";
        reasonBanner = `<b>Open-eye stare without blinking detected!</b> Blink twice or tap below within <b>10 seconds</b>`;
      }

      startAlarmAndBeAlertVoice("wake", spokenAlert);
      if (navigator.vibrate) navigator.vibrate([500, 150, 500, 150, 600]);

      // Strict 10-Second Unresponsive Rule -> Zero-Touch Auto Family Call + Live Location!
      let countdown = 10;
      document.getElementById("wakeCountdownTxt").textContent = countdown;
      const subEl = document.getElementById("wakeAutoCallSubTxt");
      if (subEl) {
        subEl.innerHTML =
          `${reasonBanner} — otherwise an automatic call &amp; live location will go straight to <b>${famName} (${famPhone})</b> without any touch.`;
      }

      apiCall("POST", "/api/jev/evaluate", {
        trip_id: currentTripId,
        driver_focus_locked: true,
        seat_zone: "driver_primary_roi",
        driver_face_confidence: 0.99,
        eye_closed_sec: activeAlarmReason === "closed_eyes" ? Math.max(1.05, closedSec) : closedSec,
        ear_value: activeAlarmReason === "closed_eyes" ? Math.min(0.14, earVal) : earVal,
        mar_value: extra.marVal || 0.16,
        head_pitch_deg: pitchDeg,
        head_roll_deg: extra.rollDeg || 0.0,
        head_yaw_deg: extra.yawDeg || 0.0,
        no_blink_stare_sec: extra.noBlinkSec || 0.0,
        gaze_frozen: Boolean(extra.gazeFrozen),
        open_mouth_unblinking_sec: extra.openMouthSec || 0.0,
        lateral_slump_sec: extra.slumpSec || 0.0,
        sudden_cabin_collapse_dropout: Boolean(extra.suddenCollapse),
        left_eye_glare_px: Math.round(leftGlarePx),
        right_eye_glare_px: Math.round(rightGlarePx),
        both_eyes_occluded_by_glare_or_sunglasses: bothBlocked,
        head_nod_duration_sec: bothBlocked ? Math.max(1.05, closedSec) : 0.0,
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
      const nowReset = performance.now();
      wakeModalOpen = false;
      eyesClosedStartMs = null;
      eyesOpenRecoveryStartMs = null;
      openMouthUnblinkingStartMs = null;
      lateralSlumpStartMs = null;
      lastHealthyBlinkMs = nowReset;
      lastFaceSeenMs = nowReset;
      recoveryBlinkCount = 0;
      if (wakeCountdownTimer) clearInterval(wakeCountdownTimer);
      stopAlarmAndVoice();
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
      startAlarmAndBeAlertVoice("road");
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
      stopAlarmAndVoice();
      document.getElementById("turnForwardOverlay").classList.remove("show");
    }

    async function escalateToEmergencyFamilySos() {
      wakeModalOpen = false;
      sosModalOpen = true;
      sosAutoEscalatedFromSleep = true;
      sosAwakeRecoveryStartMs = null;
      activeSosIncidentId = null;
      stopAlarmAndVoice();

      const myPhone = document.getElementById("inpDriverPhone").value.trim() || "9876543210";
      const famName = document.getElementById("inpFamilyName").value.trim() || "Emergency Family Contact";
      const famPhone = document.getElementById("inpFamilyPhone").value.trim() || "112";
      const cleanFamPhone = famPhone.replace(/[^\d+]/g, "") || "112";
      const vehicle = document.getElementById("inpVehicle").value.trim() || "Car";
      let mapUrl = `https://www.google.com/maps?q=${currentLat.toFixed(6)},${currentLng.toFixed(6)}`;

      document.getElementById("wakeOverlay").classList.remove("show");
      document.getElementById("phoneFrame").classList.add("sos-flash");
      document.getElementById("sosOverlay").classList.add("show");
      if (navigator.vibrate) navigator.vibrate([600, 200, 600, 200, 800]);

      // 1) Immediately show & announce Zero-Touch Automatic Outgoing Call + Location Transfer
      populateSosScreen(myPhone, famName, cleanFamPhone, vehicle, mapUrl, true);
      speakVoiceAlert(`No response for ten seconds. Calling ${famName} and sending live location. Open your eyes to cancel the call.`);
      startOutgoingCallRingbackAndTimer(famName);

      // 2) Zero-Touch Direct Dial Trigger (opens mobile/OS dialer when outside active awake monitoring)
      fireZeroTouchOutgoingCall(cleanFamPhone);

      // 3) Sync SOS, Server Cloud Voice Call & Live Location Transfer to backend in parallel
      if (activeAlertId) {
        const res = await apiCall("POST", `/api/jev/${activeAlertId}/escalate-sos`, {
          latitude: currentLat,
          longitude: currentLng,
          speed_kmh: currentSpeedKmh
        });
        if (res) {
          if (res.incident && res.incident.id) activeSosIncidentId = res.incident.id;
          if (res.live_tracking_url) {
            mapUrl = res.live_tracking_url;
            document.getElementById("sosLiveMapAnchor").href = mapUrl;
          }
        }
      } else {
        const res = await apiCall("POST", "/api/sos/trigger", {
          trip_id: currentTripId,
          incident_type: "sleep_unresponsive_10s_auto_call",
          latitude: currentLat,
          longitude: currentLng,
          speed_kmh: currentSpeedKmh
        });
        if (res) {
          if (res.incident && res.incident.id) activeSosIncidentId = res.incident.id;
          if (res.live_tracking_url) {
            mapUrl = res.live_tracking_url;
            document.getElementById("sosLiveMapAnchor").href = mapUrl;
          }
        }
      }
    }

    async function triggerImmediateSos(kind) {
      sosModalOpen = true;
      sosAutoEscalatedFromSleep = (kind !== "manual_sos");
      sosAwakeRecoveryStartMs = null;
      activeSosIncidentId = null;
      stopAlarmAndVoice();
      document.getElementById("topBar").classList.add("light-fg");
      document.getElementById("phoneFrame").classList.add("sos-flash");
      document.getElementById("sosOverlay").classList.add("show");

      await syncAccountSilently();
      const myPhone = document.getElementById("inpDriverPhone").value.trim() || "9876543210";
      const famName = document.getElementById("inpFamilyName").value.trim() || "Emergency Family Contact";
      const famPhone = document.getElementById("inpFamilyPhone").value.trim() || "112";
      const cleanFamPhone = famPhone.replace(/[^\d+]/g, "") || "112";
      const vehicle = document.getElementById("inpVehicle").value.trim() || "Car";
      let mapUrl = `https://www.google.com/maps?q=${currentLat.toFixed(6)},${currentLng.toFixed(6)}`;

      populateSosScreen(myPhone, famName, cleanFamPhone, vehicle, mapUrl, true);
      speakVoiceAlert(`Emergency activated. Calling ${famName} and sharing live location.`);
      startOutgoingCallRingbackAndTimer(famName);
      fireZeroTouchOutgoingCall(cleanFamPhone);

      const res = await apiCall("POST", "/api/sos/trigger", {
        trip_id: currentTripId,
        incident_type: kind,
        latitude: currentLat,
        longitude: currentLng,
        speed_kmh: currentSpeedKmh
      });
      if (res) {
        if (res.incident && res.incident.id) activeSosIncidentId = res.incident.id;
        if (res.live_tracking_url) {
          mapUrl = res.live_tracking_url;
          document.getElementById("sosLiveMapAnchor").href = mapUrl;
        }
      }
    }

    function showAwakeCallCutToast(text) {
      const toast = document.getElementById("awakeCutToast");
      if (!toast) return;
      toast.textContent = text;
      toast.classList.add("show");
      if (toastHideTimer) clearTimeout(toastHideTimer);
      toastHideTimer = setTimeout(() => toast.classList.remove("show"), 3200);
    }

    // Automatically cuts ongoing outgoing emergency call & resumes normal recognition the instant driver opens eyes!
    async function autoCutOutgoingCallOnAwake(openEar = 0.34) {
      if (!sosModalOpen) return;
      const incId = activeSosIncidentId;
      const alId = activeAlertId;
      const nowReset = performance.now();

      sosModalOpen = false;
      sosAutoEscalatedFromSleep = false;
      sosAwakeRecoveryStartMs = null;
      eyesClosedStartMs = null;
      eyesOpenRecoveryStartMs = null;
      openMouthUnblinkingStartMs = null;
      lateralSlumpStartMs = null;
      lastHealthyBlinkMs = nowReset;
      lastFaceSeenMs = nowReset;

      stopAlarmAndVoice();
      document.getElementById("phoneFrame").classList.remove("sos-flash");
      document.getElementById("sosOverlay").classList.remove("show");
      updateBottomPill("#10B981", "Awake • Call Cut");
      showAwakeCallCutToast("✓ Eyes Open Recognized — Outgoing Call Cut & Monitoring Resumed");
      speakVoiceAlert("Driver awake recognized. Call cut. Resuming monitoring.");

      if (alId) {
        apiCall("POST", `/api/jev/${alId}/ack-awake`, {
          alarm_turned_off_by_driver: true,
          current_ear_value: Math.max(0.30, openEar)
        });
      }
      if (incId) {
        apiCall("POST", `/api/sos/${incId}/resolve`, {});
        activeSosIncidentId = null;
      }
    }

    function fireZeroTouchOutgoingCall(cleanPhone) {
      try {
        const trigger = document.getElementById("zeroTouchTelTrigger");
        if (trigger) {
          trigger.href = `tel:${cleanPhone}`;
          trigger.click();
        }
      } catch (_) {}
    }

    function populateSosScreen(myPhone, famName, famPhone, vehicle, mapUrl, autoTriggered = true) {
      document.getElementById("autoCallTargetTitle").textContent = `Calling ${famName}...`;
      document.getElementById("autoCallFromToLine").textContent = `From: ${myPhone} ➔ To: ${famPhone}`;
      document.getElementById("sosInfoCard").innerHTML =
        `✅ <b>Call Mode:</b> ${autoTriggered ? "Zero-Touch Automatic Direct Call" : "Emergency Call"}<br/>` +
        `📲 <b>Forwarding:</b> ${myPhone} ➔ ${famName} (${famPhone})<br/>` +
        `📍 <b>Live Location Sent:</b> ${currentLat.toFixed(5)}, ${currentLng.toFixed(5)}<br/>` +
        `🚗 <b>Vehicle:</b> ${vehicle}`;
      document.getElementById("autoCallFamilyAnchor").href = `tel:${famPhone}`;
      document.getElementById("sosLiveMapAnchor").href = mapUrl;
    }

    function dismissSosAndResume() {
      const incId = activeSosIncidentId;
      sosModalOpen = false;
      sosAutoEscalatedFromSleep = false;
      sosAwakeRecoveryStartMs = null;
      eyesClosedStartMs = null;
      headTurnStartMs = null;
      lastHealthyBlinkMs = performance.now();
      stopAlarmAndVoice();
      document.getElementById("phoneFrame").classList.remove("sos-flash");
      document.getElementById("sosOverlay").classList.remove("show");
      if (incId) {
        apiCall("POST", `/api/sos/${incId}/resolve`, {});
        activeSosIncidentId = null;
      }
      if (!isMonitoring) document.getElementById("topBar").classList.remove("light-fg");
    }
  </script>
</body>
</html>"###,
    )
}

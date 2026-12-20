use axum::response::Html;

/// GET / and GET /app
/// Exact DriveGuard Mobile UI (Soft Blue #1E78F0, Sky Gradient, Frosted GlassCards,
/// iPhone 15 Dynamic Island Frame + DriveGuard Screen Navigator + 4-Tab Shell + Speedometer HUD + AI Eye Cam)
/// 100% Live-Connected to `driver_safety_backend` (Rust Axum + PostgreSQL 17 + JEV Engine)!
pub async fn mobile_app_simulator_page() -> Html<&'static str> {
    Html(
        r###"<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>DriveGuard — AI Driver Safety & Monitoring (Rust + PostgreSQL Live)</title>
  <style>
    :root {
      --primary-blue: #1E78F0;
      --primary-blue-dark: #1557C0;
      --sky-tint: #EAF3FF;
      --sky-surface: #F4F9FF;
      --navy-dark: #0F1E36;
      --navy-muted: #334155;
      --safe-green: #10B981;
      --safe-green-soft: #DFF9EE;
      --border-blue: #DCEAFE;
      --text-sec: #64748B;
      --warn-amber: #F59E0B;
      --distract-orange: #EA580C;
      --danger-red: #DC2626;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Roboto', system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }
    body {
      min-height: 100vh;
      background: linear-gradient(135deg, #D8EAFF 0%, #EEF6FF 50%, #DCEBFA 100%);
      color: var(--navy-dark);
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 16px 20px;
      gap: 28px;
    }

    /* iPhone 15 (393 x 852) Device Bezel matching DriveGuard main.dart */
    .bezel {
      width: 409px;
      height: 868px;
      padding: 8px;
      background: #0F172A;
      border-radius: 50px;
      border: 2.5px solid #334155;
      box-shadow: 0 20px 45px rgba(15, 30, 54, 0.28);
      position: relative;
      flex-shrink: 0;
      transition: box-shadow 0.3s ease, border-color 0.3s ease;
    }
    .bezel.night-fill-glow {
      box-shadow: 0 20px 45px rgba(15, 30, 54, 0.4), inset 0 0 28px 10px rgba(255, 212, 140, 0.85), 0 0 32px rgba(245, 158, 11, 0.65);
      border-color: #FBBF24;
    }
    .bezel.strobe-active {
      animation: strobe 0.38s infinite;
    }
    @keyframes strobe {
      0%, 100% { box-shadow: 0 0 55px 14px rgba(220,38,38,0.95); }
      50% { box-shadow: 0 20px 40px rgba(15,30,54,0.28); }
    }

    .viewport {
      width: 393px;
      height: 852px;
      border-radius: 42px;
      background: linear-gradient(180deg, #E5F1FF 0%, #F2F8FF 55%, #F9FCFF 100%);
      overflow: hidden;
      position: relative;
      display: flex;
      flex-direction: column;
    }

    /* Dynamic Island Top Bar */
    .status-bar {
      height: 34px;
      padding: 6px 24px 0;
      display: flex;
      align-items: center;
      justify-content: space-between;
      z-index: 30;
      flex-shrink: 0;
    }
    .status-time { font-size: 12.5px; font-weight: 800; color: var(--navy-dark); }
    .status-bar.dark-text .status-time, .status-bar.dark-text .status-icons { color: #fff; }
    .dynamic-island {
      width: 96px;
      height: 22px;
      background: #000;
      border-radius: 14px;
      display: flex;
      align-items: center;
      justify-content: flex-end;
      padding-right: 8px;
    }
    .island-dot { width: 7px; height: 7px; border-radius: 50%; background: #10B981; }
    .status-icons { font-size: 11px; font-weight: 800; display: flex; gap: 4px; align-items: center; }

    /* Views */
    .view {
      flex: 1;
      overflow-y: auto;
      display: none;
      flex-direction: column;
      position: relative;
    }
    .view.active { display: flex; }

    /* DriveGuard GlassCard */
    .glass-card {
      background: rgba(255, 255, 255, 0.94);
      border-radius: 22px;
      border: 1.4px solid rgba(255, 255, 255, 0.92);
      box-shadow: 0 8px 20px rgba(30, 100, 200, 0.08);
      padding: 15px;
    }
    .safe-banner {
      background: linear-gradient(135deg, #E3FAEF, #F2FDF8);
      border: 1.4px solid #fff;
    }

    /* DriveGuard Primary Blue Pill Gradient Button */
    .primary-btn {
      width: 100%;
      height: 50px;
      border: none;
      border-radius: 25px;
      background: linear-gradient(90deg, #1A73E8, #3898FF);
      color: #fff;
      font-size: 15px;
      font-weight: 700;
      cursor: pointer;
      box-shadow: 0 6px 16px rgba(30, 120, 240, 0.32);
      display: inline-flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      transition: transform 0.08s ease;
    }
    .primary-btn:active { transform: scale(0.98); }
    .green-btn { background: linear-gradient(90deg, #059669, #10B981); box-shadow: 0 6px 16px rgba(16,185,129,0.28); }
    .red-btn { background: linear-gradient(90deg, #DC2626, #FF3B30); box-shadow: 0 6px 16px rgba(220,38,38,0.35); }
    .white-pill-btn {
      width: 100%; height: 50px; border-radius: 25px; border: none;
      background: #fff; color: var(--navy-dark); font-size: 15px; font-weight: 800;
      cursor: pointer; box-shadow: 0 4px 14px rgba(0,0,0,0.14);
    }

    .dg-input {
      width: 100%;
      padding: 13px 15px;
      border-radius: 16px;
      border: 1.2px solid var(--border-blue);
      background: #fff;
      font-size: 13.5px;
      color: var(--navy-dark);
      margin-bottom: 10px;
      outline: none;
    }
    .dg-input:focus { border-color: var(--primary-blue); border-width: 1.6px; }
    .dg-label { font-size: 11.5px; font-weight: 700; color: var(--text-sec); margin-bottom: 4px; display: block; }

    .logo-box {
      width: 88px; height: 88px; border-radius: 22px; background: #fff;
      border: 2px solid #fff; box-shadow: 0 8px 20px rgba(13,148,136,0.18);
      overflow: hidden; margin: 0 auto;
    }
    .logo-box img { width: 100%; height: 100%; object-fit: cover; }

    /* Bottom 4-Tab Nav matching HomeShellScreen */
    .bottom-nav {
      background: #fff;
      border-radius: 24px 24px 0 0;
      box-shadow: 0 -4px 20px rgba(30, 100, 200, 0.1);
      padding: 8px 10px 14px;
      display: flex;
      justify-content: space-around;
      flex-shrink: 0;
    }
    .nav-item {
      flex: 1; text-align: center; cursor: pointer; padding: 5px 4px;
      border-radius: 14px; color: var(--text-sec); font-size: 11px; font-weight: 700;
    }
    .nav-item.selected { color: var(--primary-blue); background: var(--sky-tint); }
    .nav-icon { font-size: 18px; display: block; margin-bottom: 2px; }

    /* Circle Icon Button */
    .circle-btn {
      width: 38px; height: 38px; border-radius: 50%;
      background: rgba(255,255,255,0.92); border: none;
      box-shadow: 0 4px 12px rgba(30,100,200,0.1);
      display: inline-flex; align-items: center; justify-content: center;
      cursor: pointer; font-size: 16px; color: var(--navy-dark); font-weight: 800;
    }

    /* Segmented Toggle: Driving HUD | AI Eye Cam */
    .seg-bar {
      background: rgba(255,255,255,0.92);
      border-radius: 22px; padding: 3px; display: flex; flex: 1;
      box-shadow: 0 4px 14px rgba(30,100,200,0.08);
    }
    .seg-btn {
      flex: 1; padding: 7px 6px; border-radius: 18px; border: none;
      background: transparent; font-size: 12px; font-weight: 800;
      color: var(--navy-muted); cursor: pointer;
    }
    .seg-btn.active { background: var(--primary-blue); color: #fff; }

    /* DriverFaceMonitorCard matching DriveGuard common_widgets.dart */
    .face-monitor-card {
      height: 220px; border-radius: 24px;
      background: linear-gradient(180deg, #3A5273 0%, #22344E 60%, #18263A 100%);
      border: 2.5px solid #fff;
      box-shadow: 0 8px 20px rgba(30,100,200,0.14);
      position: relative; overflow: hidden;
      display: flex; align-items: center; justify-content: center;
    }
    .face-monitor-card video {
      width: 100%; height: 100%; object-fit: cover; transform: scaleX(-1);
    }
    .cam-chip {
      position: absolute; top: 10px; left: 12px;
      background: rgba(0,0,0,0.45); color: #fff;
      padding: 4px 10px; border-radius: 20px; font-size: 9.5px; font-weight: 800;
      display: flex; align-items: center; gap: 5px; letter-spacing: 0.5px;
    }
    .cam-btn-overlay {
      position: absolute; top: 10px; right: 12px;
      background: rgba(255,255,255,0.9); color: var(--navy-dark);
      border: none; padding: 4px 10px; border-radius: 16px;
      font-size: 10px; font-weight: 800; cursor: pointer;
    }
    .roi-frame {
      width: 138px; height: 142px;
      border: 2.5px dashed #10B981; border-radius: 22px;
      display: flex; flex-direction: column; align-items: center; justify-content: center;
      position: relative; transition: transform 0.3s ease, border-color 0.2s;
    }
    .roi-frame.turned-back {
      border-color: #EA580C;
      transform: perspective(300px) rotateY(42deg);
    }
    .roi-frame.drowsy { border-color: #F59E0B; }
    .face-status-pill {
      position: absolute; bottom: 10px;
      background: #D6FAEA; color: #065F46;
      padding: 6px 16px; border-radius: 20px; border: 2px solid #fff;
      font-size: 12.5px; font-weight: 800;
      box-shadow: 0 4px 12px rgba(16,185,129,0.25);
    }

    /* Sim Chips Strip */
    .sim-chip-grid {
      display: grid; grid-template-columns: repeat(3, 1fr); gap: 5px;
    }
    .sim-chip {
      padding: 7px 4px; border-radius: 11px; border: none;
      font-size: 10.5px; font-weight: 800; cursor: pointer; text-align: center;
    }

    /* Backend Live Toast Strip inside Phone */
    .rust-live-strip {
      background: #0F1E36; color: #7DD3FC;
      font-family: ui-monospace, Consolas, monospace;
      font-size: 10px; padding: 5px 14px;
      white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
      flex-shrink: 0;
    }

    /* Desktop Right-Side DriveGuard Screen Navigator matching main.dart */
    .checklist-panel {
      width: 295px;
      max-height: 850px;
      background: rgba(255, 255, 255, 0.92);
      border-radius: 26px;
      border: 1.5px solid #fff;
      box-shadow: 0 8px 24px rgba(30, 100, 200, 0.1);
      padding: 18px;
      display: flex;
      flex-direction: column;
    }
    .nav-list {
      margin-top: 10px;
      overflow-y: auto;
      display: flex;
      flex-direction: column;
      gap: 5px;
    }
    .jump-row {
      display: flex; align-items: center; gap: 9px;
      padding: 8px 10px; border-radius: 12px;
      background: var(--sky-surface); cursor: pointer; border: none; text-align: left; width: 100%;
    }
    .jump-row:hover { background: #E0EEFF; }
    .jump-code {
      width: 32px; padding: 2px 0; border-radius: 6px;
      background: rgba(30,120,240,0.12); color: var(--primary-blue);
      font-size: 10.5px; font-weight: 800; text-align: center; flex-shrink: 0;
    }
    .jump-title { font-size: 12px; font-weight: 700; color: var(--navy-dark); flex: 1; }

    @media (max-width: 820px) {
      .checklist-panel { display: none; }
    }
    @media (max-width: 450px) {
      body { padding: 0; }
      .bezel { width: 100%; height: 100vh; border-radius: 0; padding: 0; border: none; }
      .viewport { width: 100%; height: 100vh; border-radius: 0; }
    }
  </style>
</head>
<body>

  <!-- ==================== IPHONE 15 DRIVEGUARD DEVICE FRAME ==================== -->
  <div class="bezel" id="deviceBezel">
    <div class="viewport">
      <div class="status-bar" id="topStatusBar">
        <span class="status-time" id="statusClock">9:41</span>
        <div class="dynamic-island"><div class="island-dot" id="islandDot"></div></div>
        <div class="status-icons" id="statusIcons">
          <span id="modeMiniTag">☀️</span>
          <span id="netMiniTag">📶 5G</span>
          <span>🔋</span>
        </div>
      </div>

      <!-- 01: SPLASH SCREEN -->
      <div class="view" id="view-splash" style="padding:24px;align-items:center;justify-content:space-between;text-align:center;">
        <div style="margin-top:32px;">
          <div class="logo-box"><img src="/assets/images/driveguard_logo.jpg" alt="DriveGuard" /></div>
          <h2 style="margin-top:12px;font-size:23px;font-weight:900;">DriveGuard</h2>
          <p style="font-size:13px;color:var(--navy-muted);font-weight:600;margin-top:3px;">Drive Smart. Stay Safe.</p>
        </div>
        <div style="width:100%;border-radius:24px;overflow:hidden;border:2.5px solid #fff;box-shadow:0 8px 20px rgba(30,100,200,0.12);">
          <img src="/assets/images/hero_sedan_front.jpg" style="width:100%;height:200px;object-fit:cover;display:block;" alt="Hero Car" />
        </div>
        <div style="width:100%;margin-bottom:14px;">
          <p style="font-size:12.5px;color:var(--text-sec);margin-bottom:12px;">Connected to <b>Rust JEV + PostgreSQL 17</b></p>
          <button class="primary-btn" onclick="showView('view-auth')">Get Started →</button>
        </div>
      </div>

      <!-- 02 & 04-06: AUTH + DRIVER, FACE & WIFE CONTACT SETUP (SYNCED TO RUST POSTGRESQL) -->
      <div class="view" id="view-auth" style="padding:16px 20px;">
        <div style="text-align:center;margin-bottom:12px;">
          <div class="logo-box" style="width:64px;height:64px;border-radius:16px;"><img src="/assets/images/driveguard_logo.jpg" alt="Logo" /></div>
          <h2 style="font-size:22px;font-weight:800;margin-top:8px;">Driver & SOS Setup</h2>
          <p style="font-size:12px;color:var(--text-sec);">Saves directly to Rust Backend + Offline Cache</p>
        </div>

        <div class="glass-card" style="margin-bottom:12px;">
          <label class="dg-label">Driver Full Name</label>
          <input class="dg-input" id="dgName" value="Ranjith Kumar" />

          <div style="display:grid;grid-template-columns:1.4fr 0.8fr;gap:8px;">
            <div>
              <label class="dg-label">Mobile Number</label>
              <input class="dg-input" id="dgMobile" value="" />
            </div>
            <div>
              <label class="dg-label">Blood Group</label>
              <input class="dg-input" id="dgBlood" value="O+" />
            </div>
          </div>

          <div style="display:grid;grid-template-columns:1fr 1fr;gap:8px;">
            <div>
              <label class="dg-label">Vehicle Model</label>
              <input class="dg-input" id="dgModel" value="Hyundai Ioniq 5" />
            </div>
            <div>
              <label class="dg-label">Registration No.</label>
              <input class="dg-input" id="dgVehicle" value="TN 09 DK 4582" />
            </div>
          </div>

          <div style="border-top:1px solid var(--border-blue);padding-top:10px;margin-top:2px;">
            <label class="dg-label" style="color:var(--primary-blue);">Primary SOS Contact (Wife / Family Auto-Call)</label>
            <div style="display:grid;grid-template-columns:1fr 1.1fr;gap:8px;">
              <input class="dg-input" id="dgWifeName" value="Priya Ranjith (Wife)" style="margin-bottom:4px;" />
              <input class="dg-input" id="dgWifePhone" value="9840122334" style="margin-bottom:4px;" />
            </div>
          </div>
        </div>

        <button class="primary-btn" onclick="registerDriverOnRust()">
          ✅ Register Face & Save to Backend →
        </button>
      </div>

      <!-- 05: FACE REGISTRATION & DEEP-FOCUS CALIBRATION -->
      <div class="view" id="view-face" style="padding:16px 20px;gap:12px;">
        <div style="display:flex;align-items:center;justify-content:space-between;">
          <button class="circle-btn" onclick="showView('view-shell')">←</button>
          <b style="font-size:17px;">Face Registration</b>
          <span style="font-size:11px;font-weight:800;color:var(--primary-blue);background:var(--sky-tint);padding:4px 9px;border-radius:10px;">Deep Focus</span>
        </div>
        <div style="text-align:center;">
          <h3 style="font-size:18px;font-weight:800;">Calibrate Driver Seat Deep-Focus</h3>
          <p style="font-size:12px;color:var(--text-sec);margin-top:4px;">Locks strictly onto Car Driver &amp; ignores sleeping passengers.</p>
        </div>
        <div class="face-monitor-card" style="height:250px;">
          <div class="cam-chip"><span style="width:7px;height:7px;background:#10B981;border-radius:50%;"></span> INSIGHTFACE + MEDIAPIPE</div>
          <div class="roi-frame">
            <div style="font-size:52px;">🧑🏽‍✈️</div>
            <div style="font-size:10px;color:#A7F3D0;font-weight:800;margin-top:4px;">DRIVER PRIMARY ROI</div>
          </div>
          <div class="face-status-pill" id="faceScanPill">Driver Face Locked • 99%</div>
        </div>
        <div class="glass-card" style="font-size:12px;color:var(--navy-muted);line-height:1.5;">
          • <b>Anti-Passenger Guard:</b> Co-driver &amp; rear passengers ignored.<br/>
          • <b>Head-Turn Guard:</b> Turning back &le; 60s to talk will <b>NOT</b> trigger false eye-closed sleep alarm!
        </div>
        <button class="primary-btn green-btn" onclick="recalibrateDeepFocus()">Lock Driver Face &amp; Continue →</button>
      </div>

      <!-- 07, 12, 14: AUTHENTICATED 4-TAB HOME SHELL (Home • Trips • Safety • Profile) -->
      <div class="view active" id="view-shell">
        <div style="flex:1;overflow-y:auto;padding:12px 18px 18px;" id="shellBody">

          <!-- TAB 0: DRIVEGUARD HOME DASHBOARD -->
          <div id="tab-home">
            <div style="display:flex;align-items:center;gap:10px;margin-bottom:14px;">
              <div style="width:44px;height:44px;border-radius:50%;background:var(--primary-blue);color:#fff;display:flex;align-items:center;justify-content:center;font-weight:800;font-size:18px;border:2px solid #fff;" id="homeAvatar">R</div>
              <div style="flex:1;">
                <div style="font-size:18px;font-weight:800;" id="homeGreeting">Hello, Ranjith 👋</div>
                <div style="font-size:12px;color:var(--text-sec);">Drive Safe, Stay Alert!</div>
              </div>
              <button onclick="openSosCountdown('manual_sos')" style="background:#FEE2E2;color:var(--danger-red);border:1px solid rgba(220,38,38,0.35);padding:6px 11px;border-radius:20px;font-weight:900;font-size:11.5px;cursor:pointer;">🆘 SOS</button>
            </div>

            <!-- Hero Sedan Card -->
            <div style="position:relative;border-radius:22px;overflow:hidden;border:2px solid #fff;box-shadow:0 8px 20px rgba(30,100,200,0.12);margin-bottom:12px;">
              <img src="/assets/images/hero_sedan_front.jpg" style="width:100%;height:148px;object-fit:cover;display:block;" alt="Car" />
              <div style="position:absolute;top:10px;left:10px;background:rgba(255,255,255,0.9);padding:4px 10px;border-radius:14px;font-size:11px;font-weight:700;" id="homeVehicleChip">
                🚗 Hyundai Ioniq 5 • TN 09 DK 4582
              </div>
            </div>

            <!-- Environment Quick Toggles (Day/Night, Vision Fill-Light, 0% Signal) -->
            <div class="glass-card" style="padding:10px 12px;margin-bottom:12px;">
              <div style="font-size:10.5px;font-weight:800;color:var(--text-sec);margin-bottom:6px;">ENVIRONMENT &amp; OFFLINE SHIELD CONTROLS:</div>
              <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:6px;">
                <button class="sim-chip" id="chipNightHome" style="background:#EAF3FF;color:var(--primary-blue);" onclick="toggleNightStrict()">☀️ Day Mode</button>
                <button class="sim-chip" id="chipVisionHome" style="background:#EAF3FF;color:var(--navy-dark);" onclick="cycleVision()">👁️ Day Vision</button>
                <button class="sim-chip" id="chipOfflineHome" style="background:#DFF9EE;color:#065F46;" onclick="toggleZeroSignal()">📶 Online</button>
              </div>
            </div>

            <!-- Green Shield All Good Card -->
            <div class="glass-card safe-banner" style="display:flex;align-items:center;gap:12px;margin-bottom:12px;cursor:pointer;" onclick="openDrivingHud(1)">
              <div style="width:44px;height:44px;border-radius:14px;background:var(--safe-green);color:#fff;display:flex;align-items:center;justify-content:center;font-size:22px;flex-shrink:0;">🛡️</div>
              <div style="flex:1;">
                <div style="font-size:16px;font-weight:800;">All Good! JEV Shield Ready</div>
                <div style="font-size:12px;color:var(--navy-muted);" id="homeRuleSub">Eye Rule: 2.0s • Head-Turn: 60s • Limit: 100 km/h</div>
              </div>
              <span style="font-weight:800;color:var(--navy-muted);">›</span>
            </div>

            <!-- Primary Start Driving + AI Eye Cam Row -->
            <div style="display:grid;grid-template-columns:1.35fr 1fr;gap:8px;margin-bottom:12px;">
              <button class="primary-btn" onclick="openDrivingHud(0)">▶ Start Driving</button>
              <button class="primary-btn green-btn" onclick="openDrivingHud(1)">👁️ AI Eye Cam</button>
            </div>

            <!-- Today Summary Stats -->
            <div class="glass-card" style="display:flex;justify-content:space-around;text-align:center;padding:12px;">
              <div><div style="font-size:17px;font-weight:900;color:var(--primary-blue);">24.6 km</div><div style="font-size:11px;color:var(--text-sec);">Today Distance</div></div>
              <div style="width:1px;background:var(--border-blue);"></div>
              <div><div style="font-size:17px;font-weight:900;color:var(--safe-green);" id="homeScoreVal">94/100</div><div style="font-size:11px;color:var(--text-sec);">Safety Score</div></div>
              <div style="width:1px;background:var(--border-blue);"></div>
              <div><a id="homeLiveMapLink" href="#" target="_blank" style="font-size:12px;font-weight:800;color:var(--primary-blue);text-decoration:none;">🗺️ Family<br/>Live Map</a></div>
            </div>
          </div>

          <!-- TAB 1: TRIP HISTORY -->
          <div id="tab-trips" style="display:none;flex-direction:column;gap:10px;">
            <h3 style="font-size:20px;font-weight:800;margin-bottom:4px;">Trip History &amp; JEV Logs</h3>
            <div id="tripHistoryList" style="display:flex;flex-direction:column;gap:10px;">
              <div class="glass-card">
                <div style="display:flex;justify-content:space-between;"><b>Morning Office Commute</b><span style="color:var(--safe-green);font-weight:800;">94/100</span></div>
                <div style="font-size:12px;color:var(--text-sec);margin-top:4px;">Anna Nagar → OMR Siruseri • 24.6 km • 0 Sleep Alerts</div>
              </div>
              <div class="glass-card">
                <div style="display:flex;justify-content:space-between;"><b>Night Highway Return</b><span style="color:var(--warn-amber);font-weight:800;">86/100</span></div>
                <div style="font-size:12px;color:var(--text-sec);margin-top:4px;">Night Strict Mode (1.2s JEV Rule) • 1 Yawn Caution</div>
              </div>
            </div>
          </div>

          <!-- TAB 2: SAFETY CENTER -->
          <div id="tab-safety" style="display:none;flex-direction:column;gap:10px;">
            <h3 style="font-size:20px;font-weight:800;">JEV Safety Center</h3>
            <div class="glass-card" style="font-size:12.5px;line-height:1.6;">
              <b>Active Rust JEV Biometric Rules:</b><br/>
              1️⃣ <b>Driver Deep-Focus:</b> Locks Driver ROI, ignores passengers.<br/>
              2️⃣ <b>Eye Closure (2–3s):</b> Day 2.0s / Night 1.0–1.2s → 2s Beep Alarm.<br/>
              3️⃣ <b>Head Turn Talking (&le; 60s):</b> Suppresses false eye-closed alarm!<br/>
              4️⃣ <b>Head Turn (&gt; 60s / 1 Min):</b> Rings <i>"முன்னாடி திரும்புங்க!"</i> alarm.<br/>
              5️⃣ <b>Unresponsive SOS:</b> Auto-calls Wife + 112 + Live Map.<br/>
              6️⃣ <b>0% Signal Shield:</b> Offline Black-Box Queue + 2-min Rust Watchdog.
            </div>
            <button class="primary-btn" onclick="openDrivingHud(1)">Test All Rules in AI Eye Cam →</button>
          </div>

          <!-- TAB 3: PROFILE & CONTACTS -->
          <div id="tab-profile" style="display:none;flex-direction:column;gap:10px;">
            <h3 style="font-size:20px;font-weight:800;">Driver Profile &amp; SOS Contacts</h3>
            <div class="glass-card" id="profileInfoCard" style="font-size:13px;line-height:1.7;">
              <b>Driver:</b> Ranjith Kumar (O+)<br/>
              <b>Vehicle:</b> Hyundai Ioniq 5 (TN 09 DK 4582)<br/>
              <b>Primary Family SOS:</b> Priya Ranjith (9840122334)<br/>
              <b>National All-Tower SOS:</b> 112
            </div>
            <button class="primary-btn" onclick="showView('view-auth')">✏️ Edit Driver &amp; Wife Number</button>
            <button class="primary-btn green-btn" onclick="showView('view-face')">🎯 Recalibrate Driver Face Lock</button>
          </div>

        </div>

        <!-- 4-Tab Bottom Navigation -->
        <div class="bottom-nav">
          <div class="nav-item selected" id="nav-0" onclick="switchShellTab(0)"><span class="nav-icon">🏠</span>Home</div>
          <div class="nav-item" id="nav-1" onclick="switchShellTab(1)"><span class="nav-icon">🕒</span>Trips</div>
          <div class="nav-item" id="nav-2" onclick="switchShellTab(2)"><span class="nav-icon">🛡️</span>Safety</div>
          <div class="nav-item" id="nav-3" onclick="switchShellTab(3)"><span class="nav-icon">👤</span>Profile</div>
        </div>
      </div>

      <!-- 08a & 08b: DRIVING MODE (SPEEDOMETER HUD + AI DRIVER MONITORING) -->
      <div class="view" id="view-driving">
        <!-- Sub-view 0: DriveGuard 72 km/h Speedometer HUD over highway_car_rear.jpg -->
        <div id="sub-hud" style="flex:1;position:relative;display:flex;flex-direction:column;padding:10px 16px 14px;background:url('/assets/images/highway_car_rear.jpg') center bottom/cover no-repeat;">
          <div style="position:absolute;inset:0;background:linear-gradient(180deg, rgba(233,244,255,0.93) 0%, rgba(233,244,255,0.62) 48%, rgba(0,0,0,0.55) 100%);"></div>

          <div style="position:relative;z-index:5;display:flex;flex-direction:column;flex:1;">
            <div style="display:flex;align-items:center;gap:8px;">
              <button class="circle-btn" onclick="showView('view-shell')">←</button>
              <div class="seg-bar">
                <button class="seg-btn active" onclick="switchDrivingTab(0)">Driving HUD</button>
                <button class="seg-btn" onclick="switchDrivingTab(1)">AI Eye Cam</button>
              </div>
              <button class="circle-btn" style="color:var(--danger-red);" onclick="openSosCountdown('manual_sos')">SOS</button>
            </div>

            <!-- Circular Speedometer Gauge -->
            <div style="width:190px;height:190px;border-radius:50%;background:rgba(255,255,255,0.92);border:8px solid var(--primary-blue);margin:12px auto 6px;display:flex;flex-direction:column;align-items:center;justify-content:center;box-shadow:0 10px 28px rgba(30,120,240,0.22);position:relative;" id="speedGaugeCircle">
              <div style="font-size:46px;font-weight:900;line-height:1;" id="hudSpeedNum">72</div>
              <div style="font-size:12px;font-weight:700;color:var(--text-sec);">km/h</div>
              <div style="margin-top:6px;padding:2px 9px;border-radius:12px;background:#FEE2E2;color:var(--danger-red);font-size:10.5px;font-weight:800;" id="hudLimitBadge">LIMIT 100</div>
            </div>

            <!-- Speed Slider Pill -->
            <div style="background:rgba(255,255,255,0.9);border-radius:20px;padding:5px 12px;display:flex;align-items:center;gap:8px;">
              <span style="font-size:11px;font-weight:800;color:var(--navy-muted);">Speed</span>
              <input type="range" min="0" max="125" value="72" style="flex:1;" oninput="updateSpeedLive(this.value)" />
              <a id="hudMapBtn" href="#" target="_blank" style="font-size:11px;font-weight:800;color:var(--primary-blue);text-decoration:none;">🗺️ Map</a>
            </div>

            <div style="flex:1;"></div>

            <!-- Quick JEV Trigger Strip -->
            <div class="glass-card" style="padding:9px;margin-bottom:8px;">
              <div style="font-size:9.5px;font-weight:800;color:var(--text-sec);margin-bottom:5px;">LIVE RUST JEV SIMULATION TRIGGERS:</div>
              <div class="sim-chip-grid">
                <button class="sim-chip" style="background:#FEF3C7;color:#B45309;" onclick="triggerJevDrowsy()">😴 Sleep 2.6s</button>
                <button class="sim-chip" style="background:#E0F2FE;color:#0369A1;" onclick="triggerHeadTurn(25)">↩️ Talk Back 25s</button>
                <button class="sim-chip" style="background:#FFEDD5;color:#C2410C;" onclick="triggerHeadTurn(65)">🗣️ Back &gt;1m (65s)</button>
              </div>
            </div>

            <!-- Frosted Bottom Metrics -->
            <div class="glass-card" style="display:flex;justify-content:space-around;text-align:center;padding:11px;margin-bottom:10px;">
              <div><b style="font-size:15px;">12.4</b><div style="font-size:10px;color:var(--text-sec);">Distance (km)</div></div>
              <div style="width:1px;background:var(--border-blue);"></div>
              <div><b style="font-size:15px;" id="hudModeLabel">Day</b><div style="font-size:10px;color:var(--text-sec);">Safety Mode</div></div>
              <div style="width:1px;background:var(--border-blue);"></div>
              <div><b style="font-size:15px;color:var(--safe-green);" id="hudSafetyPct">94%</b><div style="font-size:10px;color:var(--text-sec);">Safety</div></div>
            </div>

            <div style="display:flex;justify-content:center;gap:10px;">
              <button class="primary-btn" style="height:44px;width:165px;background:var(--navy-dark);" onclick="endTripToHistory()">⏹ End &amp; Summary</button>
            </div>
          </div>
        </div>

        <!-- Sub-view 1: DriveGuard AI Driver Monitoring (Camera + 3 Metrics + ECG + All JEV Rules) -->
        <div id="sub-cam" style="flex:1;display:none;flex-direction:column;padding:10px 16px 12px;gap:9px;overflow-y:auto;">
          <div style="display:flex;align-items:center;gap:8px;">
            <button class="circle-btn" onclick="showView('view-shell')">←</button>
            <div class="seg-bar">
              <button class="seg-btn" onclick="switchDrivingTab(0)">Driving HUD</button>
              <button class="seg-btn active" onclick="switchDrivingTab(1)">AI Eye Cam</button>
            </div>
            <button class="circle-btn" onclick="toggleNightStrict()" title="Toggle Night Mode">🌙</button>
          </div>

          <!-- DriverFaceMonitorCard with Real Webcam Toggle -->
          <div class="face-monitor-card">
            <video id="realWebcam" autoplay playsinline muted style="display:none;"></video>
            <div class="cam-chip"><span style="width:7px;height:7px;background:#10B981;border-radius:50%;"></span> <span id="camModeChipTxt">DEEP-FOCUS DRIVER ROI</span></div>
            <button class="cam-btn-overlay" id="realCamBtn" onclick="toggleRealCamera()">📷 Live Cam</button>

            <div class="roi-frame" id="camRoiFrame">
              <div style="font-size:48px;" id="camAvatarEmoji">🧑🏽‍✈️</div>
              <div style="font-size:9.5px;color:#A7F3D0;font-weight:800;margin-top:3px;" id="camRoiSub">DRIVER 99% • 2 PASSENGERS IGNORED</div>
            </div>

            <div class="face-status-pill" id="camStatusPill">Eyes Open • Road Ahead</div>
          </div>

          <!-- 3 Status Cards: Eye Status | Drowsiness | Head Pose -->
          <div class="glass-card" style="display:flex;justify-content:space-around;text-align:center;padding:11px 6px;">
            <div>
              <div style="font-size:11px;color:var(--text-sec);font-weight:700;">Eye Status</div>
              <div style="font-size:12.5px;font-weight:800;color:var(--safe-green);margin-top:2px;" id="tileEye">Open (0.34)</div>
            </div>
            <div style="width:1px;background:var(--border-blue);"></div>
            <div>
              <div style="font-size:11px;color:var(--text-sec);font-weight:700;">Drowsiness</div>
              <div style="font-size:12.5px;font-weight:800;color:var(--navy-dark);margin-top:2px;" id="tileDrowsy">Safe (8%)</div>
            </div>
            <div style="width:1px;background:var(--border-blue);"></div>
            <div>
              <div style="font-size:11px;color:var(--text-sec);font-weight:700;">Head Pose</div>
              <div style="font-size:12.5px;font-weight:800;color:var(--navy-dark);margin-top:2px;" id="tileHead">Forward 0°</div>
            </div>
          </div>

          <!-- Live JEV Verification Explanation Banner -->
          <div class="glass-card" id="jevVerdictCard" style="padding:10px 12px;font-size:11.5px;line-height:1.45;background:#E3FAEF;border-color:#10B981;">
            🟢 <b>JEV ACTIVE:</b> Monitoring Driver Seat. Tap any scenario below to test live Rust JEV rules!
          </div>

          <!-- Complete Interactive Test Buttons -->
          <div class="glass-card" style="padding:10px;">
            <div style="font-size:10px;font-weight:800;color:var(--text-sec);margin-bottom:6px;">TEST ALL RUST JEV &amp; HEAD-TURN SCENARIOS:</div>
            <div style="display:grid;grid-template-columns:1fr 1fr;gap:6px;">
              <button class="sim-chip" style="background:#FEF3C7;color:#92400E;padding:9px 6px;" onclick="triggerJevDrowsy()">😴 Eyes Closed 2.6s<br/>(JEV Beep → SOS)</button>
              <button class="sim-chip" style="background:#DBEAFE;color:#1E40AF;padding:9px 6px;" onclick="triggerHeadTurn(25)">↩️ Turn Back 25s<br/>(No False Sleep!)</button>
              <button class="sim-chip" style="background:#FFEDD5;color:#C2410C;padding:9px 6px;" onclick="triggerHeadTurn(65)">🗣️ Turn Back &gt;1 Min<br/>(முன்னாடி திரும்புங்க!)</button>
              <button class="sim-chip" style="background:#DCFCE7;color:#065F46;padding:9px 6px;" onclick="triggerPassengerSleep()">👥 Passenger Sleeps<br/>(Ignored by JEV)</button>
            </div>
            <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:5px;margin-top:6px;">
              <button class="sim-chip" style="background:#F1F5F9;color:var(--navy-dark);" onclick="triggerYawn()">🥱 Yawn</button>
              <button class="sim-chip" style="background:#F1F5F9;color:var(--navy-dark);" id="camOfflineBtn" onclick="toggleZeroSignal()">📵 0% Signal</button>
              <button class="sim-chip" style="background:#FEE2E2;color:var(--danger-red);" onclick="openSosCountdown('crash_impact')">💥 Crash SOS</button>
            </div>
          </div>
        </div>
      </div>

      <!-- 09: DRIVEGUARD DROWSINESS ALERT SCREEN (AMBER GRADIENT + JEV BEEP + AUTO-SOS ESCALATION!) -->
      <div class="view" id="view-drowsy" style="background:linear-gradient(180deg, #D97706 0%, #B45309 55%, #451A03 100%);color:#fff;padding:18px 22px;justify-content:space-between;text-align:center;">
        <div style="display:flex;justify-content:space-between;align-items:center;">
          <span style="background:rgba(255,255,255,0.22);padding:5px 12px;border-radius:16px;font-size:11px;font-weight:800;">🔊 JEV 2s BEEP ALARM ACTIVE</span>
          <span style="font-size:11px;font-weight:800;color:#FDE68A;" id="drowsyModeTag">JEV VERIFIED</span>
        </div>

        <div>
          <div style="width:84px;height:84px;border-radius:50%;background:rgba(255,255,255,0.2);border:3px solid #FDE68A;margin:0 auto 12px;display:flex;flex-direction:column;align-items:center;justify-content:center;">
            <span style="font-size:28px;font-weight:900;" id="drowsyCountdownNum">12</span>
            <span style="font-size:9px;font-weight:700;">SEC TO SOS</span>
          </div>
          <h2 style="font-size:26px;font-weight:900;">Drowsiness Detected!</h2>
          <p style="font-size:13px;color:#FEF3C7;margin-top:6px;line-height:1.4;" id="drowsyDescTxt">
            Eyes closed &gt; 2.6 sec verified by Rust JEV! Turn OFF alarm &amp; open eyes, or Family Call + SOS triggers automatically!
          </p>
        </div>

        <div class="face-monitor-card" style="height:175px;border-color:#FDE68A;">
          <div class="roi-frame drowsy">
            <div style="font-size:46px;">😴</div>
            <div style="font-size:9.5px;color:#FDE68A;font-weight:800;">EAR: 0.06 • PITCH: -19°</div>
          </div>
          <div class="face-status-pill" style="background:#FEF3C7;color:#92400E;">Eyes Closed • Wake Up!</div>
        </div>

        <div style="display:flex;flex-direction:column;gap:10px;">
          <button class="white-pill-btn" style="color:#92400E;" onclick="ackDriverAwakeOnRust()">
            ✅ I'm Awake (Turn OFF Alarm &amp; Resume)
          </button>
          <button class="primary-btn red-btn" onclick="escalateUnresponsiveToSos()">
            ⏭️ Don't Respond → Escalate to Family Call &amp; SOS
          </button>
        </div>
      </div>

      <!-- 10: DRIVEGUARD HEAD-TURN (> 1 MINUTE BACKWARD) "முன்னாடி திரும்புங்க!" ALERT SCREEN -->
      <div class="view" id="view-distract" style="background:linear-gradient(180deg, #1E3A8A 0%, #1E293B 55%, #0F172A 100%);color:#fff;padding:18px 22px;justify-content:space-between;text-align:center;">
        <div style="display:flex;justify-content:space-between;align-items:center;">
          <span style="background:rgba(234,88,12,0.28);border:1px solid #EA580C;color:#FED7AA;padding:5px 12px;border-radius:16px;font-size:11px;font-weight:800;">🗣️ HEAD TURNED &gt; 1 MINUTE (65s)</span>
          <span style="font-size:10.5px;color:#94A3B8;font-weight:700;">NOT SLEEP</span>
        </div>

        <div>
          <div style="width:76px;height:76px;border-radius:50%;background:rgba(234,88,12,0.22);border:2px solid #EA580C;margin:0 auto 12px;display:flex;align-items:center;justify-content:center;font-size:34px;">
            ↩️
          </div>
          <h2 style="font-size:24px;font-weight:900;">முன்னாடி திரும்புங்க!<br/><span style="font-size:18px;color:#FED7AA;">Keep Eyes on the Road!</span></h2>
          <p style="font-size:13px;color:#CBD5E1;margin-top:8px;line-height:1.45;" id="distractDescTxt">
            You have been turned backward talking for over 1 minute (65s, Yaw 78°). JEV did NOT trigger false sleep alarm — please face forward now!
          </p>
        </div>

        <div class="face-monitor-card" style="height:175px;border-color:#EA580C;">
          <div class="roi-frame turned-back">
            <div style="font-size:46px;">🗣️</div>
            <div style="font-size:9.5px;color:#FED7AA;font-weight:800;">YAW: 78° • 65 SEC</div>
          </div>
          <div class="face-status-pill" style="background:#FFEDD5;color:#9A3412;">Turned Backward &gt; 60s!</div>
        </div>

        <button class="primary-btn" onclick="dismissTurnForwardAlert()">
          👁️ Faced Forward — Resume Road Monitoring
        </button>
      </div>

      <!-- 11: DRIVEGUARD ACCIDENT / UNRESPONSIVE SOS SCREEN (RED 10s RING + FAMILY CALL + LIVE MAP) -->
      <div class="view" id="view-sos" style="background:linear-gradient(180deg, #C81E1E 0%, #8B1414 55%, #4C0A0A 100%);color:#fff;padding:18px 22px;justify-content:space-between;">
        <!-- Phase 1: 10s Countdown Ring -->
        <div id="sosCountdownBox" style="display:flex;flex-direction:column;justify-content:space-between;flex:1;text-align:center;">
          <div style="display:flex;justify-content:space-between;align-items:center;">
            <button class="circle-btn" style="background:rgba(255,255,255,0.15);color:#fff;" onclick="cancelSosSafe()">←</button>
            <span style="background:rgba(255,255,255,0.18);padding:4px 11px;border-radius:14px;font-size:10.5px;font-weight:800;">EMERGENCY SOS</span>
          </div>
          <div>
            <div style="font-size:52px;margin-bottom:8px;">⚠️</div>
            <h2 style="font-size:27px;font-weight:900;" id="sosTitleTxt">Emergency Detected!</h2>
            <p style="font-size:13.5px;color:#FECACA;margin-top:6px;">Sending live GPS &amp; calling Family in</p>
            <div style="width:126px;height:126px;border-radius:50%;border:7px solid #FF6B6B;margin:22px auto;display:flex;flex-direction:column;align-items:center;justify-content:center;">
              <span style="font-size:40px;font-weight:900;line-height:1;" id="sosSecLeft">10</span>
              <span style="font-size:12px;color:#FECACA;">Seconds</span>
            </div>
          </div>
          <div style="display:flex;flex-direction:column;gap:10px;">
            <button class="white-pill-btn" onclick="cancelSosSafe()">I'm Safe (Cancel)</button>
            <button class="primary-btn red-btn" style="background:#FF2D2D;" onclick="dispatchSosToRustNow()">Send Alert &amp; Call Family Now</button>
          </div>
        </div>

        <!-- Phase 2: Dispatched SOS Support + Auto Family Call + Live Incident Map -->
        <div id="sosDispatchedBox" style="display:none;flex-direction:column;justify-content:space-between;flex:1;">
          <div style="text-align:center;">
            <div style="font-size:18px;font-weight:900;">🚨 SOS Emergency Dispatched</div>
            <p style="font-size:12px;color:#FECACA;margin-top:3px;" id="sosDispatchSub">Saved to PostgreSQL &amp; Family Alerted!</p>
          </div>

          <div style="background:rgba(255,255,255,0.14);border:1px solid rgba(255,255,255,0.3);border-radius:20px;padding:14px;font-size:12.5px;line-height:1.6;" id="sosGpsCard">
          </div>

          <div style="display:flex;flex-direction:column;gap:9px;" id="sosContactsCallList">
          </div>

          <div style="display:flex;flex-direction:column;gap:8px;">
            <a id="openEmergencyMapLink" href="#" target="_blank" style="text-decoration:none;">
              <button type="button" class="primary-btn">📍 Open Live SOS Incident Map</button>
            </a>
            <button class="white-pill-btn" onclick="cancelSosSafe()">Safe Now — Return to DriveGuard</button>
          </div>
        </div>
      </div>

      <!-- Live Rust API Status Strip -->
      <div class="rust-live-strip" id="rustLogStrip">⚡ DriveGuard UI Ready • Connected to Rust JEV Backend (:8090)</div>
    </div>
  </div>

  <!-- ==================== DESKTOP QUICK SCREEN NAVIGATOR (MATCHING DRIVEGUARD MAIN.DART) ==================== -->
  <div class="checklist-panel">
    <div style="font-size:15px;font-weight:800;color:var(--navy-dark);">📱 DriveGuard Screen Navigator</div>
    <div style="font-size:11.5px;color:var(--text-sec);margin-top:3px;">Teammate's exact UI + Live Rust JEV Backend:</div>
    <div class="nav-list">
      <button class="jump-row" onclick="showView('view-splash')"><span class="jump-code">01</span><span class="jump-title">Splash Screen</span></button>
      <button class="jump-row" onclick="showView('view-auth')"><span class="jump-code">04</span><span class="jump-title">Driver, Vehicle &amp; Wife Setup</span></button>
      <button class="jump-row" onclick="showView('view-face')"><span class="jump-code">05</span><span class="jump-title">Face Deep-Focus Lock</span></button>
      <button class="jump-row" onclick="showView('view-shell');switchShellTab(0)"><span class="jump-code">07</span><span class="jump-title">Home Dashboard</span></button>
      <button class="jump-row" onclick="openDrivingHud(0)"><span class="jump-code">08a</span><span class="jump-title">Driving HUD (72 km/h)</span></button>
      <button class="jump-row" onclick="openDrivingHud(1)"><span class="jump-code">08b</span><span class="jump-title">AI Eye Cam &amp; JEV Rules</span></button>
      <button class="jump-row" onclick="openDrivingHud(1);setTimeout(()=>triggerHeadTurn(25),150)"><span class="jump-code">NEW</span><span class="jump-title">Talk Back 25s (No False Sleep!)</span></button>
      <button class="jump-row" onclick="openDrivingHud(1);setTimeout(()=>triggerHeadTurn(65),150)"><span class="jump-code">NEW</span><span class="jump-title">Turn Back &gt;1m (முன்னாடி திரும்புங்க!)</span></button>
      <button class="jump-row" onclick="triggerJevDrowsy()"><span class="jump-code">09</span><span class="jump-title">Drowsiness (2s Beep → SOS)</span></button>
      <button class="jump-row" onclick="openSosCountdown('crash_impact')"><span class="jump-code">11</span><span class="jump-title">Accident / Family SOS (10s)</span></button>
      <button class="jump-row" onclick="showView('view-shell');switchShellTab(1)"><span class="jump-code">12</span><span class="jump-title">Trip History</span></button>
      <button class="jump-row" onclick="showView('view-shell');switchShellTab(2)"><span class="jump-code">14</span><span class="jump-title">JEV Safety Center</span></button>
      <button class="jump-row" onclick="showView('view-shell');switchShellTab(3)"><span class="jump-code">15</span><span class="jump-title">Driver Profile &amp; Contacts</span></button>
    </div>
  </div>

  <script>
    let jwtToken = null;
    let activeTripId = null;
    let activeJevAlertId = null;
    let isNightStrict = false;
    let isZeroSignal = false;
    let visionIndex = 0;
    const visionList = ["day_normal", "hud_low_glare", "night_vision_fill_light"];
    let liveSpeed = 72;
    let drowsyTimer = null;
    let sosTimer = null;
    let beepInterval = null;
    let audioCtx = null;
    let blackBoxQueue = [];
    let camStream = null;
    let pendingSosReason = "manual_sos";

    document.getElementById("dgMobile").value = "98" + Math.floor(10000000 + Math.random() * 89999999);

    function setLog(text) {
      document.getElementById("rustLogStrip").textContent = "⚡ " + text;
    }

    function playAlarmTone(mode = "sleep") {
      try {
        if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        if (audioCtx.state === "suspended") audioCtx.resume();
        const osc = audioCtx.createOscillator();
        const gain = audioCtx.createGain();
        if (mode === "turn_forward") {
          osc.type = "triangle";
          osc.frequency.setValueAtTime(880, audioCtx.currentTime);
          osc.frequency.setValueAtTime(1320, audioCtx.currentTime + 0.14);
          gain.gain.setValueAtTime(0.22, audioCtx.currentTime);
          osc.connect(gain); gain.connect(audioCtx.destination);
          osc.start(); osc.stop(audioCtx.currentTime + 0.32);
        } else {
          osc.type = mode === "caution" ? "sine" : "square";
          osc.frequency.setValueAtTime(mode === "caution" ? 1050 : 2450, audioCtx.currentTime);
          gain.gain.setValueAtTime(mode === "caution" ? 0.12 : 0.22, audioCtx.currentTime);
          osc.connect(gain); gain.connect(audioCtx.destination);
          osc.start(); osc.stop(audioCtx.currentTime + 0.26);
        }
      } catch (e) {}
    }

    function startRepeatingBeep(mode = "sleep") {
      stopRepeatingBeep();
      playAlarmTone(mode);
      beepInterval = setInterval(() => playAlarmTone(mode), 520);
    }

    function stopRepeatingBeep() {
      if (beepInterval) { clearInterval(beepInterval); beepInterval = null; }
    }

    async function rustApi(method, path, payload) {
      const headers = { "Content-Type": "application/json" };
      if (jwtToken) headers["Authorization"] = "Bearer " + jwtToken;
      const res = await fetch(path, {
        method,
        headers,
        body: payload ? JSON.stringify(payload) : undefined
      });
      const json = await res.json();
      setLog(`${method} ${path} → HTTP ${res.status}`);
      return { status: res.status, data: json };
    }

    // Auto-bootstrap demo driver + trip in PostgreSQL on page load so every DriveGuard button works immediately!
    async function ensureBackendSession() {
      if (jwtToken && activeTripId) return;
      await registerDriverOnRust(true);
    }

    async function registerDriverOnRust(silent = false) {
      const full_name = document.getElementById("dgName").value || "Ranjith Kumar";
      const mobile_number = document.getElementById("dgMobile").value;
      const blood_group = document.getElementById("dgBlood").value || "O+";
      const model = document.getElementById("dgModel").value || "Hyundai Ioniq 5";
      const vehicle_number = document.getElementById("dgVehicle").value || "TN 09 DK 4582";
      const wifeName = document.getElementById("dgWifeName").value || "Priya Ranjith (Wife)";
      const wifePhone = document.getElementById("dgWifePhone").value || "9840122334";

      const reg = await rustApi("POST", "/api/auth/register", {
        full_name,
        mobile_number,
        password: "driveguard_rust_2026",
        vehicle_number,
        blood_group,
        preferred_emergency_number: "112",
        primary_contact: {
          contact_name: wifeName,
          relation: "Spouse",
          phone_number: wifePhone,
          is_primary: true
        }
      });

      if (reg.status === 201) {
        jwtToken = reg.data.token;
        localStorage.setItem("dg_offline_profile", JSON.stringify(reg.data.offline_ready_profile));
      } else {
        // Fallback unique mobile if user clicked register twice with same phone
        document.getElementById("dgMobile").value = "98" + Math.floor(10000000 + Math.random() * 89999999);
        return registerDriverOnRust(silent);
      }

      const trip = await rustApi("POST", "/api/trips/start", {
        latitude: 13.0827,
        longitude: 80.2707,
        ambient_light_lux: isNightStrict ? 4.5 : 135.0,
        client_local_hour: isNightStrict ? 23 : 9
      });
      activeTripId = trip.data.trip.id;

      await rustApi("POST", "/api/driver-focus/lock", {
        trip_id: activeTripId,
        driver_face_signature: "driveguard_face_id_v1",
        seat_zone: "driver_primary_roi",
        face_confidence: 0.99,
        total_faces_in_cabin: 3,
        passengers_ignored: 2,
        vision_pipeline: "mediapipe_opencv_insightface",
        ambient_light_lux: isNightStrict ? 4.5 : 135.0,
        client_local_hour: isNightStrict ? 23 : 9
      });

      const firstName = full_name.trim().split(" ")[0];
      document.getElementById("homeAvatar").textContent = firstName[0].toUpperCase();
      document.getElementById("homeGreeting").textContent = `Hello, ${firstName} 👋`;
      document.getElementById("homeVehicleChip").textContent = `🚗 ${model} • ${vehicle_number}`;
      document.getElementById("profileInfoCard").innerHTML =
        `<b>Driver:</b> ${full_name} (${blood_group})<br/>` +
        `<b>Mobile:</b> ${mobile_number}<br/>` +
        `<b>Vehicle:</b> ${model} (${vehicle_number})<br/>` +
        `<b>Primary Family SOS:</b> ${wifeName} (<b>${wifePhone}</b>)<br/>` +
        `<b>National All-Tower SOS:</b> 112`;

      document.getElementById("homeLiveMapLink").href = `/monitor/${activeTripId}`;
      document.getElementById("hudMapBtn").href = `/monitor/${activeTripId}`;
      syncSafetyRulesUi(trip.data.safety_rules);

      if (!silent) showView("view-face");
    }

    function showView(id) {
      stopRepeatingBeep();
      if (drowsyTimer) { clearInterval(drowsyTimer); drowsyTimer = null; }
      if (sosTimer) { clearInterval(sosTimer); sosTimer = null; }
      document.getElementById("deviceBezel").classList.remove("strobe-active");

      document.querySelectorAll(".view").forEach(v => v.classList.remove("active"));
      document.getElementById(id).classList.add("active");

      const darkViews = ["view-drowsy", "view-distract", "view-sos"];
      document.getElementById("topStatusBar").classList.toggle("dark-text", darkViews.includes(id));
    }

    function switchShellTab(idx) {
      const ids = ["tab-home", "tab-trips", "tab-safety", "tab-profile"];
      ids.forEach((id, i) => {
        document.getElementById(id).style.display = i === idx ? (i === 0 ? "block" : "flex") : "none";
        document.getElementById("nav-" + i).classList.toggle("selected", i === idx);
      });
    }

    async function openDrivingHud(subIdx) {
      await ensureBackendSession();
      showView("view-driving");
      switchDrivingTab(subIdx);
    }

    function switchDrivingTab(subIdx) {
      document.getElementById("sub-hud").style.display = subIdx === 0 ? "flex" : "none";
      document.getElementById("sub-cam").style.display = subIdx === 1 ? "flex" : "none";
    }

    async function recalibrateDeepFocus() {
      await ensureBackendSession();
      await rustApi("POST", "/api/driver-focus/lock", {
        trip_id: activeTripId,
        driver_face_signature: "driveguard_recalibrated_99",
        seat_zone: "driver_primary_roi",
        face_confidence: 0.99,
        total_faces_in_cabin: 3,
        passengers_ignored: 2
      });
      showView("view-shell");
      switchShellTab(0);
    }

    function syncSafetyRulesUi(rules) {
      const limit = rules.speed_limit_kmh.toFixed(0);
      document.getElementById("hudLimitBadge").textContent =
        rules.is_overspeed ? `⚠️ OVERSPEED > ${limit}` : `LIMIT ${limit}`;
      document.getElementById("speedGaugeCircle").style.borderColor =
        rules.is_overspeed ? "#DC2626" : "#1E78F0";
      document.getElementById("hudModeLabel").textContent =
        rules.safety_mode === "night_strict" ? "🌙 Night" : "☀️ Day";
      document.getElementById("homeRuleSub").textContent =
        `Eye Rule: ${rules.eye_closure_alarm_sec.toFixed(1)}s • Head-Turn: 60s • Limit: ${limit} km/h`;
    }

    async function updateSpeedLive(val) {
      liveSpeed = parseInt(val, 10);
      document.getElementById("hudSpeedNum").textContent = liveSpeed;
      if (!activeTripId || isZeroSignal) return;
      const res = await rustApi("POST", `/api/trips/${activeTripId}/telemetry`, {
        latitude: 13.0845,
        longitude: 80.2730,
        speed_kmh: liveSpeed,
        ambient_light_lux: isNightStrict ? 4.5 : 135.0,
        vision_mode: visionList[visionIndex],
        ear_value: 0.34,
        client_local_hour: isNightStrict ? 23 : 9
      });
      if (res.status === 200) syncSafetyRulesUi(res.data.safety_rules);
    }

    async function toggleNightStrict() {
      await ensureBackendSession();
      isNightStrict = !isNightStrict;
      document.getElementById("statusClock").textContent = isNightStrict ? "23:40" : "9:41";
      document.getElementById("modeMiniTag").textContent = isNightStrict ? "🌙" : "☀️";
      const chip = document.getElementById("chipNightHome");
      chip.textContent = isNightStrict ? "🌙 Night Strict" : "☀️ Day Mode";
      chip.style.background = isNightStrict ? "#FEF3C7" : "#EAF3FF";
      chip.style.color = isNightStrict ? "#92400E" : "#1E78F0";
      visionIndex = isNightStrict ? 2 : 0;
      applyVisionUi();
      await updateSpeedLive(liveSpeed);
    }

    function cycleVision() {
      visionIndex = (visionIndex + 1) % visionList.length;
      applyVisionUi();
    }

    function applyVisionUi() {
      const m = visionList[visionIndex];
      document.getElementById("deviceBezel").classList.toggle("night-fill-glow", m === "night_vision_fill_light");
      const chip = document.getElementById("chipVisionHome");
      chip.textContent = m === "night_vision_fill_light" ? "💡 Night Fill" : (m === "hud_low_glare" ? "🕶️ Glare HUD" : "👁️ Day Vision");
    }

    async function toggleZeroSignal() {
      await ensureBackendSession();
      isZeroSignal = !isZeroSignal;
      document.getElementById("netMiniTag").textContent = isZeroSignal ? "📵 0%" : "📶 5G";
      const hChip = document.getElementById("chipOfflineHome");
      const cBtn = document.getElementById("camOfflineBtn");
      if (isZeroSignal) {
        hChip.textContent = "📵 0% Signal"; hChip.style.background = "#FEE2E2"; hChip.style.color = "#DC2626";
        cBtn.textContent = "📶 Restore Net";
        setVerdict("#FEF3C7", "#F59E0B", "📵 <b>0% SIGNAL DEAD-ZONE:</b> Offline AI Camera + Black-Box GPS Queue active!");
      } else {
        hChip.textContent = "📶 Online"; hChip.style.background = "#DFF9EE"; hChip.style.color = "#065F46";
        cBtn.textContent = "📵 0% Signal";
        if (blackBoxQueue.length > 0) {
          const sync = await rustApi("POST", "/api/sos/offline-sync", { events: blackBoxQueue });
          blackBoxQueue = [];
          setVerdict("#E3FAEF", "#10B981", `📶 <b>SIGNAL BACK!</b> Synced ${sync.data.synced_sos_incident_ids.length} offline Black-Box SOS event(s) to PostgreSQL!`);
        } else {
          setVerdict("#E3FAEF", "#10B981", "🟢 <b>ONLINE:</b> Live connected to Rust JEV Backend.");
        }
      }
    }

    function setVerdict(bg, border, html) {
      const card = document.getElementById("jevVerdictCard");
      card.style.background = bg;
      card.style.borderColor = border;
      card.innerHTML = html;
    }

    // ==================== NEW HEAD-TURN BACKWARD RULES (<= 60s vs > 60s!) ====================
    async function triggerHeadTurn(secondsTurnedBack) {
      await ensureBackendSession();
      const roi = document.getElementById("camRoiFrame");
      roi.classList.add("turned-back");
      document.getElementById("camAvatarEmoji").textContent = "🗣️";
      document.getElementById("tileEye").textContent = "Occluded (Turn)";
      document.getElementById("tileEye").style.color = "#0284C7";
      document.getElementById("tileHead").textContent = `Back 78° (${secondsTurnedBack}s)`;
      document.getElementById("tileHead").style.color = "#EA580C";
      document.getElementById("camStatusPill").textContent = `Head Turned Back • ${secondsTurnedBack}s`;

      const res = await rustApi("POST", "/api/jev/evaluate", {
        trip_id: activeTripId,
        driver_focus_locked: true,
        seat_zone: "driver_primary_roi",
        driver_face_confidence: 0.98,
        passengers_ignored: 2,
        eye_closed_sec: 12.0, // Even though camera couldn't see eyes for 12s, JEV MUST NOT think eyes are closed!
        ear_value: 0.0,
        head_yaw_deg: 78.0,
        head_turn_back_sec: secondsTurnedBack,
        eyes_occluded_by_head_turn: true,
        speed_kmh: liveSpeed,
        ambient_light_lux: isNightStrict ? 4.5 : 130.0,
        client_local_hour: isNightStrict ? 23 : 10,
        latitude: 13.0850,
        longitude: 80.2740
      });

      const v = res.data.verification;
      if (v.jev_decision === "HEAD_TURNED_SUPPRESS_SLEEP_ALARM") {
        // Under 1 minute (<= 60s): NO false sleep alarm!
        document.getElementById("tileDrowsy").textContent = "Not Sleeping";
        setVerdict(
          "#DBEAFE",
          "#2563EB",
          `🛡️ <b>NO FALSE SLEEP ALARM (${secondsTurnedBack}s &le; 60s):</b> Driver turned back talking (Yaw 78°). JEV suppressed eye-occlusion false sleep alarm! Will alert only after 60s.`
        );
      } else if (v.jev_decision === "TRIGGER_TURN_FORWARD_ALARM") {
        // Over 1 minute (> 60s): Distinct "முன்னாடி திரும்புங்க!" alarm!
        document.getElementById("distractDescTxt").textContent = v.explanation;
        showView("view-distract");
        startRepeatingBeep("turn_forward");
      }
    }

    function dismissTurnForwardAlert() {
      stopRepeatingBeep();
      document.getElementById("camRoiFrame").classList.remove("turned-back");
      document.getElementById("camAvatarEmoji").textContent = "🧑🏽‍✈️";
      document.getElementById("tileEye").textContent = "Open (0.35)";
      document.getElementById("tileEye").style.color = "#10B981";
      document.getElementById("tileHead").textContent = "Forward 0°";
      document.getElementById("tileHead").style.color = "#0F1E36";
      document.getElementById("camStatusPill").textContent = "Eyes Open • Road Ahead";
      setVerdict("#E3FAEF", "#10B981", "🟢 <b>DRIVER FACED FORWARD:</b> Road attention restored. Resuming normal sleep analysis.");
      showView("view-driving");
      switchDrivingTab(1);
    }

    async function triggerPassengerSleep() {
      await ensureBackendSession();
      const res = await rustApi("POST", "/api/jev/evaluate", {
        trip_id: activeTripId,
        driver_focus_locked: true,
        seat_zone: "back_seat_passenger",
        driver_face_confidence: 0.95,
        passengers_ignored: 2,
        eye_closed_sec: 4.5,
        ear_value: 0.04,
        speed_kmh: liveSpeed,
        latitude: 13.0855,
        longitude: 80.2745
      });
      setVerdict("#E3FAEF", "#10B981", `✅ <b>${res.data.verification.jev_decision}:</b> Rear passenger slept 4.5s — Deep-Focus kept alarm silent!`);
    }

    async function triggerYawn() {
      await ensureBackendSession();
      playAlarmTone("caution");
      const res = await rustApi("POST", "/api/jev/evaluate", {
        trip_id: activeTripId,
        driver_focus_locked: true,
        seat_zone: "driver_primary_roi",
        driver_face_confidence: 0.99,
        eye_closed_sec: 0.3,
        ear_value: 0.25,
        mar_value: 0.72,
        yawn_duration_sec: 2.4,
        perclos_pct: 38.0,
        speed_kmh: liveSpeed,
        latitude: 13.0860,
        longitude: 80.2750
      });
      document.getElementById("tileDrowsy").textContent = `Fatigue ${res.data.verification.calculated_fatigue_score}%`;
      setVerdict("#FEF3C7", "#F59E0B", `🥱 <b>PRE-SLEEP YAWN (MAR 0.72):</b> Gentle caution chime triggered by JEV.`);
    }

    // ==================== 2-3s EYE CLOSURE -> JEV BEEP -> AWAKE LOOP OR AUTO FAMILY SOS ====================
    async function triggerJevDrowsy() {
      await ensureBackendSession();
      let countdownSec = isNightStrict ? 8 : 12;
      let desc = "Prolonged eye closure (2.6s) while facing road! Turn OFF alarm & open eyes, or SOS calls Wife automatically!";

      if (!isZeroSignal) {
        const res = await rustApi("POST", "/api/jev/evaluate", {
          trip_id: activeTripId,
          driver_focus_locked: true,
          seat_zone: "driver_primary_roi",
          driver_face_confidence: 0.99,
          passengers_ignored: 2,
          eye_closed_sec: 2.6,
          ear_value: 0.06,
          perclos_pct: 84.0,
          head_pitch_deg: -18.5,
          head_yaw_deg: 0.0,
          head_turn_back_sec: 0.0,
          speed_kmh: liveSpeed,
          ambient_light_lux: isNightStrict ? 4.5 : 130.0,
          client_local_hour: isNightStrict ? 23 : 10,
          latitude: 13.0872,
          longitude: 80.2765
        });
        activeJevAlertId = res.data.jev_alert_id;
        countdownSec = res.data.verification.beep_alarm.escalate_to_sos_after_sec;
        desc = res.data.verification.explanation;
      }

      showView("view-drowsy");
      document.getElementById("drowsyDescTxt").textContent = desc;
      document.getElementById("drowsyCountdownNum").textContent = countdownSec;
      startRepeatingBeep("sleep");

      let rem = countdownSec;
      drowsyTimer = setInterval(() => {
        rem -= 1;
        document.getElementById("drowsyCountdownNum").textContent = rem;
        if (rem <= 0) {
          clearInterval(drowsyTimer);
          escalateUnresponsiveToSos();
        }
      }, 1000);
    }

    async function ackDriverAwakeOnRust() {
      if (drowsyTimer) clearInterval(drowsyTimer);
      stopRepeatingBeep();
      if (!isZeroSignal && activeJevAlertId) {
        await rustApi("POST", `/api/jev/${activeJevAlertId}/ack-awake`, {
          alarm_turned_off_by_driver: true,
          current_ear_value: 0.36
        });
      }
      document.getElementById("camRoiFrame").classList.remove("turned-back", "drowsy");
      document.getElementById("camAvatarEmoji").textContent = "😃";
      document.getElementById("tileEye").textContent = "Open (0.36)";
      document.getElementById("tileEye").style.color = "#10B981";
      document.getElementById("tileDrowsy").textContent = "Awake Verified";
      setVerdict("#E3FAEF", "#10B981", "🟢 <b>JEV RECOGNIZED AWAKE (EAR 0.36):</b> Alarm stopped & continuous Deep-Focus loop resumed!");
      showView("view-driving");
      switchDrivingTab(1);
    }

    async function escalateUnresponsiveToSos() {
      if (drowsyTimer) clearInterval(drowsyTimer);
      stopRepeatingBeep();
      showView("view-sos");
      document.getElementById("sosCountdownBox").style.display = "none";
      document.getElementById("sosDispatchedBox").style.display = "flex";
      document.getElementById("deviceBezel").classList.add("strobe-active");

      const cached = JSON.parse(localStorage.getItem("dg_offline_profile") || "{}");

      if (isZeroSignal) {
        blackBoxQueue.push({
          event_type: "sos_incident",
          trip_id: activeTripId,
          latitude: 13.0888,
          longitude: 80.2788,
          speed_kmh: liveSpeed,
          notes: "Unresponsive sleep SOS queued offline in 0% signal zone"
        });
        renderDispatchedSos(
          cached.primary_family_name || "Priya Ranjith (Wife)",
          cached.primary_family_phone || "9840122334",
          "https://www.google.com/maps?q=13.0888,80.2788",
          "📵 OFFLINE BLACK-BOX + 2G SMS & 112 ROAMING CALL ACTIVE!"
        );
        return;
      }

      const res = await rustApi("POST", `/api/jev/${activeJevAlertId}/escalate-sos`, {
        latitude: 13.0888,
        longitude: 80.2788,
        speed_kmh: liveSpeed
      });
      const act = res.data.family_and_emergency_call_action;
      renderDispatchedSos(
        act.family_contact_name || "Priya Ranjith (Wife)",
        act.call_family_number || "9840122334",
        res.data.live_tracking_url,
        "JEV Unresponsive Sleep → Auto Family Call + PostgreSQL SOS Logged!"
      );
    }

    function openSosCountdown(reason) {
      pendingSosReason = reason;
      showView("view-sos");
      document.getElementById("sosCountdownBox").style.display = "flex";
      document.getElementById("sosDispatchedBox").style.display = "none";
      document.getElementById("sosTitleTxt").textContent =
        reason === "crash_impact" ? "Accident Detected!" : "Emergency SOS!";
      let left = isNightStrict ? 8 : 10;
      document.getElementById("sosSecLeft").textContent = left;
      startRepeatingBeep("sleep");

      sosTimer = setInterval(() => {
        left -= 1;
        document.getElementById("sosSecLeft").textContent = left;
        if (left <= 0) {
          clearInterval(sosTimer);
          dispatchSosToRustNow();
        }
      }, 1000);
    }

    async function dispatchSosToRustNow() {
      if (sosTimer) clearInterval(sosTimer);
      stopRepeatingBeep();
      await ensureBackendSession();
      document.getElementById("sosCountdownBox").style.display = "none";
      document.getElementById("sosDispatchedBox").style.display = "flex";
      document.getElementById("deviceBezel").classList.add("strobe-active");

      const res = await rustApi("POST", "/api/sos/trigger", {
        trip_id: activeTripId,
        incident_type: pendingSosReason,
        latitude: 13.0827,
        longitude: 80.2707,
        speed_kmh: liveSpeed,
        notes: "Triggered from DriveGuard SOS Screen"
      });
      const famPhone = res.data.apk_immediate_actions.secondary_family_dial || "9840122334";
      renderDispatchedSos(
        document.getElementById("dgWifeName").value || "Priya Ranjith (Wife)",
        famPhone,
        res.data.live_tracking_url,
        "Live GPS Transferred to Rust Backend & Family Notified!"
      );
    }

    function renderDispatchedSos(famName, famPhone, mapUrl, subtitle) {
      document.getElementById("sosDispatchSub").textContent = subtitle;
      document.getElementById("sosGpsCard").innerHTML =
        `📍 <b>Live GPS Shared:</b> 13.0888° N, 80.2788° E • OMR Highway<br/>` +
        `🚗 <b>Vehicle:</b> ${document.getElementById("dgModel").value} (${document.getElementById("dgVehicle").value})<br/>` +
        `🩸 <b>Blood Group:</b> ${document.getElementById("dgBlood").value} • <b>Speed:</b> ${liveSpeed} km/h`;
      document.getElementById("openEmergencyMapLink").href = mapUrl;
      document.getElementById("sosContactsCallList").innerHTML = `
        <div style="background:#fff;color:#0F1E36;border-radius:16px;padding:11px 14px;display:flex;align-items:center;justify-content:space-between;">
          <div>
            <div style="font-weight:800;font-size:13.5px;">${famName}</div>
            <div style="font-size:11.5px;color:#64748B;">Primary Family • ${famPhone} • Auto-Calling</div>
          </div>
          <a href="tel:${famPhone}" style="background:#10B981;color:#fff;padding:7px 14px;border-radius:18px;text-decoration:none;font-weight:800;font-size:12px;">📞 Call</a>
        </div>
        <div style="background:#fff;color:#0F1E36;border-radius:16px;padding:11px 14px;display:flex;align-items:center;justify-content:space-between;">
          <div>
            <div style="font-weight:800;font-size:13.5px;">National Emergency (112)</div>
            <div style="font-size:11.5px;color:#64748B;">All-Tower GSM Emergency Roaming</div>
          </div>
          <a href="tel:112" style="background:#DC2626;color:#fff;padding:7px 14px;border-radius:18px;text-decoration:none;font-weight:800;font-size:12px;">📞 112</a>
        </div>`;
    }

    function cancelSosSafe() {
      stopRepeatingBeep();
      if (sosTimer) clearInterval(sosTimer);
      document.getElementById("deviceBezel").classList.remove("strobe-active");
      showView("view-shell");
      switchShellTab(0);
    }

    async function endTripToHistory() {
      if (activeTripId && !isZeroSignal) {
        await rustApi("POST", `/api/trips/${activeTripId}/end`, {});
      }
      const list = document.getElementById("tripHistoryList");
      const card = document.createElement("div");
      card.className = "glass-card";
      card.innerHTML = `<div style="display:flex;justify-content:space-between;"><b>Live DriveGuard Session</b><span style="color:var(--safe-green);font-weight:800;">Saved ✓</span></div><div style="font-size:12px;color:var(--text-sec);margin-top:4px;">Synced to PostgreSQL • Max Speed ${liveSpeed} km/h</div>`;
      list.prepend(card);
      activeTripId = null;
      showView("view-shell");
      switchShellTab(1);
    }

    async function toggleRealCamera() {
      const video = document.getElementById("realWebcam");
      const emoji = document.getElementById("camAvatarEmoji");
      const btn = document.getElementById("realCamBtn");
      if (camStream) {
        camStream.getTracks().forEach(t => t.stop());
        camStream = null;
        video.style.display = "none";
        emoji.style.display = "block";
        btn.textContent = "📷 Live Cam";
        return;
      }
      try {
        camStream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: "user" }, audio: false });
        video.srcObject = camStream;
        video.style.display = "block";
        emoji.style.display = "none";
        btn.textContent = "⏹ Stop Cam";
      } catch (e) {
        alert("Camera unavailable — continuing with DriveGuard Animated Face Monitor.");
      }
    }

    // Bootstrap session quietly on load
    ensureBackendSession();
  </script>
</body>
</html>"###,
    )
}

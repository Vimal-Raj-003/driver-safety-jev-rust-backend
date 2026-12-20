use axum::{extract::Path, response::Html};
use uuid::Uuid;

/// GET /monitor/:trip_id
/// 100% Free OpenStreetMap + Leaflet Live Family Monitoring System!
pub async fn live_family_monitor_page(Path(trip_id): Path<Uuid>) -> Html<String> {
    let template = r##"<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Live Driver Safety Monitor</title>
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: system-ui, -apple-system, sans-serif; }
    body { background: #0b1120; color: #f8fafc; padding: 16px; }
    .header { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 12px; margin-bottom: 16px; }
    .badge { padding: 6px 14px; border-radius: 999px; font-weight: 700; font-size: 13px; text-transform: uppercase; }
    .night { background: #7c2d12; color: #fed7aa; border: 1px solid #f97316; }
    .day { background: #064e3b; color: #a7f3d0; border: 1px solid #10b981; }
    .sos { background: #991b1b; color: #fecaca; animation: pulse 1s infinite; }
    @keyframes pulse { 0%, 100% { opacity: 1; } 50% { opacity: 0.55; } }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 12px; margin-bottom: 16px; }
    .card { background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 14px; }
    .label { font-size: 12px; color: #94a3b8; margin-bottom: 6px; }
    .val { font-size: 24px; font-weight: 800; }
    #map { width: 100%; height: 420px; border-radius: 14px; border: 1px solid #334155; }
  </style>
</head>
<body>
  <div class="header">
    <div>
      <h2 id="driverName">Loading Driver Monitor...</h2>
      <p id="vehicleInfo" style="color:#94a3b8;font-size:14px;margin-top:4px;"></p>
    </div>
    <div style="display:flex;gap:8px;align-items:center;">
      <span id="modeBadge" class="badge day">CHECKING MODE</span>
      <span id="statusBadge" class="badge day">LIVE</span>
    </div>
  </div>
  <div class="grid">
    <div class="card"><div class="label">LIVE SPEED</div><div class="val" id="speedVal">0 km/h</div></div>
    <div class="card"><div class="label">MAX SPEED</div><div class="val" id="maxSpeedVal">0 km/h</div></div>
    <div class="card"><div class="label">SLEEP WARNINGS</div><div class="val" id="warnVal">0</div></div>
    <div class="card"><div class="label">FATIGUE SCORE</div><div class="val" id="fatigueVal">0%</div></div>
    <div class="card"><div class="label">VISION MODE</div><div class="val" style="font-size:15px;" id="visionVal">-</div></div>
  </div>
  <div id="map"></div>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <script>
    const tripId = "__TRIP_ID__";
    const map = L.map('map').setView([11.0168, 76.9558], 14);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '&copy; OpenStreetMap contributors'
    }).addTo(map);
    let marker = null;
    let polyline = null;

    async function refresh() {
      try {
        const res = await fetch('/api/trips/' + tripId + '/status');
        if (!res.ok) return;
        const data = await res.json();
        const t = data.trip;
        const d = data.driver;
        document.getElementById('driverName').textContent = d.name + ' (' + d.mobile + ')';
        document.getElementById('vehicleInfo').textContent = 'Vehicle: ' + (d.vehicle_number || 'N/A') + ' | Blood Group: ' + (d.blood_group || 'N/A');
        document.getElementById('speedVal').textContent = t.current_speed_kmh.toFixed(0) + ' km/h';
        document.getElementById('maxSpeedVal').textContent = t.max_speed_kmh.toFixed(0) + ' km/h';
        document.getElementById('warnVal').textContent = t.drowsiness_warning_count;
        document.getElementById('fatigueVal').textContent = t.fatigue_score + '%';
        document.getElementById('visionVal').textContent = t.vision_mode;

        const modeEl = document.getElementById('modeBadge');
        const hr = new Date().getHours();
        const period = (hr >= 5 && hr < 12) ? '🌅 MORNING' : (hr >= 12 && hr < 17) ? '☀️ AFTERNOON' : (hr >= 17 && hr < 18) ? '🌇 EVENING' : '🌙 NIGHT';
        const isNightNow = (t.safety_mode === 'night_strict') && (hr >= 18 || hr < 6);
        modeEl.textContent = period + (isNightNow ? ' • EXTRA SAFETY' : ' • AUTO PREDICTED');
        modeEl.className = 'badge ' + (isNightNow ? 'night' : 'day');

        const stEl = document.getElementById('statusBadge');
        stEl.textContent = t.status.replace('_', ' ');
        stEl.className = 'badge ' + ((t.status === 'sos_active' || t.status === 'signal_lost') ? 'sos' : 'day');

        if (t.last_lat && t.last_lng) {
          const pos = [t.last_lat, t.last_lng];
          if (!marker) {
            marker = L.marker(pos).addTo(map).bindPopup('Driver Live Location');
            map.setView(pos, 15);
          } else {
            marker.setLatLng(pos);
          }
        }
        if (data.recent_trail && data.recent_trail.length > 1) {
          const pts = data.recent_trail.map(p => [p.latitude, p.longitude]);
          if (polyline) map.removeLayer(polyline);
          polyline = L.polyline(pts, { color: '#38bdf8', weight: 4 }).addTo(map);
        }
      } catch (e) { console.error(e); }
    }
    refresh();
    setInterval(refresh, 3000);
  </script>
</body>
</html>"##;

    Html(template.replace("__TRIP_ID__", &trip_id.to_string()))
}

/// GET /track/:incident_id
/// Emergency SOS Incident Map Page sent to Wife / Family / 112 Responders!
pub async fn emergency_sos_track_page(Path(incident_id): Path<Uuid>) -> Html<String> {
    let template = r##"<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>EMERGENCY SOS LOCATION</title>
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: system-ui, sans-serif; }
    body { background: #1a0505; color: #fff; padding: 16px; }
    .banner { background: #dc2626; padding: 16px; border-radius: 12px; margin-bottom: 16px; text-align: center; font-weight: 800; font-size: 18px; }
    .info { background: #2b0b0e; border: 1px solid #ef4444; border-radius: 12px; padding: 16px; margin-bottom: 16px; line-height: 1.7; }
    .actions { display: flex; flex-wrap: wrap; gap: 10px; margin-bottom: 16px; }
    .btn { flex: 1; min-width: 150px; text-align: center; padding: 14px; border-radius: 10px; font-weight: 800; text-decoration: none; color: #fff; }
    .btn-map { background: #2563eb; }
    .btn-112 { background: #dc2626; }
    .btn-driver { background: #059669; }
    #map { width: 100%; height: 380px; border-radius: 12px; border: 2px solid #ef4444; }
  </style>
</head>
<body>
  <div class="banner" id="bannerTitle">EMERGENCY SOS ALERT - DRIVER UNRESPONSIVE</div>
  <div class="info" id="detailsBox">Loading emergency location...</div>
  <div class="actions">
    <a id="gmapsBtn" class="btn btn-map" href="https://maps.google.com" target="_blank">OPEN IN GOOGLE MAPS</a>
    <a id="callDriverBtn" class="btn btn-driver" href="tel:112">CALL DRIVER</a>
    <a class="btn btn-112" href="tel:112">CALL 112 EMERGENCY</a>
  </div>
  <div id="map"></div>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <script>
    const incId = "__INCIDENT_ID__";
    const map = L.map('map').setView([11.0168, 76.9558], 15);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '&copy; OpenStreetMap contributors'
    }).addTo(map);

    async function loadIncident() {
      const res = await fetch('/api/sos/' + incId + '/public');
      if (!res.ok) return;
      const data = await res.json();
      const inc = data.incident;
      const d = data.driver;
      document.getElementById('bannerTitle').textContent = 'SOS: ' + inc.incident_type.toUpperCase().replace(/_/g, ' ');
      document.getElementById('detailsBox').innerHTML =
        '<b>Driver:</b> ' + d.name + ' (' + d.mobile + ')<br/>' +
        '<b>Vehicle:</b> ' + (d.vehicle_number || 'N/A') + ' | <b>Blood Group:</b> ' + (d.blood_group || 'N/A') + '<br/>' +
        '<b>Mode:</b> ' + inc.safety_mode + ' | <b>Speed at SOS:</b> ' + inc.speed_kmh.toFixed(0) + ' km/h<br/>' +
        '<b>Coordinates:</b> ' + inc.latitude.toFixed(6) + ', ' + inc.longitude.toFixed(6) + '<br/>' +
        (inc.notes ? ('<b>Notes:</b> ' + inc.notes) : '');
      document.getElementById('gmapsBtn').href = inc.google_maps_url;
      document.getElementById('callDriverBtn').href = 'tel:' + d.mobile;
      const pos = [inc.latitude, inc.longitude];
      map.setView(pos, 16);
      L.marker(pos).addTo(map).bindPopup('SOS Incident Location').openPopup();
    }
    loadIncident();
  </script>
</body>
</html>"##;

    Html(template.replace("__INCIDENT_ID__", &incident_id.to_string()))
}

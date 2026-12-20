import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Live HTTP Client + Native Android SIM Bridge connecting DriveGuard Flutter UI to `driver_safety_backend`
class RustJevApiService {
  static const MethodChannel _emergencyChannel =
      MethodChannel('ai.drivesafe/emergency_bridge');
  /// Default production Hostinger Rust backend URL (override via --dart-define=RUST_API_URL=http://127.0.0.1:8090)
  static const String baseUrl = String.fromEnvironment(
    'RUST_API_URL',
    defaultValue: 'https://driveguard.vimsenterprise.com',
  );

  String? _jwtToken;
  String? activeTripId;
  String? activeJevAlertId;
  String? liveFamilyMonitorUrl;
  String? lastSosTrackingUrl;
  final List<Map<String, dynamic>> _offlineBlackBoxQueue = [];

  bool get isAuthenticatedOnBackend => _jwtToken != null;
  int get queuedOfflineEventsCount => _offlineBlackBoxQueue.length;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_jwtToken != null) 'Authorization': 'Bearer $_jwtToken',
      };

  Future<Map<String, dynamic>?> registerDriverAndPrimaryContact({
    required String fullName,
    required String mobileNumber,
    required String vehicleNumber,
    String bloodGroup = 'O+',
    required String primaryContactName,
    required String primaryContactRelation,
    required String primaryContactPhone,
  }) async {
    try {
      final cleanMobile = mobileNumber.replaceAll(RegExp(r'\s+'), '');
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/register'),
            headers: _headers,
            body: jsonEncode({
              'full_name': fullName,
              'mobile_number': cleanMobile,
              'password': 'driveguard_auth_2026',
              'vehicle_number': vehicleNumber,
              'blood_group': bloodGroup,
              'preferred_emergency_number': '112',
              'primary_contact': {
                'contact_name': primaryContactName,
                'relation': primaryContactRelation,
                'phone_number': primaryContactPhone.replaceAll(RegExp(r'\s+'), ''),
                'is_primary': true,
              },
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 201 || res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _jwtToken = data['token'] as String?;
        return data;
      } else if (res.statusCode == 409) {
        return loginDriver(mobileNumber: cleanMobile);
      }
    } catch (_) {
      // Offline-First: App continues working even in 0% signal zones!
    }
    return null;
  }

  Future<Map<String, dynamic>?> loginDriver({required String mobileNumber}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/login'),
            headers: _headers,
            body: jsonEncode({
              'mobile_number': mobileNumber.replaceAll(RegExp(r'\s+'), ''),
              'password': 'driveguard_auth_2026',
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _jwtToken = data['token'] as String?;
        return data;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> startTripAndLockDriverFocus({
    double latitude = 13.0827,
    double longitude = 80.2707,
    required double ambientLightLux,
    required int localHour,
  }) async {
    if (_jwtToken == null) return null;
    try {
      final tripRes = await http
          .post(
            Uri.parse('$baseUrl/api/trips/start'),
            headers: _headers,
            body: jsonEncode({
              'latitude': latitude,
              'longitude': longitude,
              'ambient_light_lux': ambientLightLux,
              'client_local_hour': localHour,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (tripRes.statusCode == 201) {
        final data = jsonDecode(tripRes.body) as Map<String, dynamic>;
        final trip = data['trip'] as Map<String, dynamic>;
        activeTripId = trip['id'] as String?;
        liveFamilyMonitorUrl = data['family_live_monitor_url'] as String?;

        if (activeTripId != null) {
          await http
              .post(
                Uri.parse('$baseUrl/api/driver-focus/lock'),
                headers: _headers,
                body: jsonEncode({
                  'trip_id': activeTripId,
                  'driver_face_signature': 'driveguard_primary_driver_emb',
                  'seat_zone': 'driver_primary_roi',
                  'face_confidence': 0.99,
                  'total_faces_in_cabin': 3,
                  'passengers_ignored': 2,
                  'vision_pipeline': 'mediapipe_opencv_insightface',
                  'ambient_light_lux': ambientLightLux,
                  'client_local_hour': localHour,
                }),
              )
              .timeout(const Duration(seconds: 5));
        }
        return data;
      }
    } catch (_) {}
    return null;
  }

  /// Sends biometric & head-turn telemetry to Rust JEV (`/api/jev/evaluate`):
  /// - Suppresses false eye-closed sleep alarm when head is turned backward <= 60s talking!
  /// - Triggers `TRIGGER_TURN_FORWARD_ALARM` ("முன்னாடி திரும்புங்க!") when turned backward > 60s!
  /// - Triggers `TRIGGER_BEEP_ALARM` when facing forward with eyes closed >= 2.0-3.0s (Day) / 1.0-1.2s (Night)!
  Future<Map<String, dynamic>?> evaluateWithJev({
    required double eyeClosedSec,
    required double earValue,
    double marValue = 0.14,
    double yawnDurationSec = 0.0,
    double perclosPct = 0.0,
    double headPitchDeg = 0.0,
    double headYawDeg = 0.0,
    double headTurnBackSec = 0.0,
    bool eyesOccludedByHeadTurn = false,
    String seatZone = 'driver_primary_roi',
    required double speedKmh,
    required double ambientLightLux,
    required int localHour,
    double latitude = 13.0845,
    double longitude = 80.2735,
  }) async {
    if (_jwtToken == null) return null;
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/jev/evaluate'),
            headers: _headers,
            body: jsonEncode({
              'trip_id': activeTripId,
              'driver_focus_locked': true,
              'seat_zone': seatZone,
              'driver_face_confidence': 0.99,
              'passengers_ignored': 2,
              'eye_closed_sec': eyeClosedSec,
              'ear_value': earValue,
              'mar_value': marValue,
              'yawn_duration_sec': yawnDurationSec,
              'perclos_pct': perclosPct,
              'head_pitch_deg': headPitchDeg,
              'head_yaw_deg': headYawDeg,
              'head_turn_back_sec': headTurnBackSec,
              'eyes_occluded_by_head_turn': eyesOccludedByHeadTurn,
              'speed_kmh': speedKmh,
              'ambient_light_lux': ambientLightLux,
              'client_local_hour': localHour,
              'latitude': latitude,
              'longitude': longitude,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        activeJevAlertId = data['jev_alert_id'] as String?;
        return data;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> acknowledgeAwake({double verifiedOpenEar = 0.36}) async {
    if (_jwtToken == null || activeJevAlertId == null) return null;
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/jev/$activeJevAlertId/ack-awake'),
            headers: _headers,
            body: jsonEncode({
              'alarm_turned_off_by_driver': true,
              'current_ear_value': verifiedOpenEar,
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> escalateUnresponsiveSleepToFamilySos({
    required double speedKmh,
    double latitude = 13.0888,
    double longitude = 80.2788,
    bool forceOfflineQueue = false,
  }) async {
    if (forceOfflineQueue || _jwtToken == null || activeJevAlertId == null) {
      queueOfflineSosEvent(speedKmh: speedKmh, latitude: latitude, longitude: longitude);
      return null;
    }
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/jev/$activeJevAlertId/escalate-sos'),
            headers: _headers,
            body: jsonEncode({
              'latitude': latitude,
              'longitude': longitude,
              'speed_kmh': speedKmh,
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 201) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        lastSosTrackingUrl = data['live_tracking_url'] as String?;
        return data;
      }
    } catch (_) {
      queueOfflineSosEvent(speedKmh: speedKmh, latitude: latitude, longitude: longitude);
    }
    return null;
  }

  void queueOfflineSosEvent({
    required double speedKmh,
    double latitude = 13.0888,
    double longitude = 80.2788,
  }) {
    _offlineBlackBoxQueue.add({
      'event_type': 'sos_incident',
      'trip_id': activeTripId,
      'latitude': latitude,
      'longitude': longitude,
      'speed_kmh': speedKmh,
      'notes': 'Queued in DriveGuard Black-Box during 0% network signal',
    });
  }

  Future<int> flushOfflineBlackBoxQueue() async {
    if (_jwtToken == null || _offlineBlackBoxQueue.isEmpty) return 0;
    try {
      final batch = List<Map<String, dynamic>>.from(_offlineBlackBoxQueue);
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/sos/offline-sync'),
            headers: _headers,
            body: jsonEncode({'events': batch}),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final count = batch.length;
        _offlineBlackBoxQueue.clear();
        return count;
      }
    } catch (_) {}
    return 0;
  }

  /// Checks if Android device GPS/Location is currently ON.
  Future<bool> isDeviceLocationEnabled() async {
    try {
      final enabled = await _emergencyChannel.invokeMethod<bool>('isLocationEnabled');
      return enabled ?? false;
    } catch (_) {
      return true;
    }
  }

  /// Quick-Share-style native Android Location turn-on & runtime permission request.
  Future<void> promptOpenDeviceLocation() async {
    try {
      await _emergencyChannel.invokeMethod<bool>('promptOpenLocation');
    } catch (_) {}
  }

  /// Zero-Touch Automatic Direct Outgoing SIM Call (`ACTION_CALL`) + Live GPS SMS from User's SIM to Emergency Family Contact.
  Future<bool> triggerZeroTouchFamilyCallAndLocation({
    required String familyPhone,
    required String familyName,
    required String driverName,
    required String driverPhone,
    required String vehicleNumber,
    double latitude = 13.0827,
    double longitude = 80.2707,
    String? trackingUrl,
  }) async {
    final cleanTarget = familyPhone.replaceAll(RegExp(r'[^\d+]'), '');
    final mapsLink = trackingUrl ??
        'https://www.google.com/maps?q=${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}';
    final smsText =
        'DriveGuard Emergency Alert: $driverName ($driverPhone, Vehicle $vehicleNumber) did not respond to wake alert for 10s. Live Location: $mapsLink';
    try {
      final res = await _emergencyChannel.invokeMapMethod<String, dynamic>(
        'autoDirectCallAndSendLocation',
        {
          'phone': cleanTarget.isEmpty ? '112' : cleanTarget,
          'familyName': familyName,
          'message': smsText,
        },
      );
      return (res?['call_dispatched'] as bool?) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Automatically cuts / terminates any ongoing SIM emergency call when driver wakes up & opens eyes!
  Future<bool> cutOngoingEmergencyCallOnAwake() async {
    try {
      final cut = await _emergencyChannel.invokeMethod<bool>('cutOngoingCall');
      return cut ?? false;
    } catch (_) {
      return false;
    }
  }
}

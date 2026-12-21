import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Live HTTP Client + Native Android SIM Bridge connecting DriveGuard Flutter UI to `driver_safety_backend`
class RustJevApiService {
  static const MethodChannel _emergencyChannel =
      MethodChannel('ai.drivesafe/emergency_bridge');

  static const String _configuredBaseUrl = String.fromEnvironment(
    'RUST_API_URL',
    defaultValue: '',
  );

  /// Uses same-origin relative `/api/...` on Web (zero CORS issues across domains)
  /// and production HTTPS URL on mobile APK unless overridden via `--dart-define=RUST_API_URL=...`.
  static String get baseUrl => _configuredBaseUrl.isNotEmpty
      ? _configuredBaseUrl
      : (kIsWeb ? '' : 'https://driveguard.vimsenterprise.com');

  String? _jwtToken;
  String? activeTripId;
  String? activeJevAlertId;
  String? activeIncidentId;
  String? liveFamilyMonitorUrl;
  String? lastSosTrackingUrl;
  final List<Map<String, dynamic>> _offlineBlackBoxQueue = [];

  bool get isAuthenticatedOnBackend => _jwtToken != null;
  String? get jwtToken => _jwtToken;
  void setJwtToken(String? token) {
    _jwtToken = (token != null && token.trim().isNotEmpty) ? token.trim() : null;
  }
  int get queuedOfflineEventsCount => _offlineBlackBoxQueue.length;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_jwtToken != null) 'Authorization': 'Bearer $_jwtToken',
      };

  void clearSession() {
    _jwtToken = null;
    activeTripId = null;
    activeJevAlertId = null;
    activeIncidentId = null;
  }

  Future<Map<String, dynamic>> directPhoneAuth({
    required String mobileNumber,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/phone/direct'),
            headers: _headers,
            body: jsonEncode({
              'mobile_number': mobileNumber.replaceAll(RegExp(r'\s+'), ''),
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['token'] != null) {
        _jwtToken = data['token'] as String?;
        return {'ok': true, ...data};
      }
      return {
        'ok': false,
        'error': data['error'] ?? 'Unable to register with this mobile number.',
      };
    } catch (_) {
      return {
        'ok': false,
        'error': 'Cannot reach server. Check your internet connection.',
      };
    }
  }

  Future<Map<String, dynamic>> sendWhatsAppOtp({
    required String mobileNumber,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/whatsapp/send-otp'),
            headers: _headers,
            body: jsonEncode({
              'mobile_number': mobileNumber.trim(),
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && (data['sent'] as bool? ?? false)) {
        return {
          'sent': true,
          'mobile_number': data['mobile_number'] ?? mobileNumber.trim(),
          'message': data['message'] ?? 'OTP sent on WhatsApp',
        };
      }
      return {
        'sent': false,
        'sender_linked': data['sender_linked'] ?? false,
        'error': data['error'] ?? 'Unable to send WhatsApp OTP right now.',
      };
    } catch (_) {
      return {
        'sent': false,
        'error': 'Cannot reach server. Check your internet connection.',
      };
    }
  }

  Future<Map<String, dynamic>> verifyWhatsAppOtp({
    required String mobileNumber,
    required String otpCode,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/whatsapp/verify-otp'),
            headers: _headers,
            body: jsonEncode({
              'mobile_number': mobileNumber.trim(),
              'otp_code': otpCode.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['token'] != null) {
        _jwtToken = data['token'] as String?;
        return {
          'ok': true,
          ...data,
        };
      }
      return {
        'ok': false,
        'error': data['error'] ?? 'Invalid or expired WhatsApp OTP.',
      };
    } catch (_) {
      return {
        'ok': false,
        'error': 'Unable to verify OTP. Please check your connection.',
      };
    }
  }

  Future<Map<String, dynamic>> sendEmailOtp({
    required String email,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/email/send-otp'),
            headers: _headers,
            body: jsonEncode({
              'email': email.trim(),
            }),
          )
          .timeout(const Duration(seconds: 14));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && (data['sent'] as bool? ?? false)) {
        return {
          'sent': true,
          'email': data['email'] ?? email.trim(),
          'message': data['message'] ?? '6-digit OTP sent to your email',
        };
      }
      return {
        'sent': false,
        'error': data['error'] ?? 'Unable to send Email OTP right now.',
      };
    } catch (_) {
      return {
        'sent': false,
        'error': 'Cannot reach server. Check your internet connection.',
      };
    }
  }

  Future<Map<String, dynamic>> verifyEmailOtp({
    required String email,
    required String otpCode,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/email/verify-otp'),
            headers: _headers,
            body: jsonEncode({
              'email': email.trim(),
              'otp_code': otpCode.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['token'] != null) {
        _jwtToken = data['token'] as String?;
        return {
          'ok': true,
          ...data,
        };
      }
      return {
        'ok': false,
        'error': data['error'] ?? 'Invalid or expired Email OTP.',
      };
    } catch (_) {
      return {
        'ok': false,
        'error': 'Unable to verify Email OTP. Please check your connection.',
      };
    }
  }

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
                'phone_number':
                    primaryContactPhone.replaceAll(RegExp(r'\s+'), ''),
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

  Future<Map<String, dynamic>> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/login'),
            headers: _headers,
            body: jsonEncode({
              'identifier': identifier.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 8));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['token'] != null) {
        _jwtToken = data['token'] as String?;
        return {'ok': true, ...data};
      }
      return {
        'ok': false,
        'error': data['error'] ?? 'Invalid email/mobile or password.',
      };
    } catch (_) {
      return {
        'ok': false,
        'error': 'Cannot reach server. Check your internet connection.',
      };
    }
  }

  Future<Map<String, dynamic>> forgotPasswordSendOtp({
    required String identifier,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/forgot-password/send-otp'),
            headers: _headers,
            body: jsonEncode({'identifier': identifier.trim()}),
          )
          .timeout(const Duration(seconds: 14));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && (data['sent'] as bool? ?? false)) {
        return {
          'sent': true,
          'message': data['message'] ?? '6-digit Reset OTP sent!',
        };
      }
      return {
        'sent': false,
        'error': data['error'] ?? 'Could not send password reset OTP.',
      };
    } catch (_) {
      return {
        'sent': false,
        'error': 'Cannot reach server. Check your internet connection.',
      };
    }
  }

  Future<Map<String, dynamic>> forgotPasswordReset({
    required String identifier,
    required String otpCode,
    required String newPassword,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/forgot-password/reset'),
            headers: _headers,
            body: jsonEncode({
              'identifier': identifier.trim(),
              'otp_code': otpCode.trim(),
              'new_password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['token'] != null) {
        _jwtToken = data['token'] as String?;
        return {'ok': true, ...data};
      }
      return {
        'ok': false,
        'error': data['error'] ?? 'Unable to reset password.',
      };
    } catch (_) {
      return {
        'ok': false,
        'error': 'Cannot reach server. Check your internet connection.',
      };
    }
  }

  Future<({bool ok, String? error, Map<String, dynamic>? user})>
      updateDriverProfileChecked({
    String? fullName,
    String? mobileNumber,
    String? email,
    String? password,
    String? vehicleType,
    String? vehicleModel,
    String? vehicleNumber,
    String? bloodGroup,
    int? avatarIndex,
    bool? faceRegistered,
  }) async {
    if (_jwtToken == null) {
      return (ok: false, error: 'Session expired. Please sign in again.', user: null);
    }
    try {
      final res = await http
          .put(
            Uri.parse('$baseUrl/api/profile'),
            headers: _headers,
            body: jsonEncode({
              if (fullName != null) 'full_name': fullName,
              if (mobileNumber != null)
                'mobile_number': mobileNumber.replaceAll(RegExp(r'\s+'), ''),
              if (email != null) 'email': email,
              if (password != null && password.trim().isNotEmpty)
                'password': password.trim(),
              if (vehicleType != null) 'vehicle_type': vehicleType,
              if (vehicleModel != null) 'vehicle_model': vehicleModel,
              if (vehicleNumber != null) 'vehicle_number': vehicleNumber,
              if (bloodGroup != null) 'blood_group': bloodGroup,
              if (avatarIndex != null) 'avatar_index': avatarIndex,
              if (faceRegistered != null) 'face_registered': faceRegistered,
            }),
          )
          .timeout(const Duration(seconds: 8));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        return (ok: true, error: null, user: body);
      }
      return (
        ok: false,
        error: body['error']?.toString() ?? 'Could not save profile details.',
        user: null,
      );
    } catch (_) {
      return (
        ok: false,
        error: 'Network error while saving profile. Please try again.',
        user: null,
      );
    }
  }

  Future<Map<String, dynamic>?> loginDriver({
    required String mobileNumber,
  }) async {
    final cleanMobile = mobileNumber.replaceAll(RegExp(r'\s+'), '');
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/login'),
            headers: _headers,
            body: jsonEncode({
              'mobile_number': cleanMobile,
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

  Future<Map<String, dynamic>?> fetchProfileAndContacts() async {
    if (_jwtToken == null) return null;
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/profile'), headers: _headers)
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<({bool ok, String message})> deleteAccountAndData() async {
    if (_jwtToken == null) {
      return (ok: false, message: 'Not signed in.');
    }
    try {
      final res = await http
          .delete(Uri.parse('$baseUrl/api/profile/account'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        clearSession();
        return (
          ok: true,
          message: data['message']?.toString() ??
              'Account and all personal data permanently deleted.',
        );
      }
      return (
        ok: false,
        message: data['error']?.toString() ?? 'Could not delete account.',
      );
    } catch (_) {
      return (
        ok: false,
        message: 'Network error while deleting account. Please try again.',
      );
    }
  }

  Future<Map<String, dynamic>?> updateDriverProfile({
    String? fullName,
    String? mobileNumber,
    String? email,
    String? vehicleType,
    String? vehicleModel,
    String? vehicleNumber,
    String? bloodGroup,
    int? avatarIndex,
    bool? faceRegistered,
  }) async {
    if (_jwtToken == null) return null;
    try {
      final res = await http
          .put(
            Uri.parse('$baseUrl/api/profile'),
            headers: _headers,
            body: jsonEncode({
              if (fullName != null) 'full_name': fullName,
              if (mobileNumber != null)
                'mobile_number': mobileNumber.replaceAll(RegExp(r'\s+'), ''),
              if (email != null) 'email': email,
              if (vehicleType != null) 'vehicle_type': vehicleType,
              if (vehicleModel != null) 'vehicle_model': vehicleModel,
              if (vehicleNumber != null) 'vehicle_number': vehicleNumber,
              if (bloodGroup != null) 'blood_group': bloodGroup,
              if (avatarIndex != null) 'avatar_index': avatarIndex,
              if (faceRegistered != null) 'face_registered': faceRegistered,
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> addContactOnBackend({
    required String name,
    required String relation,
    required String phone,
    bool isPrimary = false,
  }) async {
    if (_jwtToken == null) return null;
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/profile/contacts'),
            headers: _headers,
            body: jsonEncode({
              'contact_name': name.trim(),
              'relation': relation.trim(),
              'phone_number': phone.replaceAll(RegExp(r'\s+'), ''),
              'is_primary': isPrimary,
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 201 || res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<bool> deleteContactOnBackend(String contactId) async {
    if (_jwtToken == null || contactId.startsWith('c')) return false;
    try {
      final res = await http
          .delete(
            Uri.parse('$baseUrl/api/profile/contacts/$contactId'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setPrimaryContactOnBackend(String contactId) async {
    if (_jwtToken == null || contactId.startsWith('c')) return false;
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/profile/contacts/$contactId/primary'),
            headers: _headers,
            body: jsonEncode({}),
          )
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchTripsFromBackend() async {
    if (_jwtToken == null) return const [];
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/trips'), headers: _headers)
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final raw = data['trips'] as List<dynamic>? ?? const [];
        return raw.cast<Map<String, dynamic>>();
      }
    } catch (_) {}
    return const [];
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
                  'total_faces_in_cabin': 1,
                  'passengers_ignored': 0,
                  'vision_pipeline': 'mediapipe_eye_focus_ptz',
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

  Future<void> pushTelemetryHeartbeat({
    required double latitude,
    required double longitude,
    required double speedKmh,
    required double earValue,
    required double eyeClosedSec,
    required double ambientLightLux,
    required int localHour,
    required int fatigueScore,
  }) async {
    if (_jwtToken == null || activeTripId == null) return;
    try {
      await http
          .post(
            Uri.parse('$baseUrl/api/trips/$activeTripId/telemetry'),
            headers: _headers,
            body: jsonEncode({
              'latitude': latitude,
              'longitude': longitude,
              'speed_kmh': speedKmh,
              'ear_value': earValue,
              'eye_closed_duration_sec': eyeClosedSec,
              'ambient_light_lux': ambientLightLux,
              'client_local_hour': localHour,
              'fatigue_score': fatigueScore,
              'drowsiness_alert_triggered': eyeClosedSec >= 1.0,
            }),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<void> endTripOnBackend() async {
    final tripId = activeTripId;
    activeTripId = null;
    if (_jwtToken == null || tripId == null) return;
    try {
      await http
          .post(
            Uri.parse('$baseUrl/api/trips/$tripId/end'),
            headers: _headers,
            body: jsonEncode({}),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> evaluateWithJev({
    required double eyeClosedSec,
    required double earValue,
    double marValue = 0.14,
    double yawnDurationSec = 0.0,
    double perclosPct = 0.0,
    double headPitchDeg = 0.0,
    double headYawDeg = 0.0,
    double headRollDeg = 0.0,
    double headTurnBackSec = 0.0,
    double noBlinkStareSec = 0.0,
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
              'passengers_ignored': 0,
              'eye_closed_sec': eyeClosedSec,
              'ear_value': earValue,
              'mar_value': marValue,
              'yawn_duration_sec': yawnDurationSec,
              'perclos_pct': perclosPct,
              'head_pitch_deg': headPitchDeg,
              'head_yaw_deg': headYawDeg,
              'head_roll_deg': headRollDeg,
              'head_turn_back_sec': headTurnBackSec,
              'no_blink_stare_sec': noBlinkStareSec,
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
        final alertId = data['jev_alert_id'] as String?;
        if (alertId != null) {
          activeJevAlertId = alertId;
        }
        return data;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> acknowledgeAwake({
    double verifiedOpenEar = 0.34,
  }) async {
    if (_jwtToken == null || activeJevAlertId == null) return null;
    final alertId = activeJevAlertId;
    activeJevAlertId = null;
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/jev/$alertId/ack-awake'),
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
    if (forceOfflineQueue || _jwtToken == null) {
      queueOfflineSosEvent(
        speedKmh: speedKmh,
        latitude: latitude,
        longitude: longitude,
      );
      return null;
    }
    try {
      if (activeJevAlertId != null) {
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
          final inc = data['incident'] as Map<String, dynamic>?;
          activeIncidentId = inc?['id'] as String?;
          lastSosTrackingUrl = data['live_tracking_url'] as String?;
          return data;
        }
      }
      return await triggerManualOrAutoSos(
        triggerType: 'unresponsive_drowsiness_auto_sos',
        speedKmh: speedKmh,
        latitude: latitude,
        longitude: longitude,
      );
    } catch (_) {
      queueOfflineSosEvent(
        speedKmh: speedKmh,
        latitude: latitude,
        longitude: longitude,
      );
    }
    return null;
  }

  Future<Map<String, dynamic>?> triggerManualOrAutoSos({
    String triggerType = 'emergency_sos_countdown',
    required double speedKmh,
    double latitude = 13.0827,
    double longitude = 80.2707,
    String? notes,
  }) async {
    if (_jwtToken == null) {
      queueOfflineSosEvent(
        speedKmh: speedKmh,
        latitude: latitude,
        longitude: longitude,
      );
      return null;
    }
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/sos/trigger'),
            headers: _headers,
            body: jsonEncode({
              'trip_id': activeTripId,
              'trigger_type': triggerType,
              'latitude': latitude,
              'longitude': longitude,
              'speed_kmh': speedKmh,
              'notes': notes ?? 'Emergency SOS dispatched from DriveGuard',
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 201 || res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final inc = data['incident'] as Map<String, dynamic>?;
        activeIncidentId = inc?['id'] as String?;
        lastSosTrackingUrl = data['live_tracking_url'] as String?;
        return data;
      }
    } catch (_) {
      queueOfflineSosEvent(
        speedKmh: speedKmh,
        latitude: latitude,
        longitude: longitude,
      );
    }
    return null;
  }

  Future<bool> resolveAndCutBackendSos() async {
    final incId = activeIncidentId;
    activeIncidentId = null;
    if (_jwtToken == null || incId == null) return false;
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/sos/$incId/resolve'),
            headers: _headers,
            body: jsonEncode({}),
          )
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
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

  Future<bool> isDeviceLocationEnabled() async {
    if (kIsWeb) return true;
    try {
      final enabled =
          await _emergencyChannel.invokeMethod<bool>('isLocationEnabled');
      return enabled ?? false;
    } catch (_) {
      return true;
    }
  }

  Future<void> promptOpenDeviceLocation() async {
    if (kIsWeb) return;
    try {
      await _emergencyChannel.invokeMethod<bool>('promptOpenLocation');
    } catch (_) {}
  }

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
    if (kIsWeb) return false;
    final cleanTarget = familyPhone.replaceAll(RegExp(r'[^\d+]'), '');
    final mapsLink = trackingUrl ??
        'https://www.google.com/maps?q=${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}';
    final smsText =
        'DriveGuard Emergency Alert: $driverName ($driverPhone, Vehicle $vehicleNumber) did not respond to wake alert. Live Location: $mapsLink';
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

  Future<bool> cutOngoingEmergencyCallOnAwake() async {
    await resolveAndCutBackendSos();
    if (kIsWeb) return true;
    try {
      final cut = await _emergencyChannel.invokeMethod<bool>('cutOngoingCall');
      return cut ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Polls `/api/app-config` for Amazon/Flipkart/Instagram-style Server-Driven UI,
  /// dynamic safety thresholds, live banners, and OTA version updates.
  Future<Map<String, dynamic>?> fetchRemoteAppConfig({
    String clientVersion = '1.0.0',
  }) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/api/app-config?client_version=${Uri.encodeQueryComponent(clientVersion)}',
      );
      final res = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }
}

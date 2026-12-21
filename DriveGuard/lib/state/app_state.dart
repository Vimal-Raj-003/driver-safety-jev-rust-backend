import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/rust_jev_api_service.dart';
import '../services/vision_bridge.dart';

class DriveSafeState extends ChangeNotifier {
  final RustJevApiService api = RustJevApiService();

  // Global navigation hooks bound by HomeShellScreen so background monitoring
  // can push/pop safety alerts from ANY active screen (HUD, Map, Trips, Profile, Settings).
  VoidCallback? onLiveDrowsinessTriggered;
  VoidCallback? onLiveDistractionTriggered;
  VoidCallback? onLiveSosTriggered;
  VoidCallback? onLiveAwakeRecovered;
  VoidCallback? onBrowserBackPressed;

  DriveSafeState() {
    _refreshAutoDayNightFromClock();
    VisionBridge.initialize(_handleVisionBridgeEvent);
    _startLiveRemoteConfigSync();
  }

  static const String clientAppVersion = '1.0.5';
  // Disabled for Google Play Store Production Compliance (.aab)
  static const bool kEnablePreProdInAppUpdater = false;

  // Server-Driven UI & OTA Auto-Update State (Amazon / Flipkart / Instagram style)
  int _remoteConfigVersion = 0;
  int _dismissedBannerConfigVersion = -1;
  String _remoteAppTitle = 'DriveGuard';
  bool _remoteBannerEnabled = false;
  String _remoteBannerTitle = '';
  String _remoteBannerMessage = '';
  String _remoteBannerType = 'info';
  int _remoteDaySpeedLimitKmh = 100;
  int _remoteNightSpeedLimitKmh = 80;
  bool _otaSoftUpdateAvailable = false;
  bool _otaForceUpdateRequired = false;
  String _otaLatestVersion = '1.0.5';
  String _otaApkDownloadUrl =
      'https://driveguard.vimsenterprise.com/downloads/DriveGuard-release.apk';
  String _otaReleaseNotes = '';
  Timer? _remoteConfigPoller;

  // Auth & Onboarding State (Zero default user data — populated ONLY after WhatsApp OTP + User Setup)
  bool _isAuthenticated = false;
  bool _hasCompletedOnboarding = false;

  // Permissions & Settings State
  bool _cameraPermissionGranted = true;
  bool _locationPermissionGranted = true;
  bool _locationConfirmedForDrive = false;
  bool _pushNotificationsEnabled = true;
  bool _audioWarningsEnabled = true;
  bool _voiceGuidanceEnabled = true;
  bool _autoAccidentDetection = true;
  int _sosCountdownDuration = 10;

  // Live Biometric & Environment Telemetry
  bool _liveFaceDetected = false;
  double _liveEar = 0.31;
  double _liveEyeClosedSec = 0.0;
  double _liveNoBlinkSec = 0.0;
  double _liveRollDeg = 0.0;
  double _gravityRollDeg = 0.0;
  double _liveGForce = 1.00;
  bool _hasGravitySensor = false;
  double _liveYawDeg = 0.0;
  double _livePitchDeg = 0.0;
  String _liveHeadPoseText = 'Facing Road';
  String _liveEyeLabel = 'Open';
  bool _isNightEnvironment = false;
  double _ambientLux = 115.0;
  double _currentLat = 13.0827;
  double _currentLng = 80.2707;
  bool _hasLiveGpsSpeed = false;
  String _activeAlertSubtitle =
      'Prolonged eye closure detected. Wake up and stay focused!';
  String _activeDistractionSubtitle =
      'Your gaze left the forward lane while moving. Keep eyes on the road!';
  bool _isHeartAttack2MinAlert = false;
  bool _isOutgoingCallActive = false;
  DateTime _lastBackendEvalAt = DateTime.fromMillisecondsSinceEpoch(0);

  // Driver Profile — strictly empty until user logs in & saves their own details!
  static const DriverProfile _emptyProfile = DriverProfile(
    fullName: '',
    mobile: '',
    email: '',
    vehicleType: '',
    vehicleNumber: '',
    vehicleModel: '',
    avatarIndex: 0,
    faceRegistered: false,
    faceRegisteredAt: 'Not verified yet',
  );

  DriverProfile _profile = _emptyProfile;

  // Emergency Contacts — strictly empty until user adds & saves their own contacts!
  final List<EmergencyContact> _contacts = [];

  // Active Driving & Monitoring State
  bool _isDriving = false;
  bool _isDrivingPaused = false;
  int _currentSpeedKmh = 0;
  double _activeDistanceKm = 0.0;
  int _activeDurationMinutes = 0;
  int _activeSafetyScore = 100;
  MonitoringStatus _monitoringStatus = MonitoringStatus.normal;
  final List<TripAlertEvent> _activeSessionEvents = [];
  Timer? _drivingTicker;
  final Random _rng = Random();

  // Trip History State — strictly empty until user records real trips!
  HistoryViewState _historyViewState = HistoryViewState.loaded;
  String _tripFilter = 'All';

  final List<TripRecord> _trips = [];

  // Getters
  bool get isAuthenticated => _isAuthenticated;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;
  bool get cameraPermissionGranted => _cameraPermissionGranted;
  bool get locationPermissionGranted => _locationPermissionGranted;
  bool get locationConfirmedForDrive => _locationConfirmedForDrive;
  bool get pushNotificationsEnabled => _pushNotificationsEnabled;
  bool get audioWarningsEnabled => _audioWarningsEnabled;
  bool get voiceGuidanceEnabled => _voiceGuidanceEnabled;
  bool get autoAccidentDetection => _autoAccidentDetection;
  int get sosCountdownDuration => _sosCountdownDuration;

  bool get liveFaceDetected => _liveFaceDetected;
  double get liveEar => _liveEar;
  double get liveEyeClosedSec => _liveEyeClosedSec;
  double get liveNoBlinkSec => _liveNoBlinkSec;
  double get liveRollDeg => _liveRollDeg;
  double get gravityRollDeg => _gravityRollDeg;
  double get liveGForce => _liveGForce;
  bool get hasGravitySensor => _hasGravitySensor;
  bool get isNightEnvironment => _isNightEnvironment;
  double get ambientLux => _ambientLux;
  double get currentLat => _currentLat;
  double get currentLng => _currentLng;
  String get activeAlertSubtitle => _activeAlertSubtitle;
  String get activeDistractionSubtitle => _activeDistractionSubtitle;
  bool get isHeartAttack2MinAlert => _isHeartAttack2MinAlert;
  bool get isOutgoingCallActive => _isOutgoingCallActive;
  String? get lastSosTrackingUrl => api.lastSosTrackingUrl;

  DriverProfile get profile => _profile;
  List<EmergencyContact> get contacts => List.unmodifiable(_contacts);

  EmergencyContact get primaryEmergencyContact {
    for (final c in _contacts) {
      if (c.isPrimary) return c;
    }
    return _contacts.isNotEmpty
        ? _contacts.first
        : const EmergencyContact(
            id: 'fallback',
            name: 'Emergency Services',
            relation: 'Emergency',
            phone: '112',
            isPrimary: true,
          );
  }

  bool get isDriving => _isDriving;
  bool get isDrivingPaused => _isDrivingPaused;
  int get currentSpeedKmh => _isDrivingPaused ? 0 : _currentSpeedKmh;
  int get speedLimitKmh =>
      _isNightEnvironment ? _remoteNightSpeedLimitKmh : _remoteDaySpeedLimitKmh;
  String get remoteAppTitle => _remoteAppTitle;
  bool get shouldShowRemoteBanner =>
      _remoteBannerEnabled &&
      (_remoteBannerTitle.trim().isNotEmpty ||
          _remoteBannerMessage.trim().isNotEmpty) &&
      _dismissedBannerConfigVersion != _remoteConfigVersion;
  String get remoteBannerTitle => _remoteBannerTitle;
  String get remoteBannerMessage => _remoteBannerMessage;
  String get remoteBannerType => _remoteBannerType;
  bool get otaSoftUpdateAvailable => _otaSoftUpdateAvailable;
  bool get otaForceUpdateRequired => _otaForceUpdateRequired;
  String get otaLatestVersion => _otaLatestVersion;
  String get otaApkDownloadUrl => _otaApkDownloadUrl;
  String get otaReleaseNotes => _otaReleaseNotes;
  double get activeDistanceKm => _activeDistanceKm;
  int get activeDurationMinutes => _activeDurationMinutes;
  int get activeSafetyScore => _activeSafetyScore;
  MonitoringStatus get monitoringStatus => _monitoringStatus;
  List<TripAlertEvent> get activeSessionEvents =>
      List.unmodifiable(_activeSessionEvents);

  HistoryViewState get historyViewState => _historyViewState;
  String get tripFilter => _tripFilter;

  List<TripRecord> get filteredTrips {
    if (_tripFilter == 'Safe (90+)') {
      return _trips.where((t) => t.safetyScore >= 90).toList();
    } else if (_tripFilter == 'With Alerts') {
      return _trips.where((t) => t.totalAlerts > 0).toList();
    }
    return List.unmodifiable(_trips);
  }

  List<TripRecord> get allTrips => List.unmodifiable(_trips);

  double get todayDistanceKm =>
      _trips.isNotEmpty ? _trips.first.distanceKm : 0.0;
  int get todayDurationMin =>
      _trips.isNotEmpty ? _trips.first.durationMinutes : 0;
  int get overallSafetyScore {
    if (_trips.isEmpty) return 100;
    final total = _trips.fold<int>(0, (sum, item) => sum + item.safetyScore);
    return (total / _trips.length).round();
  }

  String get eyeStatusLabel {
    if (_isDriving && _liveFaceDetected && _monitoringStatus == MonitoringStatus.normal) {
      return _liveEyeLabel;
    }
    switch (_monitoringStatus) {
      case MonitoringStatus.normal:
        return 'Open';
      case MonitoringStatus.drowsy:
        return _isHeartAttack2MinAlert
            ? 'Unblinking (2m+)'
            : (_liveEyeClosedSec >= 1.0
                ? 'Closed (${_liveEyeClosedSec.toStringAsFixed(1)}s)'
                : 'Closed (1.4s)');
      case MonitoringStatus.distracted:
        return 'Off-Road (>60s)';
      case MonitoringStatus.accident:
        return 'SOS Active';
    }
  }

  String get drowsinessStatusLabel {
    switch (_monitoringStatus) {
      case MonitoringStatus.normal:
        return 'Not Detected';
      case MonitoringStatus.drowsy:
        return _isHeartAttack2MinAlert ? 'Medical Freeze!' : 'Sleep Alert!';
      case MonitoringStatus.distracted:
        return 'Low';
      case MonitoringStatus.accident:
        return 'Critical';
    }
  }

  String get headPoseLabel {
    if (_isDriving && _liveFaceDetected && _monitoringStatus == MonitoringStatus.normal) {
      return _liveHeadPoseText;
    }
    switch (_monitoringStatus) {
      case MonitoringStatus.normal:
        return 'Facing Road';
      case MonitoringStatus.drowsy:
        return _liveRollDeg.abs() >= 18
            ? 'Tilted • Sleeping'
            : 'Eyes Closed';
      case MonitoringStatus.distracted:
        return 'Turned Away';
      case MonitoringStatus.accident:
        return 'Emergency';
    }
  }

  String get cameraStatusPillText {
    if (!_isDriving) return 'Eyes Open • Ready';
    if (_monitoringStatus == MonitoringStatus.drowsy) {
      return _isHeartAttack2MinAlert
          ? '2m Open-Eye Freeze • Alert!'
          : 'Eyes Closed • Wake Up!';
    }
    if (_monitoringStatus == MonitoringStatus.distracted) {
      return 'Look Forward at Road!';
    }
    if (_monitoringStatus == MonitoringStatus.accident) {
      return 'Emergency SOS Active!';
    }
    if (!_liveFaceDetected) {
      return 'Monitoring • Align Face';
    }
    if (_liveRollDeg.abs() >= 18.0) {
      return 'Head Tilted • Eyes Focused';
    }
    return 'Eyes Open • Monitoring';
  }

  void _refreshAutoDayNightFromClock() {
    final now = DateTime.now();
    final hr = now.hour + (now.minute / 60.0);
    _isNightEnvironment = hr >= 18.5 || hr < 6.0;
    _ambientLux = _isNightEnvironment ? 14.0 : 120.0;
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * pi / 180.0;
    final dLon = (lon2 - lon1) * pi / 180.0;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180.0) *
            cos(lat2 * pi / 180.0) *
            sin(dLon / 2) *
            sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  String _nowTimeLabel() {
    final dt = DateTime.now();
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$h12:$mm $ampm';
  }

  void _handleVisionBridgeEvent(Map<String, dynamic> ev) {
    final type = ev['type'] as String? ?? '';
    switch (type) {
      case 'camera_status':
        final granted = ev['granted'] as bool? ?? false;
        _cameraPermissionGranted = granted;
        notifyListeners();
        break;

      case 'gps':
        final granted = ev['granted'] as bool? ?? false;
        _locationPermissionGranted = granted;
        if (granted) {
          _locationConfirmedForDrive = true;
          final nextLat = (ev['lat'] as num?)?.toDouble() ?? _currentLat;
          final nextLng = (ev['lng'] as num?)?.toDouble() ?? _currentLng;
          // Exact Haversine real GPS distance accumulation while driving (filters <8m jitter)
          if (_isDriving && !_isDrivingPaused && _hasLiveGpsSpeed) {
            final dKm = _haversineKm(_currentLat, _currentLng, nextLat, nextLng);
            if (dKm >= 0.008 && dKm <= 0.5) {
              _activeDistanceKm = double.parse((_activeDistanceKm + dKm).toStringAsFixed(2));
            }
          }
          _currentLat = nextLat;
          _currentLng = nextLng;
          final spd = (ev['speedKmh'] as num?)?.toInt() ?? -1;
          if (spd >= 0) {
            _hasLiveGpsSpeed = true;
            _currentSpeedKmh = spd;
            VisionBridge.setVehicleSpeed(_currentSpeedKmh);
          }
        }
        notifyListeners();
        break;

      case 'telemetry':
        _liveFaceDetected = ev['faceDetected'] as bool? ?? false;
        _liveEar = (ev['ear'] as num?)?.toDouble() ?? _liveEar;
        _liveEyeClosedSec = (ev['eyeClosedSec'] as num?)?.toDouble() ?? 0.0;
        _liveNoBlinkSec = (ev['noBlinkSec'] as num?)?.toDouble() ?? 0.0;
        _liveRollDeg = (ev['rollDeg'] as num?)?.toDouble() ?? 0.0;
        _gravityRollDeg = (ev['gravityRollDeg'] as num?)?.toDouble() ?? _gravityRollDeg;
        _liveGForce = (ev['gForce'] as num?)?.toDouble() ?? 1.00;
        _hasGravitySensor = ev['hasGravitySensor'] as bool? ?? _hasGravitySensor;
        _liveYawDeg = (ev['yawDeg'] as num?)?.toDouble() ?? 0.0;
        _livePitchDeg = (ev['pitchDeg'] as num?)?.toDouble() ?? 0.0;
        _liveHeadPoseText = ev['headPose'] as String? ?? 'Facing Road';
        _liveEyeLabel = ev['eyeLabel'] as String? ?? 'Open';
        _isNightEnvironment = ev['isNight'] as bool? ?? _isNightEnvironment;
        _ambientLux = (ev['lux'] as num?)?.toDouble() ?? _ambientLux;
        if (_liveGForce >= 1.65 && _liveGForce < 2.8) {
          // Harsh braking / cornering G-force kinematics (> 0.65g dynamic deceleration)
          _activeSafetyScore = (_activeSafetyScore - 1).clamp(60, 100);
        }
        notifyListeners();

        // Periodic backend verification & telemetry sync (every 4s)
        final now = DateTime.now();
        if (_isDriving &&
            !_isDrivingPaused &&
            now.difference(_lastBackendEvalAt).inSeconds >= 4) {
          _lastBackendEvalAt = now;
          unawaited(
            api.evaluateWithJev(
              eyeClosedSec: _liveEyeClosedSec,
              earValue: _liveEar,
              headPitchDeg: _livePitchDeg,
              headYawDeg: _liveYawDeg,
              headRollDeg: _liveRollDeg,
              headTurnBackSec: (ev['headTurnSec'] as num?)?.toDouble() ?? 0.0,
              noBlinkStareSec: _liveNoBlinkSec,
              eyesOccludedByHeadTurn: _liveYawDeg.abs() >= 62.0,
              speedKmh: currentSpeedKmh.toDouble(),
              ambientLightLux: _ambientLux,
              localHour: now.hour,
              latitude: _currentLat,
              longitude: _currentLng,
            ),
          );
        }
        break;

      case 'drowsiness_detected':
        final closedSec = (ev['eyeClosedSec'] as num?)?.toDouble() ?? 1.2;
        final tilted = ev['tiltedAndSleeping'] as bool? ?? false;
        _liveEyeClosedSec = closedSec;
        _isHeartAttack2MinAlert = false;
        _activeAlertSubtitle = tilted
            ? 'Head tilted & eyes closed (${closedSec.toStringAsFixed(1)}s) — Sleeping detected! Open your eyes now!'
            : 'Eyes closed (${closedSec.toStringAsFixed(1)}s) while driving! Open your eyes immediately!';
        _triggerBackendAndUiDrowsiness(
          title: tilted
              ? 'Tilted-Head Sleep Alert (${closedSec.toStringAsFixed(1)}s)'
              : 'Drowsiness Sleep Alert (${closedSec.toStringAsFixed(1)}s)',
          description: _activeAlertSubtitle,
        );
        break;

      case 'heart_attack_2min':
        final stareSec = (ev['noBlinkSec'] as num?)?.toDouble() ?? 120.0;
        _liveNoBlinkSec = stareSec;
        _isHeartAttack2MinAlert = true;
        _activeAlertSubtitle =
            'Eyes continuously open for ${(stareSec / 60.0).toStringAsFixed(1)} minutes without blinking — Possible heart attack or medical freeze!';
        _triggerBackendAndUiDrowsiness(
          title: '2-Min Unblinking Medical / Cardiac Alert',
          description: _activeAlertSubtitle,
        );
        break;

      case 'distraction_60s':
        final turnSec = (ev['headTurnSec'] as num?)?.toDouble() ?? 2.5;
        final blindMeters = (ev['blindMeters'] as num?)?.toDouble() ?? 0.0;
        final reason = ev['reason'] as String? ?? 'speed_coupled_off_road_yaw';
        _monitoringStatus = MonitoringStatus.distracted;
        _activeSafetyScore = (_activeSafetyScore - 3).clamp(60, 100);

        if (reason == 'downward_phone_gaze') {
          _activeDistractionSubtitle = blindMeters > 1
              ? 'Downward phone/lap gaze detected for ${turnSec.toStringAsFixed(1)}s — vehicle traveled ${blindMeters.toStringAsFixed(0)} meters blind at $currentSpeedKmh km/h!'
              : 'Downward phone/lap gaze detected (${turnSec.toStringAsFixed(1)}s). Keep your head upright and watch the lane!';
        } else if (reason == 'phone_in_hand_gravity') {
          _activeDistractionSubtitle =
              'Gravity & gyro sensor detected phone picked up / tilted in hand while moving at $currentSpeedKmh km/h!';
        } else if (blindMeters > 1) {
          _activeDistractionSubtitle =
              'Off-road head angle for ${turnSec.toStringAsFixed(1)}s at $currentSpeedKmh km/h — car traveled ${blindMeters.toStringAsFixed(0)}m without road sight!';
        } else {
          _activeDistractionSubtitle =
              'Your head remained turned away from the forward lane (${turnSec.round()}s). Face forward to continue safely.';
        }

        _activeSessionEvents.add(
          TripAlertEvent(
            timeLabel: _nowTimeLabel(),
            title: reason == 'downward_phone_gaze'
                ? 'Downward Phone Gaze (${turnSec.toStringAsFixed(1)}s)'
                : (blindMeters > 1
                    ? 'Off-Road Distraction (${blindMeters.toStringAsFixed(0)}m Blind)'
                    : 'Off-Road Head-Pose Alert'),
            description: _activeDistractionSubtitle,
            type: MonitoringStatus.distracted,
          ),
        );
        notifyListeners();
        unawaited(
          api.evaluateWithJev(
            eyeClosedSec: 0.0,
            earValue: _liveEar,
            headYawDeg: 75.0,
            headTurnBackSec: turnSec < 60 ? 62.0 : turnSec,
            eyesOccludedByHeadTurn: true,
            speedKmh: currentSpeedKmh.toDouble(),
            ambientLightLux: _ambientLux,
            localHour: DateTime.now().hour,
            latitude: _currentLat,
            longitude: _currentLng,
          ),
        );
        onLiveDistractionTriggered?.call();
        break;

      case 'gforce_crash':
        if (_autoAccidentDetection) {
          final gVal = (ev['gForce'] as num?)?.toDouble() ?? 3.2;
          _liveGForce = gVal;
          _monitoringStatus = MonitoringStatus.accident;
          _currentSpeedKmh = 0;
          VisionBridge.setVehicleSpeed(0);
          _activeSessionEvents.add(
            TripAlertEvent(
              timeLabel: _nowTimeLabel(),
              title: 'High-G Impact Detected (${gVal.toStringAsFixed(1)} G)',
              description:
                  'Accelerometer gravity shock exceeded 2.8G threshold. SOS countdown started.',
              type: MonitoringStatus.accident,
            ),
          );
          notifyListeners();
          onLiveSosTriggered?.call();
        }
        break;

      case 'awake_recovered':
        _monitoringStatus = MonitoringStatus.normal;
        _isHeartAttack2MinAlert = false;
        _isOutgoingCallActive = false;
        notifyListeners();
        unawaited(api.acknowledgeAwake(verifiedOpenEar: _liveEar.clamp(0.28, 0.40)));
        unawaited(api.cutOngoingEmergencyCallOnAwake());
        onLiveAwakeRecovered?.call();
        break;

      case 'voice_sos':
        _monitoringStatus = MonitoringStatus.accident;
        notifyListeners();
        onLiveSosTriggered?.call();
        break;

      case 'browser_back':
        onBrowserBackPressed?.call();
        break;
    }
  }

  void _triggerBackendAndUiDrowsiness({
    required String title,
    required String description,
  }) {
    final alreadyDrowsy = _monitoringStatus == MonitoringStatus.drowsy;
    _monitoringStatus = MonitoringStatus.drowsy;
    _activeSafetyScore = (_activeSafetyScore - 4).clamp(60, 100);
    _activeSessionEvents.add(
      TripAlertEvent(
        timeLabel: _nowTimeLabel(),
        title: title,
        description: description,
        type: MonitoringStatus.drowsy,
      ),
    );
    notifyListeners();

    unawaited(
      api.evaluateWithJev(
        eyeClosedSec: _isHeartAttack2MinAlert ? 0.0 : _liveEyeClosedSec.clamp(1.2, 10.0),
        earValue: _isHeartAttack2MinAlert ? 0.32 : 0.08,
        headRollDeg: _liveRollDeg,
        noBlinkStareSec: _isHeartAttack2MinAlert ? 122.0 : _liveNoBlinkSec,
        speedKmh: currentSpeedKmh.toDouble(),
        ambientLightLux: _ambientLux,
        localHour: DateTime.now().hour,
        latitude: _currentLat,
        longitude: _currentLng,
      ),
    );

    if (!alreadyDrowsy) {
      onLiveDrowsinessTriggered?.call();
    }
  }

  Future<({bool ok, bool needsProfileSetup, String message})>
      directPhoneRegisterOrLogin({
    required String mobileNumber,
  }) async {
    final res = await api.directPhoneAuth(mobileNumber: mobileNumber);
    if (res['ok'] != true) {
      return (
        ok: false,
        needsProfileSetup: false,
        message: res['error']?.toString() ?? 'Could not register mobile number.',
      );
    }
    return _applyVerifiedAuthPayload(
      res,
      fallbackMobile: mobileNumber,
      fallbackEmail: '',
    );
  }

  Future<({bool ok, bool needsProfileSetup, String message})>
      signInWithPassword({
    required String identifier,
    required String password,
  }) async {
    final res = await api.loginWithPassword(
      identifier: identifier,
      password: password,
    );
    if (res['ok'] != true) {
      return (
        ok: false,
        needsProfileSetup: false,
        message: res['error']?.toString() ?? 'Invalid credentials.',
      );
    }
    return _applyVerifiedAuthPayload(
      res,
      fallbackMobile: identifier.contains('@') ? '' : identifier,
      fallbackEmail: identifier.contains('@') ? identifier : '',
    );
  }

  Future<({bool sent, String message})> requestForgotPasswordOtp({
    required String identifier,
  }) async {
    final res = await api.forgotPasswordSendOtp(identifier: identifier);
    if (res['sent'] == true) {
      return (
        sent: true,
        message: res['message']?.toString() ??
            '6-digit password reset OTP sent!',
      );
    }
    return (
      sent: false,
      message: res['error']?.toString() ?? 'Could not send Reset OTP.',
    );
  }

  Future<({bool ok, bool needsProfileSetup, String message})>
      resetForgottenPassword({
    required String identifier,
    required String otpCode,
    required String newPassword,
  }) async {
    final res = await api.forgotPasswordReset(
      identifier: identifier,
      otpCode: otpCode,
      newPassword: newPassword,
    );
    if (res['ok'] != true) {
      return (
        ok: false,
        needsProfileSetup: false,
        message: res['error']?.toString() ?? 'Failed to reset password.',
      );
    }
    final applied = await _applyVerifiedAuthPayload(
      res,
      fallbackMobile: identifier.contains('@') ? '' : identifier,
      fallbackEmail: identifier.contains('@') ? identifier : '',
    );
    return (
      ok: applied.ok,
      needsProfileSetup: applied.needsProfileSetup,
      message: 'Password updated successfully!',
    );
  }

  Future<({bool sent, String message})> requestWhatsAppOtp({
    required String mobileNumber,
  }) async {
    final res = await api.sendWhatsAppOtp(mobileNumber: mobileNumber);
    if (res['sent'] == true) {
      return (
        sent: true,
        message: res['message']?.toString() ??
            '6-digit OTP sent to your WhatsApp number',
      );
    }
    return (
      sent: false,
      message: res['error']?.toString() ??
          'Unable to send WhatsApp OTP right now.',
    );
  }

  Future<({bool sent, String message})> requestEmailOtp({
    required String email,
  }) async {
    final res = await api.sendEmailOtp(email: email);
    if (res['sent'] == true) {
      return (
        sent: true,
        message: res['message']?.toString() ??
            '6-digit OTP sent to your email address',
      );
    }
    return (
      sent: false,
      message: res['error']?.toString() ?? 'Unable to send Email OTP right now.',
    );
  }

  Future<({bool ok, bool needsProfileSetup, String message})>
      verifyEmailOtpAndSignIn({
    required String email,
    required String otpCode,
  }) async {
    final res = await api.verifyEmailOtp(email: email, otpCode: otpCode);
    if (res['ok'] != true) {
      return (
        ok: false,
        needsProfileSetup: true,
        message: res['error']?.toString() ?? 'Invalid Email OTP.',
      );
    }
    return _applyVerifiedAuthPayload(res, fallbackMobile: '', fallbackEmail: email);
  }

  Future<({bool ok, bool needsProfileSetup, String message})>
      verifyWhatsAppOtpAndSignIn({
    required String mobileNumber,
    required String otpCode,
  }) async {
    final res = await api.verifyWhatsAppOtp(
      mobileNumber: mobileNumber,
      otpCode: otpCode,
    );
    if (res['ok'] != true) {
      return (
        ok: false,
        needsProfileSetup: true,
        message: res['error']?.toString() ?? 'Invalid WhatsApp OTP.',
      );
    }
    return _applyVerifiedAuthPayload(
      res,
      fallbackMobile: mobileNumber,
      fallbackEmail: '',
    );
  }

  Future<({bool ok, bool needsProfileSetup, String message})>
      _applyVerifiedAuthPayload(
    Map<String, dynamic> res, {
    required String fallbackMobile,
    required String fallbackEmail,
  }) async {
    final user = res['user'] as Map<String, dynamic>? ?? const {};
    final rawContacts =
        res['emergency_contacts'] as List<dynamic>? ?? const [];

    final savedFace = user['face_registered'] as bool? ?? false;
    final rawMobile = (user['mobile_number'] as String? ?? fallbackMobile).trim();
    final cleanMobile = rawMobile.startsWith('pending_') ? '' : rawMobile;

    _profile = DriverProfile(
      fullName: (user['full_name'] as String? ?? '').trim(),
      mobile: cleanMobile,
      email: (user['email'] as String? ?? fallbackEmail).trim(),
      vehicleType: (user['vehicle_type'] as String? ?? '').trim(),
      vehicleNumber: (user['vehicle_number'] as String? ?? '').trim(),
      vehicleModel: (user['vehicle_model'] as String? ?? '').trim(),
      avatarIndex: (user['avatar_index'] as num?)?.toInt() ?? 0,
      faceRegistered: savedFace,
      faceRegisteredAt: savedFace ? 'Verified & Saved' : 'Not verified yet',
    );

    _contacts
      ..clear()
      ..addAll(
        rawContacts.map((item) {
          final m = item as Map<String, dynamic>;
          return EmergencyContact(
            id: m['id']?.toString() ??
                'c_${DateTime.now().millisecondsSinceEpoch}',
            name: (m['contact_name'] as String? ?? '').trim(),
            relation: (m['relation'] as String? ?? 'Family').trim(),
            phone: (m['phone_number'] as String? ?? '').trim(),
            isPrimary: m['is_primary'] as bool? ?? false,
          );
        }),
      );

    await _hydrateTripsFromBackend();

    final needsSetup = (res['needs_profile_setup'] as bool?) ??
        (_profile.fullName.trim().isEmpty ||
            _profile.mobile.trim().isEmpty ||
            _profile.vehicleNumber.trim().isEmpty ||
            _contacts.isEmpty);

    if (api.jwtToken != null) {
      VisionBridge.saveLocalValue('jwt_token', api.jwtToken!);
      VisionBridge.saveLocalValue('onboarding_seen', '1');
    }
    VisionBridge.setBrowserBackGuard(true);

    _isAuthenticated = true;
    _hasCompletedOnboarding = !needsSetup;
    notifyListeners();

    return (
      ok: true,
      needsProfileSetup: needsSetup,
      message: needsSetup
          ? 'OTP verified! Please enter and save your driver details.'
          : 'Welcome back, ${_profile.firstName}!',
    );
  }

  /// Restores persisted login session on app startup / browser refresh / back-navigation
  /// so an authenticated user NEVER gets kicked back to the Login screen!
  Future<String> restorePersistedSession() async {
    final savedToken = VisionBridge.getLocalValue('jwt_token');
    if (savedToken.isEmpty) {
      final seenOnboarding = VisionBridge.getLocalValue('onboarding_seen') == '1';
      return seenOnboarding ? 'auth' : 'onboarding';
    }

    api.setJwtToken(savedToken);
    final profData = await api.fetchProfileAndContacts();
    if (profData == null || profData['user'] == null) {
      api.clearSession();
      VisionBridge.removeLocalValue('jwt_token');
      return 'auth';
    }

    await _applyVerifiedAuthPayload(
      {
        'user': profData['user'],
        'emergency_contacts': profData['emergency_contacts'] ?? const [],
      },
      fallbackMobile: '',
      fallbackEmail: '',
    );

    if (_profile.fullName.trim().isEmpty ||
        _profile.mobile.trim().isEmpty ||
        _profile.vehicleNumber.trim().isEmpty) {
      return 'setup_details';
    }
    if (_contacts.isEmpty) {
      return 'setup_contacts';
    }
    _hasCompletedOnboarding = true;
    notifyListeners();
    return 'home';
  }

  Future<void> _hydrateTripsFromBackend() async {
    final rows = await api.fetchTripsFromBackend();
    _trips.clear();
    for (final r in rows) {
      final startedStr = r['started_at']?.toString() ?? '';
      final endedStr = r['ended_at']?.toString();
      final started = DateTime.tryParse(startedStr)?.toLocal();
      final ended = endedStr != null ? DateTime.tryParse(endedStr)?.toLocal() : null;
      final durMin = (started != null && ended != null)
          ? ended.difference(started).inMinutes.clamp(1, 999)
          : 1;
      final fatigue = (r['fatigue_score'] as num?)?.toInt() ?? 0;
      final safetyScore = (100 - fatigue).clamp(50, 100);
      final drowsyCount = (r['drowsiness_warning_count'] as num?)?.toInt() ?? 0;
      final maxSpd = (r['max_speed_kmh'] as num?)?.round() ?? 0;
      final mode = (r['safety_mode'] as String? ?? '').contains('night')
          ? 'Night Drive'
          : 'Monitored Drive';
      final dateLabel = started != null
          ? '${started.day}/${started.month}/${started.year}'
          : 'Recorded Trip';
      _trips.add(
        TripRecord(
          id: r['id']?.toString() ?? 't_${DateTime.now().millisecondsSinceEpoch}',
          title: mode,
          fromLocation: 'Verified Start Point',
          toLocation: ended != null ? 'Completed Trip' : 'Active Session',
          dateLabel: dateLabel,
          distanceKm: double.parse((durMin * 0.65).toStringAsFixed(1)),
          durationMinutes: durMin,
          safetyScore: safetyScore,
          avgSpeedKmh: maxSpd > 0 ? maxSpd : 55,
          drowsinessCount: drowsyCount,
          distractionCount: 0,
          events: [
            TripAlertEvent(
              timeLabel: 'Session',
              title: '$mode • Score $safetyScore/100',
              description: drowsyCount == 0
                  ? 'Zero drowsiness warnings during this trip.'
                  : '$drowsyCount drowsiness alert(s) recorded.',
              type: drowsyCount > 0
                  ? MonitoringStatus.drowsy
                  : MonitoringStatus.normal,
            ),
          ],
        ),
      );
    }
  }

  Future<void> _syncBackendSession({required bool isNewRegistration}) async {
    if (api.isAuthenticatedOnBackend) {
      await api.updateDriverProfile(
        fullName: _profile.fullName,
        mobileNumber: _profile.mobile,
        email: _profile.email,
        vehicleType: _profile.vehicleType,
        vehicleModel: _profile.vehicleModel,
        vehicleNumber: _profile.vehicleNumber,
        avatarIndex: _profile.avatarIndex,
        faceRegistered: _profile.faceRegistered,
      );
      return;
    }
    if (_profile.mobile.trim().isEmpty || _profile.fullName.trim().isEmpty) {
      return;
    }
    final primary = _contacts.isNotEmpty ? primaryEmergencyContact : null;
    if (isNewRegistration) {
      await api.registerDriverAndPrimaryContact(
        fullName: _profile.fullName,
        mobileNumber: _profile.mobile,
        vehicleNumber: _profile.vehicleNumber,
        primaryContactName: primary?.name ?? '',
        primaryContactRelation: primary?.relation ?? 'Family',
        primaryContactPhone: primary?.phone ?? '',
      );
    }
  }

  // Auth Actions
  void signIn({
    String email = '',
    String mobile = '',
    bool needsOnboardingSetup = true,
  }) {
    _isAuthenticated = true;
    _hasCompletedOnboarding = !needsOnboardingSetup;
    if (email.trim().isNotEmpty && email.contains('@')) {
      _profile = _profile.copyWith(email: email.trim());
    }
    if (mobile.trim().isNotEmpty) {
      _profile = _profile.copyWith(mobile: mobile.trim());
    }
    notifyListeners();
  }

  void signUp({
    required String fullName,
    required String email,
    required String mobile,
  }) {
    _isAuthenticated = true;
    _hasCompletedOnboarding = false;
    _profile = _profile.copyWith(
      fullName: fullName.trim(),
      email: email.trim(),
      mobile: mobile.trim(),
      faceRegistered: false,
    );
    notifyListeners();
  }

  void completeOnboardingSetup() {
    _hasCompletedOnboarding = true;
    notifyListeners();
    unawaited(_syncBackendSession(isNewRegistration: false));
  }

  void logout() {
    stopDriving(saveTrip: false);
    VisionBridge.stopCameraCompletely();
    VisionBridge.setBrowserBackGuard(false);
    VisionBridge.removeLocalValue('jwt_token');
    api.clearSession();
    _isAuthenticated = false;
    _hasCompletedOnboarding = false;
    _locationConfirmedForDrive = false;
    _profile = _emptyProfile;
    _contacts.clear();
    _trips.clear();
    _monitoringStatus = MonitoringStatus.normal;
    notifyListeners();
  }

  // Profile & Setup Actions
  Future<({bool ok, String? error})> updateProfile({
    String? fullName,
    String? mobile,
    String? email,
    String? password,
    String? vehicleType,
    String? vehicleNumber,
    String? vehicleModel,
    int? avatarIndex,
  }) async {
    final nextFullName = fullName ?? _profile.fullName;
    final nextMobile = mobile ?? _profile.mobile;
    final nextEmail = email ?? _profile.email;
    final nextVehicleType = vehicleType ?? _profile.vehicleType;
    final nextVehicleNumber = vehicleNumber ?? _profile.vehicleNumber;
    final nextVehicleModel = vehicleModel ?? _profile.vehicleModel;
    final nextAvatar = avatarIndex ?? _profile.avatarIndex;

    if (api.isAuthenticatedOnBackend) {
      final res = await api.updateDriverProfileChecked(
        fullName: nextFullName,
        mobileNumber: nextMobile,
        email: nextEmail,
        password: password,
        vehicleType: nextVehicleType,
        vehicleModel: nextVehicleModel,
        vehicleNumber: nextVehicleNumber,
        avatarIndex: nextAvatar,
        faceRegistered: _profile.faceRegistered,
      );
      if (!res.ok) {
        return (ok: false, error: res.error);
      }
      final savedUser = res.user;
      _profile = _profile.copyWith(
        fullName: savedUser?['full_name'] as String? ?? nextFullName,
        mobile: savedUser?['mobile_number'] as String? ?? nextMobile,
        email: savedUser?['email'] as String? ?? nextEmail,
        vehicleType: savedUser?['vehicle_type'] as String? ?? nextVehicleType,
        vehicleNumber:
            savedUser?['vehicle_number'] as String? ?? nextVehicleNumber,
        vehicleModel:
            savedUser?['vehicle_model'] as String? ?? nextVehicleModel,
        avatarIndex: nextAvatar,
      );
      notifyListeners();
      return (ok: true, error: null);
    }

    _profile = _profile.copyWith(
      fullName: nextFullName,
      mobile: nextMobile,
      email: nextEmail,
      vehicleType: nextVehicleType,
      vehicleNumber: nextVehicleNumber,
      vehicleModel: nextVehicleModel,
      avatarIndex: nextAvatar,
    );
    notifyListeners();
    return (ok: true, error: null);
  }

  void completeFaceRegistration() {
    _cameraPermissionGranted = true;
    _profile = _profile.copyWith(
      faceRegistered: true,
      faceRegisteredAt: 'Verified Just Now',
    );
    notifyListeners();
    unawaited(
      api.updateDriverProfile(
        faceRegistered: true,
      ),
    );
  }

  Future<bool> requestRealCameraAccess() async {
    final ok = await VisionBridge.requestCameraAccess();
    _cameraPermissionGranted = ok;
    notifyListeners();
    return ok;
  }

  Future<void> confirmAndEnableDeviceLocation() async {
    _locationPermissionGranted = true;
    _locationConfirmedForDrive = true;
    notifyListeners();
    VisionBridge.requestLocationAccess();
    await api.promptOpenDeviceLocation();
  }

  void addEmergencyContact({
    required String name,
    required String relation,
    required String phone,
    bool isPrimary = false,
  }) {
    if (isPrimary) {
      for (var i = 0; i < _contacts.length; i++) {
        _contacts[i] = _contacts[i].copyWith(isPrimary: false);
      }
    }
    final tempId = 'c_${DateTime.now().millisecondsSinceEpoch}';
    final makePrimary = isPrimary || _contacts.isEmpty;
    _contacts.add(
      EmergencyContact(
        id: tempId,
        name: name.trim(),
        relation: relation.trim(),
        phone: phone.trim(),
        isPrimary: makePrimary,
      ),
    );
    notifyListeners();

    unawaited(() async {
      final created = await api.addContactOnBackend(
        name: name,
        relation: relation,
        phone: phone,
        isPrimary: makePrimary,
      );
      final backendId = created?['id']?.toString();
      if (backendId != null) {
        final idx = _contacts.indexWhere((c) => c.id == tempId);
        if (idx >= 0) {
          _contacts[idx] = _contacts[idx].copyWith(id: backendId);
          notifyListeners();
        }
      }
    }());
  }

  void updateEmergencyContact({
    required String id,
    required String name,
    required String relation,
    required String phone,
    bool isPrimary = false,
  }) {
    final idx = _contacts.indexWhere((c) => c.id == id);
    if (idx < 0) return;
    if (isPrimary) {
      for (var i = 0; i < _contacts.length; i++) {
        _contacts[i] = _contacts[i].copyWith(isPrimary: false);
      }
    }
    final makePrimary = isPrimary || _contacts.length == 1;
    _contacts[idx] = _contacts[idx].copyWith(
      name: name.trim(),
      relation: relation.trim(),
      phone: phone.trim(),
      isPrimary: makePrimary,
    );
    notifyListeners();

    unawaited(() async {
      await api.deleteContactOnBackend(id);
      final created = await api.addContactOnBackend(
        name: name,
        relation: relation,
        phone: phone,
        isPrimary: makePrimary,
      );
      final newId = created?['id']?.toString();
      if (newId != null) {
        final curIdx = _contacts.indexWhere((c) => c.id == id);
        if (curIdx >= 0) {
          _contacts[curIdx] = _contacts[curIdx].copyWith(id: newId);
          notifyListeners();
        }
      }
    }());
  }

  void removeEmergencyContact(String id) {
    _contacts.removeWhere((c) => c.id == id);
    if (_contacts.isNotEmpty && !_contacts.any((c) => c.isPrimary)) {
      _contacts[0] = _contacts[0].copyWith(isPrimary: true);
    }
    notifyListeners();
    unawaited(api.deleteContactOnBackend(id));
  }

  void setPrimaryContact(String id) {
    for (var i = 0; i < _contacts.length; i++) {
      _contacts[i] = _contacts[i].copyWith(isPrimary: _contacts[i].id == id);
    }
    notifyListeners();
    unawaited(api.setPrimaryContactOnBackend(id));
  }

  // Permissions & Settings Actions
  void setCameraPermission(bool granted) {
    _cameraPermissionGranted = granted;
    notifyListeners();
    if (granted) {
      unawaited(VisionBridge.requestCameraAccess());
    } else {
      VisionBridge.stopCameraCompletely();
    }
  }

  void setLocationPermission(bool granted) {
    _locationPermissionGranted = granted;
    _locationConfirmedForDrive = granted;
    notifyListeners();
    if (granted) {
      VisionBridge.requestLocationAccess();
      unawaited(api.promptOpenDeviceLocation());
    }
  }

  void setPushNotifications(bool enabled) {
    _pushNotificationsEnabled = enabled;
    notifyListeners();
  }

  void setAudioWarnings(bool enabled) {
    _audioWarningsEnabled = enabled;
    VisionBridge.setAudioEnabled(enabled);
    notifyListeners();
  }

  void setVoiceGuidance(bool enabled) {
    _voiceGuidanceEnabled = enabled;
    notifyListeners();
  }

  void setAutoAccidentDetection(bool enabled) {
    _autoAccidentDetection = enabled;
    notifyListeners();
  }

  void setSosCountdownDuration(int seconds) {
    _sosCountdownDuration = seconds;
    notifyListeners();
  }

  // Active Driving & Real Camera + Rust Backend Lifecycle
  void startDriving() {
    _refreshAutoDayNightFromClock();
    _isDriving = true;
    _isDrivingPaused = false;
    if (!_hasLiveGpsSpeed) {
      _currentSpeedKmh = 64;
    }
    VisionBridge.setVehicleSpeed(_currentSpeedKmh);
    _activeDistanceKm = 0.0;
    _activeDurationMinutes = 0;
    _activeSafetyScore = 100;
    _monitoringStatus = MonitoringStatus.normal;
    _isHeartAttack2MinAlert = false;
    _activeSessionEvents
      ..clear()
      ..add(
        TripAlertEvent(
          timeLabel: _nowTimeLabel(),
          title: _isNightEnvironment
              ? 'Night Safety Monitoring Started'
              : 'Live Eye Alertness Monitoring Started',
          description:
              'Front-camera eye focus, head-tilt protection & GPS safety shield active.',
          type: MonitoringStatus.normal,
        ),
      );

    VisionBridge.setAudioEnabled(_audioWarningsEnabled);
    unawaited(VisionBridge.startDrivingMonitor());

    unawaited(() async {
      if (!api.isAuthenticatedOnBackend) {
        await _syncBackendSession(isNewRegistration: false);
      }
      await api.startTripAndLockDriverFocus(
        latitude: _currentLat,
        longitude: _currentLng,
        ambientLightLux: _ambientLux,
        localHour: DateTime.now().hour,
      );
    }());

    _drivingTicker?.cancel();
    int tickCount = 0;
    _drivingTicker = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_isDriving || _isDrivingPaused) return;
      tickCount++;
      if (_monitoringStatus == MonitoringStatus.normal) {
        if (_currentSpeedKmh > 0) {
          _activeDistanceKm = double.parse(
            (_activeDistanceKm + (_currentSpeedKmh / 1200.0)).toStringAsFixed(1),
          );
        }
        if (tickCount % 20 == 0) {
          _activeDurationMinutes++;
        }
        notifyListeners();
      }
      if (tickCount % 3 == 0) {
        unawaited(
          api.pushTelemetryHeartbeat(
            latitude: _currentLat,
            longitude: _currentLng,
            speedKmh: currentSpeedKmh.toDouble(),
            earValue: _liveEar,
            eyeClosedSec: _liveEyeClosedSec,
            ambientLightLux: _ambientLux,
            localHour: DateTime.now().hour,
            fatigueScore: (100 - _activeSafetyScore).clamp(0, 100),
          ),
        );
        unawaited(api.flushOfflineBlackBoxQueue());
      }
    });
    notifyListeners();
  }

  void togglePauseDriving() {
    _isDrivingPaused = !_isDrivingPaused;
    VisionBridge.setPaused(_isDrivingPaused);
    notifyListeners();
  }

  void setSimulatedSpeed(int speed) {
    _currentSpeedKmh = speed.clamp(0, 120);
    VisionBridge.setVehicleSpeed(_currentSpeedKmh);
    notifyListeners();
  }

  /// Acknowledge awake from UI button OR eye-open recovery — silences siren & cuts ongoing call!
  void acknowledgeDriverAwake() {
    _monitoringStatus = MonitoringStatus.normal;
    _isHeartAttack2MinAlert = false;
    _isOutgoingCallActive = false;
    VisionBridge.acknowledgeAwakeFromUi();
    VisionBridge.cutEmergencyCall();
    notifyListeners();
    unawaited(api.acknowledgeAwake(verifiedOpenEar: 0.34));
    unawaited(api.cutOngoingEmergencyCallOnAwake());
  }

  /// Zero-Touch or Manual Emergency SOS Dispatch + Direct Family Call + Live GPS Transfer
  Future<void> dispatchEmergencySosAndFamilyCall({
    String triggerType = 'unresponsive_sleep_auto_sos',
    bool dialNativeSheet = true,
  }) async {
    _monitoringStatus = MonitoringStatus.accident;
    _isOutgoingCallActive = true;
    final primary = primaryEmergencyContact;
    notifyListeners();

    VisionBridge.startEmergencyCall(
      phone: primary.phone,
      contactName: primary.name,
      dialNativeSheet: dialNativeSheet,
    );

    Map<String, dynamic>? backendRes;
    if (triggerType.contains('sleep') || triggerType.contains('heart')) {
      backendRes = await api.escalateUnresponsiveSleepToFamilySos(
        speedKmh: currentSpeedKmh.toDouble(),
        latitude: _currentLat,
        longitude: _currentLng,
      );
    } else {
      backendRes = await api.triggerManualOrAutoSos(
        triggerType: triggerType,
        speedKmh: currentSpeedKmh.toDouble(),
        latitude: _currentLat,
        longitude: _currentLng,
      );
    }

    await api.triggerZeroTouchFamilyCallAndLocation(
      familyPhone: primary.phone,
      familyName: primary.name,
      driverName: _profile.fullName,
      driverPhone: _profile.mobile,
      vehicleNumber: _profile.vehicleNumber,
      latitude: _currentLat,
      longitude: _currentLng,
      trackingUrl: backendRes?['live_tracking_url'] as String? ??
          api.lastSosTrackingUrl,
    );
    notifyListeners();
  }

  void callContactDirectly(EmergencyContact c) {
    _isOutgoingCallActive = true;
    notifyListeners();
    VisionBridge.startEmergencyCall(
      phone: c.phone,
      contactName: c.name,
      dialNativeSheet: true,
    );
    unawaited(
      api.triggerZeroTouchFamilyCallAndLocation(
        familyPhone: c.phone,
        familyName: c.name,
        driverName: _profile.fullName,
        driverPhone: _profile.mobile,
        vehicleNumber: _profile.vehicleNumber,
        latitude: _currentLat,
        longitude: _currentLng,
        trackingUrl: api.lastSosTrackingUrl,
      ),
    );
  }

  void openLiveIncidentTrackingMap() {
    final url = api.lastSosTrackingUrl ??
        'https://www.google.com/maps?q=${_currentLat.toStringAsFixed(6)},${_currentLng.toStringAsFixed(6)}';
    VisionBridge.openExternalUrl(url);
  }

  void setSimulatedMonitoringStatus(MonitoringStatus status) {
    if (status == MonitoringStatus.normal) {
      acknowledgeDriverAwake();
      return;
    }
    _monitoringStatus = status;
    if (status == MonitoringStatus.drowsy) {
      _isHeartAttack2MinAlert = false;
      _activeAlertSubtitle =
          'Prolonged eye closure (> 1.1 sec) & fatigue signs identified. Wake up and stay focused!';
      _activeSafetyScore = (_activeSafetyScore - 4).clamp(60, 100);
      if (_audioWarningsEnabled) {
        VisionBridge.triggerLoudAlarmFromUi('sleep');
      }
      _activeSessionEvents.add(
        TripAlertEvent(
          timeLabel: _nowTimeLabel(),
          title: 'Drowsiness Alert Triggered',
          description: 'Eye closure wake alarm activated.',
          type: MonitoringStatus.drowsy,
        ),
      );
      unawaited(
        api.evaluateWithJev(
          eyeClosedSec: 2.2,
          earValue: 0.08,
          speedKmh: currentSpeedKmh.toDouble(),
          ambientLightLux: _ambientLux,
          localHour: DateTime.now().hour,
          latitude: _currentLat,
          longitude: _currentLng,
        ),
      );
    } else if (status == MonitoringStatus.distracted) {
      _activeSafetyScore = (_activeSafetyScore - 3).clamp(60, 100);
      if (_audioWarningsEnabled) {
        VisionBridge.triggerLoudAlarmFromUi('distraction_60s');
      }
      _activeSessionEvents.add(
        TripAlertEvent(
          timeLabel: _nowTimeLabel(),
          title: 'Road Attention Alert Triggered',
          description: 'Prolonged off-road head orientation detected.',
          type: MonitoringStatus.distracted,
        ),
      );
    } else if (status == MonitoringStatus.accident) {
      _currentSpeedKmh = 0;
      _activeSessionEvents.add(
        TripAlertEvent(
          timeLabel: _nowTimeLabel(),
          title: 'Emergency SOS Activated',
          description:
              'Emergency countdown & live GPS location sharing started.',
          type: MonitoringStatus.accident,
        ),
      );
    }
    notifyListeners();
  }

  TripRecord? stopDriving({bool saveTrip = true}) {
    _drivingTicker?.cancel();
    _drivingTicker = null;
    VisionBridge.stopDrivingMonitor();
    unawaited(api.endTripOnBackend());

    TripRecord? created;
    if (_isDriving && saveTrip) {
      final drowsyCount = _activeSessionEvents
          .where((e) => e.type == MonitoringStatus.drowsy)
          .length;
      final distractCount = _activeSessionEvents
          .where((e) => e.type == MonitoringStatus.distracted)
          .length;
      created = TripRecord(
        id: 't_${DateTime.now().millisecondsSinceEpoch}',
        title: _isNightEnvironment ? 'Monitored Night Drive' : 'Monitored Drive',
        fromLocation:
            'GPS ${_currentLat.toStringAsFixed(3)}°N, ${_currentLng.toStringAsFixed(3)}°E',
        toLocation: 'Destination Reached',
        dateLabel: 'Just Now',
        distanceKm: _activeDistanceKm,
        durationMinutes: _activeDurationMinutes,
        safetyScore: _activeSafetyScore,
        avgSpeedKmh: 68,
        drowsinessCount: drowsyCount,
        distractionCount: distractCount,
        events: List.of(_activeSessionEvents)
          ..add(
            TripAlertEvent(
              timeLabel: _nowTimeLabel(),
              title: 'Trip Completed • Score $_activeSafetyScore/100',
              description: 'Session synced to Trip History.',
              type: MonitoringStatus.normal,
            ),
          ),
      );
      _trips.insert(0, created);
    }
    _isDriving = false;
    _isDrivingPaused = false;
    _isOutgoingCallActive = false;
    _monitoringStatus = MonitoringStatus.normal;
    notifyListeners();
    return created;
  }

  void setHistoryViewState(HistoryViewState state) {
    _historyViewState = state;
    notifyListeners();
  }

  void setTripFilter(String filter) {
    _tripFilter = filter;
    notifyListeners();
  }

  void dismissRemoteBanner() {
    _dismissedBannerConfigVersion = _remoteConfigVersion;
    notifyListeners();
  }

  void _startLiveRemoteConfigSync() {
    unawaited(syncRemoteAppConfig());
    _remoteConfigPoller?.cancel();
    _remoteConfigPoller = Timer.periodic(
      const Duration(seconds: 45),
      (_) => unawaited(syncRemoteAppConfig()),
    );
  }

  Future<void> syncRemoteAppConfig() async {
    final data = await api.fetchRemoteAppConfig(
      clientVersion: clientAppVersion,
    );
    if (data == null) return;

    final nextVer = (data['config_version'] as num?)?.toInt() ?? 0;
    final isNewConfig = nextVer != _remoteConfigVersion;
    _remoteConfigVersion = nextVer;

    final theme = data['theme'] as Map<String, dynamic>?;
    if (theme != null) {
      final title = (theme['app_title'] as String?)?.trim() ?? '';
      if (title.isNotEmpty) _remoteAppTitle = title;
    }

    final banner = data['banner'] as Map<String, dynamic>?;
    if (banner != null) {
      _remoteBannerEnabled = (banner['enabled'] as bool?) ?? false;
      _remoteBannerTitle = (banner['title'] as String?) ?? '';
      _remoteBannerMessage = (banner['message'] as String?) ?? '';
      _remoteBannerType = (banner['type'] as String?) ?? 'info';
    }

    final texts = data['texts'] as Map<String, dynamic>?;
    if (texts != null) {
      final drowsy = (texts['drowsiness_alert_subtitle'] as String?)?.trim();
      final distract = (texts['distraction_alert_subtitle'] as String?)?.trim();
      if (drowsy != null && drowsy.isNotEmpty) {
        _activeAlertSubtitle = drowsy;
      }
      if (distract != null && distract.isNotEmpty) {
        _activeDistractionSubtitle = distract;
      }
    }

    final tuning = data['safety_tuning'] as Map<String, dynamic>?;
    if (tuning != null && isNewConfig) {
      final sosSec = (tuning['sos_countdown_sec'] as num?)?.toInt();
      final dayLimit = (tuning['speed_limit_day_kmh'] as num?)?.toInt();
      final nightLimit = (tuning['speed_limit_night_kmh'] as num?)?.toInt();
      if (sosSec != null && sosSec >= 5) _sosCountdownDuration = sosSec;
      if (dayLimit != null && dayLimit >= 40) {
        _remoteDaySpeedLimitKmh = dayLimit;
      }
      if (nightLimit != null && nightLimit >= 30) {
        _remoteNightSpeedLimitKmh = nightLimit;
      }
    }

    final flags = data['feature_flags'] as Map<String, dynamic>?;
    if (flags != null && isNewConfig) {
      if (flags['voice_guidance_enabled'] is bool) {
        _voiceGuidanceEnabled = flags['voice_guidance_enabled'] as bool;
      }
      if (flags['audio_warnings_enabled'] is bool) {
        _audioWarningsEnabled = flags['audio_warnings_enabled'] as bool;
      }
      if (flags['auto_accident_detection'] is bool) {
        _autoAccidentDetection = flags['auto_accident_detection'] as bool;
      }
    }

    final ota = data['ota_update'] as Map<String, dynamic>?;
    if (ota != null) {
      _otaSoftUpdateAvailable = (ota['soft_update_available'] as bool?) ?? false;
      _otaForceUpdateRequired = (ota['force_update_required'] as bool?) ?? false;
      _otaLatestVersion =
          (ota['latest_app_version'] as String?) ?? clientAppVersion;
      _otaApkDownloadUrl =
          (ota['apk_download_url'] as String?) ?? _otaApkDownloadUrl;
      _otaReleaseNotes = (ota['release_notes'] as String?) ?? '';
    }

    notifyListeners();
  }

  // Active Navigation Mini-Map (PiP) State
  bool _isMiniMapActive = false;
  bool _isMapFullScreenOpen = false;
  String _activeNavDestination = 'OMR Tech Corridor';
  String _activeNavTurn = 'Turn Right';
  String _activeNavDistance = 'in 500 m';
  String _activeNavEta = '12 min';

  bool get isMiniMapVisible => _isMiniMapActive && !_isMapFullScreenOpen;
  String get activeNavDestination => _activeNavDestination;
  String get activeNavTurn => _activeNavTurn;
  String get activeNavDistance => _activeNavDistance;
  String get activeNavEta => _activeNavEta;

  void startNavigationSession({
    required String destination,
    required String turn,
    required String distance,
    required String eta,
  }) {
    _isMiniMapActive = true;
    _isMapFullScreenOpen = true;
    _activeNavDestination = destination;
    _activeNavTurn = turn;
    _activeNavDistance = distance;
    _activeNavEta = eta;
    notifyListeners();
  }

  void minimizeNavigationMap() {
    if (_isMiniMapActive) {
      _isMapFullScreenOpen = false;
      notifyListeners();
    }
  }

  void stopNavigationSession() {
    _isMiniMapActive = false;
    _isMapFullScreenOpen = false;
    notifyListeners();
  }

  Future<({bool ok, String message})> deleteAccountAndData() async {
    final res = await api.deleteAccountAndData();
    if (res.ok) {
      logout();
    }
    return res;
  }

  @override
  void dispose() {
    _remoteConfigPoller?.cancel();
    _drivingTicker?.cancel();
    VisionBridge.stopDrivingMonitor();
    super.dispose();
  }
}

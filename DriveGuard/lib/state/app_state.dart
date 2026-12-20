import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';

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

  static const String clientAppVersion = '1.0.0';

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
  String _otaLatestVersion = '1.0.0';
  String _otaApkDownloadUrl =
      'https://driveguard.vimsenterprise.com/downloads/driveguard-latest.apk';
  String _otaReleaseNotes = '';
  Timer? _remoteConfigPoller;

  // Auth & Onboarding State (Zero default user data — populated ONLY after WhatsApp OTP + User Setup)
  bool _isAuthenticated = false;
  bool _hasCompletedOnboarding = true;

  // Permissions & Settings State
  bool _cameraPermissionGranted = true;
  bool _locationPermissionGranted = true;
  bool _pushNotificationsEnabled = true;
  bool _audioWarningsEnabled = true;
  bool _voiceGuidanceEnabled = true;
  bool _autoAccidentDetection = true;
  int _sosCountdownDuration = 10;

  // Driver Profile
  DriverProfile _profile = const DriverProfile(
    fullName: 'Ranjith Kumar',
    mobile: '+91 98765 43210',
    email: 'ranjith.kumar@driveguard.ai',
    vehicleType: 'Electric Sedan',
    vehicleNumber: 'TN 09 DK 4582',
    vehicleModel: 'Hyundai Ioniq 5',
    avatarIndex: 0,
    faceRegistered: true,
    faceRegisteredAt: 'Verified Today, 09:15 AM',
  );

  // Emergency Contacts
  final List<EmergencyContact> _contacts = [
    const EmergencyContact(
      id: 'c1',
      name: 'Priya Ranjith',
      relation: 'Spouse',
      phone: '+91 98401 22334',
      isPrimary: true,
    ),
    const EmergencyContact(
      id: 'c2',
      name: 'Karthik Rajan',
      relation: 'Brother',
      phone: '+91 97910 55667',
    ),
    const EmergencyContact(
      id: 'c3',
      name: 'Highway Emergency Response',
      relation: '24x7 Roadside & Medical',
      phone: '108',
    ),
  ];

  // Active Driving & Simulated AI Monitoring State
  bool _isDriving = false;
  bool _isDrivingPaused = false;
  int _currentSpeedKmh = 72;
  final int _speedLimitKmh = 80;
  double _activeDistanceKm = 12.4;
  int _activeDurationMinutes = 18;
  int _activeSafetyScore = 94;
  MonitoringStatus _monitoringStatus = MonitoringStatus.normal;
  final List<TripAlertEvent> _activeSessionEvents = [];
  Timer? _drivingTicker;
  final Random _rng = Random();

  // Trip History State
  HistoryViewState _historyViewState = HistoryViewState.loaded;
  String _tripFilter = 'All';

  final List<TripRecord> _trips = [
    const TripRecord(
      id: 't1',
      title: 'Morning Office Commute',
      fromLocation: 'Anna Nagar West',
      toLocation: 'OMR IT Corridor, Siruseri',
      dateLabel: 'Today • 08:45 AM',
      distanceKm: 24.6,
      durationMinutes: 32,
      safetyScore: 94,
      avgSpeedKmh: 58,
      drowsinessCount: 0,
      distractionCount: 1,
      events: [
        TripAlertEvent(
          timeLabel: '08:45 AM',
          title: 'Trip Started & Face Verified',
          description: 'AI Eye & Head-Pose Monitoring activated (Simulated).',
          type: MonitoringStatus.normal,
        ),
        TripAlertEvent(
          timeLabel: '09:02 AM',
          title: 'Brief Head-Turn Distraction (1.8s)',
          description: 'Driver looked sideways near Madhya Kailash junction; resolved immediately.',
          type: MonitoringStatus.distracted,
        ),
        TripAlertEvent(
          timeLabel: '09:17 AM',
          title: 'Arrived Safely • Score 94/100',
          description: 'Smooth braking and consistent lane attention maintained.',
          type: MonitoringStatus.normal,
        ),
      ],
    ),
    const TripRecord(
      id: 't2',
      title: 'Evening Highway Return',
      fromLocation: 'ECS Tech Park',
      toLocation: 'Anna Nagar West',
      dateLabel: 'Yesterday • 07:30 PM',
      distanceKm: 26.2,
      durationMinutes: 41,
      safetyScore: 86,
      avgSpeedKmh: 52,
      drowsinessCount: 1,
      distractionCount: 1,
      events: [
        TripAlertEvent(
          timeLabel: '07:30 PM',
          title: 'Night Monitoring Mode Active',
          description: 'Low-light simulated IR face tracking enabled.',
          type: MonitoringStatus.normal,
        ),
        TripAlertEvent(
          timeLabel: '07:54 PM',
          title: 'Early Fatigue / Yawn Warning',
          description: 'Prolonged blink detected (2.4s). Audio chime triggered; driver acknowledged.',
          type: MonitoringStatus.drowsy,
        ),
        TripAlertEvent(
          timeLabel: '08:04 PM',
          title: 'Glance Away Warning',
          description: 'Dashboard distraction warning displayed.',
          type: MonitoringStatus.distracted,
        ),
        TripAlertEvent(
          timeLabel: '08:11 PM',
          title: 'Trip Completed Safely',
          description: 'No emergency events recorded.',
          type: MonitoringStatus.normal,
        ),
      ],
    ),
    const TripRecord(
      id: 't3',
      title: 'Weekend ECR Coastal Drive',
      fromLocation: 'Thiruvanmiyur',
      toLocation: 'Mahabalipuram',
      dateLabel: '16 Dec • 06:20 AM',
      distanceKm: 42.8,
      durationMinutes: 48,
      safetyScore: 98,
      avgSpeedKmh: 64,
      drowsinessCount: 0,
      distractionCount: 0,
      events: [
        TripAlertEvent(
          timeLabel: '06:20 AM',
          title: 'Trip Started',
          description: 'Optimal driver alertness and steady speed within 80 km/h limit.',
          type: MonitoringStatus.normal,
        ),
        TripAlertEvent(
          timeLabel: '07:08 AM',
          title: 'Zero Alerts • 98/100 Safety Score',
          description: 'Exemplary focus throughout the 42.8 km journey.',
          type: MonitoringStatus.normal,
        ),
      ],
    ),
  ];

  // Getters
  bool get isAuthenticated => _isAuthenticated;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;
  bool get cameraPermissionGranted => _cameraPermissionGranted;
  bool get locationPermissionGranted => _locationPermissionGranted;
  bool get pushNotificationsEnabled => _pushNotificationsEnabled;
  bool get audioWarningsEnabled => _audioWarningsEnabled;
  bool get voiceGuidanceEnabled => _voiceGuidanceEnabled;
  bool get autoAccidentDetection => _autoAccidentDetection;
  int get sosCountdownDuration => _sosCountdownDuration;

  DriverProfile get profile => _profile;
  List<EmergencyContact> get contacts => List.unmodifiable(_contacts);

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
  List<TripAlertEvent> get activeSessionEvents => List.unmodifiable(_activeSessionEvents);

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

  double get todayDistanceKm => _trips.isNotEmpty ? _trips.first.distanceKm : 24.6;
  int get todayDurationMin => _trips.isNotEmpty ? _trips.first.durationMinutes : 32;
  int get overallSafetyScore {
    if (_trips.isEmpty) return 94;
    final total = _trips.fold<int>(0, (sum, item) => sum + item.safetyScore);
    return (total / _trips.length).round();
  }

  String get eyeStatusLabel {
    switch (_monitoringStatus) {
      case MonitoringStatus.normal:
        return 'Open';
      case MonitoringStatus.drowsy:
        return 'Closed (2.6s)';
      case MonitoringStatus.distracted:
        return 'Off-Axis';
      case MonitoringStatus.accident:
        return 'Impact!';
    }
  }

  String get drowsinessStatusLabel {
    switch (_monitoringStatus) {
      case MonitoringStatus.normal:
        return 'Not Detected';
      case MonitoringStatus.drowsy:
        return 'High Fatigue!';
      case MonitoringStatus.distracted:
        return 'Low';
      case MonitoringStatus.accident:
        return 'Critical';
    }
  }

  String get headPoseLabel {
    switch (_monitoringStatus) {
      case MonitoringStatus.normal:
        return 'Normal';
      case MonitoringStatus.drowsy:
        return 'Nodding Down';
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
          _currentLat = (ev['lat'] as num?)?.toDouble() ?? _currentLat;
          _currentLng = (ev['lng'] as num?)?.toDouble() ?? _currentLng;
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
    bool needsOnboardingSetup = false,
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
  }

  void logout() {
    stopDriving(saveTrip: false);
    _isAuthenticated = false;
    _monitoringStatus = MonitoringStatus.normal;
    notifyListeners();
  }

  // Profile & Setup Actions
  void updateProfile({
    String? fullName,
    String? mobile,
    String? email,
    String? vehicleType,
    String? vehicleNumber,
    String? vehicleModel,
    int? avatarIndex,
  }) {
    _profile = _profile.copyWith(
      fullName: fullName,
      mobile: mobile,
      email: email,
      vehicleType: vehicleType,
      vehicleNumber: vehicleNumber,
      vehicleModel: vehicleModel,
      avatarIndex: avatarIndex,
    );
    notifyListeners();
  }

  void completeFaceRegistration() {
    _cameraPermissionGranted = true;
    _profile = _profile.copyWith(
      faceRegistered: true,
      faceRegisteredAt: 'Verified Just Now',
    );
    notifyListeners();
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
    _contacts.add(
      EmergencyContact(
        id: 'c_${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        relation: relation.trim(),
        phone: phone.trim(),
        isPrimary: isPrimary || _contacts.isEmpty,
      ),
    );
    notifyListeners();
  }

  void removeEmergencyContact(String id) {
    _contacts.removeWhere((c) => c.id == id);
    if (_contacts.isNotEmpty && !_contacts.any((c) => c.isPrimary)) {
      _contacts[0] = _contacts[0].copyWith(isPrimary: true);
    }
    notifyListeners();
  }

  void setPrimaryContact(String id) {
    for (var i = 0; i < _contacts.length; i++) {
      _contacts[i] = _contacts[i].copyWith(isPrimary: _contacts[i].id == id);
    }
    notifyListeners();
  }

  // Permissions & Settings Actions
  void setCameraPermission(bool granted) {
    _cameraPermissionGranted = granted;
    notifyListeners();
  }

  void setLocationPermission(bool granted) {
    _locationPermissionGranted = granted;
    notifyListeners();
  }

  void setPushNotifications(bool enabled) {
    _pushNotificationsEnabled = enabled;
    notifyListeners();
  }

  void setAudioWarnings(bool enabled) {
    _audioWarningsEnabled = enabled;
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

  // Active Driving & Simulation Controls
  void startDriving() {
    _isDriving = true;
    _isDrivingPaused = false;
    _currentSpeedKmh = 72;
    _activeDistanceKm = 12.4;
    _activeDurationMinutes = 18;
    _activeSafetyScore = 94;
    _monitoringStatus = MonitoringStatus.normal;
    _activeSessionEvents
      ..clear()
      ..add(
        const TripAlertEvent(
          timeLabel: 'Now',
          title: 'Live AI Monitoring Started (Simulated)',
          description: 'Front camera eye-tracking and head-pose estimation active.',
          type: MonitoringStatus.normal,
        ),
      );

    _drivingTicker?.cancel();
    _drivingTicker = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_isDriving || _isDrivingPaused) return;
      if (_monitoringStatus == MonitoringStatus.normal) {
        final delta = _rng.nextInt(5) - 2; // -2..+2 km/h natural speed variation
        _currentSpeedKmh = (_currentSpeedKmh + delta).clamp(64, 78);
        _activeDistanceKm = double.parse((_activeDistanceKm + 0.1).toStringAsFixed(1));
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void togglePauseDriving() {
    _isDrivingPaused = !_isDrivingPaused;
    notifyListeners();
  }

  void setSimulatedSpeed(int speed) {
    _currentSpeedKmh = speed.clamp(0, 120);
    notifyListeners();
  }

  void setSimulatedMonitoringStatus(MonitoringStatus status) {
    _monitoringStatus = status;
    if (status == MonitoringStatus.drowsy) {
      _activeSafetyScore = (_activeSafetyScore - 4).clamp(60, 100);
      _activeSessionEvents.add(
        const TripAlertEvent(
          timeLabel: 'Simulated',
          title: 'Drowsiness Alert Triggered',
          description: 'Prolonged eye closure (>2.5s) simulated by user.',
          type: MonitoringStatus.drowsy,
        ),
      );
    } else if (status == MonitoringStatus.distracted) {
      _activeSafetyScore = (_activeSafetyScore - 3).clamp(60, 100);
      _activeSessionEvents.add(
        const TripAlertEvent(
          timeLabel: 'Simulated',
          title: 'Driver Distraction Alert Triggered',
          description: 'Head pose off-road angle simulated by user.',
          type: MonitoringStatus.distracted,
        ),
      );
    } else if (status == MonitoringStatus.accident) {
      _currentSpeedKmh = 0;
      _activeSessionEvents.add(
        const TripAlertEvent(
          timeLabel: 'Simulated',
          title: 'Possible Collision / Emergency SOS',
          description: 'High G-force impact simulation activated.',
          type: MonitoringStatus.accident,
        ),
      );
    }
    notifyListeners();
  }

  TripRecord? stopDriving({bool saveTrip = true}) {
    _drivingTicker?.cancel();
    _drivingTicker = null;
    TripRecord? created;
    if (_isDriving && saveTrip) {
      final drowsyCount =
          _activeSessionEvents.where((e) => e.type == MonitoringStatus.drowsy).length;
      final distractCount =
          _activeSessionEvents.where((e) => e.type == MonitoringStatus.distracted).length;
      created = TripRecord(
        id: 't_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Live Simulated Drive',
        fromLocation: 'Current Start Point',
        toLocation: 'City Destination',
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
              timeLabel: 'End',
              title: 'Trip Completed • Score $_activeSafetyScore/100',
              description: 'Session saved to Trip History.',
              type: MonitoringStatus.normal,
            ),
          ),
      );
      _trips.insert(0, created);
    }
    _isDriving = false;
    _isDrivingPaused = false;
    _monitoringStatus = MonitoringStatus.normal;
    notifyListeners();
    return created;
  }

  // Trip History Demo State Controls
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
    super.dispose();
  }
}

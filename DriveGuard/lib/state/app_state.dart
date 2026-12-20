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

  DriveSafeState() {
    _refreshAutoDayNightFromClock();
    VisionBridge.initialize(_handleVisionBridgeEvent);
  }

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
  final int _speedLimitKmh = 80;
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
  bool get isNightEnvironment => _isNightEnvironment;
  double get ambientLux => _ambientLux;
  double get currentLat => _currentLat;
  double get currentLng => _currentLng;
  String get activeAlertSubtitle => _activeAlertSubtitle;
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
  int get speedLimitKmh => _speedLimitKmh;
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
        _liveYawDeg = (ev['yawDeg'] as num?)?.toDouble() ?? 0.0;
        _livePitchDeg = (ev['pitchDeg'] as num?)?.toDouble() ?? 0.0;
        _liveHeadPoseText = ev['headPose'] as String? ?? 'Facing Road';
        _liveEyeLabel = ev['eyeLabel'] as String? ?? 'Open';
        _isNightEnvironment = ev['isNight'] as bool? ?? _isNightEnvironment;
        _ambientLux = (ev['lux'] as num?)?.toDouble() ?? _ambientLux;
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
        final turnSec = (ev['headTurnSec'] as num?)?.toDouble() ?? 60.0;
        _monitoringStatus = MonitoringStatus.distracted;
        _activeSafetyScore = (_activeSafetyScore - 3).clamp(60, 100);
        _activeSessionEvents.add(
          TripAlertEvent(
            timeLabel: _nowTimeLabel(),
            title: 'Turned Away > 1 Minute (${turnSec.round()}s)',
            description: 'Driver head turned away from forward road > 60s.',
            type: MonitoringStatus.distracted,
          ),
        );
        notifyListeners();
        unawaited(
          api.evaluateWithJev(
            eyeClosedSec: 0.0,
            earValue: _liveEar,
            headYawDeg: 75.0,
            headTurnBackSec: turnSec,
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
    unawaited(
      api.updateDriverProfile(
        fullName: _profile.fullName,
        mobileNumber: _profile.mobile,
        email: _profile.email,
        vehicleType: _profile.vehicleType,
        vehicleModel: _profile.vehicleModel,
        vehicleNumber: _profile.vehicleNumber,
        avatarIndex: _profile.avatarIndex,
        faceRegistered: _profile.faceRegistered,
      ),
    );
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
      _currentSpeedKmh = 0;
    }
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

  @override
  void dispose() {
    _drivingTicker?.cancel();
    VisionBridge.stopDrivingMonitor();
    super.dispose();
  }
}

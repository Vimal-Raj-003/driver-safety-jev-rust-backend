import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/rust_jev_api_service.dart';

class DriveSafeState extends ChangeNotifier {
  final RustJevApiService rustBackend = RustJevApiService();
  bool _isNightStrictMode = false;
  bool _isOfflineZeroSignal = false;
  double _headTurnBackSeconds = 0.0;
  String _lastJevVerdict = 'Deep-Focus Driver ROI Active';
  // Auth & Onboarding State
  bool _isAuthenticated = false;
  bool _hasCompletedOnboarding = true;

  // Permissions & Settings State
  bool _cameraPermissionGranted = true;
  bool _locationPermissionGranted = true;
  bool _sessionLocationConfirmed = false;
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
      name: 'National All-Tower Emergency',
      relation: 'All-Network GSM Emergency',
      phone: '112',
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
  bool get sessionLocationConfirmed => _sessionLocationConfirmed;
  bool get pushNotificationsEnabled => _pushNotificationsEnabled;
  bool get audioWarningsEnabled => _audioWarningsEnabled;
  bool get voiceGuidanceEnabled => _voiceGuidanceEnabled;
  bool get autoAccidentDetection => _autoAccidentDetection;
  int get sosCountdownDuration => _sosCountdownDuration;

  DriverProfile get profile => _profile;
  List<EmergencyContact> get contacts => List.unmodifiable(_contacts);
  EmergencyContact get primaryEmergencyContact => _contacts.firstWhere(
        (c) => c.isPrimary,
        orElse: () => _contacts.first,
      );

  bool get isDriving => _isDriving;
  bool get isDrivingPaused => _isDrivingPaused;
  int get currentSpeedKmh => _isDrivingPaused ? 0 : _currentSpeedKmh;
  bool get isNightStrictMode => _isNightStrictMode;
  bool get isOfflineZeroSignal => _isOfflineZeroSignal;
  double get headTurnBackSeconds => _headTurnBackSeconds;
  String get lastJevVerdict => _lastJevVerdict;
  int get speedLimitKmh => _isNightStrictMode ? 80 : 100;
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
        return 'Sudden Jolt';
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
    _syncAuthWithRustBackend();
    notifyListeners();
  }

  Future<void> _syncAuthWithRustBackend() async {
    final primary = _contacts.firstWhere(
      (c) => c.isPrimary,
      orElse: () => _contacts.first,
    );
    await rustBackend.registerDriverAndPrimaryContact(
      fullName: _profile.fullName,
      mobileNumber: _profile.mobile,
      vehicleNumber: _profile.vehicleNumber,
      primaryContactName: primary.name,
      primaryContactRelation: primary.relation,
      primaryContactPhone: primary.phone,
    );
  }

  /// Automatically predicts Morning / Afternoon / Evening / Night from phone clock (never manual!)
  String get autoPredictedPeriod {
    final hr = DateTime.now().hour;
    if (hr >= 6 && hr < 12) return 'Morning';
    if (hr >= 12 && hr < 17) return 'Afternoon';
    if (hr >= 17 && hr < 18) return 'Evening';
    if (hr >= 23 || hr < 5) return 'Late Night';
    return 'Night';
  }

  void refreshAutoDayNightFromPhoneClock() {
    final hr = DateTime.now().hour;
    _isNightStrictMode = (hr >= 18 || hr < 6);
    _sosCountdownDuration = 10;
  }

  Future<void> confirmSessionLocationOn() async {
    await rustBackend.promptOpenDeviceLocation();
    _sessionLocationConfirmed = true;
    _locationPermissionGranted = true;
    notifyListeners();
  }

  Future<void> executeZeroTouchFamilyAutoCallAndLocation() async {
    final primary = primaryEmergencyContact;
    final sosResp = await rustBackend.escalateUnresponsiveSleepToFamilySos(
      speedKmh: _currentSpeedKmh.toDouble(),
      forceOfflineQueue: _isOfflineZeroSignal,
    );
    final trackingUrl = sosResp?['live_tracking_url'] as String?;
    await rustBackend.triggerZeroTouchFamilyCallAndLocation(
      familyPhone: primary.phone,
      familyName: primary.name,
      driverName: _profile.fullName,
      driverPhone: _profile.mobile,
      vehicleNumber: _profile.vehicleNumber,
      trackingUrl: trackingUrl,
    );
  }

  Future<void> toggleZeroSignalMode() async {
    _isOfflineZeroSignal = !_isOfflineZeroSignal;
    if (!_isOfflineZeroSignal) {
      final synced = await rustBackend.flushOfflineBlackBoxQueue();
      if (synced > 0) {
        _lastJevVerdict = 'Signal restored! Auto-synced $synced Black-Box SOS event(s).';
      }
    }
    notifyListeners();
  }

  /// Evaluates backward/sideways head turn with Rust JEV:
  /// - <= 60s talking: suppresses false eye-closed sleep alarm!
  /// - > 60s (> 1 minute): triggers Turn-Forward ("முன்னாடி திரும்புங்க!") alert!
  Future<bool> evaluateBackwardHeadTurn(double secondsTurnedBack) async {
    _headTurnBackSeconds = secondsTurnedBack;
    final resp = await rustBackend.evaluateWithJev(
      eyeClosedSec: 10.0,
      earValue: 0.0,
      headYawDeg: 78.0,
      headTurnBackSec: secondsTurnedBack,
      eyesOccludedByHeadTurn: true,
      speedKmh: _currentSpeedKmh.toDouble(),
      ambientLightLux: _isNightStrictMode ? 4.5 : 130.0,
      localHour: _isNightStrictMode ? 23 : 10,
    );
    final decision =
        (resp?['verification'] as Map<String, dynamic>?)?['jev_decision'] as String? ??
            (secondsTurnedBack > 60.0
                ? 'TRIGGER_TURN_FORWARD_ALARM'
                : 'HEAD_TURNED_SUPPRESS_SLEEP_ALARM');

    if (decision == 'TRIGGER_TURN_FORWARD_ALARM') {
      _monitoringStatus = MonitoringStatus.distracted;
      _lastJevVerdict = 'முன்னாடி திரும்புங்க! Turned back > 1 min (${secondsTurnedBack.round()}s).';
      notifyListeners();
      return true;
    } else {
      _monitoringStatus = MonitoringStatus.normal;
      _lastJevVerdict =
          'Head turned ${secondsTurnedBack.round()}s (<= 60s) talking — False sleep alarm suppressed!';
      notifyListeners();
      return false;
    }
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
    _syncAuthWithRustBackend().then((_) {
      rustBackend.startTripAndLockDriverFocus(
        ambientLightLux: _isNightStrictMode ? 4.5 : 135.0,
        localHour: _isNightStrictMode ? 23 : 10,
      );
    });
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
      rustBackend.evaluateWithJev(
        eyeClosedSec: 2.6,
        earValue: 0.06,
        perclosPct: 84.0,
        headPitchDeg: -18.5,
        speedKmh: _currentSpeedKmh.toDouble(),
        ambientLightLux: _isNightStrictMode ? 4.5 : 130.0,
        localHour: _isNightStrictMode ? 23 : 10,
      );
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
    _sessionLocationConfirmed = false;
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

  @override
  void dispose() {
    _drivingTicker?.cancel();
    super.dispose();
  }
}

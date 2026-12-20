import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// 09 - Drowsiness Alert Screen (JEV 2s Beep + Countdown -> Awake Reset OR Auto-SOS Escalation!)
class DrowsinessAlertScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onDismissResume;
  final VoidCallback onFindRestStop;
  final VoidCallback? onAutoEscalateSos;

  const DrowsinessAlertScreen({
    super.key,
    required this.appState,
    required this.onDismissResume,
    required this.onFindRestStop,
    this.onAutoEscalateSos,
  });

  @override
  State<DrowsinessAlertScreen> createState() => _DrowsinessAlertScreenState();
}

class _DrowsinessAlertScreenState extends State<DrowsinessAlertScreen> {
  late int _secondsToSos;
  Timer? _jevTimer;

  DriveSafeState get appState => widget.appState;
  VoidCallback get onDismissResume => widget.onDismissResume;
  VoidCallback get onFindRestStop => widget.onFindRestStop;

  @override
  void initState() {
    super.initState();
    // Strict 10-second unresponsive timeout -> Zero-Touch Auto Family Call + Live Location
    _secondsToSos = 10;
    _jevTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsToSos <= 1) {
        t.cancel();
        widget.appState.executeZeroTouchFamilyAutoCallAndLocation();
        if (widget.onAutoEscalateSos != null) {
          widget.onAutoEscalateSos!();
        }
      } else {
        setState(() => _secondsToSos--);
      }
    });
  }

  @override
  void dispose() {
    _jevTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFD97706),
              Color(0xFFB45309),
              Color(0xFF451A03),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.volume_up_rounded, color: Colors.white, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            appState.audioWarningsEnabled
                                ? 'AUDIO ALARM ACTIVE'
                                : 'VISUAL WARNING ONLY',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'AUTO-CALL IN ${_secondsToSos}s',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white54, width: 2),
                  ),
                  child: const Icon(
                    Icons.bedtime_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Be Alert!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Eyes closed detected! Respond within 10 seconds — otherwise an automatic call & live location will go straight to ${appState.primaryEmergencyContact.name} (${appState.primaryEmergencyContact.phone}).',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFFEF3C7),
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                const DriverFaceMonitorCard(
                  status: MonitoringStatus.drowsy,
                  height: 205,
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.local_cafe_rounded, color: Color(0xFFFDE68A), size: 26),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Safety Guidance: Pull over at the next rest stop (1.4 km ahead) and take a 15-minute coffee break.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF92400E),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    ),
                    onPressed: () {
                      _jevTimer?.cancel();
                      appState.rustBackend.acknowledgeAwake(verifiedOpenEar: 0.36);
                      appState.setSimulatedMonitoringStatus(MonitoringStatus.normal);
                      onDismissResume();
                    },
                    icon: const Icon(Icons.check_circle_rounded),
                    label: const Text(
                      "I'm Awake — Resume Monitoring",
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54, width: 1.4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    onPressed: () {
                      appState.setSimulatedMonitoringStatus(MonitoringStatus.normal);
                      onFindRestStop();
                    },
                    icon: const Icon(Icons.navigation_rounded, size: 18),
                    label: const Text(
                      'Navigate to Nearest Rest Area',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 10 - Driver Distraction Alert Screen
class DistractionAlertScreen extends StatelessWidget {
  final DriveSafeState appState;
  final VoidCallback onDismissResume;

  const DistractionAlertScreen({
    super.key,
    required this.appState,
    required this.onDismissResume,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1E3A8A),
              Color(0xFF1E293B),
              Color(0xFF0F172A),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.distractionOrange.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.distractionOrange),
                      ),
                      child: const Text(
                        'HEAD POSE WARNING',
                        style: TextStyle(
                          color: Color(0xFFFED7AA),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Text(
                      'LIVE PROTECTION',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: AppColors.distractionOrange.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.distractionOrange, width: 2),
                  ),
                  child: const Icon(
                    Icons.remove_red_eye_outlined,
                    color: Color(0xFFFB923C),
                    size: 38,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'முன்னாடி திரும்புங்க!\nKeep Eyes on the Road!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'You have been looking away from the road for over 1 minute. Please face forward now!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                const DriverFaceMonitorCard(
                  status: MonitoringStatus.distracted,
                  height: 215,
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.phone_disabled_rounded, color: Color(0xFFFB923C), size: 24),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Avoid checking mobile screens while moving. Use voice navigation prompts instead.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                PrimaryGradientButton(
                  label: 'Eyes on Road — Dismiss Alert',
                  icon: Icons.visibility_rounded,
                  onPressed: () {
                    appState.setSimulatedMonitoringStatus(MonitoringStatus.normal);
                    onDismissResume();
                  },
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 11 - Accident Detected & Emergency SOS Screen (Exact match to Image 1 Screen #10!)
class AccidentSosScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onCancelSafe;
  final bool autoDispatchedFromUnresponsiveAlert;

  const AccidentSosScreen({
    super.key,
    required this.appState,
    required this.onCancelSafe,
    this.autoDispatchedFromUnresponsiveAlert = false,
  });

  @override
  State<AccidentSosScreen> createState() => _AccidentSosScreenState();
}

class _AccidentSosScreenState extends State<AccidentSosScreen> {
  late int _secondsLeft;
  late final int _totalSeconds;
  bool _alertDispatched = false;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _totalSeconds = 10;
    _secondsLeft = _totalSeconds;
    if (widget.autoDispatchedFromUnresponsiveAlert) {
      _secondsLeft = 0;
      _alertDispatched = true;
    } else {
      _startCountdown();
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _secondsLeft = 0;
          _alertDispatched = true;
        });
        widget.appState.executeZeroTouchFamilyAutoCallAndLocation();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _sendAlertImmediately() {
    _countdownTimer?.cancel();
    setState(() {
      _secondsLeft = 0;
      _alertDispatched = true;
    });
    widget.appState.executeZeroTouchFamilyAutoCallAndLocation();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _placeDirectCall(EmergencyContact c) {
    widget.appState.rustBackend.triggerZeroTouchFamilyCallAndLocation(
      familyPhone: c.phone,
      familyName: c.name,
      driverName: widget.appState.profile.fullName,
      driverPhone: widget.appState.profile.mobile,
      vehicleNumber: widget.appState.profile.vehicleNumber,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.navyDark,
        content: Text('Calling ${c.name} (${c.phone}) & sharing live location...'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final hasLocPerm = widget.appState.locationPermissionGranted;
        final contacts = widget.appState.contacts;

        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(gradient: AppColors.sosScreenGradient),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                child: !_alertDispatched
                    ? _buildCountdownView()
                    : _buildDispatchedSupportView(hasLocPerm, contacts),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Exact Image 1 Screen #10 layout: Warning Triangle, "Accident Detected!", 10 Seconds Ring, I'm Safe (Cancel), Send Alert Now
  Widget _buildCountdownView() {
    final progress = _totalSeconds > 0 ? _secondsLeft / _totalSeconds : 0.0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () {
                widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.normal);
                widget.onCancelSafe();
              },
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'AUTO-CALL & GPS READY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const Spacer(),
        // Glowing Warning Triangle Icon
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.12),
          ),
          child: const Icon(
            Icons.warning_amber_rounded,
            size: 62,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Accident Detected!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'A possible accident has been detected.\nSending emergency alert in',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFECACA),
            fontSize: 14,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 28),
        // Circular 10 Seconds Countdown Ring matching Image 1 Screen #10
        SizedBox(
          width: 132,
          height: 132,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 124,
                height: 124,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 7,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFF6B6B)),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$_secondsLeft',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'Seconds',
                    style: TextStyle(
                      color: Color(0xFFFECACA),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Spacer(),
        // White Pill Button: "I'm Safe (Cancel)"
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.navyDark,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            onPressed: () {
              _countdownTimer?.cancel();
              widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.normal);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Emergency SOS alert cancelled — Marked Safe.')),
              );
              widget.onCancelSafe();
            },
            child: const Text(
              "I'm Safe (Cancel)",
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Bright Red Pill Button: "Send Alert Now"
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF2D2D),
              foregroundColor: Colors.white,
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            onPressed: _sendAlertImmediately,
            child: const Text(
              'Send Alert Now',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  /// Post-dispatch SOS Location Sharing & Emergency Contact Calling State (PDF Section 2.7)
  Widget _buildDispatchedSupportView(
    bool hasLocPerm,
    List<EmergencyContact> contacts,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () {
                widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.normal);
                widget.onCancelSafe();
              },
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
            const Expanded(
              child: Text(
                'SOS Emergency Support',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white30),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.phone_forwarded_rounded, color: Color(0xFF4ADE80), size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Auto-Calling ${widget.appState.primaryEmergencyContact.name} (${widget.appState.primaryEmergencyContact.phone})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'From: ${widget.appState.profile.mobile} ➔ Default Family Contact',
                style: const TextStyle(
                  color: Color(0xFFA7F3D0),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (!hasLocPerm) ...[
                const Text(
                  'Location Permission Required: Grant GPS access to attach live coordinates to your SOS alert.',
                  style: TextStyle(color: Color(0xFFFDE68A), fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () => widget.appState.setLocationPermission(true),
                  icon: const Icon(Icons.my_location_rounded, size: 17),
                  label: const Text('Grant GPS Location Permission'),
                ),
              ] else ...[
                const Row(
                  children: [
                    Icon(Icons.location_on_rounded, color: Color(0xFFFCA5A5), size: 18),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Live GPS Location Sent Automatically: 13.0827° N, 80.2707° E',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Vehicle: ${widget.appState.profile.vehicleModel} (${widget.appState.profile.vehicleNumber})',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Emergency Contacts Notified (Tap to Call)',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView.separated(
            itemCount: contacts.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              final c = contacts[idx];
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.dangerRed.withValues(alpha: 0.12),
                      child: const Icon(Icons.phone_in_talk_rounded, color: AppColors.dangerRed),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: AppColors.navyDark,
                            ),
                          ),
                          Text(
                            '${c.relation} • ${c.phone} • Live Location Sent',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.safeGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: () => _placeDirectCall(c),
                      icon: const Icon(Icons.call_rounded, size: 16),
                      label: const Text('Call'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white70, width: 1.4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            onPressed: () {
              widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.normal);
              widget.onCancelSafe();
            },
            child: const Text(
              'End Call & Return to Driving',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

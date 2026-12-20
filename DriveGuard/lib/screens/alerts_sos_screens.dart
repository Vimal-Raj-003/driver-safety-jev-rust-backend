import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// 09 - Drowsiness & 2-Minute Medical Emergency Alert Screen
/// Auto-escalates to zero-touch Family Call + Live GPS SOS if driver doesn't wake up within countdown!
class DrowsinessAlertScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onDismissResume;
  final VoidCallback onFindRestStop;
  final VoidCallback? onAutoEscalateToSos;

  const DrowsinessAlertScreen({
    super.key,
    required this.appState,
    required this.onDismissResume,
    required this.onFindRestStop,
    this.onAutoEscalateToSos,
  });

  @override
  State<DrowsinessAlertScreen> createState() => _DrowsinessAlertScreenState();
}

class _DrowsinessAlertScreenState extends State<DrowsinessAlertScreen> {
  late int _secondsToAutoCall;
  Timer? _autoCallTimer;

  @override
  void initState() {
    super.initState();
    _secondsToAutoCall = widget.appState.sosCountdownDuration;
    _autoCallTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsToAutoCall <= 1) {
        timer.cancel();
        if (widget.onAutoEscalateToSos != null) {
          widget.onAutoEscalateToSos!();
        } else {
          widget.appState.dispatchEmergencySosAndFamilyCall(
            triggerType: widget.appState.isHeartAttack2MinAlert
                ? 'heart_attack_2min_open_eye_sos'
                : 'unresponsive_sleep_auto_sos',
          );
        }
      } else {
        setState(() => _secondsToAutoCall--);
      }
    });
  }

  @override
  void dispose() {
    _autoCallTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final s = widget.appState;
        final primary = s.primaryEmergencyContact;
        final isCardiac = s.isHeartAttack2MinAlert;

        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isCardiac
                    ? const [
                        Color(0xFFDC2626),
                        Color(0xFF991B1B),
                        Color(0xFF450A0A),
                      ]
                    : const [
                        Color(0xFFD97706),
                        Color(0xFFB45309),
                        Color(0xFF451A03),
                      ],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.volume_up_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                s.audioWarningsEnabled
                                    ? 'BE ALERT ALARM ACTIVE'
                                    : 'VISUAL WARNING ACTIVE',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'AUTO CALL IN ${_secondsToAutoCall}s',
                            style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white54, width: 2),
                      ),
                      child: Icon(
                        isCardiac
                            ? Icons.monitor_heart_rounded
                            : Icons.bedtime_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isCardiac
                          ? 'Medical Freeze Alert!'
                          : 'Drowsiness Detected!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      s.activeAlertSubtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFEF3C7),
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DriverFaceMonitorCard(
                      status: MonitoringStatus.drowsy,
                      height: 196,
                      useLiveCamera: true,
                      isNightMode: s.isNightEnvironment,
                      customPillText: isCardiac
                          ? '2m Open-Eye Freeze • Blink Now!'
                          : 'Open Eyes to Stop Alarm',
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.phone_forwarded_rounded,
                            color: Color(0xFFFDE68A),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Auto-calling ${primary.name} (${primary.phone}) with your live GPS location in $_secondsToAutoCall seconds if you do not open your eyes.',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.2,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF92400E),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        onPressed: () {
                          _autoCallTimer?.cancel();
                          s.acknowledgeDriverAwake();
                          widget.onDismissResume();
                        },
                        icon: const Icon(Icons.check_circle_rounded),
                        label: const Text(
                          "I'm Awake — Resume Monitoring",
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(
                            color: Colors.white54,
                            width: 1.4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        onPressed: () {
                          _autoCallTimer?.cancel();
                          s.acknowledgeDriverAwake();
                          widget.onFindRestStop();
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
      },
    );
  }
}

/// 10 - Driver Distraction Alert Screen (> 1 Minute Backward/Off-Road Head Turn)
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
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color:
                            AppColors.distractionOrange.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.distractionOrange),
                      ),
                      child: const Text(
                        'HEAD POSE WARNING (> 1 MIN)',
                        style: TextStyle(
                          color: Color(0xFFFED7AA),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Text(
                      'LIVE ROAD SHIELD',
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
                    border:
                        Border.all(color: AppColors.distractionOrange, width: 2),
                  ),
                  child: const Icon(
                    Icons.remove_red_eye_outlined,
                    color: Color(0xFFFB923C),
                    size: 38,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Look Forward at the Road!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your head remained turned away from the forward lane for over 1 minute. Face forward to continue safely.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                DriverFaceMonitorCard(
                  status: MonitoringStatus.distracted,
                  height: 215,
                  useLiveCamera: true,
                  isNightMode: appState.isNightEnvironment,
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
                      Icon(
                        Icons.directions_car_filled_rounded,
                        color: Color(0xFFFB923C),
                        size: 24,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Turn your head back toward the road — this warning automatically clears as soon as you face forward.',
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
                  label: 'Facing Road — Dismiss Alert',
                  icon: Icons.visibility_rounded,
                  onPressed: () {
                    appState.acknowledgeDriverAwake();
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

/// 11 - Emergency SOS & Automatic Family Call Screen
class AccidentSosScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onCancelSafe;
  final bool autoDispatchedFromSleep;

  const AccidentSosScreen({
    super.key,
    required this.appState,
    required this.onCancelSafe,
    this.autoDispatchedFromSleep = false,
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
    _totalSeconds = widget.appState.sosCountdownDuration;
    if (widget.autoDispatchedFromSleep) {
      _secondsLeft = 0;
      _alertDispatched = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.appState.dispatchEmergencySosAndFamilyCall(
          triggerType: widget.appState.isHeartAttack2MinAlert
              ? 'heart_attack_2min_open_eye_sos'
              : 'unresponsive_sleep_auto_sos',
          dialNativeSheet: true,
        );
      });
    } else {
      _secondsLeft = _totalSeconds;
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
        _dispatchNow();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _dispatchNow() {
    _countdownTimer?.cancel();
    setState(() {
      _secondsLeft = 0;
      _alertDispatched = true;
    });
    widget.appState.dispatchEmergencySosAndFamilyCall(
      triggerType: 'emergency_sos_countdown',
      dialNativeSheet: true,
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _dialContact(EmergencyContact c) {
    widget.appState.callContactDirectly(c);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.navyDark,
        content: Text('Calling ${c.name} (${c.phone}) with live GPS link...'),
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
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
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

  Widget _buildCountdownView() {
    final progress = _totalSeconds > 0 ? _secondsLeft / _totalSeconds : 0.0;
    final primary = widget.appState.primaryEmergencyContact;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () {
                _countdownTimer?.cancel();
                widget.appState.acknowledgeDriverAwake();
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
                'EMERGENCY SOS ACTIVE',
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
          'Emergency Detected!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Auto-calling ${primary.name} (${primary.relation}) &\nsharing live GPS location in',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFFECACA),
            fontSize: 14,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 28),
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
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFFFF6B6B),
                  ),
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
              widget.appState.acknowledgeDriverAwake();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Emergency SOS cancelled — Marked Safe.'),
                ),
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
            onPressed: _dispatchNow,
            child: const Text(
              'Call Family & Send Location Now',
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

  Widget _buildDispatchedSupportView(
    bool hasLocPerm,
    List<EmergencyContact> contacts,
  ) {
    final s = widget.appState;
    final primary = s.primaryEmergencyContact;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () {
                s.acknowledgeDriverAwake();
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
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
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
                  const Icon(
                    Icons.phone_in_talk_rounded,
                    color: Color(0xFF4ADE80),
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.isOutgoingCallActive
                          ? 'Calling ${primary.name} (${primary.phone})...'
                          : 'Emergency Alert & GPS Location Dispatched',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!hasLocPerm) ...[
                const Text(
                  'Location Permission Required: Grant GPS access to attach live coordinates.',
                  style: TextStyle(color: Color(0xFFFDE68A), fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () => s.setLocationPermission(true),
                  icon: const Icon(Icons.my_location_rounded, size: 17),
                  label: const Text('Enable GPS Location'),
                ),
              ] else ...[
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      color: Color(0xFFFCA5A5),
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Live GPS Shared: ${s.currentLat.toStringAsFixed(4)}° N, ${s.currentLng.toStringAsFixed(4)}° E',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: s.openLiveIncidentTrackingMap,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFDE68A),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                      ),
                      child: const Text(
                        'Open Map ↗',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Vehicle: ${s.profile.vehicleModel} (${s.profile.vehicleNumber}) • Opening eyes auto-cuts call',
                  style: const TextStyle(color: Colors.white70, fontSize: 11.8),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          AppColors.dangerRed.withValues(alpha: 0.12),
                      child: const Icon(
                        Icons.phone_in_talk_rounded,
                        color: AppColors.dangerRed,
                      ),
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
                            '${c.relation} • ${c.phone} • Live GPS Shared',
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
                      onPressed: () => _dialContact(c),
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
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.navyDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            onPressed: () {
              s.acknowledgeDriverAwake();
              widget.onCancelSafe();
            },
            icon: const Icon(Icons.call_end_rounded, color: AppColors.dangerRed),
            label: const Text(
              "I'm Awake — Cut Call & Resume Monitoring",
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

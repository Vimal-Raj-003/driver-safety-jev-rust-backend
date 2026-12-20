import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'navigation_safety_screens.dart';

/// 08 - Driving Mode (Combines Image 1 Screen #5 Speedometer 72 km/h & Screen #6 Driver Monitoring)
class DrivingModeScreen extends StatefulWidget {
  final DriveSafeState appState;
  final int initialTabIndex; // 0 = AI Eye Cam (Left), 1 = Driving HUD (Right)
  final VoidCallback onBack;
  final VoidCallback onOpenDrowsinessAlert;
  final VoidCallback onOpenDistractionAlert;
  final VoidCallback onOpenAccidentSos;
  final VoidCallback onOpenNavigation;
  final VoidCallback onOpenSettings;
  final ValueChanged<TripRecord> onEndTripWithSummary;

  const DrivingModeScreen({
    super.key,
    required this.appState,
    this.initialTabIndex = 0,
    required this.onBack,
    required this.onOpenDrowsinessAlert,
    required this.onOpenDistractionAlert,
    required this.onOpenAccidentSos,
    required this.onOpenNavigation,
    required this.onOpenSettings,
    required this.onEndTripWithSummary,
  });

  @override
  State<DrivingModeScreen> createState() => _DrivingModeScreenState();
}

class _DrivingModeScreenState extends State<DrivingModeScreen>
    with SingleTickerProviderStateMixin {
  late int _viewIndex;
  late final AnimationController _roadTicker;
  final ValueNotifier<double> _roadPhase = ValueNotifier<double>(0.0);
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _viewIndex = widget.initialTabIndex;
    _roadTicker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..addListener(_onRoadTick);
    _roadTicker.repeat();

    if (!widget.appState.isDriving) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.appState.startDriving();
      });
    }
  }

  void _onRoadTick() {
    final now = _roadTicker.lastElapsedDuration ?? Duration.zero;
    final dt = (now - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = now;
    if (dt <= 0 || dt > 0.25) return;

    final s = widget.appState;
    if (_viewIndex == 0 && !s.isDrivingPaused && s.currentSpeedKmh > 0) {
      // Scale road & tree scroll speed directly with km/h
      final speedFactor = s.currentSpeedKmh / 65.0;
      _roadPhase.value = (_roadPhase.value + dt * 0.85 * speedFactor) % 1.0;
    }
  }

  @override
  void dispose() {
    _roadTicker.removeListener(_onRoadTick);
    _roadTicker.dispose();
    _roadPhase.dispose();
    super.dispose();
  }

  Color _statusColor(MonitoringStatus s) {
    switch (s) {
      case MonitoringStatus.normal:
        return AppColors.safeGreen;
      case MonitoringStatus.drowsy:
        return AppColors.warningAmber;
      case MonitoringStatus.distracted:
        return AppColors.distractionOrange;
      case MonitoringStatus.accident:
        return AppColors.dangerRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final s = widget.appState;
        return Scaffold(
          body: _viewIndex == 0
              ? _buildMonitoringView(s)
              : NavigationRouteScreen(
                  appState: s,
                  onBack: widget.onBack,
                  onOpenSettings: widget.onOpenSettings,
                  topSwitcher: _buildModeSegmentedToggle(),
                ),
        );
      },
    );
  }

  /// Image 1 Screen #5: 72 km/h Speedometer + 80 Speed Limit + Highway Car View + Bottom Metrics
  Widget _buildSpeedometerView(DriveSafeState s) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Full-bleed realistic 3D highway & white sedan with subtle speed motion
        ValueListenableBuilder<double>(
          valueListenable: _roadPhase,
          builder: (context, phase, child) {
            final bounce = (!s.isDrivingPaused && s.currentSpeedKmh > 0)
                ? math.sin(phase * math.pi * 14) *
                    (0.6 + (s.currentSpeedKmh / 110.0) * 1.1)
                : 0.0;
            return Stack(
              fit: StackFit.expand,
              children: [
                Transform.translate(
                  offset: Offset(0, bounce),
                  child: child,
                ),
                CustomPaint(
                  painter: _SpeedMotionOverlayPainter(
                    phase: phase,
                    speedKmh: s.currentSpeedKmh,
                    isPaused: s.isDrivingPaused,
                  ),
                ),
              ],
            );
          },
          child: Image.asset(
            'assets/images/highway_car_rear.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            errorBuilder: (_, _, _) => Container(
              decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
            ),
          ),
        ),
        // Soft sky fade on top so speedometer text pops crisply
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.44, 0.76, 1.0],
              colors: [
                const Color(0xFFE9F4FF).withValues(alpha: 0.90),
                const Color(0xFFE9F4FF).withValues(alpha: 0.45),
                Colors.black.withValues(alpha: 0.10),
                Colors.black.withValues(alpha: 0.55),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
            child: Column(
              children: [
                // Top Bar matching Driver Monitoring exact Y-position
                Row(
                  children: [
                    _CircleIconBtn(
                      icon: Icons.arrow_back_rounded,
                      onTap: widget.onBack,
                    ),
                    const Expanded(
                      child: Text(
                        'Driving HUD',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                    ),
                    _CircleIconBtn(
                      icon: Icons.sos_rounded,
                      iconColor: AppColors.dangerRed,
                      onTap: () {
                        s.setSimulatedMonitoringStatus(MonitoringStatus.accident);
                        widget.onOpenAccidentSos();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildModeSegmentedToggle(),
                const SizedBox(height: 16),
                // Circular 72 km/h Speedometer Gauge (comfortably centered in sky)
                SpeedometerArcGauge(
                  speedKmh: s.currentSpeedKmh,
                  speedLimit: s.speedLimitKmh,
                ),
                // Speed Demo Slider pill
                Container(
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.86),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Speed',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navyMuted,
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                          ),
                          child: Slider(
                            value: s.currentSpeedKmh.toDouble(),
                            min: 0,
                            max: 110,
                            onChanged: (val) => s.setSimulatedSpeed(val.round()),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: widget.onOpenNavigation,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.navigation_rounded,
                                  size: 14, color: AppColors.primaryBlue),
                              SizedBox(width: 3),
                              Text(
                                'Map',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Quick AI Alert Simulation Triggers Strip
                _buildDemoAlertTriggersBar(s),
                const SizedBox(height: 10),
                // Frosted Glass Bottom Metrics Card (12.4 Distance | 18 min Duration | 82%/94% Safety)
                GlassCard(
                  color: Colors.white.withValues(alpha: 0.88),
                  padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _HudStatColumn(
                        icon: Icons.place_rounded,
                        value: '${s.activeDistanceKm}',
                        label: 'Distance (km)',
                      ),
                      Container(width: 1, height: 32, color: AppColors.borderBlueGrey),
                      _HudStatColumn(
                        icon: Icons.schedule_rounded,
                        value: '${s.activeDurationMinutes} min',
                        label: 'Duration',
                      ),
                      Container(width: 1, height: 32, color: AppColors.borderBlueGrey),
                      _HudStatColumn(
                        icon: Icons.shield_outlined,
                        value: '${s.activeSafetyScore}%',
                        label: 'Safety',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Bottom Pause & End Trip Controls matching Image 1 Screen #5
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: s.togglePauseDriving,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: AppColors.softCardShadow,
                        ),
                        child: Icon(
                          s.isDrivingPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                          color: AppColors.navyDark,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navyDark,
                        minimumSize: const Size(140, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      onPressed: () {
                        final saved = s.stopDriving(saveTrip: true);
                        if (saved != null) {
                          widget.onEndTripWithSummary(saved);
                        } else {
                          widget.onBack();
                        }
                      },
                      icon: const Icon(Icons.stop_circle_outlined, size: 19),
                      label: const Text(
                        'End & Summary',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Image 1 Screen #6: Driver Monitoring (Camera Preview + Eyes Open + 3 Metric Tiles + ECG Wave)
  Widget _buildMonitoringView(DriveSafeState s) {
    final accent = _statusColor(s.monitoringStatus);

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
          child: Column(
            children: [
              // Header matching Image 1 Screen #6: <- Driver Monitoring [Gear]
              Row(
                children: [
                  _CircleIconBtn(
                    icon: Icons.arrow_back_rounded,
                    onTap: widget.onBack,
                  ),
                  const Expanded(
                    child: Text(
                      'Driver Monitoring',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                  ),
                  _CircleIconBtn(
                    icon: Icons.settings_rounded,
                    onTap: widget.onOpenSettings,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildModeSegmentedToggle(),
              const SizedBox(height: 18),

              if (!s.cameraPermissionGranted)
                Expanded(
                  child: Center(
                    child: GlassCard(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_rounded,
                            size: 46,
                            color: AppColors.warningAmber,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Camera Permission Disabled',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Enable front-camera access to resume real-time eye closure and distraction monitoring.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 16),
                          PrimaryGradientButton(
                            label: 'Enable Front Camera',
                            icon: Icons.videocam_rounded,
                            onPressed: () => s.setCameraPermission(true),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        // Main Live Driver Camera Card + Eye Alertness Badge
                        DriverFaceMonitorCard(
                          status: s.monitoringStatus,
                          height: 262,
                          showStatusPill: true,
                          useLiveCamera: true,
                          isNightMode: s.isNightEnvironment,
                          customPillText: s.cameraStatusPillText,
                        ),
                        const SizedBox(height: 20),

                        // 3 Status Cards matching Image 1 Screen #6: Eye Status | Drowsiness | Head Pose
                        GlassCard(
                          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _MonitorMetricItem(
                                icon: Icons.visibility_outlined,
                                title: 'Eye Status',
                                value: s.eyeStatusLabel,
                                valueColor: s.monitoringStatus == MonitoringStatus.drowsy
                                    ? AppColors.warningAmber
                                    : AppColors.safeGreen,
                              ),
                              _MonitorMetricItem(
                                icon: Icons.coffee_rounded,
                                title: 'Drowsiness',
                                value: s.drowsinessStatusLabel,
                                valueColor: s.monitoringStatus == MonitoringStatus.drowsy
                                    ? AppColors.dangerRed
                                    : AppColors.navyMuted,
                              ),
                              _MonitorMetricItem(
                                icon: Icons.accessibility_new_rounded,
                                title: 'Head Pose',
                                value: s.headPoseLabel,
                                valueColor: s.monitoringStatus == MonitoringStatus.distracted
                                    ? AppColors.distractionOrange
                                    : AppColors.navyMuted,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Live ECG Biometric Pulse Waveform matching Image 1 Screen #6
                        GlassCard(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Eye & Gravity Kinematics',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    'EAR: ${s.liveEar.toStringAsFixed(2)} • ${s.liveGForce.toStringAsFixed(2)}G • ${s.isNightEnvironment ? "Night" : "Day"}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: accent,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              EcgWaveformBar(color: accent, height: 48),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Interactive Demo Simulation Bar
                        _buildDemoAlertTriggersBar(s),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeSegmentedToggle() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.softCardShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _viewIndex = 0),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: _viewIndex == 0 ? AppColors.primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'AI Eye Cam',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _viewIndex == 0 ? Colors.white : AppColors.navyMuted,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _viewIndex = 1),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: _viewIndex == 1 ? AppColors.primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'Driving HUD',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _viewIndex == 1 ? Colors.white : AppColors.navyMuted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDemoAlertTriggersBar(DriveSafeState s) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppColors.softCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              'QUICK SAFETY ALERT TRIGGERS:',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Row(
            children: [
              _SimChip(
                label: 'Normal',
                color: AppColors.safeGreen,
                isActive: s.monitoringStatus == MonitoringStatus.normal,
                onTap: () => s.setSimulatedMonitoringStatus(MonitoringStatus.normal),
              ),
              const SizedBox(width: 6),
              _SimChip(
                label: 'Drowsy',
                color: AppColors.warningAmber,
                isActive: s.monitoringStatus == MonitoringStatus.drowsy,
                onTap: () {
                  s.setSimulatedMonitoringStatus(MonitoringStatus.drowsy);
                  widget.onOpenDrowsinessAlert();
                },
              ),
              const SizedBox(width: 6),
              _SimChip(
                label: 'Distracted',
                color: AppColors.distractionOrange,
                isActive: s.monitoringStatus == MonitoringStatus.distracted,
                onTap: () {
                  s.setSimulatedMonitoringStatus(MonitoringStatus.distracted);
                  widget.onOpenDistractionAlert();
                },
              ),
              const SizedBox(width: 6),
              _SimChip(
                label: 'SOS Crash',
                color: AppColors.dangerRed,
                isActive: s.monitoringStatus == MonitoringStatus.accident,
                onTap: () {
                  s.setSimulatedMonitoringStatus(MonitoringStatus.accident);
                  widget.onOpenAccidentSos();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleIconBtn extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _CircleIconBtn({
    required this.icon,
    this.iconColor = AppColors.navyDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          boxShadow: AppColors.softCardShadow,
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
    );
  }
}

class _HudStatColumn extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _HudStatColumn({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primaryBlue),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.navyDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MonitorMetricItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color valueColor;

  const _MonitorMetricItem({
    required this.icon,
    required this.title,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.navyDark, size: 24),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: AppColors.navyDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _SimChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  const _SimChip({
    required this.label,
    required this.color,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: isActive ? color : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isActive ? Colors.white : color,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeedMotionOverlayPainter extends CustomPainter {
  final double phase;
  final int speedKmh;
  final bool isPaused;

  const _SpeedMotionOverlayPainter({
    required this.phase,
    required this.speedKmh,
    required this.isPaused,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (isPaused || speedKmh < 20) return;

    final w = size.width;
    final h = size.height;
    final intensity = ((speedKmh - 15) / 95.0).clamp(0.0, 1.0);
    final vanish = Offset(w * 0.50, h * 0.54);

    // Subtle radial perspective wind streaks along left & right highway edges
    const streakCount = 10;
    final streakPaint = Paint()
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < streakCount; i++) {
      final side = i.isEven ? -1.0 : 1.0;
      final t = ((i / streakCount) + phase * 1.4) % 1.0;
      final p0 = math.pow(t, 2.0).toDouble();
      final p1 = math.pow((t + 0.10).clamp(0.0, 1.0), 2.0).toDouble();
      if (p1 <= p0) continue;

      final angleOffset = 0.22 + (i % 3) * 0.12;
      final dirX = side * (0.55 + angleOffset);
      final dirY = 0.42 + (i % 2) * 0.16;

      final start = Offset(
        vanish.dx + dirX * w * (0.14 + p0 * 0.72),
        vanish.dy + dirY * h * (0.04 + p0 * 0.46),
      );
      final end = Offset(
        vanish.dx + dirX * w * (0.14 + p1 * 0.72),
        vanish.dy + dirY * h * (0.04 + p1 * 0.46),
      );

      streakPaint
        ..color = Colors.white.withValues(alpha: (0.10 + p0 * 0.26) * intensity)
        ..strokeWidth = 1.1 + p1 * 1.8;
      canvas.drawLine(start, end, streakPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedMotionOverlayPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.speedKmh != speedKmh ||
        oldDelegate.isPaused != isPaused;
  }
}

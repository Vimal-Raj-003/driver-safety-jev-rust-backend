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

class _DrivingModeScreenState extends State<DrivingModeScreen> {
  late int _viewIndex;

  @override
  void initState() {
    super.initState();
    _viewIndex = widget.initialTabIndex;

    if (!widget.appState.isDriving) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.appState.startDriving();
      });
    }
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
                        // Main Animated Driver Camera Card + "Eyes Open" Badge
                        DriverFaceMonitorCard(
                          status: s.monitoringStatus,
                          height: 262,
                          showStatusPill: true,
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
                                    'Blink & Attention Telemetry (Simulated)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    s.monitoringStatus == MonitoringStatus.normal
                                        ? 'EAR: 0.31 • Stable'
                                        : 'EAR: 0.12 • ALERT!',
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
                  'Live Map',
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
              'SIMULATE AI DETECTION STATES (DEMO):',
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
  final VoidCallback onTap;

  const _CircleIconBtn({
    required this.icon,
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
        child: Icon(icon, color: AppColors.navyDark, size: 20),
      ),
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


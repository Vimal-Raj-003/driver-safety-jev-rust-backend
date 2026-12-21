import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/vision_bridge.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// 07 - Home Dashboard (Image 1 Screen #4 + PDF Section 2.4)
class HomeTabScreen extends StatelessWidget {
  final DriveSafeState appState;
  final VoidCallback onOpenDrivingDashboard;
  final VoidCallback onOpenNavigation;
  final VoidCallback onOpenFaceSetup;
  final VoidCallback onOpenEmergencyContacts;
  final VoidCallback onTriggerEmergencySos;
  final VoidCallback onOpenTrips;
  final VoidCallback onOpenSettings;
  final ValueChanged<TripRecord> onOpenTripDetails;

  const HomeTabScreen({
    super.key,
    required this.appState,
    required this.onOpenDrivingDashboard,
    required this.onOpenNavigation,
    required this.onOpenFaceSetup,
    required this.onOpenEmergencyContacts,
    required this.onTriggerEmergencySos,
    required this.onOpenTrips,
    required this.onOpenSettings,
    required this.onOpenTripDetails,
  });

  void _showNotificationsSheet(BuildContext context) {
    final recentAlerts = <({TripRecord trip, TripAlertEvent event})>[];
    for (final trip in appState.allTrips) {
      for (final ev in trip.events) {
        if (ev.type != MonitoringStatus.normal) {
          recentAlerts.add((trip: trip, event: ev));
        }
      }
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Safety Notifications & Alerts',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (recentAlerts.isEmpty)
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.safeGreenSoft,
                      child: Icon(Icons.verified_user_rounded, color: AppColors.safeGreen),
                    ),
                    title: Text(
                      'All Clear • Zero Recent Alerts',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    subtitle: Text(
                      'No drowsiness or distraction events recorded.',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  )
                else
                  ...recentAlerts.take(4).map((item) {
                    final isDrowsy = item.event.type == MonitoringStatus.drowsy;
                    final isSos = item.event.type == MonitoringStatus.accident;
                    final color = isSos
                        ? AppColors.dangerRed
                        : isDrowsy
                            ? AppColors.warningAmber
                            : AppColors.distractionOrange;
                    final icon = isSos
                        ? Icons.sos_rounded
                        : isDrowsy
                            ? Icons.bedtime_rounded
                            : Icons.visibility_off_rounded;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: () {
                        Navigator.pop(ctx);
                        onOpenTripDetails(item.trip);
                      },
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.14),
                        child: Icon(icon, color: color, size: 20),
                      ),
                      title: Text(
                        item.event.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.navyDark,
                        ),
                      ),
                      subtitle: Text(
                        '${item.event.timeLabel} • ${item.trip.title}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textLight,
                      ),
                    );
                  }),
                const Divider(),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppColors.safeGreenSoft,
                    child: Icon(Icons.verified_user_rounded, color: AppColors.safeGreen),
                  ),
                  title: Text(
                    'Face Calibration Active',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    'AI eye-tracking baseline verified for today’s drives.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = appState.profile;
    final camReady = appState.cameraPermissionGranted && profile.faceRegistered;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header: Avatar + Hello, Ranjith + Bell & SOS
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2.2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primaryBlue, width: 2),
                ),
                child: CircleAvatar(
                  radius: 21,
                  backgroundColor: AppColors.primaryBlue,
                  child: Text(
                    profile.avatarInitial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${profile.firstName} 👋',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Text(
                      'Drive Safe, Stay Alert!',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Quick Emergency SOS Pill Button
              InkWell(
                onTap: onTriggerEmergencySos,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.dangerRed.withValues(alpha: 0.35)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.warning_rounded, color: AppColors.dangerRed, size: 16),
                      SizedBox(width: 5),
                      Text(
                        'SOS',
                        style: TextStyle(
                          color: AppColors.dangerRed,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Notification Bell with Red Dot
              InkWell(
                onTap: () => _showNotificationsSheet(context),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: AppColors.softCardShadow,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.notifications_rounded,
                        color: AppColors.navyDark,
                        size: 21,
                      ),
                      Positioned(
                        top: 9,
                        right: 10,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.dangerRedBright,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Pre-Production In-App Auto-Update Banner (easily disabled before Play Store .aab)
          if (DriveSafeState.kEnablePreProdInAppUpdater &&
              appState.otaSoftUpdateAvailable) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E78F0), Color(0xFF0284C7)],
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: AppColors.softCardShadow,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.system_update_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'New Update Available (v${appState.otaLatestVersion})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appState.otaReleaseNotes.isNotEmpty
                              ? appState.otaReleaseNotes
                              : 'Tap Update Now — installs directly without uninstalling.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryBlue,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () =>
                        VisionBridge.openExternalUrl(appState.otaApkDownloadUrl),
                    child: const Text(
                      'Update Now',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Hero Car Illustration Card matching Image 1 Screen #4
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppColors.softCardShadow,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: CarHeroBanner(
              height: 158,
              borderRadius: BorderRadius.circular(22),
              overlay: Stack(
                children: [
                  Positioned(
                    top: 10,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.electric_car_rounded,
                            size: 14,
                            color: AppColors.primaryBlue,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            profile.vehicleModel.trim().isNotEmpty ||
                                    profile.vehicleNumber.trim().isNotEmpty
                                ? '${profile.vehicleModel} • ${profile.vehicleNumber}'
                                : 'Vehicle Details Saved',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navyDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // "All Good!" Pure Status Banner (tappable only when camera setup is needed)
          GlassCard(
            gradient: camReady
                ? AppColors.safeBannerGradient
                : const LinearGradient(colors: [Color(0xFFFEF3C7), Color(0xFFFFFBEB)]),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: camReady ? null : onOpenSettings,
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: camReady ? AppColors.safeGreen : AppColors.warningAmber,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: (camReady ? AppColors.safeGreen : AppColors.warningAmber)
                            .withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    camReady ? Icons.verified_user_rounded : Icons.videocam_off_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        camReady ? 'All Good!' : 'Camera Permission Needed',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        camReady
                            ? "You're driving safely • AI Eye Cam Ready"
                            : 'Tap to enable front camera monitoring',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.navyMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!camReady)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.navyMuted,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Single Primary Start Driving CTA Button
          PrimaryGradientButton(
            label: 'Start Driving',
            icon: Icons.play_circle_fill_rounded,
            height: 52,
            onPressed: onOpenDrivingDashboard,
          ),
          const SizedBox(height: 14),

          // Tappable Map Preview Card ("Where to? • Open Map")
          GlassCard(
            onTap: onOpenNavigation,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFD9EEFF), Color(0xFFBAE6FD)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: const Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(Icons.map_rounded, color: AppColors.primaryBlue, size: 26),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Icon(Icons.place_rounded, color: AppColors.dangerRed, size: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Where are you going?',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Tap map to search destination & select route',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.primaryBlue),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3 Unique Feature Tiles: Face ID Verify | Emergency Contacts | App Settings
          Row(
            children: [
              Expanded(
                child: _QuickFeatureTile(
                  icon: Icons.face_retouching_natural_rounded,
                  iconColor: AppColors.safeGreen,
                  bgTint: AppColors.safeGreenSoft,
                  label: 'Face ID\nVerify',
                  onTap: onOpenFaceSetup,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickFeatureTile(
                  icon: Icons.contact_phone_rounded,
                  iconColor: AppColors.primaryBlue,
                  bgTint: const Color(0xFFE0F2FE),
                  label: 'Emergency\nContacts',
                  onTap: onOpenEmergencyContacts,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickFeatureTile(
                  icon: Icons.settings_rounded,
                  iconColor: const Color(0xFF0D9488),
                  bgTint: const Color(0xFFCCFBF1),
                  label: 'App\nSettings',
                  onTap: onOpenSettings,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Today's Driving Summary (PDF Section 2.4)
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Today's Driving Summary",
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onOpenTrips,
                child: const Text(
                  'Trip History →',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GlassCard(
            onTap: appState.allTrips.isNotEmpty
                ? () => onOpenTripDetails(appState.allTrips.first)
                : onOpenTrips,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SummaryMetric(
                        value: '${appState.todayDistanceKm} km',
                        label: 'Distance',
                        icon: Icons.route_rounded,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                    Container(width: 1, height: 34, color: AppColors.borderBlueGrey),
                    Expanded(
                      child: _SummaryMetric(
                        value: '${appState.todayDurationMin} min',
                        label: 'Duration',
                        icon: Icons.timer_outlined,
                        color: const Color(0xFF6366F1),
                      ),
                    ),
                    Container(width: 1, height: 34, color: AppColors.borderBlueGrey),
                    Expanded(
                      child: _SummaryMetric(
                        value: '${appState.overallSafetyScore}%',
                        label: 'Safety Score',
                        icon: Icons.verified_rounded,
                        color: AppColors.safeGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.skySurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.analytics_outlined,
                        size: 16,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Tap to inspect latest Trip Summary & Alerts',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navyMuted,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.navyMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickFeatureTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color bgTint;
  final String label;
  final VoidCallback onTap;

  const _QuickFeatureTile({
    required this.icon,
    required this.iconColor,
    required this.bgTint,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
      borderRadius: 20,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: bgTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 23),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: AppColors.navyDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _SummaryMetric({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: AppColors.navyDark,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

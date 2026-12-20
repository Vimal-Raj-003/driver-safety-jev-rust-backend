import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// 14 - Profile Screen
class ProfileTabScreen extends StatelessWidget {
  final DriveSafeState appState;
  final VoidCallback onEditProfile;
  final VoidCallback onRecalibrateFace;
  final VoidCallback onManageContacts;
  final VoidCallback onOpenSettings;

  const ProfileTabScreen({
    super.key,
    required this.appState,
    required this.onEditProfile,
    required this.onRecalibrateFace,
    required this.onManageContacts,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final p = appState.profile;
    final contacts = appState.contacts;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Driver Profile',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyDark,
                ),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: onOpenSettings,
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: AppColors.softCardShadow,
                  ),
                  child: const Icon(Icons.settings_rounded, size: 20, color: AppColors.navyDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Driver Hero Identity Card
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.primaryBlue,
                  child: Text(
                    p.firstName[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.fullName,
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.email,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: p.faceRegistered
                              ? AppColors.safeGreenSoft
                              : AppColors.warningAmberSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              p.faceRegistered
                                  ? Icons.verified_rounded
                                  : Icons.info_outline_rounded,
                              size: 13,
                              color: p.faceRegistered
                                  ? AppColors.safeGreen
                                  : AppColors.warningAmber,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              p.faceRegistered ? 'Face ID Registered' : 'Face ID Pending',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: p.faceRegistered
                                    ? const Color(0xFF065F46)
                                    : AppColors.navyDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit Profile',
                  onPressed: onEditProfile,
                  icon: const Icon(Icons.edit_outlined, color: AppColors.primaryBlue),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Personal & Vehicle Details Card
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Vehicle & Contact Info',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyDark,
                ),
              ),
              TextButton.icon(
                onPressed: onEditProfile,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.edit_outlined, size: 15, color: AppColors.primaryBlue),
                label: const Text(
                  'Edit Vehicle',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.phone_iphone_rounded,
                  label: 'Mobile Number',
                  value: p.mobile,
                ),
                const Divider(height: 18),
                _InfoRow(
                  icon: Icons.electric_car_rounded,
                  label: 'Vehicle Model',
                  value: '${p.vehicleModel} (${p.vehicleType})',
                ),
                const Divider(height: 18),
                _InfoRow(
                  icon: Icons.confirmation_number_outlined,
                  label: 'Registration No.',
                  value: p.vehicleNumber,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick Profile Management Actions
          const Text(
            'Safety Calibration & Contacts',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.navyDark,
            ),
          ),
          const SizedBox(height: 8),
          GlassCard(
            onTap: onRecalibrateFace,
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.face_retouching_natural_rounded,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Face Registration & Eye Baseline',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      Text(
                        p.faceRegisteredAt,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GlassCard(
            onTap: onManageContacts,
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.safeGreenSoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.contact_phone_rounded, color: AppColors.safeGreen),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Emergency SOS Contacts',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      Text(
                        '${contacts.length} contacts configured for instant alerts',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GlassCard(
            onTap: onOpenSettings,
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.tune_rounded, color: AppColors.navyMuted),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Permissions, Notifications & Logout',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      Text(
                        'Camera, GPS location, alerts & account settings',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primaryBlue),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navyDark,
            ),
          ),
        ),
      ],
    );
  }
}

/// 15 - Settings Screen (Permissions, Notifications & Logout)
class SettingsScreen extends StatelessWidget {
  final DriveSafeState appState;
  final VoidCallback? onBack;
  final VoidCallback onLogout;

  const SettingsScreen({
    super.key,
    required this.appState,
    this.onBack,
    required this.onLogout,
  });

  void _confirmLogout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Log Out of DriveGuard?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        content: const Text(
          'Active simulated monitoring sessions will stop until you sign back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.dangerRed),
            onPressed: () {
              Navigator.pop(ctx);
              onLogout();
            },
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        if (onBack != null)
                          IconButton(
                            onPressed: onBack,
                            icon: const Icon(Icons.arrow_back_rounded),
                          )
                        else
                          const SizedBox(width: 48),
                        const Expanded(
                          child: Text(
                            'Settings & Permissions',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Device Permissions (Simulated States)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GlassCard(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            child: Column(
                              children: [
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  secondary: Icon(
                                    Icons.videocam_rounded,
                                    color: appState.cameraPermissionGranted
                                        ? AppColors.safeGreen
                                        : AppColors.warningAmber,
                                  ),
                                  title: const Text(
                                    'Front Camera Access',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                  subtitle: Text(
                                    appState.cameraPermissionGranted
                                        ? 'Granted • Eye & drowsiness monitoring ready'
                                        : 'Denied • Camera prompt will appear in Driving Mode',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  value: appState.cameraPermissionGranted,
                                  onChanged: appState.setCameraPermission,
                                ),
                                const Divider(height: 8),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  secondary: Icon(
                                    Icons.my_location_rounded,
                                    color: appState.locationPermissionGranted
                                        ? AppColors.safeGreen
                                        : AppColors.warningAmber,
                                  ),
                                  title: const Text(
                                    'GPS Location Sharing',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                  subtitle: Text(
                                    appState.locationPermissionGranted
                                        ? 'Granted • Live coordinates enabled for SOS'
                                        : 'Denied • SOS will request location access',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  value: appState.locationPermissionGranted,
                                  onChanged: appState.setLocationPermission,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Alerts & Safety Preferences',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GlassCard(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            child: Column(
                              children: [
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  secondary: const Icon(
                                    Icons.notifications_active_outlined,
                                    color: AppColors.primaryBlue,
                                  ),
                                  title: const Text(
                                    'Push Safety Notifications',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                  subtitle: const Text(
                                    'Trip score summaries & fatigue reminders',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  value: appState.pushNotificationsEnabled,
                                  onChanged: appState.setPushNotifications,
                                ),
                                const Divider(height: 8),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  secondary: const Icon(
                                    Icons.volume_up_rounded,
                                    color: AppColors.primaryBlue,
                                  ),
                                  title: const Text(
                                    'Loud Audio Alarm on Drowsiness',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                  subtitle: const Text(
                                    'High-priority cabin chime when eyes close',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  value: appState.audioWarningsEnabled,
                                  onChanged: appState.setAudioWarnings,
                                ),
                                const Divider(height: 8),
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.timer_outlined,
                                            color: AppColors.dangerRed,
                                            size: 22,
                                          ),
                                          SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'SOS Cancel Countdown',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                    color: AppColors.navyDark,
                                                  ),
                                                ),
                                                SizedBox(height: 2),
                                                Text(
                                                  'Window before alerting emergency contacts',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [5, 10, 15].map((sec) {
                                          final selected = appState.sosCountdownDuration == sec;
                                          return Expanded(
                                            child: Padding(
                                              padding: EdgeInsets.only(right: sec == 15 ? 0 : 8),
                                              child: GestureDetector(
                                                onTap: () => appState.setSosCountdownDuration(sec),
                                                child: AnimatedContainer(
                                                  duration: const Duration(milliseconds: 180),
                                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                                  decoration: BoxDecoration(
                                                    color: selected
                                                        ? AppColors.primaryBlue
                                                        : const Color(0xFFF1F5F9),
                                                    borderRadius: BorderRadius.circular(14),
                                                    border: Border.all(
                                                      color: selected
                                                          ? AppColors.primaryBlue
                                                          : AppColors.borderBlueGrey,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    '$sec sec',
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight: FontWeight.w800,
                                                      color: selected
                                                          ? Colors.white
                                                          : AppColors.navyMuted,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Privacy, Policy & Account Data',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GlassCard(
                            color: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            child: Column(
                              children: [
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.privacy_tip_outlined,
                                    color: AppColors.primaryBlue,
                                  ),
                                  title: const Text(
                                    'Privacy Policy & Camera Disclosure',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                  ),
                                  subtitle: const Text(
                                    '100% on-device eye tracking • driveguard.vimsenterprise.com/privacy',
                                    style: TextStyle(fontSize: 11.5),
                                  ),
                                  onTap: () {
                                    showDialog<void>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        title: const Text(
                                          'DriveGuard Privacy & Data Disclosure',
                                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                                        ),
                                        content: const Text(
                                          '1. Front Camera: Used solely on-device to detect eye closure & head posture. Raw video is never recorded or uploaded.\n\n'
                                          '2. Location (GPS): Used during active trips to measure speed and send live emergency coordinates to your chosen family contact.\n\n'
                                          '3. Full Policy: https://driveguard.vimsenterprise.com/privacy\n'
                                          '4. Terms: https://driveguard.vimsenterprise.com/terms',
                                          style: TextStyle(fontSize: 13, height: 1.45),
                                        ),
                                        actions: [
                                          FilledButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text('Got It'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                                const Divider(height: 6),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.delete_forever_rounded,
                                    color: AppColors.dangerRed,
                                  ),
                                  title: const Text(
                                    'Delete Account & All Personal Data',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: AppColors.dangerRed,
                                    ),
                                  ),
                                  subtitle: const Text(
                                    'Permanently erase profile, contacts, trips & SOS logs',
                                    style: TextStyle(fontSize: 11.5),
                                  ),
                                  onTap: () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        title: const Text(
                                          'Permanently Delete Account?',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.dangerRed,
                                          ),
                                        ),
                                        content: const Text(
                                          'This permanently deletes your DriveGuard profile, emergency contacts, trip logs, and SOS history. This action cannot be undone.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, false),
                                            child: const Text('Cancel'),
                                          ),
                                          FilledButton(
                                            style: FilledButton.styleFrom(
                                              backgroundColor: AppColors.dangerRed,
                                            ),
                                            onPressed: () => Navigator.pop(ctx, true),
                                            child: const Text('Delete Forever'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed == true) {
                                      final res = await appState.deleteAccountAndData();
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor: res.ok
                                              ? const Color(0xFF065F46)
                                              : AppColors.dangerRed,
                                          content: Text(res.message),
                                        ),
                                      );
                                      if (res.ok) {
                                        onLoggedOut();
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed: () => _confirmLogout(context),
                              icon: const Icon(Icons.logout_rounded, color: AppColors.dangerRed),
                              label: const Text(
                                'Log Out',
                                style: TextStyle(
                                  color: AppColors.dangerRed,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                side: BorderSide(
                                  color: AppColors.dangerRed.withValues(alpha: 0.4),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

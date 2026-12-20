import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/vision_bridge.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'alerts_sos_screens.dart';
import 'driving_mode_screen.dart';
import 'home_tab_screen.dart';
import 'navigation_safety_screens.dart';
import 'profile_settings_screens.dart';
import 'setup_screens.dart';
import 'trip_screens.dart';

/// Main Authenticated Shell with 4-Tab Bottom Navigation: Home • Trips • Safety • Profile
class HomeShellScreen extends StatefulWidget {
  final DriveSafeState appState;
  final int initialTab;
  final VoidCallback onLoggedOut;

  const HomeShellScreen({
    super.key,
    required this.appState,
    this.initialTab = 0,
    required this.onLoggedOut,
  });

  @override
  State<HomeShellScreen> createState() => HomeShellScreenState();
}

class HomeShellScreenState extends State<HomeShellScreen> {
  late int _currentTab;

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab;
  }

  void switchToTab(int tabIndex) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _currentTab = tabIndex);
  }

  void openDrivingMode({int initialTabIndex = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => DrivingModeScreen(
          appState: widget.appState,
          initialTabIndex: initialTabIndex,
          onBack: () => Navigator.pop(ctx),
          onOpenDrowsinessAlert: openDrowsinessAlert,
          onOpenDistractionAlert: openDistractionAlert,
          onOpenAccidentSos: openAccidentSos,
          onOpenNavigation: openNavigationRoute,
          onOpenSettings: openSettings,
          onEndTripWithSummary: (trip) {
            Navigator.pop(ctx);
            openTripDetails(trip);
          },
        ),
      ),
    );
  }

  void openNavigationRoute() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => NavigationRouteScreen(
          appState: widget.appState,
          onBack: () => Navigator.pop(ctx),
          onOpenSettings: openSettings,
        ),
      ),
    );
  }

  void openDrowsinessAlert() {
    widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.drowsy);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => DrowsinessAlertScreen(
          appState: widget.appState,
          onDismissResume: () => Navigator.pop(ctx),
          onFindRestStop: () {
            Navigator.pop(ctx);
            openNavigationRoute();
          },
        ),
      ),
    );
  }

  void openDistractionAlert() {
    widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.distracted);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => DistractionAlertScreen(
          appState: widget.appState,
          onDismissResume: () => Navigator.pop(ctx),
        ),
      ),
    );
  }

  void openAccidentSos() {
    widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.accident);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => AccidentSosScreen(
          appState: widget.appState,
          onCancelSafe: () => Navigator.pop(ctx),
        ),
      ),
    );
  }

  void openTripDetails(TripRecord trip) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => TripDetailsScreen(
          trip: trip,
          onBack: () => Navigator.pop(ctx),
        ),
      ),
    );
  }

  void openEditProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => UserDetailsSetupScreen(
          appState: widget.appState,
          isEditMode: true,
          onBack: () => Navigator.pop(ctx),
          onNext: () => Navigator.pop(ctx),
        ),
      ),
    );
  }

  void openFaceRegistration() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => FaceRegistrationScreen(
          appState: widget.appState,
          isStandalone: true,
          onBack: () => Navigator.pop(ctx),
          onNext: () => Navigator.pop(ctx),
        ),
      ),
    );
  }

  void openEmergencyContacts() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => EmergencyContactSetupScreen(
          appState: widget.appState,
          isStandalone: true,
          onBack: () => Navigator.pop(ctx),
          onComplete: () => Navigator.pop(ctx),
        ),
      ),
    );
  }

  void openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => SettingsScreen(
          appState: widget.appState,
          onBack: () => Navigator.pop(ctx),
          onLogout: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
            widget.appState.logout();
            widget.onLoggedOut();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final pages = [
          HomeTabScreen(
            appState: widget.appState,
            onOpenDrivingDashboard: () => openDrivingMode(initialTabIndex: 0),
            onOpenNavigation: openNavigationRoute,
            onOpenFaceSetup: openFaceRegistration,
            onOpenEmergencyContacts: openEmergencyContacts,
            onTriggerEmergencySos: openAccidentSos,
            onOpenTrips: () => setState(() => _currentTab = 1),
            onOpenSettings: openSettings,
            onOpenTripDetails: openTripDetails,
          ),
          TripHistoryTabScreen(
            appState: widget.appState,
            onSelectTrip: openTripDetails,
            onStartNewDrive: () => openDrivingMode(initialTabIndex: 0),
          ),
          SafetyCenterTabScreen(
            appState: widget.appState,
            onManageContacts: openEmergencyContacts,
            onTriggerSos: openAccidentSos,
            onTriggerDrowsinessDemo: openDrowsinessAlert,
            onTriggerDistractionDemo: openDistractionAlert,
            onOpenSettings: openSettings,
          ),
          ProfileTabScreen(
            appState: widget.appState,
            onEditProfile: openEditProfile,
            onRecalibrateFace: openFaceRegistration,
            onManageContacts: openEmergencyContacts,
            onOpenSettings: openSettings,
          ),
        ];

        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  if (widget.appState.otaSoftUpdateAvailable)
                    _LiveOtaUpdateBanner(appState: widget.appState),
                  if (widget.appState.shouldShowRemoteBanner)
                    _ServerDrivenLiveBanner(appState: widget.appState),
                  Expanded(
                    child: IndexedStack(
                      index: _currentTab,
                      children: pages,
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E64C8).withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _BottomNavItem(
                        icon: Icons.home_rounded,
                        label: 'Home',
                        selected: _currentTab == 0,
                        onTap: () => setState(() => _currentTab = 0),
                      ),
                    ),
                    Expanded(
                      child: _BottomNavItem(
                        icon: Icons.history_rounded,
                        label: 'Trips',
                        selected: _currentTab == 1,
                        onTap: () => setState(() => _currentTab = 1),
                      ),
                    ),
                    Expanded(
                      child: _BottomNavItem(
                        icon: Icons.verified_user_rounded,
                        label: 'Safety',
                        selected: _currentTab == 2,
                        onTap: () => setState(() => _currentTab = 2),
                      ),
                    ),
                    Expanded(
                      child: _BottomNavItem(
                        icon: Icons.person_rounded,
                        label: 'Profile',
                        selected: _currentTab == 3,
                        onTap: () => setState(() => _currentTab = 3),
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

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryBlue : AppColors.textLight;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlue.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServerDrivenLiveBanner extends StatelessWidget {
  final DriveSafeState appState;

  const _ServerDrivenLiveBanner({required this.appState});

  @override
  Widget build(BuildContext context) {
    final type = appState.remoteBannerType.toLowerCase();
    final Color bgColor;
    final IconData icon;
    if (type == 'urgent' || type == 'danger') {
      bgColor = const Color(0xFFDC2626);
      icon = Icons.warning_amber_rounded;
    } else if (type == 'warning' || type == 'promo') {
      bgColor = const Color(0xFFD97706);
      icon = Icons.campaign_rounded;
    } else {
      bgColor = AppColors.primaryBlue;
      icon = Icons.bolt_rounded;
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: bgColor.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (appState.remoteBannerTitle.trim().isNotEmpty)
                  Text(
                    appState.remoteBannerTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                if (appState.remoteBannerMessage.trim().isNotEmpty)
                  Text(
                    appState.remoteBannerMessage,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.94),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
            onPressed: appState.dismissRemoteBanner,
          ),
        ],
      ),
    );
  }
}

class _LiveOtaUpdateBanner extends StatelessWidget {
  final DriveSafeState appState;

  const _LiveOtaUpdateBanner({required this.appState});

  @override
  Widget build(BuildContext context) {
    final isForced = appState.otaForceUpdateRequired;
    final bgColor = isForced ? const Color(0xFFB91C1C) : const Color(0xFF0F766E);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.system_update_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isForced
                      ? 'Required Update v${appState.otaLatestVersion}'
                      : 'New Update v${appState.otaLatestVersion} Ready',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                if (appState.otaReleaseNotes.trim().isNotEmpty)
                  Text(
                    appState.otaReleaseNotes,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: bgColor,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () =>
                VisionBridge.openExternalUrl(appState.otaApkDownloadUrl),
            child: const Text(
              'Update',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

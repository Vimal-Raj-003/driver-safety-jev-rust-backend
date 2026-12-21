import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/vision_bridge.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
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
  Route<void>? _activeAlertRoute;

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab;
    _bindLiveSafetyHooks();
  }

  @override
  void didUpdateWidget(covariant HomeShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appState != widget.appState) {
      _unbindLiveSafetyHooks(oldWidget.appState);
      _bindLiveSafetyHooks();
    }
  }

  @override
  void dispose() {
    _unbindLiveSafetyHooks(widget.appState);
    super.dispose();
  }

  void _bindLiveSafetyHooks() {
    widget.appState.onLiveDrowsinessTriggered = () {
      if (!mounted) return;
      _pushDrowsinessAlertScreen(fromLiveVision: true);
    };
    widget.appState.onLiveDistractionTriggered = () {
      if (!mounted) return;
      _pushDistractionAlertScreen(fromLiveVision: true);
    };
    widget.appState.onLiveSosTriggered = () {
      if (!mounted) return;
      openAccidentSos();
    };
    widget.appState.onLiveAwakeRecovered = () {
      if (!mounted) return;
      _dismissActiveAlertRouteIfOpen(showAwakeToast: true);
    };
  }

  void _unbindLiveSafetyHooks(DriveSafeState s) {
    s.onLiveDrowsinessTriggered = null;
    s.onLiveDistractionTriggered = null;
    s.onLiveSosTriggered = null;
    s.onLiveAwakeRecovered = null;
  }

  void _dismissActiveAlertRouteIfOpen({bool showAwakeToast = false}) {
    final route = _activeAlertRoute;
    _activeAlertRoute = null;
    if (route != null && route.isActive) {
      Navigator.of(context).removeRoute(route);
      if (showAwakeToast && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF065F46),
            duration: Duration(seconds: 2),
            content: Text(
              'Eyes Open Recognized — Alarm silenced & monitoring resumed!',
            ),
          ),
        );
      }
    }
  }

  void switchToTab(int tabIndex) {
    _activeAlertRoute = null;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _currentTab = tabIndex);
  }

  /// Quick-Share-style "Open Location" prompt before starting a monitored drive
  Future<void> _promptOpenLocationThenStartDriving({
    int initialTabIndex = 0,
  }) async {
    if (!widget.appState.locationConfirmedForDrive) {
      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (ctx) {
          final primary = widget.appState.primaryEmergencyContact;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderBlueGrey,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.my_location_rounded,
                      color: AppColors.primaryBlue,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Open Location to Start Driving',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Turn on device location so DriveGuard can automatically share your live GPS incident place and call ${primary.name} (${primary.relation}) if you do not wake up within ${widget.appState.sosCountdownDuration} seconds.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  PrimaryGradientButton(
                    label: 'Turn On Location & Start Driving',
                    icon: Icons.location_on_rounded,
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text(
                      'Not Now',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (confirmed != true || !mounted) return;
      await widget.appState.confirmAndEnableDeviceLocation();
    }

    if (!mounted) return;
    _pushDrivingModeScreen(initialTabIndex: initialTabIndex);
  }

  void openDrivingMode({int initialTabIndex = 0, bool skipLocationPrompt = false}) {
    if (skipLocationPrompt || widget.appState.isDriving) {
      _pushDrivingModeScreen(initialTabIndex: initialTabIndex);
    } else {
      _promptOpenLocationThenStartDriving(initialTabIndex: initialTabIndex);
    }
  }

  void _pushDrivingModeScreen({int initialTabIndex = 0}) {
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
    _pushDrowsinessAlertScreen(fromLiveVision: false);
  }

  void _pushDrowsinessAlertScreen({required bool fromLiveVision}) {
    if (_activeAlertRoute != null && _activeAlertRoute!.isActive) return;
    late final MaterialPageRoute<void> route;
    route = MaterialPageRoute<void>(
      builder: (ctx) => DrowsinessAlertScreen(
        appState: widget.appState,
        onDismissResume: () {
          if (_activeAlertRoute == route) _activeAlertRoute = null;
          Navigator.pop(ctx);
        },
        onFindRestStop: () {
          if (_activeAlertRoute == route) _activeAlertRoute = null;
          Navigator.pop(ctx);
          openNavigationRoute();
        },
        onAutoEscalateToSos: () {
          if (_activeAlertRoute == route) _activeAlertRoute = null;
          Navigator.pop(ctx);
          openAccidentSos(autoDispatchedFromSleep: true);
        },
      ),
    );
    _activeAlertRoute = route;
    Navigator.of(context).push(route).whenComplete(() {
      if (_activeAlertRoute == route) _activeAlertRoute = null;
    });
  }

  void openDistractionAlert() {
    widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.distracted);
    _pushDistractionAlertScreen(fromLiveVision: false);
  }

  void _pushDistractionAlertScreen({required bool fromLiveVision}) {
    if (_activeAlertRoute != null && _activeAlertRoute!.isActive) return;
    late final MaterialPageRoute<void> route;
    route = MaterialPageRoute<void>(
      builder: (ctx) => DistractionAlertScreen(
        appState: widget.appState,
        onDismissResume: () {
          if (_activeAlertRoute == route) _activeAlertRoute = null;
          Navigator.pop(ctx);
        },
      ),
    );
    _activeAlertRoute = route;
    Navigator.of(context).push(route).whenComplete(() {
      if (_activeAlertRoute == route) _activeAlertRoute = null;
    });
  }

  void openAccidentSos({bool autoDispatchedFromSleep = false}) {
    _dismissActiveAlertRouteIfOpen();
    if (!autoDispatchedFromSleep) {
      widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.accident);
    }
    late final MaterialPageRoute<void> route;
    route = MaterialPageRoute<void>(
      builder: (ctx) => AccidentSosScreen(
        appState: widget.appState,
        autoDispatchedFromSleep: autoDispatchedFromSleep,
        onCancelSafe: () {
          if (_activeAlertRoute == route) _activeAlertRoute = null;
          Navigator.pop(ctx);
        },
      ),
    );
    _activeAlertRoute = route;
    Navigator.of(context).push(route).whenComplete(() {
      if (_activeAlertRoute == route) _activeAlertRoute = null;
    });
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

  void openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: AppColors.pageBackgroundGradient,
            ),
            child: SafeArea(
              child: ListenableBuilder(
                listenable: widget.appState,
                builder: (_, _) => ProfileTabScreen(
                  appState: widget.appState,
                  onBack: () => Navigator.pop(ctx),
                  onEditProfile: openEditProfile,
                  onRecalibrateFace: openFaceRegistration,
                  onManageContacts: openEmergencyContacts,
                  onOpenSettings: () {
                    Navigator.pop(ctx);
                    setState(() => _currentTab = 3);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void openSettings() {
    setState(() => _currentTab = 3);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final pages = [
          HomeTabScreen(
            appState: widget.appState,
            onOpenDrivingDashboard: () {
              if (!widget.appState.profile.faceRegistered) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (ctx) => FaceRegistrationScreen(
                      appState: widget.appState,
                      isStandalone: true,
                      onBack: () => Navigator.pop(ctx),
                      onNext: () {
                        Navigator.pop(ctx);
                        openDrivingMode(initialTabIndex: 0);
                      },
                    ),
                  ),
                );
              } else {
                openDrivingMode(initialTabIndex: 0);
              }
            },
            onOpenNavigation: openNavigationRoute,
            onOpenFaceSetup: openFaceRegistration,
            onOpenEmergencyContacts: openEmergencyContacts,
            onTriggerEmergencySos: () => openAccidentSos(),
            onOpenTrips: () => setState(() => _currentTab = 1),
            onOpenSettings: () => setState(() => _currentTab = 3),
            onOpenProfile: openProfile,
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
            onTriggerSos: () => openAccidentSos(),
            onTriggerDrowsinessDemo: openDrowsinessAlert,
            onTriggerDistractionDemo: openDistractionAlert,
            onOpenSettings: () => setState(() => _currentTab = 3),
          ),
          SettingsScreen(
            appState: widget.appState,
            onBack: null,
            onLogout: () {
              _activeAlertRoute = null;
              Navigator.of(context).popUntil((route) => route.isFirst);
              widget.appState.logout();
              widget.onLoggedOut();
            },
          ),
        ];

        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: AppColors.pageBackgroundGradient,
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  if (DriveSafeState.kEnablePreProdInAppUpdater &&
                      widget.appState.otaSoftUpdateAvailable)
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
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                        icon: Icons.settings_rounded,
                        label: 'Settings',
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
          color: selected
              ? AppColors.primaryBlue.withValues(alpha: 0.1)
              : Colors.transparent,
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

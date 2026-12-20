import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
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

  Future<void> openDrivingMode({int initialTabIndex = 0}) async {
    if (!widget.appState.sessionLocationConfirmed) {
      final turnedOn = await _showQuickShareOpenLocationPrompt();
      if (turnedOn != true || !mounted) return;
    }
    _pushDrivingModeScreen(initialTabIndex: initialTabIndex);
  }

  Future<bool?> _showQuickShareOpenLocationPrompt() {
    final primary = widget.appState.primaryEmergencyContact;
    final myPhone = widget.appState.profile.mobile;
    return showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Color(0xFFEAF3FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: AppColors.primaryBlue,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Open Location',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.navyDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Turn on device location before driving. If an alert sounds and you do not respond within 10 seconds, your live location and automatic call will go straight to your Emergency Family Contact.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'From: $myPhone ➔ ${primary.name} (${primary.phone})',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyDark,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'Not Now',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        onPressed: () async {
                          await widget.appState.confirmSessionLocationOn();
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        },
                        icon: const Icon(Icons.my_location_rounded, size: 18),
                        label: const Text(
                          'Turn On Location',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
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
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => DrowsinessAlertScreen(
          appState: widget.appState,
          onDismissResume: () => Navigator.pop(ctx),
          onFindRestStop: () {
            Navigator.pop(ctx);
            openNavigationRoute();
          },
          onAutoEscalateSos: () {
            Navigator.pop(ctx);
            openAccidentSos(autoDispatchedFromUnresponsiveAlert: true);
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

  void openAccidentSos({bool autoDispatchedFromUnresponsiveAlert = false}) {
    widget.appState.setSimulatedMonitoringStatus(MonitoringStatus.accident);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => AccidentSosScreen(
          appState: widget.appState,
          autoDispatchedFromUnresponsiveAlert: autoDispatchedFromUnresponsiveAlert,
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
            onOpenDriverMonitoring: () => openDrivingMode(initialTabIndex: 1),
            onOpenNavigation: openNavigationRoute,
            onOpenSafetyCenter: () => setState(() => _currentTab = 2),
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
              child: IndexedStack(
                index: _currentTab,
                children: pages,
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

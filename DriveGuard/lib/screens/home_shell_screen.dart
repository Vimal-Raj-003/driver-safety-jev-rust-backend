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
          onAutoEscalateSos: () {
            Navigator.pop(ctx);
            openAccidentSos();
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

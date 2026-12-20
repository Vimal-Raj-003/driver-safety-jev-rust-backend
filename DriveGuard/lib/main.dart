import 'package:material_ui/material_ui.dart';
import 'screens/home_shell_screen.dart';
import 'screens/onboarding_auth_screens.dart';
import 'screens/setup_screens.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DriveSafeRootApp());
}

enum RootFlowStage {
  splash,
  onboarding,
  auth,
  forgotPassword,
  setupUserDetails,
  setupFaceRegistration,
  setupEmergencyContacts,
  homeShell,
}

class DriveSafeRootApp extends StatefulWidget {
  const DriveSafeRootApp({super.key});

  @override
  State<DriveSafeRootApp> createState() => _DriveSafeRootAppState();
}

class _DriveSafeRootAppState extends State<DriveSafeRootApp> {
  final DriveSafeState _appState = DriveSafeState();
  final GlobalKey<NavigatorState> _phoneNavKey = GlobalKey<NavigatorState>();
  final GlobalKey<HomeShellScreenState> _shellKey = GlobalKey<HomeShellScreenState>();

  RootFlowStage _stage = RootFlowStage.splash;

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  void _goToStage(RootFlowStage nextStage) {
    _phoneNavKey.currentState?.popUntil((r) => r.isFirst);
    setState(() => _stage = nextStage);
  }

  void _ensureHomeAndRun(VoidCallback action) {
    if (!_appState.isAuthenticated) {
      _goToStage(RootFlowStage.auth);
      return;
    }
    if (!_appState.hasCompletedOnboarding ||
        _appState.profile.fullName.trim().isEmpty ||
        _appState.contacts.isEmpty) {
      _goToStage(RootFlowStage.setupUserDetails);
      return;
    }
    _phoneNavKey.currentState?.popUntil((r) => r.isFirst);
    setState(() => _stage = RootFlowStage.homeShell);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      action();
    });
  }

  Future<void> _handleSplashFinished() async {
    final target = await _appState.restorePersistedSession();
    if (!mounted) return;
    switch (target) {
      case 'home':
        _goToStage(RootFlowStage.homeShell);
        break;
      case 'setup_contacts':
        _goToStage(RootFlowStage.setupEmergencyContacts);
        break;
      case 'setup_face':
        _goToStage(RootFlowStage.setupFaceRegistration);
        break;
      case 'setup_details':
        _goToStage(RootFlowStage.setupUserDetails);
        break;
      case 'auth':
        _goToStage(RootFlowStage.auth);
        break;
      default:
        _goToStage(RootFlowStage.onboarding);
    }
  }

  void _handleHardwareOrBrowserBack() {
    final nav = _phoneNavKey.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
      return;
    }
    // Step-by-step logical back routing — NEVER drops an authenticated user onto the Login page!
    switch (_stage) {
      case RootFlowStage.forgotPassword:
        _goToStage(RootFlowStage.auth);
        break;
      case RootFlowStage.setupEmergencyContacts:
        _goToStage(RootFlowStage.setupFaceRegistration);
        break;
      case RootFlowStage.setupFaceRegistration:
        _goToStage(RootFlowStage.setupUserDetails);
        break;
      case RootFlowStage.setupUserDetails:
      case RootFlowStage.homeShell:
      case RootFlowStage.auth:
      case RootFlowStage.onboarding:
      case RootFlowStage.splash:
        // Stay safely on current root stage (user must tap Log Out to leave authenticated session)
        break;
    }
  }

  Widget _buildActiveRootStage() {
    switch (_stage) {
      case RootFlowStage.splash:
        return SplashScreen(
          onFinished: _handleSplashFinished,
        );
      case RootFlowStage.onboarding:
        return AiOnboardingScreen(
          onDone: () => _goToStage(RootFlowStage.auth),
        );
      case RootFlowStage.auth:
        return AuthScreen(
          appState: _appState,
          onForgotPassword: () => _goToStage(RootFlowStage.forgotPassword),
          onLoginSuccess: () => _goToStage(RootFlowStage.homeShell),
          onStartSetupWizard: () => _goToStage(RootFlowStage.setupUserDetails),
        );
      case RootFlowStage.forgotPassword:
        return ForgotPasswordScreen(
          onBack: () => _goToStage(RootFlowStage.auth),
        );
      case RootFlowStage.setupUserDetails:
        // Once logged in via OTP, Step 1/3 does NOT expose a Back arrow to Login!
        return UserDetailsSetupScreen(
          appState: _appState,
          onBack: null,
          onSwitchAccount: () {
            _appState.logout();
            _goToStage(RootFlowStage.auth);
          },
          onNext: () => _goToStage(RootFlowStage.setupFaceRegistration),
        );
      case RootFlowStage.setupFaceRegistration:
        return FaceRegistrationScreen(
          appState: _appState,
          onBack: () => _goToStage(RootFlowStage.setupUserDetails),
          onNext: () => _goToStage(RootFlowStage.setupEmergencyContacts),
        );
      case RootFlowStage.setupEmergencyContacts:
        return EmergencyContactSetupScreen(
          appState: _appState,
          onBack: () => _goToStage(RootFlowStage.setupFaceRegistration),
          onComplete: () => _goToStage(RootFlowStage.homeShell),
        );
      case RootFlowStage.homeShell:
        return HomeShellScreen(
          key: _shellKey,
          appState: _appState,
          onLoggedOut: () => _goToStage(RootFlowStage.auth),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DriveGuard — AI Driver Safety & Monitoring',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: LayoutBuilder(
        builder: (context, constraints) {
          final isWideDesktop = constraints.maxWidth > 540;
          final showChecklistPanel = constraints.maxWidth > 940;

          final phoneApp = PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) {
                _handleHardwareOrBrowserBack();
              }
            },
            child: Navigator(
              key: _phoneNavKey,
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => _buildActiveRootStage(),
              ),
            ),
          );

          if (!isWideDesktop) {
            // Native mobile viewport: 100% edge-to-edge full screen
            return phoneApp;
          }

          // Desktop / Web Showcase: iPhone 15 reference frame (393 x 852) + Quick Screen Jumper
          return Scaffold(
            backgroundColor: const Color(0xFFDCEBFA),
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFD8EAFF),
                    Color(0xFFEEF6FF),
                    Color(0xFFDCEBFA),
                  ],
                ),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // iPhone 15 (393 x 852 logical aspect) Device Bezel
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          width: 409,
                          height: 868,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(50),
                            border: Border.all(color: const Color(0xFF334155), width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0F1E36).withValues(alpha: 0.28),
                                blurRadius: 40,
                                offset: const Offset(0, 20),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(42),
                            child: MediaQuery(
                              data: MediaQuery.of(context).copyWith(
                                size: const Size(393, 852),
                                padding: const EdgeInsets.only(top: 34, bottom: 14),
                              ),
                              child: Stack(
                                children: [
                                  SizedBox(
                                    width: 393,
                                    height: 852,
                                    child: phoneApp,
                                  ),
                                  // Dynamic Island Status Bar
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    child: IgnorePointer(
                                      child: Container(
                                        height: 32,
                                        padding: const EdgeInsets.symmetric(horizontal: 24),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text(
                                              '9:41',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.navyDark,
                                                decoration: TextDecoration.none,
                                              ),
                                            ),
                                            Container(
                                              width: 96,
                                              height: 22,
                                              decoration: BoxDecoration(
                                                color: Colors.black,
                                                borderRadius: BorderRadius.circular(14),
                                              ),
                                            ),
                                            const Row(
                                              children: [
                                                Icon(Icons.signal_cellular_alt_rounded,
                                                    size: 14, color: AppColors.navyDark),
                                                SizedBox(width: 3),
                                                Icon(Icons.wifi_rounded,
                                                    size: 14, color: AppColors.navyDark),
                                                SizedBox(width: 3),
                                                Icon(Icons.battery_full_rounded,
                                                    size: 15, color: AppColors.navyDark),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (showChecklistPanel) ...[
                        const SizedBox(width: 28),
                        _buildQuickScreenChecklistPanel(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickScreenChecklistPanel() {
    final items = <(String code, String title, VoidCallback onTap)>[
      ('01', 'Splash Screen', () => _goToStage(RootFlowStage.splash)),
      ('01b', 'AI Eye Onboarding', () => _goToStage(RootFlowStage.onboarding)),
      ('02', 'Login / Sign Up', () => _goToStage(RootFlowStage.auth)),
      ('03', 'Forgot Password', () => _goToStage(RootFlowStage.forgotPassword)),
      ('04', 'User & Vehicle Setup', () => _goToStage(RootFlowStage.setupUserDetails)),
      ('05', 'Face Registration', () => _goToStage(RootFlowStage.setupFaceRegistration)),
      ('06', 'Emergency Contacts', () => _goToStage(RootFlowStage.setupEmergencyContacts)),
      ('07', 'Home Dashboard', () => _ensureHomeAndRun(() => _shellKey.currentState?.switchToTab(0))),
      ('08a', 'AI Driver Monitoring', () => _ensureHomeAndRun(() => _shellKey.currentState?.openDrivingMode(initialTabIndex: 0, skipLocationPrompt: true))),
      ('08b', 'Driving HUD (72 km/h)', () => _ensureHomeAndRun(() => _shellKey.currentState?.openDrivingMode(initialTabIndex: 1, skipLocationPrompt: true))),
      ('08c', 'Turn Navigation Map', () => _ensureHomeAndRun(() => _shellKey.currentState?.openNavigationRoute())),
      ('09', 'Drowsiness Alert', () => _ensureHomeAndRun(() => _shellKey.currentState?.openDrowsinessAlert())),
      ('10', 'Distraction Alert', () => _ensureHomeAndRun(() => _shellKey.currentState?.openDistractionAlert())),
      ('11', 'Accident / SOS (10s)', () => _ensureHomeAndRun(() => _shellKey.currentState?.openAccidentSos())),
      ('12', 'Trip History', () => _ensureHomeAndRun(() => _shellKey.currentState?.switchToTab(1))),
      ('13', 'Trip Summary (94/100)', () => _ensureHomeAndRun(() {
            if (_appState.allTrips.isNotEmpty) {
              _shellKey.currentState?.openTripDetails(_appState.allTrips.first);
            }
          })),
      ('14', 'Safety Center & Profile', () => _ensureHomeAndRun(() => _shellKey.currentState?.switchToTab(2))),
      ('15', 'Settings & Permissions', () => _ensureHomeAndRun(() => _shellKey.currentState?.openSettings())),
    ];

    return Container(
      width: 285,
      constraints: const BoxConstraints(maxHeight: 820),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: AppColors.softCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.phone_iphone_rounded, color: AppColors.primaryBlue, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'DriveGuard Screen Navigator',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'iPhone 15 (393 × 852) • Jump to any of the 15+ screens instantly:',
            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 5),
              itemBuilder: (context, idx) {
                final item = items[idx];
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: item.$3,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.skySurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              item.$1,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              item.$2,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navyDark,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

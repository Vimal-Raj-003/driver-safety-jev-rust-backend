import 'package:material_ui/material_ui.dart';
import 'screens/home_shell_screen.dart';
import 'screens/onboarding_auth_screens.dart';
import 'screens/setup_screens.dart';
import 'services/vision_bridge.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DriveSafeRootApp());
}

enum RootFlowStage {
  restoringSession,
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
  final GlobalKey<HomeShellScreenState> _shellKey =
      GlobalKey<HomeShellScreenState>();

  late RootFlowStage _stage;

  @override
  void initState() {
    super.initState();
    _appState.onBrowserBackPressed = _handleHardwareOrBrowserBack;

    // If a saved JWT token exists in localStorage, skip Splash & Onboarding completely
    // and restore the user's authenticated account directly!
    final hasSavedToken = VisionBridge.getLocalValue('jwt_token').isNotEmpty;
    if (hasSavedToken) {
      _stage = RootFlowStage.restoringSession;
      _handleSplashFinished();
    } else {
      _stage = RootFlowStage.splash;
    }
  }

  @override
  void dispose() {
    _appState.onBrowserBackPressed = null;
    _appState.dispose();
    super.dispose();
  }

  void _goToStage(RootFlowStage nextStage) {
    _phoneNavKey.currentState?.popUntil((r) => r.isFirst);
    setState(() => _stage = nextStage);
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
      case RootFlowStage.homeShell:
        _shellKey.currentState?.switchToTab(0);
        break;
      case RootFlowStage.setupUserDetails:
      case RootFlowStage.auth:
      case RootFlowStage.onboarding:
      case RootFlowStage.splash:
      case RootFlowStage.restoringSession:
        break;
    }
  }

  Widget _buildActiveRootStage() {
    switch (_stage) {
      case RootFlowStage.restoringSession:
        return const Scaffold(
          backgroundColor: Color(0xFFF3F8FF),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primaryBlue),
                SizedBox(height: 14),
                Text(
                  'Restoring your DriveGuard account...',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      case RootFlowStage.splash:
        return SplashScreen(
          onFinished: _handleSplashFinished,
        );
      case RootFlowStage.onboarding:
        return AiOnboardingScreen(
          onDone: () {
            VisionBridge.saveLocalValue('onboarding_seen', '1');
            _goToStage(RootFlowStage.auth);
          },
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
          appState: _appState,
          onBack: () => _goToStage(RootFlowStage.auth),
          onResetSuccessToHome: () => _goToStage(RootFlowStage.homeShell),
          onResetSuccessToSetup: () =>
              _goToStage(RootFlowStage.setupUserDetails),
        );
      case RootFlowStage.setupUserDetails:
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
            return phoneApp;
          }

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
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      width: 409,
                      height: 868,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                          color: const Color(0xFF334155),
                          width: 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF0F1E36).withValues(alpha: 0.28),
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
                            padding:
                                const EdgeInsets.only(top: 34, bottom: 14),
                          ),
                          child: Stack(
                            children: [
                              SizedBox(
                                width: 393,
                                height: 852,
                                child: phoneApp,
                              ),
                              Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: IgnorePointer(
                                  child: Container(
                                    height: 32,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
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
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        const Row(
                                          children: [
                                            Icon(
                                              Icons.signal_cellular_alt_rounded,
                                              size: 14,
                                              color: AppColors.navyDark,
                                            ),
                                            SizedBox(width: 3),
                                            Icon(
                                              Icons.wifi_rounded,
                                              size: 14,
                                              color: AppColors.navyDark,
                                            ),
                                            SizedBox(width: 3),
                                            Icon(
                                              Icons.battery_full_rounded,
                                              size: 15,
                                              color: AppColors.navyDark,
                                            ),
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
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

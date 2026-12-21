import 'package:material_ui/material_ui.dart';
import 'screens/home_shell_screen.dart';
import 'screens/onboarding_auth_screens.dart';
import 'screens/setup_screens.dart';
import 'services/vision_bridge.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await VisionBridge.initStorage();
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

class _DriveSafeRootAppState extends State<DriveSafeRootApp>
    with WidgetsBindingObserver {
  final DriveSafeState _appState = DriveSafeState();
  final GlobalKey<NavigatorState> _phoneNavKey = GlobalKey<NavigatorState>();
  final GlobalKey<HomeShellScreenState> _shellKey =
      GlobalKey<HomeShellScreenState>();

  late RootFlowStage _stage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _appState.syncRemoteAppConfig();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
            child: _FloatingMiniMapOverlay(
              appState: _appState,
              onExpandMap: () => _shellKey.currentState?.openNavigationRoute(),
              child: Navigator(
                key: _phoneNavKey,
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => _buildActiveRootStage(),
                ),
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


class _FloatingMiniMapOverlay extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onExpandMap;
  final Widget child;

  const _FloatingMiniMapOverlay({
    required this.appState,
    required this.onExpandMap,
    required this.child,
  });

  @override
  State<_FloatingMiniMapOverlay> createState() => _FloatingMiniMapOverlayState();
}

class _FloatingMiniMapOverlayState extends State<_FloatingMiniMapOverlay> {
  double? _left;
  double? _top;

  static const double _cardW = 172;
  static const double _cardH = 124;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        final defaultLeft = (maxW - _cardW - 14).clamp(12.0, maxW);
        final defaultTop = (maxH - _cardH - 94).clamp(52.0, maxH);

        return ListenableBuilder(
          listenable: widget.appState,
          builder: (context, _) {
            final show = widget.appState.isMiniMapVisible;
            final x = (_left ?? defaultLeft)
                .clamp(10.0, (maxW - _cardW - 10).clamp(10.0, maxW));
            final y = (_top ?? defaultTop)
                .clamp(48.0, (maxH - _cardH - 22).clamp(48.0, maxH));

            return Stack(
              children: [
                widget.child,
                if (show)
                  Positioned(
                    left: x,
                    top: y,
                    child: Material(
                      color: Colors.transparent,
                      child: GestureDetector(
                        onPanUpdate: (details) {
                          setState(() {
                            _left = ((_left ?? defaultLeft) + details.delta.dx)
                                .clamp(10.0, (maxW - _cardW - 10).clamp(10.0, maxW));
                            _top = ((_top ?? defaultTop) + details.delta.dy)
                                .clamp(48.0, (maxH - _cardH - 22).clamp(48.0, maxH));
                          });
                        },
                        onPanEnd: (_) {
                          final currentX = _left ?? defaultLeft;
                          final snapRight = currentX + (_cardW / 2) > maxW / 2;
                          setState(() {
                            _left = snapRight
                                ? (maxW - _cardW - 12).clamp(10.0, maxW)
                                : 12.0;
                          });
                        },
                        onTap: widget.onExpandMap,
                        child: Container(
                          width: _cardW,
                          height: _cardH,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.primaryBlue.withValues(alpha: 0.45),
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.navyDark.withValues(alpha: 0.24),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CustomPaint(painter: _MiniMapPipPainter()),
                                Positioned(
                                  top: 6,
                                  left: 6,
                                  right: 6,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.navyDark
                                                .withValues(alpha: 0.90),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.turn_right_rounded,
                                                color: Colors.white,
                                                size: 13,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  '${widget.appState.activeNavTurn} • ${widget.appState.activeNavDistance}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      GestureDetector(
                                        onTap: widget
                                            .appState.stopNavigationSession,
                                        child: Container(
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.92),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: AppColors.navyDark,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  left: 6,
                                  right: 6,
                                  bottom: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.95),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${widget.appState.activeNavEta} • ${widget.appState.activeNavDestination}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.navyDark,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.open_in_full_rounded,
                                          size: 12,
                                          color: AppColors.primaryBlue,
                                        ),
                                      ],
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
              ],
            );
          },
        );
      },
    );
  }
}

class _MiniMapPipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFFE6F0FA),
    );
    canvas.drawOval(
      Rect.fromLTWH(w * 0.08, h * 0.20, w * 0.34, h * 0.28),
      Paint()..color = const Color(0xFFC8E6C9).withValues(alpha: 0.7),
    );

    final road = Path()
      ..moveTo(w * 0.45, h)
      ..lineTo(w * 0.48, h * 0.42)
      ..lineTo(w, h * 0.34)
      ..lineTo(w, h * 0.48)
      ..lineTo(w * 0.56, h * 0.52)
      ..lineTo(w * 0.55, h)
      ..close();
    canvas.drawPath(road, Paint()..color = const Color(0xFFCBD5E1));

    final route = Path()
      ..moveTo(w * 0.50, h * 0.90)
      ..lineTo(w * 0.50, h * 0.46)
      ..quadraticBezierTo(w * 0.50, h * 0.40, w * 0.88, h * 0.36);
    canvas.drawPath(
      route,
      Paint()
        ..color = AppColors.primaryBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(
      Offset(w * 0.50, h * 0.66),
      7,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.66),
      4.5,
      Paint()..color = AppColors.primaryBlue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

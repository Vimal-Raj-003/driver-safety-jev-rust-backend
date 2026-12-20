import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// 01 - Animated DriveGuard Splash Screen
class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _introCtrl;
  late final AnimationController _pulseCtrl;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<Offset> _taglineSlide;

  @override
  void initState() {
    super.initState();
    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat();

    _logoScale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(parent: _introCtrl, curve: Curves.easeOutBack),
    );
    _logoFade = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _introCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF3F8FF),
              Color(0xFFE6F0FF),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),

              // Centerpiece: Animated DriveGuard Logo + AI Eye Radar Pulse Rings
              SizedBox(
                width: 300,
                height: 240,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (context, _) {
                        return Stack(
                          alignment: Alignment.center,
                          children: List.generate(3, (i) {
                            final t = (_pulseCtrl.value + i / 3) % 1.0;
                            final size = 140.0 + (t * 155.0);
                            final alpha = (1.0 - t) * 0.24;
                            return Container(
                              width: size,
                              height: size,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primaryBlue.withValues(alpha: alpha),
                                  width: 2.0,
                                ),
                                color: AppColors.softBlue.withValues(alpha: alpha * 0.22),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                    FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: Image.asset(
                          'assets/images/driveguard_logo_transparent.png',
                          width: 255,
                          height: 148,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Animated Tagline
              FadeTransition(
                opacity: _logoFade,
                child: SlideTransition(
                  position: _taglineSlide,
                  child: const Text(
                    'Drive Smart. Stay Safe.',
                    style: TextStyle(
                      color: AppColors.navyDark,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),

              const Spacer(flex: 3),

              // Sleek Soft Blue Progress Bar + Caption (auto-navigates, no button)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 72),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.08, end: 1.0),
                    duration: const Duration(milliseconds: 2150),
                    curve: Curves.easeInOutCubic,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 5,
                        backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.14),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primaryBlue,
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Loading your safety companion...',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 34),
            ],
          ),
        ),
      ),
    );
  }
}

/// AI Eye Monitoring Intro / Walkthrough Screen (Image 1 Screen #2)
class AiOnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;

  const AiOnboardingScreen({super.key, required this.onDone});

  @override
  State<AiOnboardingScreen> createState() => _AiOnboardingScreenState();
}

class _AiOnboardingScreenState extends State<AiOnboardingScreen> {
  int _pageIndex = 0;

  static const _slides = [
    (
      title: 'AI Eye Monitoring',
      subtitle: 'Detect drowsiness and\nkeep you alert on the road.',
      status: MonitoringStatus.drowsy,
      features: [
        (icon: Icons.visibility_rounded, color: AppColors.primaryBlue, label: 'Drowsiness\nDetection'),
        (icon: Icons.notifications_active_rounded, color: AppColors.primaryBlueDark, label: 'Alert\nInstantly'),
        (icon: Icons.verified_user_rounded, color: AppColors.safeGreen, label: 'Stay\nSafe'),
      ],
    ),
    (
      title: 'Distraction Shield',
      subtitle: 'Real-time head pose alerts when\nyour attention leaves the lane.',
      status: MonitoringStatus.distracted,
      features: [
        (icon: Icons.face_retouching_natural_rounded, color: AppColors.warningAmber, label: 'Head Pose\nTracking'),
        (icon: Icons.center_focus_strong_rounded, color: AppColors.primaryBlue, label: 'Lane\nFocus'),
        (icon: Icons.volume_up_rounded, color: AppColors.primaryBlueDark, label: 'Voice\nWarning'),
      ],
    ),
    (
      title: 'Instant Accident SOS',
      subtitle: '10-second smart countdown shares\nyour location with loved ones.',
      status: MonitoringStatus.normal,
      features: [
        (icon: Icons.sensors_rounded, color: AppColors.dangerRed, label: 'Impact\nSensor'),
        (icon: Icons.timer_outlined, color: AppColors.primaryBlue, label: '10s Smart\nCountdown'),
        (icon: Icons.share_location_rounded, color: AppColors.safeGreen, label: 'Live GPS\nAlert'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_pageIndex];

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
            child: Column(
              children: [
                // Top Page Indicators (centered)
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      _slides.length,
                      (idx) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3.5),
                        width: idx == _pageIndex ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: idx == _pageIndex
                              ? AppColors.primaryBlue
                              : AppColors.primaryBlue.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyDark,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  slide.subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppColors.navyMuted,
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cardHeight = (constraints.maxHeight - 36).clamp(240.0, 295.0);
                      return Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Subtle Soft Blue ambient glow anchoring the hero frame
                            Container(
                              width: 280,
                              height: cardHeight * 0.86,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(40),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryBlue.withValues(alpha: 0.14),
                                    blurRadius: 48,
                                    spreadRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                            DriverFaceMonitorCard(
                              status: slide.status,
                              height: cardHeight,
                              showStatusPill: true,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                // 3 Slide-specific feature highlights card
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: slide.features
                        .map(
                          (f) => _OnboardingFeatureItem(
                            icon: f.icon,
                            color: f.color,
                            label: f.label,
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: AppColors.primaryBlue.withValues(alpha: 0.22),
                          ),
                          boxShadow: AppColors.softCardShadow,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: widget.onDone,
                            borderRadius: BorderRadius.circular(26),
                            child: const Center(
                              child: Text(
                                'Skip',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navyMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: PrimaryGradientButton(
                        label: _pageIndex < _slides.length - 1 ? 'Next' : 'Get Started',
                        trailingArrow: true,
                        fontSize: 17.5,
                        arrowSize: 22,
                        arrowSpacing: 14,
                        onPressed: () {
                          if (_pageIndex < _slides.length - 1) {
                            setState(() => _pageIndex++);
                          } else {
                            widget.onDone();
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingFeatureItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _OnboardingFeatureItem({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color, color.withValues(alpha: 0.78)],
            ),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.24),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 23),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: AppColors.navyDark,
          ),
        ),
      ],
    );
  }
}

/// 02 - Login & Sign Up Screen (Image 1 Screen #3 + Full Sign Up Flow)
class AuthScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onForgotPassword;
  final VoidCallback onLoginSuccess;
  final VoidCallback onStartSetupWizard;

  const AuthScreen({
    super.key,
    required this.appState,
    required this.onForgotPassword,
    required this.onLoginSuccess,
    required this.onStartSetupWizard,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _useEmail = false;
  bool _otpSent = false;
  bool _isLoading = false;
  String? _statusError;
  String _countryFlag = '🇮🇳';
  String _countryCode = '+91';

  static const _countryOptions = [
    (flag: '🇮🇳', code: '+91', name: 'India'),
    (flag: '🇺🇸', code: '+1', name: 'USA'),
    (flag: '🇬🇧', code: '+44', name: 'UK'),
    (flag: '🇦🇪', code: '+971', name: 'UAE'),
    (flag: '🇸🇬', code: '+65', name: 'Singapore'),
    (flag: '🇦🇺', code: '+61', name: 'Australia'),
  ];

  final _contactCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  @override
  void dispose() {
    _contactCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  String get _formattedContact {
    final raw = _contactCtrl.text.trim();
    if (_useEmail) return raw;
    return raw.startsWith('+') ? raw : '$_countryCode $raw';
  }

  Future<void> _sendOtpOrContinue() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _statusError = null;
    });
    final res = _useEmail
        ? await widget.appState.requestEmailOtp(email: _formattedContact)
        : await widget.appState.requestWhatsAppOtp(
            mobileNumber: _formattedContact,
          );
    if (!mounted) return;
    if (res.sent) {
      setState(() {
        _isLoading = false;
        _otpSent = true;
        _otpCtrl.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF065F46),
          content: Text(res.message),
        ),
      );
    } else {
      setState(() {
        _isLoading = false;
        _statusError = res.message;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerRed,
          content: Text(res.message),
        ),
      );
    }
  }

  Future<void> _verifyAndSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _statusError = null;
    });
    final res = _useEmail
        ? await widget.appState.verifyEmailOtpAndSignIn(
            email: _formattedContact,
            otpCode: _otpCtrl.text.trim(),
          )
        : await widget.appState.verifyWhatsAppOtpAndSignIn(
            mobileNumber: _formattedContact,
            otpCode: _otpCtrl.text.trim(),
          );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!res.ok) {
      setState(() => _statusError = res.message);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerRed,
          content: Text(res.message),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF065F46),
        content: Text(res.message),
      ),
    );

    if (res.needsProfileSetup) {
      widget.onStartSetupWizard();
    } else {
      widget.onLoginSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            color: Colors.white,
          ),
          Positioned(
            top: 0,
            left: 0,
            child: SizedBox(
              width: 215,
              height: 155,
              child: CustomPaint(painter: _TopLeftWavePainter()),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 155,
            child: IgnorePointer(
              child: CustomPaint(painter: _HighwayFooterPainter()),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final topGap = (constraints.maxHeight * 0.06).clamp(22.0, 48.0);
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          SizedBox(height: topGap),
                          Image.asset(
                            'assets/images/driveguard_logo_transparent.png',
                            width: 215,
                            height: 112,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _useEmail ? 'Email OTP Login' : 'WhatsApp OTP Login',
                            style: const TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _useEmail
                                ? 'Receive a 6-digit OTP on your email,\nthen enter and save your driver details.'
                                : 'Receive a 6-digit OTP on WhatsApp,\nthen enter and save your driver details.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Segmented Switcher: WhatsApp | Email
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 260),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlue.withValues(alpha: 0.09),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => setState(() {
                                          _useEmail = false;
                                          _otpSent = false;
                                          _statusError = null;
                                          _contactCtrl.clear();
                                          _otpCtrl.clear();
                                        }),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          decoration: BoxDecoration(
                                            color: !_useEmail ? Colors.white : Colors.transparent,
                                            borderRadius: BorderRadius.circular(20),
                                            boxShadow: !_useEmail ? AppColors.softCardShadow : null,
                                          ),
                                          child: Center(
                                            child: Text(
                                              'WhatsApp',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: !_useEmail ? FontWeight.w800 : FontWeight.w600,
                                                color: !_useEmail ? const Color(0xFF16A34A) : AppColors.navyMuted,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => setState(() {
                                          _useEmail = true;
                                          _otpSent = false;
                                          _statusError = null;
                                          _contactCtrl.clear();
                                          _otpCtrl.clear();
                                        }),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          decoration: BoxDecoration(
                                            color: _useEmail ? Colors.white : Colors.transparent,
                                            borderRadius: BorderRadius.circular(20),
                                            boxShadow: _useEmail ? AppColors.softCardShadow : null,
                                          ),
                                          child: Center(
                                            child: Text(
                                              'Email',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: _useEmail ? FontWeight.w800 : FontWeight.w600,
                                                color: _useEmail ? AppColors.primaryBlue : AppColors.navyMuted,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Input Field: Email or WhatsApp Mobile Number
                          if (_useEmail)
                            _CleanPillInput(
                              controller: _contactCtrl,
                              hintText: 'Enter your email address',
                              icon: Icons.mail_outline_rounded,
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) {
                                final val = (v ?? '').trim();
                                if (!val.contains('@') || !val.contains('.')) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            )
                          else
                            _PhonePillInput(
                              controller: _contactCtrl,
                              flag: _countryFlag,
                              countryCode: _countryCode,
                              countryOptions: _countryOptions,
                              onCountryChanged: (flag, code) {
                                setState(() {
                                  _countryFlag = flag;
                                  _countryCode = code;
                                  _otpSent = false;
                                });
                              },
                              validator: (v) {
                                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                                if (digits.length < 7) {
                                  return 'Enter your WhatsApp mobile number';
                                }
                                return null;
                              },
                            ),

                          // 4-Box OTP Verification (shown after tapping Send OTP)
                          if (_otpSent) ...[
                            const SizedBox(height: 22),
                            _OtpBoxesInput(
                              controller: _otpCtrl,
                              onResend: _sendOtpOrContinue,
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _isLoading
                                    ? null
                                    : () => setState(() {
                                          _otpSent = false;
                                          _otpCtrl.clear();
                                          _statusError = null;
                                        }),
                                child: Text(
                                  _useEmail
                                      ? 'Change Email Address'
                                      : 'Change WhatsApp Number',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navyMuted,
                                  ),
                                ),
                              ),
                            ),
                          ],

                          if (_statusError != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.dangerRed.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                _statusError!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.dangerRed,
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 26),

                          Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: _otpSent ? 290 : 255,
                              ),
                              child: _PillArrowButton(
                                label: _otpSent
                                    ? (_useEmail
                                        ? 'Verify Email OTP'
                                        : 'Verify WhatsApp OTP')
                                    : (_useEmail
                                        ? 'Send Email OTP'
                                        : 'Send WhatsApp OTP'),
                                isLoading: _isLoading,
                                onPressed:
                                    _otpSent ? _verifyAndSubmit : _sendOtpOrContinue,
                              ),
                            ),
                          ),
                          const SizedBox(height: 130),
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

class _CleanPillInput extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _CleanPillInput({
    required this.controller,
    required this.hintText,
    required this.icon,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        color: AppColors.navyDark,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          fontSize: 14.5,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w400,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.96),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 14, right: 10),
          child: Icon(icon, color: AppColors.navyMuted, size: 21),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 24),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.dangerRed, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.dangerRed, width: 1.5),
        ),
      ),
    );
  }
}

class _OtpBoxesInput extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onResend;

  const _OtpBoxesInput({
    required this.controller,
    required this.onResend,
  });

  @override
  State<_OtpBoxesInput> createState() => _OtpBoxesInputState();
}

class _OtpBoxesInputState extends State<_OtpBoxesInput> {
  late final List<TextEditingController> _digitCtrls;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    final initial = widget.controller.text.trim();
    _digitCtrls = List.generate(
      4,
      (i) => TextEditingController(text: i < initial.length ? initial[i] : ''),
    );
    _focusNodes = List.generate(4, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final c in _digitCtrls) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _syncToMainController(FormFieldState<String> field) {
    final combined = _digitCtrls.map((c) => c.text).join();
    widget.controller.text = combined;
    field.didChange(combined);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: widget.controller.text,
      validator: (v) {
        final code = (v ?? widget.controller.text).trim();
        if (code.length < 4) return 'Enter all 4 OTP digits';
        return null;
      },
      builder: (field) {
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (idx) {
                return Container(
                  width: 54,
                  height: 56,
                  margin: EdgeInsets.only(right: idx < 3 ? 12 : 0),
                  child: TextField(
                    controller: _digitCtrls[idx],
                    focusNode: _focusNodes[idx],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    maxLength: 1,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyDark,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: field.hasError
                              ? AppColors.dangerRed
                              : const Color(0xFFCBD5E1),
                          width: 1.3,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.primaryBlue,
                          width: 1.8,
                        ),
                      ),
                    ),
                    onChanged: (val) {
                      if (val.isNotEmpty && idx < 3) {
                        _focusNodes[idx + 1].requestFocus();
                      } else if (val.isEmpty && idx > 0) {
                        _focusNodes[idx - 1].requestFocus();
                      }
                      _syncToMainController(field);
                    },
                  ),
                );
              }),
            ),
            if (field.hasError) ...[
              const SizedBox(height: 6),
              Text(
                field.errorText ?? '',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.dangerRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Demo OTP: 4829  •  ',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                GestureDetector(
                  onTap: widget.onResend,
                  child: const Text(
                    'Resend OTP',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _AuthModeTab extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _AuthModeTab({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isActive ? AppColors.softCardShadow : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
              color: isActive ? AppColors.primaryBlue : AppColors.navyMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _PhonePillInput extends StatelessWidget {
  final TextEditingController controller;
  final String flag;
  final String countryCode;
  final List<({String flag, String code, String name})> countryOptions;
  final void Function(String flag, String code) onCountryChanged;
  final String? Function(String?)? validator;

  const _PhonePillInput({
    required this.controller,
    required this.flag,
    required this.countryCode,
    required this.countryOptions,
    required this.onCountryChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.phone,
      validator: validator,
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        color: AppColors.navyDark,
      ),
      decoration: InputDecoration(
        hintText: 'Enter WhatsApp number',
        hintStyle: const TextStyle(
          fontSize: 14.5,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w400,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.96),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        prefixIcon: PopupMenuButton<({String flag, String code, String name})>(
          tooltip: 'Select Country Code',
          onSelected: (item) => onCountryChanged(item.flag, item.code),
          itemBuilder: (context) => countryOptions
              .map(
                (opt) => PopupMenuItem(
                  value: opt,
                  child: Row(
                    children: [
                      Text(opt.flag, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Text(
                        '${opt.name} (${opt.code})',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navyDark,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Padding(
            padding: const EdgeInsets.only(left: 14, right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(flag, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 6),
                Text(
                  countryCode,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyDark,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppColors.navyMuted,
                ),
                const SizedBox(width: 8),
                Container(
                  width: 1,
                  height: 22,
                  color: const Color(0xFFCBD5E1),
                ),
                const SizedBox(width: 6),
              ],
            ),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.dangerRed, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.dangerRed, width: 1.5),
        ),
      ),
    );
  }
}

class _PillArrowButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const _PillArrowButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [AppColors.primaryBlue, AppColors.primaryBlueDark],
        ),
        borderRadius: BorderRadius.circular(29),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.30),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(29),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _TopLeftWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final outerPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFBFDBFE), Color(0xFFEFF6FF)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final outerPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.14,
        size.width * 0.56,
        size.height * 0.44,
        size.width * 0.34,
        size.height * 0.62,
      )
      ..cubicTo(
        size.width * 0.18,
        size.height * 0.75,
        size.width * 0.06,
        size.height * 0.88,
        0,
        size.height,
      )
      ..close();
    canvas.drawPath(outerPath, outerPaint);

    final innerPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1E78F0), Color(0xFF60A5FA)],
      ).createShader(Rect.fromLTWH(0, 0, size.width * 0.7, size.height * 0.7));

    final innerPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.68, 0)
      ..cubicTo(
        size.width * 0.46,
        size.height * 0.24,
        size.width * 0.28,
        size.height * 0.46,
        0,
        size.height * 0.66,
      )
      ..close();
    canvas.drawPath(innerPath, innerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HighwayFooterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft sky mist behind skyline
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00FFFFFF), Color(0xFFF0F7FF), Color(0xFFE0EEFF)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Distant city skyline silhouette in soft pale blue
    final skylinePaint = Paint()..color = const Color(0xFFD6E6FB);
    final buildings = [
      Rect.fromLTWH(w * 0.25, h * 0.34, 12, h * 0.34),
      Rect.fromLTWH(w * 0.29, h * 0.24, 16, h * 0.44),
      Rect.fromLTWH(w * 0.34, h * 0.30, 12, h * 0.38),
      Rect.fromLTWH(w * 0.38, h * 0.19, 18, h * 0.49),
      Rect.fromLTWH(w * 0.44, h * 0.27, 14, h * 0.41),
      Rect.fromLTWH(w * 0.49, h * 0.15, 20, h * 0.53),
      Rect.fromLTWH(w * 0.55, h * 0.25, 16, h * 0.43),
      Rect.fromLTWH(w * 0.60, h * 0.18, 18, h * 0.50),
      Rect.fromLTWH(w * 0.66, h * 0.28, 14, h * 0.40),
      Rect.fromLTWH(w * 0.71, h * 0.22, 16, h * 0.46),
    ];
    for (final b in buildings) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(b, topLeft: const Radius.circular(2), topRight: const Radius.circular(2)),
        skylinePaint,
      );
    }

    // Soft rolling hills behind the S-curve road
    final hillLeft = Path()
      ..moveTo(0, h * 0.52)
      ..quadraticBezierTo(w * 0.20, h * 0.42, w * 0.52, h * 0.56)
      ..lineTo(w * 0.52, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillLeft, Paint()..color = const Color(0xFFBFDBFE).withValues(alpha: 0.65));

    final hillRight = Path()
      ..moveTo(w * 0.42, h * 0.58)
      ..quadraticBezierTo(w * 0.78, h * 0.30, w, h * 0.34)
      ..lineTo(w, h)
      ..lineTo(w * 0.42, h)
      ..close();
    canvas.drawPath(hillRight, Paint()..color = const Color(0xFF93C5FD).withValues(alpha: 0.48));

    // Lush Soft Blue tree/bush clusters on left & right banks
    final bushLight = Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.85);
    final bushMid = Paint()..color = const Color(0xFF2563EB).withValues(alpha: 0.88);
    final bushDark = Paint()..color = const Color(0xFF1E40AF).withValues(alpha: 0.90);

    for (final puff in [
      (Offset(w * 0.03, h * 0.56), 20.0, bushMid),
      (Offset(w * 0.09, h * 0.51), 24.0, bushLight),
      (Offset(w * 0.16, h * 0.55), 18.0, bushMid),
      (Offset(w * 0.22, h * 0.59), 13.0, bushDark),
      (Offset(w * 0.07, h * 0.58), 16.0, bushDark),
      (Offset(w * 0.80, h * 0.52), 14.0, bushMid),
      (Offset(w * 0.86, h * 0.46), 20.0, bushLight),
      (Offset(w * 0.93, h * 0.42), 25.0, bushMid),
      (Offset(w * 0.99, h * 0.46), 22.0, bushDark),
      (Offset(w * 0.90, h * 0.51), 16.0, bushDark),
    ]) {
      canvas.drawCircle(puff.$1, puff.$2, puff.$3);
    }

    // Sweeping S-curve highway in Deep Navy / Slate Blue matching reference
    final roadPath = Path()
      ..moveTo(0, h * 0.78)
      ..cubicTo(w * 0.34, h * 0.74, w * 0.62, h * 0.66, w * 0.54, h * 0.56)
      ..lineTo(w * 0.61, h * 0.56)
      ..cubicTo(w * 0.76, h * 0.64, w * 0.98, h * 0.74, w * 0.94, h)
      ..lineTo(0, h)
      ..close();

    final roadPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF284B78), Color(0xFF0F223D)],
      ).createShader(Rect.fromLTWH(0, h * 0.56, w, h * 0.44));
    canvas.drawPath(roadPath, roadPaint);

    // Crisp white shoulder lines
    final edgePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    final leftEdge = Path()
      ..moveTo(0, h * 0.78)
      ..cubicTo(w * 0.34, h * 0.74, w * 0.62, h * 0.66, w * 0.54, h * 0.56);
    canvas.drawPath(leftEdge, edgePaint);

    final rightEdge = Path()
      ..moveTo(w * 0.61, h * 0.56)
      ..cubicTo(w * 0.76, h * 0.64, w * 0.94, h * 0.74, w * 0.85, h);
    canvas.drawPath(rightEdge, edgePaint);

    // Dashed center lane markers following the S-curve
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.94)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    final centerCurve = Path()
      ..moveTo(w * 0.30, h)
      ..cubicTo(w * 0.54, h * 0.83, w * 0.70, h * 0.67, w * 0.57, h * 0.56);
    for (final metric in centerCurve.computeMetrics()) {
      double dist = 10;
      while (dist < metric.length - 8) {
        final seg = metric.extractPath(dist, dist + 15);
        canvas.drawPath(seg, dashPaint);
        dist += 28;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 03 - Forgot Password Screen
class ForgotPasswordScreen extends StatefulWidget {
  final VoidCallback onBack;

  const ForgotPasswordScreen({super.key, required this.onBack});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _isSending = false;
  bool _isSent = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSending = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _isSent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isSent ? Icons.mark_email_read_rounded : Icons.lock_reset_rounded,
                      size: 36,
                      color: _isSent ? AppColors.safeGreen : AppColors.primaryBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    _isSent ? 'Recovery Link Sent!' : 'Forgot Password?',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyDark,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    _isSent
                        ? 'We sent a simulated password reset link to\n${_emailCtrl.text}'
                        : 'Enter your registered email address to receive\na password recovery link.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                if (!_isSent)
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: 'Registered Email Address',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                          validator: (v) => (v == null || !v.contains('@'))
                              ? 'Enter a valid email address'
                              : null,
                        ),
                        const SizedBox(height: 20),
                        PrimaryGradientButton(
                          label: 'Send Reset Link',
                          isLoading: _isSending,
                          onPressed: _sendReset,
                        ),
                      ],
                    ),
                  )
                else
                  GlassCard(
                    gradient: AppColors.safeBannerGradient,
                    child: Column(
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.check_circle_rounded, color: AppColors.safeGreen),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Reset instructions dispatched (Simulated Demo State).',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppColors.navyDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        PrimaryGradientButton(
                          label: 'Back to Sign In',
                          onPressed: widget.onBack,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

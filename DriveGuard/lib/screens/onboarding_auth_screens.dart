import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// 01 - Splash Screen (Image 1 Screen #1)
class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 2),
              const DriveSafeLogo(
                size: 88,
                showTitle: true,
                showTagline: true,
                tagline: 'Drive Smart. Stay Safe.',
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: AppColors.softCardShadow,
                    border: Border.all(color: Colors.white, width: 2.5),
                  ),
                  child: const CarHeroBanner(
                    height: 215,
                    borderRadius: BorderRadius.all(Radius.circular(24)),
                  ),
                ),
              ),
              const Spacer(flex: 2),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.safeGreen),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Loading your safety companion...',
                style: TextStyle(
                  color: AppColors.navyMuted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  _timer?.cancel();
                  widget.onFinished();
                },
                child: const Text(
                  'Tap to Continue →',
                  style: TextStyle(
                    color: AppColors.primaryBlue,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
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
    ),
    (
      title: 'Distraction Shield',
      subtitle: 'Real-time head pose alerts when\nyour attention leaves the lane.',
      status: MonitoringStatus.distracted,
    ),
    (
      title: 'Instant Accident SOS',
      subtitle: '10-second smart countdown shares\nyour location with loved ones.',
      status: MonitoringStatus.normal,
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
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            child: Column(
              children: [
                // Top Page Indicators & Skip pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 58),
                    Row(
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
                    InkWell(
                      onTap: widget.onDone,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: AppColors.softCardShadow,
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navyMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 25,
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
                const SizedBox(height: 22),
                Expanded(
                  child: Center(
                    child: DriverFaceMonitorCard(
                      status: slide.status,
                      height: 250,
                      showStatusPill: true,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // 3 Feature highlights card matching Image 1 Screen #2
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: const [
                      _OnboardingFeatureItem(
                        icon: Icons.visibility_rounded,
                        color: AppColors.primaryBlue,
                        label: 'Drowsiness\nDetection',
                      ),
                      _OnboardingFeatureItem(
                        icon: Icons.notifications_active_rounded,
                        color: AppColors.primaryBlueDark,
                        label: 'Alert\nInstantly',
                      ),
                      _OnboardingFeatureItem(
                        icon: Icons.verified_user_rounded,
                        color: AppColors.safeGreen,
                        label: 'Stay\nSafe',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                PrimaryGradientButton(
                  label: _pageIndex < _slides.length - 1 ? 'Next' : 'Get Started',
                  trailingArrow: true,
                  onPressed: () {
                    if (_pageIndex < _slides.length - 1) {
                      setState(() => _pageIndex++);
                    } else {
                      widget.onDone();
                    }
                  },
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
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 22),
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
  bool _isSignUp = false;
  bool _useEmailOtp = false;
  bool _otpSent = false;
  bool _isLoading = false;

  final _nameCtrl = TextEditingController(text: 'Ranjith Kumar');
  final _emailCtrl = TextEditingController(text: 'ranjith.kumar@driveguard.ai');
  final _mobileCtrl = TextEditingController(text: '+91 98765 43210');
  final _otpCtrl = TextEditingController(text: '4829');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _mobileCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _otpSent = true;
      _otpCtrl.text = '4829';
    });
    final target = (!_isSignUp && !_useEmailOtp)
        ? _mobileCtrl.text.trim()
        : (_isSignUp ? _mobileCtrl.text.trim() : _emailCtrl.text.trim());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('OTP 4829 sent to $target (Demo)')),
    );
  }

  Future<void> _verifyAndSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (_isSignUp) {
      widget.appState.signUp(
        fullName: _nameCtrl.text,
        email: _emailCtrl.text,
        mobile: _mobileCtrl.text,
      );
      widget.onStartSetupWizard();
    } else {
      widget.appState.signIn(
        email: _useEmailOtp ? _emailCtrl.text : '',
        mobile: _useEmailOtp ? '' : _mobileCtrl.text,
      );
      widget.onLoginSuccess();
    }
  }

  void _quickSocialSignIn(String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Connected with $provider (Demo)')),
    );
    widget.appState.signIn(email: _emailCtrl.text);
    widget.onLoginSuccess();
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = _isSignUp
        ? 'Create your account with phone & email'
        : (_useEmailOtp
            ? 'Enter your email ID to get a quick OTP'
            : 'Enter your phone number to get an OTP');

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const SizedBox(height: 6),
                  const DriveSafeLogo(size: 74, showTitle: false),
                  const SizedBox(height: 16),
                  Text(
                    _isSignUp ? 'Create Account' : 'Welcome Back!',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyDark,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // New User Sign Up: Name + Phone Number + Email ID
                  if (_isSignUp) ...[
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline_rounded, color: AppColors.navyMuted),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _mobileCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        hintText: 'Phone Number',
                        prefixIcon: Icon(Icons.phone_outlined, color: AppColors.navyMuted),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().length < 8) ? 'Enter valid phone number' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'Email ID',
                        prefixIcon: Icon(Icons.mail_outline_rounded, color: AppColors.navyMuted),
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Enter a valid email ID'
                          : null,
                    ),
                  ]
                  // Returning User Sign In: Phone Number OR Email ID only (No Password!)
                  else if (!_useEmailOtp) ...[
                    TextFormField(
                      controller: _mobileCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        hintText: 'Phone Number (+91 98765 43210)',
                        prefixIcon: Icon(Icons.phone_android_rounded, color: AppColors.primaryBlue),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().length < 8) ? 'Enter valid phone number' : null,
                    ),
                  ] else ...[
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'Email ID (no password needed)',
                        prefixIcon: Icon(Icons.mail_outline_rounded, color: AppColors.primaryBlue),
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Enter a valid email ID'
                          : null,
                    ),
                  ],

                  // OTP Verification Box once OTP is sent
                  if (_otpSent) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _otpCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Enter 4-digit OTP (Demo: 4829)',
                        prefixIcon: const Icon(Icons.verified_user_outlined, color: AppColors.safeGreen),
                        suffixIcon: TextButton(
                          onPressed: _sendOtp,
                          child: const Text(
                            'Resend',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().length < 4) ? 'Enter 4-digit OTP' : null,
                    ),
                  ],

                  const SizedBox(height: 16),
                  PrimaryGradientButton(
                    label: _otpSent
                        ? (_isSignUp ? 'Verify & Create Account' : 'Verify OTP & Sign In')
                        : 'Send OTP',
                    isLoading: _isLoading,
                    onPressed: _otpSent ? _verifyAndSubmit : _sendOtp,
                  ),

                  if (!_isSignUp) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.blueGrey.withValues(alpha: 0.2))),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or continue with',
                            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.blueGrey.withValues(alpha: 0.2))),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _AuthOptionPill(
                      leading: const Text(
                        'G',
                        style: TextStyle(
                          color: Color(0xFFEA4335),
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                      label: 'Continue with Google',
                      onTap: () => _quickSocialSignIn('Google Account'),
                    ),
                    const SizedBox(height: 10),
                    _AuthOptionPill(
                      leading: const Icon(Icons.apple_rounded, color: AppColors.navyDark, size: 22),
                      label: 'Continue with Apple',
                      onTap: () => _quickSocialSignIn('Apple ID'),
                    ),
                    const SizedBox(height: 10),
                    _AuthOptionPill(
                      leading: Icon(
                        _useEmailOtp ? Icons.phone_android_rounded : Icons.mail_outline_rounded,
                        color: AppColors.primaryBlue,
                        size: 20,
                      ),
                      label: _useEmailOtp ? 'Use Phone Number (OTP)' : 'Continue with Email ID (OTP)',
                      onTap: () => setState(() {
                        _useEmailOtp = !_useEmailOtp;
                        _otpSent = false;
                      }),
                    ),
                  ],

                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _isSignUp ? 'Already have an account? ' : "Don't have an account? ",
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.navyMuted,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() {
                          _isSignUp = !_isSignUp;
                          _otpSent = false;
                        }),
                        child: Text(
                          _isSignUp ? 'Sign In' : 'Sign Up',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthOptionPill extends StatelessWidget {
  final Widget leading;
  final String label;
  final VoidCallback onTap;

  const _AuthOptionPill({
    required this.leading,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderBlueGrey),
          boxShadow: AppColors.softCardShadow,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            leading,
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navyDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
  final _emailCtrl = TextEditingController(text: 'ranjith.kumar@driveguard.ai');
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

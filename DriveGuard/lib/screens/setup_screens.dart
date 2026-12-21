import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/vision_bridge.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Live InputFormatter that forces every letter in Vehicle Registration Number to UPPERCASE
/// as the user types (e.g. `tn09dk4582` -> `TN09DK4582` / `TN 09 DK 4582`), disallowing lowercase & invalid symbols.
class _UpperCaseIndianRtoFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cleaned = newValue.text
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9 ]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
    return TextEditingValue(
      text: cleaned,
      selection: TextSelection.collapsed(offset: cleaned.length),
    );
  }
}

/// Validates an authentic Indian RTO or Bharat (BH) Series Vehicle Registration Number.
/// Returns `null` if valid, or a clear user-facing error message if invalid.
String? _validateIndianVehicleRegistration(String? raw) {
  final compact = (raw ?? '').toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  if (compact.isEmpty) {
    return 'Enter vehicle registration number (e.g. TN 09 AB 1234)';
  }
  const validStates = <String>{
    'AN', 'AP', 'AR', 'AS', 'BR', 'CG', 'CH', 'DD', 'DL', 'DN', 'GA', 'GJ',
    'HP', 'HR', 'JH', 'JK', 'KA', 'KL', 'LA', 'LD', 'MH', 'ML', 'MN', 'MP',
    'MZ', 'NL', 'OD', 'OR', 'PB', 'PY', 'RJ', 'SK', 'TN', 'TR', 'TS', 'TG',
    'UK', 'UP', 'WB',
  };

  // Bharat Series: 24 BH 1234 AA
  final bhMatch = RegExp(r'^(\d{2})BH(\d{4})([A-Z]{1,2})$').firstMatch(compact);
  if (bhMatch != null) {
    if (bhMatch.group(2) == '0000') {
      return 'Registration digits cannot be 0000';
    }
    return null;
  }

  // Official State RTO Format: [STATE 2A][RTO 1-2D][SERIES 1-3A][NUM 4D]
  final rtoMatch =
      RegExp(r'^([A-Z]{2})(\d{1,2})([A-Z]{1,3})(\d{4})$').firstMatch(compact);
  if (rtoMatch == null) {
    return 'Invalid Registration No.! Use CAPS RTO format (e.g. TN 09 AB 1234)';
  }
  final state = rtoMatch.group(1)!;
  final district = int.tryParse(rtoMatch.group(2)!) ?? 0;
  final num4 = rtoMatch.group(4)!;
  if (!validStates.contains(state)) {
    return '"$state" is not a valid Indian State RTO code (e.g. TN, KA, KL, DL)';
  }
  if (district <= 0) {
    return 'District RTO code cannot be 00 (e.g. TN 09 AB 1234)';
  }
  if (num4 == '0000') {
    return 'Last 4 digits must be between 0001 and 9999';
  }
  return null;
}

/// 04 - User Details & Vehicle Setup Screen
class UserDetailsSetupScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback? onSwitchAccount;
  final bool isEditMode;

  const UserDetailsSetupScreen({
    super.key,
    required this.appState,
    required this.onNext,
    this.onBack,
    this.onSwitchAccount,
    this.isEditMode = false,
  });

  @override
  State<UserDetailsSetupScreen> createState() => _UserDetailsSetupScreenState();
}

class _UserDetailsSetupScreenState extends State<UserDetailsSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _regCtrl;
  late final TextEditingController _modelCtrl;
  late String _vehicleType;
  late int _avatarIndex;
  bool _obscurePw = true;

  static const _vehicleTypes = [
    'Electric Sedan',
    'SUV / Crossover',
    'Hatchback',
    'Commercial Cab',
    'Heavy Fleet Truck',
  ];

  static const _avatarColors = [
    Color(0xFF1E78F0),
    Color(0xFF10B981),
    Color(0xFF6366F1),
    Color(0xFF0EA5E9),
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.appState.profile;
    _nameCtrl = TextEditingController(text: p.fullName);
    _mobileCtrl = TextEditingController(text: p.mobile);
    _emailCtrl = TextEditingController(text: p.email);
    _passwordCtrl = TextEditingController();
    _regCtrl = TextEditingController(text: p.vehicleNumber.toUpperCase());
    _modelCtrl = TextEditingController(text: p.vehicleModel);
    _vehicleType = _vehicleTypes.contains(p.vehicleType) ? p.vehicleType : _vehicleTypes.first;
    _avatarIndex = p.avatarIndex;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _regCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  bool _isSaving = false;

  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final res = await widget.appState.updateProfile(
      fullName: _nameCtrl.text.trim(),
      mobile: _mobileCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text.trim().isEmpty
          ? null
          : _passwordCtrl.text.trim(),
      vehicleType: _vehicleType,
      vehicleNumber: _regCtrl.text.trim().toUpperCase(),
      vehicleModel: _modelCtrl.text.trim(),
      avatarIndex: _avatarIndex,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerRed,
          content: Text(res.error ?? 'Could not save driver profile.'),
        ),
      );
      return;
    }
    _regCtrl.text = widget.appState.profile.vehicleNumber;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF065F46),
        content: Text('Driver & Vehicle details verified and saved!'),
      ),
    );
    widget.onNext();
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
      prefixIcon: Icon(icon, color: AppColors.navyMuted, size: 20),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFDCE5F2), width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.dangerRed, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.dangerRed, width: 1.5),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppColors.navyMuted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    if (widget.onBack != null)
                      IconButton(
                        onPressed: widget.onBack,
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    else if (widget.onSwitchAccount != null)
                      IconButton(
                        tooltip: 'Switch Account / Log Out',
                        onPressed: () {
                          showDialog<void>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Switch Account?'),
                              content: const Text(
                                'Do you want to log out and sign in with a different WhatsApp or Email account?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Stay Here'),
                                ),
                                FilledButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    widget.onSwitchAccount!();
                                  },
                                  child: const Text('Log Out'),
                                ),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.logout_rounded,
                          size: 20,
                          color: AppColors.navyMuted,
                        ),
                      )
                    else
                      const SizedBox(width: 48),
                    Expanded(
                      child: Text(
                        widget.isEditMode ? 'Edit Driver Profile' : 'Driver Profile Setup',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                    ),
                    if (!widget.isEditMode)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Step 1/3',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Profile Photo Selector
                        Center(
                          child: Column(
                            children: [
                              Stack(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                      boxShadow: [
                                        BoxShadow(
                                          color: _avatarColors[_avatarIndex % _avatarColors.length]
                                              .withValues(alpha: 0.28),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: CircleAvatar(
                                      radius: 40,
                                      backgroundColor:
                                          _avatarColors[_avatarIndex % _avatarColors.length],
                                      child: Text(
                                        _nameCtrl.text.trim().isNotEmpty
                                            ? _nameCtrl.text.trim()[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _avatarIndex = (_avatarIndex + 1) % _avatarColors.length;
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          boxShadow: AppColors.softCardShadow,
                                        ),
                                        child: const Icon(
                                          Icons.camera_alt_rounded,
                                          size: 16,
                                          color: AppColors.primaryBlue,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Tap camera icon to switch avatar badge',
                                style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Personal Information',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyDark,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                _fieldLabel('Full Name'),
                              TextFormField(
                                controller: _nameCtrl,
                                autofillHints: const [AutofillHints.name],
                                onChanged: (_) => setState(() {}),
                                decoration: _fieldDecoration(
                                  hint: 'Enter full name',
                                  icon: Icons.person_outline_rounded,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().length < 2) ? 'Required' : null,
                              ),
                              const SizedBox(height: 14),
                              _fieldLabel('Mobile Number'),
                              TextFormField(
                                controller: _mobileCtrl,
                                keyboardType: TextInputType.phone,
                                autofillHints: const [AutofillHints.telephoneNumber],
                                decoration: _fieldDecoration(
                                  hint: '+91 98765 43210',
                                  icon: Icons.phone_outlined,
                                ),
                                validator: (v) => (v == null || v.trim().length < 8)
                                    ? 'Enter valid mobile'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                              _fieldLabel('Email Address (Optional)'),
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                decoration: _fieldDecoration(
                                  hint: 'name@example.com',
                                  icon: Icons.email_outlined,
                                ),
                                validator: (v) {
                                  final val = (v ?? '').trim();
                                  if (val.isEmpty) return null;
                                  return !val.contains('@') ? 'Enter valid email' : null;
                                },
                              ),
                              const SizedBox(height: 14),
                              _fieldLabel(
                                widget.isEditMode
                                    ? 'New Password (Optional — leave blank to keep current)'
                                    : 'Create Account Password (min 6 chars)',
                              ),
                              TextFormField(
                                controller: _passwordCtrl,
                                obscureText: _obscurePw,
                                autofillHints: const [AutofillHints.newPassword],
                                decoration: _fieldDecoration(
                                  hint: widget.isEditMode
                                      ? 'Leave blank to keep existing password'
                                      : 'Set password for direct login',
                                  icon: Icons.lock_outline_rounded,
                                ).copyWith(
                                  suffixIcon: IconButton(
                                    onPressed: () =>
                                        setState(() => _obscurePw = !_obscurePw),
                                    icon: Icon(
                                      _obscurePw
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 19,
                                      color: AppColors.navyMuted,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  final val = (v ?? '').trim();
                                  if (widget.isEditMode && val.isEmpty) {
                                    return null;
                                  }
                                  if (!widget.isEditMode && val.isEmpty) {
                                    return null;
                                  }
                                  if (val.length < 6) {
                                    return 'Password must be at least 6 characters';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Vehicle Information',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyDark,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('Vehicle Type'),
                              DropdownButtonFormField<String>(
                                initialValue: _vehicleType,
                                decoration: _fieldDecoration(
                                  hint: 'Select vehicle type',
                                  icon: Icons.directions_car_outlined,
                                ),
                                items: _vehicleTypes
                                    .map((vt) => DropdownMenuItem(value: vt, child: Text(vt)))
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _vehicleType = val);
                                },
                              ),
                              const SizedBox(height: 14),
                              _fieldLabel('Vehicle Make & Model'),
                              TextFormField(
                                controller: _modelCtrl,
                                decoration: _fieldDecoration(
                                  hint: 'e.g. Hyundai Ioniq 5',
                                  icon: Icons.electric_car_outlined,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty) ? 'Enter vehicle model' : null,
                              ),
                              const SizedBox(height: 14),
                              _fieldLabel('Vehicle Registration Number (CAPS RTO Format)'),
                              TextFormField(
                                controller: _regCtrl,
                                textCapitalization: TextCapitalization.characters,
                                inputFormatters: [
                                  _UpperCaseIndianRtoFormatter(),
                                  LengthLimitingTextInputFormatter(14),
                                ],
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                  color: AppColors.navyDark,
                                ),
                                decoration: _fieldDecoration(
                                  hint: 'TN 09 AB 1234',
                                  icon: Icons.pin_outlined,
                                ),
                                validator: _validateIndianVehicleRegistration,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 26),
                        PrimaryGradientButton(
                          label: widget.isEditMode ? 'Save Changes' : 'Next: Face Registration',
                          trailingArrow: !widget.isEditMode,
                          isLoading: _isSaving,
                          onPressed: _saveAndContinue,
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 05 - Face Registration Screen (Camera Permission + Alignment Guide + Progress)
class FaceRegistrationScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final bool isStandalone;

  const FaceRegistrationScreen({
    super.key,
    required this.appState,
    required this.onNext,
    this.onBack,
    this.isStandalone = false,
  });

  @override
  State<FaceRegistrationScreen> createState() => _FaceRegistrationScreenState();
}

class _FaceRegistrationScreenState extends State<FaceRegistrationScreen> {
  bool _isScanning = false;
  bool _isCompleted = false;
  double _progress = 0.0;
  Timer? _scanTimer;

  @override
  void initState() {
    super.initState();
    if (widget.appState.cameraPermissionGranted) {
      unawaited(VisionBridge.startFaceCalibration());
    }
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    VisionBridge.stopFaceCalibration();
    super.dispose();
  }

  void _startFaceCapture() {
    setState(() {
      _isScanning = true;
      _isCompleted = false;
      _progress = 0.05;
    });
    unawaited(VisionBridge.startFaceCalibration());

    int ticksWaitingForFace = 0;
    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(const Duration(milliseconds: 120), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final faceVisible =
          !VisionBridge.isLiveCameraSupported || widget.appState.liveFaceDetected;
      if (!faceVisible) {
        ticksWaitingForFace++;
        if (ticksWaitingForFace == 12) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 2),
              content: Text('Please position your face clearly in front of the camera.'),
            ),
          );
        }
        return;
      }
      setState(() {
        _progress += 0.06;
        if (_progress >= 1.0) {
          _progress = 1.0;
          _isScanning = false;
          _isCompleted = true;
          timer.cancel();
          widget.appState.completeFaceRegistration();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final hasCamPerm = widget.appState.cameraPermissionGranted;

        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (widget.onBack != null)
                          IconButton(
                            onPressed: widget.onBack,
                            icon: const Icon(Icons.arrow_back_rounded),
                          )
                        else
                          const SizedBox(width: 48),
                        const Expanded(
                          child: Text(
                            'Face Registration',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                        ),
                        if (!widget.isStandalone)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Step 2/3',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Calibrate AI Eye & Head-Pose Baseline',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Position your face inside the green frame and look straight ahead in good lighting.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 18),
                    if (!hasCamPerm)
                      Expanded(
                        child: Center(
                          child: GlassCard(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: AppColors.warningAmber.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.no_photography_rounded,
                                    color: AppColors.warningAmber,
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Front Camera Permission Required',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navyDark,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'DriveGuard uses front-camera eye landmarks strictly on-device to detect drowsiness. Raw video frames are never recorded or uploaded.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                PrimaryGradientButton(
                                  label: 'I Agree • Grant Camera Access',
                                  icon: Icons.videocam_rounded,
                                  onPressed: () => widget.appState.setCameraPermission(true),
                                ),
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed: widget.onNext,
                                  child: const Text(
                                    'Skip for now • Verify Later on Home',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.navyMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else ...[
                      DriverFaceMonitorCard(
                        status: MonitoringStatus.normal,
                        isScanning: _isScanning,
                        scanProgress: _progress,
                        height: 255,
                        useLiveCamera: true,
                        isNightMode: widget.appState.isNightEnvironment,
                      ),
                      const SizedBox(height: 18),
                      GlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _isCompleted
                                      ? 'Face Baseline Verified!'
                                      : (_isScanning
                                          ? 'Mapping 68 Facial Landmarks...'
                                          : 'Ready to Capture Face ID'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                    color: _isCompleted
                                        ? AppColors.safeGreen
                                        : AppColors.navyDark,
                                  ),
                                ),
                                Text(
                                  '${(_progress * 100).round()}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: _isCompleted ? 1.0 : _progress,
                                minHeight: 9,
                                backgroundColor: AppColors.skyTint,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _isCompleted ? AppColors.safeGreen : AppColors.primaryBlue,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Front Camera Permission: Active',
                                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                                TextButton(
                                  onPressed: () => widget.appState.setCameraPermission(false),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(40, 24),
                                  ),
                                  child: const Text(
                                    'Disable Camera',
                                    style: TextStyle(fontSize: 11.5),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (!_isCompleted)
                        PrimaryGradientButton(
                          label: _isScanning ? 'Scanning Face...' : 'Capture & Register Face',
                          icon: Icons.center_focus_strong_rounded,
                          isLoading: _isScanning,
                          onPressed: _startFaceCapture,
                        )
                      else
                        PrimaryGradientButton(
                          label: widget.isStandalone
                              ? 'Done'
                              : 'Next: Emergency Contact Setup',
                          trailingArrow: !widget.isStandalone,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF059669), Color(0xFF10B981)],
                          ),
                          onPressed: widget.onNext,
                        ),
                      const SizedBox(height: 10),
                    ],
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

/// 06 - Emergency Contact Setup Screen
class EmergencyContactSetupScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onComplete;
  final VoidCallback? onBack;
  final bool isStandalone;

  const EmergencyContactSetupScreen({
    super.key,
    required this.appState,
    required this.onComplete,
    this.onBack,
    this.isStandalone = false,
  });

  @override
  State<EmergencyContactSetupScreen> createState() => _EmergencyContactSetupScreenState();
}

class _EmergencyContactSetupScreenState extends State<EmergencyContactSetupScreen> {
  void _showAddContactSheet({EmergencyContact? existing}) {
    final isEdit = existing != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final relationCtrl = TextEditingController(text: existing?.relation ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '+91 ');
    bool isPrimary = existing?.isPrimary ?? widget.appState.contacts.isEmpty;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEdit ? 'Edit Emergency Contact' : 'Add Emergency Contact',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(
                        labelText: 'Contact Name',
                        prefixIcon: Icon(Icons.person_add_alt_1_rounded),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().length < 2) ? 'Enter contact name' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: relationCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Relationship (e.g. Spouse, Parent)',
                        prefixIcon: Icon(Icons.favorite_border_rounded),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Enter relationship' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().length < 3) ? 'Enter valid number' : null,
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Set as Primary SOS Contact',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      value: isPrimary,
                      onChanged: (val) => setSheetState(() => isPrimary = val),
                    ),
                    const SizedBox(height: 10),
                    PrimaryGradientButton(
                      label: isEdit ? 'Update Emergency Contact' : 'Save Emergency Contact',
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        if (isEdit) {
                          widget.appState.updateEmergencyContact(
                            id: existing.id,
                            name: nameCtrl.text,
                            relation: relationCtrl.text,
                            phone: phoneCtrl.text,
                            isPrimary: isPrimary,
                          );
                        } else {
                          widget.appState.addEmergencyContact(
                            name: nameCtrl.text,
                            relation: relationCtrl.text,
                            phone: phoneCtrl.text,
                            isPrimary: isPrimary,
                          );
                        }
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteContact(EmergencyContact c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Emergency Contact?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text('Remove ${c.name} (${c.phone}) from your SOS emergency list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      widget.appState.removeEmergencyContact(c.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final contacts = widget.appState.contacts;
        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (widget.onBack != null)
                          IconButton(
                            onPressed: widget.onBack,
                            icon: const Icon(Icons.arrow_back_rounded),
                          )
                        else
                          const SizedBox(width: 48),
                        const Expanded(
                          child: Text(
                            'Emergency Contacts',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                        ),
                        if (!widget.isStandalone)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Step 3/3',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GlassCard(
                      padding: const EdgeInsets.all(14),
                      color: const Color(0xFFEFF6FF),
                      child: const Row(
                        children: [
                          Icon(Icons.health_and_safety_rounded, color: AppColors.primaryBlue),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'During an Accident / SOS event, your live GPS coordinates will be shared with these contacts.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.navyMuted,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Configured Contacts (${contacts.length})',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyDark,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _showAddContactSheet,
                          icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                          label: const Text('Add New'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: contacts.isEmpty
                          ? Center(
                              child: GlassCard(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.contact_phone_outlined,
                                      size: 42,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'No emergency contacts added yet',
                                      style: TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 12),
                                    PrimaryGradientButton(
                                      label: 'Add First Contact',
                                      onPressed: _showAddContactSheet,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: contacts.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final EmergencyContact c = contacts[index];
                                return GlassCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 22,
                                        backgroundColor: c.isPrimary
                                            ? AppColors.safeGreen.withValues(alpha: 0.16)
                                            : AppColors.primaryBlue.withValues(alpha: 0.12),
                                        child: Icon(
                                          c.isPrimary
                                              ? Icons.star_rounded
                                              : Icons.person_rounded,
                                          color: c.isPrimary
                                              ? AppColors.safeGreen
                                              : AppColors.primaryBlue,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    c.name,
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.w800,
                                                      fontSize: 14.5,
                                                    ),
                                                  ),
                                                ),
                                                if (c.isPrimary) ...[
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.safeGreenSoft,
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: const Text(
                                                      'PRIMARY',
                                                      style: TextStyle(
                                                        fontSize: 9.5,
                                                        fontWeight: FontWeight.w800,
                                                        color: Color(0xFF065F46),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${c.relation} • ${c.phone}',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!c.isPrimary)
                                        IconButton(
                                          tooltip: 'Set Primary',
                                          onPressed: () =>
                                              widget.appState.setPrimaryContact(c.id),
                                          icon: const Icon(
                                            Icons.star_border_rounded,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      IconButton(
                                        tooltip: 'Edit Contact',
                                        onPressed: () => _showAddContactSheet(existing: c),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: AppColors.primaryBlue,
                                          size: 20,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete Contact',
                                        onPressed: () => _confirmDeleteContact(c),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.dangerRed,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 12),
                    PrimaryGradientButton(
                      label: widget.isStandalone
                          ? 'Save & Return'
                          : 'Complete Setup → Home Dashboard',
                      onPressed: contacts.isEmpty
                          ? null
                          : () {
                              widget.appState.completeOnboardingSetup();
                              widget.onComplete();
                            },
                    ),
                    const SizedBox(height: 8),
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

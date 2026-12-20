import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// 04 - User Details & Vehicle Setup Screen
class UserDetailsSetupScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final bool isEditMode;

  const UserDetailsSetupScreen({
    super.key,
    required this.appState,
    required this.onNext,
    this.onBack,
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
  late final TextEditingController _regCtrl;
  late final TextEditingController _modelCtrl;
  late String _vehicleType;
  late int _avatarIndex;

  static const _tnVehicleCatalog = [
    (
      type: 'Electric Sedan',
      models: 'Hyundai Ioniq 5, Tata Tigor.ev, BYD Seal',
      icon: Icons.electric_car_rounded,
    ),
    (
      type: 'Electric SUV (EV)',
      models: 'Tata Nexon.ev, Punch.ev, MG Windsor EV, MG ZS EV, XUV400',
      icon: Icons.ev_station_rounded,
    ),
    (
      type: 'Hatchback',
      models: 'Maruti Swift, Baleno, Alto K10, Hyundai i20, Tata Altroz',
      icon: Icons.directions_car_rounded,
    ),
    (
      type: 'Compact Sedan',
      models: 'Maruti Dzire, Honda Amaze, Hyundai Aura',
      icon: Icons.directions_car_filled_rounded,
    ),
    (
      type: 'Mid-Size Sedan',
      models: 'Honda City, Hyundai Verna, VW Virtus, Skoda Slavia',
      icon: Icons.time_to_leave_rounded,
    ),
    (
      type: 'Sub-Compact SUV',
      models: 'Tata Punch, Tata Nexon, Maruti Brezza, Hyundai Venue, Kia Sonet',
      icon: Icons.airport_shuttle_rounded,
    ),
    (
      type: 'SUV / Crossover',
      models: 'Hyundai Creta, Kia Seltos, Grand Vitara, Scorpio-N, XUV700, Thar',
      icon: Icons.terrain_rounded,
    ),
    (
      type: 'MUV / MPV (7-Seater)',
      models: 'Toyota Innova Crysta / Hycross, Maruti Ertiga, Kia Carens, XL6',
      icon: Icons.family_restroom_rounded,
    ),
    (
      type: 'Commercial Cab / Taxi',
      models: 'Dzire Tour, Toyota Etios, Ertiga Tour',
      icon: Icons.local_taxi_rounded,
    ),
    (
      type: 'Tourist Van / Traveller',
      models: 'Force Traveller, Tata Winger',
      icon: Icons.airport_shuttle_outlined,
    ),
    (
      type: 'Pickup / Light Commercial',
      models: 'Mahindra Bolero Camper, Tata Ace, Ashok Leyland Dost',
      icon: Icons.local_shipping_outlined,
    ),
    (
      type: 'Heavy Fleet Truck',
      models: 'Ashok Leyland, Tata Prima / Signa, BharatBenz',
      icon: Icons.local_shipping_rounded,
    ),
  ];

  static List<String> get _vehicleTypes =>
      _tnVehicleCatalog.map((e) => e.type).toList();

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
    _regCtrl = TextEditingController(text: p.vehicleNumber);
    _modelCtrl = TextEditingController(text: p.vehicleModel);
    _vehicleType = _vehicleTypes.contains(p.vehicleType) ? p.vehicleType : _vehicleTypes.first;
    _avatarIndex = p.avatarIndex;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _regCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  void _saveAndContinue() {
    if (!_formKey.currentState!.validate()) return;
    widget.appState.updateProfile(
      fullName: _nameCtrl.text.trim(),
      mobile: _mobileCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      vehicleType: _vehicleType,
      vehicleNumber: _regCtrl.text.trim().toUpperCase(),
      vehicleModel: _modelCtrl.text.trim(),
      avatarIndex: _avatarIndex,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Driver & Vehicle details saved!')),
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

  void _openVehicleSearchSheet() {
    String query = '';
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
            final filtered = _tnVehicleCatalog.where((item) {
              final q = query.trim().toLowerCase();
              if (q.isEmpty) return true;
              return item.type.toLowerCase().contains(q) ||
                  item.models.toLowerCase().contains(q);
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.9,
              expand: false,
              builder: (ctx, scrollCtrl) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Search Vehicle Type & Models',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        autofocus: true,
                        onChanged: (v) => setSheetState(() => query = v),
                        decoration: _fieldDecoration(
                          hint: 'Search type or TN car (e.g. Creta, Nexon, Innova)',
                          icon: Icons.search_rounded,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Text(
                                  'No matching vehicle types found',
                                  style: TextStyle(color: AppColors.textSecondary),
                                ),
                              )
                            : ListView.separated(
                                controller: scrollCtrl,
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) => const Divider(height: 1),
                                itemBuilder: (ctx, i) {
                                  final item = filtered[i];
                                  final isSelected = item.type == _vehicleType;
                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                    leading: CircleAvatar(
                                      backgroundColor: isSelected
                                          ? AppColors.primaryBlue
                                          : AppColors.skySurface,
                                      child: Icon(
                                        item.icon,
                                        color: isSelected
                                            ? Colors.white
                                            : AppColors.primaryBlue,
                                        size: 20,
                                      ),
                                    ),
                                    title: Text(
                                      item.type,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: isSelected
                                            ? AppColors.primaryBlue
                                            : AppColors.navyDark,
                                      ),
                                    ),
                                    subtitle: Text(
                                      item.models,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    trailing: isSelected
                                        ? const Icon(
                                            Icons.check_circle_rounded,
                                            color: AppColors.primaryBlue,
                                          )
                                        : null,
                                    onTap: () {
                                      setState(() => _vehicleType = item.type);
                                      Navigator.pop(ctx);
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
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
                                        _nameCtrl.text.isNotEmpty
                                            ? _nameCtrl.text.trim()[0].toUpperCase()
                                            : 'R',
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
                                decoration: _fieldDecoration(
                                  hint: '+91 98765 43210',
                                  icon: Icons.phone_outlined,
                                ),
                                validator: (v) => (v == null || v.trim().length < 8)
                                    ? 'Enter valid mobile'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                              _fieldLabel('Email Address'),
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                decoration: _fieldDecoration(
                                  hint: 'name@example.com',
                                  icon: Icons.email_outlined,
                                ),
                                validator: (v) =>
                                    (v == null || !v.contains('@')) ? 'Enter valid email' : null,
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
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _vehicleType,
                                      isExpanded: true,
                                      menuMaxHeight: 320,
                                      decoration: _fieldDecoration(
                                        hint: 'Select vehicle type',
                                        icon: Icons.directions_car_outlined,
                                      ),
                                      items: _vehicleTypes
                                          .map(
                                            (vt) => DropdownMenuItem(
                                              value: vt,
                                              child: Text(
                                                vt,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (val) {
                                        if (val != null) setState(() => _vehicleType = val);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Tooltip(
                                    message: 'Search Vehicle Type & Models',
                                    child: InkWell(
                                      onTap: _openVehicleSearchSheet,
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        width: 50,
                                        height: 50,
                                        decoration: BoxDecoration(
                                          color: AppColors.skySurface,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: AppColors.primaryBlue.withValues(alpha: 0.35),
                                            width: 1.2,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.search_rounded,
                                          color: AppColors.primaryBlue,
                                          size: 23,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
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
                              _fieldLabel('Vehicle Registration Number'),
                              TextFormField(
                                controller: _regCtrl,
                                textCapitalization: TextCapitalization.characters,
                                decoration: _fieldDecoration(
                                  hint: 'e.g. TN 09 DK 4582',
                                  icon: Icons.pin_outlined,
                                ),
                                validator: (v) => (v == null || v.trim().length < 5)
                                    ? 'Enter valid registration number'
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 26),
                        PrimaryGradientButton(
                          label: widget.isEditMode ? 'Save Changes' : 'Next: Face Registration',
                          trailingArrow: !widget.isEditMode,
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
  void dispose() {
    _scanTimer?.cancel();
    super.dispose();
  }

  void _startFaceCapture() {
    setState(() {
      _isScanning = true;
      _isCompleted = false;
      _progress = 0.05;
    });

    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(const Duration(milliseconds: 120), (timer) {
      if (!mounted) {
        timer.cancel();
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
                                  'Simulated Camera Permission: Granted',
                                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                                TextButton(
                                  onPressed: () => widget.appState.setCameraPermission(false),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(40, 24),
                                  ),
                                  child: const Text(
                                    'Simulate Deny',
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
  void _showAddContactSheet() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final relationCtrl = TextEditingController(text: 'Family');
    final phoneCtrl = TextEditingController(text: '+91 ');
    bool isPrimary = false;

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
                    const Text(
                      'Add Emergency Contact',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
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
                      label: 'Save Emergency Contact',
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        widget.appState.addEmergencyContact(
                          name: nameCtrl.text,
                          relation: relationCtrl.text,
                          phone: phoneCtrl.text,
                          isPrimary: isPrimary,
                        );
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
                                              '${c.relation} â€¢ ${c.phone}',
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
                                      if (contacts.length > 1)
                                        IconButton(
                                          tooltip: 'Remove',
                                          onPressed: () =>
                                              widget.appState.removeEmergencyContact(c.id),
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
                          : 'Complete Setup â†’ Home Dashboard',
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

import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Turn-by-Turn Navigation Screen (Exact match to Image 1 Screen #7)
class NavigationRouteScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onBack;
  final VoidCallback onOpenSettings;

  const NavigationRouteScreen({
    super.key,
    required this.appState,
    required this.onBack,
    required this.onOpenSettings,
  });

  @override
  State<NavigationRouteScreen> createState() => _NavigationRouteScreenState();
}

class _NavigationRouteScreenState extends State<NavigationRouteScreen> {
  int _selectedRouteIdx = 0;

  static const _routes = [
    (
      turn: 'Turn Right',
      distance: 'in 500 m',
      etaMin: '12 min',
      totalKm: '5.8 km',
      etaTime: '10:24 AM',
      dest: 'OMR Tech Corridor',
    ),
    (
      turn: 'Keep Left onto Highway',
      distance: 'in 1.4 km',
      etaMin: '4 min',
      totalKm: '1.4 km',
      etaTime: '10:16 AM',
      dest: 'Highway Rest & Coffee Plaza',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final route = _routes[_selectedRouteIdx];

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        return Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              // 3D Perspective Simulated Map Canvas matching Image 1 Screen #7
              CustomPaint(
                painter: _NavigationMapPainter(),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  child: Column(
                    children: [
                      // Header: <- Navigation [Settings Gear]
                      Row(
                        children: [
                          InkWell(
                            onTap: widget.onBack,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                shape: BoxShape.circle,
                                boxShadow: AppColors.softCardShadow,
                              ),
                              child: const Icon(Icons.arrow_back_rounded, size: 20),
                            ),
                          ),
                          const Expanded(
                            child: Text(
                              'Navigation',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navyDark,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: widget.onOpenSettings,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                shape: BoxShape.circle,
                                boxShadow: AppColors.softCardShadow,
                              ),
                              child: const Icon(Icons.settings_rounded, size: 20),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Dark Navy Turn Instruction Banner matching Image 1 Screen #7
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF172B4D), Color(0xFF2B4368)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.navyDark.withValues(alpha: 0.25),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                _selectedRouteIdx == 0
                                    ? Icons.turn_right_rounded
                                    : Icons.turn_slight_left_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    route.turn,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${route.distance} • Towards ${route.dest}',
                                    style: const TextStyle(
                                      color: Color(0xFFCBD5E1),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Floating Map Controls (Destination Switch + Voice Audio + Compass)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Wrap(
                            spacing: 6,
                            children: [
                              ChoiceChip(
                                label: const Text('Office Route'),
                                selected: _selectedRouteIdx == 0,
                                onSelected: (_) => setState(() => _selectedRouteIdx = 0),
                              ),
                              ChoiceChip(
                                label: const Text('Nearest Rest Stop'),
                                selected: _selectedRouteIdx == 1,
                                onSelected: (_) => setState(() => _selectedRouteIdx = 1),
                              ),
                            ],
                          ),
                          Column(
                            children: [
                              InkWell(
                                onTap: () => widget.appState
                                    .setVoiceGuidance(!widget.appState.voiceGuidanceEnabled),
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: AppColors.softCardShadow,
                                  ),
                                  child: Icon(
                                    widget.appState.voiceGuidanceEnabled
                                        ? Icons.volume_up_rounded
                                        : Icons.volume_off_rounded,
                                    color: AppColors.primaryBlue,
                                    size: 20,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: AppColors.softCardShadow,
                                ),
                                child: const Icon(
                                  Icons.explore_rounded,
                                  color: AppColors.dangerRed,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const Spacer(),

                      // Blue Navigation Arrow Puck matching Image 1 Screen #7
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryButtonGradient,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryBlue.withValues(alpha: 0.4),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.navigation_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // White Bottom ETA Sheet (12 min / 5.8 km | 10:24 AM ETA)
                      GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        borderRadius: 24,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  route.etaMin,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.navyDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${route.totalKm} • Simulated GPS Active',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  route.etaTime,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navyDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'ETA',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavigationMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft pastel map base
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD9EEFF), Color(0xFFECF4FA), Color(0xFFE2E8F0)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Green park zones on left/right horizon
    final parkPaint = Paint()..color = const Color(0xFFC5EAC8);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.1, h * 0.43), width: w * 0.55, height: 120),
      parkPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.92, h * 0.46), width: w * 0.5, height: 110),
      parkPaint,
    );

    // 3D City blocks
    final blockPaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    for (final rect in [
      Rect.fromLTWH(w * 0.05, h * 0.56, w * 0.22, 65),
      Rect.fromLTWH(w * 0.04, h * 0.68, w * 0.20, 75),
      Rect.fromLTWH(w * 0.73, h * 0.58, w * 0.22, 68),
      Rect.fromLTWH(w * 0.75, h * 0.70, w * 0.20, 80),
    ]) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)), blockPaint);
    }

    // Perspective Highway Road Trapezoid
    final roadPath = Path()
      ..moveTo(w * 0.44, h * 0.36)
      ..lineTo(w * 0.58, h * 0.36)
      ..lineTo(w * 0.78, h)
      ..lineTo(w * 0.22, h)
      ..close();
    canvas.drawPath(roadPath, Paint()..color = const Color(0xFFCBD5E1));

    // Side cross-road turning right ahead
    final turnRoad = Path()
      ..moveTo(w * 0.50, h * 0.45)
      ..quadraticBezierTo(w * 0.68, h * 0.44, w, h * 0.40)
      ..lineTo(w, h * 0.48)
      ..quadraticBezierTo(w * 0.68, h * 0.50, w * 0.52, h * 0.53)
      ..close();
    canvas.drawPath(turnRoad, Paint()..color = const Color(0xFFCBD5E1));

    // Glowing Blue Navigation Route Line turning right ahead
    final routePath = Path()
      ..moveTo(w * 0.50, h * 0.85)
      ..lineTo(w * 0.50, h * 0.51)
      ..quadraticBezierTo(w * 0.51, h * 0.46, w * 0.64, h * 0.45)
      ..lineTo(w * 0.94, h * 0.42);

    canvas.drawPath(
      routePath,
      Paint()
        ..color = AppColors.primaryBlue.withValues(alpha: 0.25)
        ..strokeWidth = 18
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      routePath,
      Paint()
        ..color = const Color(0xFF1D84F5)
        ..strokeWidth = 9
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Safety Center Screen / Tab (Exact match to Image 1 Screen #9!)
class SafetyCenterTabScreen extends StatelessWidget {
  final DriveSafeState appState;
  final VoidCallback onManageContacts;
  final VoidCallback onTriggerSos;
  final VoidCallback onTriggerDrowsinessDemo;
  final VoidCallback onTriggerDistractionDemo;
  final VoidCallback onOpenSettings;

  const SafetyCenterTabScreen({
    super.key,
    required this.appState,
    required this.onManageContacts,
    required this.onTriggerSos,
    required this.onTriggerDrowsinessDemo,
    required this.onTriggerDistractionDemo,
    required this.onOpenSettings,
  });

  static const _nearbyPlaces = [
    NearbyPlace(
      name: 'Apollo Emergency Trauma Care',
      category: '24x7 Hospital • OMR Road',
      distance: '1.8 km away',
      phone: '1066',
      icon: Icons.local_hospital_rounded,
      color: AppColors.dangerRed,
    ),
    NearbyPlace(
      name: 'Thoraipakkam Highway Patrol',
      category: 'Police Station',
      distance: '2.3 km away',
      phone: '100',
      icon: Icons.local_police_rounded,
      color: AppColors.primaryBlue,
    ),
    NearbyPlace(
      name: 'EV Fast-Charge & Driver Rest Lounge',
      category: 'Safe Rest Stop & Cafe',
      distance: '1.4 km away',
      phone: '+91 44 2811 4000',
      icon: Icons.ev_station_rounded,
      color: AppColors.safeGreen,
    ),
  ];

  void _showNearbyAssistanceSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nearby Emergency Assistance (Mock GPS)',
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyDark,
                ),
              ),
              const SizedBox(height: 14),
              ..._nearbyPlaces.map(
                (place) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: place.color.withValues(alpha: 0.12),
                          child: Icon(place.icon, color: place.color),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                place.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${place.category} • ${place.distance}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Simulated Call dialing ${place.name} (${place.phone})...',
                                ),
                              ),
                            );
                          },
                          child: const Text('Call'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header matching Image 1 Screen #9: Safety Center [Gear]
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Safety Center',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyDark,
                ),
              ),
              IconButton(
                onPressed: onOpenSettings,
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: AppColors.softCardShadow,
                  ),
                  child: const Icon(Icons.settings_rounded, size: 20, color: AppColors.navyDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Card 1: Automatic Accident Detection (Image 1 Screen #9)
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDD5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.car_crash_rounded,
                    color: AppColors.dangerRed,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Automatic Accident Detection',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Monitors impact and sends instant alerts',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: appState.autoAccidentDetection,
                  activeTrackColor: AppColors.safeGreen,
                  onChanged: appState.setAutoAccidentDetection,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 2: Emergency Contacts (Image 1 Screen #9)
          GlassCard(
            onTap: onManageContacts,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    color: AppColors.primaryBlue,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Emergency Contacts',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${appState.contacts.length} contacts added',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: AppColors.navyMuted, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 3: Nearby Assistance (Image 1 Screen #9)
          GlassCard(
            onTap: () => _showNearbyAssistanceSheet(context),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: AppColors.dangerRed,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nearby Assistance',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Hospitals, Police Stations & Rest Stops',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: AppColors.navyMuted, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 4: SOS Settings (Image 1 Screen #9)
          GlassCard(
            onTap: onOpenSettings,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.security_rounded,
                    color: AppColors.primaryBlueDark,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SOS Settings',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Configure SOS options (${appState.sosCountdownDuration}s countdown)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: AppColors.navyMuted, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Safety Alert Simulations Panel
          const Text(
            'Test Safety Alert Screens (Simulated Demo)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.navyDark,
            ),
          ),
          const SizedBox(height: 10),
          PrimaryGradientButton(
            label: 'Trigger Emergency SOS (10s Countdown)',
            icon: Icons.sos_rounded,
            gradient: const LinearGradient(
              colors: [Color(0xFFDC2626), Color(0xFFEF4444)],
            ),
            onPressed: onTriggerSos,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTriggerDrowsinessDemo,
                  icon: const Icon(Icons.bedtime_rounded, size: 17),
                  label: const Text('Drowsiness Alert'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFB45309),
                    side: const BorderSide(color: Color(0xFFFCD34D)),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    textStyle: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTriggerDistractionDemo,
                  icon: const Icon(Icons.remove_red_eye_outlined, size: 17),
                  label: const Text('Distraction Alert'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.distractionOrange,
                    side: const BorderSide(color: Color(0xFFFDBA74)),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    textStyle: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

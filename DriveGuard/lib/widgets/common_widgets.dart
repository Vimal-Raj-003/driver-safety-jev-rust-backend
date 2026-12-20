import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/vision_bridge.dart';
import '../theme/app_theme.dart';

/// Official DriveGuard Logo Badge
class DriveSafeLogo extends StatelessWidget {
  final double size;
  final bool showTitle;
  final bool showTagline;
  final String tagline;

  const DriveSafeLogo({
    super.key,
    this.size = 96,
    this.showTitle = true,
    this.showTagline = false,
    this.tagline = 'Drive Smart. Stay Safe.',
  });

  @override
  Widget build(BuildContext context) {
    final boxSize = showTitle ? size * 1.24 : size;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: boxSize,
          height: boxSize,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(boxSize * 0.26),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0D9488).withValues(alpha: 0.18),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(boxSize * 0.25),
            child: Transform.scale(
              scale: 1.06,
              child: Image.asset(
                'assets/images/driveguard_logo.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.directions_car_rounded,
                  size: 48,
                  color: Color(0xFF0D9488),
                ),
              ),
            ),
          ),
        ),
        if (showTagline) ...[
          const SizedBox(height: 10),
          Text(
            tagline,
            style: const TextStyle(
              color: AppColors.navyMuted,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

/// Soft elevated rounded card matching Image 1 aesthetic
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final Gradient? gradient;
  final Border? border;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.color,
    this.gradient,
    this.border,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? Colors.white.withValues(alpha: 0.94)) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: border ??
            Border.all(
              color: Colors.white.withValues(alpha: 0.9),
              width: 1.4,
            ),
        boxShadow: AppColors.softCardShadow,
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: box,
      ),
    );
  }
}

/// Primary Blue Pill Gradient Button
class PrimaryGradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool trailingArrow;
  final bool isLoading;
  final Gradient? gradient;
  final double height;
  final double fontSize;
  final double arrowSize;
  final double arrowSpacing;

  const PrimaryGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingArrow = false,
    this.isLoading = false,
    this.gradient,
    this.height = 52,
    this.fontSize = 15.5,
    this.arrowSize = 19,
    this.arrowSpacing = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        gradient: onPressed == null
            ? LinearGradient(colors: [Colors.grey.shade400, Colors.grey.shade400])
            : (gradient ?? AppColors.primaryButtonGradient),
        borderRadius: BorderRadius.circular(height / 2),
        boxShadow: onPressed == null
            ? null
            : [
                BoxShadow(
                  color: AppColors.primaryBlue.withValues(alpha: 0.32),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(height / 2),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: fontSize,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                        if (trailingArrow) ...[
                          SizedBox(width: arrowSpacing),
                          Icon(Icons.arrow_forward_rounded, color: Colors.white, size: arrowSize),
                        ],
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Interactive Animated 3D-Shaded Driver Camera & Eye Tracking Preview
class DriverFaceMonitorCard extends StatefulWidget {
  final MonitoringStatus status;
  final bool isScanning;
  final double scanProgress;
  final double height;
  final bool showStatusPill;
  final bool useLiveCamera;
  final bool? isNightMode;
  final String? customPillText;

  const DriverFaceMonitorCard({
    super.key,
    this.status = MonitoringStatus.normal,
    this.isScanning = false,
    this.scanProgress = 0.0,
    this.height = 248,
    this.showStatusPill = true,
    this.useLiveCamera = false,
    this.isNightMode,
    this.customPillText,
  });

  @override
  State<DriverFaceMonitorCard> createState() => _DriverFaceMonitorCardState();
}

class _DriverFaceMonitorCardState extends State<DriverFaceMonitorCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _accentColor {
    switch (widget.status) {
      case MonitoringStatus.normal:
        return AppColors.safeGreen;
      case MonitoringStatus.drowsy:
        return AppColors.warningAmber;
      case MonitoringStatus.distracted:
        return AppColors.distractionOrange;
      case MonitoringStatus.accident:
        return AppColors.dangerRed;
    }
  }

  String get _driverAssetPath {
    switch (widget.status) {
      case MonitoringStatus.drowsy:
        return 'assets/images/driver_drowsy.jpg';
      case MonitoringStatus.distracted:
        return 'assets/images/driver_distracted.jpg';
      case MonitoringStatus.normal:
      case MonitoringStatus.accident:
        return 'assets/images/driver_normal.jpg';
    }
  }

  String get _pillText {
    if (widget.isScanning) {
      return 'Scanning Face ${(widget.scanProgress * 100).round()}%';
    }
    if (widget.customPillText != null && widget.customPillText!.isNotEmpty) {
      return widget.customPillText!;
    }
    switch (widget.status) {
      case MonitoringStatus.normal:
        return 'Eyes Open • Monitoring';
      case MonitoringStatus.drowsy:
        return 'Eyes Closed • Wake Alert!';
      case MonitoringStatus.distracted:
        return 'Look Forward at Road!';
      case MonitoringStatus.accident:
        return 'Emergency SOS Active!';
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveCamWidget =
        widget.useLiveCamera ? VisionBridge.buildLiveCameraPreview() : null;
    final autoNight = widget.isNightMode ??
        (DateTime.now().hour >= 19 || DateTime.now().hour < 6);

    return SizedBox(
      height: widget.height + (widget.showStatusPill ? 18 : 0),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            height: widget.height,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF3A5273),
                  Color(0xFF22344E),
                  Color(0xFF18263A),
                ],
              ),
              boxShadow: AppColors.softCardShadow,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    _driverAssetPath,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -0.2),
                  ),
                  if (liveCamWidget != null) liveCamWidget,
                  if (widget.status == MonitoringStatus.accident)
                    Container(
                      color: AppColors.dangerRed.withValues(alpha: 0.28),
                    ),
                  // Subtle top vignette so status badges stay legible
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 54,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.28),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (widget.isScanning)
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _ScanLineOverlayPainter(
                            animValue: _controller.value,
                            accentColor: _accentColor,
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          // Top Left Live Camera Recognition Badge
          Positioned(
            top: 12,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.44),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.useLiveCamera ? 'LIVE EYE SHIELD' : 'EYE FOCUS SHIELD',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Top Right Automatic Day / Night Mode Prediction Badge
          if (widget.useLiveCamera)
            Positioned(
              top: 12,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.44),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      autoNight ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded,
                      size: 12,
                      color: autoNight
                          ? const Color(0xFF93C5FD)
                          : const Color(0xFFFBBF24),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      autoNight ? 'Night Mode' : 'Day Mode',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (widget.showStatusPill)
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
                decoration: BoxDecoration(
                  color: _pillBackgroundColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: _accentColor.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.status == MonitoringStatus.normal
                          ? Icons.check_circle_rounded
                          : Icons.warning_rounded,
                      color: _accentColor,
                      size: 19,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      _pillText,
                      style: TextStyle(
                        color: widget.status == MonitoringStatus.normal
                            ? const Color(0xFF065F46)
                            : AppColors.navyDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color get _pillBackgroundColor {
    switch (widget.status) {
      case MonitoringStatus.normal:
        return const Color(0xFFD6FAEA);
      case MonitoringStatus.drowsy:
        return const Color(0xFFFEF3C7);
      case MonitoringStatus.distracted:
        return const Color(0xFFFFEDD5);
      case MonitoringStatus.accident:
        return const Color(0xFFFEE2E2);
    }
  }
}

class _ScanLineOverlayPainter extends CustomPainter {
  final double animValue;
  final Color accentColor;

  _ScanLineOverlayPainter({
    required this.animValue,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scanRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.45),
      width: size.width * 0.55,
      height: size.height * 0.62,
    );
    final scanY = scanRect.top + scanRect.height * ((math.sin(animValue * 2 * math.pi) + 1) / 2);
    final scanPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          accentColor.withValues(alpha: 0.0),
          accentColor,
          accentColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(scanRect.left, scanY - 2, scanRect.width, 4))
      ..strokeWidth = 3;
    canvas.drawLine(Offset(scanRect.left, scanY), Offset(scanRect.right, scanY), scanPaint);
  }

  @override
  bool shouldRepaint(covariant _ScanLineOverlayPainter oldDelegate) =>
      oldDelegate.animValue != animValue || oldDelegate.accentColor != accentColor;
}

/// Animated ECG / Biometric Pulse Waveform matching Image 1 bottom of Driver Monitoring
class EcgWaveformBar extends StatefulWidget {
  final Color color;
  final double height;

  const EcgWaveformBar({
    super.key,
    this.color = AppColors.safeGreen,
    this.height = 48,
  });

  @override
  State<EcgWaveformBar> createState() => _EcgWaveformBarState();
}

class _EcgWaveformBarState extends State<EcgWaveformBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _EcgPainter(
              phase: _controller.value,
              color: widget.color,
            ),
          );
        },
      ),
    );
  }
}

class _EcgPainter extends CustomPainter {
  final double phase;
  final Color color;

  _EcgPainter({required this.phase, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height * 0.52;
    final path = Path();
    path.moveTo(0, midY);

    for (double x = 0; x <= size.width; x += 2) {
      final norm = (x / size.width);
      // Center ECG spike complex matching Image 1
      final distFromCenter = (norm - 0.5).abs();
      double yOffset = 0;
      if (distFromCenter < 0.16) {
        final local = (norm - 0.34) / 0.32; // 0..1 across center pulse
        final wave = math.sin((local + phase * 0.15) * math.pi * 6);
        final envelope = math.sin(local * math.pi);
        yOffset = wave * envelope * (size.height * 0.42);
      }
      path.lineTo(x, midY + yOffset);
    }

    // Soft glow
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..strokeWidth = 6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _EcgPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.color != color;
}

/// Circular Speedometer Arc Gauge (72 km/h + Speed Limit 80) matching Image 1 Screen #5
class SpeedometerArcGauge extends StatelessWidget {
  final int speedKmh;
  final int speedLimit;

  const SpeedometerArcGauge({
    super.key,
    required this.speedKmh,
    this.speedLimit = 80,
  });

  @override
  Widget build(BuildContext context) {
    final isOverLimit = speedKmh > speedLimit;
    return SizedBox(
      width: 240,
      height: 185,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(230, 180),
            painter: _ArcGaugePainter(
              progress: (speedKmh / 120).clamp(0.0, 1.0),
              startColor: const Color(0xFF2584F4),
              endColor: isOverLimit ? AppColors.dangerRed : const Color(0xFF2CE0A3),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 22),
              Text(
                '$speedKmh',
                style: TextStyle(
                  fontSize: 54,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  color: isOverLimit ? AppColors.dangerRed : AppColors.navyDark,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'km/h',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navyMuted,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppColors.softCardShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.dangerRed, width: 2.6),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$speedLimit',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    const Text(
                      'Speed Limit',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navyDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Circular Driving Score Gauge (94/100) matching Image 1 Screen #8
class DrivingScoreGauge extends StatelessWidget {
  final int score;

  const DrivingScoreGauge({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 85
        ? AppColors.safeGreen
        : (score >= 70 ? AppColors.warningAmber : AppColors.dangerRed);

    return SizedBox(
      width: 155,
      height: 130,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(146, 126),
            painter: _ArcGaugePainter(
              progress: (score / 100).clamp(0.0, 1.0),
              startColor: color,
              endColor: const Color(0xFF34D399),
              strokeWidth: 12,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(
                  style: const TextStyle(fontFamily: 'Roboto'),
                  children: [
                    TextSpan(
                      text: '$score',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                    const TextSpan(
                      text: '/100',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Safety Index',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ArcGaugePainter extends CustomPainter {
  final double progress;
  final Color startColor;
  final Color endColor;
  final double strokeWidth;

  _ArcGaugePainter({
    required this.progress,
    required this.startColor,
    required this.endColor,
    this.strokeWidth = 14,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.62);
    final radius = (size.width / 2) - strokeWidth;
    const startAngle = math.pi * 0.82;
    const sweepTotal = math.pi * 1.36;

    final rect = Rect.fromCircle(center: center, radius: radius);

    // Track background
    canvas.drawArc(
      rect,
      startAngle,
      sweepTotal,
      false,
      Paint()
        ..color = AppColors.primaryBlue.withValues(alpha: 0.12)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Active progress gradient arc
    if (progress > 0) {
      canvas.drawArc(
        rect,
        startAngle,
        sweepTotal * progress,
        false,
        Paint()
          ..shader = LinearGradient(
            colors: [startColor, endColor],
          ).createShader(rect)
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.endColor != endColor;
}

/// Car Hero Banner using generated 3D illustration asset with clean fallback
class CarHeroBanner extends StatelessWidget {
  final double height;
  final String assetPath;
  final Widget? overlay;
  final BorderRadius? borderRadius;

  const CarHeroBanner({
    super.key,
    this.height = 148,
    this.assetPath = 'assets/images/hero_sedan_front.jpg',
    this.overlay,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(22);
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              assetPath,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFD6EAFF), Color(0xFFEFF6FF)],
                  ),
                ),
                child: const Icon(
                  Icons.directions_car_filled_rounded,
                  size: 64,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
            ?overlay,
          ],
        ),
      ),
    );
  }
}

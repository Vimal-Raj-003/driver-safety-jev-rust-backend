import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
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

  const PrimaryGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingArrow = false,
    this.isLoading = false,
    this.gradient,
    this.height = 52,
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
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                        if (trailingArrow) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 19),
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

  const DriverFaceMonitorCard({
    super.key,
    this.status = MonitoringStatus.normal,
    this.isScanning = false,
    this.scanProgress = 0.0,
    this.height = 248,
    this.showStatusPill = true,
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

  String get _pillText {
    if (widget.isScanning) {
      return 'Scanning Face ${(widget.scanProgress * 100).round()}%';
    }
    switch (widget.status) {
      case MonitoringStatus.normal:
        return 'Eyes Open';
      case MonitoringStatus.drowsy:
        return 'Eyes Closed • Drowsy!';
      case MonitoringStatus.distracted:
        return 'Looking Away!';
      case MonitoringStatus.accident:
        return 'Impact Detected!';
    }
  }

  @override
  Widget build(BuildContext context) {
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
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _DriverAvatarAndHudPainter(
                      status: widget.status,
                      animValue: _controller.value,
                      accentColor: _accentColor,
                      isScanning: widget.isScanning,
                      scanProgress: widget.scanProgress,
                    ),
                  );
                },
              ),
            ),
          ),
          // Top Simulated Camera LIVE chip
          Positioned(
            top: 12,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.38),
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
                  const Text(
                    'SIMULATED AI CAM',
                    style: TextStyle(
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

class _DriverAvatarAndHudPainter extends CustomPainter {
  final MonitoringStatus status;
  final double animValue;
  final Color accentColor;
  final bool isScanning;
  final double scanProgress;

  _DriverAvatarAndHudPainter({
    required this.status,
    required this.animValue,
    required this.accentColor,
    required this.isScanning,
    required this.scanProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    // Soft car cabin window light gradient
    final windowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF7FA6D9).withValues(alpha: 0.25),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), windowPaint);

    // Car Seat Headrest behind driver
    final headrestPaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.56), width: w * 0.44, height: h * 0.62),
        const Radius.circular(28),
      ),
      headrestPaint,
    );

    // Shoulders / Light-blue collared shirt
    final shirtPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7CC0F8), Color(0xFF4B94DC)],
      ).createShader(Rect.fromLTWH(cx - w * 0.3, h * 0.66, w * 0.6, h * 0.36));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.90), width: w * 0.56, height: h * 0.40),
        const Radius.circular(48),
      ),
      shirtPaint,
    );

    // Diagonal Car Seatbelt across chest
    final beltPaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - w * 0.23, h * 0.72),
      Offset(cx + w * 0.14, h * 1.02),
      beltPaint,
    );

    // Neck
    final skinBase = const Color(0xFFF3B893);
    final skinShadow = const Color(0xFFE09D75);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.66), width: 34, height: 34),
        const Radius.circular(12),
      ),
      Paint()..color = skinShadow,
    );

    // Head offset for distraction / drowsiness
    double headShiftX = 0;
    double headShiftY = 0;
    if (status == MonitoringStatus.distracted) {
      headShiftX = 18;
    } else if (status == MonitoringStatus.drowsy) {
      headShiftY = 8;
    }

    final headCenter = Offset(cx + headShiftX * 0.4, h * 0.45 + headShiftY);
    final headW = h * 0.36;
    final headH = h * 0.43;

    // Ears
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(headCenter.dx - headW * 0.52, headCenter.dy + 4),
        width: 14,
        height: 22,
      ),
      Paint()..color = skinShadow,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(headCenter.dx + headW * 0.52, headCenter.dy + 4),
        width: 14,
        height: 22,
      ),
      Paint()..color = skinShadow,
    );

    // Face 3D radial shaded oval
    final faceRect = Rect.fromCenter(center: headCenter, width: headW, height: headH);
    final facePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.2, -0.25),
        radius: 0.85,
        colors: [const Color(0xFFFAD0B4), skinBase, skinShadow],
      ).createShader(faceRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(faceRect, Radius.circular(headW * 0.46)),
      facePaint,
    );

    // Stylish dark hair top
    final hairPaint = Paint()..color = const Color(0xFF1E1B18);
    final hairPath = Path()
      ..moveTo(headCenter.dx - headW * 0.50, headCenter.dy - headH * 0.12)
      ..quadraticBezierTo(
        headCenter.dx - headW * 0.52,
        headCenter.dy - headH * 0.58,
        headCenter.dx,
        headCenter.dy - headH * 0.56,
      )
      ..quadraticBezierTo(
        headCenter.dx + headW * 0.54,
        headCenter.dy - headH * 0.56,
        headCenter.dx + headW * 0.50,
        headCenter.dy - headH * 0.12,
      )
      ..quadraticBezierTo(
        headCenter.dx + headW * 0.15,
        headCenter.dy - headH * 0.34,
        headCenter.dx - headW * 0.22,
        headCenter.dy - headH * 0.28,
      )
      ..close();
    canvas.drawPath(hairPath, hairPaint);

    // Facial features shift for head rotation
    final featureX = headCenter.dx + headShiftX * 0.65;
    final eyeY = headCenter.dy - 2;
    final eyeSpacing = headW * 0.22;

    // Eyebrows
    final browPaint = Paint()
      ..color = const Color(0xFF2B211B)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(featureX - eyeSpacing - 9, eyeY - 13),
      Offset(featureX - eyeSpacing + 9, eyeY - 14),
      browPaint,
    );
    canvas.drawLine(
      Offset(featureX + eyeSpacing - 9, eyeY - 14),
      Offset(featureX + eyeSpacing + 9, eyeY - 13),
      browPaint,
    );

    // Blinking or Closed Eyes
    final naturalBlink = status == MonitoringStatus.normal && animValue > 0.94;
    final eyesClosed = status == MonitoringStatus.drowsy || naturalBlink;

    if (eyesClosed) {
      final closedEyePaint = Paint()
        ..color = const Color(0xFF2B211B)
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(featureX - eyeSpacing, eyeY), width: 18, height: 10),
        0.1,
        math.pi - 0.2,
        false,
        closedEyePaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(featureX + eyeSpacing, eyeY), width: 18, height: 10),
        0.1,
        math.pi - 0.2,
        false,
        closedEyePaint,
      );
    } else {
      for (final sign in [-1.0, 1.0]) {
        final ex = featureX + sign * eyeSpacing;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(ex, eyeY), width: 18, height: 13),
          Paint()..color = Colors.white,
        );
        final pupilShift = status == MonitoringStatus.distracted ? 4.0 : 0.0;
        canvas.drawCircle(
          Offset(ex + pupilShift, eyeY),
          5.2,
          Paint()..color = const Color(0xFF2B1D16),
        );
        canvas.drawCircle(
          Offset(ex + pupilShift - 1.5, eyeY - 1.8),
          1.7,
          Paint()..color = Colors.white,
        );
      }
    }

    // Nose
    final nosePaint = Paint()
      ..color = const Color(0xFFD58C63)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final nosePath = Path()
      ..moveTo(featureX, eyeY + 4)
      ..lineTo(featureX + 2, eyeY + 15)
      ..lineTo(featureX - 3, eyeY + 17);
    canvas.drawPath(nosePath, nosePaint);

    // Mouth (Smile when alert, Yawn oval when drowsy, Neutral when distracted)
    final mouthY = headCenter.dy + headH * 0.24;
    if (status == MonitoringStatus.drowsy) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(featureX, mouthY + 2), width: 15, height: 18),
        Paint()..color = const Color(0xFF6E2C2C),
      );
    } else if (status == MonitoringStatus.normal) {
      final smilePaint = Paint()
        ..color = const Color(0xFF8C3B32)
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(featureX, mouthY - 3), width: 20, height: 12),
        0.2,
        math.pi - 0.4,
        false,
        smilePaint,
      );
    } else {
      canvas.drawLine(
        Offset(featureX - 8, mouthY),
        Offset(featureX + 8, mouthY),
        Paint()
          ..color = const Color(0xFF8C3B32)
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round,
      );
    }

    // Glowing AI Tracking Corner Brackets around face (matching Image 1!)
    final boxRect = Rect.fromCenter(
      center: Offset(headCenter.dx, headCenter.dy),
      width: headW * 1.42,
      height: headH * 1.28,
    );
    final bracketPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const cornerLen = 22.0;
    const r = 10.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(boxRect.left, boxRect.top + cornerLen)
        ..lineTo(boxRect.left, boxRect.top + r)
        ..quadraticBezierTo(boxRect.left, boxRect.top, boxRect.left + r, boxRect.top)
        ..lineTo(boxRect.left + cornerLen, boxRect.top),
      bracketPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(boxRect.right - cornerLen, boxRect.top)
        ..lineTo(boxRect.right - r, boxRect.top)
        ..quadraticBezierTo(boxRect.right, boxRect.top, boxRect.right, boxRect.top + r)
        ..lineTo(boxRect.right, boxRect.top + cornerLen),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(boxRect.left, boxRect.bottom - cornerLen)
        ..lineTo(boxRect.left, boxRect.bottom - r)
        ..quadraticBezierTo(boxRect.left, boxRect.bottom, boxRect.left + r, boxRect.bottom)
        ..lineTo(boxRect.left + cornerLen, boxRect.bottom),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(boxRect.right - cornerLen, boxRect.bottom)
        ..lineTo(boxRect.right - r, boxRect.bottom)
        ..quadraticBezierTo(boxRect.right, boxRect.bottom, boxRect.right, boxRect.bottom - r)
        ..lineTo(boxRect.right, boxRect.bottom - cornerLen),
      bracketPaint,
    );

    // Subtle AI facial landmark dots
    final dotPaint = Paint()..color = accentColor.withValues(alpha: 0.75);
    for (final pt in [
      Offset(featureX - eyeSpacing, eyeY),
      Offset(featureX + eyeSpacing, eyeY),
      Offset(featureX, eyeY + 14),
      Offset(featureX - 10, mouthY),
      Offset(featureX + 10, mouthY),
    ]) {
      canvas.drawCircle(pt, 2.0, dotPaint);
    }

    // Scanning horizontal laser sweep during Face Registration
    if (isScanning) {
      final scanY = boxRect.top + boxRect.height * ((math.sin(animValue * 2 * math.pi) + 1) / 2);
      final scanPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            accentColor.withValues(alpha: 0.0),
            accentColor,
            accentColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(boxRect.left, scanY - 2, boxRect.width, 4))
        ..strokeWidth = 3;
      canvas.drawLine(Offset(boxRect.left, scanY), Offset(boxRect.right, scanY), scanPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DriverAvatarAndHudPainter oldDelegate) => true;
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

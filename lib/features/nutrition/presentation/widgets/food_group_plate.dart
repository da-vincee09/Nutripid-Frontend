import 'dart:math' as math;
import 'package:flutter/material.dart';

// Pinggang Pinoy style plate showing the Go / Grow / Glow split of a dish.
class FoodGroupPlate extends StatelessWidget {
  final double goPercent;
  final double growPercent;
  final double glowPercent;

  const FoodGroupPlate({
    super.key,
    required this.goPercent,
    required this.growPercent,
    required this.glowPercent,
  });

  // Pinggang Pinoy poster colors — DOST-FNRI has no published brand
  // hex spec, so these follow the poster's consistent orange/red/green scheme.
  // Also used by the calorie gauge and the nutrition card.
  static const goColor = Color(0xFFF5A623);
  static const growColor = Color(0xFFD64545);
  static const glowColor = Color(0xFF4CAF50);

  static const _size = 150.0;

  @override
  Widget build(BuildContext context) {
    // Order matters: it must match the order the painter draws the wedges.
    final segments = <(double, Color, IconData)>[
      (goPercent, goColor, Icons.rice_bowl_outlined),
      (growPercent, growColor, Icons.egg_outlined),
      (glowPercent, glowColor, Icons.eco_outlined),
    ];

    // Compute each wedge's mid-angle so icons sit centered in their slice.
    final icons = <Widget>[];
    var startAngle = -math.pi / 2;
    const center = Offset(_size / 2, _size / 2);
    final iconRadius = _size / 2 * 0.6;

    // ignore: unused_local_variable
    for (final (percent, color, icon) in segments) {
      if (percent <= 0) continue;
      final sweep = (percent / 100) * 2 * math.pi;
      final midAngle = startAngle + sweep / 2;
      final pos = center +
          Offset(math.cos(midAngle), math.sin(midAngle)) * iconRadius;

      // Only show the icon if its slice is wide enough to hold it legibly.
      if (sweep > 0.35) {
        icons.add(Positioned(
          left: pos.dx - 11,
          top: pos.dy - 11,
          child: Icon(icon, size: 22, color: Colors.white),
        ));
      }
      startAngle += sweep;
    }

    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        children: [
          CustomPaint(
            size: const Size(_size, _size),
            painter: _PlatePainter(
              goPercent: goPercent,
              growPercent: growPercent,
              glowPercent: glowPercent,
              goColor: goColor,
              growColor: growColor,
              glowColor: glowColor,
            ),
          ),
          ...icons,
        ],
      ),
    );
  }
}

// Draws the plate and its pie wedges on a canvas.
class _PlatePainter extends CustomPainter {
  final double goPercent;
  final double growPercent;
  final double glowPercent;
  final Color goColor;
  final Color growColor;
  final Color glowColor;

  _PlatePainter({
    required this.goPercent,
    required this.growPercent,
    required this.glowPercent,
    required this.goColor,
    required this.growColor,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final plateRadius = size.width / 2 - 4;

    // Plate shadow for a lifted, dish-like feel.
    canvas.drawCircle(
      center.translate(0, 3),
      plateRadius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // White china base.
    canvas.drawCircle(center, plateRadius, Paint()..color = Colors.white);

    // Wedge sections, inset slightly to leave a visible plate rim.
    final wedgeRadius = plateRadius - 10;
    final rect = Rect.fromCircle(center: center, radius: wedgeRadius);

    final segments = <(double, Color)>[
      (goPercent, goColor),
      (growPercent, growColor),
      (glowPercent, glowColor),
    ];

    // Angles start at the top (-90°) and go clockwise. Each wedge's sweep
    // is its share of a full circle.
    var startAngle = -math.pi / 2;
    for (final (percent, color) in segments) {
      if (percent <= 0) continue;
      final sweep = (percent / 100) * 2 * math.pi;
      canvas.drawArc(rect, startAngle, sweep, true, Paint()..color = color);
      startAngle += sweep;
    }

    // Thin white dividing lines between wedges.
    startAngle = -math.pi / 2;
    final dividerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final (percent, _) in segments) {
      if (percent <= 0) continue;
      final point = center +
          Offset(math.cos(startAngle), math.sin(startAngle)) * wedgeRadius;
      canvas.drawLine(center, point, dividerPaint);
      startAngle += (percent / 100) * 2 * math.pi;
    }

    // Double rim ring, like real plateware.
    canvas.drawCircle(
      center,
      plateRadius,
      Paint()
        ..color = Colors.grey.shade300
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      center,
      wedgeRadius + 4,
      Paint()
        ..color = Colors.grey.shade200
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Small white well in the very center.
    canvas.drawCircle(
      center,
      wedgeRadius * 0.12,
      Paint()..color = Colors.white,
    );
  }

  // Repaint only when the percentages change. The colours are constants.
  @override
  bool shouldRepaint(covariant _PlatePainter oldDelegate) {
    return oldDelegate.goPercent != goPercent ||
        oldDelegate.growPercent != growPercent ||
        oldDelegate.glowPercent != glowPercent;
  }
}

// Colour dot + label shown next to the plate.
class FoodGroupLegend extends StatelessWidget {
  final Color color;
  final String label;

  const FoodGroupLegend({super.key, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
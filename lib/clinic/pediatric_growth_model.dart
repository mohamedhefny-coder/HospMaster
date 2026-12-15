import 'package:flutter/material.dart';

import 'pediatric_growth_charts.dart';

class PediatricGrowthModel extends StatelessWidget {
  const PediatricGrowthModel({
    super.key,
    required this.isBoy,
    required this.ageMonths,
    required this.isArabic,
    this.weight,
    this.height,
    this.head,
  });

  final bool isBoy;
  final double ageMonths;
  final bool isArabic;
  final double? weight;
  final double? height;
  final double? head;

  String tr(String ar, String en) => isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final accent = isBoy ? const Color(0xFF1E88E5) : const Color(0xFFEC5B9A);
    final weightRange = growthRange(isBoy, GrowthMetric.weight, ageMonths);
    final heightRange = growthRange(isBoy, GrowthMetric.height, ageMonths);
    final headRange = growthRange(isBoy, GrowthMetric.head, ageMonths);

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFF9FCFF), Color(0xFFEEF7FF), Color(0xFFF7FAFD)],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accent.withValues(alpha: 0.12)),
          ),
          child: Column(
            children: [
              Text(
                tr('الطفل فوق مرجع النمو', 'Child over growth reference'),
                style: TextStyle(
                  color: accent,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                tr(
                  'طبقتان بنفس الموضع لمقارنة الطول والبنية ومحيط الرأس',
                  'Two aligned layers compare height, body size and head circumference',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 268,
                child: CustomPaint(
                  key: const Key('pediatric-growth-layered-model'),
                  painter: _LayeredChildPainter(
                    isBoy: isBoy,
                    ageMonths: ageMonths,
                    childColor: accent,
                    referenceColor: const Color(0xFF2E9A6B),
                    heightRatio: _ratio(height, heightRange.$2),
                    weightRatio: _ratio(weight, weightRange.$2),
                    headRatio: _ratio(head, headRange.$2),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 7,
                children: [
                  _layerLegend(
                    tr('طفلك الحالي', 'Your child'),
                    accent,
                    Icons.layers_rounded,
                  ),
                  _layerLegend(
                    tr('مرجع العمر P50', 'Age P50 reference'),
                    const Color(0xFF2E9A6B),
                    Icons.layers_clear_rounded,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 540 ? 3 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: width,
                  child: _comparisonCard(
                    tr('الطول', 'Height'),
                    height,
                    heightRange,
                    'cm',
                    Icons.height_rounded,
                    accent,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _comparisonCard(
                    tr('الوزن', 'Weight'),
                    weight,
                    weightRange,
                    'kg',
                    Icons.monitor_weight_outlined,
                    accent,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _comparisonCard(
                    tr('محيط الرأس', 'Head circumference'),
                    head,
                    headRange,
                    'cm',
                    Icons.face_rounded,
                    accent,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFFE4A9)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 17,
                color: Color(0xFFB7791F),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  tr(
                    'مجسم مقارنة بصري تقريبي، ولا يغني عن التقييم السريري لمنحنيات WHO.',
                    'Approximate visual comparison only; it does not replace WHO chart clinical assessment.',
                  ),
                  style: const TextStyle(
                    color: Color(0xFF8A5A16),
                    fontSize: 10.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _layerLegend(String label, Color color, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color.withValues(alpha: 0.18)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  double _ratio(double? value, double median) {
    if (value == null || median <= 0) return 1;
    return (value / median).clamp(0.74, 1.26);
  }

  Widget _comparisonCard(
    String label,
    double? value,
    (double, double, double) range,
    String unit,
    IconData icon,
    Color accent,
  ) {
    final within = value != null && value >= range.$1 && value <= range.$3;
    final statusColor = within
        ? const Color(0xFF16865B)
        : const Color(0xFFD25353);
    final status = value == null
        ? tr('غير مسجل', 'Not recorded')
        : within
        ? tr('ضمن المرجع', 'Within reference')
        : value < range.$1
        ? tr('أقل من المرجع', 'Below reference')
        : tr('أعلى من المرجع', 'Above reference');
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: statusColor.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF263E59),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value == null ? '—' : '${value.toStringAsFixed(1)} $unit',
            style: TextStyle(
              color: accent,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${tr('المدى', 'Range')} ${range.$1.toStringAsFixed(1)}–${range.$3.toStringAsFixed(1)} $unit',
            style: const TextStyle(color: Color(0xFF718096), fontSize: 9),
          ),
        ],
      ),
    );
  }
}

class _LayeredChildPainter extends CustomPainter {
  _LayeredChildPainter({
    required this.isBoy,
    required this.ageMonths,
    required this.childColor,
    required this.referenceColor,
    required this.heightRatio,
    required this.weightRatio,
    required this.headRatio,
  });

  final bool isBoy;
  final double ageMonths;
  final Color childColor;
  final Color referenceColor;
  final double heightRatio;
  final double weightRatio;
  final double headRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.width / 2;
    final ground = size.height - 18;
    final guide = Paint()
      ..color = const Color(0xFFD9E8F2)
      ..strokeWidth = 1;
    for (var i = 0; i < 6; i++) {
      final y = 15 + i * 42.0;
      canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), guide);
    }
    canvas.drawLine(
      Offset(22, ground + 2),
      Offset(size.width - 22, ground + 2),
      Paint()
        ..color = childColor.withValues(alpha: 0.18)
        ..strokeWidth = 2,
    );

    _drawFigure(
      canvas,
      size,
      center: center - 7,
      ground: ground,
      color: referenceColor,
      heightRatio: 1,
      weightRatio: 1,
      headRatio: 1,
      alpha: 0.25,
      face: false,
      dashed: true,
    );
    _drawFigure(
      canvas,
      size,
      center: center + 7,
      ground: ground,
      color: childColor,
      heightRatio: heightRatio,
      weightRatio: weightRatio,
      headRatio: headRatio,
      alpha: 0.92,
      face: true,
      dashed: false,
    );
  }

  void _drawFigure(
    Canvas canvas,
    Size size, {
    required double center,
    required double ground,
    required Color color,
    required double heightRatio,
    required double weightRatio,
    required double headRatio,
    required double alpha,
    required bool face,
    required bool dashed,
  }) {
    final infantFactor = (1 - (ageMonths / 36).clamp(0, 1)) * 0.15;
    final totalHeight = (220 * heightRatio).clamp(178.0, 236.0);
    final headRadius = ((25 + infantFactor * 45) * headRatio).clamp(20.0, 34.0);
    final bodyWidth = (62 * weightRatio).clamp(46.0, 80.0);
    final headCenter = Offset(center, ground - totalHeight + headRadius);
    final bodyTop = headCenter.dy + headRadius - 2;
    final torsoHeight = totalHeight * 0.34;
    final legTop = bodyTop + torsoHeight - 3;
    final outline = Paint()
      ..color = color.withValues(alpha: 0.52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = face ? 1.7 : 2.2;
    final clothingFill = Paint()
      ..color = color.withValues(alpha: alpha)
      ..shader = LinearGradient(
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: alpha * 0.62),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    final skinFill = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFD7B8), Color(0xFFF2B78E)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center, ground + 5),
        width: bodyWidth * 1.7,
        height: 12,
      ),
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
        ..color = color.withValues(alpha: face ? 0.15 : 0.07),
    );

    final skinLimb = Paint()
      ..color = face
          ? const Color(0xFFF3BE98).withValues(alpha: alpha)
          : color.withValues(alpha: alpha * 0.65)
      ..strokeWidth = (8.7 * weightRatio).clamp(7.0, 12.0)
      ..strokeCap = StrokeCap.round;
    final legPaint = Paint()
      ..color = color.withValues(alpha: alpha * 0.88)
      ..strokeWidth = (11 * weightRatio).clamp(8.5, 14.5)
      ..strokeCap = StrokeCap.round;
    final handY = bodyTop + torsoHeight * 0.84;
    canvas.drawLine(
      Offset(center - bodyWidth / 2 + 4, bodyTop + 11),
      Offset(center - bodyWidth * 0.66, handY),
      skinLimb,
    );
    canvas.drawLine(
      Offset(center + bodyWidth / 2 - 4, bodyTop + 11),
      Offset(center + bodyWidth * 0.66, handY),
      skinLimb,
    );
    canvas.drawLine(
      Offset(center - 10 * weightRatio, legTop),
      Offset(center - 15 * weightRatio, ground - 5),
      legPaint,
    );
    canvas.drawLine(
      Offset(center + 10 * weightRatio, legTop),
      Offset(center + 15 * weightRatio, ground - 5),
      legPaint,
    );

    final torso = Path()
      ..moveTo(center - bodyWidth / 2, bodyTop + 7)
      ..quadraticBezierTo(
        center,
        bodyTop - 6,
        center + bodyWidth / 2,
        bodyTop + 7,
      )
      ..quadraticBezierTo(
        center + bodyWidth * 0.44,
        bodyTop + torsoHeight * 0.52,
        center + bodyWidth * 0.29,
        bodyTop + torsoHeight,
      )
      ..lineTo(center - bodyWidth * 0.29, bodyTop + torsoHeight)
      ..quadraticBezierTo(
        center - bodyWidth * 0.44,
        bodyTop + torsoHeight * 0.52,
        center - bodyWidth / 2,
        bodyTop + 7,
      )
      ..close();
    canvas.drawPath(torso, face ? clothingFill : clothingFill);
    _drawOutline(canvas, torso, outline, dashed);

    if (face) {
      canvas.drawOval(
        Rect.fromCenter(
          center: headCenter,
          width: headRadius * 1.78,
          height: headRadius * 2.05,
        ),
        skinFill,
      );
      for (final direction in [-1.0, 1.0]) {
        canvas.drawCircle(
          headCenter + Offset(direction * headRadius * 0.84, headRadius * 0.08),
          headRadius * 0.18,
          skinFill,
        );
      }
      final neckY = headCenter.dy + headRadius * 0.82;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            center - headRadius * 0.19,
            neckY,
            headRadius * 0.38,
            headRadius * 0.42,
          ),
          Radius.circular(headRadius * 0.12),
        ),
        skinFill,
      );
    } else {
      canvas.drawOval(
        Rect.fromCenter(
          center: headCenter,
          width: headRadius * 1.78,
          height: headRadius * 2.05,
        ),
        clothingFill,
      );
    }
    _drawCircleOutline(canvas, headCenter, headRadius, outline, dashed);

    if (!face) return;
    _drawClothingDetails(
      canvas,
      center,
      bodyTop,
      torsoHeight,
      bodyWidth,
      color,
      legTop,
      ground,
    );
    _drawAnimeFace(canvas, center, headCenter, headRadius, color);
  }

  void _drawClothingDetails(
    Canvas canvas,
    double center,
    double bodyTop,
    double torsoHeight,
    double bodyWidth,
    Color color,
    double legTop,
    double ground,
  ) {
    final seam = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center, bodyTop + 7),
      Offset(center, bodyTop + torsoHeight - 5),
      seam,
    );
    final badge = isBoy ? Icons.rocket_launch_rounded : Icons.favorite_rounded;
    final textPainter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(badge.codePoint),
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.92),
          fontSize: 12,
          fontFamily: badge.fontFamily,
          package: badge.fontPackage,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(center - textPainter.width / 2, bodyTop + torsoHeight * 0.26),
    );
    final shoePaint = Paint()
      ..color = const Color(0xFF26384A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center - bodyWidth * 0.27, ground - 2),
      Offset(center - bodyWidth * 0.16, ground - 2),
      shoePaint,
    );
    canvas.drawLine(
      Offset(center + bodyWidth * 0.16, ground - 2),
      Offset(center + bodyWidth * 0.27, ground - 2),
      shoePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center, legTop + 4),
          width: bodyWidth * 0.58,
          height: 8,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = color.withValues(alpha: 0.62),
    );
  }

  void _drawAnimeFace(
    Canvas canvas,
    double center,
    Offset headCenter,
    double radius,
    Color color,
  ) {
    const hair = Color(0xFF493326);
    final hairPaint = Paint()..color = hair.withValues(alpha: 0.92);
    if (isBoy) {
      final fringe = Path()
        ..moveTo(center - radius * 0.88, headCenter.dy - radius * 0.20)
        ..quadraticBezierTo(
          center - radius * 0.72,
          headCenter.dy - radius * 1.12,
          center + radius * 0.12,
          headCenter.dy - radius * 0.96,
        )
        ..quadraticBezierTo(
          center + radius * 0.72,
          headCenter.dy - radius * 0.78,
          center + radius * 0.87,
          headCenter.dy - radius * 0.14,
        )
        ..quadraticBezierTo(
          center + radius * 0.23,
          headCenter.dy - radius * 0.44,
          center - radius * 0.10,
          headCenter.dy - radius * 0.20,
        )
        ..quadraticBezierTo(
          center - radius * 0.52,
          headCenter.dy - radius * 0.46,
          center - radius * 0.88,
          headCenter.dy - radius * 0.20,
        )
        ..close();
      canvas.drawPath(fringe, hairPaint);
    } else {
      canvas.drawCircle(
        headCenter - Offset(radius * 0.92, -radius * 0.14),
        radius * 0.45,
        hairPaint,
      );
      canvas.drawCircle(
        headCenter + Offset(radius * 0.92, radius * 0.14),
        radius * 0.45,
        hairPaint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: headCenter, radius: radius),
        3.5,
        2.45,
        true,
        hairPaint,
      );
    }

    final brow = Paint()
      ..color = const Color(0xFF6D4937).withValues(alpha: 0.72)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final direction in [-1.0, 1.0]) {
      final x = headCenter.dx + direction * radius * 0.34;
      canvas.drawLine(
        Offset(x - radius * 0.11, headCenter.dy - radius * 0.20),
        Offset(x + radius * 0.11, headCenter.dy - radius * 0.23),
        brow,
      );
    }
    final eyeWhite = Paint()..color = Colors.white;
    final eyeDark = Paint()..color = const Color(0xFF24364B);
    for (final direction in [-1.0, 1.0]) {
      final eye = headCenter + Offset(direction * radius * 0.34, radius * 0.02);
      canvas.drawOval(
        Rect.fromCenter(
          center: eye,
          width: radius * 0.28,
          height: radius * 0.36,
        ),
        eyeWhite,
      );
      canvas.drawCircle(eye + Offset(0, radius * 0.02), radius * 0.10, eyeDark);
      canvas.drawCircle(
        eye + Offset(-radius * 0.025, -radius * 0.015),
        radius * 0.035,
        Paint()..color = Colors.white,
      );
    }
    final nose = Paint()
      ..color = const Color(0xFFBE7C5F).withValues(alpha: 0.62)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      headCenter + Offset(0, radius * 0.12),
      headCenter + Offset(radius * 0.04, radius * 0.19),
      nose,
    );
    final cheek = Paint()
      ..color = const Color(0xFFF08E9C).withValues(alpha: 0.28);
    for (final direction in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: headCenter + Offset(direction * radius * 0.56, radius * 0.28),
          width: radius * 0.24,
          height: radius * 0.12,
        ),
        cheek,
      );
    }
    canvas.drawArc(
      Rect.fromCenter(
        center: headCenter + Offset(0, radius * 0.28),
        width: radius * 0.48,
        height: radius * 0.32,
      ),
      0.2,
      2.75,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawOutline(Canvas canvas, Path path, Paint outline, bool dashed) {
    if (!dashed) {
      canvas.drawPath(path, outline);
      return;
    }
    for (final metric in path.computeMetrics()) {
      for (var offset = 0.0; offset < metric.length; offset += 8) {
        canvas.drawPath(
          metric.extractPath(offset, (offset + 4).clamp(0, metric.length)),
          outline,
        );
      }
    }
  }

  void _drawCircleOutline(
    Canvas canvas,
    Offset center,
    double radius,
    Paint outline,
    bool dashed,
  ) {
    if (!dashed) {
      canvas.drawCircle(center, radius, outline);
      return;
    }
    final rect = Rect.fromCircle(center: center, radius: radius);
    const segments = 18;
    for (var i = 0; i < segments; i++) {
      if (i.isEven) {
        canvas.drawArc(
          rect,
          i * 3.141592653589793 * 2 / segments,
          3.141592653589793 * 2 / segments * 0.72,
          false,
          outline,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LayeredChildPainter oldDelegate) =>
      oldDelegate.isBoy != isBoy ||
      oldDelegate.ageMonths != ageMonths ||
      oldDelegate.childColor != childColor ||
      oldDelegate.referenceColor != referenceColor ||
      oldDelegate.heightRatio != heightRatio ||
      oldDelegate.weightRatio != weightRatio ||
      oldDelegate.headRatio != headRatio;
}

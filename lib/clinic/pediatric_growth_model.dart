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
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFF8FBFE), Color(0xFFEFF6FD)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accent.withValues(alpha: 0.12)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final figureWidth = (width - 18).clamp(132.0, 230.0);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: _figurePanel(
                      width: figureWidth,
                      title: tr('طفلك', 'Your child'),
                      subtitle: tr('القياسات الحالية', 'Current measurements'),
                      accent: accent,
                      reference: false,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _figurePanel(
                      width: figureWidth,
                      title: tr('المرجع العمري', 'Age reference'),
                      subtitle: 'P50 · ${isArabic ? 'المتوسط' : 'Median'}',
                      accent: const Color(0xFF2E9A6B),
                      reference: true,
                    ),
                  ),
                ],
              );
            },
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

  Widget _figurePanel({
    required double width,
    required String title,
    required String subtitle,
    required Color accent,
    required bool reference,
  }) {
    final weightMedian = growthRange(isBoy, GrowthMetric.weight, ageMonths).$2;
    final heightMedian = growthRange(isBoy, GrowthMetric.height, ageMonths).$2;
    final headMedian = growthRange(isBoy, GrowthMetric.head, ageMonths).$2;
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(
            color: accent,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(color: Color(0xFF718096), fontSize: 9.5),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: width,
          height: 225,
          child: CustomPaint(
            painter: _ChildSilhouettePainter(
              accent: accent,
              heightRatio: reference ? 1 : _ratio(height, heightMedian),
              weightRatio: reference ? 1 : _ratio(weight, weightMedian),
              headRatio: reference ? 1 : _ratio(head, headMedian),
              reference: reference,
            ),
          ),
        ),
      ],
    );
  }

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

class _ChildSilhouettePainter extends CustomPainter {
  _ChildSilhouettePainter({
    required this.accent,
    required this.heightRatio,
    required this.weightRatio,
    required this.headRatio,
    required this.reference,
  });

  final Color accent;
  final double heightRatio;
  final double weightRatio;
  final double headRatio;
  final bool reference;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.width / 2;
    final ground = size.height - 12;
    final totalHeight = 165 * heightRatio;
    final headRadius = 24 * headRatio;
    final shoulderWidth = 53 * weightRatio;
    final torsoHeight = totalHeight * 0.44;
    final bodyTop = ground - totalHeight + headRadius * 2;
    final headCenter = Offset(center, ground - totalHeight + headRadius);
    final fill = Paint()
      ..shader = LinearGradient(
        colors: [
          accent.withValues(alpha: reference ? 0.72 : 0.92),
          accent.withValues(alpha: 0.46),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    final outline = Paint()
      ..color = accent.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center, ground + 4),
        width: shoulderWidth * 1.55,
        height: 10,
      ),
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
        ..color = accent.withValues(alpha: 0.17),
    );
    canvas.drawCircle(headCenter, headRadius, fill);
    canvas.drawCircle(headCenter, headRadius, outline);

    final torso = Path()
      ..moveTo(center - shoulderWidth / 2, bodyTop + 3)
      ..quadraticBezierTo(
        center,
        bodyTop - 7,
        center + shoulderWidth / 2,
        bodyTop + 3,
      )
      ..quadraticBezierTo(
        center + shoulderWidth * 0.42,
        bodyTop + torsoHeight * 0.5,
        center + shoulderWidth * 0.28,
        bodyTop + torsoHeight,
      )
      ..lineTo(center - shoulderWidth * 0.28, bodyTop + torsoHeight)
      ..quadraticBezierTo(
        center - shoulderWidth * 0.42,
        bodyTop + torsoHeight * 0.5,
        center - shoulderWidth / 2,
        bodyTop + 3,
      )
      ..close();
    canvas.drawPath(torso, fill);
    canvas.drawPath(torso, outline);

    final limb = Paint()
      ..color = accent.withValues(alpha: 0.66)
      ..strokeWidth = 11 * weightRatio
      ..strokeCap = StrokeCap.round;
    final armStartY = bodyTop + 10;
    final armEndY = bodyTop + torsoHeight * 0.88;
    canvas.drawLine(
      Offset(center - shoulderWidth / 2 + 3, armStartY),
      Offset(center - shoulderWidth * 0.66, armEndY),
      limb,
    );
    canvas.drawLine(
      Offset(center + shoulderWidth / 2 - 3, armStartY),
      Offset(center + shoulderWidth * 0.66, armEndY),
      limb,
    );
    final legTop = bodyTop + torsoHeight - 3;
    canvas.drawLine(
      Offset(center - 11 * weightRatio, legTop),
      Offset(center - 15 * weightRatio, ground - 3),
      limb,
    );
    canvas.drawLine(
      Offset(center + 11 * weightRatio, legTop),
      Offset(center + 15 * weightRatio, ground - 3),
      limb,
    );

    final guide = Paint()
      ..color = accent.withValues(alpha: 0.25)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 5; i++) {
      final y = 14 + i * 46.0;
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), guide);
    }
  }

  @override
  bool shouldRepaint(covariant _ChildSilhouettePainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.heightRatio != heightRatio ||
      oldDelegate.weightRatio != weightRatio ||
      oldDelegate.headRatio != headRatio;
}

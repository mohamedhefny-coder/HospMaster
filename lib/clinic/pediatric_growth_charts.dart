import 'package:flutter/material.dart';

enum GrowthMetric { weight, height, head }

// Approximate WHO reference values at ages 0,3,6,9,12,18,24,36,48,60 months.
// Each row: P3, P50, P97.
const _ages = <double>[0, 3, 6, 9, 12, 18, 24, 36, 48, 60];

const _data = <(bool, GrowthMetric), List<(double, double, double)>>{
  (true, GrowthMetric.weight): [
    (2.5, 3.3, 4.3),
    (5.0, 6.4, 8.0),
    (6.4, 7.9, 9.8),
    (7.1, 8.9, 10.9),
    (7.7, 9.6, 11.8),
    (8.8, 10.9, 13.5),
    (9.7, 12.2, 15.3),
    (11.3, 14.3, 18.3),
    (12.7, 16.3, 21.2),
    (14.1, 18.3, 24.2),
  ],
  (false, GrowthMetric.weight): [
    (2.4, 3.2, 4.2),
    (4.5, 5.8, 7.5),
    (5.7, 7.3, 9.3),
    (6.5, 8.2, 10.5),
    (7.0, 8.9, 11.5),
    (8.1, 10.2, 13.2),
    (9.0, 11.5, 14.8),
    (10.8, 13.9, 18.1),
    (12.3, 16.1, 21.5),
    (13.7, 18.2, 24.9),
  ],
  (true, GrowthMetric.height): [
    (46.3, 49.9, 53.4),
    (57.3, 61.4, 65.5),
    (63.3, 67.6, 71.9),
    (67.5, 72.0, 76.5),
    (71.0, 75.7, 80.5),
    (76.9, 82.3, 87.7),
    (81.0, 87.1, 93.2),
    (88.7, 96.1, 103.5),
    (94.9, 103.3, 111.7),
    (100.7, 110.0, 119.2),
  ],
  (false, GrowthMetric.height): [
    (45.6, 49.1, 52.7),
    (55.6, 59.8, 64.0),
    (61.2, 65.7, 70.3),
    (65.3, 70.1, 75.0),
    (68.9, 74.0, 79.2),
    (74.9, 80.7, 86.5),
    (79.6, 86.4, 93.1),
    (87.4, 95.1, 102.7),
    (94.1, 102.7, 111.3),
    (99.9, 109.4, 118.9),
  ],
  (true, GrowthMetric.head): [
    (32.1, 34.5, 36.9),
    (38.1, 40.5, 42.9),
    (40.9, 43.3, 45.8),
    (42.5, 45.0, 47.4),
    (43.5, 46.1, 48.6),
    (44.7, 47.4, 50.0),
    (45.7, 48.3, 50.9),
    (46.8, 49.5, 52.0),
    (47.6, 50.2, 52.8),
    (48.3, 50.7, 53.3),
  ],
  (false, GrowthMetric.head): [
    (31.7, 33.9, 36.1),
    (37.1, 39.5, 41.9),
    (39.6, 42.2, 44.8),
    (41.2, 43.8, 46.4),
    (42.2, 44.9, 47.5),
    (43.5, 46.2, 48.9),
    (44.6, 47.2, 49.9),
    (45.6, 48.5, 51.2),
    (46.4, 49.2, 52.0),
    (47.2, 49.8, 52.6),
  ],
};

/// Interpolated (min, median, max) normal range for [ageMonths].
(double, double, double) growthRange(
  bool isBoy,
  GrowthMetric metric,
  double ageMonths,
) {
  final rows = _data[(isBoy, metric)]!;
  final a = ageMonths.clamp(_ages.first, _ages.last).toDouble();
  var i = 0;
  while (i < _ages.length - 2 && a > _ages[i + 1]) {
    i++;
  }
  final t = (a - _ages[i]) / (_ages[i + 1] - _ages[i]);
  double lerp(double x, double y) => x + (y - x) * t;
  return (
    lerp(rows[i].$1, rows[i + 1].$1),
    lerp(rows[i].$2, rows[i + 1].$2),
    lerp(rows[i].$3, rows[i + 1].$3),
  );
}

class GrowthChartsSection extends StatelessWidget {
  const GrowthChartsSection({
    super.key,
    required this.isBoy,
    required this.ageMonths,
    required this.weight,
    required this.height,
    required this.head,
    this.isArabic = true,
  });

  final bool isBoy;
  final double? ageMonths;
  final double? weight;
  final double? height;
  final double? head;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    String tr(String ar, String en) => isArabic ? ar : en;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr(
            'منحنيات النمو (مرجع منظمة الصحة العالمية التقريبي، 0-5 سنوات)',
            'Growth charts (approx. WHO reference, 0-5 years)',
          ),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        const SizedBox(height: 8),
        _chart(
          tr('منحنى الوزن (كجم)', 'Weight curve (kg)'),
          GrowthMetric.weight,
          weight,
        ),
        _chart(
          tr('منحنى الطول (سم)', 'Height curve (cm)'),
          GrowthMetric.height,
          height,
        ),
        _chart(
          tr('منحنى محيط الرأس (سم)', 'Head circumference curve (cm)'),
          GrowthMetric.head,
          head,
        ),
        Text(
          tr(
            'الحدود: الأدنى = 3%، الأقصى = 97%، الخط المتقطع = المتوسط.',
            'Bounds: min = 3rd, max = 97th percentile, dashed = median.',
          ),
          style: const TextStyle(fontSize: 11, color: Color(0xFF718096)),
        ),
      ],
    );
  }

  Widget _chart(String title, GrowthMetric metric, double? value) {
    final age = ageMonths;
    String? status;
    if (age != null && value != null) {
      final (lo, _, hi) = growthRange(isBoy, metric, age);
      status = value < lo
          ? (isArabic ? 'أقل من الطبيعي' : 'Below normal range')
          : value > hi
          ? (isArabic ? 'أعلى من الطبيعي' : 'Above normal range')
          : (isArabic ? 'ضمن الطبيعي' : 'Within normal range');
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              if (status != null)
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: status.contains('ضمن') || status.contains('Within')
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFFD32F2F),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 170,
            child: CustomPaint(
              size: Size.infinite,
              painter: _GrowthPainter(
                isBoy: isBoy,
                metric: metric,
                ageMonths: age,
                value: value,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GrowthPainter extends CustomPainter {
  _GrowthPainter({
    required this.isBoy,
    required this.metric,
    required this.ageMonths,
    required this.value,
  });

  final bool isBoy;
  final GrowthMetric metric;
  final double? ageMonths;
  final double? value;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, bottom = 18.0, top = 6.0, right = 6.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    final rows = _data[(isBoy, metric)]!;
    var minV = rows.map((r) => r.$1).reduce((a, b) => a < b ? a : b);
    var maxV = rows.map((r) => r.$3).reduce((a, b) => a > b ? a : b);
    if (value != null) {
      if (value! < minV) minV = value!;
      if (value! > maxV) maxV = value!;
    }
    final span = maxV - minV;
    minV -= span * 0.04;
    maxV += span * 0.04;

    double x(double m) => plot.left + m / 60 * plot.width;
    double y(double v) =>
        plot.bottom - (v - minV) / (maxV - minV) * plot.height;

    canvas.drawRect(plot, Paint()..color = const Color(0xFFF7FBFF));

    final grid = Paint()
      ..color = const Color(0xFFDCEBF9)
      ..strokeWidth = 1;
    void label(String s, Offset o, {bool centerX = false}) {
      final tp = TextPainter(
        text: TextSpan(
          text: s,
          style: const TextStyle(fontSize: 9, color: Color(0xFF718096)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, centerX ? o - Offset(tp.width / 2, 0) : o);
    }

    for (var yr = 0; yr <= 5; yr++) {
      final px = x(yr * 12.0);
      canvas.drawLine(Offset(px, plot.top), Offset(px, plot.bottom), grid);
      label('${yr}y', Offset(px, plot.bottom + 3), centerX: true);
    }
    for (var i = 0; i <= 4; i++) {
      final v = minV + (maxV - minV) * i / 4;
      final py = y(v);
      canvas.drawLine(Offset(plot.left, py), Offset(plot.right, py), grid);
      label(v.toStringAsFixed(0), Offset(2, py - 5));
    }

    final band = Path()..moveTo(x(_ages.first), y(rows.first.$3));
    for (var i = 1; i < rows.length; i++) {
      band.lineTo(x(_ages[i]), y(rows[i].$3));
    }
    for (var i = rows.length - 1; i >= 0; i--) {
      band.lineTo(x(_ages[i]), y(rows[i].$1));
    }
    band.close();
    canvas.drawPath(band, Paint()..color = const Color(0x2643A047));

    Path line(double Function((double, double, double)) pick) {
      final p = Path()..moveTo(x(_ages.first), y(pick(rows.first)));
      for (var i = 1; i < rows.length; i++) {
        p.lineTo(x(_ages[i]), y(pick(rows[i])));
      }
      return p;
    }

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFFD32F2F);
    canvas.drawPath(line((r) => r.$1), edge);
    canvas.drawPath(line((r) => r.$3), edge);

    final median = line((r) => r.$2);
    final mPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF2E7D32);
    for (final m in median.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 8) {
        canvas.drawPath(m.extractPath(d, (d + 4).clamp(0, m.length)), mPaint);
      }
    }

    if (ageMonths != null && value != null) {
      final c = Offset(x(ageMonths!.clamp(0, 60).toDouble()), y(value!));
      canvas.drawCircle(c, 6, Paint()..color = Colors.white);
      canvas.drawCircle(c, 4.5, Paint()..color = const Color(0xFF1E88E5));
    }
  }

  @override
  bool shouldRepaint(_GrowthPainter old) =>
      old.isBoy != isBoy ||
      old.metric != metric ||
      old.ageMonths != ageMonths ||
      old.value != value;
}

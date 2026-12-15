import 'package:flutter/material.dart';

import 'pediatric_growth_charts.dart';

class GrowthChartPoint {
  const GrowthChartPoint({required this.ageMonths, required this.value});

  final double ageMonths;
  final double value;
}

class AdvancedPediatricGrowthCharts extends StatefulWidget {
  const AdvancedPediatricGrowthCharts({
    super.key,
    required this.isBoy,
    required this.ageMonths,
    required this.isArabic,
    required this.weight,
    required this.height,
    required this.head,
    this.weightHistory = const [],
    this.heightHistory = const [],
    this.headHistory = const [],
  });

  final bool isBoy;
  final double? ageMonths;
  final bool isArabic;
  final double? weight;
  final double? height;
  final double? head;
  final List<GrowthChartPoint> weightHistory;
  final List<GrowthChartPoint> heightHistory;
  final List<GrowthChartPoint> headHistory;

  @override
  State<AdvancedPediatricGrowthCharts> createState() =>
      _AdvancedPediatricGrowthChartsState();
}

class _AdvancedPediatricGrowthChartsState
    extends State<AdvancedPediatricGrowthCharts> {
  GrowthMetric _metric = GrowthMetric.weight;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final accent = widget.isBoy
        ? const Color(0xFF1E88E5)
        : const Color(0xFFEC5B9A);
    final metric = _metric;
    final value = switch (metric) {
      GrowthMetric.weight => widget.weight,
      GrowthMetric.height => widget.height,
      GrowthMetric.head => widget.head,
    };
    final history = switch (metric) {
      GrowthMetric.weight => widget.weightHistory,
      GrowthMetric.height => widget.heightHistory,
      GrowthMetric.head => widget.headHistory,
    };
    final sortedHistory = [...history]
      ..sort((a, b) => a.ageMonths.compareTo(b.ageMonths));
    final latestHistory = sortedHistory.lastOrNull;
    final unit = metric == GrowthMetric.weight ? 'kg' : 'cm';
    final displayAge = widget.ageMonths ?? latestHistory?.ageMonths;
    final range = displayAge == null
        ? null
        : growthRange(widget.isBoy, metric, displayAge);
    final displayValue = value ?? latestHistory?.value;
    final within =
        displayValue != null &&
        range != null &&
        displayValue >= range.$1 &&
        displayValue <= range.$3;
    final below =
        displayValue != null && range != null && displayValue < range.$1;
    final statusColor = within
        ? const Color(0xFF16865B)
        : const Color(0xFFD84C4C);
    final status = displayValue == null || range == null
        ? tr('لا توجد قراءة', 'No reading')
        : within
        ? tr('ضمن المرجع العمري', 'Within age reference')
        : below
        ? tr('أقل من المرجع', 'Below reference')
        : tr('أعلى من المرجع', 'Above reference');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _metricChip(
              GrowthMetric.weight,
              tr('الوزن', 'Weight'),
              Icons.monitor_weight_outlined,
            ),
            _metricChip(
              GrowthMetric.height,
              tr('الطول', 'Height'),
              Icons.height_rounded,
            ),
            _metricChip(
              GrowthMetric.head,
              tr('محيط الرأس', 'Head'),
              Icons.face_rounded,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _heroMetric(
                displayValue == null
                    ? '—'
                    : '${displayValue.toStringAsFixed(1)} $unit',
                tr('آخر قياس مسجل', 'Latest recorded reading'),
                accent,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _heroMetric(
                range == null
                    ? '—'
                    : '${range.$1.toStringAsFixed(1)}–${range.$3.toStringAsFixed(1)} $unit',
                tr('المدى المرجعي', 'Reference range'),
                statusColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: statusColor.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              Icon(
                within ? Icons.verified_rounded : Icons.insights_rounded,
                color: statusColor,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              if (range != null)
                Text(
                  'P50 ${range.$2.toStringAsFixed(1)} $unit',
                  style: const TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        AspectRatio(
          aspectRatio: 1.45,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: CustomPaint(
              key: Key(
                'pediatric-growth-curve-${metric.name}-${history.length}',
              ),
              painter: _AdvancedGrowthPainter(
                isBoy: widget.isBoy,
                metric: metric,
                ageMonths: widget.ageMonths,
                value: value,
                history: history,
                accent: accent,
              ),
            ),
          ),
        ),
        const SizedBox(height: 9),
        _legend(),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.055),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.11)),
          ),
          child: Row(
            children: [
              Icon(Icons.show_chart_rounded, color: accent, size: 17),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  tr(
                    '${history.length} قراءة مرتبطة بتواريخ الزيارات والقياسات',
                    '${history.length} readings connected from visit and measurement dates',
                  ),
                  style: TextStyle(
                    color: accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr(
            'منحنيات WHO تقريبية للنمو من الولادة حتى 5 سنوات. المتابعة السريرية مطلوبة عند الخروج عن المدى.',
            'Approximate WHO growth reference from birth to 5 years. Clinical review is required outside the range.',
          ),
          style: const TextStyle(
            color: Color(0xFF718096),
            fontSize: 10.5,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _metricChip(GrowthMetric metric, String label, IconData icon) {
    final selected = _metric == metric;
    final accent = widget.isBoy
        ? const Color(0xFF1E88E5)
        : const Color(0xFFEC5B9A);
    return ChoiceChip(
      avatar: Icon(icon, size: 17),
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _metric = metric),
      selectedColor: accent.withValues(alpha: 0.14),
      side: BorderSide(
        color: selected
            ? accent.withValues(alpha: 0.45)
            : const Color(0xFFDCE7F1),
      ),
      labelStyle: TextStyle(
        color: selected ? accent : const Color(0xFF52657A),
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _heroMetric(String value, String label, Color color) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: color.withValues(alpha: 0.14)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF718096),
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _legend() => Wrap(
    spacing: 12,
    runSpacing: 6,
    children: [
      _legendItem(
        widget.isBoy ? const Color(0xFF1E88E5) : const Color(0xFFEC5B9A),
        tr('مسار الطفل', 'Child path'),
      ),
      _legendItem(
        const Color(0xFF2E9A6B),
        tr('المتوسط المرجعي', 'Reference median'),
      ),
      _legendItem(
        const Color(0xFFE07171),
        tr('الحد الأدنى/الأقصى', 'Lower/upper range'),
      ),
    ],
  );

  Widget _legendItem(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: 4,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(
          color: Color(0xFF64748B),
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _AdvancedGrowthPainter extends CustomPainter {
  _AdvancedGrowthPainter({
    required this.isBoy,
    required this.metric,
    required this.ageMonths,
    required this.value,
    required this.history,
    required this.accent,
  });

  final bool isBoy;
  final GrowthMetric metric;
  final double? ageMonths;
  final double? value;
  final List<GrowthChartPoint> history;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 43.0, right = 16.0, top = 20.0, bottom = 31.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          colors: const [
            Color(0xFFFBFDFF),
            Color(0xFFEAF4FC),
            Color(0xFFF4FAFE),
          ],
          stops: const [0, 0.62, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Offset.zero & size),
    );

    final furthestHistory = history.isEmpty
        ? 0.0
        : history
              .map((point) => point.ageMonths)
              .reduce((a, b) => a > b ? a : b);
    final maxAgeMonths = [
      60.0,
      ageMonths ?? 0,
      furthestHistory,
    ].reduce((a, b) => a > b ? a : b);
    final samples = [
      for (var month = 0.0; month <= maxAgeMonths; month += 3)
        (month, growthRange(isBoy, metric, month)),
    ];
    if (samples.last.$1 < maxAgeMonths) {
      samples.add((maxAgeMonths, growthRange(isBoy, metric, maxAgeMonths)));
    }
    var minY = samples
        .map((sample) => sample.$2.$1)
        .reduce((a, b) => a < b ? a : b);
    var maxY = samples
        .map((sample) => sample.$2.$3)
        .reduce((a, b) => a > b ? a : b);
    for (final point in history) {
      if (point.value < minY) minY = point.value;
      if (point.value > maxY) maxY = point.value;
    }
    if (value != null) {
      if (value! < minY) minY = value!;
      if (value! > maxY) maxY = value!;
    }
    final pad = (maxY - minY) * 0.10;
    minY -= pad;
    maxY += pad;

    double x(double month) =>
        plot.left + (month.clamp(0, maxAgeMonths) / maxAgeMonths) * plot.width;
    double y(double reading) =>
        plot.bottom - ((reading - minY) / (maxY - minY)) * plot.height;

    final grid = Paint()
      ..color = const Color(0xFFD5E5F1)
      ..strokeWidth = 1;
    final yearTicks = (maxAgeMonths / 12).ceil();
    for (var i = 0; i <= yearTicks; i++) {
      final month = (i * 12.0).clamp(0, maxAgeMonths).toDouble();
      final px = x(month);
      canvas.drawLine(Offset(px, plot.top), Offset(px, plot.bottom), grid);
      _drawText(canvas, '${i}y', Offset(px, plot.bottom + 7), centered: true);
    }
    for (var i = 0; i <= 4; i++) {
      final reading = minY + (maxY - minY) * i / 4;
      final py = y(reading);
      canvas.drawLine(Offset(plot.left, py), Offset(plot.right, py), grid);
      _drawText(canvas, reading.toStringAsFixed(0), Offset(4, py - 6));
    }

    final upper = Path();
    final lower = Path();
    for (var i = 0; i < samples.length; i++) {
      final point = samples[i];
      final position = Offset(x(point.$1), y(point.$2.$3));
      if (i == 0) {
        upper.moveTo(position.dx, position.dy);
      } else {
        upper.lineTo(position.dx, position.dy);
      }
    }
    for (var i = samples.length - 1; i >= 0; i--) {
      final point = samples[i];
      final position = Offset(x(point.$1), y(point.$2.$1));
      if (i == samples.length - 1) {
        lower.moveTo(position.dx, position.dy);
      } else {
        lower.lineTo(position.dx, position.dy);
      }
    }
    final band = Path.from(upper)
      ..addPath(lower, Offset.zero)
      ..close();
    canvas.drawPath(
      band,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x2646A977), Color(0x1046A977)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(plot),
    );

    _drawSeries(
      canvas,
      samples,
      (range) => range.$3,
      x,
      y,
      const Color(0xFFE07171),
      1.8,
    );
    _drawSeries(
      canvas,
      samples,
      (range) => range.$1,
      x,
      y,
      const Color(0xFFE07171),
      1.8,
    );
    _drawSeries(
      canvas,
      samples,
      (range) => range.$2,
      x,
      y,
      const Color(0xFF2E9A6B),
      2.1,
      dashed: true,
    );

    final sorted = [...history]
      ..sort((a, b) => a.ageMonths.compareTo(b.ageMonths));
    if (sorted.isNotEmpty) {
      final points = [
        for (final item in sorted) Offset(x(item.ageMonths), y(item.value)),
      ];
      final historyPath = _smoothPath(points);
      canvas.drawPath(
        historyPath,
        Paint()
          ..color = accent.withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        historyPath,
        Paint()
          ..shader = SweepGradient(
            center: Alignment.centerLeft,
            colors: [
              accent.withValues(alpha: 0.72),
              accent,
              accent.withValues(alpha: 0.84),
            ],
          ).createShader(plot)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round,
      );
      for (var i = 0; i < points.length; i++) {
        final point = points[i];
        canvas.drawCircle(
          point,
          i == points.length - 1 ? 6.5 : 5.2,
          Paint()..color = accent.withValues(alpha: 0.17),
        );
        canvas.drawCircle(point, 3.5, Paint()..color = Colors.white);
        canvas.drawCircle(point, 2.4, Paint()..color = accent);
      }
    }

    if (ageMonths != null && value != null) {
      final point = Offset(x(ageMonths!), y(value!));
      canvas.drawLine(
        Offset(point.dx, plot.top),
        Offset(point.dx, plot.bottom),
        Paint()
          ..color = accent.withValues(alpha: 0.25)
          ..strokeWidth = 1.2,
      );
      canvas.drawCircle(
        point,
        11,
        Paint()..color = accent.withValues(alpha: 0.13),
      );
      canvas.drawCircle(point, 6.2, Paint()..color = Colors.white);
      canvas.drawCircle(point, 4.2, Paint()..color = accent);
      final label = value!.toStringAsFixed(1);
      final labelPaint = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final box = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(point.dx, (point.dy - 18).clamp(top + 8, size.height)),
          width: labelPaint.width + 12,
          height: 20,
        ),
        const Radius.circular(10),
      );
      canvas.drawRRect(box, Paint()..color = accent);
      labelPaint.paint(canvas, Offset(box.left + 6, box.top + 4));
    }
  }

  Path _smoothPath(List<Offset> points) {
    final path = Path();
    if (points.isEmpty) return path;
    path.moveTo(points.first.dx, points.first.dy);
    if (points.length == 1) return path;
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = i == 0 ? points[i] : points[i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = i + 2 < points.length ? points[i + 2] : p2;
      final control1 = Offset(
        p1.dx + (p2.dx - p0.dx) / 6,
        p1.dy + (p2.dy - p0.dy) / 6,
      );
      final control2 = Offset(
        p2.dx - (p3.dx - p1.dx) / 6,
        p2.dy - (p3.dy - p1.dy) / 6,
      );
      path.cubicTo(
        control1.dx,
        control1.dy,
        control2.dx,
        control2.dy,
        p2.dx,
        p2.dy,
      );
    }
    return path;
  }

  void _drawSeries(
    Canvas canvas,
    List<(double, (double, double, double))> samples,
    double Function((double, double, double)) read,
    double Function(double) x,
    double Function(double) y,
    Color color,
    double width, {
    bool dashed = false,
  }) {
    final path = Path();
    for (var i = 0; i < samples.length; i++) {
      final p = Offset(x(samples[i].$1), y(read(samples[i].$2)));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    if (!dashed) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      for (var offset = 0.0; offset < metric.length; offset += 10) {
        canvas.drawPath(
          metric.extractPath(offset, (offset + 5).clamp(0, metric.length)),
          paint,
        );
      }
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset point, {
    bool centered = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Color(0xFF70879A),
          fontSize: 9,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      centered ? point - Offset(painter.width / 2, 0) : point,
    );
  }

  @override
  bool shouldRepaint(covariant _AdvancedGrowthPainter oldDelegate) =>
      oldDelegate.isBoy != isBoy ||
      oldDelegate.metric != metric ||
      oldDelegate.ageMonths != ageMonths ||
      oldDelegate.value != value ||
      oldDelegate.history != history;
}

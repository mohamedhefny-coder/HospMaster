import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'obgyn_followup_forms.dart';
import 'obgyn_patient_form_page.dart';
import 'obgyn_patient_repository.dart';
import 'obgyn_records.dart';
import 'obgyn_widgets.dart';

const _ink = Color(0xFF1E1B3A);
const _muted = Color(0xFF6B7280);
const _violet = Color(0xFF7C4DFF);
const _rose = Color(0xFFD6457F);
const _teal = Color(0xFF0EA5A4);
const _amber = Color(0xFFF59E0B);
const _blue = Color(0xFF3B82F6);
const _red = Color(0xFFEF4444);
const _maxImageBytes = 10 * 1024 * 1024;
const _collapsedVisits = 4;

Color _typeColor(String type) => switch (type) {
  'Antenatal' => _rose,
  'Gynecology' => _violet,
  'Postnatal' => _teal,
  'Fertility' => _amber,
  _ => _muted,
};

String _typeLabel(String type) => switch (type) {
  'Antenatal' => 'متابعة حمل',
  'Gynecology' => 'كشف نساء',
  'Postnatal' => 'ما بعد الولادة',
  'Fertility' => 'تأخر الإنجاب',
  _ => 'زيارة',
};

String _trim(double value) =>
    value == value.roundToDouble() ? value.toInt().toString() : '$value';

/// Visits log, antenatal card and ultrasound scans of one OB/GYN patient.
class ObgynFollowUpSections extends StatefulWidget {
  const ObgynFollowUpSections({
    super.key,
    required this.repository,
    required this.patient,
  });

  final ObgynPatientRepository repository;
  final ClinicPatient patient;

  @override
  State<ObgynFollowUpSections> createState() => _ObgynFollowUpSectionsState();
}

class _ObgynFollowUpSectionsState extends State<ObgynFollowUpSections> {
  List<ObgynVisit> _visits = [];
  List<ObgynUltrasound> _scans = [];
  final _urls = <String, Future<String>>{};
  bool _loading = true;
  bool _busy = false;
  bool _showAllVisits = false;
  String? _error;

  String get _patientId => widget.patient.id!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.repository.fetchVisits(_patientId),
        widget.repository.fetchUltrasounds(_patientId),
      ]);
      if (!mounted) return;
      setState(() {
        _visits = results[0] as List<ObgynVisit>;
        _scans = results[1] as List<ObgynUltrasound>;
        _loading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = describeObgynPatientStorageError(error);
        _loading = false;
      });
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } on Exception catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(describeObgynPatientStorageError(error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _addVisit() async {
    final draft = await showObgynVisitSheet(context, patient: widget.patient);
    if (draft == null || !mounted) return;
    await _run(() async {
      final saved = await widget.repository.addVisit(draft);
      if (!mounted) return;
      setState(
        () =>
            _visits = [..._visits, saved]
              ..sort((a, b) => a.visitDate.compareTo(b.visitDate)),
      );
    });
  }

  Future<void> _deleteVisit(ObgynVisit visit) async {
    if (visit.id == null || !await _confirm('حذف هذه الزيارة؟')) return;
    await _run(() async {
      await widget.repository.deleteVisit(visit.id!);
      if (mounted) setState(() => _visits = _visits..remove(visit));
    });
  }

  Future<void> _addScan() async {
    final result = await showObgynUltrasoundSheet(
      context,
      patient: widget.patient,
    );
    if (result == null || !mounted) return;
    final (draft, files) = result;
    await _run(() async {
      final repository = widget.repository;
      final uploaded = <String>[];
      try {
        for (final file in files) {
          final bytes = await file.readAsBytes();
          if (bytes.lengthInBytes > _maxImageBytes) {
            throw Exception('حجم الصورة يتجاوز الحد المسموح (10 ميجابايت)');
          }
          uploaded.add(
            await repository.uploadImage(
              _patientId,
              bytes,
              file.name,
              _contentType(file),
            ),
          );
        }
        final saved = await repository.addUltrasound(
          draft.withImages(uploaded),
        );
        if (!mounted) return;
        setState(
          () =>
              _scans = [..._scans, saved]
                ..sort((a, b) => a.scanDate.compareTo(b.scanDate)),
        );
      } on Exception {
        await repository.removeImages(uploaded);
        rethrow;
      }
    });
  }

  Future<void> _deleteScan(ObgynUltrasound scan) async {
    if (scan.id == null || !await _confirm('حذف فحص السونار؟')) return;
    await _run(() async {
      await widget.repository.deleteUltrasound(scan);
      if (mounted) setState(() => _scans = _scans..remove(scan));
    });
  }

  String _contentType(XFile file) {
    final extension = file.name.split('.').last.toLowerCase();
    return file.mimeType ??
        switch (extension) {
          'png' => 'image/png',
          'webp' => 'image/webp',
          'heic' => 'image/heic',
          _ => 'image/jpeg',
        };
  }

  Future<String> _urlFor(String path) =>
      _urls.putIfAbsent(path, () => widget.repository.imageUrl(path));

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const ObgynGlassSection(
        title: 'المتابعة · Follow-up',
        icon: Icons.timeline_rounded,
        color: _violet,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }
    if (_error != null) {
      return ObgynGlassSection(
        title: 'المتابعة · Follow-up',
        icon: Icons.timeline_rounded,
        color: _violet,
        child: Column(
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }
    final showAntenatal =
        widget.patient.pregnant || _visits.any((v) => v.hasAntenatalData);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _visitsSection(),
        if (showAntenatal) ...[const SizedBox(height: 12), _antenatalSection()],
        const SizedBox(height: 12),
        _ultrasoundSection(),
      ],
    );
  }

  Widget _addButton(String label, Color color, VoidCallback onTap) =>
      FilledButton.icon(
        onPressed: _busy ? null : onTap,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: const StadiumBorder(),
        ),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      );

  Widget _chip(IconData icon, String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _empty(String text) => Text(
    text,
    style: const TextStyle(
      color: _muted,
      fontSize: 12.5,
      fontStyle: FontStyle.italic,
    ),
  );

  Widget _deleteButton(VoidCallback onTap) => IconButton(
    tooltip: 'حذف',
    visualDensity: VisualDensity.compact,
    onPressed: _busy ? null : onTap,
    icon: const Icon(Icons.delete_outline_rounded, size: 19, color: _red),
  );

  Widget _visitsSection() {
    final ordered = _visits.reversed.toList(growable: false);
    final shown = _showAllVisits
        ? ordered
        : ordered.take(_collapsedVisits).toList(growable: false);
    return ObgynGlassSection(
      title: 'سجل الزيارات · Visits (${_visits.length})',
      icon: Icons.event_repeat_rounded,
      color: _violet,
      trailing: _addButton('زيارة', _violet, _addVisit),
      child: ordered.isEmpty
          ? _empty('لا توجد زيارات متابعة مسجلة')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final visit in shown) ...[
                  _visitTile(visit),
                  const SizedBox(height: 8),
                ],
                if (ordered.length > _collapsedVisits)
                  TextButton(
                    onPressed: () =>
                        setState(() => _showAllVisits = !_showAllVisits),
                    child: Text(
                      _showAllVisits
                          ? 'عرض أقل'
                          : 'عرض الكل (${ordered.length})',
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _visitTile(ObgynVisit visit) {
    final color = _typeColor(visit.visitType);
    final ga = visit.gestationalDays;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 4, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: BorderDirectional(start: BorderSide(color: color, width: 3.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  visit.visitDate.day.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: color,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                Text(
                  '${visit.visitDate.month.toString().padLeft(2, '0')}/'
                  '${(visit.visitDate.year % 100).toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _typeLabel(visit.visitType),
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (visit.complaint.isNotEmpty)
                  Text(
                    visit.complaint,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    if (ga != null)
                      _chip(
                        Icons.timelapse_rounded,
                        formatGestationalDays(ga),
                        _rose,
                      ),
                    if (visit.bp.isNotEmpty)
                      _chip(Icons.favorite_rounded, visit.bp, _red),
                    if (visit.pulse != null)
                      _chip(
                        Icons.monitor_heart_rounded,
                        'نبض ${visit.pulse}',
                        _red,
                      ),
                    if (visit.weight != null)
                      _chip(
                        Icons.monitor_weight_rounded,
                        '${_trim(visit.weight!)} kg',
                        _blue,
                      ),
                    if (visit.hemoglobin != null)
                      _chip(
                        Icons.bloodtype_rounded,
                        'Hb ${_trim(visit.hemoglobin!)}',
                        _rose,
                      ),
                    if (visit.nextVisit != null)
                      _chip(
                        Icons.event_available_rounded,
                        'القادمة ${formatObgynDate(visit.nextVisit!)}',
                        _teal,
                      ),
                  ],
                ),
                if (visit.notes.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    visit.notes,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          _deleteButton(() => _deleteVisit(visit)),
        ],
      ),
    );
  }

  Widget _antenatalSection() {
    final rows = _visits.where((v) => v.hasAntenatalData).toList();
    final weightPoints = [
      for (final v in rows)
        if (v.weight != null && v.gestationalDays != null)
          Offset(v.gestationalDays! / 7, v.weight!),
    ];
    final fundalPoints = [
      for (final v in rows)
        if (v.fundalHeight != null && v.gestationalDays != null)
          Offset(v.gestationalDays! / 7, v.fundalHeight!),
      for (final s in _scans)
        if (s.fundalHeight != null && s.gestationalDays != null)
          Offset(s.gestationalDays! / 7, s.fundalHeight!),
    ];
    String cell(String value) => value.isEmpty ? '—' : value;
    const headStyle = TextStyle(
      color: _rose,
      fontSize: 11,
      fontWeight: FontWeight.w900,
    );
    const cellStyle = TextStyle(
      color: _ink,
      fontSize: 12,
      fontWeight: FontWeight.w700,
    );
    return ObgynGlassSection(
      title: 'متابعة الحمل · Antenatal card',
      icon: Icons.pregnant_woman_rounded,
      color: _rose,
      child: rows.isEmpty
          ? _empty('سجّل زيارة "متابعة حمل" لتظهر هنا بطاقة المتابعة')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 34,
                    dataRowMinHeight: 34,
                    dataRowMaxHeight: 38,
                    columnSpacing: 18,
                    horizontalMargin: 6,
                    headingTextStyle: headStyle,
                    dataTextStyle: cellStyle,
                    columns: const [
                      DataColumn(label: Text('الأسبوع')),
                      DataColumn(label: Text('التاريخ')),
                      DataColumn(label: Text('الضغط')),
                      DataColumn(label: Text('النبض')),
                      DataColumn(label: Text('الوزن')),
                      DataColumn(label: Text('Hb')),
                      DataColumn(label: Text('وذمة')),
                      DataColumn(label: Text('بروتين')),
                    ],
                    rows: [
                      for (final v in rows)
                        DataRow(
                          cells: [
                            DataCell(
                              Text(
                                v.gestationalDays == null
                                    ? '—'
                                    : formatGestationalDays(v.gestationalDays!),
                              ),
                            ),
                            DataCell(Text(formatObgynDate(v.visitDate))),
                            DataCell(Text(cell(v.bp))),
                            DataCell(Text(v.pulse?.toString() ?? '—')),
                            DataCell(
                              Text(v.weight == null ? '—' : _trim(v.weight!)),
                            ),
                            DataCell(
                              Text(
                                v.hemoglobin == null
                                    ? '—'
                                    : _trim(v.hemoglobin!),
                              ),
                            ),
                            DataCell(Text(cell(v.edema))),
                            DataCell(Text(cell(v.urineProtein))),
                          ],
                        ),
                    ],
                  ),
                ),
                if (weightPoints.length >= 2) ...[
                  const SizedBox(height: 10),
                  _TrendChart(
                    title: 'الوزن (kg) مقابل أسبوع الحمل',
                    points: weightPoints,
                    color: _blue,
                  ),
                ],
                if (fundalPoints.length >= 2) ...[
                  const SizedBox(height: 10),
                  _TrendChart(
                    title: 'ارتفاع الرحم (cm) · النطاق الطبيعي ±2 بين 24-36',
                    points: fundalPoints,
                    color: _rose,
                    fundalBand: true,
                  ),
                ],
              ],
            ),
    );
  }

  Widget _ultrasoundSection() {
    final efwPoints = [
      for (final s in _scans)
        if (s.efw != null && s.gestationalDays != null)
          Offset(s.gestationalDays! / 7, s.efw!),
    ];
    return ObgynGlassSection(
      title: 'السونار · Ultrasound (${_scans.length})',
      icon: Icons.graphic_eq_rounded,
      color: _teal,
      trailing: _addButton('فحص', _teal, _addScan),
      child: _scans.isEmpty
          ? _empty('لا توجد فحوصات سونار مسجلة')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final scan in _scans.reversed) ...[
                  _scanTile(scan),
                  const SizedBox(height: 8),
                ],
                if (efwPoints.length >= 2)
                  _TrendChart(
                    title: 'وزن الجنين التقديري EFW (g)',
                    points: efwPoints,
                    color: _teal,
                  ),
              ],
            ),
    );
  }

  Widget _scanTile(ObgynUltrasound scan) {
    final measures = <(String, double?, String)>[
      ('BPD', scan.bpd, 'mm'),
      ('HC', scan.hc, 'mm'),
      ('AC', scan.ac, 'mm'),
      ('FL', scan.fl, 'mm'),
      ('EFW', scan.efw, 'g'),
      ('AFI', scan.afi, 'cm'),
      ('Fundal', scan.fundalHeight, 'cm'),
    ];
    final ga = scan.gestationalDays;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: _teal.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: BorderDirectional(
          start: const BorderSide(color: _teal, width: 3.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      formatObgynDate(scan.scanDate),
                      style: const TextStyle(
                        color: _teal,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (ga != null) ...[
                      const SizedBox(width: 8),
                      _chip(
                        Icons.timelapse_rounded,
                        formatGestationalDays(ga),
                        _rose,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    for (final (label, value, unit) in measures)
                      if (value != null)
                        _chip(
                          Icons.straighten_rounded,
                          '$label ${_trim(value)} $unit',
                          _teal,
                        ),
                    if (scan.fetalHeartRate != null)
                      _chip(
                        Icons.monitor_heart_rounded,
                        'FHR ${scan.fetalHeartRate}',
                        _red,
                      ),
                    if (scan.presentation.isNotEmpty)
                      _chip(
                        Icons.child_care_rounded,
                        scan.presentation,
                        _violet,
                      ),
                    if (scan.placenta.isNotEmpty)
                      _chip(Icons.circle_outlined, scan.placenta, _amber),
                  ],
                ),
                if (scan.findings.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    scan.findings,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 12.5,
                      height: 1.3,
                    ),
                  ),
                ],
                if (scan.images.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final (index, path) in scan.images.indexed)
                        InkWell(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => ObgynPhotoViewer(
                              count: scan.images.length,
                              initialIndex: index,
                              urlAt: (i) => _urlFor(scan.images[i]),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 64,
                              height: 64,
                              child: ObgynPhotoImage(
                                url: _urlFor(path),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          _deleteButton(() => _deleteScan(scan)),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({
    required this.title,
    required this.points,
    required this.color,
    this.fundalBand = false,
  });

  final String title;
  final List<Offset> points;
  final Color color;
  final bool fundalBand;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 130,
            width: double.infinity,
            child: CustomPaint(
              painter: _ChartPainter(
                points: points,
                color: color,
                fundalBand: fundalBand,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.points,
    required this.color,
    required this.fundalBand,
  });

  final List<Offset> points;
  final Color color;
  final bool fundalBand;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final sorted = [...points]..sort((a, b) => a.dx.compareTo(b.dx));
    var minX = sorted.first.dx;
    var maxX = sorted.last.dx;
    if (minX == maxX) {
      minX -= 1;
      maxX += 1;
    }
    var minY = sorted.map((p) => p.dy).reduce(math.min);
    var maxY = sorted.map((p) => p.dy).reduce(math.max);
    final bandStart = math.max(24.0, minX);
    final bandEnd = math.min(36.0, maxX);
    final hasBand = fundalBand && bandStart < bandEnd;
    if (hasBand) {
      minY = math.min(minY, bandStart - 2);
      maxY = math.max(maxY, bandEnd + 2);
    }
    final pad = (maxY - minY == 0 ? 1.0 : maxY - minY) * 0.12;
    minY -= pad;
    maxY += pad;

    const left = 34.0, right = 8.0, top = 6.0, bottom = 18.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    double dx(double x) => plot.left + (x - minX) / (maxX - minX) * plot.width;
    double dy(double y) =>
        plot.bottom - (y - minY) / (maxY - minY) * plot.height;

    void label(String text, Offset at, {bool centered = false}) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(color: _muted, fontSize: 9.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        centered ? at.translate(-painter.width / 2, 0) : at,
      );
    }

    final grid = Paint()
      ..color = _muted.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final value = minY + (maxY - minY) * i / 3;
      final y = dy(value);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      label(_trim(value.roundToDouble()), Offset(0, y - 6));
    }
    label(
      '${minX.round()}w',
      Offset(plot.left, plot.bottom + 3),
      centered: true,
    );
    label(
      '${maxX.round()}w',
      Offset(plot.right, plot.bottom + 3),
      centered: true,
    );

    if (hasBand) {
      final band = Path()
        ..moveTo(dx(bandStart), dy(bandStart + 2))
        ..lineTo(dx(bandEnd), dy(bandEnd + 2))
        ..lineTo(dx(bandEnd), dy(bandEnd - 2))
        ..lineTo(dx(bandStart), dy(bandStart - 2))
        ..close();
      canvas.drawPath(
        band,
        Paint()..color = const Color(0xFF16A34A).withValues(alpha: 0.14),
      );
    }

    final line = Path();
    for (final (index, point) in sorted.indexed) {
      final offset = Offset(dx(point.dx), dy(point.dy));
      index == 0
          ? line.moveTo(offset.dx, offset.dy)
          : line.lineTo(offset.dx, offset.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    for (final point in sorted) {
      final offset = Offset(dx(point.dx), dy(point.dy));
      canvas.drawCircle(offset, 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(
        offset,
        4.5,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.points != points ||
      old.color != color ||
      old.fundalBand != fundalBand;
}

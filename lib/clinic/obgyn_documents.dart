import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'obgyn_patient_form_page.dart';
import 'obgyn_records.dart';

const _roseHex = 0xFFD6457F;
const _violetHex = 0xFF7C4DFF;
const _inkHex = 0xFF1E1B3A;
const _mutedHex = 0xFF6B7280;
const _tintHex = 0xFFFDF2F7;

/// One line of a prescription.
class PrescriptionItem {
  const PrescriptionItem({
    required this.drug,
    this.dose = '',
    this.duration = '',
  });

  final String drug;
  final String dose;
  final String duration;
}

class PrescriptionData {
  const PrescriptionData({
    required this.items,
    this.diagnosis = '',
    this.advice = '',
    this.nextVisit,
    this.doctorName = '',
  });

  final List<PrescriptionItem> items;
  final String diagnosis;
  final String advice;
  final DateTime? nextVisit;
  final String doctorName;
}

pw.ThemeData? _theme;

Future<pw.ThemeData> _loadTheme() async {
  return _theme ??= pw.ThemeData.withFont(
    base: pw.Font.ttf(
      await rootBundle.load('assets/fonts/Tajawal-Regular.ttf'),
    ),
    bold: pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-Bold.ttf')),
  );
}

String _date(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

String _visitTypeLabel(String type) => switch (type) {
  'Antenatal' => 'متابعة حمل',
  'Gynecology' => 'كشف نساء',
  'Postnatal' => 'ما بعد الولادة',
  'Fertility' => 'تأخر الإنجاب',
  _ => type,
};

String _visitKindLabel(String kind) => switch (kind) {
  'examination' => 'كشف',
  'follow_up' => 'متابعة',
  'free' => 'مجاني',
  _ => kind,
};

/// Builds an Arabic, patient-specific base filename for the report PDF.
String obgynPatientReportFileName(String patientName, {DateTime? now}) {
  final name = patientName
      .trim()
      .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
      .replaceAll(RegExp(r'\s+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^\.+|\.+$'), '');
  final date = now ?? DateTime.now();
  final stamp =
      '${date.year}${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
  return 'تقرير_حالة_${name.isEmpty ? 'المريضة' : name}_$stamp';
}

String _number(double? value) => value == null
    ? '—'
    : value == value.roundToDouble()
    ? value.toInt().toString()
    : '$value';

String _text(String value) => value.trim().isEmpty ? '—' : _fix(value.trim());

/// The PDF text shaper squeezes the space that follows "ر"/"ز"; a second space
/// restores the normal word gap.
String _fix(String value) =>
    value.replaceAllMapped(RegExp('([رز]) '), (match) => '${match[1]}  ');

pw.Widget _banner(String title, String subtitle, String trailing) {
  return pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: pw.BoxDecoration(
      gradient: const pw.LinearGradient(
        colors: [PdfColor.fromInt(0xFF8F2858), PdfColor.fromInt(_roseHex)],
      ),
      borderRadius: pw.BorderRadius.circular(14),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              _fix(title),
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 17,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              _fix(subtitle),
              style: const pw.TextStyle(color: PdfColors.white, fontSize: 10),
            ),
          ],
        ),
        pw.Text(
          trailing,
          style: pw.TextStyle(
            color: PdfColors.white,
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}

pw.Widget _sectionTitle(String title, {int color = _roseHex}) => pw.Container(
  margin: const pw.EdgeInsets.only(top: 14, bottom: 6),
  padding: const pw.EdgeInsets.only(right: 8, left: 8),
  decoration: pw.BoxDecoration(
    border: pw.Border(
      right: pw.BorderSide(color: PdfColor.fromInt(color), width: 3),
    ),
  ),
  child: pw.Text(
    _fix(title),
    style: pw.TextStyle(
      color: PdfColor.fromInt(color),
      fontSize: 12.5,
      fontWeight: pw.FontWeight.bold,
    ),
  ),
);

pw.Widget _fact(String label, String value, {double width = 120}) =>
    pw.Container(
      width: width,
      padding: const pw.EdgeInsets.all(7),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(_tintHex),
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFF3D3E1)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            _fix(label),
            style: const pw.TextStyle(
              color: PdfColor.fromInt(_mutedHex),
              fontSize: 8.5,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(
              color: const PdfColor.fromInt(_inkHex),
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );

pw.Widget _facts(List<(String, String)> facts) => pw.Wrap(
  spacing: 6,
  runSpacing: 6,
  children: [for (final (label, value) in facts) _fact(label, value)],
);

pw.Widget _note(String label, String value) => pw.Container(
  width: double.infinity,
  margin: const pw.EdgeInsets.only(top: 6),
  padding: const pw.EdgeInsets.all(8),
  decoration: pw.BoxDecoration(
    color: const PdfColor.fromInt(_tintHex),
    borderRadius: pw.BorderRadius.circular(8),
  ),
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        _fix(label),
        style: pw.TextStyle(
          color: const PdfColor.fromInt(_roseHex),
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.SizedBox(height: 2),
      pw.Text(_fix(value), style: const pw.TextStyle(fontSize: 10.5)),
    ],
  ),
);

pw.Widget _table(
  pw.Context context,
  List<String> headers,
  List<List<String>> rows,
  int color,
) => pw.TableHelper.fromTextArray(
  context: context,
  headers: [for (final header in headers) _fix(header)],
  data: [
    for (final row in rows) [for (final cell in row) _fix(cell)],
  ],
  border: pw.TableBorder.all(
    color: const PdfColor.fromInt(0xFFE5E7EB),
    width: 0.5,
  ),
  headerStyle: pw.TextStyle(
    color: PdfColors.white,
    fontSize: 8.5,
    fontWeight: pw.FontWeight.bold,
  ),
  headerDecoration: pw.BoxDecoration(color: PdfColor.fromInt(color)),
  cellStyle: const pw.TextStyle(fontSize: 8.5),
  cellAlignment: pw.Alignment.center,
  cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
  oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(_tintHex)),
);

pw.Widget _footer(pw.Context context) => pw.Container(
  alignment: pw.Alignment.center,
  margin: const pw.EdgeInsets.only(top: 8),
  child: pw.Text(
    'هوسب ماستر · الصفحة ${context.pageNumber} من ${context.pagesCount}',
    style: const pw.TextStyle(color: PdfColor.fromInt(_mutedHex), fontSize: 8),
  ),
);

/// A full clinical summary of the patient, including visits and scans.
Future<Uint8List> buildObgynReportPdf({
  required ClinicPatient patient,
  List<ObgynVisit> visits = const [],
  List<ObgynUltrasound> scans = const [],
  String doctorName = '',
  DateTime? now,
}) async {
  final theme = await _loadTheme();
  final today = now ?? DateTime.now();
  final age = patient.pregnant ? patient.gestationalAge(today) : null;
  final document = pw.Document(
    title: 'تقرير ${patient.name}',
    author: 'HospMaster',
  );
  document.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        textDirection: pw.TextDirection.rtl,
        theme: theme,
      ),
      footer: _footer,
      build: (context) => [
        _banner('التقرير الطبي للمريضة', 'عيادة النساء والتوليد', _date(today)),
        pw.SizedBox(height: 10),
        _facts([
          ('الاسم', _text(patient.name)),
          ('العمر', _text(patient.age)),
          ('الهاتف', _text(patient.phone)),
          if (patient.whatsappNumber.trim().isNotEmpty)
            ('واتساب', patient.whatsappNumber),
          if (patient.address.isNotEmpty) ('العنوان', _text(patient.address)),
          ('فصيلة الدم', _text(patient.bloodGroup)),
          ('تاريخ الملف', _date(patient.createdAt)),
          ('القسم', _text(_visitTypeLabel(patient.visitType))),
          if (patient.visitKind.isNotEmpty)
            ('نوع الزيارة', _text(_visitKindLabel(patient.visitKind))),
        ]),
        if (patient.complaint.isNotEmpty) _note('الشكوى', patient.complaint),
        _sectionTitle('التاريخ التوليدي'),
        _facts([
          (
            'ملخص الحمل والولادة',
            'مرات الحمل: ${patient.gravida}، الولادات: ${patient.para}، الإجهاضات: ${patient.abortions}',
          ),
          ('حالة الحمل', patient.pregnant ? 'حامل' : 'غير حامل'),
          if (patient.lmp != null) ('آخر دورة شهرية', _date(patient.lmp!)),
          if (patient.edd != null && patient.pregnant)
            ('موعد الولادة المتوقع', _date(patient.edd!)),
          if (age != null) ('عمر الحمل', '${age.$1} أسبوع و ${age.$2} يوم'),
        ]),
        _sectionTitle('العلامات الحيوية'),
        _facts([
          ('ضغط الدم (ملم زئبق)', _text(patient.bp)),
          ('الوزن (كجم)', _text(patient.weight)),
          if (patient.height.isNotEmpty) ('الطول (سم)', patient.height),
          if (patient.bmi case final bmi?)
            ('مؤشر كتلة الجسم', bmi.toStringAsFixed(1)),
          ('الهيموجلوبين', _text(patient.hemoglobin)),
        ]),
        if (patient.history.isNotEmpty ||
            patient.drugHistory.isNotEmpty ||
            patient.operativeHistory.isNotEmpty ||
            patient.notes.isNotEmpty) ...[
          _sectionTitle('التاريخ المرضي'),
          if (patient.history.isNotEmpty)
            _note('أمراض مزمنة', patient.history.join('، ')),
          if (patient.drugHistory.isNotEmpty)
            _note('التاريخ الدوائي', patient.drugHistory),
          if (patient.operativeHistory.isNotEmpty)
            _note('التاريخ الجراحي', patient.operativeHistory),
          if (patient.notes.isNotEmpty) _note('ملاحظات', patient.notes),
        ],
        if (visits.isNotEmpty) ...[
          _sectionTitle('سجل الزيارات', color: _violetHex),
          _table(
            context,
            const [
              'التاريخ',
              'النوع',
              'الأسبوع',
              'ضغط الدم',
              'الوزن (كجم)',
              'الهيموجلوبين',
              'النبض',
              'ملاحظات',
            ],
            [
              for (final visit in visits)
                [
                  _date(visit.visitDate),
                  _visitTypeLabel(visit.visitType),
                  visit.gestationalDays == null
                      ? '—'
                      : formatGestationalDays(visit.gestationalDays!),
                  _text(visit.bp),
                  _number(visit.weight),
                  _number(visit.hemoglobin),
                  visit.pulse?.toString() ?? '—',
                  _text(
                    [
                      visit.complaint,
                      visit.notes,
                    ].where((e) => e.isNotEmpty).join(' · '),
                  ),
                ],
            ],
            _violetHex,
          ),
        ],
        if (scans.isNotEmpty) ...[
          _sectionTitle('فحوصات السونار', color: 0xFF0EA5A4),
          _table(
            context,
            const [
              'التاريخ',
              'الأسبوع',
              'قطر الرأس (مم)',
              'محيط الرأس (مم)',
              'محيط البطن (مم)',
              'طول عظمة الفخذ (مم)',
              'وزن الجنين التقديري (جم)',
              'مؤشر السائل الأمنيوسي (سم)',
              'ارتفاع قاع الرحم (سم)',
              'نبض الجنين (نبضة/دقيقة)',
              'النتائج',
            ],
            [
              for (final scan in scans)
                [
                  _date(scan.scanDate),
                  scan.gestationalDays == null
                      ? '—'
                      : formatGestationalDays(scan.gestationalDays!),
                  _number(scan.bpd),
                  _number(scan.hc),
                  _number(scan.ac),
                  _number(scan.fl),
                  _number(scan.efw),
                  _number(scan.afi),
                  _number(scan.fundalHeight),
                  scan.fetalHeartRate?.toString() ?? '—',
                  _text(scan.findings),
                ],
            ],
            0xFF0EA5A4,
          ),
        ],
        pw.SizedBox(height: 22),
        pw.Align(
          alignment: pw.Alignment.centerLeft,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                doctorName.isEmpty ? 'الطبيب المعالج' : doctorName,
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 18),
              pw.Container(
                width: 120,
                height: 0.8,
                color: const PdfColor.fromInt(_mutedHex),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                'التوقيع',
                style: const pw.TextStyle(
                  color: PdfColor.fromInt(_mutedHex),
                  fontSize: 8.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return document.save();
}

/// A prescription page (A5) with the drugs the doctor entered.
Future<Uint8List> buildPrescriptionPdf({
  required ClinicPatient patient,
  required PrescriptionData data,
  DateTime? now,
}) async {
  final theme = await _loadTheme();
  final today = now ?? DateTime.now();
  final document = pw.Document(
    title: 'روشتة ${patient.name}',
    author: 'HospMaster',
  );
  document.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(24),
        textDirection: pw.TextDirection.rtl,
        theme: theme,
      ),
      footer: _footer,
      build: (context) => [
        _banner(
          data.doctorName.isEmpty ? 'عيادة النساء والتوليد' : data.doctorName,
          'روشتة طبية · Prescription',
          _date(today),
        ),
        pw.SizedBox(height: 10),
        _facts([
          ('اسم المريضة', _text(patient.name)),
          ('العمر', _text(patient.age)),
          ('التاريخ', _date(today)),
        ]),
        if (data.diagnosis.trim().isNotEmpty)
          _note('التشخيص', data.diagnosis.trim()),
        pw.SizedBox(height: 12),
        pw.Text(
          'Rx',
          textDirection: pw.TextDirection.ltr,
          style: pw.TextStyle(
            color: const PdfColor.fromInt(_roseHex),
            fontSize: 26,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 4),
        for (final (index, item) in data.items.indexed)
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 6),
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: const PdfColor.fromInt(0xFFF3D3E1)),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: 18,
                  height: 18,
                  alignment: pw.Alignment.center,
                  decoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(_roseHex),
                    shape: pw.BoxShape.circle,
                  ),
                  child: pw.Text(
                    '${index + 1}',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 9,
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        _fix(item.drug),
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (item.dose.isNotEmpty || item.duration.isNotEmpty)
                        pw.Text(
                          _fix(
                            [
                              item.dose,
                              if (item.duration.isNotEmpty)
                                'المدة: ${item.duration}',
                            ].where((e) => e.isNotEmpty).join('  ·  '),
                          ),
                          style: const pw.TextStyle(
                            color: PdfColor.fromInt(_mutedHex),
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (data.advice.trim().isNotEmpty) _note('تعليمات', data.advice.trim()),
        if (data.nextVisit != null)
          _note('موعد المتابعة القادمة', _date(data.nextVisit!)),
        pw.SizedBox(height: 18),
        pw.Align(
          alignment: pw.Alignment.centerLeft,
          child: pw.Column(
            children: [
              pw.Container(
                width: 110,
                height: 0.8,
                color: const PdfColor.fromInt(_mutedHex),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                'التوقيع',
                style: const pw.TextStyle(
                  color: PdfColor.fromInt(_mutedHex),
                  fontSize: 8.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return document.save();
}

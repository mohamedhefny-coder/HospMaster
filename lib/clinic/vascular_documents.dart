import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const _blue = 0xFF397A98;
const _deep = 0xFF1E4C66;
const _ink = 0xFF233B55;
const _muted = 0xFF708197;
const _tint = 0xFFEFF6F8;

class VascularPrescriptionItem {
  const VascularPrescriptionItem({
    required this.drug,
    this.dose = '',
    this.duration = '',
  });

  final String drug;
  final String dose;
  final String duration;
}

class VascularPrescriptionData {
  const VascularPrescriptionData({
    required this.items,
    this.diagnosis = '',
    this.advice = '',
    this.nextVisit,
    this.doctorName = '',
  });

  final List<VascularPrescriptionItem> items;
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

String _text(String value) => value.trim().isEmpty ? '—' : _fix(value.trim());

String _visitType(String value) => switch (value) {
  'exam' => 'كشف',
  'follow_up' => 'متابعة',
  'other' => 'أخرى',
  _ => value,
};

String _fix(String value) => value
    .replaceAll(RegExp('[↑↓]'), '')
    .replaceAllMapped(RegExp('([رز]) '), (match) => '${match[1]}  ');

String vascularDocumentFileName(
  String patientName,
  String type, {
  DateTime? now,
}) {
  final name = patientName
      .trim()
      .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
      .replaceAll(RegExp(r'\s+'), '_');
  final date = now ?? DateTime.now();
  return '${type}_${name.isEmpty ? 'مريض' : name}_'
      '${date.year}${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
}

pw.Widget _banner(String title, String subtitle, DateTime date) => pw.Container(
  padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  decoration: pw.BoxDecoration(
    gradient: const pw.LinearGradient(
      colors: [PdfColor.fromInt(_deep), PdfColor.fromInt(_blue)],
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
            style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
          ),
        ],
      ),
      pw.Text(
        _date(date),
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    ],
  ),
);

pw.Widget _fact(String label, String value) => pw.Container(
  width: 120,
  padding: const pw.EdgeInsets.all(7),
  decoration: pw.BoxDecoration(
    color: const PdfColor.fromInt(_tint),
    borderRadius: pw.BorderRadius.circular(8),
    border: pw.Border.all(color: const PdfColor.fromInt(0xFFD7E8ED)),
  ),
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        _fix(label),
        style: const pw.TextStyle(
          color: PdfColor.fromInt(_muted),
          fontSize: 8.5,
        ),
      ),
      pw.SizedBox(height: 2),
      pw.Text(
        _fix(value),
        style: pw.TextStyle(
          color: const PdfColor.fromInt(_ink),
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

pw.Widget _section(String title, {int color = _blue}) => pw.Container(
  margin: const pw.EdgeInsets.only(top: 14, bottom: 6),
  padding: const pw.EdgeInsets.symmetric(horizontal: 8),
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

pw.Widget _note(String label, String value) => pw.Container(
  width: double.infinity,
  margin: const pw.EdgeInsets.only(top: 6),
  padding: const pw.EdgeInsets.all(8),
  decoration: pw.BoxDecoration(
    color: const PdfColor.fromInt(_tint),
    borderRadius: pw.BorderRadius.circular(8),
  ),
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        _fix(label),
        style: pw.TextStyle(
          color: const PdfColor.fromInt(_blue),
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.SizedBox(height: 2),
      pw.Text(_fix(value), style: const pw.TextStyle(fontSize: 10.5)),
    ],
  ),
);

pw.Widget _footer(pw.Context context) => pw.Container(
  alignment: pw.Alignment.center,
  margin: const pw.EdgeInsets.only(top: 8),
  child: pw.Text(
    'هوسب ماستر · الصفحة ${context.pageNumber} من ${context.pagesCount}',
    style: const pw.TextStyle(color: PdfColor.fromInt(_muted), fontSize: 8),
  ),
);

Future<Uint8List> buildVascularReportPdf({
  required SpecialtyClinicPatient patient,
  String doctorName = '',
  DateTime? now,
}) async {
  final today = now ?? DateTime.now();
  final document = pw.Document(
    title: 'تقرير ${patient.name}',
    author: 'HospMaster',
  );
  final visits = patient.visitHistory;
  document.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        textDirection: pw.TextDirection.rtl,
        theme: await _loadTheme(),
      ),
      footer: _footer,
      build: (context) => [
        _banner('التقرير الطبي للمريض', 'عيادة جراحة الأوعية الدموية', today),
        pw.SizedBox(height: 10),
        _facts([
          ('الاسم', _text(patient.name)),
          ('العمر', _text(patient.ageYears)),
          (
            'نوع الزيارة',
            patient.visitType.isEmpty ? '—' : _visitType(patient.visitType),
          ),
          ('تاريخ التقرير', _date(today)),
        ]),
        if (patient.complaint.isNotEmpty) _note('الشكوى', patient.complaint),
        if (patient.assessment.isNotEmpty)
          _note('التقييم السريري', patient.assessment),
        _section('القياسات والعلامات الحيوية'),
        _facts([
          ('ضغط الدم', _text(patient.bloodPressure)),
          ('النبض', _text(patient.pulse)),
          ('الحرارة', _text(patient.temperature)),
          ('تشبع الأكسجين', _text(patient.oxygenSaturation)),
          ('سكر الدم', _text(patient.bloodGlucose)),
          ('الوزن (كجم)', _text(patient.weight)),
          ('الطول (سم)', _text(patient.height)),
          if (patient.bmi case final bmi?) ('BMI', bmi.toStringAsFixed(1)),
        ]),
        if ([
          patient.conditions,
          [
            patient.medicalHistory,
            patient.previousSurgeries,
            patient.medications,
          ],
        ].any((items) => items.isNotEmpty)) ...[
          _section('التاريخ المرضي والعلاجي'),
          if (patient.conditions.isNotEmpty)
            _note(
              'الحالات الوعائية',
              patient.conditions
                  .map(
                    (condition) =>
                        SpecialtyClinicPatientFormPage.conditionLabel(
                          patient.type,
                          condition,
                          isArabic: true,
                        ),
                  )
                  .join('، '),
            ),
          if (patient.medicalHistory.isNotEmpty)
            _note('التاريخ الوعائي والمرضي', patient.medicalHistory),
          if (patient.previousSurgeries.isNotEmpty)
            _note('العمليات السابقة', patient.previousSurgeries),
          if (patient.medications.isNotEmpty)
            _note('الأدوية الحالية', patient.medications),
        ],
        if (patient.plan.isNotEmpty) _note('الخطة العلاجية', patient.plan),
        if (patient.followUpDate != null)
          _note('موعد المتابعة', _date(patient.followUpDate!)),
        if (visits.isNotEmpty) ...[
          _section('سجل الزيارات'),
          pw.TableHelper.fromTextArray(
            context: context,
            headers: [
              for (final value in ['التاريخ', 'النوع', 'الشكوى', 'الخطة'])
                _fix(value),
            ],
            data: [
              for (final visit in visits)
                [
                  _date(visit.date),
                  _fix(_visitType(visit.visitType)),
                  _fix(visit.complaint),
                  _fix(visit.plan),
                ],
            ],
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(_blue),
            ),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 5,
            ),
            border: pw.TableBorder.all(
              color: const PdfColor.fromInt(0xFFD7E8ED),
              width: 0.5,
            ),
          ),
        ],
        pw.SizedBox(height: 20),
        pw.Align(
          alignment: pw.Alignment.centerLeft,
          child: pw.Column(
            children: [
              pw.Text(
                _fix(doctorName.isEmpty ? 'الطبيب المعالج' : doctorName),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 18),
              pw.Container(
                width: 110,
                height: 0.8,
                color: const PdfColor.fromInt(_muted),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                'التوقيع',
                style: const pw.TextStyle(
                  color: PdfColor.fromInt(_muted),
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

Future<Uint8List> buildVascularPrescriptionPdf({
  required SpecialtyClinicPatient patient,
  required VascularPrescriptionData data,
  DateTime? now,
}) async {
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
        theme: await _loadTheme(),
      ),
      footer: _footer,
      build: (context) => [
        _banner(
          data.doctorName.isEmpty
              ? 'عيادة جراحة الأوعية الدموية'
              : data.doctorName,
          'روشتة طبية · Prescription',
          today,
        ),
        pw.SizedBox(height: 10),
        _facts([
          ('اسم المريض', _text(patient.name)),
          ('العمر', _text(patient.ageYears)),
          ('التاريخ', _date(today)),
        ]),
        if (data.diagnosis.isNotEmpty) _note('التشخيص', data.diagnosis),
        pw.SizedBox(height: 10),
        pw.Text(
          'Rx',
          textDirection: pw.TextDirection.ltr,
          style: pw.TextStyle(
            color: const PdfColor.fromInt(_blue),
            fontSize: 26,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        for (final (index, item) in data.items.indexed)
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 6),
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: const PdfColor.fromInt(0xFFD7E8ED)),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${index + 1}.',
                  style: pw.TextStyle(
                    color: const PdfColor.fromInt(_blue),
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(width: 7),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        _fix(item.drug),
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                      if (item.dose.isNotEmpty || item.duration.isNotEmpty)
                        pw.Text(
                          _fix(
                            [
                              item.dose,
                              if (item.duration.isNotEmpty)
                                'المدة: ${item.duration}',
                            ].where((value) => value.isNotEmpty).join(' · '),
                          ),
                          style: const pw.TextStyle(
                            color: PdfColor.fromInt(_muted),
                            fontSize: 9.5,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (data.advice.isNotEmpty) _note('التعليمات', data.advice),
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
                color: const PdfColor.fromInt(_muted),
              ),
              pw.SizedBox(height: 3),
              pw.Text('التوقيع', style: const pw.TextStyle(fontSize: 8.5)),
            ],
          ),
        ),
      ],
    ),
  );
  return document.save();
}

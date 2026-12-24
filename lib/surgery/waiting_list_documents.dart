import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:image/image.dart' as img;

const _teal = 0xFF087E8B;
const _deep = 0xFF105C68;
const _ink = 0xFF16324F;
const _muted = 0xFF64748B;
const _tint = 0xFFF1F8F9;

class WaitingListOperationPdfItem {
  const WaitingListOperationPdfItem({
    required this.date,
    required this.text,
    this.doctors = const [],
    this.videoUrl = '',
  });

  final String date;
  final String text;
  final List<String> doctors;
  final String videoUrl;
}

class WaitingListPdfImage {
  const WaitingListPdfImage({required this.bytes, required this.date});

  final Uint8List bytes;
  final String date;
}

class WaitingListCasePdfData {
  const WaitingListCasePdfData({
    required this.name,
    required this.age,
    required this.diagnosis,
    required this.doctor,
    required this.stage,
    required this.registrationDate,
    this.priority = '',
    this.phone = '',
    this.operationListDate,
    this.callStatus = '',
    this.notes = '',
    this.operations = const [],
    this.beforeImages = const [],
    this.afterImages = const [],
    this.missingImages = 0,
  });

  final String name;
  final String age;
  final String diagnosis;
  final String doctor;
  final String stage;
  final String registrationDate;
  final String priority;
  final String phone;
  final String? operationListDate;
  final String callStatus;
  final String notes;
  final List<WaitingListOperationPdfItem> operations;
  final List<WaitingListPdfImage> beforeImages;
  final List<WaitingListPdfImage> afterImages;
  final int missingImages;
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

String _fix(String value) =>
    value.replaceAllMapped(RegExp('([رز]) '), (match) => '${match[1]}  ');

String _text(String value) => value.trim().isEmpty ? '—' : _fix(value.trim());

String _date(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

String waitingListCaseFileName(String patientName, {DateTime? now}) {
  final name = patientName
      .trim()
      .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
      .replaceAll(RegExp(r'\s+'), '_')
      .replaceAll(RegExp(r'_+'), '_');
  final date = now ?? DateTime.now();
  return 'تفاصيل_حالة_${name.isEmpty ? 'المريض' : name}_'
      '${date.year}${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
}

pw.Widget _banner(DateTime now) => pw.Container(
  padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  decoration: pw.BoxDecoration(
    gradient: const pw.LinearGradient(
      colors: [PdfColor.fromInt(_deep), PdfColor.fromInt(_teal)],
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
            'تفاصيل الحالة الطبية',
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            'قائمة انتظار العمليات',
            style: const pw.TextStyle(color: PdfColors.white, fontSize: 10),
          ),
        ],
      ),
      pw.Text(
        _date(now),
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    ],
  ),
);

pw.Widget _section(String title) => pw.Container(
  margin: const pw.EdgeInsets.only(top: 14, bottom: 7),
  padding: const pw.EdgeInsets.symmetric(horizontal: 9),
  decoration: pw.BoxDecoration(
    border: pw.Border(
      right: pw.BorderSide(color: const PdfColor.fromInt(_teal), width: 3),
    ),
  ),
  child: pw.Text(
    _fix(title),
    style: pw.TextStyle(
      color: const PdfColor.fromInt(_teal),
      fontSize: 13,
      fontWeight: pw.FontWeight.bold,
    ),
  ),
);

pw.Widget _fact(String label, String value) => pw.Container(
  width: 150,
  padding: const pw.EdgeInsets.all(8),
  decoration: pw.BoxDecoration(
    color: const PdfColor.fromInt(_tint),
    borderRadius: pw.BorderRadius.circular(9),
    border: pw.Border.all(color: const PdfColor.fromInt(0xFFD5E7EA)),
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
        _text(value),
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
  spacing: 7,
  runSpacing: 7,
  children: [for (final (label, value) in facts) _fact(label, value)],
);

pw.Widget _note(String label, String value) => pw.Container(
  width: double.infinity,
  margin: const pw.EdgeInsets.only(top: 7),
  padding: const pw.EdgeInsets.all(9),
  decoration: pw.BoxDecoration(
    color: const PdfColor.fromInt(_tint),
    borderRadius: pw.BorderRadius.circular(9),
    border: pw.Border.all(color: const PdfColor.fromInt(0xFFD5E7EA)),
  ),
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        _fix(label),
        style: pw.TextStyle(
          color: const PdfColor.fromInt(_teal),
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.SizedBox(height: 3),
      pw.Text(
        _fix(value),
        style: const pw.TextStyle(fontSize: 10.5, lineSpacing: 1.25),
      ),
    ],
  ),
);

pw.Widget? _pdfPhoto(WaitingListPdfImage image) {
  final decoded = img.decodeImage(image.bytes);
  if (decoded == null) return null;
  final bytes = Uint8List.fromList(img.encodeJpg(decoded, quality: 86));
  return pw.Container(
    width: 240,
    margin: const pw.EdgeInsets.only(bottom: 10),
    padding: const pw.EdgeInsets.all(6),
    decoration: pw.BoxDecoration(
      borderRadius: pw.BorderRadius.circular(9),
      border: pw.Border.all(color: const PdfColor.fromInt(0xFFD5E7EA)),
    ),
    child: pw.Column(
      children: [
        pw.ClipRRect(
          horizontalRadius: 6,
          verticalRadius: 6,
          child: pw.Container(
            width: 228,
            height: 176,
            child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.cover),
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          _fix(image.date),
          style: const pw.TextStyle(
            color: PdfColor.fromInt(_muted),
            fontSize: 8.5,
          ),
        ),
      ],
    ),
  );
}

List<pw.Widget> _photoSections(List<WaitingListPdfImage> images, String title) {
  if (images.isEmpty) return const [];
  final photos = [for (final image in images) ?_pdfPhoto(image)];
  if (photos.isEmpty) return const [];
  return [
    _section(title),
    pw.Wrap(spacing: 10, runSpacing: 10, children: photos),
  ];
}

Future<Uint8List> buildWaitingListCasePdf({
  required WaitingListCasePdfData data,
  DateTime? now,
}) async {
  final generatedAt = now ?? DateTime.now();
  final undecodableImages = [
    ...data.beforeImages,
    ...data.afterImages,
  ].where((image) => img.decodeImage(image.bytes) == null).length;
  final unavailableImages = data.missingImages + undecodableImages;
  final document = pw.Document(
    title: 'تفاصيل ${data.name}',
    author: 'HospMaster',
  );
  document.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        textDirection: pw.TextDirection.rtl,
        theme: await _loadTheme(),
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.center,
        margin: const pw.EdgeInsets.only(top: 8),
        child: pw.Text(
          'هوسب ماستر · الصفحة ${context.pageNumber} من ${context.pagesCount}',
          style: const pw.TextStyle(
            color: PdfColor.fromInt(_muted),
            fontSize: 8,
          ),
        ),
      ),
      build: (context) => [
        _banner(generatedAt),
        pw.SizedBox(height: 11),
        _facts([
          ('اسم المريض', data.name),
          ('العمر الحالي', data.age),
          ('الطبيب المعالج', data.doctor),
          ('التشخيص', data.diagnosis),
          ('الحالة', data.stage),
          ('الأولوية', data.priority),
          ('تاريخ التسجيل', data.registrationDate),
          ('رقم الهاتف', data.phone),
          ('موعد قائمة العمليات', data.operationListDate ?? ''),
          ('حالة الاتصال', data.callStatus),
        ]),
        if (data.operations.isNotEmpty) ...[
          _section('تفاصيل العمليات والأحداث'),
          for (final (index, operation) in data.operations.indexed) ...[
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 8),
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: pw.BorderRadius.circular(10),
                border: pw.Border.all(
                  color: const PdfColor.fromInt(0xFFD5E7EA),
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${index + 1}. ${_fix(operation.date)}',
                    style: pw.TextStyle(
                      color: const PdfColor.fromInt(_teal),
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    _fix(operation.text),
                    style: const pw.TextStyle(fontSize: 10.5),
                  ),
                  if (operation.doctors.isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'الطبيب: ${operation.doctors.join('، ')}',
                      style: const pw.TextStyle(
                        color: PdfColor.fromInt(_muted),
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                  if (operation.videoUrl.isNotEmpty) ...[
                    pw.SizedBox(height: 3),
                    pw.Text(
                      operation.videoUrl,
                      textDirection: pw.TextDirection.ltr,
                      style: const pw.TextStyle(
                        color: PdfColor.fromInt(_teal),
                        fontSize: 8.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
        ..._photoSections(data.beforeImages, 'صور قبل العملية'),
        ..._photoSections(data.afterImages, 'صور بعد العملية'),
        if (data.beforeImages.isEmpty &&
            data.afterImages.isEmpty &&
            unavailableImages == 0)
          _note('الصور', 'لا توجد صور مرفقة بالحالة.'),
        if (unavailableImages > 0)
          _note(
            'صور غير متاحة',
            'تعذر تضمين $unavailableImages صورة لأنها غير موجودة أو بصيغة لا يدعمها ملف PDF.',
          ),
        if (data.notes.isNotEmpty) _note('ملاحظات الحالة', data.notes),
      ],
    ),
  );
  return document.save();
}

import 'package:image_picker/image_picker.dart';

import 'obgyn_patient_form_page.dart';

String obgynVisitTypeLabel(String visitType) => switch (visitType) {
  'Antenatal' => 'متابعة حمل',
  'Gynecology' => 'كشف نساء',
  'Postnatal' => 'ما بعد الولادة',
  'Fertility' => 'تأخر الإنجاب',
  _ => visitType.isEmpty ? 'زيارة نسائية' : visitType,
};

class ObgynComplaintSummary {
  const ObgynComplaintSummary({required this.complaint, required this.details});

  final String complaint;
  final Map<String, String> details;

  factory ObgynComplaintSummary.parse(String value) {
    final sections = value.split('|');
    final complaint = sections.first.trim();
    final details = <String, String>{};

    for (final section in sections.skip(1)) {
      for (final item in section.split('·')) {
        final separator = item.indexOf(':');
        if (separator <= 0) continue;

        final rawLabel = item.substring(0, separator).trim();
        final detailValue = item.substring(separator + 1).trim();
        if (rawLabel.isEmpty || detailValue.isEmpty) continue;
        final label = switch (rawLabel.toLowerCase()) {
          'onset' => 'البداية',
          'course' => 'المسار',
          'duration' => 'المدة',
          _ => rawLabel,
        };
        details[label] = detailValue;
      }
    }

    return ObgynComplaintSummary(
      complaint: complaint,
      details: Map.unmodifiable(details),
    );
  }
}

/// Extra data captured by the intake form, saved once the file exists.
class ObgynIntake {
  const ObgynIntake({
    this.photos = const [],
    this.visit,
    this.scan,
    this.scanFiles = const [],
  });

  final List<XFile> photos;

  /// The first visit; its patient id is filled in after the file is saved.
  final ObgynVisit? visit;
  final ObgynUltrasound? scan;
  final List<XFile> scanFiles;
}

double? _toDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('${value ?? ''}'.trim());

int? _toInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse('${value ?? ''}'.trim());

DateTime? _toDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

List<String> _toStrings(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

/// Gestational age in days at [date], counted from the patient's LMP.
int? gestationalDaysAt(ClinicPatient patient, DateTime date) {
  final lmp = patient.lmp;
  if (lmp == null) return null;
  final days = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(lmp.year, lmp.month, lmp.day)).inDays;
  return days < 0 || days > 300 ? null : days;
}

String formatGestationalDays(int days) => '${days ~/ 7}w ${days % 7}d';

/// A follow-up visit; antenatal fields are filled for pregnancy visits.
class ObgynVisit {
  const ObgynVisit({
    required this.patientId,
    required this.visitDate,
    required this.visitType,
    this.id,
    this.complaint = '',
    this.bp = '',
    this.pulse,
    this.weight,
    this.hemoglobin,
    this.gestationalDays,
    this.fundalHeight,
    this.fetalHeartRate,
    this.presentation = '',
    this.edema = '',
    this.urineProtein = '',
    this.nextVisit,
    this.notes = '',
    this.createdAt,
  });

  final String? id;
  final String patientId;
  final DateTime visitDate;
  final String visitType;
  final String complaint;
  final String bp;
  final int? pulse;
  final double? weight;
  final double? hemoglobin;
  final int? gestationalDays;
  final double? fundalHeight;
  final int? fetalHeartRate;
  final String presentation;
  final String edema;
  final String urineProtein;
  final DateTime? nextVisit;
  final String notes;
  final DateTime? createdAt;

  ObgynVisit withPatientId(String patientId) => ObgynVisit(
    patientId: patientId,
    visitDate: visitDate,
    visitType: visitType,
    id: id,
    complaint: complaint,
    bp: bp,
    pulse: pulse,
    weight: weight,
    hemoglobin: hemoglobin,
    gestationalDays: gestationalDays,
    fundalHeight: fundalHeight,
    fetalHeartRate: fetalHeartRate,
    presentation: presentation,
    edema: edema,
    urineProtein: urineProtein,
    nextVisit: nextVisit,
    notes: notes,
    createdAt: createdAt,
  );

  bool get hasAntenatalData =>
      gestationalDays != null ||
      fundalHeight != null ||
      fetalHeartRate != null ||
      presentation.isNotEmpty ||
      edema.isNotEmpty ||
      urineProtein.isNotEmpty;

  factory ObgynVisit.fromJson(Map<String, dynamic> json) => ObgynVisit(
    id: json['id']?.toString(),
    patientId: json['patient_id']?.toString() ?? '',
    visitDate: _toDate(json['visit_date']) ?? DateTime.now(),
    visitType: json['visit_type'] as String? ?? '',
    complaint: json['complaint'] as String? ?? '',
    bp: json['bp'] as String? ?? '',
    pulse: _toInt(json['pulse']),
    weight: _toDouble(json['weight']),
    hemoglobin: _toDouble(json['hemoglobin']),
    gestationalDays: _toInt(json['gestational_days']),
    fundalHeight: _toDouble(json['fundal_height']),
    fetalHeartRate: _toInt(json['fetal_heart_rate']),
    presentation: json['presentation'] as String? ?? '',
    edema: json['edema'] as String? ?? '',
    urineProtein: json['urine_protein'] as String? ?? '',
    nextVisit: _toDate(json['next_visit']),
    notes: json['notes'] as String? ?? '',
    createdAt: _toDate(json['created_at']),
  );

  Map<String, dynamic> toJson() => {
    'patient_id': patientId,
    'visit_date': _dateOnly(visitDate),
    'visit_type': visitType,
    'complaint': complaint,
    'bp': bp,
    'pulse': pulse,
    'weight': weight,
    'hemoglobin': hemoglobin,
    'gestational_days': gestationalDays,
    'fundal_height': fundalHeight,
    'fetal_heart_rate': fetalHeartRate,
    'presentation': presentation,
    'edema': edema,
    'urine_protein': urineProtein,
    'next_visit': nextVisit == null ? null : _dateOnly(nextVisit!),
    'notes': notes,
  };
}

/// An ultrasound scan with fetal biometry and optional images.
class ObgynUltrasound {
  const ObgynUltrasound({
    required this.patientId,
    required this.scanDate,
    this.id,
    this.gestationalDays,
    this.bpd,
    this.hc,
    this.ac,
    this.fl,
    this.efw,
    this.afi,
    this.fundalHeight,
    this.fetalHeartRate,
    this.placenta = '',
    this.presentation = '',
    this.findings = '',
    this.images = const [],
    this.createdAt,
  });

  final String? id;
  final String patientId;
  final DateTime scanDate;
  final int? gestationalDays;

  /// Biometry in millimetres.
  final double? bpd;
  final double? hc;
  final double? ac;
  final double? fl;

  /// Estimated fetal weight in grams.
  final double? efw;

  /// Amniotic fluid index in centimetres.
  final double? afi;
  final double? fundalHeight;
  final int? fetalHeartRate;
  final String placenta;
  final String presentation;
  final String findings;
  final List<String> images;
  final DateTime? createdAt;

  factory ObgynUltrasound.fromJson(Map<String, dynamic> json) =>
      ObgynUltrasound(
        id: json['id']?.toString(),
        patientId: json['patient_id']?.toString() ?? '',
        scanDate: _toDate(json['scan_date']) ?? DateTime.now(),
        gestationalDays: _toInt(json['gestational_days']),
        bpd: _toDouble(json['bpd']),
        hc: _toDouble(json['hc']),
        ac: _toDouble(json['ac']),
        fl: _toDouble(json['fl']),
        efw: _toDouble(json['efw']),
        afi: _toDouble(json['afi']),
        fundalHeight: _toDouble(json['fundal_height']),
        fetalHeartRate: _toInt(json['fetal_heart_rate']),
        placenta: json['placenta'] as String? ?? '',
        presentation: json['presentation'] as String? ?? '',
        findings: json['findings'] as String? ?? '',
        images: _toStrings(json['images']),
        createdAt: _toDate(json['created_at']),
      );

  Map<String, dynamic> toJson() => {
    'patient_id': patientId,
    'scan_date': _dateOnly(scanDate),
    'gestational_days': gestationalDays,
    'bpd': bpd,
    'hc': hc,
    'ac': ac,
    'fl': fl,
    'efw': efw,
    'afi': afi,
    'fundal_height': fundalHeight,
    'fetal_heart_rate': fetalHeartRate,
    'placenta': placenta,
    'presentation': presentation,
    'findings': findings,
    'images': images,
  };

  ObgynUltrasound withImages(List<String> images) => ObgynUltrasound(
    id: id,
    patientId: patientId,
    scanDate: scanDate,
    gestationalDays: gestationalDays,
    bpd: bpd,
    hc: hc,
    ac: ac,
    fl: fl,
    efw: efw,
    afi: afi,
    fundalHeight: fundalHeight,
    fetalHeartRate: fetalHeartRate,
    placenta: placenta,
    presentation: presentation,
    findings: findings,
    images: images,
    createdAt: createdAt,
  );

  ObgynUltrasound withPatientId(String patientId) => ObgynUltrasound(
    id: id,
    patientId: patientId,
    scanDate: scanDate,
    gestationalDays: gestationalDays,
    bpd: bpd,
    hc: hc,
    ac: ac,
    fl: fl,
    efw: efw,
    afi: afi,
    fundalHeight: fundalHeight,
    fetalHeartRate: fetalHeartRate,
    placenta: placenta,
    presentation: presentation,
    findings: findings,
    images: images,
    createdAt: createdAt,
  );
}

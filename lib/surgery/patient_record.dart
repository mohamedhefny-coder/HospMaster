import 'dart:convert';

import 'package:flutter/material.dart';

enum VitalShift {
  morning('صباحًا'),
  evening('مساءً');

  const VitalShift(this.label);
  final String label;
}

enum PatientOperationList {
  tomorrow('لستة باكر'),
  evening('لستة مسائية');

  const PatientOperationList(this.label);

  final String label;
}

class SurgeryDepartment {
  const SurgeryDepartment._();

  static const String general = 'general';
  static const String oncology = 'oncology';
  static const String pediatric = 'pediatric';

  static String label(String department) => switch (department) {
    general => 'الجراحة العامة',
    oncology => 'جراحة الأورام',
    pediatric => 'جراحة الأطفال',
    'neurosurgery' => 'جراحة المخ والأعصاب',
    'orthopedic' => 'جراحة العظام',
    'urology' => 'جراحة المسالك البولية',
    'vascular' => 'جراحة الأوعية الدموية',
    'cardiothoracic' => 'جراحة القلب والصدر',
    'plastic' => 'جراحة التجميل',
    'ent' => 'جراحة الأنف والأذن والحنجرة',
    'ophthalmology' => 'جراحة العيون',
    'maxillofacial' => 'جراحة الوجه والفكين',
    _ => 'قسم جراحي',
  };

  static Color accent(String department) => department == oncology
      ? const Color(0xFF7A4CB3)
      : const Color(0xFF1E6FD9);
}

String formatPatientDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}/$month/$day';
}

String formatPatientTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

const _arabicWeekdays = [
  'الإثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

String formatPatientWeekday(DateTime date) =>
    _arabicWeekdays[date.weekday - DateTime.monday];

/// 12-hour clock with the Arabic ص/م suffix, e.g. `07:45` and `م`.
({String time, String period}) formatPatientTime12(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return (
    time: '${hour.toString().padLeft(2, '0')}:$minute',
    period: date.hour < 12 ? 'ص' : 'م',
  );
}

String? _patientDateJson(DateTime? date) => date == null
    ? null
    : DateTime(date.year, date.month, date.day).toIso8601String();

String patientVitalAuditKey(DateTime date, VitalShift shift, String field) {
  final day = DateTime(date.year, date.month, date.day);
  return 'vital_readings:${formatPatientDate(day)}:${shift.name}:$field';
}

bool isBloodPressureOutsideNormalRange(String value) {
  final parts = value.split('/');
  if (parts.length != 2) return false;
  final systolic = double.tryParse(parts[0].trim().replaceAll(',', '.'));
  final diastolic = double.tryParse(parts[1].trim().replaceAll(',', '.'));
  if (systolic == null || diastolic == null) return false;
  return systolic < 90 || systolic > 145 || diastolic < 50 || diastolic > 95;
}

typedef PatientAgeParts = ({int years, int months, int days});

PatientAgeParts? parsePatientAgeParts(String age) {
  int? readUnit(List<String> units) {
    final pattern = units.map(RegExp.escape).join('|');
    final match = RegExp(
      '([0-9]+)\\s*(?:$pattern)',
      caseSensitive: false,
    ).firstMatch(age);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  final years = readUnit(['years', 'year', 'yrs', 'yr', 'سنوات', 'سنة', 'سنه']);
  final months = readUnit([
    'months',
    'month',
    'mths',
    'mth',
    'mos',
    'mo',
    'أشهر',
    'اشهر',
    'شهور',
    'شهر',
  ]);
  final days = readUnit(['days', 'day', 'أيام', 'ايام', 'يوم']);
  if (years == null && months == null && days == null) return null;

  return (years: years ?? 0, months: months ?? 0, days: days ?? 0);
}

String? formatPatientAge({
  required String years,
  required String months,
  required String days,
}) {
  final normalizedYears = years.trim();
  final normalizedMonths = months.trim();
  final normalizedDays = days.trim();
  if (normalizedYears.isEmpty &&
      normalizedMonths.isEmpty &&
      normalizedDays.isEmpty) {
    return '';
  }

  final parsedYears = normalizedYears.isEmpty
      ? 0
      : int.tryParse(normalizedYears);
  final parsedMonths = normalizedMonths.isEmpty
      ? 0
      : int.tryParse(normalizedMonths);
  final parsedDays = normalizedDays.isEmpty ? 0 : int.tryParse(normalizedDays);
  if (parsedYears == null ||
      parsedMonths == null ||
      parsedDays == null ||
      parsedMonths > 11 ||
      parsedDays > 30) {
    return null;
  }

  final parts = <String>[
    if (parsedYears > 0) '$parsedYears سنة',
    if (parsedMonths > 0) '$parsedMonths شهر',
    if (parsedDays > 0) '$parsedDays يوم',
  ];
  return parts.isEmpty ? '0 يوم' : parts.join(' ');
}

String patientAgeAtDate({
  required String age,
  required DateTime? recordedAt,
  DateTime? now,
}) {
  final parts = parsePatientAgeParts(age);
  if (parts == null || recordedAt == null) return age;

  final today = now ?? DateTime.now();
  final end = DateTime(today.year, today.month, today.day);
  final start = DateTime(recordedAt.year, recordedAt.month, recordedAt.day);
  if (!end.isAfter(start)) return age;

  final birth = DateTime(
    start.year - parts.years,
    start.month - parts.months,
    start.day - parts.days,
  );
  var currentYears = end.year - birth.year;
  var currentMonths = end.month - birth.month;
  var currentDays = end.day - birth.day;
  if (currentDays < 0) {
    currentMonths -= 1;
    currentDays += DateTime(end.year, end.month, 0).day;
  }
  if (currentMonths < 0) {
    currentYears -= 1;
    currentMonths += 12;
  }

  return formatPatientAge(
        years: currentYears.toString(),
        months: currentMonths.toString(),
        days: currentDays.toString(),
      ) ??
      age;
}

double? patientAgeInMonths(String age) {
  final parts = parsePatientAgeParts(age);
  if (parts == null) return null;
  return parts.years * 12 + parts.months + parts.days / 30.4375;
}

List<String> _stringList(Object? value) {
  return (value as List<dynamic>? ?? const [])
      .map((item) => item.toString())
      .toList(growable: false);
}

List<Map<String, dynamic>> _mapList(Object? value) {
  return (value as List<dynamic>? ?? const [])
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

Map<String, PatientFieldAudit> _patientFieldAudits(Object? value) {
  if (value is! Map) return const {};
  return {
    for (final entry in value.entries)
      if (entry.value is Map)
        entry.key.toString(): PatientFieldAudit.fromJson(
          Map<String, dynamic>.from(entry.value as Map),
        ),
  };
}

bool _hasAuditValue(Object? value) {
  if (value == null) return false;
  if (value is String) return value.trim().isNotEmpty;
  if (value is Iterable) return value.isNotEmpty;
  if (value is Map) return value.isNotEmpty;
  return true;
}

Map<String, Object?> _vitalReadingAuditValues(VitalReading reading) => {
  patientVitalAuditKey(reading.date, reading.shift, 'bp'): reading.bp,
  patientVitalAuditKey(reading.date, reading.shift, 'hr'): reading.hr,
  patientVitalAuditKey(reading.date, reading.shift, 'rr'): reading.rr,
  patientVitalAuditKey(reading.date, reading.shift, 'spo2'): reading.spo2,
  patientVitalAuditKey(reading.date, reading.shift, 'temp'): reading.temp,
  patientVitalAuditKey(reading.date, reading.shift, 'conscious_level'):
      reading.consciousLevel,
};

class PatientFieldAudit {
  final String updatedBy;
  final DateTime? updatedAt;

  const PatientFieldAudit({required this.updatedBy, this.updatedAt});

  factory PatientFieldAudit.fromJson(Map<String, dynamic> json) {
    return PatientFieldAudit(
      updatedBy: '${json['updated_by'] ?? ''}',
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.tryParse('${json['updated_at']}'),
    );
  }

  Map<String, dynamic> toJson() => {
    'updated_by': updatedBy,
    'updated_at': updatedAt?.toUtc().toIso8601String(),
  };
}

class VitalReading {
  final DateTime date;
  final VitalShift shift;
  final String bp;
  final String hr;
  final String rr;
  final String spo2;
  final String temp;
  final String consciousLevel;

  const VitalReading({
    required this.date,
    required this.shift,
    required this.bp,
    required this.hr,
    required this.rr,
    required this.spo2,
    required this.temp,
    required this.consciousLevel,
  });

  bool get hasValues =>
      bp.isNotEmpty ||
      hr.isNotEmpty ||
      rr.isNotEmpty ||
      spo2.isNotEmpty ||
      temp.isNotEmpty;

  factory VitalReading.fromJson(Map<String, dynamic> json) {
    return VitalReading(
      date: DateTime.tryParse('${json['date']}') ?? DateTime.now(),
      shift: VitalShift.values.firstWhere(
        (shift) => shift.name == json['shift'],
        orElse: () => VitalShift.morning,
      ),
      bp: '${json['bp'] ?? ''}',
      hr: '${json['hr'] ?? ''}',
      rr: '${json['rr'] ?? ''}',
      spo2: '${json['spo2'] ?? ''}',
      temp: '${json['temp'] ?? ''}',
      consciousLevel: '${json['conscious_level'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'shift': shift.name,
      'bp': bp,
      'hr': hr,
      'rr': rr,
      'spo2': spo2,
      'temp': temp,
      'conscious_level': consciousLevel,
    };
  }
}

/// Drains and physical examination recorded for one shift of one day.
class DailyPatientAssessment {
  final DateTime date;
  final VitalShift shift;
  final List<DrainRecord> drains;
  final String physicalExamination;

  const DailyPatientAssessment({
    required this.date,
    this.shift = VitalShift.morning,
    this.drains = const [],
    this.physicalExamination = '',
  });

  factory DailyPatientAssessment.fromJson(Map<String, dynamic> json) {
    final parsedDate = DateTime.tryParse('${json['date']}') ?? DateTime.now();
    return DailyPatientAssessment(
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      shift: VitalShift.values.firstWhere(
        (shift) => shift.name == json['shift'],
        orElse: () => VitalShift.morning,
      ),
      drains: _mapList(
        json['drains'],
      ).map(DrainRecord.fromJson).toList(growable: false),
      physicalExamination: '${json['physical_examination'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() => {
    'date': _patientDateJson(date),
    'shift': shift.name,
    'drains': drains.map((drain) => drain.toJson()).toList(),
    'physical_examination': physicalExamination,
  };
}

class DoctorOrder {
  final String text;
  final DateTime createdAt;
  final PatientOperationList? operationList;
  final DateTime? operationDate;
  bool done;

  DoctorOrder({
    required this.text,
    required this.createdAt,
    this.operationList,
    this.operationDate,
    this.done = false,
  });

  factory DoctorOrder.fromJson(Map<String, dynamic> json) {
    final operationListName = json['operation_list'];
    PatientOperationList? operationList;
    for (final list in PatientOperationList.values) {
      if (list.name == operationListName) {
        operationList = list;
        break;
      }
    }
    return DoctorOrder(
      text: '${json['text'] ?? ''}',
      createdAt: DateTime.tryParse('${json['created_at']}') ?? DateTime.now(),
      operationList: operationList,
      operationDate: json['operation_date'] == null
          ? null
          : DateTime.tryParse('${json['operation_date']}'),
      done: json['done'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'created_at': createdAt.toIso8601String(),
      'operation_list': operationList?.name,
      'operation_date': _patientDateJson(operationDate),
      'done': done,
    };
  }
}

/// One uploaded image attached to a lab or imaging study.
class PatientAttachment {
  final String path;
  final String name;
  final DateTime? uploadedAt;

  const PatientAttachment({
    required this.path,
    required this.name,
    this.uploadedAt,
  });

  Map<String, dynamic> toJson() => {
    'path': path,
    'name': name,
    'uploaded_at': _patientDateJson(uploadedAt),
  };
}

/// A lab or imaging study with its typed result and any number of images.
class PatientTest {
  final String name;
  final String result;
  final List<PatientAttachment> images;

  const PatientTest({
    required this.name,
    this.result = '',
    this.images = const [],
  });

  factory PatientTest.fromJson(Map<String, dynamic> json) {
    final images = <PatientAttachment>[
      for (final item in _mapList(json['images']))
        if ('${item['path'] ?? ''}'.isNotEmpty)
          PatientAttachment(
            path: '${item['path']}',
            name: '${item['name'] ?? ''}',
            uploadedAt: item['uploaded_at'] == null
                ? null
                : DateTime.tryParse('${item['uploaded_at']}'),
          ),
    ];
    // Studies saved before multi-image support keep their single image.
    final legacyPath = json['image_path'] as String?;
    if (images.isEmpty && legacyPath != null && legacyPath.isNotEmpty) {
      images.add(
        PatientAttachment(
          path: legacyPath,
          name: (json['image_name'] as String?) ?? legacyPath.split('/').last,
        ),
      );
    }
    return PatientTest(
      name: '${json['name'] ?? ''}',
      result: '${json['result'] ?? ''}',
      images: images,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'result': result,
      'images': images.map((image) => image.toJson()).toList(),
    };
  }
}

class DrainRecord {
  final String name;
  final String nature;
  final String volume;
  final String duration;

  const DrainRecord({
    required this.name,
    required this.nature,
    required this.volume,
    this.duration = '',
  });

  factory DrainRecord.fromJson(Map<String, dynamic> json) {
    return DrainRecord(
      name: '${json['name'] ?? ''}',
      nature: '${json['nature'] ?? ''}',
      volume: '${json['volume'] ?? ''}',
      duration: '${json['duration'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'nature': nature,
    'volume': volume,
    'duration': duration,
  };
}

class PatientRecord {
  final String? id;
  final String department;
  final String name;
  final String age;
  final DateTime? ageRecordedAt;
  final String fileNumber;
  final String roomNumber;
  final String diagnosis;
  final String statusLabel;
  final Color accentColor;
  final String doctor;
  final String residence;
  final String phone;
  final String? photoPath;
  final String? photoName;
  final List<String> signs;
  final List<String> symptoms;
  final List<String> pastHistory;
  final List<String> operationHistory;
  final List<VitalReading> vitalReadings;
  final List<DrainRecord> drains;
  final String physicalExamination;
  final List<DailyPatientAssessment> dailyAssessments;
  final List<PatientTest> labs;
  final List<PatientTest> imaging;
  final String lastOperativeDetails;
  final String currentTreatment;
  final String currentTreatmentDetail;
  final String currentDose;
  final List<DoctorOrder> doctorOrders;
  final DateTime? admissionDate;
  final DateTime? dischargeDate;
  final bool isEmergency;
  final Map<String, PatientFieldAudit> fieldAudit;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PatientRecord({
    this.id,
    this.department = SurgeryDepartment.general,
    required this.name,
    this.age = '',
    this.ageRecordedAt,
    required this.fileNumber,
    required this.roomNumber,
    required this.diagnosis,
    required this.statusLabel,
    required this.accentColor,
    this.doctor = '',
    this.residence = '',
    this.phone = '',
    this.photoPath,
    this.photoName,
    this.signs = const [],
    this.symptoms = const [],
    this.pastHistory = const [],
    this.operationHistory = const [],
    this.vitalReadings = const [],
    this.drains = const [],
    this.physicalExamination = '',
    this.dailyAssessments = const [],
    this.labs = const [],
    this.imaging = const [],
    this.lastOperativeDetails = '',
    this.currentTreatment = '',
    this.currentTreatmentDetail = '',
    this.currentDose = '',
    this.doctorOrders = const [],
    this.admissionDate,
    this.dischargeDate,
    this.isEmergency = false,
    this.fieldAudit = const {},
    this.createdAt,
    this.updatedAt,
  });

  String get currentAge =>
      patientAgeAtDate(age: age, recordedAt: ageRecordedAt ?? createdAt);

  double? get ageInMonths => patientAgeInMonths(currentAge);

  Map<String, Object?> get _auditValues => {
    'name': name,
    'age': currentAge,
    'file_number': fileNumber,
    'room_number': roomNumber,
    'diagnosis': diagnosis,
    'status_label': statusLabel,
    'doctor': doctor,
    'residence': residence,
    'phone': phone,
    'photo': photoPath == null ? null : {'path': photoPath, 'name': photoName},
    'signs': signs,
    'symptoms': symptoms,
    'past_history': pastHistory,
    'operation_history': operationHistory,
    'vital_readings': vitalReadings.map((item) => item.toJson()).toList(),
    for (final reading in vitalReadings) ..._vitalReadingAuditValues(reading),
    'drains': drains.map((item) => item.toJson()).toList(),
    'physical_examination': physicalExamination,
    'daily_assessments': dailyAssessments.map((item) => item.toJson()).toList(),
    'labs': labs.map((item) => item.toJson()).toList(),
    'imaging': imaging.map((item) => item.toJson()).toList(),
    'last_operative_details': lastOperativeDetails,
    'current_treatment': currentTreatment,
    'current_treatment_detail': currentTreatmentDetail,
    'current_dose': currentDose,
    'doctor_orders': doctorOrders.map((item) => item.toJson()).toList(),
    'admission_date': _patientDateJson(admissionDate),
    'discharge_date': _patientDateJson(dischargeDate),
    if (isEmergency) 'is_emergency': true,
  };

  PatientRecord withUpdatedFieldAudit({
    required PatientRecord? previous,
    required String updatedBy,
    DateTime? updatedAt,
  }) {
    final oldValues = previous?._auditValues;
    final audits = Map<String, PatientFieldAudit>.of(fieldAudit);
    final timestamp = (updatedAt ?? DateTime.now()).toUtc();

    for (final entry in _auditValues.entries) {
      final changed = previous == null
          ? _hasAuditValue(entry.value)
          : jsonEncode(oldValues![entry.key]) != jsonEncode(entry.value);
      if (changed) {
        audits[entry.key] = PatientFieldAudit(
          updatedBy: updatedBy,
          updatedAt: timestamp,
        );
      }
    }

    return copyWith(fieldAudit: audits);
  }

  PatientRecord copyWith({
    String? age,
    DateTime? ageRecordedAt,
    List<DoctorOrder>? doctorOrders,
    List<DrainRecord>? drains,
    String? physicalExamination,
    List<DailyPatientAssessment>? dailyAssessments,
    Map<String, PatientFieldAudit>? fieldAudit,
    DateTime? admissionDate,
    DateTime? dischargeDate,
    bool clearAdmissionDate = false,
    bool clearDischargeDate = false,
    bool? isEmergency,
  }) {
    return PatientRecord(
      id: id,
      department: department,
      name: name,
      age: age ?? this.age,
      ageRecordedAt: ageRecordedAt ?? this.ageRecordedAt,
      fileNumber: fileNumber,
      roomNumber: roomNumber,
      diagnosis: diagnosis,
      statusLabel: statusLabel,
      accentColor: accentColor,
      doctor: doctor,
      residence: residence,
      phone: phone,
      photoPath: photoPath,
      photoName: photoName,
      signs: signs,
      symptoms: symptoms,
      pastHistory: pastHistory,
      operationHistory: operationHistory,
      vitalReadings: vitalReadings,
      drains: drains ?? this.drains,
      physicalExamination: physicalExamination ?? this.physicalExamination,
      dailyAssessments: dailyAssessments ?? this.dailyAssessments,
      labs: labs,
      imaging: imaging,
      lastOperativeDetails: lastOperativeDetails,
      currentTreatment: currentTreatment,
      currentTreatmentDetail: currentTreatmentDetail,
      currentDose: currentDose,
      doctorOrders: doctorOrders ?? this.doctorOrders,
      admissionDate: clearAdmissionDate
          ? null
          : admissionDate ?? this.admissionDate,
      dischargeDate: clearDischargeDate
          ? null
          : dischargeDate ?? this.dischargeDate,
      isEmergency: isEmergency ?? this.isEmergency,
      fieldAudit: fieldAudit ?? this.fieldAudit,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Storage paths of every file attached to this patient.
  List<String> get filePaths => [
    ?photoPath,
    for (final test in [...labs, ...imaging])
      for (final image in test.images) image.path,
  ];

  factory PatientRecord.fromJson(Map<String, dynamic> json) {
    final department = '${json['department'] ?? SurgeryDepartment.general}';
    final details = Map<String, dynamic>.from(
      (json['details'] as Map?) ?? const {},
    );

    return PatientRecord(
      id: json['id'] as String?,
      department: department,
      name: '${json['name'] ?? ''}',
      age: '${details['age'] ?? ''}',
      ageRecordedAt: details['age_recorded_at'] == null
          ? null
          : DateTime.tryParse('${details['age_recorded_at']}'),
      fileNumber: '${json['file_number'] ?? ''}',
      roomNumber: '${json['room_number'] ?? ''}',
      diagnosis: '${json['diagnosis'] ?? ''}',
      statusLabel: '${json['status_label'] ?? ''}',
      accentColor: SurgeryDepartment.accent(department),
      doctor: '${json['doctor'] ?? ''}',
      residence: '${json['residence'] ?? ''}',
      phone: '${json['phone'] ?? ''}',
      photoPath: json['photo_path'] as String?,
      photoName: json['photo_name'] as String?,
      signs: _stringList(details['signs']),
      symptoms: _stringList(details['symptoms']),
      pastHistory: _stringList(details['past_history']),
      operationHistory: _stringList(details['operation_history']),
      vitalReadings:
          _mapList(
            details['vital_readings'],
          ).map(VitalReading.fromJson).toList()..sort((a, b) {
            final byDate = a.date.compareTo(b.date);
            return byDate != 0
                ? byDate
                : a.shift.index.compareTo(b.shift.index);
          }),
      drains: _mapList(
        details['drains'],
      ).map(DrainRecord.fromJson).toList(growable: false),
      physicalExamination: '${details['physical_examination'] ?? ''}',
      dailyAssessments:
          _mapList(
            details['daily_assessments'],
          ).map(DailyPatientAssessment.fromJson).toList()..sort((a, b) {
            final byDate = a.date.compareTo(b.date);
            return byDate != 0
                ? byDate
                : a.shift.index.compareTo(b.shift.index);
          }),
      labs: _mapList(
        details['labs'],
      ).map(PatientTest.fromJson).toList(growable: false),
      imaging: _mapList(
        details['imaging'],
      ).map(PatientTest.fromJson).toList(growable: false),
      lastOperativeDetails: '${details['last_operative_details'] ?? ''}',
      currentTreatment: '${details['current_treatment'] ?? ''}',
      currentTreatmentDetail: '${details['current_treatment_detail'] ?? ''}',
      currentDose: '${details['current_dose'] ?? ''}',
      doctorOrders:
          _mapList(details['doctor_orders']).map(DoctorOrder.fromJson).toList()
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      admissionDate: details['admission_date'] == null
          ? null
          : DateTime.tryParse('${details['admission_date']}'),
      dischargeDate: details['discharge_date'] == null
          ? null
          : DateTime.tryParse('${details['discharge_date']}'),
      isEmergency: details['is_emergency'] == true,
      fieldAudit: _patientFieldAudits(details['field_audit']),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse('${json['created_at']}'),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.tryParse('${json['updated_at']}'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'department': department,
      'name': name,
      'file_number': fileNumber,
      'room_number': roomNumber,
      'diagnosis': diagnosis,
      'status_label': statusLabel,
      'doctor': doctor,
      'residence': residence,
      'phone': phone,
      'photo_path': photoPath,
      'photo_name': photoName,
      'details': {
        'signs': signs,
        'symptoms': symptoms,
        'age': age,
        'age_recorded_at': ageRecordedAt?.toIso8601String(),
        'past_history': pastHistory,
        'operation_history': operationHistory,
        'vital_readings': vitalReadings.map((item) => item.toJson()).toList(),
        'drains': drains.map((drain) => drain.toJson()).toList(),
        'physical_examination': physicalExamination,
        'daily_assessments': dailyAssessments
            .map((item) => item.toJson())
            .toList(),
        'labs': labs.map((item) => item.toJson()).toList(),
        'imaging': imaging.map((item) => item.toJson()).toList(),
        'last_operative_details': lastOperativeDetails,
        'current_treatment': currentTreatment,
        'current_treatment_detail': currentTreatmentDetail,
        'current_dose': currentDose,
        'doctor_orders': doctorOrders.map((item) => item.toJson()).toList(),
        'admission_date': _patientDateJson(admissionDate),
        'discharge_date': _patientDateJson(dischargeDate),
        'is_emergency': isEmergency,
        'field_audit': {
          for (final entry in fieldAudit.entries)
            entry.key: entry.value.toJson(),
        },
      },
    };
  }
}

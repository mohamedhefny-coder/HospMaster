import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hospmaster/clinic/complaint_analyzer.dart';
import 'package:hospmaster/clinic/dermatology_models.dart';
import 'package:hospmaster/shared/clinical_form_fields.dart';
import 'package:hospmaster/surgery/custom_field_options.dart';

enum SpecialtyClinicType {
  bariatricSurgery,
  internalMedicine,
  nutrition,
  plasticSurgery,
  cardiovascular,
  vascularSurgery,
  dermatology,
  neurosurgery,
}

class PlasticSurgeryPhotoComparison {
  const PlasticSurgeryPhotoComparison({
    required this.id,
    required this.createdAt,
    this.beforeImagePath,
    this.afterImagePath,
    this.visitId,
  });

  final String id;
  final DateTime createdAt;
  final String? beforeImagePath;
  final String? afterImagePath;
  final String? visitId;

  factory PlasticSurgeryPhotoComparison.fromJson(Map<String, dynamic> json) =>
      PlasticSurgeryPhotoComparison(
        id: json['id']?.toString() ?? '',
        createdAt:
            DateTime.tryParse(json['created_at']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        beforeImagePath: json['before_image_path'] as String?,
        afterImagePath: json['after_image_path'] as String?,
        visitId: json['visit_id'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'created_at': createdAt.toIso8601String(),
    'before_image_path': beforeImagePath,
    'after_image_path': afterImagePath,
    if (visitId != null) 'visit_id': visitId,
  };

  PlasticSurgeryPhotoComparison copyWith({
    String? beforeImagePath,
    String? afterImagePath,
    bool clearBeforeImage = false,
    bool clearAfterImage = false,
  }) => PlasticSurgeryPhotoComparison(
    id: id,
    createdAt: createdAt,
    visitId: visitId,
    beforeImagePath: clearBeforeImage
        ? null
        : beforeImagePath ?? this.beforeImagePath,
    afterImagePath: clearAfterImage
        ? null
        : afterImagePath ?? this.afterImagePath,
  );
}

/// One recorded visit inside a patient file.
class SpecialtyVisitRecord {
  const SpecialtyVisitRecord({
    required this.date,
    this.visitType = '',
    this.complaint = '',
    this.duration = '',
    this.assessment = '',
    this.plan = '',
    this.medications = '',
    this.bloodPressure = '',
    this.pulse = '',
    this.temperature = '',
    this.oxygenSaturation = '',
    this.bloodGlucose = '',
    this.weight = '',
    this.height = '',
    this.followUpDate,
  });

  factory SpecialtyVisitRecord.fromPatient(
    SpecialtyClinicPatient patient, {
    required DateTime date,
  }) => SpecialtyVisitRecord(
    date: date,
    visitType: patient.visitType,
    complaint: patient.complaint,
    duration: patient.duration,
    assessment: patient.assessment,
    plan: patient.plan,
    medications: patient.medications,
    bloodPressure: patient.bloodPressure,
    pulse: patient.pulse,
    temperature: patient.temperature,
    oxygenSaturation: patient.oxygenSaturation,
    bloodGlucose: patient.bloodGlucose,
    weight: patient.weight,
    height: patient.height,
    followUpDate: patient.followUpDate,
  );

  factory SpecialtyVisitRecord.fromJson(Map<String, dynamic> json) =>
      SpecialtyVisitRecord(
        date:
            DateTime.tryParse(json['date']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        visitType: json['visit_type']?.toString() ?? '',
        complaint: json['complaint']?.toString() ?? '',
        duration: json['duration']?.toString() ?? '',
        assessment: json['assessment']?.toString() ?? '',
        plan: json['plan']?.toString() ?? '',
        medications: json['medications']?.toString() ?? '',
        bloodPressure: json['blood_pressure']?.toString() ?? '',
        pulse: json['pulse']?.toString() ?? '',
        temperature: json['temperature']?.toString() ?? '',
        oxygenSaturation: json['oxygen_saturation']?.toString() ?? '',
        bloodGlucose: json['blood_glucose']?.toString() ?? '',
        weight: json['weight']?.toString() ?? '',
        height: json['height']?.toString() ?? '',
        followUpDate: DateTime.tryParse(
          json['follow_up_date']?.toString() ?? '',
        ),
      );

  final DateTime date;
  final String visitType;
  final String complaint;
  final String duration;
  final String assessment;
  final String plan;
  final String medications;
  final String bloodPressure;
  final String pulse;
  final String temperature;
  final String oxygenSaturation;
  final String bloodGlucose;
  final String weight;
  final String height;
  final DateTime? followUpDate;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'visit_type': visitType,
    'complaint': complaint,
    'duration': duration,
    'assessment': assessment,
    'plan': plan,
    'medications': medications,
    'blood_pressure': bloodPressure,
    'pulse': pulse,
    'temperature': temperature,
    'oxygen_saturation': oxygenSaturation,
    'blood_glucose': bloodGlucose,
    'weight': weight,
    'height': height,
    'follow_up_date': followUpDate?.toIso8601String(),
  };
}

class SpecialtyClinicPatient {
  const SpecialtyClinicPatient({
    required this.type,
    required this.name,
    this.id,
    this.createdAt,
    this.phone = '',
    this.age = '',
    this.ageYears = '',
    this.ageMonths = '',
    this.ageDays = '',
    this.whatsapp = '',
    this.address = '',
    this.birthDate,
    this.sex = '',
    this.complaint = '',
    this.duration = '',
    this.weight = '',
    this.height = '',
    this.waist = '',
    this.hipCircumference = '',
    this.bloodPressure = '',
    this.pulse = '',
    this.temperature = '',
    this.oxygenSaturation = '',
    this.bloodGlucose = '',
    this.conditions = const [],
    this.medicalHistoryFlags = const [],
    this.medicalHistory = '',
    this.previousSurgeries = '',
    this.anesthesiaHistory = '',
    this.smokingStatus = '',
    this.allergies = '',
    this.medications = '',
    this.previousWeightTreatments = '',
    this.dietHistory = '',
    this.activity = '',
    this.goal = '',
    this.assessment = '',
    this.plan = '',
    this.followUpDate,
    this.photoComparisons = const [],
    this.complaintImagePaths = const [],
    this.medicalTestImagePaths = const [],
    this.medicalScanImagePaths = const [],
    this.dermatology = const DermatologyExam(),
    this.visitType = '',
    this.visits = const [],
  });

  final String? id;
  final DateTime? createdAt;
  final SpecialtyClinicType type;
  final String name;
  final String phone;
  final String age;
  final String ageYears;
  final String ageMonths;
  final String ageDays;
  final String whatsapp;
  final String address;
  final DateTime? birthDate;
  final String sex;
  final String complaint;
  final String duration;
  final String weight;
  final String height;
  final String waist;
  final String hipCircumference;
  final String bloodPressure;
  final String pulse;
  final String temperature;
  final String oxygenSaturation;
  final String bloodGlucose;
  final List<String> conditions;
  final List<String> medicalHistoryFlags;
  final String medicalHistory;
  final String previousSurgeries;
  final String anesthesiaHistory;
  final String smokingStatus;
  final String allergies;
  final String medications;
  final String previousWeightTreatments;
  final String dietHistory;
  final String activity;
  final String goal;
  final String assessment;
  final String plan;
  final DateTime? followUpDate;
  final List<PlasticSurgeryPhotoComparison> photoComparisons;
  final List<String> complaintImagePaths;
  final List<String> medicalTestImagePaths;
  final List<String> medicalScanImagePaths;
  final DermatologyExam dermatology;
  final String visitType;
  final List<SpecialtyVisitRecord> visits;

  /// Recorded visits, newest first. Files saved before visits were tracked
  /// count their original sheet as the first visit.
  List<SpecialtyVisitRecord> get visitHistory {
    if (visits.isEmpty) {
      return [
        SpecialtyVisitRecord.fromPatient(
          this,
          date: createdAt?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0),
        ),
      ];
    }
    return [...visits]..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Keeps uploaded attachments from [source] when the sheet is re-saved.
  SpecialtyClinicPatient withAttachmentsFrom(SpecialtyClinicPatient source) =>
      SpecialtyClinicPatient.fromJson({
        'id': id,
        'patient_name': name,
        'service': _serviceKey,
        'created_at': createdAt?.toIso8601String(),
        'details': {
          ...toJson(),
          'photo_comparisons': [
            for (final item in source.photoComparisons) item.toJson(),
          ],
          'complaint_image_paths': source.complaintImagePaths,
          'medical_test_image_paths': source.medicalTestImagePaths,
          'medical_scan_image_paths': source.medicalScanImagePaths,
        },
      });

  String get _serviceKey => switch (type) {
    SpecialtyClinicType.bariatricSurgery => 'bariatric_surgery_clinic',
    SpecialtyClinicType.internalMedicine => 'internal_medicine_clinic',
    SpecialtyClinicType.nutrition => 'nutrition_clinic',
    SpecialtyClinicType.plasticSurgery => 'plastic_surgery_clinic',
    SpecialtyClinicType.cardiovascular => 'cardiovascular_clinic',
    SpecialtyClinicType.vascularSurgery => 'vascular_surgery_clinic',
    SpecialtyClinicType.dermatology => 'dermatology_clinic',
    SpecialtyClinicType.neurosurgery => 'neurosurgery_clinic',
  };

  SpecialtyClinicPatient copyWithDermatology(DermatologyExam dermatology) =>
      SpecialtyClinicPatient.fromJson({
        'id': id,
        'patient_name': name,
        'service': 'dermatology_clinic',
        'created_at': createdAt?.toIso8601String(),
        'details': {...toJson(), 'dermatology': dermatology.toJson()},
      });

  double? get bmi => calculateBmi(weight: weight, height: height);

  String get formattedAge {
    final parts = [
      if (ageYears.isNotEmpty) '$ageYears Years',
      if (ageMonths.isNotEmpty) '$ageMonths Months',
      if (ageDays.isNotEmpty) '$ageDays Days',
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    if (age.isEmpty) return '';
    return RegExp(r'[A-Za-z]').hasMatch(age) ? age : '$age Years';
  }

  static double? calculateBmi({
    required String weight,
    required String height,
  }) => calculateBodyMassIndex(weight: weight, height: height);

  factory SpecialtyClinicPatient.fromJson(Map<String, dynamic> row) {
    final details = row['details'] is Map
        ? Map<String, dynamic>.from(row['details'] as Map)
        : row;
    final service = row['service'] as String?;
    final type = switch (service) {
      'bariatric_surgery_clinic' => SpecialtyClinicType.bariatricSurgery,
      'internal_medicine_clinic' => SpecialtyClinicType.internalMedicine,
      'nutrition_clinic' => SpecialtyClinicType.nutrition,
      'plastic_surgery_clinic' => SpecialtyClinicType.plasticSurgery,
      'cardiovascular_clinic' => SpecialtyClinicType.cardiovascular,
      'vascular_surgery_clinic' => SpecialtyClinicType.vascularSurgery,
      'dermatology_clinic' => SpecialtyClinicType.dermatology,
      'neurosurgery_clinic' => SpecialtyClinicType.neurosurgery,
      _ => throw FormatException('Unknown specialty clinic service: $service'),
    };
    return SpecialtyClinicPatient(
      id: row['id']?.toString(),
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
      type: type,
      name: row['patient_name'] as String? ?? details['name'] as String? ?? '',
      phone: details['phone'] as String? ?? '',
      age: details['age'] as String? ?? '',
      ageYears: details['age_years'] as String? ?? '',
      ageMonths: details['age_months'] as String? ?? '',
      ageDays: details['age_days'] as String? ?? '',
      whatsapp: details['whatsapp'] as String? ?? '',
      address: details['address'] as String? ?? '',
      birthDate: DateTime.tryParse(details['birth_date']?.toString() ?? ''),
      sex: details['sex'] as String? ?? '',
      complaint: details['complaint'] as String? ?? '',
      duration: details['duration'] as String? ?? '',
      weight: details['weight'] as String? ?? '',
      height: details['height'] as String? ?? '',
      waist: details['waist'] as String? ?? '',
      hipCircumference: details['hip_circumference'] as String? ?? '',
      bloodPressure: details['blood_pressure'] as String? ?? '',
      pulse: details['pulse'] as String? ?? '',
      temperature: details['temperature'] as String? ?? '',
      oxygenSaturation: details['oxygen_saturation'] as String? ?? '',
      bloodGlucose: details['blood_glucose'] as String? ?? '',
      conditions: (details['conditions'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      medicalHistoryFlags:
          (details['medical_history_flags'] as List? ?? const [])
              .whereType<String>()
              .toList(),
      medicalHistory: details['medical_history'] as String? ?? '',
      previousSurgeries: details['previous_surgeries'] as String? ?? '',
      anesthesiaHistory: details['anesthesia_history'] as String? ?? '',
      smokingStatus: details['smoking_status'] as String? ?? '',
      allergies: details['allergies'] as String? ?? '',
      medications: details['medications'] as String? ?? '',
      previousWeightTreatments:
          details['previous_weight_treatments'] as String? ?? '',
      dietHistory: details['diet_history'] as String? ?? '',
      activity: details['activity'] as String? ?? '',
      goal: details['goal'] as String? ?? '',
      assessment: details['assessment'] as String? ?? '',
      plan: details['plan'] as String? ?? '',
      followUpDate: DateTime.tryParse(
        details['follow_up_date']?.toString() ?? '',
      ),
      photoComparisons: (details['photo_comparisons'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (comparison) => PlasticSurgeryPhotoComparison.fromJson(
              Map<String, dynamic>.from(comparison),
            ),
          )
          .toList(),
      complaintImagePaths:
          (details['complaint_image_paths'] as List? ?? const [])
              .whereType<String>()
              .toList(),
      medicalTestImagePaths:
          (details['medical_test_image_paths'] as List? ?? const [])
              .whereType<String>()
              .toList(),
      medicalScanImagePaths:
          (details['medical_scan_image_paths'] as List? ?? const [])
              .whereType<String>()
              .toList(),
      dermatology: DermatologyExam.fromJson(details['dermatology']),
      visitType: details['visit_type'] as String? ?? '',
      visits: (details['visits'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (visit) =>
                SpecialtyVisitRecord.fromJson(Map<String, dynamic>.from(visit)),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'phone': phone,
    'age': age,
    'age_years': ageYears,
    'age_months': ageMonths,
    'age_days': ageDays,
    'whatsapp': whatsapp,
    'address': address,
    'birth_date': birthDate?.toIso8601String(),
    'sex': sex,
    'complaint': complaint,
    'duration': duration,
    'weight': weight,
    'height': height,
    'waist': waist,
    'hip_circumference': hipCircumference,
    'blood_pressure': bloodPressure,
    'pulse': pulse,
    'temperature': temperature,
    'oxygen_saturation': oxygenSaturation,
    'blood_glucose': bloodGlucose,
    'conditions': conditions,
    'medical_history_flags': medicalHistoryFlags,
    'medical_history': medicalHistory,
    'previous_surgeries': previousSurgeries,
    'anesthesia_history': anesthesiaHistory,
    'smoking_status': smokingStatus,
    'allergies': allergies,
    'medications': medications,
    'previous_weight_treatments': previousWeightTreatments,
    'diet_history': dietHistory,
    'activity': activity,
    'goal': goal,
    'assessment': assessment,
    'plan': plan,
    'follow_up_date': followUpDate?.toIso8601String(),
    'photo_comparisons': [
      for (final comparison in photoComparisons) comparison.toJson(),
    ],
    'complaint_image_paths': complaintImagePaths,
    'medical_test_image_paths': medicalTestImagePaths,
    'medical_scan_image_paths': medicalScanImagePaths,
    'dermatology': dermatology.toJson(),
    'visit_type': visitType,
    'visits': [for (final visit in visits) visit.toJson()],
  };
}

class SpecialtyClinicPatientFormPage extends StatefulWidget {
  const SpecialtyClinicPatientFormPage({
    super.key,
    required this.type,
    this.isArabic = true,
    this.clinicName,
    this.medicationSuggestions = const [],
    this.patient,
    this.newVisit = false,
  }) : assert(!newVisit || patient != null);

  final SpecialtyClinicType type;
  final bool isArabic;
  final String? clinicName;
  final List<String> medicationSuggestions;

  /// The file being edited, or `null` when creating a new one.
  final SpecialtyClinicPatient? patient;

  /// Records a new visit on [patient] instead of editing the current one.
  final bool newVisit;

  /// Display label for a condition, which is stored by its English name.
  static String conditionLabel(
    SpecialtyClinicType type,
    String value, {
    required bool isArabic,
  }) {
    for (final (ar, en)
        in _SpecialtyClinicPatientFormPageState._conditions[type]!) {
      if (en == value) return isArabic ? ar : en;
    }
    return value;
  }

  @override
  State<SpecialtyClinicPatientFormPage> createState() =>
      _SpecialtyClinicPatientFormPageState();
}

class _SpecialtyClinicPatientFormPageState
    extends State<SpecialtyClinicPatientFormPage> {
  static const _dermatologyService = 'dermatology_clinic';
  static const _dermatologyComplaintField = 'dermatology_complaints';
  static const _vascularService = 'vascular_surgery_clinic';
  static const _vascularHistoryField = 'vascular_medical_history';
  static const _vascularAssessmentField = 'vascular_clinical_assessment';
  static const _vascularMedicationField = 'vascular_medications';
  static const _vascularPlanField = 'vascular_care_plan_templates';
  static const _vascularHistoryOptions = <(String, String)>[
    ('ارتفاع ضغط الدم', 'Hypertension'),
    ('السكري', 'Diabetes'),
    ('مرض الشرايين التاجية', 'Coronary artery disease'),
    ('السكتة الدماغية السابقة', 'Previous stroke'),
    ('جلطة سابقة', 'Previous thrombosis'),
    ('أمراض الكلى', 'Kidney disease'),
    ('اضطراب النزف أو التجلط', 'Bleeding or clotting disorder'),
    ('مميعات الدم', 'Anticoagulant therapy'),
    ('المدخنون', 'Smoking'),
    ('خلل دهون الدم', 'Dyslipidemia'),
  ];
  static const _vascularAssessmentOptions = <(String, String)>[
    ('ألم الطرف عند المشي', 'Leg pain while walking'),
    ('ألم الطرف أثناء الراحة', 'Rest pain'),
    ('تورم طرف سفلي', 'Lower limb swelling'),
    ('برودة أو زرقة الطرف', 'Cold or blue limb'),
    ('ضعف نبضات الطرف', 'Weak peripheral pulses'),
    ('قرحة أو جرح مزمن', 'Chronic wound or ulcer'),
    ('تنمل الطرف', 'Leg numbness'),
    ('تغير لون الجلد', 'Skin discoloration'),
    ('دوالي بارزة', 'Visible varicose veins'),
    ('فقد نبض غائب', 'Absent pulse'),
    ('علامات جلطه حادة', 'Signs of acute thrombosis'),
  ];
  static const _vascularComplaintOptions = <(String, String)>[
    ('ألم الطرف عند المشي', 'Leg pain while walking'),
    ('ألم الطرف أثناء الراحة', 'Rest pain'),
    ('تورم الطرف السفلي', 'Lower limb swelling'),
    ('خدر أو تنمل الطرف', 'Limb numbness or tingling'),
    ('برودة الطرف', 'Cold limb'),
    ('تغير لون الطرف', 'Limb color change'),
    ('قرحة أو جرح طرفي', 'Leg or foot ulcer'),
    ('دوالي بالساق', 'Leg varicose veins'),
    ('تورم وريدي', 'Venous swelling'),
    ('خثرة وريدية عميقة', 'Deep vein thrombosis'),
    ('عدم التحمل أو ضعف المشي', 'Walking limitation or weakness'),
  ];
  static const _dermatologyComplaints = <(String, String)>[
    ('حب الشباب', 'Acne'),
    ('حساسية جلدية', 'Skin allergy'),
    ('حكة جلدية', 'Skin itching'),
    ('طفح جلدي', 'Skin rash'),
    ('إكزيما', 'Eczema'),
    ('صدفية', 'Psoriasis'),
    ('بقع أو تصبغات جلدية', 'Skin spots or pigmentation'),
    ('تساقط الشعر', 'Hair loss'),
    ('قشرة الشعر', 'Dandruff'),
    ('إصابة أظافر', 'Nail condition'),
    ('عدوى فطرية', 'Fungal infection'),
    ('عدوى جلدية بكتيرية', 'Bacterial skin infection'),
    ('ثآليل', 'Warts'),
    ('ندبات أو آثار حبوب', 'Scars or acne marks'),
    ('تعرق مفرط', 'Excessive sweating'),
    ('ألم أو إحساس بالحرقان', 'Pain or burning sensation'),
  ];

  static const _conditions = <SpecialtyClinicType, List<(String, String)>>{
    SpecialtyClinicType.bariatricSurgery: [
      ('سكري', 'Diabetes'),
      ('ضغط الدم', 'Hypertension'),
      ('انقطاع النفس أثناء النوم', 'Sleep apnea'),
      ('ارتجاع مريئي', 'Reflux'),
      ('دهون الكبد', 'Fatty liver'),
      ('آلام المفاصل', 'Joint pain'),
    ],
    SpecialtyClinicType.internalMedicine: [
      ('سكري', 'Diabetes'),
      ('ضغط الدم', 'Hypertension'),
      ('أمراض القلب', 'Heart disease'),
      ('ربو', 'Asthma'),
      ('أمراض الكلى', 'Kidney disease'),
      ('أمراض الكبد', 'Liver disease'),
    ],
    SpecialtyClinicType.nutrition: [
      ('سكري', 'Diabetes'),
      ('ضغط الدم', 'Hypertension'),
      ('حساسية غذائية', 'Food allergy'),
      ('اضطراب الغدة الدرقية', 'Thyroid condition'),
      ('حمل / رضاعة', 'Pregnancy / breastfeeding'),
    ],
    SpecialtyClinicType.plasticSurgery: [
      ('ندبات', 'Scarring'),
      ('حروق', 'Burns'),
      ('جروح مزمنة', 'Chronic wounds'),
      ('تشوهات خلقية', 'Congenital differences'),
      ('ترهل الجلد', 'Skin laxity'),
      ('تاريخ عمليات سابقة', 'Previous procedures'),
    ],
    SpecialtyClinicType.cardiovascular: [
      ('ارتفاع ضغط الدم', 'Hypertension'),
      ('مرض الشرايين التاجية', 'Coronary artery disease'),
      ('قصور القلب', 'Heart failure'),
      ('اضطراب ضربات القلب', 'Arrhythmia'),
      ('مرض الشرايين الطرفية', 'Peripheral artery disease'),
      ('جلطات سابقة', 'Previous blood clots'),
    ],
    SpecialtyClinicType.vascularSurgery: [
      ('مرض الشرايين الطرفية', 'Peripheral artery disease'),
      ('دوالي الأوردة', 'Varicose veins'),
      ('خثار وريدي عميق', 'Deep vein thrombosis'),
      ('أم الدم', 'Aneurysm'),
      ('قرحة أو جرح وعائي مزمن', 'Chronic vascular wound or ulcer'),
      ('اعتلال قصور الوريد المزمن', 'Chronic venous insufficiency'),
    ],
    SpecialtyClinicType.dermatology: [
      ('إكزيما', 'Eczema'),
      ('صدفية', 'Psoriasis'),
      ('حب الشباب', 'Acne'),
      ('حساسية جلدية', 'Skin allergy'),
      ('عدوى فطرية', 'Fungal infection'),
      ('تساقط الشعر', 'Hair loss'),
    ],
    SpecialtyClinicType.neurosurgery: [
      ('صداع مزمن', 'Chronic headache'),
      ('آلام الظهر', 'Back pain'),
      ('تشنجات', 'Seizures'),
      ('ضعف الأطراف', 'Limb weakness'),
      ('تنميل أو اضطراب الإحساس', 'Numbness or sensory changes'),
      ('إصابة سابقة', 'Previous injury'),
    ],
  };

  static const _plasticMedicalHistoryFlags = <(String, String)>[
    ('السكري', 'Diabetes'),
    ('ارتفاع ضغط الدم', 'Hypertension'),
    ('أمراض القلب أو الأوعية', 'Heart or vascular disease'),
    ('اضطراب نزف أو تجلط', 'Bleeding or clotting disorder'),
    ('استخدام مميعات الدم', 'Blood thinner use'),
    ('مشكلة سابقة مع التخدير', 'Previous anesthesia complication'),
    ('ضعف التئام الجروح أو ندبات بارزة', 'Poor wound healing or raised scars'),
    (
      'مرض مناعي أو علاج مثبط للمناعة',
      'Immune disorder or immunosuppressive treatment',
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _ageYears = TextEditingController();
  final _ageMonths = TextEditingController();
  final _ageDays = TextEditingController();
  final _whatsapp = TextEditingController();
  final _address = TextEditingController();
  final _complaint = TextEditingController();
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _waist = TextEditingController();
  final _hipCircumference = TextEditingController();
  final _bloodPressure = TextEditingController();
  late final _systolic = TextEditingController(
    text: _bloodPressure.text.split('/').first,
  );
  late final _diastolic = TextEditingController(
    text: _bloodPressure.text.contains('/')
        ? _bloodPressure.text.split('/')[1]
        : '',
  );
  final _complaintDetails = ComplaintDetailsController();
  final _pulse = TextEditingController();
  final _temperature = TextEditingController();
  final _oxygenSaturation = TextEditingController();
  final _bloodGlucose = TextEditingController();
  final _medicalHistory = TextEditingController();
  final _previousSurgeries = TextEditingController();
  final _anesthesiaHistory = TextEditingController();
  final _allergies = TextEditingController();
  final _medications = TextEditingController();
  final _medicationsFocus = FocusNode();
  final _previousWeightTreatments = TextEditingController();
  final _dietHistory = TextEditingController();
  final _activity = TextEditingController();
  final _goal = TextEditingController();
  final _assessment = TextEditingController();
  final _plan = TextEditingController();

  final Set<int> _selectedConditions = {};
  final Set<int> _selectedMedicalHistoryFlags = {};
  DateTime? _birthDate;
  DateTime? _followUpDate;
  String? _sex;
  String? _smokingStatus;
  String _visitType = '';
  String? _ageError;
  bool _ageExpanded = false;
  bool _sameWhatsappAsPhone = true;
  final Set<String> _selectedDermatologyComplaints = {};
  String _skinType = '';
  String _severityScale = '';
  final Set<String> _bodyAreas = {};
  final Set<String> _lesionTypes = {};
  final _lesionSize = TextEditingController();
  final _lesionColor = TextEditingController();
  final _lesionDistribution = TextEditingController();
  final _severityScore = TextEditingController();
  final _sunExposure = TextEditingController();
  final _familyHistory = TextEditingController();
  final _pastHistory = TextEditingController();
  bool get _ar => widget.isArabic;
  String tr(String ar, String en) => _ar ? ar : en;

  String get _title =>
      widget.clinicName ??
      switch (widget.type) {
        SpecialtyClinicType.bariatricSurgery => tr(
          'عيادة جراحات السمنة',
          'Bariatric Surgery Clinic',
        ),
        SpecialtyClinicType.internalMedicine => tr(
          'عيادة الباطنة',
          'Internal Medicine Clinic',
        ),
        SpecialtyClinicType.nutrition => tr(
          'عيادة التغذية',
          'Nutrition Clinic',
        ),
        SpecialtyClinicType.plasticSurgery => tr(
          'عيادة جراحة التجميل',
          'Plastic Surgery Clinic',
        ),
        SpecialtyClinicType.cardiovascular => tr(
          'عيادة القلب والأوعية الدموية',
          'Cardiovascular Clinic',
        ),
        SpecialtyClinicType.vascularSurgery => tr(
          'عيادة جراحة الأوعية الدموية',
          'Vascular Surgery Clinic',
        ),
        SpecialtyClinicType.dermatology => tr(
          'عيادة الجلدية',
          'Dermatology Clinic',
        ),
        SpecialtyClinicType.neurosurgery => tr(
          'عيادة جراحة المخ والأعصاب',
          'Neurosurgery Clinic',
        ),
      };

  String get _subtitle => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => tr(
      'تقييم متكامل قبل اتخاذ القرار العلاجي',
      'Structured assessment before treatment decisions',
    ),
    SpecialtyClinicType.internalMedicine => tr(
      'شكوى المريض والتاريخ المرضي والعلامات الحيوية',
      'Presenting concern, medical history, and vital signs',
    ),
    SpecialtyClinicType.nutrition => tr(
      'العادات الغذائية والنشاط والأهداف',
      'Dietary pattern, activity, and patient goals',
    ),
    SpecialtyClinicType.plasticSurgery => tr(
      'تقييم الحالة والتاريخ الجراحي وخطة الرعاية',
      'Patient assessment, surgical history, and care plan',
    ),
    SpecialtyClinicType.cardiovascular => tr(
      'الشكوى القلبية والعلامات الحيوية والتاريخ المرضي',
      'Cardiovascular concerns, vital signs, and medical history',
    ),
    SpecialtyClinicType.vascularSurgery => tr(
      'شكوى الأوعية والألم أو التورم والتاريخ الصحي والجراحي',
      'Vascular symptoms, pain or swelling, and medical/surgical history',
    ),
    SpecialtyClinicType.dermatology => tr(
      'الشكوى الجلدية والحساسية والتاريخ المرضي',
      'Skin concerns, allergies, and medical history',
    ),
    SpecialtyClinicType.neurosurgery => tr(
      'الأعراض العصبية والتاريخ المرضي والعلامات الحيوية',
      'Neurological concerns, medical history, and vital signs',
    ),
  };

  String get _documentationTip => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => tr(
      'تذكير توثيقي: سجّل مسار الوزن السابق والأمراض المصاحبة والتقييم متعدد التخصصات. هذا النموذج لا يحدد أهلية الجراحة ولا يستبدل قرار الفريق المعالج.',
      'Documentation tip: record prior weight-management history, comorbidities, and multidisciplinary assessment. This form does not determine surgical eligibility or replace the care team.',
    ),
    SpecialtyClinicType.internalMedicine => tr(
      'تذكير توثيقي: راجع الحساسية والأدوية الحالية وسجّل العلامات الحيوية المتاحة قبل إتمام التقييم.',
      'Documentation tip: review allergies and current medicines, and record available vital signs before completing the assessment.',
    ),
    SpecialtyClinicType.nutrition => tr(
      'تذكير توثيقي: دوّن نمط الوجبات والنشاط والهدف المتفق عليه، واجعل الخطة فردية بالتعاون مع اختصاصي التغذية.',
      'Documentation tip: record meal patterns, activity, and agreed goals; tailor the plan with a nutrition professional.',
    ),
    SpecialtyClinicType.plasticSurgery => tr(
      'تذكير توثيقي: راجع الأمراض والأدوية والحساسية ومشكلات التخدير والتئام الجروح. الاختيارات تسجل إفادة المريض ولا تُعد تشخيصًا.',
      'Documentation tip: review conditions, medicines, allergies, anesthesia issues, and wound healing. Selections record patient-reported history and are not diagnoses.',
    ),
    SpecialtyClinicType.cardiovascular => tr(
      'تذكير توثيقي: سجّل العلامات الحيوية والأدوية والحساسية والأعراض التحذيرية، وصعّد الحالات العاجلة للتقييم المناسب.',
      'Documentation tip: record vital signs, medicines, allergies, and warning symptoms; escalate urgent cases for appropriate assessment.',
    ),
    SpecialtyClinicType.vascularSurgery => tr(
      'تذكير توثيقي: سجّل موضع الشكوى وشدة الألم والتورم وجرحيات الأطراف والتاريخ الوعائي والأدوية المضادة للتخثر، وصعّد علامات نقص التروية أو الجلطة الحادة.',
      'Documentation tip: document symptom location, pain, swelling, limb wounds, vascular history, and anticoagulants; escalate acute ischemia or thrombosis signs.',
    ),
    SpecialtyClinicType.dermatology => tr(
      'تذكير توثيقي: وثّق بداية الأعراض ومواقعها والعلاجات السابقة والحساسيات المعروفة.',
      'Documentation tip: document symptom onset and location, prior treatments, and known allergies.',
    ),
    SpecialtyClinicType.neurosurgery => tr(
      'تذكير توثيقي: وثّق بداية الأعراض وتطورها والتاريخ العصبي والعلامات الحيوية، وصعّد الحالات العاجلة.',
      'Documentation tip: document symptom onset and progression, neurological history, and vital signs; escalate urgent cases.',
    ),
  };

  Color get _accent => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => const Color(0xFF7044B8),
    SpecialtyClinicType.internalMedicine => const Color(0xFF147D72),
    SpecialtyClinicType.nutrition => const Color(0xFF4A8B42),
    SpecialtyClinicType.plasticSurgery => const Color(0xFFB05D8C),
    SpecialtyClinicType.cardiovascular => const Color(0xFFD94B58),
    SpecialtyClinicType.vascularSurgery => const Color(0xFF397A98),
    SpecialtyClinicType.dermatology => const Color(0xFF588C78),
    SpecialtyClinicType.neurosurgery => const Color(0xFF6574B8),
  };

  Color get _accentDark => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => const Color(0xFF4E2C87),
    SpecialtyClinicType.internalMedicine => const Color(0xFF075C56),
    SpecialtyClinicType.nutrition => const Color(0xFF326D32),
    SpecialtyClinicType.plasticSurgery => const Color(0xFF713858),
    SpecialtyClinicType.cardiovascular => const Color(0xFF8F2639),
    SpecialtyClinicType.vascularSurgery => const Color(0xFF1E4C66),
    SpecialtyClinicType.dermatology => const Color(0xFF315D50),
    SpecialtyClinicType.neurosurgery => const Color(0xFF3B477C),
  };

  IconData get _icon => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => Icons.monitor_weight_outlined,
    SpecialtyClinicType.internalMedicine => Icons.medical_services_outlined,
    SpecialtyClinicType.nutrition => Icons.restaurant_menu_outlined,
    SpecialtyClinicType.plasticSurgery =>
      Icons.face_retouching_natural_outlined,
    SpecialtyClinicType.cardiovascular => Icons.favorite_border_rounded,
    SpecialtyClinicType.vascularSurgery => Icons.bloodtype_outlined,
    SpecialtyClinicType.dermatology => Icons.spa_outlined,
    SpecialtyClinicType.neurosurgery => Icons.psychology_outlined,
  };

  List<(String, String)> get _conditionOptions => _conditions[widget.type]!;

  @override
  void initState() {
    super.initState();
    if (widget.type == SpecialtyClinicType.dermatology ||
        widget.type == SpecialtyClinicType.vascularSurgery) {
      final service = widget.type == SpecialtyClinicType.dermatology
          ? _dermatologyService
          : _vascularService;
      CustomFieldOptions.instance.load(service).then((_) {
        if (mounted) setState(() {});
      });
    }
    if (widget.type == SpecialtyClinicType.vascularSurgery) {
      _visitType = 'exam';
    }
    final patient = widget.patient;
    if (patient != null) _restore(patient);
  }

  void _restore(SpecialtyClinicPatient patient) {
    _name.text = patient.name;
    _phone.text = patient.phone;
    _sameWhatsappAsPhone =
        patient.whatsapp.isEmpty || patient.whatsapp == patient.phone;
    _whatsapp.text = _sameWhatsappAsPhone ? patient.phone : patient.whatsapp;
    _ageYears.text = patient.ageYears;
    _ageMonths.text = patient.ageMonths;
    _ageDays.text = patient.ageDays;
    _address.text = patient.address;
    _birthDate = patient.birthDate;
    _sex = patient.sex.isEmpty ? null : patient.sex;
    _weight.text = patient.weight;
    _height.text = patient.height;
    _waist.text = patient.waist;
    _hipCircumference.text = patient.hipCircumference;
    _medicalHistory.text = patient.medicalHistory;
    _previousSurgeries.text = patient.previousSurgeries;
    _anesthesiaHistory.text = patient.anesthesiaHistory;
    _smokingStatus = patient.smokingStatus.isEmpty
        ? null
        : patient.smokingStatus;
    _allergies.text = patient.allergies;
    _medications.text = patient.medications;
    _previousWeightTreatments.text = patient.previousWeightTreatments;
    _dietHistory.text = patient.dietHistory;
    _activity.text = patient.activity;
    _goal.text = patient.goal;
    for (var i = 0; i < _conditionOptions.length; i++) {
      if (patient.conditions.contains(_conditionOptions[i].$2)) {
        _selectedConditions.add(i);
      }
    }
    for (var i = 0; i < _plasticMedicalHistoryFlags.length; i++) {
      if (patient.medicalHistoryFlags.contains(
        _plasticMedicalHistoryFlags[i].$2,
      )) {
        _selectedMedicalHistoryFlags.add(i);
      }
    }
    if (widget.newVisit) {
      _visitType = 'follow_up';
      _weight.clear();
      return;
    }
    _visitType = patient.visitType.isEmpty ? _visitType : patient.visitType;
    _complaint.text = _complaintDetails.restore(patient.complaint);
    _bloodPressure.text = patient.bloodPressure;
    _pulse.text = patient.pulse;
    _temperature.text = patient.temperature;
    _oxygenSaturation.text = patient.oxygenSaturation;
    _bloodGlucose.text = patient.bloodGlucose;
    _assessment.text = patient.assessment;
    _plan.text = patient.plan;
    _followUpDate = patient.followUpDate;
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _ageYears,
      _ageMonths,
      _ageDays,
      _whatsapp,
      _address,
      _complaint,
      _weight,
      _height,
      _waist,
      _hipCircumference,
      _bloodPressure,
      _systolic,
      _diastolic,
      _pulse,
      _temperature,
      _oxygenSaturation,
      _bloodGlucose,
      _medicalHistory,
      _previousSurgeries,
      _anesthesiaHistory,
      _allergies,
      _medications,
      _previousWeightTreatments,
      _dietHistory,
      _activity,
      _goal,
      _assessment,
      _plan,
      _lesionSize,
      _lesionColor,
      _lesionDistribution,
      _severityScore,
      _sunExposure,
      _familyHistory,
      _pastHistory,
    ]) {
      controller.dispose();
    }
    _complaintDetails.dispose();
    _medicationsFocus.dispose();
    super.dispose();
  }

  SpecialtyClinicPatient _buildPatient() {
    final existing = widget.patient;
    final draft = _sheetPatient();
    final visits = widget.type == SpecialtyClinicType.vascularSurgery
        ? _visitsFor(draft)
        : existing?.visits ?? const <SpecialtyVisitRecord>[];
    final patient = SpecialtyClinicPatient.fromJson({
      'id': existing?.id,
      'patient_name': draft.name,
      'service': draft._serviceKey,
      'created_at': existing?.createdAt?.toIso8601String(),
      'details': {
        ...draft.toJson(),
        'visits': [for (final visit in visits) visit.toJson()],
      },
    });
    return existing == null ? patient : patient.withAttachmentsFrom(existing);
  }

  List<SpecialtyVisitRecord> _visitsFor(SpecialtyClinicPatient draft) {
    final existing = widget.patient;
    final now = DateTime.now();
    if (existing == null) {
      return [SpecialtyVisitRecord.fromPatient(draft, date: now)];
    }
    final history = existing.visitHistory;
    if (widget.newVisit) {
      return [SpecialtyVisitRecord.fromPatient(draft, date: now), ...history];
    }
    // Editing corrects the latest visit rather than adding another one.
    return [
      SpecialtyVisitRecord.fromPatient(draft, date: history.first.date),
      ...history.skip(1),
    ];
  }

  SpecialtyClinicPatient _sheetPatient() => SpecialtyClinicPatient(
    type: widget.type,
    visitType: _visitType,
    name: _name.text.trim(),
    phone: _phone.text.trim(),
    age: _ageDescription,
    ageYears: _ageYears.text.trim(),
    ageMonths: _ageMonths.text.trim(),
    ageDays: _ageDays.text.trim(),
    whatsapp: _whatsapp.text.trim(),
    address: _address.text.trim(),
    birthDate: _birthDate,
    sex: _sex ?? '',
    complaint: _complaintDetails.appendTo(_complaint.text, isArabic: _ar),
    duration: _complaintDetails.durationSummary(isArabic: _ar),
    weight: _weight.text.trim(),
    height: _height.text.trim(),
    waist: _waist.text.trim(),
    hipCircumference: _hipCircumference.text.trim(),
    bloodPressure: _bloodPressureValue,
    pulse: _pulse.text.trim(),
    temperature: _temperature.text.trim(),
    oxygenSaturation: _oxygenSaturation.text.trim(),
    bloodGlucose: _bloodGlucose.text.trim(),
    conditions: [
      for (final index in _selectedConditions.toList()..sort())
        _conditionOptions[index].$2,
    ],
    medicalHistoryFlags: [
      for (final index in _selectedMedicalHistoryFlags.toList()..sort())
        _plasticMedicalHistoryFlags[index].$2,
    ],
    medicalHistory: _medicalHistory.text.trim(),
    previousSurgeries: _previousSurgeries.text.trim(),
    anesthesiaHistory: _anesthesiaHistory.text.trim(),
    smokingStatus: _smokingStatus ?? '',
    allergies: _allergies.text.trim(),
    medications: _medications.text.trim(),
    previousWeightTreatments: _previousWeightTreatments.text.trim(),
    dietHistory: _dietHistory.text.trim(),
    activity: _activity.text.trim(),
    goal: _goal.text.trim(),
    assessment: _assessment.text.trim(),
    plan: _plan.text.trim(),
    followUpDate: _followUpDate,
    dermatology: widget.type == SpecialtyClinicType.dermatology
        ? DermatologyExam(
            skinType: _skinType,
            bodyAreas: _bodyAreas.toList(),
            lesionTypes: _lesionTypes.toList(),
            lesionSize: _lesionSize.text.trim(),
            lesionColor: _lesionColor.text.trim(),
            lesionDistribution: _lesionDistribution.text.trim(),
            severityScale: _severityScale,
            severityScore: _severityScore.text.trim(),
            sunExposure: _sunExposure.text.trim(),
            familyHistory: _familyHistory.text.trim(),
            pastHistory: _pastHistory.text.trim(),
          )
        : widget.patient?.dermatology ?? const DermatologyExam(),
  );

  Widget _chipGroup(
    String title,
    List<(String, String)> options,
    Set<String> selected,
    String keyPrefix,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Wrap(
        spacing: 7,
        runSpacing: 4,
        children: [
          for (final option in options)
            FilterChip(
              key: Key('$keyPrefix-${option.$2}'),
              label: Text(tr(option.$1, option.$2)),
              selected: selected.contains(option.$1),
              onSelected: (value) => setState(() {
                value ? selected.add(option.$1) : selected.remove(option.$1);
              }),
            ),
        ],
      ),
    ],
  );

  List<Widget> _dermatologyExamFields() => [
    DropdownButtonFormField<String>(
      key: const Key('dermatology-skin-type'),
      initialValue: _skinType.isEmpty ? null : _skinType,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: tr('نوع البشرة (فيتزباتريك)', 'Skin type (Fitzpatrick)'),
        prefixIcon: Icon(Icons.palette_outlined, size: 19, color: _accent),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      items: [
        for (final type in dermatologySkinTypes)
          DropdownMenuItem(
            value: type.$1,
            child: Text(type.$2, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) => setState(() => _skinType = value ?? ''),
    ),
    _chipGroup(
      tr('مناطق الإصابة (خريطة الجسم)', 'Affected areas (body map)'),
      dermatologyBodyAreas,
      _bodyAreas,
      'derm-area',
    ),
    _chipGroup(
      tr('نوع الآفة', 'Lesion type'),
      dermatologyLesionTypes,
      _lesionTypes,
      'derm-lesion',
    ),
    _pair(
      _field(
        _lesionSize,
        tr('حجم الآفة', 'Lesion size'),
        Icons.straighten_rounded,
        fieldKey: const Key('dermatology-lesion-size'),
      ),
      _field(
        _lesionColor,
        tr('لون الآفة', 'Lesion color'),
        Icons.color_lens_outlined,
      ),
    ),
    _field(
      _lesionDistribution,
      tr('التوزع (متماثل، موضعي، منتشر...)', 'Distribution'),
      Icons.scatter_plot_outlined,
    ),
    _pair(
      DropdownButtonFormField<String>(
        key: const Key('dermatology-severity-scale'),
        initialValue: _severityScale,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: tr('مقياس الشدة', 'Severity scale'),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        items: [
          for (final scale in dermatologySeverityScales)
            DropdownMenuItem(
              value: scale.$1,
              child: Text(scale.$2, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) => setState(() => _severityScale = value ?? ''),
      ),
      _field(
        _severityScore,
        tr('الدرجة', 'Score'),
        Icons.speed_rounded,
        decimal: true,
        fieldKey: const Key('dermatology-severity-score'),
      ),
    ),
    _field(
      _sunExposure,
      tr('التعرض للشمس / نمط الحياة', 'Sun exposure / lifestyle'),
      Icons.wb_sunny_outlined,
    ),
    _field(
      _familyHistory,
      tr('تاريخ عائلي لأمراض جلدية', 'Family history of skin disease'),
      Icons.family_restroom_outlined,
      lines: 2,
    ),
  ];

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!isValidBloodPressure(_bloodPressure.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('اكتب الضغط بالشكل 120/80', 'Enter BP as 120/80')),
        ),
      );
      return;
    }
    if (widget.type == SpecialtyClinicType.plasticSurgery &&
        _ageYears.text.trim().isEmpty &&
        _ageMonths.text.trim().isEmpty &&
        _ageDays.text.trim().isEmpty) {
      setState(() {
        _ageExpanded = true;
        _ageError = tr('أدخل العمر', 'Enter the age');
      });
      return;
    }
    if (widget.type == SpecialtyClinicType.vascularSurgery) {
      for (final item in _splitItems(_medications.text)) {
        try {
          await CustomFieldOptions.instance.add(
            _vascularService,
            _vascularMedicationField,
            item,
          );
        } on Object {
          // Keep saving the patient even if a suggestion cannot be shared.
        }
      }
    }
    if (mounted) Navigator.of(context).pop(_buildPatient());
  }

  String get _ageDescription => [
    if (widget.type == SpecialtyClinicType.vascularSurgery &&
        _ageYears.text.trim().isNotEmpty)
      '${_ageYears.text.trim()} Years',
    if (widget.type != SpecialtyClinicType.vascularSurgery) ...[
      if (_ageYears.text.trim().isNotEmpty) '${_ageYears.text.trim()} Years',
      if (_ageMonths.text.trim().isNotEmpty) '${_ageMonths.text.trim()} Months',
      if (_ageDays.text.trim().isNotEmpty) '${_ageDays.text.trim()} Days',
    ],
  ].join(', ');

  String get _bloodPressureValue => normalizeBloodPressure(_bloodPressure.text);

  List<(String, String)> get _vascularPlanTemplates {
    final templates = <(String, String)>[];
    for (final value in CustomFieldOptions.instance.of(
      _vascularService,
      _vascularPlanField,
    )) {
      try {
        final data = jsonDecode(value);
        if (data is Map && data['name'] is String && data['plan'] is String) {
          templates.add((data['name'] as String, data['plan'] as String));
          continue;
        }
      } on FormatException {
        // Older values may contain the plan directly.
      }
      templates.add((value, value));
    }
    return templates;
  }

  Future<void> _saveVascularPlanTemplate() async {
    if (_plan.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('اكتب الخطة أولاً ثم احفظها كقالب.', 'Enter a plan first.'),
          ),
        ),
      );
      return;
    }
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('حفظ قالب الخطة', 'Save plan template')),
        content: TextField(
          key: const Key('vascular-plan-template-name'),
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: tr('اسم القالب', 'Template name'),
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            key: const Key('vascular-plan-template-confirm'),
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(tr('حفظ القالب', 'Save template')),
          ),
        ],
      ),
    );
    final templateName = name?.trim() ?? '';
    if (templateName.isEmpty || !mounted) return;
    try {
      await CustomFieldOptions.instance.add(
        _vascularService,
        _vascularPlanField,
        jsonEncode({'name': templateName, 'plan': _plan.text.trim()}),
        reportErrors: true,
      );
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('تم حفظ قالب الخطة.', 'The plan template was saved.'),
            ),
          ),
        );
      }
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('تعذر حفظ القالب: $error', 'Save failed: $error')),
          ),
        );
      }
    }
  }

  Future<void> _selectVascularPlanTemplate() async {
    final templates = _vascularPlanTemplates;
    if (templates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'لا توجد قوالب بعد. اكتب خطة واحفظها كقالب.',
              'No templates yet. Save the current plan as a template.',
            ),
          ),
        ),
      );
      return;
    }
    final selected = await showModalBottomSheet<(String, String)>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        children: [
          Text(
            tr('اختر قالب الخطة', 'Choose a plan template'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          for (final template in templates)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                key: Key('vascular-plan-template-${template.$1}'),
                leading: const Icon(Icons.description_outlined),
                title: Text(
                  template.$1,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(template.$2, maxLines: 2),
                onTap: () => Navigator.pop(sheetContext, template),
              ),
            ),
        ],
      ),
    );
    if (selected != null && mounted) {
      setState(() => _plan.text = selected.$2);
    }
  }

  Widget _vascularPlanEditor() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _field(
        _plan,
        _planLabel,
        Icons.checklist_rounded,
        lines: 3,
        fieldKey: const Key('vascular-plan-field'),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            key: const Key('vascular-plan-template-picker'),
            onPressed: _selectVascularPlanTemplate,
            icon: const Icon(Icons.folder_open_outlined, size: 19),
            label: Text(
              tr(
                'قوالب الخطة (${_vascularPlanTemplates.length})',
                'Plan templates (${_vascularPlanTemplates.length})',
              ),
            ),
          ),
          TextButton.icon(
            key: const Key('vascular-plan-template-add'),
            onPressed: _saveVascularPlanTemplate,
            icon: const Icon(Icons.add_task_rounded, size: 19),
            label: Text(tr('حفظ كقالب', 'Save as template')),
          ),
        ],
      ),
    ],
  );

  Widget _bloodPressurePair() => _field(
    _bloodPressure,
    tr('ضغط الدم (انقباضي/انبساطي)', 'Blood pressure (systolic/diastolic)'),
    Icons.favorite_border_rounded,
    keyboard: TextInputType.text,
    inputFormatters: [
      BloodPressureInputFormatter(),
      LengthLimitingTextInputFormatter(7),
    ],
    fieldKey: Key('${widget.type.name}-blood-pressure'),
    hintText: '120/80',
  );

  void _syncSplitBloodPressure() {
    final s = _systolic.text.trim();
    final d = _diastolic.text.trim();
    _bloodPressure.text = s.isEmpty && d.isEmpty ? '' : '$s/$d';
  }

  /// One field holding two separate inputs: systolic and diastolic.
  Widget _splitBloodPressureField() {
    InputBorder border([Color? color, double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: color ?? const Color(0xFFE1E7EE),
        width: width,
      ),
    );
    Widget part(TextEditingController c, String hint, Key key) => Expanded(
      child: TextField(
        key: key,
        controller: c,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        onChanged: (_) => _syncSplitBloodPressure(),
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          border: InputBorder.none,
        ),
      ),
    );
    return InputDecorator(
      decoration: InputDecoration(
        labelText: tr('ضغط الدم (mmHg)', 'Blood pressure (mmHg)'),
        prefixIcon: Icon(
          Icons.favorite_border_rounded,
          size: 19,
          color: _accent,
        ),
        filled: true,
        fillColor: const Color(0xFFF7F9FC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        border: border(),
        enabledBorder: border(),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            part(
              _systolic,
              tr('الانقباضي', 'Systolic'),
              const Key('dermatology-blood-pressure-systolic'),
            ),
            const Text(
              '/',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w300),
            ),
            part(
              _diastolic,
              tr('الانبساطي', 'Diastolic'),
              const Key('dermatology-blood-pressure-diastolic'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weightHeightFields({bool plastic = false}) => _pair(
    _field(
      _weight,
      tr('الوزن (كجم)', 'Weight (kg)'),
      Icons.monitor_weight_outlined,
      decimal: true,
      fieldKey: plastic ? const Key('plastic-weight') : null,
      onChanged: (_) => setState(() {}),
    ),
    _field(
      _height,
      tr('الطول (سم)', 'Height (cm)'),
      Icons.height_rounded,
      decimal: true,
      fieldKey: plastic ? const Key('plastic-height') : null,
      onChanged: (_) => setState(() {}),
    ),
  );

  void _phoneChanged(String value) {
    if (_sameWhatsappAsPhone) {
      _whatsapp.text = value;
    }
  }

  void _whatsappChanged(String value) {
    if (_sameWhatsappAsPhone && value != _phone.text) {
      setState(() => _sameWhatsappAsPhone = false);
    }
  }

  void _setSameWhatsappAsPhone(bool value) {
    setState(() {
      _sameWhatsappAsPhone = value;
      if (value) _whatsapp.text = _phone.text;
    });
  }

  List<String> get _dermatologyComplaintOptions => [
    for (final complaint in _dermatologyComplaints)
      tr(complaint.$1, complaint.$2),
    ...CustomFieldOptions.instance.of(
      _dermatologyService,
      _dermatologyComplaintField,
    ),
  ];

  void _updateDermatologyComplaint() {
    _complaint.text = _selectedDermatologyComplaints.join('، ');
  }

  Future<void> _addDermatologyComplaint(
    void Function(void Function()) setDialogState,
  ) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('إضافة شكوى جديدة', 'Add a new complaint')),
        content: TextField(
          key: const Key('dermatology-new-complaint-field'),
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: tr('اسم الشكوى', 'Complaint name'),
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (text) => Navigator.of(dialogContext).pop(text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(tr('إضافة', 'Add')),
          ),
        ],
      ),
    );
    final complaint = value?.trim() ?? '';
    if (complaint.isEmpty || !mounted) return;
    setDialogState(() {
      _selectedDermatologyComplaints.add(complaint);
      _updateDermatologyComplaint();
    });
    setState(() {});
    await CustomFieldOptions.instance.add(
      _dermatologyService,
      _dermatologyComplaintField,
      complaint,
    );
  }

  Future<void> _selectDermatologyComplaints() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('اختر الشكاوى الجلدية', 'Select skin concerns')),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final complaint
                            in _dermatologyComplaintOptions.toSet())
                          CheckboxListTile(
                            key: Key('dermatology-complaint-$complaint'),
                            value: _selectedDermatologyComplaints.contains(
                              complaint,
                            ),
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(complaint),
                            onChanged: (selected) {
                              setDialogState(() {
                                if (selected ?? false) {
                                  _selectedDermatologyComplaints.add(complaint);
                                } else {
                                  _selectedDermatologyComplaints.remove(
                                    complaint,
                                  );
                                }
                                _updateDermatologyComplaint();
                              });
                              setState(() {});
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('dermatology-add-complaint'),
                  onPressed: () => _addDermatologyComplaint(setDialogState),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(tr('إضافة شكوى جديدة', 'Add new complaint')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(tr('تم', 'Done')),
            ),
          ],
        ),
      ),
    );
  }

  static const _dermatologyAllergyField = 'dermatology_allergies';
  static const _dermatologyPastHistoryField = 'dermatology_past_history';

  List<String> _splitItems(String text) => [
    for (final part in text.split(RegExp('[،,]')))
      if (part.trim().isNotEmpty) part.trim(),
  ];

  Future<String?> _askNewItem(String title, String label) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
          textInputAction: TextInputAction.done,
          onSubmitted: (text) => Navigator.of(dialogContext).pop(text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(tr('إضافة', 'Add')),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDermatologyItems({
    required String title,
    required String field,
    required List<(String, String)> base,
    required TextEditingController target,
    String service = _dermatologyService,
  }) async {
    final selected = _splitItems(target.text);
    void sync() => target.text = selected.join('، ');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final options = <String>{
            for (final item in base) tr(item.$1, item.$2),
            ...CustomFieldOptions.instance.of(service, field),
            ...selected,
          };
          return AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final option in options)
                            CheckboxListTile(
                              value: selected.contains(option),
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(option),
                              onChanged: (checked) {
                                setDialogState(() {
                                  if (checked ?? false) {
                                    selected.add(option);
                                  } else {
                                    selected.remove(option);
                                  }
                                  sync();
                                });
                                setState(() {});
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final value = (await _askNewItem(
                        tr('إضافة عنصر جديد', 'Add a new item'),
                        tr('اسم العنصر', 'Item name'),
                      ))?.trim();
                      if (value == null || value.isEmpty) return;
                      setDialogState(() {
                        if (!selected.contains(value)) selected.add(value);
                        sync();
                      });
                      setState(() {});
                      try {
                        await CustomFieldOptions.instance.add(
                          service,
                          field,
                          value,
                        );
                        if (context.mounted) setDialogState(() {});
                      } on Object {
                        // The item stays selected even if it can't be shared.
                      }
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: Text(tr('إضافة عنصر جديد', 'Add new item')),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(tr('تم', 'Done')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _dermatologyPicker({
    required Key fieldKey,
    required String label,
    required IconData icon,
    required String field,
    required List<(String, String)> base,
    required TextEditingController target,
    String service = _dermatologyService,
  }) => InkWell(
    key: fieldKey,
    onTap: () => _pickDermatologyItems(
      title: label,
      field: field,
      base: base,
      target: target,
      service: service,
    ),
    borderRadius: BorderRadius.circular(14),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19, color: _accent),
        suffixIcon: Icon(Icons.arrow_drop_down_rounded, color: _accent),
        filled: true,
        fillColor: const Color(0xFFF7F9FC),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(
        target.text.isEmpty ? tr('اختر', 'Select') : target.text,
        style: TextStyle(
          color: target.text.isEmpty ? const Color(0xFF8A96A8) : null,
        ),
      ),
    ),
  );

  Widget _vascularPicker({
    required Key fieldKey,
    required String label,
    required IconData icon,
    required String field,
    required List<(String, String)> base,
    required TextEditingController target,
  }) => _dermatologyPicker(
    fieldKey: fieldKey,
    label: label,
    icon: icon,
    field: field,
    base: base,
    target: target,
    service: _vascularService,
  );

  Widget _visitTypeSelector() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _caption(tr('نوع الزيارة', 'Visit type')),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (value, ar, en) in const [
            ('exam', 'كشف', 'Examination'),
            ('follow_up', 'متابعة', 'Follow-up'),
            ('other', 'أخرى', 'Other'),
          ])
            KeyedSubtree(
              key: Key('vascular-visit-type-$value'),
              child: _pill(
                tr(ar, en),
                selected: _visitType == value,
                onTap: () => setState(() => _visitType = value),
              ),
            ),
        ],
      ),
    ],
  );

  Widget _buildVascularMedicationField() {
    final known = <String>{
      'أسبيرين',
      'كلوبيدوجريل',
      'وارفارين',
      'أبكسابان',
      'ريفاروكسبان',
      'دابيجاتران',
      'إنوكسبارين',
      'أتورفاستاتين',
      'روسوفاستاتين',
      'كارفيديلول',
      'لوسارتان',
      'أملوديبين',
      'ميتفورمين',
      for (final value in widget.medicationSuggestions)
        for (final item in _splitItems(value)) item,
      ...CustomFieldOptions.instance.of(
        _vascularService,
        _vascularMedicationField,
      ),
    };
    // Text after the last separator is the medicine still being typed.
    String lastItem(String text) => text.split(RegExp('[،,]')).last.trim();
    return RawAutocomplete<String>(
      textEditingController: _medications,
      focusNode: _medicationsFocus,
      optionsBuilder: (textEditingValue) {
        final query = lastItem(textEditingValue.text).toLowerCase();
        if (query.isEmpty) return known.take(12);
        return known.where((option) => option.toLowerCase().contains(query));
      },
      // Picking a suggestion appends it instead of replacing the whole list.
      displayStringForOption: (option) {
        final text = _medications.text;
        final separator = text.lastIndexOf(RegExp('[،,]'));
        final kept = _splitItems(
          separator < 0 ? '' : text.substring(0, separator),
        );
        final last = lastItem(text);
        if (last.isNotEmpty &&
            !option.toLowerCase().contains(last.toLowerCase())) {
          kept.add(last);
        }
        if (!kept.contains(option)) kept.add(option);
        return kept.join('، ');
      },
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: AlignmentDirectional.topStart,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220, maxWidth: 360),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    dense: true,
                    title: Text(option),
                    onTap: () => onSelected(option),
                  ),
              ],
            ),
          ),
        ),
      ),
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        return TextField(
          key: const Key('vascular-medications'),
          controller: controller,
          focusNode: focusNode,
          minLines: 2,
          maxLines: 3,
          onSubmitted: (_) => onFieldSubmitted(),
          decoration: InputDecoration(
            labelText: tr('الأدوية الحالية', 'Current medications'),
            prefixIcon: Icon(
              Icons.medication_outlined,
              size: 19,
              color: _accent,
            ),
            filled: true,
            fillColor: const Color(0xFFF7F9FC),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      },
    );
  }

  Widget _complaintField() {
    if (widget.type == SpecialtyClinicType.vascularSurgery) {
      return _vascularPicker(
        fieldKey: const Key('vascular-complaint'),
        label: tr('الشكوى الوعائية', 'Vascular complaint'),
        icon: Icons.notes_rounded,
        field: 'vascular_complaints',
        base: _vascularComplaintOptions,
        target: _complaint,
      );
    }
    if (widget.type != SpecialtyClinicType.dermatology) {
      return _field(
        _complaint,
        tr('الشكوى أو الهدف الرئيسي', 'Main concern or goal'),
        Icons.notes_rounded,
        lines: 2,
      );
    }
    return InkWell(
      key: const Key('dermatology-complaints-dropdown'),
      onTap: _selectDermatologyComplaints,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: tr('الشكاوى الجلدية', 'Skin concerns'),
          prefixIcon: Icon(Icons.notes_rounded, size: 19, color: _accent),
          suffixIcon: Icon(Icons.arrow_drop_down_rounded, color: _accent),
          filled: true,
          fillColor: const Color(0xFFF7F9FC),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
          ),
        ),
        child: Text(
          _complaint.text.isEmpty
              ? tr('اختر شكوى أو أكثر', 'Select one or more concerns')
              : _complaint.text,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: _complaint.text.isEmpty
                ? const Color(0xFF718096)
                : const Color(0xFF26384A),
          ),
        ),
      ),
    );
  }

  Widget _sameWhatsappToggle() => CheckboxListTile(
    key: const Key('specialty-same-whatsapp'),
    value: _sameWhatsappAsPhone,
    onChanged: (value) => _setSameWhatsappAsPhone(value ?? false),
    activeColor: _accent,
    contentPadding: EdgeInsets.zero,
    visualDensity: VisualDensity.compact,
    controlAffinity: ListTileControlAffinity.leading,
    title: Text(
      tr('رقم واتساب هو نفس رقم الهاتف', 'WhatsApp is the same as phone'),
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
  );

  Widget _ageInput() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('plastic-age-toggle'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() {
            _ageExpanded = !_ageExpanded;
            _ageError = null;
          }),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: tr('العمر', 'Age'),
              prefixIcon: Icon(Icons.cake_outlined, color: _accent),
              suffixIcon: Icon(
                _ageExpanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                color: _accent,
              ),
              filled: true,
              fillColor: const Color(0xFFF7F9FC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
              ),
            ),
            child: Text(
              _ageDescription.isEmpty
                  ? tr('اضغط لإدخال العمر', 'Tap to enter age')
                  : _ageDescription,
              style: TextStyle(
                color: _ageDescription.isEmpty
                    ? const Color(0xFF718096)
                    : const Color(0xFF26384A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        child: _ageExpanded
            ? Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: _ageUnitField(
                        _ageYears,
                        tr('سنوات', 'Years'),
                        const Key('plastic-age-years'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ageUnitField(
                        _ageMonths,
                        tr('شهور', 'Months'),
                        const Key('plastic-age-months'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ageUnitField(
                        _ageDays,
                        tr('أيام', 'Days'),
                        const Key('plastic-age-days'),
                      ),
                    ),
                  ],
                ),
              )
            : const SizedBox.shrink(),
      ),
      if (_ageError != null)
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 12, top: 5),
          child: Text(
            _ageError!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ),
    ],
  );

  Widget _ageUnitField(
    TextEditingController controller,
    String label,
    Key key,
  ) => TextFormField(
    key: key,
    controller: controller,
    keyboardType: TextInputType.number,
    textAlign: TextAlign.center,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    onChanged: (_) => setState(() => _ageError = null),
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
      ),
    ),
  );

  Future<void> _pickDate({required bool followUp}) async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: followUp ? _followUpDate ?? today : _birthDate ?? today,
      firstDate: followUp ? today : DateTime(today.year - 110),
      lastDate: followUp ? DateTime(today.year + 5) : today,
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (followUp) {
        _followUpDate = selected;
      } else {
        _birthDate = selected;
      }
    });
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: _ar ? TextDirection.rtl : TextDirection.ltr,
    child: Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.newVisit
              ? tr('تسجيل زيارة جديدة', 'Record new visit')
              : widget.patient != null
              ? tr('تعديل ملف المريض', 'Edit patient file')
              : tr('ملف مريض جديد', 'New patient file'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        flexibleSpace: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_accentDark, _accent],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: _saveBar(),
      ),
      body: Form(
        key: _formKey,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _hero(),
                const SizedBox(height: 16),
                if (widget.newVisit)
                  _section(Icons.person_outline_rounded, widget.patient!.name, [
                    _caption(widget.patient!.formattedAge),
                  ])
                else
                  _section(
                    Icons.person_outline_rounded,
                    tr('بيانات المريض', 'Patient details'),
                    [
                      if (widget.type ==
                          SpecialtyClinicType.plasticSurgery) ...[
                        _field(
                          _name,
                          tr('اسم المريض', 'Patient name'),
                          Icons.badge_outlined,
                          required: true,
                          fieldKey: const Key('specialty-patient-name'),
                        ),
                        if (widget.type == SpecialtyClinicType.vascularSurgery)
                          _field(
                            _ageYears,
                            tr('العمر بالسنوات', 'Age in years'),
                            Icons.cake_outlined,
                            digitsOnly: true,
                            fieldKey: const Key('vascular-age-years'),
                          )
                        else
                          _ageInput(),
                        _pair(
                          _field(
                            _phone,
                            tr('رقم الهاتف', 'Phone number'),
                            Icons.phone_outlined,
                            keyboard: TextInputType.phone,
                            fieldKey: const Key('plastic-phone'),
                            onChanged: _phoneChanged,
                          ),
                          _field(
                            _whatsapp,
                            tr('رقم واتساب', 'WhatsApp number'),
                            Icons.chat_outlined,
                            keyboard: TextInputType.phone,
                            fieldKey: const Key('plastic-whatsapp'),
                            onChanged: _whatsappChanged,
                          ),
                        ),
                        _sameWhatsappToggle(),
                        _field(
                          _address,
                          tr('العنوان', 'Address'),
                          Icons.location_on_outlined,
                          lines: 2,
                          fieldKey: const Key('plastic-address'),
                        ),
                      ] else ...[
                        _field(
                          _name,
                          tr('اسم المريض', 'Patient name'),
                          Icons.badge_outlined,
                          required: true,
                          fieldKey: const Key('specialty-patient-name'),
                        ),
                        if (widget.type == SpecialtyClinicType.vascularSurgery)
                          _field(
                            _ageYears,
                            tr('العمر بالسنوات', 'Age in years'),
                            Icons.cake_outlined,
                            digitsOnly: true,
                            fieldKey: const Key('vascular-age-years'),
                          )
                        else
                          _ageInput(),
                        _pair(
                          _field(
                            _phone,
                            tr('رقم الهاتف', 'Phone number'),
                            Icons.phone_outlined,
                            keyboard: TextInputType.phone,
                            fieldKey: const Key('specialty-phone'),
                            onChanged: _phoneChanged,
                          ),
                          _field(
                            _whatsapp,
                            tr('رقم واتساب', 'WhatsApp number'),
                            Icons.chat_outlined,
                            keyboard: TextInputType.phone,
                            fieldKey: const Key('specialty-whatsapp'),
                            onChanged: _whatsappChanged,
                          ),
                        ),
                        _sameWhatsappToggle(),
                        _field(
                          _address,
                          tr('العنوان', 'Address'),
                          Icons.location_on_outlined,
                          lines: 2,
                          fieldKey: const Key('specialty-address'),
                        ),
                        if (widget.type !=
                            SpecialtyClinicType.vascularSurgery) ...[
                          _dateTile(
                            label: tr(
                              'تاريخ الميلاد (اختياري)',
                              'Date of birth (optional)',
                            ),
                            value: _birthDate,
                            onTap: () => _pickDate(followUp: false),
                            icon: Icons.cake_outlined,
                          ),
                          _caption(tr('النوع (اختياري)', 'Sex (optional)')),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _pill(
                                tr('ذكر', 'Male'),
                                selected: _sex == 'male',
                                onTap: () => setState(() => _sex = 'male'),
                              ),
                              _pill(
                                tr('أنثى', 'Female'),
                                selected: _sex == 'female',
                                onTap: () => setState(() => _sex = 'female'),
                              ),
                              _pill(
                                tr('غير محدد', 'Not recorded'),
                                selected: _sex == 'unknown',
                                onTap: () => setState(() => _sex = 'unknown'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ],
                  ),
                if (widget.type != SpecialtyClinicType.plasticSurgery)
                  _section(
                    Icons.chat_bubble_outline_rounded,
                    tr('سبب الزيارة', 'Visit concern'),
                    [
                      if (widget.type == SpecialtyClinicType.vascularSurgery)
                        _visitTypeSelector(),
                      _complaintField(),
                      ComplaintDetailsFields(
                        controller: _complaintDetails,
                        isArabic: _ar,
                        color: _accent,
                      ),
                    ],
                  ),
                _section(
                  Icons.monitor_heart_outlined,
                  tr(
                    'القياسات والعلامات الحيوية',
                    'Measurements & vital signs',
                  ),
                  _measurementFields(),
                  key: widget.type == SpecialtyClinicType.plasticSurgery
                      ? const Key('plastic-measurements-section')
                      : null,
                ),
                if (widget.type == SpecialtyClinicType.plasticSurgery)
                  _section(
                    Icons.chat_bubble_outline_rounded,
                    tr('سبب الزيارة', 'Visit concern'),
                    [
                      _field(
                        _complaint,
                        tr('الشكوى أو الهدف الرئيسي', 'Main concern or goal'),
                        Icons.notes_rounded,
                        lines: 2,
                        fieldKey: const Key('plastic-complaint'),
                        onChanged: (_) => setState(() {}),
                      ),
                      ComplaintDetailsFields(
                        controller: _complaintDetails,
                        isArabic: _ar,
                        color: _accent,
                      ),
                      _complaintAnalysisCard(),
                    ],
                    key: const Key('plastic-concern-section'),
                  ),
                _section(_icon, _historySectionTitle, _historyFields()),
                if (widget.type == SpecialtyClinicType.dermatology)
                  _section(
                    Icons.biotech_outlined,
                    tr('الفحص الجلدي', 'Dermatology exam'),
                    _dermatologyExamFields(),
                    key: const Key('dermatology-exam-section'),
                  ),
                if (widget.type == SpecialtyClinicType.plasticSurgery)
                  _section(
                    Icons.photo_library_outlined,
                    tr('معرض الصور قبل وبعد', 'Before & after photos'),
                    [
                      Text(
                        tr(
                          'بعد الضغط على حفظ ملف المريض ستفتح صفحة الملف مباشرة وفيها معرض الصور لإضافة صور قبل وبعد.',
                          'After saving, the patient file opens with the photo gallery so you can add before and after photos.',
                        ),
                        style: const TextStyle(height: 1.5),
                      ),
                    ],
                  ),
                _section(
                  Icons.fact_check_outlined,
                  tr('تقييم الطبيب والخطة', 'Clinician assessment & plan'),
                  [
                    if (widget.type == SpecialtyClinicType.vascularSurgery)
                      _vascularPicker(
                        fieldKey: const Key('vascular-clinical-assessment'),
                        label: tr('التقييم السريري', 'Clinical assessment'),
                        icon: Icons.assignment_outlined,
                        field: _vascularAssessmentField,
                        base: _vascularAssessmentOptions,
                        target: _assessment,
                      )
                    else
                      _field(
                        _assessment,
                        tr('التقييم السريري', 'Clinical assessment'),
                        Icons.assignment_outlined,
                        lines: 3,
                      ),
                    if (widget.type == SpecialtyClinicType.vascularSurgery)
                      _vascularPlanEditor()
                    else
                      _field(
                        _plan,
                        _planLabel,
                        Icons.checklist_rounded,
                        lines: 3,
                      ),
                    _dateTile(
                      label: tr(
                        'موعد المتابعة (اختياري)',
                        'Follow-up date (optional)',
                      ),
                      value: _followUpDate,
                      onTap: () => _pickDate(followUp: true),
                      icon: Icons.event_available_outlined,
                    ),
                    _tipCard(),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  String get _historySectionTitle => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => tr(
      'تاريخ الوزن والأمراض المصاحبة',
      'Weight history & comorbidities',
    ),
    SpecialtyClinicType.internalMedicine => tr(
      'التاريخ المرضي والأدوية',
      'Medical history & medications',
    ),
    SpecialtyClinicType.nutrition => tr(
      'التاريخ الغذائي ونمط الحياة',
      'Diet history & lifestyle',
    ),
    SpecialtyClinicType.plasticSurgery => tr(
      'التاريخ الصحي والجراحي',
      'Medical & surgical history',
    ),
    SpecialtyClinicType.cardiovascular => tr(
      'التاريخ القلبي والأمراض المصاحبة',
      'Cardiovascular history & comorbidities',
    ),
    SpecialtyClinicType.vascularSurgery => tr(
      'التاريخ الوعائي والأمراض والجراحات السابقة',
      'Vascular, medical, and previous surgical history',
    ),
    SpecialtyClinicType.dermatology => tr(
      'التاريخ الجلدي والحالات المصاحبة',
      'Dermatologic history & related conditions',
    ),
    SpecialtyClinicType.neurosurgery => tr(
      'التاريخ العصبي والحالات المصاحبة',
      'Neurological history & related conditions',
    ),
  };

  String get _planLabel => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => tr(
      'الخطة / الإحالات المطلوبة',
      'Plan / referrals',
    ),
    SpecialtyClinicType.internalMedicine => tr('الخطة العلاجية', 'Care plan'),
    SpecialtyClinicType.nutrition => tr(
      'الخطة الغذائية المتفق عليها',
      'Agreed nutrition plan',
    ),
    SpecialtyClinicType.plasticSurgery => tr(
      'الخطة / الإحالات المطلوبة',
      'Plan / referrals',
    ),
    SpecialtyClinicType.cardiovascular => tr('الخطة العلاجية', 'Care plan'),
    SpecialtyClinicType.vascularSurgery => tr(
      'الخطة الوعائية والمتابعة',
      'Vascular care plan & follow-up',
    ),
    SpecialtyClinicType.dermatology => tr('الخطة العلاجية', 'Care plan'),
    SpecialtyClinicType.neurosurgery => tr('الخطة العلاجية', 'Care plan'),
  };

  Widget _hero() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [_accentDark, _accent],
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: _accent.withValues(alpha: 0.22),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(_icon, color: Colors.white, size: 31),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _subtitle,
                style: const TextStyle(
                  color: Color(0xFFEAF2FF),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  List<Widget> _measurementFields() => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => [
      _weightHeightFields(),
      _bmiCard(),
      _field(
        _waist,
        tr('محيط الخصر (سم)', 'Waist (cm)'),
        Icons.straighten_rounded,
        decimal: true,
      ),
      _bloodPressurePair(),
    ],
    SpecialtyClinicType.plasticSurgery => [
      _weightHeightFields(plastic: true),
      _bmiCard(),
      _pair(
        _field(
          _waist,
          tr('محيط الخصر (سم)', 'Waist circumference (cm)'),
          Icons.straighten_rounded,
          decimal: true,
          fieldKey: const Key('plastic-waist'),
        ),
        _field(
          _hipCircumference,
          tr('محيط الحوض (سم)', 'Hip circumference (cm)'),
          Icons.straighten_rounded,
          decimal: true,
          fieldKey: const Key('plastic-hip-circumference'),
        ),
      ),
      _bloodPressurePair(),
      _field(
        _pulse,
        tr('النبض (نبضة/دقيقة)', 'Pulse (bpm)'),
        Icons.monitor_heart_outlined,
        decimal: true,
        fieldKey: const Key('plastic-pulse'),
      ),
      _pair(
        _field(
          _temperature,
          tr('الحرارة (°م)', 'Temperature (°C)'),
          Icons.thermostat_outlined,
          decimal: true,
          fieldKey: const Key('plastic-temperature'),
        ),
        _field(
          _oxygenSaturation,
          tr('تشبع الأكسجين (%)', 'Oxygen saturation (%)'),
          Icons.air_rounded,
          decimal: true,
          fieldKey: const Key('plastic-oxygen-saturation'),
        ),
      ),
    ],
    SpecialtyClinicType.internalMedicine ||
    SpecialtyClinicType.cardiovascular ||
    SpecialtyClinicType.neurosurgery => [
      _bloodPressurePair(),
      _field(
        _pulse,
        tr('النبض (نبضة/دقيقة)', 'Pulse (bpm)'),
        Icons.monitor_heart_outlined,
        decimal: true,
      ),
      _pair(
        _field(
          _temperature,
          tr('الحرارة (°م)', 'Temperature (°C)'),
          Icons.thermostat_outlined,
          decimal: true,
        ),
        _field(
          _oxygenSaturation,
          tr('تشبع الأكسجين (%)', 'Oxygen saturation (%)'),
          Icons.air_rounded,
          decimal: true,
        ),
      ),
      _pair(
        _field(
          _bloodGlucose,
          tr('سكر الدم (اختياري)', 'Blood glucose (optional)'),
          Icons.bloodtype_outlined,
          decimal: true,
        ),
        _field(
          _weight,
          tr('الوزن (كجم)', 'Weight (kg)'),
          Icons.monitor_weight_outlined,
          decimal: true,
        ),
      ),
    ],
    SpecialtyClinicType.vascularSurgery => [
      _vascularMeasurementPair(
        _splitBloodPressureField(),
        _field(
          _pulse,
          tr('النبض (نبضة/دقيقة)', 'Pulse (bpm)'),
          Icons.monitor_heart_outlined,
          decimal: true,
          fieldKey: const Key('vascular-pulse'),
        ),
      ),
      _vascularMeasurementPair(
        _field(
          _temperature,
          tr('الحرارة (°م)', 'Temperature (°C)'),
          Icons.thermostat_outlined,
          decimal: true,
          fieldKey: const Key('vascular-temperature'),
        ),
        _field(
          _oxygenSaturation,
          tr('تشبع الأكسجين (%)', 'Oxygen saturation (%)'),
          Icons.air_rounded,
          decimal: true,
          fieldKey: const Key('vascular-oxygen-saturation'),
        ),
      ),
      _vascularMeasurementPair(
        _field(
          _bloodGlucose,
          tr('سكر الدم (اختياري)', 'Blood glucose (optional)'),
          Icons.bloodtype_outlined,
          decimal: true,
          fieldKey: const Key('vascular-blood-glucose'),
        ),
        _field(
          _weight,
          tr('الوزن (كجم)', 'Weight (kg)'),
          Icons.monitor_weight_outlined,
          decimal: true,
          fieldKey: const Key('vascular-weight'),
        ),
      ),
      _vascularMeasurementPair(
        _field(
          _height,
          tr('الطول (سم)', 'Height (cm)'),
          Icons.height_rounded,
          decimal: true,
          fieldKey: const Key('vascular-height'),
        ),
        _bmiCard(),
      ),
    ],
    SpecialtyClinicType.nutrition || SpecialtyClinicType.dermatology => [
      _weightHeightFields(),
      _bmiCard(),
      _field(
        _waist,
        tr('محيط الخصر (سم)', 'Waist (cm)'),
        Icons.straighten_rounded,
        decimal: true,
      ),
      if (widget.type == SpecialtyClinicType.dermatology)
        _splitBloodPressureField(),
    ],
  };

  Widget _bmiCard() {
    final bmi = SpecialtyClinicPatient.calculateBmi(
      weight: _weight.text,
      height: _height.text,
    );
    return Container(
      key: const Key('plastic-bmi-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _accent.withValues(alpha: 0.22)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final label = Text(
            tr('مؤشر كتلة الجسم (BMI)', 'Body mass index (BMI)'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          );
          final value = Text(
            bmi == null
                ? tr('أدخل الوزن والطول', 'Enter weight and height')
                : bmi.toStringAsFixed(1),
            key: const Key('plastic-bmi-value'),
            style: TextStyle(
              color: _accentDark,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          );
          if (constraints.maxWidth < 320) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.calculate_outlined, color: _accent),
                    const SizedBox(width: 10),
                    Expanded(child: label),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 34),
                  child: value,
                ),
              ],
            );
          }
          return Row(
            children: [
              Icon(Icons.calculate_outlined, color: _accent),
              const SizedBox(width: 10),
              Expanded(child: label),
              value,
            ],
          );
        },
      ),
    );
  }

  List<Widget> _historyFields() => [
    _caption(switch (widget.type) {
      SpecialtyClinicType.bariatricSurgery => tr(
        'الأمراض أو العوامل المصاحبة',
        'Comorbidities / relevant factors',
      ),
      SpecialtyClinicType.plasticSurgery => tr(
        'مشكلات أو حالات سابقة مرتبطة بالتدخل',
        'Previous or current concerns relevant to treatment',
      ),
      SpecialtyClinicType.internalMedicine => tr(
        'أمراض مزمنة معروفة',
        'Known chronic conditions',
      ),
      SpecialtyClinicType.cardiovascular => tr(
        'أمراض القلب والأوعية وعوامل الخطورة',
        'Cardiovascular conditions and risk factors',
      ),
      SpecialtyClinicType.vascularSurgery => tr(
        'الأمراض الوعائية وعوامل الخطورة',
        'Vascular conditions and risk factors',
      ),
      SpecialtyClinicType.neurosurgery => tr(
        'الحالات العصبية المصاحبة',
        'Relevant neurological conditions',
      ),
      SpecialtyClinicType.nutrition => tr(
        'حالات تؤثر على الخطة الغذائية',
        'Conditions relevant to nutrition care',
      ),
      SpecialtyClinicType.dermatology => tr(
        'الحالات الجلدية المصاحبة',
        'Relevant dermatologic conditions',
      ),
    }),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var index = 0; index < _conditionOptions.length; index++)
          _pill(
            tr(_conditionOptions[index].$1, _conditionOptions[index].$2),
            selected: _selectedConditions.contains(index),
            onTap: () => setState(
              () => _selectedConditions.contains(index)
                  ? _selectedConditions.remove(index)
                  : _selectedConditions.add(index),
            ),
          ),
      ],
    ),
    if (widget.type == SpecialtyClinicType.plasticSurgery) ...[
      _caption(
        tr(
          'حالات صحية مهمة قبل التدخل (حدد ما ذكره المريض)',
          'Important preoperative history (select patient-reported items)',
        ),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (
            var index = 0;
            index < _plasticMedicalHistoryFlags.length;
            index++
          )
            _pill(
              tr(
                _plasticMedicalHistoryFlags[index].$1,
                _plasticMedicalHistoryFlags[index].$2,
              ),
              selected: _selectedMedicalHistoryFlags.contains(index),
              onTap: () => setState(
                () => _selectedMedicalHistoryFlags.contains(index)
                    ? _selectedMedicalHistoryFlags.remove(index)
                    : _selectedMedicalHistoryFlags.add(index),
              ),
            ),
        ],
      ),
      _caption(tr('حالة التدخين', 'Smoking status')),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (value, ar, en) in const [
            ('never', 'لا يدخن', 'Never'),
            ('current', 'مدخن حاليًا', 'Current'),
            ('former', 'مدخن سابقًا', 'Former'),
            ('unknown', 'غير معروف', 'Unknown'),
          ])
            _pill(
              tr(ar, en),
              selected: _smokingStatus == value,
              onTap: () => setState(() => _smokingStatus = value),
            ),
        ],
      ),
      _pair(
        _field(
          _previousSurgeries,
          tr('العمليات السابقة وتواريخها', 'Previous surgeries and dates'),
          Icons.history_rounded,
          lines: 2,
          fieldKey: const Key('plastic-previous-surgeries'),
        ),
        _field(
          _anesthesiaHistory,
          tr('تجارب أو مشكلات التخدير السابقة', 'Previous anesthesia history'),
          Icons.vaccines_outlined,
          lines: 2,
          fieldKey: const Key('plastic-anesthesia-history'),
        ),
      ),
      _field(
        _medicalHistory,
        tr(
          'أمراض أو معلومات صحية أخرى',
          'Other medical conditions or health details',
        ),
        Icons.notes_rounded,
        lines: 3,
        fieldKey: const Key('plastic-medical-history-notes'),
      ),
    ],
    if (widget.type == SpecialtyClinicType.bariatricSurgery)
      _field(
        _previousWeightTreatments,
        tr('محاولات إنقاص الوزن السابقة', 'Previous weight-loss attempts'),
        Icons.history_rounded,
        lines: 2,
        fieldKey: const Key('bariatric-previous-treatments'),
      ),
    if (widget.type == SpecialtyClinicType.nutrition) ...[
      _field(
        _dietHistory,
        tr('نمط الوجبات المعتاد', 'Usual meal pattern'),
        Icons.restaurant_outlined,
        lines: 3,
        fieldKey: const Key('nutrition-diet-history'),
      ),
      _field(
        _goal,
        tr('هدف المريض الغذائي', 'Patient nutrition goal'),
        Icons.flag_outlined,
        lines: 2,
      ),
      _field(
        _activity,
        tr('النشاط البدني', 'Physical activity'),
        Icons.directions_run_rounded,
      ),
    ],
    if (widget.type == SpecialtyClinicType.dermatology)
      _dermatologyPicker(
        fieldKey: const Key('dermatology-past-history'),
        label: tr('التاريخ المرضي السابق', 'Past history'),
        icon: Icons.history_rounded,
        field: _dermatologyPastHistoryField,
        base: dermatologyPastHistoryOptions,
        target: _pastHistory,
      ),
    if (widget.type == SpecialtyClinicType.vascularSurgery)
      _vascularPicker(
        fieldKey: const Key('vascular-medical-history'),
        label: tr(
          'تفاصيل التاريخ الوعائي والمرضى',
          'Vascular and medical history',
        ),
        icon: Icons.history_edu_outlined,
        field: _vascularHistoryField,
        base: _vascularHistoryOptions,
        target: _medicalHistory,
      ),
    if (widget.type == SpecialtyClinicType.internalMedicine ||
        widget.type == SpecialtyClinicType.cardiovascular ||
        widget.type == SpecialtyClinicType.dermatology ||
        widget.type == SpecialtyClinicType.neurosurgery)
      _field(
        _medicalHistory,
        tr('تفاصيل التاريخ المرضي', 'Medical history details'),
        Icons.history_edu_outlined,
        lines: 2,
      ),
    if (widget.type == SpecialtyClinicType.vascularSurgery)
      _buildVascularMedicationField()
    else
      _pair(
        widget.type == SpecialtyClinicType.dermatology
            ? _dermatologyPicker(
                fieldKey: const Key('dermatology-allergies'),
                label: tr('الحساسية المعروفة', 'Known allergies'),
                icon: Icons.warning_amber_rounded,
                field: _dermatologyAllergyField,
                base: dermatologyAllergyOptions,
                target: _allergies,
              )
            : _field(
                _allergies,
                widget.type == SpecialtyClinicType.nutrition
                    ? tr('الحساسية الغذائية', 'Food allergies')
                    : tr('الحساسية المعروفة', 'Known allergies'),
                Icons.warning_amber_rounded,
                lines: 2,
              ),
        _field(
          _medications,
          tr('الأدوية الحالية', 'Current medications'),
          Icons.medication_outlined,
          lines: 2,
        ),
      ),
  ];

  Widget _pair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) {
      final singleColumnWidth =
          widget.type == SpecialtyClinicType.plasticSurgery ? 280 : 520;
      if (constraints.maxWidth < singleColumnWidth) {
        return Column(children: [first, const SizedBox(height: 10), second]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 10),
          Expanded(child: second),
        ],
      );
    },
  );

  Widget _vascularMeasurementPair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 330) {
        return Column(children: [first, const SizedBox(height: 10), second]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 10),
          Expanded(child: second),
        ],
      );
    },
  );

  Widget _section(
    IconData icon,
    String title,
    List<Widget> children, {
    Key? key,
  }) {
    final spaced = <Widget>[];
    for (final child in children) {
      if (spaced.isNotEmpty) spaced.add(const SizedBox(height: 12));
      spaced.add(child);
    }
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 15),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: widget.type == SpecialtyClinicType.vascularSurgery
              ? _accent.withValues(alpha: 0.20)
              : const Color(0xFFE3E9F0),
        ),
        boxShadow: widget.type == SpecialtyClinicType.vascularSurgery
            ? [
                BoxShadow(
                  color: _accent.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
            decoration: BoxDecoration(
              color: _accent.withValues(
                alpha: widget.type == SpecialtyClinicType.vascularSurgery
                    ? 0.09
                    : 0.04,
              ),
              border: Border(
                bottom: BorderSide(color: _accent.withValues(alpha: 0.12)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _accent.withValues(alpha: 0.18)),
                  ),
                  child: Icon(icon, color: _accent, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF26384A),
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (widget.type == SpecialtyClinicType.vascularSurgery)
                  Icon(
                    Icons.medical_services_outlined,
                    color: _accent.withValues(alpha: 0.55),
                    size: 19,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: spaced,
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    int lines = 1,
    bool decimal = false,
    bool digitsOnly = false,
    bool required = false,
    Key? fieldKey,
    ValueChanged<String>? onChanged,
    List<TextInputFormatter>? inputFormatters,
    String? hintText,
  }) => TextFormField(
    key: fieldKey,
    controller: controller,
    keyboardType: decimal
        ? const TextInputType.numberWithOptions(decimal: true)
        : keyboard,
    minLines: lines,
    maxLines: lines,
    onChanged: onChanged,
    inputFormatters:
        inputFormatters ??
        (decimal
            ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
            : digitsOnly
            ? [FilteringTextInputFormatter.digitsOnly]
            : null),
    decoration: InputDecoration(
      labelText: required ? '$label *' : label,
      hintText: hintText,
      prefixIcon: Icon(icon, size: 19, color: _accent),
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _accent, width: 1.5),
      ),
    ),
    validator: required
        ? (value) => value == null || value.trim().isEmpty
              ? tr('هذا الحقل مطلوب', 'This field is required')
              : null
        : null,
  );

  Widget _dateTile({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
    required IconData icon,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19, color: _accent),
        filled: true,
        fillColor: const Color(0xFFF7F9FC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE1E7EE)),
        ),
      ),
      child: Text(
        value == null
            ? tr('اضغط لاختيار التاريخ', 'Tap to select a date')
            : _date(value),
        style: TextStyle(
          color: value == null
              ? const Color(0xFF8290A0)
              : const Color(0xFF26384A),
        ),
      ),
    ),
  );

  Widget _caption(String text) => Text(
    text,
    style: const TextStyle(
      color: Color(0xFF718096),
      fontSize: 12,
      fontWeight: FontWeight.w700,
    ),
  );

  Widget _pill(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? _accent : const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selected ? _accent : const Color(0xFFE1E7EE)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected) ...[
            const Icon(Icons.check_rounded, color: Colors.white, size: 15),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFF4A5D70),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _complaintAnalysisCard() {
    final complaint = _complaint.text.trim();
    final analysis = analyzeClinicComplaint(
      complaint: complaint,
      duration: _complaintDetails.durationSummary(isArabic: _ar),
    );
    final signalLabels = [
      for (final signal in analysis.signals)
        switch (signal) {
          ComplaintSignal.pain => tr('ألم', 'Pain'),
          ComplaintSignal.swelling => tr('تورم', 'Swelling'),
          ComplaintSignal.bleeding => tr('نزيف', 'Bleeding'),
          ComplaintSignal.redness => tr('احمرار', 'Redness'),
          ComplaintSignal.itching => tr('حكة', 'Itching'),
          ComplaintSignal.numbness => tr('تنميل', 'Numbness'),
          ComplaintSignal.discharge => tr('إفرازات', 'Discharge'),
          ComplaintSignal.woundOrScarChange => tr(
            'جرح أو تغير بالندبة',
            'Wound or scar change',
          ),
        },
    ];
    final missingLabels = [
      for (final detail in analysis.missingDetails)
        switch (detail) {
          ComplaintDetail.location => tr('المكان', 'Location'),
          ComplaintDetail.onset => tr(
            'وقت البداية والمدة',
            'Onset and duration',
          ),
          ComplaintDetail.severity => tr('الشدة', 'Severity'),
          ComplaintDetail.progression => tr('التطور مع الوقت', 'Progression'),
        },
    ];
    return Container(
      key: const Key('plastic-complaint-analysis'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_outlined, color: _accent, size: 19),
              const SizedBox(width: 8),
              Text(
                tr('تحليل منظم للشكوى', 'Smart complaint review'),
                style: const TextStyle(
                  color: Color(0xFF3B3440),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (complaint.isEmpty)
            Text(
              tr(
                'أدخل وصف الشكوى لاقتراح عناصر توثيق قد تكون ناقصة.',
                'Enter the complaint to highlight documentation details that may be missing.',
              ),
              style: const TextStyle(color: Color(0xFF667085), fontSize: 12),
            )
          else ...[
            Text(
              signalLabels.isEmpty
                  ? tr(
                      'لم تُلتقط كلمات أعراض محددة؛ راجع وصف المريض.',
                      'No symptom keywords were recognized; review the patient’s wording.',
                    )
                  : '${tr('إشارات مذكورة', 'Terms found')}: ${signalLabels.join('، ')}',
              style: const TextStyle(
                color: Color(0xFF4A5D70),
                fontSize: 12,
                height: 1.4,
              ),
            ),
            if (missingLabels.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                '${tr('قد يفيد استكمال', 'Consider documenting')}: ${missingLabels.join('، ')}',
                style: const TextStyle(
                  color: Color(0xFF4A5D70),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ],
          const SizedBox(height: 8),
          Text(
            tr(
              'مساعد للتوثيق فقط، ولا يقدم تشخيصًا أو قرارًا علاجيًا.',
              'Documentation aid only; it does not provide a diagnosis or treatment decision.',
            ),
            style: TextStyle(
              color: _accentDark,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tipCard() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E8),
      border: Border.all(color: const Color(0xFFFFE3AD)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.lightbulb_outline_rounded,
          color: Color(0xFFB77900),
          size: 19,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _documentationTip,
            style: const TextStyle(
              color: Color(0xFF74520D),
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _saveBar() => Container(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
    decoration: const BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Color(0x18000000),
          blurRadius: 14,
          offset: Offset(0, -4),
        ),
      ],
    ),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: _accentDark,
                  side: BorderSide(color: _accent.withValues(alpha: 0.35)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(tr('إلغاء', 'Cancel')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(
                  widget.newVisit
                      ? tr('حفظ الزيارة', 'Save visit')
                      : widget.patient != null
                      ? tr('حفظ التعديلات', 'Save changes')
                      : tr('حفظ ملف المريض', 'Save patient file'),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

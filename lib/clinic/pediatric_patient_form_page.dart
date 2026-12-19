import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hospmaster/shared/clinical_form_fields.dart';
import 'package:hospmaster/surgery/custom_field_options.dart';

import 'pediatric_vaccinations.dart';
import 'pediatric_vaccination_tabs.dart';
import 'pediatric_formula_catalog.dart';

const _sky = Color(0xFF1E88E5);
const _skyDark = Color(0xFF0F5FA8);
const _sun = Color(0xFFFFB020);
const _ink = Color(0xFF172B4D);
const _muted = Color(0xFF718096);
const _tint = Color(0xFFF0F7FE);
const _line = Color(0xFFCFE3F6);

enum PediatricVaccinationStatus { unknown, upToDate, needsReview }

class PediatricVisitRecord {
  const PediatricVisitRecord({
    required this.date,
    this.reason = '',
    this.complaint = '',
    this.diagnosis = '',
    this.weight = '',
    this.height = '',
    this.headCircumference = '',
    this.temperature = '',
    this.visitType = '',
  });

  final DateTime date;
  final String reason;
  final String complaint;
  final String diagnosis;
  final String weight;
  final String height;
  final String headCircumference;
  final String temperature;
  final String visitType;

  factory PediatricVisitRecord.fromJson(Map<String, dynamic> json) =>
      PediatricVisitRecord(
        date:
            DateTime.tryParse(json['date']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        reason: json['reason']?.toString() ?? '',
        complaint: json['complaint']?.toString() ?? '',
        diagnosis: json['diagnosis']?.toString() ?? '',
        weight: json['weight']?.toString() ?? '',
        height: json['height']?.toString() ?? '',
        headCircumference: json['head_circumference']?.toString() ?? '',
        temperature: json['temperature']?.toString() ?? '',
        visitType: json['visit_type']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'reason': reason,
    'complaint': complaint,
    'diagnosis': diagnosis,
    'weight': weight,
    'height': height,
    'head_circumference': headCircumference,
    'temperature': temperature,
    'visit_type': visitType,
  };
}

class PediatricMeasurementRecord {
  const PediatricMeasurementRecord({
    required this.date,
    this.weight = '',
    this.height = '',
    this.headCircumference = '',
    this.temperature = '',
  });

  final DateTime date;
  final String weight;
  final String height;
  final String headCircumference;
  final String temperature;

  factory PediatricMeasurementRecord.fromJson(Map<String, dynamic> json) =>
      PediatricMeasurementRecord(
        date:
            DateTime.tryParse(json['date']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        weight: json['weight']?.toString() ?? '',
        height: json['height']?.toString() ?? '',
        headCircumference: json['head_circumference']?.toString() ?? '',
        temperature: json['temperature']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'weight': weight,
    'height': height,
    'head_circumference': headCircumference,
    'temperature': temperature,
  };
}

class PediatricPatient {
  const PediatricPatient({
    required this.name,
    this.id,
    this.createdAt,
    this.isBoy = true,
    this.birthDate,
    this.phone = '',
    this.whatsapp = '',
    this.address = '',
    this.visitType = '',
    this.reasons = const [],
    this.complaint = '',
    this.diagnosis = '',
    this.weight = '',
    this.height = '',
    this.headCircumference = '',
    this.temperature = '',
    this.birthType = '',
    this.preterm = false,
    this.birthWeight = '',
    this.feeding = '',
    this.formulaFeeding = '',
    this.vaccinationStatus = PediatricVaccinationStatus.unknown,
    this.completedVaccinationIds = const [],
    this.additionalVaccinations = const [],
    this.visits = const [],
    this.measurements = const [],
    this.history = const [],
    this.medicalHistoryDetails = '',
    this.familyHistory = '',
    this.geneticHistory = '',
    this.surgicalHistory = '',
    this.allergies = '',
    this.currentMedications = '',
    this.developmentNotes = '',
    this.notes = '',
    this.followUpDate,
  });

  final String? id;
  final DateTime? createdAt;
  final String name;
  final bool isBoy;
  final DateTime? birthDate;
  final String phone;
  final String whatsapp;
  final String address;
  final String visitType;
  final List<String> reasons;
  final String complaint;
  final String diagnosis;
  final String weight;
  final String height;
  final String headCircumference;
  final String temperature;
  final String birthType;
  final bool preterm;
  final String birthWeight;
  final String feeding;
  final String formulaFeeding;
  final PediatricVaccinationStatus vaccinationStatus;
  final List<String> completedVaccinationIds;
  final List<PediatricAdditionalVaccination> additionalVaccinations;
  final List<PediatricVisitRecord> visits;
  final List<PediatricMeasurementRecord> measurements;
  final List<String> history;
  final String medicalHistoryDetails;
  final String familyHistory;
  final String geneticHistory;
  final String surgicalHistory;
  final String allergies;
  final String currentMedications;
  final String developmentNotes;
  final String notes;
  final DateTime? followUpDate;

  factory PediatricPatient.fromJson(Map<String, dynamic> row) {
    final details = row['details'] is Map
        ? Map<String, dynamic>.from(row['details'] as Map)
        : row;
    return PediatricPatient(
      id: row['id']?.toString(),
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
      name: row['patient_name'] as String? ?? details['name'] as String? ?? '',
      isBoy: details['is_boy'] as bool? ?? true,
      birthDate: DateTime.tryParse(details['birth_date']?.toString() ?? ''),
      phone: details['phone'] as String? ?? '',
      whatsapp: details['whatsapp'] as String? ?? '',
      address: details['address'] as String? ?? '',
      visitType: details['visit_type'] as String? ?? '',
      reasons: (details['reasons'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      complaint: details['complaint'] as String? ?? '',
      diagnosis: details['diagnosis'] as String? ?? '',
      weight: details['weight'] as String? ?? '',
      height: details['height'] as String? ?? '',
      headCircumference: details['head_circumference'] as String? ?? '',
      temperature: details['temperature'] as String? ?? '',
      birthType: details['birth_type'] as String? ?? '',
      preterm: details['preterm'] as bool? ?? false,
      birthWeight: details['birth_weight'] as String? ?? '',
      feeding: details['feeding'] as String? ?? '',
      formulaFeeding: details['formula_feeding'] as String? ?? '',
      vaccinationStatus: PediatricVaccinationStatus.values.firstWhere(
        (status) => status.name == details['vaccination_status'],
        orElse: () => PediatricVaccinationStatus.unknown,
      ),
      completedVaccinationIds:
          (details['completed_vaccination_ids'] as List? ?? const [])
              .whereType<String>()
              .toList(),
      additionalVaccinations:
          (details['additional_vaccinations'] as List? ?? const [])
              .whereType<Map>()
              .map(
                (entry) => PediatricAdditionalVaccination.fromJson(
                  Map<String, dynamic>.from(entry),
                ),
              )
              .toList(),
      visits: (details['visits'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (entry) =>
                PediatricVisitRecord.fromJson(Map<String, dynamic>.from(entry)),
          )
          .toList(),
      measurements: (details['measurements'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (entry) => PediatricMeasurementRecord.fromJson(
              Map<String, dynamic>.from(entry),
            ),
          )
          .toList(),
      history: (details['history'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      medicalHistoryDetails:
          details['medical_history_details'] as String? ?? '',
      familyHistory: details['family_history'] as String? ?? '',
      geneticHistory: details['genetic_history'] as String? ?? '',
      surgicalHistory: details['surgical_history'] as String? ?? '',
      allergies: details['allergies'] as String? ?? '',
      currentMedications: details['current_medications'] as String? ?? '',
      developmentNotes: details['development_notes'] as String? ?? '',
      notes: details['notes'] as String? ?? '',
      followUpDate: DateTime.tryParse(
        details['follow_up_date']?.toString() ?? '',
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'is_boy': isBoy,
    'birth_date': birthDate?.toIso8601String(),
    'phone': phone,
    'whatsapp': whatsapp,
    'address': address,
    'visit_type': visitType,
    'reasons': reasons,
    'complaint': complaint,
    'diagnosis': diagnosis,
    'weight': weight,
    'height': height,
    'head_circumference': headCircumference,
    'temperature': temperature,
    'birth_type': birthType,
    'preterm': preterm,
    'birth_weight': birthWeight,
    'feeding': feeding,
    'formula_feeding': formulaFeeding,
    'vaccination_status': vaccinationStatus.name,
    'completed_vaccination_ids': completedVaccinationIds,
    'additional_vaccinations': additionalVaccinations
        .map((entry) => entry.toJson())
        .toList(),
    'visits': visits.map((entry) => entry.toJson()).toList(),
    'measurements': measurements.map((entry) => entry.toJson()).toList(),
    'history': history,
    'medical_history_details': medicalHistoryDetails,
    'family_history': familyHistory,
    'genetic_history': geneticHistory,
    'surgical_history': surgicalHistory,
    'allergies': allergies,
    'current_medications': currentMedications,
    'development_notes': developmentNotes,
    'notes': notes,
    'follow_up_date': followUpDate?.toIso8601String(),
  };

  /// Age as (years, months, days) calendar difference from [birthDate].
  (int, int, int)? age([DateTime? now]) {
    final b = birthDate;
    if (b == null) return null;
    final today = now ?? DateTime.now();
    var years = today.year - b.year;
    var months = today.month - b.month;
    var days = today.day - b.day;
    if (days < 0) {
      months--;
      days += DateTime(today.year, today.month, 0).day;
    }
    if (months < 0) {
      years--;
      months += 12;
    }
    if (years < 0) return null;
    return (years, months, days);
  }
}

/// Full-screen intake form for a new pediatric patient.
/// Pops with a [PediatricPatient] when saved.
class PediatricPatientFormPage extends StatefulWidget {
  const PediatricPatientFormPage({
    super.key,
    this.isArabic = true,
    this.patient,
    this.newVisit = false,
  });

  final bool isArabic;
  final PediatricPatient? patient;
  final bool newVisit;

  @override
  State<PediatricPatientFormPage> createState() =>
      _PediatricPatientFormPageState();
}

class _PediatricPatientFormPageState extends State<PediatricPatientFormPage> {
  static const _reasons = <(String, String)>[
    ('حرارة', 'Fever'),
    ('كحة', 'Cough'),
    ('قيء', 'Vomiting'),
    ('إسهال', 'Diarrhea'),
    ('طفح جلدي', 'Rash'),
    ('تطعيم', 'Vaccination'),
    ('متابعة نمو', 'Growth check'),
    ('أخرى', 'Other'),
  ];

  static const _history = <(String, String)>[
    ('حساسية صدر', 'Asthma'),
    ('حساسية طعام', 'Food allergy'),
    ('أنيميا', 'Anemia'),
    ('تشنجات', 'Seizures'),
    ('عيوب قلب', 'Heart defect'),
    ('سكر', 'Diabetes'),
    ('دخول مستشفى سابق', 'Previous admission'),
  ];

  static const _feeding = <(IconData, String, String)>[
    (Icons.favorite_rounded, 'طبيعية', 'Breast'),
    (Icons.local_drink_outlined, 'صناعية', 'Formula'),
    (Icons.blender_outlined, 'مختلطة', 'Mixed'),
    (Icons.rice_bowl_outlined, 'أكل عادي', 'Solid food'),
  ];
  static const _optionService = 'pediatrics_clinic';
  static const _complaintOptions = 'pediatric_complaints';
  static const _diagnosisOptions = 'pediatric_diagnoses';
  static const _formulaOptions = 'pediatric_formula_feedings';
  static const _medicalHistoryOptions = 'pediatric_medical_history';
  static const _familyHistoryOptions = 'pediatric_family_history';
  static const _geneticHistoryOptions = 'pediatric_genetic_history';
  static const _surgicalHistoryOptions = 'pediatric_surgical_history';

  static const _medicalHistoryCommon = <(String, String)>[
    ('الربو', 'Asthma'),
    ('الصرع', 'Epilepsy'),
    ('فقر الدم', 'Anemia'),
    ('السكري', 'Diabetes'),
    ('أمراض القلب', 'Heart disease'),
    ('قصور الكلى', 'Kidney disease'),
    ('أمراض الكبد', 'Liver disease'),
    ('حساسية غذائية', 'Food allergy'),
    ('حساسية دوائية', 'Drug allergy'),
    ('دخول مستشفى سابق', 'Previous hospitalization'),
  ];
  static const _familyHistoryCommon = <(String, String)>[
    ('السكري', 'Diabetes'),
    ('الضغط', 'Hypertension'),
    ('الربو', 'Asthma'),
    ('أمراض القلب', 'Heart disease'),
    ('السرطان', 'Cancer'),
    ('أمراض الكلى', 'Kidney disease'),
    ('الصرع', 'Epilepsy'),
    ('حالات وراثية', 'Genetic conditions'),
    ('تسمم غذائي متكرر', 'Food intolerance'),
  ];
  static const _geneticHistoryCommon = <(String, String)>[
    ('الثلاسيميا', 'Thalassemia'),
    ('أنيميا الفول', 'G6PD deficiency'),
    ('فقر الدم المنجلي', 'Sickle cell disease'),
    ('التليف الكيسي', 'Cystic fibrosis'),
    ('متلازمة داون', 'Down syndrome'),
    ('أمراض أيضية وراثية', 'Inherited metabolic disease'),
    ('ضمور عضلي', 'Muscular dystrophy'),
    ('اضطراب جلدي وراثي', 'Inherited skin disorder'),
  ];
  static const _surgicalHistoryCommon = <(String, String)>[
    ('استئصال الزائدة', 'Appendectomy'),
    ('فتق إربي', 'Inguinal hernia repair'),
    ('لوزتين', 'Tonsillectomy'),
    ('عملية قلبية', 'Cardiac surgery'),
    ('عملية عظام', 'Orthopedic surgery'),
    ('عملية أعصاب', 'Neurosurgery'),
    ('عملية مخ', 'Brain surgery'),
    ('عملية عيون', 'Eye surgery'),
    ('عملية أسنان تحت تخدير', 'Dental surgery under anesthesia'),
    ('لم يجر أي عملية', 'No previous surgery'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _address = TextEditingController();
  String _visitType = '';
  final _ageYears = TextEditingController();
  final _ageMonths = TextEditingController();
  final _ageDays = TextEditingController();
  bool _ageOpen = false;
  final _complaint = TextEditingController();
  final _complaintDetails = ComplaintDetailsController();
  final _diagnosis = TextEditingController();
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _head = TextEditingController();
  final _temp = TextEditingController();
  final _birthWeight = TextEditingController();
  final _allergies = TextEditingController();
  final _medications = TextEditingController();
  final _development = TextEditingController();
  final _medicalHistoryDetails = TextEditingController();
  final _familyHistory = TextEditingController();
  final _geneticHistory = TextEditingController();
  final _surgicalHistory = TextEditingController();
  final _notes = TextEditingController();
  final _formulaFeeding = TextEditingController();
  final FocusNode _complaintFocus = FocusNode();
  final FocusNode _diagnosisFocus = FocusNode();
  final FocusNode _medicalHistoryFocus = FocusNode();
  final FocusNode _familyHistoryFocus = FocusNode();
  final FocusNode _geneticHistoryFocus = FocusNode();
  final FocusNode _surgicalHistoryFocus = FocusNode();

  bool? _isBoy;
  DateTime? _birthDate;
  DateTime? _followUpDate;
  final Set<int> _selectedReasons = {};
  final Set<int> _selectedHistory = {};
  bool _cSection = false;
  bool _preterm = false;
  int? _feedingIndex;
  PediatricVaccinationStatus _vaccinationStatus =
      PediatricVaccinationStatus.unknown;
  Set<String> _completedVaccinationIds = {};
  final List<PediatricAdditionalVaccination> _additionalVaccinations = [];
  bool _syncingAge = false;
  bool _sameWhatsappAsPhone = true;

  bool get _ar => widget.isArabic;
  String tr(String ar, String en) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    CustomFieldOptions.instance.load(_optionService).then((_) {
      if (mounted) setState(() {});
    });
    final patient = widget.patient;
    if (patient != null) {
      _name.text = patient.name;
      _phone.text = patient.phone;
      _whatsapp.text = patient.whatsapp;
      _sameWhatsappAsPhone =
          patient.whatsapp.trim().isEmpty ||
          patient.whatsapp.trim() == patient.phone.trim();
      if (_sameWhatsappAsPhone) _whatsapp.text = patient.phone;
      _address.text = patient.address;
      _visitType = widget.newVisit ? '' : patient.visitType;
      _complaint.text = patient.complaint;
      _diagnosis.text = patient.diagnosis;
      _weight.text = patient.weight;
      _height.text = patient.height;
      _head.text = patient.headCircumference;
      _temp.text = patient.temperature;
      _birthWeight.text = patient.birthWeight;
      _allergies.text = patient.allergies;
      _medications.text = patient.currentMedications;
      _development.text = patient.developmentNotes;
      _medicalHistoryDetails.text = patient.medicalHistoryDetails;
      _familyHistory.text = patient.familyHistory;
      _geneticHistory.text = patient.geneticHistory;
      _surgicalHistory.text = patient.surgicalHistory;
      _notes.text = patient.notes;
      _formulaFeeding.text = detailsFormulaFeeding(patient);
      _isBoy = patient.isBoy;
      _birthDate = patient.birthDate;
      _followUpDate = patient.followUpDate;
      final age = patient.age();
      if (age != null) {
        _ageYears.text = age.$1.toString();
        _ageMonths.text = age.$2.toString();
        _ageDays.text = age.$3.toString();
      }
      _selectedReasons.addAll(
        patient.reasons
            .map((reason) => _reasons.indexWhere((entry) => entry.$2 == reason))
            .where((index) => index >= 0),
      );
      _selectedHistory.addAll(
        patient.history
            .map(
              (history) => _history.indexWhere((entry) => entry.$2 == history),
            )
            .where((index) => index >= 0),
      );
      _cSection = patient.birthType == 'C-section';
      _preterm = patient.preterm;
      final feedingIndex = _feeding.indexWhere(
        (entry) => entry.$3 == patient.feeding,
      );
      if (feedingIndex >= 0) _feedingIndex = feedingIndex;
      _vaccinationStatus = patient.vaccinationStatus;
      _completedVaccinationIds = patient.completedVaccinationIds.toSet();
      _additionalVaccinations.addAll(patient.additionalVaccinations);
      if (widget.newVisit) {
        _selectedReasons.clear();
        _complaint.clear();
        _diagnosis.clear();
        _weight.clear();
        _height.clear();
        _head.clear();
        _temp.clear();
      }
    }
    for (final c in [_weight, _height, _head]) {
      c.addListener(() => setState(() {}));
    }
    for (final c in [_complaint, _diagnosis]) {
      c.addListener(() => setState(() {}));
    }
    for (final c in [_ageYears, _ageMonths, _ageDays]) {
      c.addListener(_ageChanged);
    }
  }

  String detailsFormulaFeeding(PediatricPatient patient) =>
      patient.formulaFeeding;

  void _phoneChanged(String value) {
    if (_sameWhatsappAsPhone) _whatsapp.text = value;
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

  void _ageChanged() {
    if (_syncingAge) return;
    final y = int.tryParse(_ageYears.text) ?? 0;
    final m = int.tryParse(_ageMonths.text) ?? 0;
    final d = int.tryParse(_ageDays.text) ?? 0;
    setState(() {
      if (y == 0 && m == 0 && d == 0) {
        _birthDate = null;
        return;
      }
      final now = DateTime.now();
      final first = DateTime(now.year, now.month - y * 12 - m, 1);
      final lastDay = DateTime(first.year, first.month + 1, 0).day;
      _birthDate = DateTime(
        first.year,
        first.month,
        now.day > lastDay ? lastDay : now.day,
      ).subtract(Duration(days: d));
    });
  }

  String get _ageSummary {
    final y = int.tryParse(_ageYears.text) ?? 0;
    final m = int.tryParse(_ageMonths.text) ?? 0;
    final d = int.tryParse(_ageDays.text) ?? 0;
    if (y == 0 && m == 0 && d == 0) {
      return tr('اضغط لإدخال العمر', 'Tap to enter age');
    }
    return '$y Years  $m Months  $d Days';
  }

  double? get _ageMonthsValue {
    final age = PediatricPatient(name: '', birthDate: _birthDate).age();
    if (age == null) return null;
    return age.$1 * 12 + age.$2 + age.$3 / 30.4;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? now,
      firstDate: DateTime(now.year - 18),
      lastDate: now,
    );
    if (selected == null || !mounted) return;
    final age = PediatricPatient(name: '', birthDate: selected).age();
    _syncingAge = true;
    setState(() {
      _birthDate = selected;
      if (age != null) {
        _ageYears.text = age.$1.toString();
        _ageMonths.text = age.$2.toString();
        _ageDays.text = age.$3.toString();
      }
    });
    _syncingAge = false;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _whatsapp,
      _address,
      _ageYears,
      _ageMonths,
      _ageDays,
      _complaint,
      _diagnosis,
      _weight,
      _height,
      _head,
      _temp,
      _birthWeight,
      _allergies,
      _medications,
      _development,
      _medicalHistoryDetails,
      _familyHistory,
      _geneticHistory,
      _surgicalHistory,
      _notes,
      _formulaFeeding,
    ]) {
      c.dispose();
    }
    _complaintDetails.dispose();
    _complaintFocus.dispose();
    _diagnosisFocus.dispose();
    _medicalHistoryFocus.dispose();
    _familyHistoryFocus.dispose();
    _geneticHistoryFocus.dispose();
    _surgicalHistoryFocus.dispose();
    super.dispose();
  }

  PediatricPatient _build() {
    final reasons = [
      for (final i in _selectedReasons.toList()..sort()) _reasons[i].$2,
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final complaint = _complaintDetails.appendTo(
      _complaint.text,
      isArabic: _ar,
    );
    final diagnosis = _diagnosis.text.trim();
    final weight = _weight.text.trim();
    final height = _height.text.trim();
    final head = _head.text.trim();
    final temperature = _temp.text.trim();
    final hasMeasurements =
        weight.isNotEmpty ||
        height.isNotEmpty ||
        head.isNotEmpty ||
        temperature.isNotEmpty;
    final visits = [...?widget.patient?.visits];
    if (reasons.isNotEmpty ||
        _visitType.isNotEmpty ||
        complaint.isNotEmpty ||
        diagnosis.isNotEmpty ||
        hasMeasurements) {
      final alreadyRecorded = visits.any(
        (visit) =>
            visit.date.year == today.year &&
            visit.date.month == today.month &&
            visit.date.day == today.day &&
            visit.complaint == complaint &&
            visit.diagnosis == diagnosis &&
            visit.weight == weight &&
            visit.height == height &&
            visit.headCircumference == head &&
            visit.temperature == temperature,
      );
      if (!alreadyRecorded) {
        visits.add(
          PediatricVisitRecord(
            date: now,
            reason: reasons.join(' · '),
            complaint: complaint,
            diagnosis: diagnosis,
            weight: weight,
            height: height,
            headCircumference: head,
            temperature: temperature,
            visitType: _visitType,
          ),
        );
      }
    }
    final measurements = [...?widget.patient?.measurements];
    if (weight.isNotEmpty ||
        height.isNotEmpty ||
        head.isNotEmpty ||
        temperature.isNotEmpty) {
      final alreadyRecorded = measurements.any(
        (measurement) =>
            measurement.date.year == today.year &&
            measurement.date.month == today.month &&
            measurement.date.day == today.day &&
            measurement.weight == weight &&
            measurement.height == height &&
            measurement.headCircumference == head &&
            measurement.temperature == temperature,
      );
      if (!alreadyRecorded) {
        measurements.add(
          PediatricMeasurementRecord(
            date: now,
            weight: weight,
            height: height,
            headCircumference: head,
            temperature: temperature,
          ),
        );
      }
    }
    return PediatricPatient(
      id: widget.patient?.id,
      createdAt: widget.patient?.createdAt,
      name: _name.text.trim(),
      isBoy: _isBoy ?? true,
      birthDate: _birthDate,
      phone: _phone.text.trim(),
      whatsapp: _whatsapp.text.trim(),
      address: _address.text.trim(),
      visitType: _visitType,
      reasons: reasons,
      complaint: complaint,
      diagnosis: diagnosis,
      weight: weight,
      height: height,
      headCircumference: head,
      temperature: _temp.text.trim(),
      birthType: _cSection ? 'C-section' : 'Normal',
      preterm: _preterm,
      birthWeight: _birthWeight.text.trim(),
      feeding: _feedingIndex == null ? '' : _feeding[_feedingIndex!].$3,
      vaccinationStatus: _vaccinationStatus,
      completedVaccinationIds: _completedVaccinationIds.toList()..sort(),
      additionalVaccinations: _additionalVaccinations,
      visits: visits,
      measurements: measurements,
      history: [
        for (final i in _selectedHistory.toList()..sort()) _history[i].$2,
      ],
      medicalHistoryDetails: _medicalHistoryDetails.text.trim(),
      familyHistory: _familyHistory.text.trim(),
      geneticHistory: _geneticHistory.text.trim(),
      surgicalHistory: _surgicalHistory.text.trim(),
      allergies: _allergies.text.trim(),
      currentMedications: _medications.text.trim(),
      developmentNotes: _development.text.trim(),
      notes: _notes.text.trim(),
      followUpDate: _followUpDate,
      formulaFeeding: _feedingIndex == 1 || _feedingIndex == 2
          ? _formulaFeeding.text.trim()
          : '',
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('أدخل اسم الطفل', "Enter the child's name"))),
      );
      return;
    }
    if (_isBoy == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('اختر جنس الطفل', "Select the child's sex"))),
      );
      return;
    }
    _rememberOption(_complaintOptions, _complaint.text);
    _rememberOption(_diagnosisOptions, _diagnosis.text);
    if (_feedingIndex == 1 || _feedingIndex == 2) {
      _rememberOption(_formulaOptions, _formulaFeeding.text);
    }
    _rememberOption(_medicalHistoryOptions, _medicalHistoryDetails.text);
    _rememberOption(_familyHistoryOptions, _familyHistory.text);
    _rememberOption(_geneticHistoryOptions, _geneticHistory.text);
    _rememberOption(_surgicalHistoryOptions, _surgicalHistory.text);
    Navigator.of(context).pop(_build());
  }

  void _rememberOption(String field, String value) {
    final parts = value
        .split(RegExp(r'[,\n،]'))
        .map((part) => part.trim())
        .where((part) => part.length > 1);
    for (final part in parts) {
      CustomFieldOptions.instance.add(_optionService, field, part);
    }
  }

  Future<void> _pickFollowUpDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _followUpDate ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => _followUpDate = picked);
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _addAdditionalVaccination() async {
    final name = TextEditingController();
    final when = TextEditingController();
    final notes = TextEditingController();
    var taken = false;
    DateTime? reminderDate;
    final result = await showDialog<PediatricAdditionalVaccination>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('تطعيم إضافي', 'Additional vaccine')),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: tr('اسم التطعيم *', 'Vaccine name *'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: when,
                    decoration: InputDecoration(
                      labelText: tr('التاريخ أو العمر', 'Date or age'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate:
                            reminderDate ??
                            DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(
                          const Duration(days: 3650),
                        ),
                      );
                      if (picked != null) {
                        setDialogState(() => reminderDate = picked);
                      }
                    },
                    icon: const Icon(Icons.notification_add_outlined),
                    label: Text(
                      reminderDate == null
                          ? tr('اختيار موعد تذكير', 'Choose reminder date')
                          : '${tr('التذكير', 'Reminder')}: ${_formatDate(reminderDate!)}',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notes,
                    decoration: InputDecoration(
                      labelText: tr('ملاحظات', 'Notes'),
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: taken,
                    onChanged: (value) =>
                        setDialogState(() => taken = value ?? false),
                    title: Text(tr('تم أخذ التطعيم', 'Vaccine completed')),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('إلغاء', 'Cancel')),
            ),
            FilledButton(
              onPressed: () {
                final vaccineName = name.text.trim();
                if (vaccineName.isEmpty) return;
                Navigator.pop(
                  context,
                  PediatricAdditionalVaccination(
                    name: vaccineName,
                    when: when.text.trim(),
                    reminderDate: reminderDate,
                    taken: taken,
                    notes: notes.text.trim(),
                  ),
                );
              },
              child: Text(tr('إضافة', 'Add')),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    when.dispose();
    notes.dispose();
    if (result != null && mounted) {
      setState(() => _additionalVaccinations.add(result));
    }
  }

  Widget _additionalVaccinationRow(int index) {
    final vaccine = _additionalVaccinations[index];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: vaccine.taken ? const Color(0xFFF0FAF3) : Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Checkbox(
            value: vaccine.taken,
            onChanged: (value) => setState(
              () => _additionalVaccinations[index] = vaccine.copyWith(
                taken: value,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vaccine.nameEn.isEmpty
                      ? vaccine.name
                      : '${vaccine.name} · ${vaccine.nameEn}',
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (vaccine.when.isNotEmpty || vaccine.notes.isNotEmpty)
                  Text(
                    [
                      vaccine.when,
                      vaccine.notes,
                    ].where((value) => value.isNotEmpty).join(' · '),
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: tr('حذف', 'Remove'),
            onPressed: () =>
                setState(() => _additionalVaccinations.removeAt(index)),
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
          ),
        ],
      ),
    );
  }

  Widget _possibleAdditionalVaccinesTable() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(2),
          1: FlexColumnWidth(1.25),
          2: FixedColumnWidth(48),
        },
        border: TableBorder.all(color: _line),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: _tint),
            children: [
              _tableCell('التطعيم الإضافي · Additional vaccine', header: true),
              _tableCell('العمر المقترح · Suggested age', header: true),
              _tableCell('إضافة · Add', header: true, center: true),
            ],
          ),
          for (final option in additionalVaccineOptions)
            TableRow(
              children: [
                _tableCell('${option.nameAr}\n${option.nameEn}'),
                _tableCell(option.suggestedAge),
                IconButton(
                  tooltip: tr('إضافة التطعيم', 'Add vaccine'),
                  onPressed:
                      _additionalVaccinations.any(
                        (vaccine) =>
                            vaccine.name == option.nameAr ||
                            vaccine.nameEn == option.nameEn,
                      )
                      ? null
                      : () => setState(
                          () => _additionalVaccinations.add(
                            PediatricAdditionalVaccination(
                              name: option.nameAr,
                              nameEn: option.nameEn,
                              when: option.suggestedAge,
                              dueMonths: option.dueMonths,
                            ),
                          ),
                        ),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  color: _sky,
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _tableCell(String text, {bool header = false, bool center = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
        child: Text(
          text,
          textAlign: center ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            color: header ? _skyDark : _ink,
            fontSize: header ? 10 : 10.5,
            fontWeight: header ? FontWeight.w900 : FontWeight.w600,
            height: 1.3,
          ),
        ),
      );

  Widget _ageField() {
    Widget box(TextEditingController c, String label) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
          ],
          decoration: _decoration(label, Icons.numbers_rounded),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _ageOpen = !_ageOpen),
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: _decoration(tr('العمر', 'Age'), Icons.cake_outlined),
            child: Text(
              _ageSummary,
              style: TextStyle(
                color: _birthDate == null ? _muted : _ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: _pickBirthDate,
            icon: const Icon(Icons.calendar_month_outlined, size: 18),
            label: Text(
              _birthDate == null
                  ? tr('إضافة تاريخ الميلاد', 'Add date of birth')
                  : '${tr('تاريخ الميلاد', 'Date of birth')}: ${_formatDate(_birthDate!)}',
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _ageOpen
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          children: [
                            box(_ageYears, 'Years'),
                            box(_ageMonths, 'Months'),
                            box(_ageDays, 'Days'),
                          ],
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: () => setState(() => _ageOpen = false),
                          icon: const Icon(Icons.check_rounded),
                          label: Text(tr('تم', 'Done')),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _ar ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F9FF),
        appBar: AppBar(
          foregroundColor: Colors.white,
          elevation: 0,
          backgroundColor: _skyDark,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_skyDark, _sky],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
            ),
          ),
          title: Text(
            widget.newVisit
                ? tr('تسجيل زيارة جديدة', 'Record new visit')
                : widget.patient == null
                ? tr('ملف طفل جديد', 'New child file')
                : tr('تعديل ملف الطفل', 'Edit child file'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        bottomNavigationBar: _saveBar(),
        body: Form(
          key: _formKey,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  _hero(),
                  const SizedBox(height: 16),
                  if (!widget.newVisit)
                    _section(
                      Icons.child_care_rounded,
                      tr('بيانات الطفل', 'Child information'),
                      [
                        _field(
                          _name,
                          tr('اسم الطفل', "Child's name"),
                          Icons.badge_outlined,
                          required: true,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _genderTile(
                                true,
                                Icons.boy_rounded,
                                'ولد',
                                'Boy',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _genderTile(
                                false,
                                Icons.girl_rounded,
                                'بنت',
                                'Girl',
                              ),
                            ),
                          ],
                        ),
                        _ageField(),
                        Row(
                          children: [
                            Expanded(
                              child: _field(
                                _phone,
                                tr('رقم الهاتف', 'Phone'),
                                Icons.phone_outlined,
                                keyboard: TextInputType.phone,
                                fieldKey: const Key('pediatric-phone'),
                                onChanged: _phoneChanged,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _field(
                                _whatsapp,
                                tr('رقم واتساب', 'WhatsApp number'),
                                Icons.chat_outlined,
                                keyboard: TextInputType.phone,
                                fieldKey: const Key('pediatric-whatsapp'),
                                onChanged: _whatsappChanged,
                              ),
                            ),
                          ],
                        ),
                        CheckboxListTile(
                          key: const Key('pediatric-same-whatsapp'),
                          value: _sameWhatsappAsPhone,
                          onChanged: (value) =>
                              _setSameWhatsappAsPhone(value ?? false),
                          activeColor: _sky,
                          contentPadding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            tr(
                              'رقم واتساب هو نفس رقم الهاتف',
                              'WhatsApp is the same as phone',
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        _field(
                          _address,
                          tr('العنوان', 'Address'),
                          Icons.location_on_outlined,
                        ),
                      ],
                    ),
                  _section(
                    Icons.sick_outlined,
                    tr('سبب الزيارة', 'Reason for visit'),
                    [
                      DropdownButtonFormField<String>(
                        initialValue: _visitType.isEmpty ? null : _visitType,
                        decoration: _decoration(
                          tr('نوع الزيارة', 'Visit type'),
                          Icons.medical_services_outlined,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'exam',
                            child: Text(tr('كشف', 'Examination')),
                          ),
                          DropdownMenuItem(
                            value: 'follow_up',
                            child: Text(tr('متابعة', 'Follow-up')),
                          ),
                          DropdownMenuItem(
                            value: 'other',
                            child: Text(tr('أخرى', 'Other')),
                          ),
                        ],
                        onChanged: (v) => setState(() => _visitType = v ?? ''),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < _reasons.length; i++)
                            _pill(
                              tr(_reasons[i].$1, _reasons[i].$2),
                              selected: _selectedReasons.contains(i),
                              onTap: () => setState(
                                () => _selectedReasons.contains(i)
                                    ? _selectedReasons.remove(i)
                                    : _selectedReasons.add(i),
                              ),
                            ),
                        ],
                      ),
                      _suggestField(
                        _complaint,
                        _complaintFocus,
                        _complaintOptions,
                        tr('الشكوى بالتفصيل', 'Complaint details'),
                        Icons.notes_rounded,
                      ),
                      ComplaintDetailsFields(
                        controller: _complaintDetails,
                        isArabic: _ar,
                        color: _sky,
                      ),
                      _suggestField(
                        _diagnosis,
                        _diagnosisFocus,
                        _diagnosisOptions,
                        tr('التشخيص', 'Diagnosis'),
                        Icons.assignment_turned_in_outlined,
                      ),
                    ],
                  ),
                  _section(
                    Icons.straighten_rounded,
                    tr('القياسات والنمو', 'Measurements & growth'),
                    [
                      Row(
                        children: [
                          Expanded(
                            child: _field(
                              _weight,
                              tr('الوزن', 'Weight'),
                              Icons.monitor_weight_outlined,
                              decimal: true,
                              suffixText: 'kg',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _field(
                              _height,
                              tr('الطول', 'Height'),
                              Icons.height_rounded,
                              decimal: true,
                              suffixText: 'cm',
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _field(
                              _head,
                              tr('محيط الرأس', 'Head circumference'),
                              Icons.face_rounded,
                              decimal: true,
                              suffixText: 'cm',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _field(
                              _temp,
                              tr('الحرارة', 'Temperature'),
                              Icons.thermostat_rounded,
                              decimal: true,
                              suffixText: '°C',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (!widget.newVisit)
                    _section(
                      Icons.child_friendly_outlined,
                      tr('تاريخ الولادة والتغذية', 'Birth history & feeding'),
                      [
                        _switch(
                          tr('ولادة قيصرية', 'C-section delivery'),
                          _cSection,
                          (v) => setState(() => _cSection = v),
                        ),
                        _switch(
                          tr('ولادة مبكرة (خديج)', 'Born preterm'),
                          _preterm,
                          (v) => setState(() => _preterm = v),
                        ),
                        _field(
                          _birthWeight,
                          tr('وزن الولادة', 'Birth weight'),
                          Icons.scale_outlined,
                          decimal: true,
                          suffixText: 'kg',
                        ),
                        _caption(tr('نوع التغذية', 'Feeding type')),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (var i = 0; i < _feeding.length; i++)
                              _feedingTile(i),
                          ],
                        ),
                        if (_feedingIndex == 1 || _feedingIndex == 2)
                          _formulaPicker(),
                      ],
                    ),
                  if (!widget.newVisit)
                    _section(
                      Icons.vaccines_outlined,
                      tr('التطعيمات', 'Vaccinations'),
                      [
                        _caption(tr('حالة التطعيمات', 'Vaccination status')),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _pill(
                              tr('غير معروف', 'Not recorded'),
                              selected:
                                  _vaccinationStatus ==
                                  PediatricVaccinationStatus.unknown,
                              onTap: () => setState(
                                () => _vaccinationStatus =
                                    PediatricVaccinationStatus.unknown,
                              ),
                            ),
                            _pill(
                              tr('مكتملة', 'Up to date'),
                              selected:
                                  _vaccinationStatus ==
                                  PediatricVaccinationStatus.upToDate,
                              onTap: () => setState(
                                () => _vaccinationStatus =
                                    PediatricVaccinationStatus.upToDate,
                              ),
                            ),
                            _pill(
                              tr('تحتاج مراجعة', 'Needs review'),
                              selected:
                                  _vaccinationStatus ==
                                  PediatricVaccinationStatus.needsReview,
                              onTap: () => setState(
                                () => _vaccinationStatus =
                                    PediatricVaccinationStatus.needsReview,
                              ),
                            ),
                          ],
                        ),
                        if (_birthDate != null) _vaccinationSuggestions(),
                        PediatricVaccinationTabs(
                          isArabic: _ar,
                          basic: PediatricVaccinationSchedule(
                            completedIds: _completedVaccinationIds,
                            isArabic: _ar,
                            onChanged: (value) {
                              setState(() {
                                _completedVaccinationIds = value;
                                _vaccinationStatus =
                                    value.length == whoVaccineSchedule.length
                                    ? PediatricVaccinationStatus.upToDate
                                    : value.isEmpty
                                    ? PediatricVaccinationStatus.unknown
                                    : PediatricVaccinationStatus.needsReview;
                              });
                            },
                          ),
                          additional: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_additionalVaccinations.isEmpty)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _tint,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    tr(
                                      'لا توجد تطعيمات إضافية مسجلة.',
                                      'No additional vaccines recorded.',
                                    ),
                                    style: const TextStyle(
                                      color: _muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ExpansionTile(
                                key: const Key('possible-additional-vaccines'),
                                tilePadding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                title: Text(
                                  tr(
                                    'التطعيمات الإضافية الممكنة · افتح الجدول',
                                    'Possible additional vaccines · Open table',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                                children: [_possibleAdditionalVaccinesTable()],
                              ),
                              for (
                                var i = 0;
                                i < _additionalVaccinations.length;
                                i++
                              )
                                _additionalVaccinationRow(i),
                              OutlinedButton.icon(
                                onPressed: _addAdditionalVaccination,
                                icon: const Icon(Icons.add_rounded),
                                label: Text(
                                  tr(
                                    'إضافة تطعيم إضافي',
                                    'Add additional vaccine',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  if (!widget.newVisit)
                    _section(
                      Icons.history_edu_rounded,
                      tr('التاريخ المرضي والعائلي', 'Medical & family history'),
                      [
                        _historyMultiField(
                          _medicalHistoryDetails,
                          _medicalHistoryFocus,
                          _medicalHistoryOptions,
                          tr('التاريخ المرضي للطفل', 'Child medical history'),
                          Icons.medical_information_outlined,
                          _medicalHistoryCommon,
                        ),
                        _historyMultiField(
                          _familyHistory,
                          _familyHistoryFocus,
                          _familyHistoryOptions,
                          tr(
                            'التاريخ المرضي للعائلة',
                            'Family medical history',
                          ),
                          Icons.family_restroom_rounded,
                          _familyHistoryCommon,
                        ),
                        _historyMultiField(
                          _geneticHistory,
                          _geneticHistoryFocus,
                          _geneticHistoryOptions,
                          tr(
                            'التاريخ الوراثي/الجيني',
                            'Genetic / inherited conditions',
                          ),
                          Icons.biotech_outlined,
                          _geneticHistoryCommon,
                        ),
                        _historyMultiField(
                          _surgicalHistory,
                          _surgicalHistoryFocus,
                          _surgicalHistoryOptions,
                          tr('التاريخ الجراحي', 'Surgical history'),
                          Icons.local_hospital_outlined,
                          _surgicalHistoryCommon,
                        ),
                        _field(
                          _notes,
                          tr('ملاحظات إضافية', 'Additional notes'),
                          Icons.edit_note_rounded,
                          lines: 3,
                        ),
                      ],
                    ),
                  if (!widget.newVisit)
                    _section(
                      Icons.health_and_safety_outlined,
                      tr('السلامة والتطور', 'Safety & development'),
                      [
                        _field(
                          _allergies,
                          tr('الحساسية المعروفة', 'Known allergies'),
                          Icons.warning_amber_rounded,
                          lines: 2,
                          fieldKey: const Key('pediatric-allergies'),
                        ),
                        _field(
                          _medications,
                          tr('الأدوية الحالية', 'Current medications'),
                          Icons.medication_outlined,
                          lines: 2,
                          fieldKey: const Key('pediatric-medications'),
                        ),
                        _field(
                          _development,
                          tr(
                            'التطور الحركي واللغوي',
                            'Motor and language development',
                          ),
                          Icons.directions_run_rounded,
                          lines: 2,
                          fieldKey: const Key('pediatric-development'),
                        ),
                        _suggestionNote(
                          tr(
                            'اقتراح توثيقي: سجّل الحساسية والأدوية الحالية، وراجع حالة التطعيمات ومؤشرات النمو حسب العمر والجنس.',
                            'Documentation tip: record allergies and current medicines, and review immunizations and growth using age- and sex-appropriate standards.',
                          ),
                        ),
                        InkWell(
                          onTap: _pickFollowUpDate,
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: _decoration(
                              tr('موعد المراجعة القادمة', 'Next follow-up'),
                              Icons.event_available_outlined,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _followUpDate == null
                                        ? tr('اختياري', 'Optional')
                                        : _formatDate(_followUpDate!),
                                    style: TextStyle(
                                      color: _followUpDate == null
                                          ? _muted
                                          : _ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (_followUpDate != null)
                                  IconButton(
                                    tooltip: tr('مسح الموعد', 'Clear date'),
                                    onPressed: () =>
                                        setState(() => _followUpDate = null),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    final preview = PediatricPatient(
      name: '',
      birthDate: _birthDate,
      weight: _weight.text,
      height: _height.text,
    );
    final age = preview.age();

    String ageText() {
      if (age == null) return tr('العمر: —', 'Age: —');
      final (y, m, d) = age;
      if (y > 0) {
        return tr('$y سنة و $m شهر', '${y}y ${m}m');
      }
      if (m > 0) return tr('$m شهر و $d يوم', '${m}m ${d}d');
      return tr('$d يوم', '${d}d');
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [_skyDark, _sky, Color(0xFF4FC3F7)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x401E88E5),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -30,
            end: -20,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _sun.withValues(alpha: 0.85),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: -40,
            start: -20,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.child_care_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'عيادة الأطفال',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Pediatrics Clinic',
                        style: TextStyle(
                          color: Color(0xFFE1F3FF),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _heroChip(Icons.cake_outlined, ageText()),
                          if (_weight.text.trim().isNotEmpty)
                            _heroChip(
                              Icons.monitor_weight_outlined,
                              '${_weight.text.trim()} kg',
                            ),
                          if (_height.text.trim().isNotEmpty)
                            _heroChip(
                              Icons.height_rounded,
                              '${_height.text.trim()} cm',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _section(IconData icon, String title, List<Widget> children) {
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) spaced.add(const SizedBox(height: 12));
      spaced.add(children[i]);
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFDCEBF9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F5FA8),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _sun.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: const Color(0xFFE08A00), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...spaced,
        ],
      ),
    );
  }

  InputDecoration _decoration(
    String label,
    IconData icon, {
    String? suffixText,
  }) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, size: 20, color: _sky),
    suffixText: suffixText,
    suffixStyle: const TextStyle(
      color: _skyDark,
      fontSize: 12,
      fontWeight: FontWeight.w900,
    ),
    filled: true,
    fillColor: _tint,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _sky, width: 1.6),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    int lines = 1,
    bool decimal = false,
    bool required = false,
    Key? fieldKey,
    FocusNode? focusNode,
    String? suffixText,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      keyboardType: decimal
          ? const TextInputType.numberWithOptions(decimal: true)
          : keyboard,
      minLines: lines,
      maxLines: lines,
      textDirection: decimal ? TextDirection.ltr : null,
      inputFormatters: decimal
          ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
          : null,
      decoration: _decoration(
        required ? '$label *' : label,
        icon,
        suffixText: suffixText,
      ),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty)
                ? tr('هذا الحقل مطلوب', 'This field is required')
                : null
          : null,
    );
  }

  Widget _suggestField(
    TextEditingController controller,
    FocusNode focusNode,
    String field,
    String label,
    IconData icon,
  ) {
    return RawAutocomplete<String>(
      textEditingController: controller,
      focusNode: focusNode,
      displayStringForOption: (option) => option,
      optionsBuilder: (value) {
        final token = value.text.trim().toLowerCase();
        if (token.isEmpty) return const Iterable<String>.empty();
        return CustomFieldOptions.instance
            .of(_optionService, field)
            .where(
              (option) =>
                  option.toLowerCase() != token &&
                  option.toLowerCase().contains(token),
            )
            .take(6);
      },
      fieldViewBuilder: (context, textController, node, onFieldSubmitted) =>
          _field(textController, label, icon, lines: 2, focusNode: node),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: AlignmentDirectional.topStart,
        child: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220, maxWidth: 340),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.history_rounded,
                      size: 18,
                      color: _sky,
                    ),
                    title: Text(option),
                    onTap: () => onSelected(option),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _historyMultiField(
    TextEditingController controller,
    FocusNode focusNode,
    String field,
    String label,
    IconData icon,
    List<(String, String)> common,
  ) {
    List<String> options() => [
      for (final item in common) tr(item.$1, item.$2),
      ...CustomFieldOptions.instance.of(_optionService, field),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RawAutocomplete<String>(
          textEditingController: controller,
          focusNode: focusNode,
          displayStringForOption: (option) =>
              _applyHistorySuggestion(controller.value, option),
          optionsBuilder: (value) {
            final token = _currentHistoryToken(value).toLowerCase();
            if (token.isEmpty) return const Iterable<String>.empty();
            final selected = _historyItems(controller.text);
            final matches = options()
                .where(
                  (option) =>
                      !selected.contains(option.toLowerCase()) &&
                      option.toLowerCase().contains(token),
                )
                .toList();
            matches.sort((a, b) {
              final aStarts = a.toLowerCase().startsWith(token) ? 0 : 1;
              final bStarts = b.toLowerCase().startsWith(token) ? 0 : 1;
              return aStarts.compareTo(bStarts);
            });
            return matches.take(6);
          },
          fieldViewBuilder: (context, textController, node, onFieldSubmitted) =>
              _field(textController, label, icon, lines: 2, focusNode: node),
          optionsViewBuilder: (context, onSelected, suggestions) => Align(
            alignment: AlignmentDirectional.topStart,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxHeight: 220,
                  maxWidth: 390,
                ),
                child: ListView(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  children: [
                    for (final option in suggestions)
                      ListTile(
                        dense: true,
                        leading: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 18,
                          color: _sky,
                        ),
                        title: Text(option),
                        onTap: () => onSelected(option),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: ValueKey('history-picker-$field'),
            onPressed: () =>
                _showHistoryPicker(controller, field, label, options()),
            icon: const Icon(Icons.playlist_add_check_rounded, size: 18),
            label: Text(tr('اختيار من القائمة الشائعة', 'Choose common items')),
            style: OutlinedButton.styleFrom(
              foregroundColor: _skyDark,
              side: const BorderSide(color: _line),
            ),
          ),
        ),
      ],
    );
  }

  Set<String> _historyItems(String text) => text
      .split(RegExp(r'[,،\n]'))
      .map((item) => item.trim().toLowerCase())
      .where((item) => item.isNotEmpty)
      .toSet();

  int _historyCursor(TextEditingValue value) {
    final offset = value.selection.baseOffset;
    return offset < 0 || offset > value.text.length
        ? value.text.length
        : offset;
  }

  String _currentHistoryToken(TextEditingValue value) {
    final before = value.text.substring(0, _historyCursor(value));
    final boundary = before.lastIndexOf(RegExp(r'[,،\n]'));
    return before.substring(boundary + 1).trimLeft();
  }

  String _applyHistorySuggestion(TextEditingValue value, String option) {
    final cursor = _historyCursor(value);
    final before = value.text.substring(0, cursor);
    final after = value.text.substring(cursor);
    final separator = before.lastIndexOf(RegExp(r'[,،\n]'));
    final prefix = before.substring(0, separator + 1);
    final spacing = prefix.isEmpty || prefix.endsWith('\n') ? '' : ' ';
    return '$prefix$spacing$option${after.isEmpty ? '، ' : after}';
  }

  Future<void> _showHistoryPicker(
    TextEditingController controller,
    String field,
    String label,
    List<String> initialOptions,
  ) async {
    final selected = <String>{..._historyItems(controller.text)};
    var available = initialOptions.toSet().toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          void update(String option, bool checked) {
            final key = option.toLowerCase();
            setSheetState(() {
              if (checked) {
                selected.add(key);
              } else {
                selected.remove(key);
              }
            });
            controller.text = [
              for (final candidate in available)
                if (selected.contains(candidate.toLowerCase())) candidate,
            ].join('، ');
            controller.selection = TextSelection.collapsed(
              offset: controller.text.length,
            );
          }

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                6,
                16,
                16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          final custom = await _promptCustomHistoryItem(label);
                          if (custom == null) return;
                          available = {...available, custom}.toList();
                          selected.add(custom.toLowerCase());
                          controller.text = [
                            for (final candidate in available)
                              if (selected.contains(candidate.toLowerCase()))
                                candidate,
                          ].join('، ');
                          controller.selection = TextSelection.collapsed(
                            offset: controller.text.length,
                          );
                          setSheetState(() {});
                          await CustomFieldOptions.instance.add(
                            _optionService,
                            field,
                            custom,
                          );
                          if (!mounted) return;
                        },
                        tooltip: tr('إضافة عنصر جديد', 'Add new item'),
                        icon: const Icon(Icons.add_box_rounded, color: _sky),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final option in available)
                          CheckboxListTile(
                            value: selected.contains(option.toLowerCase()),
                            onChanged: (checked) =>
                                update(option, checked ?? false),
                            title: Text(option),
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () {
                      controller.text = [
                        for (final candidate in available)
                          if (selected.contains(candidate.toLowerCase()))
                            candidate,
                      ].join('، ');
                      controller.selection = TextSelection.collapsed(
                        offset: controller.text.length,
                      );
                      Navigator.pop(sheetContext);
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: Text(tr('تم الاختيار', 'Done')),
                    style: FilledButton.styleFrom(backgroundColor: _sky),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<String?> _promptCustomHistoryItem(String label) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('إضافة عنصر جديد', 'Add new item')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
          onSubmitted: (text) {
            if (text.trim().isNotEmpty) {
              Navigator.pop(dialogContext, text.trim());
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text.trim().isEmpty ? null : controller.text.trim(),
            ),
            child: Text(tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
    return value;
  }

  Widget _vaccinationSuggestions() {
    final age = _ageMonthsValue;
    final birth = _birthDate;
    if (age == null || birth == null) return const SizedBox.shrink();
    final core = [...whoVaccineSchedule]
      ..sort((a, b) => a.ageSort.compareTo(b.ageSort));
    WhoVaccineDose? nextCore;
    for (final dose in core) {
      if (!_completedVaccinationIds.contains(dose.id) &&
          dose.ageSort <= age + 0.5) {
        nextCore = dose;
        break;
      }
    }
    nextCore ??= core.firstWhere(
      (dose) => !_completedVaccinationIds.contains(dose.id),
      orElse: () => core.first,
    );
    final additional =
        additionalVaccineOptions
            .where((option) => option.dueMonths != null)
            .where(
              (option) => !_additionalVaccinations.any(
                (vaccine) =>
                    vaccine.taken &&
                    (vaccine.name == option.nameAr ||
                        vaccine.nameEn == option.nameEn),
              ),
            )
            .toList()
          ..sort((a, b) => a.dueMonths!.compareTo(b.dueMonths!));
    AdditionalVaccineOption? nextAdditional;
    for (final option in additional) {
      if (option.dueMonths! >= age - 0.75) {
        nextAdditional = option;
        break;
      }
    }

    Widget suggestion(String title, String name, DateTime date, Color color) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.15)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatDate(date),
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_completedVaccinationIds.length < whoVaccineSchedule.length)
          suggestion(
            tr('الأساسي القادم', 'Next core vaccine'),
            '${nextCore.nameAr} · ${nextCore.nameEn}',
            vaccineDueDate(birth, nextCore.ageSort),
            _sky,
          ),
        if (_completedVaccinationIds.length < whoVaccineSchedule.length &&
            nextAdditional != null)
          const SizedBox(width: 8),
        if (nextAdditional != null)
          suggestion(
            tr('إضافي اختياري', 'Optional additional'),
            '${nextAdditional.nameAr} · ${nextAdditional.nameEn}',
            vaccineDueDate(birth, nextAdditional.dueMonths!),
            const Color(0xFFB7791F),
          ),
      ],
    );
  }

  Widget _formulaPicker() {
    final candidates = formulaOptionsFor(
      ageMonths: _ageMonthsValue,
      complaint: _complaint.text,
      diagnosis: _diagnosis.text,
    );
    final custom = CustomFieldOptions.instance.of(
      _optionService,
      _formulaOptions,
    );
    final names = <String>{
      for (final option in candidates) option.name,
      ...custom,
    }.toList();
    if (_formulaFeeding.text.trim().isNotEmpty &&
        !names.contains(_formulaFeeding.text.trim())) {
      names.add(_formulaFeeding.text.trim());
    }
    final selected = egyptianFormulaCatalog
        .where((option) => option.name == _formulaFeeding.text.trim())
        .firstOrNull;
    final selectedNote = selected?.note ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DropdownMenu<String>(
                key: ValueKey(names.length),
                controller: _formulaFeeding,
                requestFocusOnTap: true,
                enableFilter: true,
                initialSelection: names.contains(_formulaFeeding.text.trim())
                    ? _formulaFeeding.text.trim()
                    : null,
                width: double.infinity,
                leadingIcon: const Icon(Icons.local_drink_outlined),
                label: Text(tr('لبن الأطفال الصناعي', 'Infant formula')),
                dropdownMenuEntries: [
                  for (final name in names)
                    DropdownMenuEntry<String>(value: name, label: name),
                ],
                onSelected: (value) {
                  if (value == null) return;
                  setState(() => _formulaFeeding.text = value);
                },
                inputDecorationTheme: InputDecorationTheme(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _line),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: tr('إضافة لبن جديد', 'Add new formula'),
              onPressed: _addFormulaOption,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        if (selected != null || candidates.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: _tint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    'مرشحات للمراجعة حسب العمر والشكوى/التشخيص',
                    'Options for review by age and concern/diagnosis',
                  ),
                  style: const TextStyle(
                    color: _skyDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final option in candidates.take(6))
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(option.name),
                        onPressed: () =>
                            setState(() => _formulaFeeding.text = option.name),
                      ),
                  ],
                ),
                if (selectedNote.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'يحفظ للاستخدام بعد تقييم الطبيب فقط: $selectedNote',
                      'Record for use after clinician review: $selectedNote',
                    ),
                    style: const TextStyle(
                      color: Color(0xFFB45309),
                      fontSize: 10.5,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  tr(
                    'القائمة قابلة للإضافة وليست وصفًا علاجيًا؛ يجب التحقق من المتاح حاليًا ومن الملصق الطبي.',
                    'This editable catalog is not a prescription; verify current availability and product label.',
                  ),
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _addFormulaOption() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('إضافة لبن صناعي', 'Add infant formula')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: tr(
              'الاسم التجاري ونوع المرحلة',
              'Commercial name and stage',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.pop(context, text);
            },
            child: Text(tr('إضافة', 'Add')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;
    await CustomFieldOptions.instance.add(
      _optionService,
      _formulaOptions,
      value,
    );
    if (!mounted) return;
    setState(() => _formulaFeeding.text = value);
  }

  Widget _caption(String text) => Text(
    text,
    style: const TextStyle(
      color: _muted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
    ),
  );

  Widget _suggestionNote(String text) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E8),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFFFE2A8)),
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
            text,
            style: const TextStyle(
              color: Color(0xFF74520D),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _tint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        dense: true,
        activeThumbColor: _sky,
        title: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _pill(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _sky : _tint,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? _sky : _line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(Icons.check_rounded, size: 15, color: Colors.white),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : _skyDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _genderTile(bool boy, IconData icon, String ar, String en) {
    final selected = _isBoy == boy;
    final color = boy ? _sky : const Color(0xFFEC5B9A);
    return InkWell(
      onTap: () => setState(() => _isBoy = boy),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color : _tint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? color : _line, width: 1.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: selected ? Colors.white : color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '$ar · $en',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedingTile(int index) {
    final (icon, ar, en) = _feeding[index];
    final selected = _feedingIndex == index;
    return InkWell(
      onTap: () => setState(() => _feedingIndex = index),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 150,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(colors: [_skyDark, _sky])
              : null,
          color: selected ? null : _tint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? _sky : _line),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? Colors.white : _sky, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ar,
                    style: TextStyle(
                      color: selected ? Colors.white : _ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    en,
                    style: TextStyle(
                      color: selected ? const Color(0xFFE1F3FF) : _muted,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _saveBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 14,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _skyDark,
                    side: const BorderSide(color: _line),
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(tr('إلغاء', 'Cancel')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(colors: [_skyDark, _sky]),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x551E88E5),
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _save,
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        height: 50,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                widget.newVisit
                                    ? tr('حفظ الزيارة', 'Save visit')
                                    : tr('حفظ ملف الطفل', 'Save child file'),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hospmaster/clinic/obgyn_followup_forms.dart';
import 'package:hospmaster/clinic/obgyn_records.dart';
import 'package:hospmaster/clinic/obgyn_ultrasound_import.dart';
import 'package:hospmaster/shared/clinical_form_fields.dart';
import 'package:hospmaster/surgery/custom_field_options.dart';
import 'package:hospmaster/shared/photo_tools.dart';
import 'package:image_picker/image_picker.dart';

const _rose = Color(0xFFD6457F);
const _roseDark = Color(0xFF9B2C62);
const _ink = Color(0xFF172B4D);
const _muted = Color(0xFF718096);

class ClinicPatient {
  ClinicPatient({
    required this.name,
    this.id,
    DateTime? createdAt,
    this.age = '',
    this.phone = '',
    this.whatsapp,
    this.address = '',
    this.bloodGroup = '',
    this.fatherBloodGroup = '',
    this.visitType = '',
    this.visitKind = 'examination',
    this.queueNumber,
    this.complaint = '',
    this.gravida = 0,
    this.para = 0,
    this.abortions = 0,
    bool pregnant = false,
    this.lmp,
    this.bp = '',
    this.weight = '',
    this.height = '',
    this.hemoglobin = '',
    this.history = const [],
    this.drugHistory = '',
    this.operativeHistory = '',
    this.notes = '',
    this.images = const [],
    this.intake,
  }) : createdAt = createdAt ?? DateTime.now(),
       pregnant = pregnant || visitType == 'Antenatal';

  final String? id;
  final String name;
  final DateTime createdAt;
  final String age;
  final String phone;
  final String? whatsapp;
  final String address;
  final String bloodGroup;
  final String fatherBloodGroup;
  final String visitType;
  final String visitKind;
  final int? queueNumber;
  final String complaint;
  final int gravida;
  final int para;
  final int abortions;
  final bool pregnant;
  final DateTime? lmp;
  final String bp;
  final String weight;
  final String height;
  final String hemoglobin;
  final List<String> history;
  final String drugHistory;
  final String operativeHistory;
  final String notes;

  /// Storage paths of the photos attached to the patient file.
  final List<String> images;

  /// Intake-only extras (first visit, scan, photos); never serialized.
  final ObgynIntake? intake;

  String get visitKindLabel => switch (visitKind) {
    'examination' => 'كشف · Examination',
    'follow_up' => 'متابعة · Follow-up',
    'free' => 'مجاني · Free',
    _ => visitKind,
  };

  DateTime? get edd => lmp?.add(const Duration(days: 280));
  String get whatsappNumber => whatsapp ?? phone;
  double? get bmi => calculateBodyMassIndex(
    weight: weight.replaceAll(',', '.'),
    height: height.replaceAll(',', '.'),
  );

  bool? get mayNeedRhInjection {
    if (bloodGroup.isEmpty || fatherBloodGroup.isEmpty) return null;
    return bloodGroup.endsWith('-') && fatherBloodGroup.endsWith('+');
  }

  ClinicPatient withImages(List<String> images) => ClinicPatient(
    name: name,
    id: id,
    createdAt: createdAt,
    age: age,
    phone: phone,
    whatsapp: whatsapp,
    address: address,
    bloodGroup: bloodGroup,
    fatherBloodGroup: fatherBloodGroup,
    visitType: visitType,
    visitKind: visitKind,
    queueNumber: queueNumber,
    complaint: complaint,
    gravida: gravida,
    para: para,
    abortions: abortions,
    pregnant: pregnant,
    lmp: lmp,
    bp: bp,
    weight: weight,
    height: height,
    hemoglobin: hemoglobin,
    history: history,
    drugHistory: drugHistory,
    operativeHistory: operativeHistory,
    notes: notes,
    images: images,
  );

  factory ClinicPatient.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['history'];
    final rawCreatedAt = json['created_at'];
    final rawLmp = json['lmp'];
    return ClinicPatient(
      id: json['id']?.toString(),
      name: json['patient_name'] as String? ?? '',
      createdAt: rawCreatedAt is String
          ? DateTime.parse(rawCreatedAt).toLocal()
          : DateTime.now(),
      age: json['age'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      whatsapp: json['whatsapp'] as String?,
      address: json['address'] as String? ?? '',
      bloodGroup: json['blood_group'] as String? ?? '',
      fatherBloodGroup: json['father_blood_group'] as String? ?? '',
      visitType: json['visit_type'] as String? ?? '',
      visitKind: json['visit_kind'] as String? ?? '',
      queueNumber: (json['queue_number'] as num?)?.toInt(),
      complaint: json['complaint'] as String? ?? '',
      gravida: (json['gravida'] as num?)?.toInt() ?? 0,
      para: (json['para'] as num?)?.toInt() ?? 0,
      abortions: (json['abortions'] as num?)?.toInt() ?? 0,
      pregnant: json['pregnant'] as bool? ?? false,
      lmp: rawLmp is String ? DateTime.tryParse(rawLmp) : null,
      bp: json['bp'] as String? ?? '',
      weight: json['weight'] as String? ?? '',
      height: json['height'] as String? ?? '',
      hemoglobin: json['hemoglobin'] as String? ?? '',
      history: rawHistory is List
          ? rawHistory.whereType<String>().toList()
          : const [],
      drugHistory: json['drug_history'] as String? ?? '',
      operativeHistory: json['operative_history'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      images: json['images'] is List
          ? (json['images'] as List).whereType<String>().toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'patient_name': name,
    'age': age,
    'phone': phone,
    if (whatsapp != null) 'whatsapp': whatsapp,
    // Sent only when filled so saving works before the address migration.
    if (address.isNotEmpty) 'address': address,
    'blood_group': bloodGroup,
    // Sent only when filled so older installations can still save records.
    if (fatherBloodGroup.isNotEmpty) 'father_blood_group': fatherBloodGroup,
    'visit_type': visitType,
    if (visitKind.isNotEmpty) 'visit_kind': visitKind,
    if (queueNumber != null) 'queue_number': queueNumber,
    'complaint': complaint,
    'gravida': gravida,
    'para': para,
    'abortions': abortions,
    'pregnant': pregnant,
    'lmp': lmp?.toIso8601String().split('T').first,
    'bp': bp,
    'weight': weight,
    'height': height,
    'hemoglobin': hemoglobin,
    'history': history,
    'drug_history': drugHistory,
    'operative_history': operativeHistory,
    'notes': notes,
  };

  /// Gestational age as (weeks, days) counted from the last menstrual period.
  (int, int)? gestationalAge([DateTime? now]) {
    final start = lmp;
    if (!pregnant || start == null) return null;
    final today = now ?? DateTime.now();
    final days = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    if (days < 0) return null;
    return (days ~/ 7, days % 7);
  }
}

int nextObgynQueueNumber(Iterable<ClinicPatient> patients, {DateTime? now}) {
  final today = now ?? DateTime.now();
  var maximum = 0;
  for (final patient in patients) {
    final date = patient.createdAt;
    if (date.year == today.year &&
        date.month == today.month &&
        date.day == today.day &&
        (patient.queueNumber ?? 0) > maximum) {
      maximum = patient.queueNumber!;
    }
  }
  return maximum + 1;
}

class _AddObgynComplaintDialog extends StatefulWidget {
  const _AddObgynComplaintDialog({
    required this.isArabic,
    this.arabicTitle = 'إضافة شكوى جديدة',
    this.englishTitle = 'Add new complaint',
    this.arabicLabel = 'الشكوى',
    this.englishLabel = 'Complaint',
  });

  final bool isArabic;
  final String arabicTitle;
  final String englishTitle;
  final String arabicLabel;
  final String englishLabel;

  @override
  State<_AddObgynComplaintDialog> createState() =>
      _AddObgynComplaintDialogState();
}

class _AddObgynComplaintDialogState extends State<_AddObgynComplaintDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.isArabic;
    return Directionality(
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      child: AlertDialog(
        title: Text(ar ? widget.arabicTitle : widget.englishTitle),
        content: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: ar ? widget.arabicLabel : widget.englishLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(onPressed: _submit, child: Text(ar ? 'إضافة' : 'Add')),
        ],
      ),
    );
  }
}

/// Full-screen intake form for a new Obstetrics & Gynecology patient.
/// Pops with a [ClinicPatient] when saved.
class ObgynPatientFormPage extends StatefulWidget {
  const ObgynPatientFormPage({
    super.key,
    this.isArabic = true,
    this.isGuest = false,
    this.initialQueueNumber = 1,
  });

  final bool isArabic;
  final bool isGuest;
  final int initialQueueNumber;

  /// Complaint presets per visit type, shared with the follow-up visit sheet.
  static const complaintsByVisit =
      _ObgynPatientFormPageState._complaintsByVisit;
  static const complaintOptionFields =
      _ObgynPatientFormPageState._complaintOptionFields;
  static const optionService = _ObgynPatientFormPageState._optionService;

  static Future<String?> promptNewComplaint(BuildContext context) =>
      showDialog<String>(
        context: context,
        builder: (_) => const _AddObgynComplaintDialog(isArabic: true),
      );

  @override
  State<ObgynPatientFormPage> createState() => _ObgynPatientFormPageState();
}

class _ObgynPatientFormPageState extends State<ObgynPatientFormPage> {
  static const _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  static const _visitTypes = <(IconData, String, String)>[
    (Icons.child_friendly_outlined, 'متابعة حمل', 'Antenatal'),
    (Icons.female_rounded, 'كشف نساء', 'Gynecology'),
    (Icons.baby_changing_station_outlined, 'ما بعد الولادة', 'Postnatal'),
    (Icons.favorite_border_rounded, 'تأخر إنجاب', 'Fertility'),
  ];

  static const _visitKinds = <(String, String, String)>[
    ('examination', 'كشف', 'Examination'),
    ('follow_up', 'متابعة', 'Follow-up'),
    ('free', 'مجاني', 'Free'),
  ];

  static const _manualComplaintValue = '__manual_complaint__';
  static const _addComplaintValue = '__add_complaint__';
  static const _complaintOptionFields = [
    'obgyn_antenatal_complaints',
    'obgyn_gynecology_complaints',
    'obgyn_postnatal_complaints',
    'obgyn_fertility_complaints',
  ];
  static const _complaintsByVisit = <List<(String, String, String)>>[
    [
      (
        'antenatal_followup',
        'متابعة حمل روتينية',
        'Routine antenatal follow-up',
      ),
      ('reduced_movement', 'قلة حركة الجنين', 'Reduced fetal movement'),
      ('pregnancy_bleeding', 'نزيف أثناء الحمل', 'Bleeding during pregnancy'),
      (
        'pregnancy_pain',
        'ألم أسفل البطن أثناء الحمل',
        'Lower abdominal pain during pregnancy',
      ),
      ('fluid_leakage', 'نزول سائل', 'Leakage of fluid'),
      ('contractions', 'انقباضات', 'Contractions'),
      (
        'preeclampsia_symptoms',
        'صداع أو اضطراب في الرؤية',
        'Headache or visual changes',
      ),
      ('severe_vomiting', 'غثيان أو قيء شديد', 'Severe nausea or vomiting'),
    ],
    [
      ('pelvic_pain', 'ألم في الحوض', 'Pelvic pain'),
      ('abnormal_bleeding', 'نزيف رحمي غير طبيعي', 'Abnormal uterine bleeding'),
      ('irregular_periods', 'عدم انتظام الدورة', 'Irregular periods'),
      ('amenorrhea', 'انقطاع الدورة', 'Missed periods'),
      ('painful_periods', 'آلام الدورة', 'Painful periods'),
      (
        'vaginal_discharge',
        'إفرازات أو حكة مهبلية',
        'Vaginal discharge or itching',
      ),
      ('urinary_symptoms', 'أعراض بولية', 'Urinary symptoms'),
      ('contraception', 'استشارة تنظيم الأسرة', 'Family planning consultation'),
    ],
    [
      (
        'postnatal_followup',
        'متابعة روتينية بعد الولادة',
        'Routine postnatal follow-up',
      ),
      ('postpartum_bleeding', 'نزيف بعد الولادة', 'Postpartum bleeding'),
      ('postpartum_fever', 'ارتفاع حرارة بعد الولادة', 'Fever after delivery'),
      (
        'wound_pain',
        'ألم جرح الولادة أو القيصرية',
        'Delivery or C-section wound pain',
      ),
      ('breastfeeding', 'صعوبات في الرضاعة', 'Breastfeeding difficulties'),
      (
        'postpartum_mood',
        'اضطراب المزاج بعد الولادة',
        'Postpartum mood concerns',
      ),
    ],
    [
      ('fertility_evaluation', 'تقييم تأخر الإنجاب', 'Fertility evaluation'),
      ('ovulation_followup', 'متابعة التبويض', 'Ovulation monitoring'),
      ('recurrent_miscarriage', 'إجهاض متكرر', 'Recurrent miscarriage'),
      (
        'fertility_treatment',
        'متابعة علاج الإنجاب',
        'Fertility treatment follow-up',
      ),
      ('irregular_periods', 'عدم انتظام الدورة', 'Irregular periods'),
    ],
  ];

  static const _historyItems = <(String, String)>[
    ('سكر', 'Diabetes'),
    ('ضغط', 'Hypertension'),
    ('غدة درقية', 'Thyroid'),
    ('أنيميا', 'Anemia'),
    ('قلب', 'Heart disease'),
    ('ربو', 'Asthma'),
    ('حساسية', 'Allergy'),
    ('عملية سابقة', 'Previous surgery'),
    ('قيصرية سابقة', 'Previous C-section'),
  ];

  static const _operativeItems = <(String, String)>[
    ('قيصرية سابقة', 'Previous C-section'),
    ('منظار بطني', 'Laparoscopy'),
    ('استئصال ورم ليفي', 'Myomectomy'),
    ('استئصال كيس المبيض', 'Ovarian cystectomy'),
    ('استئصال الرحم', 'Hysterectomy'),
    ('استئصال المبيض', 'Oophorectomy'),
    ('استئصال قناة فالوب', 'Salpingectomy'),
    ('ربط قناتي فالوب', 'Tubal ligation'),
    ('تنظيف الرحم', 'Dilation and curettage'),
    ('عملية حمل خارج الرحم', 'Ectopic pregnancy surgery'),
    ('منظار رحمي', 'Hysteroscopy'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _address = TextEditingController();
  final _complaint = TextEditingController();
  final _queueNumber = TextEditingController();
  final _systolic = TextEditingController();
  final _diastolic = TextEditingController();
  final _complaintDetails = ComplaintDetailsController();
  final _drugFocus = FocusNode();
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _hemoglobin = TextEditingController();
  final _drugHistory = TextEditingController();
  final _operativeHistory = TextEditingController();
  final _notes = TextEditingController();
  final _fundal = TextEditingController();
  final _fhr = TextEditingController();
  final _bpd = TextEditingController();
  final _hc = TextEditingController();
  final _ac = TextEditingController();
  final _fl = TextEditingController();
  final _efw = TextEditingController();
  final _afi = TextEditingController();
  final _placenta = TextEditingController();
  final _findings = TextEditingController();
  String? _presentation;
  String? _edema;
  String? _protein;
  DateTime? _nextVisit;
  bool _addScan = false;
  DateTime _scanDate = DateTime.now();
  int? _scanGestationalDays;
  List<XFile> _photos = [];
  List<XFile> _scanFiles = [];
  String _bloodGroup = '';
  String _fatherBloodGroup = '';
  int _visit = 0;
  String _visitKind = _visitKinds.first.$1;
  int _gravida = 0;
  int _para = 0;
  int _abortions = 0;
  bool get _pregnant => _visitTypes[_visit].$3 == 'Antenatal';
  bool _sameWhatsappAsPhone = true;
  bool _saving = false;
  bool _optionsLoading = false;
  Object? _optionsError;
  int _operativePickerVersion = 0;
  bool _manualComplaint = false;
  String? _selectedComplaint;
  DateTime? _lmp;
  final Set<int> _history = {};
  final Set<String> _customHistory = {};

  static const _historyField = 'obgyn_history_items';
  static const _drugField = 'obgyn_drug_history';
  static const _operativeField = 'obgyn_operative_history';
  static const _optionService = 'obgyn_clinic';

  bool get _ar => widget.isArabic;
  String tr(String ar, String en) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    _queueNumber.text = widget.initialQueueNumber.toString();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _optionsLoading = true;
      _optionsError = null;
    });
    try {
      await CustomFieldOptions.instance.load(
        _optionService,
        reportErrors: true,
        guest: widget.isGuest,
      );
    } catch (error) {
      if (mounted) setState(() => _optionsError = error);
    } finally {
      if (mounted) setState(() => _optionsLoading = false);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _age,
      _phone,
      _whatsapp,
      _address,
      _complaint,
      _queueNumber,
      _systolic,
      _diastolic,
      _weight,
      _height,
      _hemoglobin,
      _drugHistory,
      _operativeHistory,
      _notes,
      _fundal,
      _fhr,
      _bpd,
      _hc,
      _ac,
      _fl,
      _efw,
      _afi,
      _placenta,
      _findings,
    ]) {
      c.dispose();
    }
    _complaintDetails.dispose();
    _drugFocus.dispose();
    super.dispose();
  }

  ClinicPatient _build() => ClinicPatient(
    name: _name.text.trim(),
    age: _age.text.trim(),
    phone: _phone.text.trim(),
    whatsapp: _whatsapp.text.trim(),
    address: _address.text.trim(),
    bloodGroup: _bloodGroup,
    fatherBloodGroup: _fatherBloodGroup,
    visitType: _visitTypes[_visit].$3,
    visitKind: _visitKind,
    queueNumber: int.parse(_queueNumber.text),
    complaint: _complaintValue,
    gravida: _gravida,
    para: _para,
    abortions: _abortions,
    pregnant: _pregnant,
    lmp: _pregnant ? _lmp : null,
    bp: _bp,
    weight: _weight.text.trim(),
    height: _height.text.trim(),
    hemoglobin: _hemoglobin.text.trim(),
    history: [
      for (final i in _history.toList()..sort())
        tr(_historyItems[i].$1, _historyItems[i].$2),
      ..._customHistory,
    ],
    drugHistory: _cleanList(_drugHistory.text),
    operativeHistory: _cleanList(_operativeHistory.text),
    notes: _notes.text.trim(),
    intake: _intake(),
  );

  String get _bp => combineBloodPressure(_systolic.text, _diastolic.text);

  double? _number(TextEditingController controller) =>
      double.tryParse(controller.text.trim().replaceAll(',', '.'));

  ObgynIntake _intake() {
    final today = DateTime.now();
    final lmp = _pregnant ? _lmp : null;
    final gestationalDays = _gestationalDaysAt(lmp, today);
    return ObgynIntake(
      photos: _photos,
      scanFiles: _scanFiles,
      visit: ObgynVisit(
        patientId: '',
        visitDate: today,
        visitType: _visitTypes[_visit].$3,
        complaint: _complaintValue,
        bp: _bp,
        weight: _number(_weight),
        hemoglobin: _number(_hemoglobin),
        gestationalDays: gestationalDays,
        fundalHeight: _pregnant ? _number(_fundal) : null,
        fetalHeartRate: _pregnant ? int.tryParse(_fhr.text.trim()) : null,
        presentation: _pregnant ? _presentation ?? '' : '',
        edema: _pregnant ? _edema ?? '' : '',
        urineProtein: _pregnant ? _protein ?? '' : '',
        nextVisit: _nextVisit,
        notes: _notes.text.trim(),
      ),
      scan: _addScan
          ? ObgynUltrasound(
              patientId: '',
              scanDate: _scanDate,
              gestationalDays:
                  _scanGestationalDays ?? _gestationalDaysAt(lmp, _scanDate),
              bpd: _number(_bpd),
              hc: _number(_hc),
              ac: _number(_ac),
              fl: _number(_fl),
              efw: _number(_efw),
              afi: _number(_afi),
              fundalHeight: _number(_fundal),
              fetalHeartRate: int.tryParse(_fhr.text.trim()),
              placenta: _placenta.text.trim(),
              presentation: _presentation ?? '',
              findings: _findings.text.trim(),
            )
          : null,
    );
  }

  int? _gestationalDaysAt(DateTime? lmp, DateTime date) {
    if (lmp == null) return null;
    final days = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(lmp.year, lmp.month, lmp.day)).inDays;
    return days >= 0 && days <= 300 ? days : null;
  }

  String _formatNumber(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';

  Future<void> _importUltrasound() async {
    final result = await showObgynUltrasoundImportSheet(
      context,
      patientLookup: _phone.text.trim().isNotEmpty
          ? _phone.text.trim()
          : _name.text.trim(),
    );
    if (!mounted || result == null) return;
    void setNumber(TextEditingController controller, double? value) {
      if (value != null) controller.text = _formatNumber(value);
    }

    setState(() {
      _addScan = true;
      if (result.scanDate != null) _scanDate = result.scanDate!;
      _scanGestationalDays = result.gestationalDays;
      setNumber(_bpd, result.bpd);
      setNumber(_hc, result.hc);
      setNumber(_ac, result.ac);
      setNumber(_fl, result.fl);
      setNumber(_efw, result.efw);
      setNumber(_afi, result.afi);
      setNumber(_fundal, result.fundalHeight);
      if (result.fetalHeartRate != null) {
        _fhr.text = result.fetalHeartRate.toString();
      }
      if (result.placenta.isNotEmpty) _placenta.text = result.placenta;
      if (result.findings.isNotEmpty) _findings.text = result.findings;
      if (obgynPresentations.contains(result.presentation)) {
        _presentation = result.presentation;
      }
      if (result.image != null) {
        _scanFiles = [..._scanFiles, result.image!];
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم استخراج ${result.populatedFields} قيمة. راجعها قبل الحفظ.',
        ),
      ),
    );
  }

  Future<void> _pickImages({required bool forScan}) async {
    final picked = await pickPhotos(
      context,
      imageQuality: 85,
      maxWidth: 2048,
      maxHeight: 2048,
    );
    if (picked.isEmpty || !mounted) return;
    setState(() {
      if (forScan) {
        _scanFiles = [..._scanFiles, ...picked];
      } else {
        _photos = [..._photos, ...picked];
      }
    });
  }

  Future<void> _pickNextVisit() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextVisit ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) setState(() => _nextVisit = picked);
  }

  String get _complaintValue {
    String base = '';
    if (_manualComplaint) {
      base = _complaint.text.trim();
    } else {
      for (final complaint in _complaintsByVisit[_visit]) {
        if (complaint.$1 == _selectedComplaint) {
          base = tr(complaint.$2, complaint.$3);
          break;
        }
      }
      if (base.isEmpty) {
        if (_selectedComplaint case final selected?
            when selected.startsWith('custom:')) {
          final index = int.tryParse(selected.substring('custom:'.length));
          final options = _customComplaints;
          if (index != null && index >= 0 && index < options.length) {
            base = options[index];
          }
        }
      }
    }
    return _complaintDetails.appendTo(base, isArabic: _ar);
  }

  List<String> get _customComplaints => CustomFieldOptions.instance.of(
    _optionService,
    _complaintOptionFields[_visit],
    guest: widget.isGuest,
  );

  void _showError(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!isValidBloodPressure(_bp)) {
      _showError(tr('اكتب الضغط بالشكل 120/80', 'Enter BP as 120/80'));
      return;
    }
    for (final (controller, label) in [
      (_weight, tr('الوزن', 'Weight')),
      (_height, tr('الطول', 'Height')),
    ]) {
      if (controller.text.trim().isNotEmpty) {
        final value = _number(controller);
        if (value == null || !value.isFinite || value <= 0) {
          _showError(
            tr('أدخل $label برقم أكبر من صفر', 'Enter a positive $label'),
          );
          return;
        }
      }
    }
    final queueNumber = int.tryParse(_queueNumber.text.trim());
    if (queueNumber == null || queueNumber < 1) {
      _showError(
        tr('أدخل رقم دور صحيحًا أكبر من صفر', 'Enter a positive queue number'),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) {
      _showError(tr('أدخل اسم المريضة', 'Enter patient name'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await _rememberItems();
      if (mounted) Navigator.of(context).pop(_build());
    } catch (error) {
      if (!mounted) return;
      _showError(
        '${tr('تعذر حفظ بعض الاقتراحات؛ قد تكون اقتراحات أخرى قد حُفظت. أعد المحاولة', 'Some suggestions could not be saved; others may have been saved. Retry')}: $error',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static final _itemSeparator = RegExp(r'[,،;\n]');

  List<String> get _selectedOperativeItems => _operativeHistory.text
      .split(_itemSeparator)
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  Future<void> _rememberItems() async {
    await Future.wait([
      for (final part in _drugHistory.text.split(_itemSeparator))
        if (part.trim().isNotEmpty)
          CustomFieldOptions.instance.add(
            _optionService,
            _drugField,
            part.trim(),
            reportErrors: true,
            guest: widget.isGuest,
          ),
    ]);
  }

  void _phoneChanged(String value) {
    if (_sameWhatsappAsPhone) _whatsapp.text = value;
  }

  void _whatsappChanged(String value) {
    if (_sameWhatsappAsPhone && value != _phone.text) {
      setState(() => _sameWhatsappAsPhone = false);
    }
  }

  void _appendOperation(String value) {
    final text = value.trim();
    if (text.isEmpty) return;
    final items = _operativeHistory.text
        .split(_itemSeparator)
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (!items.any((item) => item.toLowerCase() == text.toLowerCase())) {
      items.add(text);
    }
    _operativeHistory.text = items.join('، ');
    setState(() => _operativePickerVersion++);
  }

  void _removeOperation(String value) {
    final items = _selectedOperativeItems
        .where((item) => item.toLowerCase() != value.toLowerCase())
        .toList();
    _operativeHistory.text = items.join('، ');
    setState(() {});
  }

  Future<void> _addOperativeItem() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _AddObgynComplaintDialog(
        isArabic: _ar,
        arabicTitle: 'إضافة عملية جراحية',
        englishTitle: 'Add an operation',
        arabicLabel: 'اسم العملية',
        englishLabel: 'Operation name',
      ),
    );
    if (!mounted || value == null || value.trim().isEmpty) return;
    final text = value.trim();
    try {
      await CustomFieldOptions.instance.add(
        _optionService,
        _operativeField,
        text,
        reportErrors: true,
        guest: widget.isGuest,
      );
      if (mounted) _appendOperation(text);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${tr('تعذر حفظ العملية', 'Could not save the operation')}: $error',
          ),
        ),
      );
    }
  }

  String _cleanList(String text) =>
      text.trim().replaceAll(RegExp(r'[,،;\s]+$'), '');

  int _cursorOf(TextEditingValue value) {
    final offset = value.selection.baseOffset;
    return offset < 0 || offset > value.text.length
        ? value.text.length
        : offset;
  }

  /// The comma-separated item being typed at the cursor.
  String _currentToken(TextEditingValue value) {
    final before = value.text.substring(0, _cursorOf(value));
    final start = before.lastIndexOf(_itemSeparator);
    return before.substring(start + 1).trimLeft();
  }

  String _applySuggestion(TextEditingValue value, String option) {
    final cursor = _cursorOf(value);
    final before = value.text.substring(0, cursor);
    final after = value.text.substring(cursor);
    final prefix = before.substring(0, before.lastIndexOf(_itemSeparator) + 1);
    final separator = prefix.isEmpty || prefix.endsWith('\n') ? '' : ' ';
    return '$prefix$separator$option${after.isEmpty ? '، ' : after}';
  }

  Future<void> _addHistoryItem() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _AddObgynComplaintDialog(
        isArabic: _ar,
        arabicTitle: 'إضافة عنصر جديد',
        englishTitle: 'Add new item',
        arabicLabel: 'العنصر',
        englishLabel: 'Item',
      ),
    );
    if (!mounted || value == null || value.trim().isEmpty) return;
    final text = value.trim();
    final lower = text.toLowerCase();
    for (var i = 0; i < _historyItems.length; i++) {
      if (_historyItems[i].$1.toLowerCase() == lower ||
          _historyItems[i].$2.toLowerCase() == lower) {
        setState(() => _history.add(i));
        return;
      }
    }
    await CustomFieldOptions.instance.add(
      _optionService,
      _historyField,
      text,
      guest: widget.isGuest,
    );
    if (!mounted) return;
    final saved = CustomFieldOptions.instance
        .of(_optionService, _historyField, guest: widget.isGuest)
        .firstWhere((o) => o.toLowerCase() == lower, orElse: () => text);
    setState(() => _customHistory.add(saved));
  }

  Future<void> _pickLmp() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _lmp ?? now,
      firstDate: now.subtract(const Duration(days: 300)),
      lastDate: now,
    );
    if (picked != null) setState(() => _lmp = picked);
  }

  Future<void> _addNewComplaint() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _AddObgynComplaintDialog(isArabic: _ar),
    );
    if (!mounted || value == null || value.trim().isEmpty) return;
    final text = value.trim();
    for (final complaint in _complaintsByVisit[_visit]) {
      if (tr(complaint.$2, complaint.$3).toLowerCase() == text.toLowerCase()) {
        setState(() {
          _manualComplaint = false;
          _selectedComplaint = complaint.$1;
        });
        return;
      }
    }

    final field = _complaintOptionFields[_visit];
    await CustomFieldOptions.instance.add(
      _optionService,
      field,
      text,
      guest: widget.isGuest,
    );
    if (!mounted) return;
    final options = CustomFieldOptions.instance.of(
      _optionService,
      field,
      guest: widget.isGuest,
    );
    final index = options.indexWhere(
      (option) => option.toLowerCase() == text.toLowerCase(),
    );
    if (index < 0) {
      throw StateError('Added OB/GYN complaint was not available');
    }
    setState(() {
      _manualComplaint = false;
      _selectedComplaint = 'custom:$index';
    });
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _ar ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFFBF5F8),
        appBar: AppBar(
          foregroundColor: Colors.white,
          elevation: 0,
          backgroundColor: _roseDark,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_roseDark, _rose],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
            ),
          ),
          title: Text(
            tr('ملف مريضة جديدة', 'New patient'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        bottomNavigationBar: _saveBar(),
        body: AbsorbPointer(
          absorbing: _saving,
          child: Form(
            key: _formKey,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    _hero(),
                    const SizedBox(height: 16),
                    _section(
                      Icons.badge_outlined,
                      tr('البيانات الشخصية', 'Personal information'),
                      [
                        _field(
                          _name,
                          tr('الاسم', 'Name'),
                          Icons.person_outline,
                          required: true,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _field(
                                _age,
                                tr('العمر', 'Age'),
                                Icons.cake_outlined,
                                keyboard: TextInputType.number,
                                maxLength: 2,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: _field(
                                _phone,
                                tr('رقم الهاتف', 'Phone number'),
                                Icons.phone_outlined,
                                keyboard: TextInputType.phone,
                                onChanged: _phoneChanged,
                              ),
                            ),
                          ],
                        ),
                        _field(
                          _whatsapp,
                          tr('رقم واتساب', 'WhatsApp number'),
                          Icons.chat_outlined,
                          keyboard: TextInputType.phone,
                          onChanged: _whatsappChanged,
                        ),
                        CheckboxListTile(
                          key: const Key('obgyn-same-whatsapp'),
                          contentPadding: EdgeInsets.zero,
                          value: _sameWhatsappAsPhone,
                          onChanged: (value) => setState(() {
                            _sameWhatsappAsPhone = value ?? false;
                            if (_sameWhatsappAsPhone) {
                              _whatsapp.text = _phone.text;
                            }
                          }),
                          title: Text(
                            tr(
                              'رقم واتساب هو نفس رقم الهاتف',
                              'WhatsApp is the same as phone',
                            ),
                          ),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                        _field(
                          _address,
                          tr('العنوان', 'Address'),
                          Icons.location_on_outlined,
                        ),
                        _caption(tr('فصيلة الدم', 'Blood group')),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final g in _bloodGroups)
                              _pill(
                                g,
                                selected: _bloodGroup == g,
                                onTap: () => setState(
                                  () => _bloodGroup = _bloodGroup == g ? '' : g,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _caption(tr('فصيلة دم الأب', 'Father blood group')),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final g in _bloodGroups)
                              _pill(
                                g,
                                selected: _fatherBloodGroup == g,
                                onTap: () => setState(
                                  () => _fatherBloodGroup =
                                      _fatherBloodGroup == g ? '' : g,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    _section(
                      Icons.confirmation_number_outlined,
                      tr('بيانات الزيارة والدور', 'Visit type and queue'),
                      [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: const ValueKey('obgyn-visit-kind'),
                                initialValue: _visitKind,
                                isExpanded: true,
                                decoration: _decoration(
                                  tr('نوع الزيارة', 'Visit type'),
                                  Icons.medical_services_outlined,
                                ),
                                items: [
                                  for (final (value, ar, en) in _visitKinds)
                                    DropdownMenuItem(
                                      value: value,
                                      child: Text(
                                        tr(ar, en),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _visitKind = value);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                key: const ValueKey('obgyn-queue-number'),
                                controller: _queueNumber,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: _decoration(
                                  tr('رقم الدور', 'Queue number'),
                                  Icons.format_list_numbered_rounded,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    _section(
                      Icons.event_note_outlined,
                      tr('سبب الزيارة', 'Reason for visit'),
                      [
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (var i = 0; i < _visitTypes.length; i++)
                              _visitTile(i),
                          ],
                        ),
                        _complaintPicker(),
                      ],
                    ),
                    _section(
                      Icons.pregnant_woman_rounded,
                      tr('التاريخ التوليدي', 'Obstetric history'),
                      [
                        Row(
                          children: [
                            Expanded(
                              child: _counter(
                                tr('حمل', 'Gravida'),
                                'G',
                                _gravida,
                                (v) => setState(() => _gravida = v),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _counter(
                                tr('ولادة', 'Para'),
                                'P',
                                _para,
                                (v) => setState(() => _para = v),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _counter(
                                tr('إجهاض', 'Abortion'),
                                'A',
                                _abortions,
                                (v) => setState(() => _abortions = v),
                              ),
                            ),
                          ],
                        ),
                        if (_pregnant)
                          InkWell(
                            onTap: _pickLmp,
                            borderRadius: BorderRadius.circular(14),
                            child: InputDecorator(
                              decoration: _decoration(
                                tr(
                                  'تاريخ آخر دورة (LMP)',
                                  'Last menstrual period (LMP)',
                                ),
                                Icons.calendar_month_outlined,
                              ),
                              child: Text(
                                _lmp == null
                                    ? tr('اختر التاريخ', 'Select date')
                                    : _date(_lmp!),
                                style: TextStyle(
                                  color: _lmp == null ? _muted : _ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (_pregnant)
                      _section(
                        Icons.child_friendly_outlined,
                        tr('متابعة الحمل', 'Antenatal card'),
                        [
                          Row(
                            children: [
                              Expanded(
                                child: _field(
                                  _fundal,
                                  tr('ارتفاع الرحم (سم)', 'Fundal height (cm)'),
                                  Icons.straighten_rounded,
                                  keyboard:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  maxLength: 4,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _field(
                                  _fhr,
                                  tr('نبض الجنين', 'Fetal heart rate'),
                                  Icons.monitor_heart_outlined,
                                  keyboard: TextInputType.number,
                                  maxLength: 3,
                                ),
                              ),
                            ],
                          ),
                          _choice(
                            tr('وضع الجنين', 'Presentation'),
                            _presentation,
                            obgynPresentations,
                            Icons.child_care_rounded,
                            (v) => setState(() => _presentation = v),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _choice(
                                  tr('وذمة', 'Edema'),
                                  _edema,
                                  obgynEdemaOptions,
                                  Icons.water_drop_outlined,
                                  (v) => setState(() => _edema = v),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _choice(
                                  tr('بروتين البول', 'Urine protein'),
                                  _protein,
                                  obgynProteinOptions,
                                  Icons.science_outlined,
                                  (v) => setState(() => _protein = v),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    _section(
                      Icons.monitor_heart_outlined,
                      tr('العلامات الحيوية', 'Vitals'),
                      [
                        _bloodPressureField(),
                        Row(
                          children: [
                            Expanded(
                              child: _field(
                                _weight,
                                tr('الوزن (كجم)', 'Weight (kg)'),
                                Icons.monitor_weight_outlined,
                                keyboard: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                maxLength: 5,
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _field(
                                _hemoglobin,
                                tr('الهيموجلوبين', 'Hemoglobin'),
                                Icons.bloodtype_outlined,
                                keyboard: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                maxLength: 4,
                              ),
                            ),
                          ],
                        ),
                        _field(
                          _height,
                          tr('الطول (سم)', 'Height (cm)'),
                          Icons.height_rounded,
                          keyboard: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          maxLength: 5,
                          onChanged: (_) => setState(() {}),
                        ),
                        if (calculateBodyMassIndex(
                              weight: _weight.text.replaceAll(',', '.'),
                              height: _height.text.replaceAll(',', '.'),
                            )
                            case final bmi?)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '${tr('مؤشر كتلة الجسم (حسب الوزن الحالي)', 'BMI (current weight)')}: ${bmi.toStringAsFixed(1)}',
                              key: const Key('obgyn-bmi'),
                              style: const TextStyle(
                                color: _roseDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    _section(
                      Icons.history_edu_outlined,
                      tr('التاريخ المرضي', 'Medical history'),
                      [
                        if (_optionsLoading) const LinearProgressIndicator(),
                        if (_optionsError != null)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr(
                                  'تعذر تحميل الاقتراحات المحفوظة.',
                                  'Could not load saved suggestions.',
                                ),
                                style: const TextStyle(color: Colors.red),
                              ),
                              TextButton(
                                onPressed: _loadOptions,
                                child: Text(tr('إعادة المحاولة', 'Retry')),
                              ),
                            ],
                          ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (var i = 0; i < _historyItems.length; i++)
                              _pill(
                                tr(_historyItems[i].$1, _historyItems[i].$2),
                                selected: _history.contains(i),
                                onTap: () => setState(
                                  () => _history.contains(i)
                                      ? _history.remove(i)
                                      : _history.add(i),
                                ),
                              ),
                            for (final item in CustomFieldOptions.instance.of(
                              _optionService,
                              _historyField,
                              guest: widget.isGuest,
                            ))
                              _pill(
                                item,
                                selected: _customHistory.contains(item),
                                onTap: () => setState(
                                  () => _customHistory.contains(item)
                                      ? _customHistory.remove(item)
                                      : _customHistory.add(item),
                                ),
                              ),
                            Tooltip(
                              message: tr('إضافة عنصر جديد', 'Add new item'),
                              child: InkWell(
                                onTap: _addHistoryItem,
                                customBorder: const CircleBorder(),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _rose.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _rose.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.add_rounded,
                                    color: _rose,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        _suggestField(
                          _drugHistory,
                          _drugFocus,
                          _drugField,
                          tr('التاريخ الدوائي', 'Drug history'),
                          Icons.medication_outlined,
                        ),
                        _operativePicker(),
                        if (_selectedOperativeItems.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final operation in _selectedOperativeItems)
                                InputChip(
                                  label: Text(operation),
                                  onDeleted: _saving
                                      ? null
                                      : () => _removeOperation(operation),
                                ),
                            ],
                          ),
                        _field(
                          _notes,
                          tr('ملاحظات إضافية', 'Additional notes'),
                          Icons.edit_note_rounded,
                          lines: 3,
                        ),
                      ],
                    ),
                    _section(
                      Icons.medical_information_outlined,
                      tr('صور الفحوصات الطبية', 'Medical examination images'),
                      [
                        _attachButton(
                          tr(
                            'إرفاق صور الفحوصات الطبية',
                            'Attach medical examination images',
                          ),
                          _photos,
                          forScan: false,
                        ),
                      ],
                    ),
                    _section(
                      Icons.event_available_outlined,
                      tr('موعد الزيارة القادمة', 'Next visit'),
                      [
                        InkWell(
                          onTap: _pickNextVisit,
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration:
                                _decoration(
                                  tr(
                                    'تاريخ الزيارة القادمة',
                                    'Next visit date',
                                  ),
                                  Icons.calendar_month_outlined,
                                ).copyWith(
                                  suffixIcon: _nextVisit == null
                                      ? null
                                      : IconButton(
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                          onPressed: () =>
                                              setState(() => _nextVisit = null),
                                        ),
                                ),
                            child: Text(
                              _nextVisit == null
                                  ? tr('اختر التاريخ', 'Select date')
                                  : _date(_nextVisit!),
                              style: TextStyle(
                                color: _nextVisit == null ? _muted : _ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    _section(
                      Icons.graphic_eq_rounded,
                      tr('تقرير السونار', 'Ultrasound report'),
                      [
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: _rose,
                          title: Text(
                            tr('إضافة تقرير سونار', 'Add an ultrasound scan'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          value: _addScan,
                          onChanged: (v) => setState(() => _addScan = v),
                        ),
                        if (_addScan) ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: _importUltrasound,
                                icon: const Icon(
                                  Icons.document_scanner_outlined,
                                ),
                                label: Text(
                                  tr(
                                    'استيراد من صورة أو جهاز',
                                    'Import from image or device',
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: _scanDate,
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(2100),
                                  );
                                  if (picked != null && mounted) {
                                    setState(() {
                                      _scanDate = picked;
                                      _scanGestationalDays = _gestationalDaysAt(
                                        _lmp,
                                        picked,
                                      );
                                    });
                                  }
                                },
                                icon: const Icon(Icons.calendar_month_outlined),
                                label: Text(
                                  '${tr('تاريخ الفحص', 'Scan date')}: ${_date(_scanDate)}',
                                ),
                              ),
                            ],
                          ),
                          if (_scanGestationalDays != null ||
                              _gestationalDaysAt(_lmp, _scanDate) != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '${tr('عمر الحمل المستخرج', 'Gestational age')}: '
                                '${formatGestationalDays(_scanGestationalDays ?? _gestationalDaysAt(_lmp, _scanDate)!)}',
                                style: const TextStyle(
                                  color: _rose,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          _numberPair(_bpd, 'BPD (mm)', _hc, 'HC (mm)'),
                          _numberPair(_ac, 'AC (mm)', _fl, 'FL (mm)'),
                          _numberPair(
                            _efw,
                            tr('وزن الجنين EFW (g)', 'EFW (g)'),
                            _afi,
                            'AFI (cm)',
                          ),
                          _field(
                            _placenta,
                            tr('المشيمة', 'Placenta'),
                            Icons.circle_outlined,
                          ),
                          _field(
                            _findings,
                            tr('نتائج الفحص', 'Findings'),
                            Icons.edit_note_rounded,
                            lines: 2,
                          ),
                          _attachButton(
                            tr('إرفاق صور السونار', 'Attach scan images'),
                            _scanFiles,
                            forScan: true,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    final preview = _pregnant && _lmp != null
        ? ClinicPatient(name: '', pregnant: true, lmp: _lmp)
        : null;
    final age = preview?.gestationalAge();
    final edd = preview?.edd;
    String trimester() {
      final weeks = age?.$1 ?? 0;
      if (weeks < 14) return tr('الثلث الأول', '1st trimester');
      if (weeks < 28) return tr('الثلث الثاني', '2nd trimester');
      return tr('الثلث الثالث', '3rd trimester');
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [_roseDark, _rose, Color(0xFFF08AB0)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40D6457F),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.pregnant_woman_rounded,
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
                  'Obstetrics & Gynecology',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Text(
                  'عيادة النسا والتوليد',
                  style: TextStyle(color: Color(0xFFFFE3EE), fontSize: 12),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _heroChip(
                      Icons.timelapse_rounded,
                      age == null
                          ? tr('عمر الحمل: —', 'Gestation: —')
                          : tr(
                              '${age.$1} أسبوع + ${age.$2} يوم',
                              '${age.$1}w + ${age.$2}d',
                            ),
                    ),
                    _heroChip(
                      Icons.event_available_outlined,
                      edd == null
                          ? tr('الولادة المتوقعة: —', 'EDD: —')
                          : '${tr('الولادة المتوقعة', 'EDD')}: ${_date(edd)}',
                    ),
                    if (age != null)
                      _heroChip(Icons.layers_outlined, trimester()),
                  ],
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
      color: Colors.white.withValues(alpha: 0.2),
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
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3E1E9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F9B2C62),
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
                  color: _rose.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: _rose, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  softWrap: true,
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

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    counterText: '',
    prefixIcon: Icon(icon, size: 20, color: _rose),
    filled: true,
    fillColor: const Color(0xFFFFF9FB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFEBD3DD)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFEBD3DD)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _rose, width: 1.6),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    int lines = 1,
    int? maxLength,
    bool required = false,
    String? hint,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    FocusNode? focusNode,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      keyboardType: keyboard,
      minLines: lines,
      maxLines: lines,
      maxLength: maxLength,
      inputFormatters:
          inputFormatters ??
          (keyboard == TextInputType.number
              ? [FilteringTextInputFormatter.digitsOnly]
              : null),
      decoration: _decoration(
        required ? '$label *' : label,
        icon,
      ).copyWith(hintText: hint),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty)
                ? tr('هذا الحقل مطلوب', 'This field is required')
                : null
          : null,
    );
  }

  Widget _choice(
    String label,
    String? value,
    List<String> options,
    IconData icon,
    ValueChanged<String?> onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: _decoration(label, icon),
    items: [
      for (final option in options)
        DropdownMenuItem(value: option, child: Text(option)),
    ],
    onChanged: onChanged,
  );

  Widget _numberPair(
    TextEditingController first,
    String firstLabel,
    TextEditingController second,
    String secondLabel,
  ) => Row(
    children: [
      Expanded(
        child: _field(
          first,
          firstLabel,
          Icons.straighten_rounded,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          maxLength: 6,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _field(
          second,
          secondLabel,
          Icons.straighten_rounded,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          maxLength: 6,
        ),
      ),
    ],
  );

  Widget _attachButton(
    String label,
    List<XFile> files, {
    required bool forScan,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OutlinedButton.icon(
        onPressed: () => _pickImages(forScan: forScan),
        icon: const Icon(Icons.add_photo_alternate_rounded),
        label: Text(label),
      ),
      if (files.isNotEmpty) ...[
        const SizedBox(height: 8),
        PhotoSelectionGallery(
          files: files,
          onRemove: (index) => setState(() {
            final updated = [...files]..removeAt(index);
            if (forScan) {
              _scanFiles = updated;
            } else {
              _photos = updated;
            }
          }),
        ),
      ],
    ],
  );

  Widget _bloodPressureField() => SplitBloodPressureField(
    systolic: _systolic,
    diastolic: _diastolic,
    isArabic: _ar,
    systolicKey: const Key('obgyn-bp-systolic'),
    diastolicKey: const Key('obgyn-bp-diastolic'),
    decoration: _decoration(
      tr('ضغط الدم (mmHg)', 'Blood pressure (mmHg)'),
      Icons.monitor_heart_outlined,
    ),
  );

  Widget _operativePicker() {
    final options = CustomFieldOptions.instance
        .of(_optionService, _operativeField, guest: widget.isGuest)
        .where(
          (item) => !_operativeItems.any(
            (preset) =>
                preset.$1.toLowerCase() == item.toLowerCase() ||
                preset.$2.toLowerCase() == item.toLowerCase(),
          ),
        )
        .toList();
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            key: ValueKey('obgyn-operative-picker-$_operativePickerVersion'),
            initialValue: null,
            isExpanded: true,
            decoration: _decoration(
              tr('اختيار عملية جراحية', 'Select a surgery'),
              Icons.medical_services_outlined,
            ),
            items: [
              for (var index = 0; index < _operativeItems.length; index++)
                DropdownMenuItem(
                  value: 'preset:$index',
                  child: Text(
                    tr(_operativeItems[index].$1, _operativeItems[index].$2),
                  ),
                ),
              for (var index = 0; index < options.length; index++)
                DropdownMenuItem(
                  value: 'custom:$index',
                  child: Text(options[index]),
                ),
            ],
            onChanged: _saving
                ? null
                : (value) {
                    if (value != null && value.startsWith('preset:')) {
                      final index = int.parse(
                        value.substring('preset:'.length),
                      );
                      _appendOperation(
                        tr(
                          _operativeItems[index].$1,
                          _operativeItems[index].$2,
                        ),
                      );
                    } else if (value != null && value.startsWith('custom:')) {
                      final index = int.parse(
                        value.substring('custom:'.length),
                      );
                      _appendOperation(options[index]);
                    }
                  },
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: tr('إضافة عملية جراحية', 'Add a surgery'),
          child: InkWell(
            key: const ValueKey('obgyn-operative-add'),
            onTap: _saving ? null : _addOperativeItem,
            customBorder: const CircleBorder(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _rose.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(color: _rose.withValues(alpha: 0.5)),
              ),
              child: const Icon(Icons.add_rounded, color: _rose, size: 22),
            ),
          ),
        ),
      ],
    );
  }

  /// A multi-line field that suggests previously saved items while typing.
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
      displayStringForOption: (option) =>
          _applySuggestion(controller.value, option),
      optionsBuilder: (value) {
        final token = _currentToken(value).toLowerCase();
        if (token.isEmpty) return const Iterable<String>.empty();
        final matches = CustomFieldOptions.instance
            .of(_optionService, field, guest: widget.isGuest)
            .where((o) {
              final lower = o.toLowerCase();
              return lower != token && lower.contains(token);
            })
            .toList();
        matches.sort((a, b) {
          final aStarts = a.toLowerCase().startsWith(token) ? 0 : 1;
          final bStarts = b.toLowerCase().startsWith(token) ? 0 : 1;
          return aStarts.compareTo(bStarts);
        });
        return matches;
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
                      color: _rose,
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

  Widget _caption(String text) => Text(
    text,
    style: const TextStyle(
      color: _muted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
    ),
  );

  Widget _complaintPicker() {
    final customComplaints = _customComplaints;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey(
            'complaint-$_visit-${_selectedComplaint ?? (_manualComplaint ? 'manual' : 'none')}',
          ),
          initialValue: _manualComplaint
              ? _manualComplaintValue
              : _selectedComplaint,
          isExpanded: true,
          decoration: _decoration(
            tr('الشكوى الرئيسية', 'Chief complaint'),
            Icons.notes_rounded,
          ),
          items: [
            for (final complaint in _complaintsByVisit[_visit])
              DropdownMenuItem(
                value: complaint.$1,
                child: Text(
                  tr(complaint.$2, complaint.$3),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            for (var index = 0; index < customComplaints.length; index++)
              DropdownMenuItem(
                value: 'custom:$index',
                child: Text(
                  customComplaints[index],
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            DropdownMenuItem(
              value: _manualComplaintValue,
              child: Text(
                tr('كتابة شكوى يدويًا', 'Enter a complaint manually'),
              ),
            ),
            DropdownMenuItem(
              value: _addComplaintValue,
              child: Row(
                children: [
                  const Icon(
                    Icons.add_circle_outline_rounded,
                    color: _roseDark,
                  ),
                  const SizedBox(width: 8),
                  Text(tr('إضافة شكوى جديدة', 'Add new complaint')),
                ],
              ),
            ),
          ],
          onChanged: (value) {
            if (value == _addComplaintValue) {
              _addNewComplaint();
              return;
            }
            setState(() {
              _manualComplaint = value == _manualComplaintValue;
              _selectedComplaint = _manualComplaint ? null : value;
              if (!_manualComplaint) _complaint.clear();
            });
          },
        ),
        if (_manualComplaint) ...[
          const SizedBox(height: 12),
          _field(
            _complaint,
            tr('اكتب الشكوى', 'Enter complaint'),
            Icons.edit_note_rounded,
            lines: 2,
          ),
        ],
        ComplaintDetailsFields(
          controller: _complaintDetails,
          isArabic: _ar,
          color: _rose,
        ),
      ],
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
          color: selected ? _rose : const Color(0xFFFFF1F6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? _rose : const Color(0xFFF3CCDB)),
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
                color: selected ? Colors.white : _roseDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _visitTile(int index) {
    final (icon, ar, en) = _visitTypes[index];
    final selected = _visit == index;
    return InkWell(
      onTap: () => setState(() {
        _visit = index;
        if (!_manualComplaint) _selectedComplaint = null;
      }),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 150,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(colors: [_roseDark, _rose])
              : null,
          color: selected ? null : const Color(0xFFFFF9FB),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? _rose : const Color(0xFFEBD3DD)),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? Colors.white : _rose, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    en,
                    style: TextStyle(
                      color: selected ? Colors.white : _ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    ar,
                    style: TextStyle(
                      color: selected ? const Color(0xFFFFE3EE) : _muted,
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

  Widget _counter(
    String label,
    String letter,
    int value,
    ValueChanged<int> onChanged,
  ) {
    Widget button(IconData icon, VoidCallback? onTap) => InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onTap == null ? const Color(0xFFF1E6EB) : _rose,
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEBD3DD)),
      ),
      child: Column(
        children: [
          Text(
            letter,
            style: const TextStyle(
              color: _rose,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                button(
                  Icons.remove,
                  value > 0 ? () => onChanged(value - 1) : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '$value',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                button(
                  Icons.add,
                  value < 20 ? () => onChanged(value + 1) : null,
                ),
              ],
            ),
          ),
        ],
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
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _roseDark,
                    side: const BorderSide(color: Color(0xFFF3CCDB)),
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
                    gradient: const LinearGradient(colors: [_roseDark, _rose]),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55D6457F),
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _saving ? null : _save,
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
                                _saving
                                    ? tr('جارٍ الحفظ...', 'Saving...')
                                    : tr(
                                        'حفظ ملف المريضة',
                                        'Save patient file',
                                      ),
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

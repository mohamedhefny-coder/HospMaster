import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hospmaster/surgery/custom_field_options.dart';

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
    this.bloodGroup = '',
    this.visitType = '',
    this.complaint = '',
    this.gravida = 0,
    this.para = 0,
    this.abortions = 0,
    this.pregnant = false,
    this.lmp,
    this.bp = '',
    this.weight = '',
    this.hemoglobin = '',
    this.history = const [],
    this.drugHistory = '',
    this.operativeHistory = '',
    this.notes = '',
    this.images = const [],
  }) : createdAt = createdAt ?? DateTime.now();

  final String? id;
  final String name;
  final DateTime createdAt;
  final String age;
  final String phone;
  final String bloodGroup;
  final String visitType;
  final String complaint;
  final int gravida;
  final int para;
  final int abortions;
  final bool pregnant;
  final DateTime? lmp;
  final String bp;
  final String weight;
  final String hemoglobin;
  final List<String> history;
  final String drugHistory;
  final String operativeHistory;
  final String notes;

  /// Storage paths of the photos attached to the patient file.
  final List<String> images;

  DateTime? get edd => lmp?.add(const Duration(days: 280));

  ClinicPatient withImages(List<String> images) => ClinicPatient(
    name: name,
    id: id,
    createdAt: createdAt,
    age: age,
    phone: phone,
    bloodGroup: bloodGroup,
    visitType: visitType,
    complaint: complaint,
    gravida: gravida,
    para: para,
    abortions: abortions,
    pregnant: pregnant,
    lmp: lmp,
    bp: bp,
    weight: weight,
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
      bloodGroup: json['blood_group'] as String? ?? '',
      visitType: json['visit_type'] as String? ?? '',
      complaint: json['complaint'] as String? ?? '',
      gravida: (json['gravida'] as num?)?.toInt() ?? 0,
      para: (json['para'] as num?)?.toInt() ?? 0,
      abortions: (json['abortions'] as num?)?.toInt() ?? 0,
      pregnant: json['pregnant'] as bool? ?? false,
      lmp: rawLmp is String ? DateTime.tryParse(rawLmp) : null,
      bp: json['bp'] as String? ?? '',
      weight: json['weight'] as String? ?? '',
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
    'blood_group': bloodGroup,
    'visit_type': visitType,
    'complaint': complaint,
    'gravida': gravida,
    'para': para,
    'abortions': abortions,
    'pregnant': pregnant,
    'lmp': lmp?.toIso8601String().split('T').first,
    'bp': bp,
    'weight': weight,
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
    final days = (now ?? DateTime.now()).difference(start).inDays;
    if (days < 0) return null;
    return (days ~/ 7, days % 7);
  }
}

class _AddObgynComplaintDialog extends StatefulWidget {
  const _AddObgynComplaintDialog();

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
    return AlertDialog(
      title: const Text('Add new complaint'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(
          labelText: 'Complaint',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}

/// Full-screen intake form for a new Obstetrics & Gynecology patient.
/// Pops with a [ClinicPatient] when saved.
class ObgynPatientFormPage extends StatefulWidget {
  const ObgynPatientFormPage({super.key, this.isArabic = false});

  final bool isArabic;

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

  static const _manualComplaintValue = '__manual_complaint__';
  static const _addComplaintValue = '__add_complaint__';
  static const _complaintOptionFields = [
    'obgyn_antenatal_complaints',
    'obgyn_gynecology_complaints',
    'obgyn_postnatal_complaints',
    'obgyn_fertility_complaints',
  ];
  static const _complaintsByVisit = <List<(String, String)>>[
    [
      ('antenatal_followup', 'Routine antenatal follow-up'),
      ('reduced_movement', 'Reduced fetal movement'),
      ('pregnancy_bleeding', 'Bleeding during pregnancy'),
      ('pregnancy_pain', 'Lower abdominal pain during pregnancy'),
      ('fluid_leakage', 'Leakage of fluid'),
      ('contractions', 'Contractions'),
      ('preeclampsia_symptoms', 'Headache or visual changes'),
      ('severe_vomiting', 'Severe nausea or vomiting'),
    ],
    [
      ('pelvic_pain', 'Pelvic pain'),
      ('abnormal_bleeding', 'Abnormal uterine bleeding'),
      ('irregular_periods', 'Irregular periods'),
      ('amenorrhea', 'Missed periods'),
      ('painful_periods', 'Painful periods'),
      ('vaginal_discharge', 'Vaginal discharge or itching'),
      ('urinary_symptoms', 'Urinary symptoms'),
      ('contraception', 'Family planning consultation'),
    ],
    [
      ('postnatal_followup', 'Routine postnatal follow-up'),
      ('postpartum_bleeding', 'Postpartum bleeding'),
      ('postpartum_fever', 'Fever after delivery'),
      ('wound_pain', 'Delivery or C-section wound pain'),
      ('breastfeeding', 'Breastfeeding difficulties'),
      ('postpartum_mood', 'Postpartum mood concerns'),
    ],
    [
      ('fertility_evaluation', 'Fertility evaluation'),
      ('ovulation_followup', 'Ovulation monitoring'),
      ('recurrent_miscarriage', 'Recurrent miscarriage'),
      ('fertility_treatment', 'Fertility treatment follow-up'),
      ('irregular_periods', 'Irregular periods'),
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

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _phone = TextEditingController();
  final _complaint = TextEditingController();
  final _bloodPressure = TextEditingController();
  final _weight = TextEditingController();
  final _hemoglobin = TextEditingController();
  final _drugHistory = TextEditingController();
  final _operativeHistory = TextEditingController();
  final _notes = TextEditingController();

  String _bloodGroup = '';
  int _visit = 0;
  int _gravida = 0;
  int _para = 0;
  int _abortions = 0;
  bool _pregnant = false;
  bool _manualComplaint = false;
  String? _selectedComplaint;
  DateTime? _lmp;
  final Set<int> _history = {};

  bool get _ar => widget.isArabic;
  String tr(String ar, String en) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    CustomFieldOptions.instance.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _age,
      _phone,
      _complaint,
      _bloodPressure,
      _weight,
      _hemoglobin,
      _drugHistory,
      _operativeHistory,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  ClinicPatient _build() => ClinicPatient(
    name: _name.text.trim(),
    age: _age.text.trim(),
    phone: _phone.text.trim(),
    bloodGroup: _bloodGroup,
    visitType: _visitTypes[_visit].$3,
    complaint: _complaintValue,
    gravida: _gravida,
    para: _para,
    abortions: _abortions,
    pregnant: _pregnant,
    lmp: _pregnant ? _lmp : null,
    bp: _bloodPressure.text.trim(),
    weight: _weight.text.trim(),
    hemoglobin: _hemoglobin.text.trim(),
    history: [for (final i in _history.toList()..sort()) _historyItems[i].$2],
    drugHistory: _drugHistory.text.trim(),
    operativeHistory: _operativeHistory.text.trim(),
    notes: _notes.text.trim(),
  );

  String get _complaintValue {
    if (_manualComplaint) return _complaint.text.trim();
    for (final complaint in _complaintsByVisit[_visit]) {
      if (complaint.$1 == _selectedComplaint) {
        return complaint.$2;
      }
    }
    if (_selectedComplaint case final selected?
        when selected.startsWith('custom:')) {
      final index = int.tryParse(selected.substring('custom:'.length));
      final options = _customComplaints;
      if (index != null && index >= 0 && index < options.length) {
        return options[index];
      }
    }
    return '';
  }

  List<String> get _customComplaints =>
      CustomFieldOptions.instance.of(_complaintOptionFields[_visit]);

  void _save() {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('أدخل اسم المريضة', 'Enter patient name'))),
      );
      return;
    }
    Navigator.of(context).pop(_build());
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
      builder: (_) => const _AddObgynComplaintDialog(),
    );
    if (!mounted || value == null || value.trim().isEmpty) return;
    final text = value.trim();
    for (final complaint in _complaintsByVisit[_visit]) {
      if (complaint.$2.toLowerCase() == text.toLowerCase()) {
        setState(() {
          _manualComplaint = false;
          _selectedComplaint = complaint.$1;
        });
        return;
      }
    }

    final field = _complaintOptionFields[_visit];
    await CustomFieldOptions.instance.add(field, text);
    if (!mounted) return;
    final options = CustomFieldOptions.instance.of(field);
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
          title: const Text(
            'New patient  ·  ملف مريضة جديدة',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
                  _section(
                    Icons.badge_outlined,
                    'Personal information · البيانات الشخصية',
                    [
                      _field(
                        _name,
                        tr('اسم المريضة', 'Patient name'),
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
                            ),
                          ),
                        ],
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
                    ],
                  ),
                  _section(
                    Icons.event_note_outlined,
                    'Reason for visit · سبب الزيارة',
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
                    'Obstetric history · التاريخ التوليدي',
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
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: _rose,
                        title: Text(
                          tr('حامل حالياً', 'Currently pregnant'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        value: _pregnant,
                        onChanged: (v) => setState(() => _pregnant = v),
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
                  _section(
                    Icons.monitor_heart_outlined,
                    'Vitals · العلامات الحيوية',
                    [
                      _field(
                        _bloodPressure,
                        'Blood pressure (systolic/diastolic)',
                        Icons.monitor_heart_outlined,
                        keyboard: TextInputType.text,
                        hint: 'e.g. 120/80',
                        inputFormatters: [
                          TextInputFormatter.withFunction((oldValue, newValue) {
                            return RegExp(
                                  r'^\d{0,3}(?:/\d{0,3})?$',
                                ).hasMatch(newValue.text)
                                ? newValue
                                : oldValue;
                          }),
                        ],
                      ),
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
                    ],
                  ),
                  _section(
                    Icons.history_edu_outlined,
                    'Medical history · التاريخ المرضي',
                    [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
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
                        ],
                      ),
                      _field(
                        _drugHistory,
                        tr('التاريخ الدوائي', 'Drug history'),
                        Icons.medication_outlined,
                        lines: 2,
                      ),
                      _field(
                        _operativeHistory,
                        tr('التاريخ الجراحي', 'Operative history'),
                        Icons.medical_services_outlined,
                        lines: 2,
                      ),
                      _field(
                        _notes,
                        tr('ملاحظات إضافية', 'Additional notes'),
                        Icons.edit_note_rounded,
                        lines: 3,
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
  }) {
    return TextFormField(
      controller: controller,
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
          decoration: _decoration('Chief complaint', Icons.notes_rounded),
          items: [
            for (final complaint in _complaintsByVisit[_visit])
              DropdownMenuItem(
                value: complaint.$1,
                child: Text(complaint.$2, overflow: TextOverflow.ellipsis),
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
              child: const Text('Enter a complaint manually'),
            ),
            const DropdownMenuItem(
              value: _addComplaintValue,
              child: Row(
                children: [
                  Icon(Icons.add_circle_outline_rounded, color: _roseDark),
                  SizedBox(width: 8),
                  Text('Add new complaint'),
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
            'Enter complaint',
            Icons.edit_note_rounded,
            lines: 2,
          ),
        ],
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              button(
                Icons.remove,
                value > 0 ? () => onChanged(value - 1) : null,
              ),
              Text(
                '$value',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              button(Icons.add, value < 20 ? () => onChanged(value + 1) : null),
            ],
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
                  onPressed: () => Navigator.of(context).pop(),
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
                                tr('حفظ ملف المريضة', 'Save patient file'),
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

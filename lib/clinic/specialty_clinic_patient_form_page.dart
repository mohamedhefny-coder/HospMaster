import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum SpecialtyClinicType { bariatricSurgery, internalMedicine, nutrition }

class SpecialtyClinicPatient {
  const SpecialtyClinicPatient({
    required this.type,
    required this.name,
    this.phone = '',
    this.birthDate,
    this.sex = '',
    this.complaint = '',
    this.duration = '',
    this.weight = '',
    this.height = '',
    this.waist = '',
    this.bloodPressure = '',
    this.pulse = '',
    this.temperature = '',
    this.oxygenSaturation = '',
    this.bloodGlucose = '',
    this.conditions = const [],
    this.medicalHistory = '',
    this.allergies = '',
    this.medications = '',
    this.previousWeightTreatments = '',
    this.dietHistory = '',
    this.activity = '',
    this.goal = '',
    this.assessment = '',
    this.plan = '',
    this.followUpDate,
  });

  final SpecialtyClinicType type;
  final String name;
  final String phone;
  final DateTime? birthDate;
  final String sex;
  final String complaint;
  final String duration;
  final String weight;
  final String height;
  final String waist;
  final String bloodPressure;
  final String pulse;
  final String temperature;
  final String oxygenSaturation;
  final String bloodGlucose;
  final List<String> conditions;
  final String medicalHistory;
  final String allergies;
  final String medications;
  final String previousWeightTreatments;
  final String dietHistory;
  final String activity;
  final String goal;
  final String assessment;
  final String plan;
  final DateTime? followUpDate;
}

class SpecialtyClinicPatientFormPage extends StatefulWidget {
  const SpecialtyClinicPatientFormPage({
    super.key,
    required this.type,
    this.isArabic = true,
    this.clinicName,
  });

  final SpecialtyClinicType type;
  final bool isArabic;
  final String? clinicName;

  @override
  State<SpecialtyClinicPatientFormPage> createState() =>
      _SpecialtyClinicPatientFormPageState();
}

class _SpecialtyClinicPatientFormPageState
    extends State<SpecialtyClinicPatientFormPage> {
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
  };

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _complaint = TextEditingController();
  final _duration = TextEditingController();
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _waist = TextEditingController();
  final _bloodPressure = TextEditingController();
  final _pulse = TextEditingController();
  final _temperature = TextEditingController();
  final _oxygenSaturation = TextEditingController();
  final _bloodGlucose = TextEditingController();
  final _medicalHistory = TextEditingController();
  final _allergies = TextEditingController();
  final _medications = TextEditingController();
  final _previousWeightTreatments = TextEditingController();
  final _dietHistory = TextEditingController();
  final _activity = TextEditingController();
  final _goal = TextEditingController();
  final _assessment = TextEditingController();
  final _plan = TextEditingController();

  final Set<int> _selectedConditions = {};
  DateTime? _birthDate;
  DateTime? _followUpDate;
  String? _sex;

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
  };

  Color get _accent => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => const Color(0xFF7044B8),
    SpecialtyClinicType.internalMedicine => const Color(0xFF147D72),
    SpecialtyClinicType.nutrition => const Color(0xFF4A8B42),
  };

  Color get _accentDark => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => const Color(0xFF4E2C87),
    SpecialtyClinicType.internalMedicine => const Color(0xFF075C56),
    SpecialtyClinicType.nutrition => const Color(0xFF326D32),
  };

  IconData get _icon => switch (widget.type) {
    SpecialtyClinicType.bariatricSurgery => Icons.monitor_weight_outlined,
    SpecialtyClinicType.internalMedicine => Icons.medical_services_outlined,
    SpecialtyClinicType.nutrition => Icons.restaurant_menu_outlined,
  };

  List<(String, String)> get _conditionOptions => _conditions[widget.type]!;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _complaint,
      _duration,
      _weight,
      _height,
      _waist,
      _bloodPressure,
      _pulse,
      _temperature,
      _oxygenSaturation,
      _bloodGlucose,
      _medicalHistory,
      _allergies,
      _medications,
      _previousWeightTreatments,
      _dietHistory,
      _activity,
      _goal,
      _assessment,
      _plan,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  SpecialtyClinicPatient _buildPatient() => SpecialtyClinicPatient(
    type: widget.type,
    name: _name.text.trim(),
    phone: _phone.text.trim(),
    birthDate: _birthDate,
    sex: _sex ?? '',
    complaint: _complaint.text.trim(),
    duration: _duration.text.trim(),
    weight: _weight.text.trim(),
    height: _height.text.trim(),
    waist: _waist.text.trim(),
    bloodPressure: _bloodPressure.text.trim(),
    pulse: _pulse.text.trim(),
    temperature: _temperature.text.trim(),
    oxygenSaturation: _oxygenSaturation.text.trim(),
    bloodGlucose: _bloodGlucose.text.trim(),
    conditions: [
      for (final index in _selectedConditions.toList()..sort())
        _conditionOptions[index].$2,
    ],
    medicalHistory: _medicalHistory.text.trim(),
    allergies: _allergies.text.trim(),
    medications: _medications.text.trim(),
    previousWeightTreatments: _previousWeightTreatments.text.trim(),
    dietHistory: _dietHistory.text.trim(),
    activity: _activity.text.trim(),
    goal: _goal.text.trim(),
    assessment: _assessment.text.trim(),
    plan: _plan.text.trim(),
    followUpDate: _followUpDate,
  );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_buildPatient());
  }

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
          tr('ملف مريض جديد', 'New patient file'),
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
      bottomNavigationBar: _saveBar(),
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
                _section(
                  Icons.person_outline_rounded,
                  tr('بيانات المريض', 'Patient details'),
                  [
                    _field(
                      _name,
                      tr('اسم المريض', 'Patient name'),
                      Icons.badge_outlined,
                      required: true,
                      fieldKey: const Key('specialty-patient-name'),
                    ),
                    _field(
                      _phone,
                      tr('رقم الهاتف', 'Phone number'),
                      Icons.phone_outlined,
                      keyboard: TextInputType.phone,
                    ),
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
                ),
                _section(
                  Icons.chat_bubble_outline_rounded,
                  tr('سبب الزيارة', 'Visit concern'),
                  [
                    _field(
                      _complaint,
                      tr('الشكوى أو الهدف الرئيسي', 'Main concern or goal'),
                      Icons.notes_rounded,
                      lines: 2,
                    ),
                    _field(
                      _duration,
                      tr('المدة / بداية المشكلة', 'Duration / onset'),
                      Icons.schedule_rounded,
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
                ),
                _section(_icon, _historySectionTitle, _historyFields()),
                _section(
                  Icons.fact_check_outlined,
                  tr('تقييم الطبيب والخطة', 'Clinician assessment & plan'),
                  [
                    _field(
                      _assessment,
                      tr('التقييم السريري', 'Clinical assessment'),
                      Icons.assignment_outlined,
                      lines: 3,
                    ),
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
      _pair(
        _field(
          _weight,
          tr('الوزن (كجم)', 'Weight (kg)'),
          Icons.monitor_weight_outlined,
          decimal: true,
        ),
        _field(
          _height,
          tr('الطول (سم)', 'Height (cm)'),
          Icons.height_rounded,
          decimal: true,
        ),
      ),
      _pair(
        _field(
          _waist,
          tr('محيط الخصر (سم)', 'Waist (cm)'),
          Icons.straighten_rounded,
          decimal: true,
        ),
        _field(
          _bloodPressure,
          tr('ضغط الدم', 'Blood pressure'),
          Icons.favorite_border_rounded,
          keyboard: TextInputType.text,
        ),
      ),
    ],
    SpecialtyClinicType.internalMedicine => [
      _pair(
        _field(
          _bloodPressure,
          tr('ضغط الدم (مم زئبق)', 'Blood pressure (mmHg)'),
          Icons.favorite_border_rounded,
          fieldKey: const Key('internal-blood-pressure'),
        ),
        _field(
          _pulse,
          tr('النبض (نبضة/دقيقة)', 'Pulse (bpm)'),
          Icons.monitor_heart_outlined,
          decimal: true,
        ),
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
    SpecialtyClinicType.nutrition => [
      _pair(
        _field(
          _weight,
          tr('الوزن (كجم)', 'Weight (kg)'),
          Icons.monitor_weight_outlined,
          decimal: true,
        ),
        _field(
          _height,
          tr('الطول (سم)', 'Height (cm)'),
          Icons.height_rounded,
          decimal: true,
        ),
      ),
      _field(
        _waist,
        tr('محيط الخصر (سم)', 'Waist (cm)'),
        Icons.straighten_rounded,
        decimal: true,
      ),
    ],
  };

  List<Widget> _historyFields() => [
    _caption(switch (widget.type) {
      SpecialtyClinicType.bariatricSurgery => tr(
        'الأمراض أو العوامل المصاحبة',
        'Comorbidities / relevant factors',
      ),
      SpecialtyClinicType.internalMedicine => tr(
        'أمراض مزمنة معروفة',
        'Known chronic conditions',
      ),
      SpecialtyClinicType.nutrition => tr(
        'حالات تؤثر على الخطة الغذائية',
        'Conditions relevant to nutrition care',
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
    if (widget.type == SpecialtyClinicType.internalMedicine)
      _field(
        _medicalHistory,
        tr('تفاصيل التاريخ المرضي', 'Medical history details'),
        Icons.history_edu_outlined,
        lines: 2,
      ),
    _pair(
      _field(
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
      if (constraints.maxWidth < 520) {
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

  Widget _section(IconData icon, String title, List<Widget> children) {
    final spaced = <Widget>[];
    for (final child in children) {
      if (spaced.isNotEmpty) spaced.add(const SizedBox(height: 12));
      spaced.add(child);
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFE3E9F0)),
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
                  color: _accent.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(12),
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

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    int lines = 1,
    bool decimal = false,
    bool required = false,
    Key? fieldKey,
  }) => TextFormField(
    key: fieldKey,
    controller: controller,
    keyboardType: decimal
        ? const TextInputType.numberWithOptions(decimal: true)
        : keyboard,
    minLines: lines,
    maxLines: lines,
    inputFormatters: decimal
        ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
        : null,
    decoration: InputDecoration(
      labelText: required ? '$label *' : label,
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
                label: Text(tr('حفظ ملف المريض', 'Save patient file')),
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

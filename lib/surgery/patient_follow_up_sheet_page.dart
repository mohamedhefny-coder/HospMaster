import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hospmaster/auth/account_button.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/shared/photo_tools.dart';

import 'custom_field_options.dart';
import 'department_schedules_page.dart';
import 'patient_record.dart';
import 'patient_profile_page.dart';
import 'patient_repository.dart';
import 'medical_field_suggestions.dart';

export 'patient_record.dart';

const List<BoxShadow> _patientFormCardShadow = [
  BoxShadow(color: Color(0x1016324F), blurRadius: 12, offset: Offset(0, 4)),
];

class PatientFollowUpSheetPage extends StatefulWidget {
  final SurgeryPatientRepository? repository;
  final String department;
  final String? departmentName;

  const PatientFollowUpSheetPage({
    super.key,
    this.repository,
    this.department = SurgeryDepartment.general,
    this.departmentName,
  });

  @override
  State<PatientFollowUpSheetPage> createState() =>
      _PatientFollowUpSheetPageState();
}

class _PatientFollowUpSheetPageState extends State<PatientFollowUpSheetPage> {
  late final SurgeryPatientRepository _repository =
      widget.repository ?? SurgeryPatientRepository();
  String get _departmentName =>
      widget.departmentName ?? SurgeryDepartment.label(widget.department);
  Color get _accent => SurgeryDepartment.accent(widget.department);
  List<PatientRecord> _patients = [];
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final patients = await _repository.fetchPatients(widget.department);
      if (!mounted) return;
      setState(() {
        _patients = patients;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = describeSupabaseError(error);
        _isLoading = false;
      });
    }
  }

  Future<void> _addPatient({bool isEmergency = false}) async {
    final patient = await Navigator.of(context).push<PatientRecord>(
      MaterialPageRoute(
        builder: (_) => PatientDetailsPage(
          isNew: true,
          department: widget.department,
          repository: _repository,
          patient: PatientRecord(
            department: widget.department,
            name: '',
            fileNumber: '',
            roomNumber: '',
            diagnosis: '',
            statusLabel: 'جديد',
            accentColor: SurgeryDepartment.accent(widget.department),
            isEmergency: isEmergency,
          ),
        ),
      ),
    );
    if (patient == null || !mounted) return;

    setState(() {
      _patients.removeWhere((item) => item.id == patient.id);
      _patients.insert(0, patient);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEmergency
              ? 'تم حفظ الحالة في طوارئ $_departmentName.'
              : 'تم حفظ المريض في $_departmentName.',
        ),
      ),
    );
  }

  Future<void> _openPatient(PatientRecord patient) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PatientProfilePage(patient: patient, repository: _repository),
      ),
    );
    if (mounted) _loadPatients();
  }

  bool _isSameDay(DateTime? date, DateTime target) =>
      date != null &&
      date.year == target.year &&
      date.month == target.month &&
      date.day == target.day;

  List<PatientRecord> _patientsForOperationList(
    PatientOperationList list,
    DateTime date,
  ) {
    return _patients
        .where(
          (patient) =>
              patient.dischargeDate == null &&
              patient.doctorOrders.any(
                (order) =>
                    !order.done &&
                    order.operationList == list &&
                    _isSameDay(order.operationDate, date),
              ),
        )
        .toList(growable: false);
  }

  Widget _patientCard(PatientRecord patient) {
    final accent = patient.accentColor;
    final initial = patient.name.trim().isEmpty
        ? '؟'
        : patient.name.trim().substring(0, 1);
    final chips = <(IconData, String)>[
      if (patient.diagnosis.isNotEmpty)
        (Icons.medical_information_rounded, patient.diagnosis),
      if (patient.fileNumber.isNotEmpty)
        (Icons.folder_rounded, 'ملف ${patient.fileNumber}'),
      if (patient.roomNumber.isNotEmpty)
        (Icons.meeting_room_rounded, 'غرفة ${patient.roomNumber}'),
      if (patient.admissionDate != null)
        (
          Icons.login_rounded,
          'دخول ${formatPatientDate(patient.admissionDate!)}',
        ),
    ];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openPatient(patient),
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.white, accent.withValues(alpha: 0.08)],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.20)),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accent, accent.withValues(alpha: 0.65)],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF16324F),
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (chips.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          children: [
                            for (final (icon, text) in chips)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(icon, size: 12, color: accent),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        text,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF47607A),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_left_rounded,
                  color: accent.withValues(alpha: 0.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _patientListTab({
    required List<PatientRecord> patients,
    required String emptyMessage,
    String? addButtonLabel,
    Future<void> Function()? onAdd,
  }) {
    final Widget patientList;
    if (_isLoading && _patients.isEmpty) {
      patientList = const Center(child: CircularProgressIndicator());
    } else if (_loadError != null && _patients.isEmpty) {
      patientList = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('تعذر تحميل المرضى'),
              const SizedBox(height: 8),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loadPatients,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    } else if (patients.isEmpty) {
      patientList = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.inbox_rounded, color: _accent, size: 34),
            ),
            const SizedBox(height: 12),
            Text(
              emptyMessage,
              style: const TextStyle(
                color: Color(0xFF47607A),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    } else {
      patientList = RefreshIndicator(
        onRefresh: _loadPatients,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: patients.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            return _patientCard(patients[index]);
          },
        ),
      );
    }

    return Column(
      children: [
        if (onAdd != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: FilledButton.icon(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: _accent,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(
                addButtonLabel ?? 'إضافة مريض',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        Expanded(child: patientList),
      ],
    );
  }

  Widget _activeBookingTab() => _patientListTab(
    patients: _patients
        .where(
          (patient) => !patient.isEmergency && patient.dischargeDate == null,
        )
        .toList(growable: false),
    emptyMessage: 'لا يوجد مرضى في الحجز النشط',
    addButtonLabel: 'إضافة مريض',
    onAdd: _addPatient,
  );

  Widget _emergencyTab() => _patientListTab(
    patients: _patients
        .where(
          (patient) => patient.isEmergency && patient.dischargeDate == null,
        )
        .toList(growable: false),
    emptyMessage: 'لا توجد حالات طوارئ مسجلة',
    addButtonLabel: 'إضافة حالة طوارئ',
    onAdd: () => _addPatient(isEmergency: true),
  );

  Widget _dischargeTab() => _patientListTab(
    patients: _patients
        .where((patient) => patient.dischargeDate != null)
        .toList(growable: false),
    emptyMessage: 'لا توجد حالات خروج مسجلة',
  );

  Widget _operationListSection({
    required PatientOperationList list,
    required DateTime date,
    required List<PatientRecord> patients,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD9E1EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${list.label} · ${formatPatientDate(date)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF16324F),
            ),
          ),
          const SizedBox(height: 8),
          if (patients.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('لا يوجد مرضى في هذه القائمة'),
            )
          else
            for (var index = 0; index < patients.length; index++) ...[
              if (index > 0) const SizedBox(height: 8),
              _patientCard(patients[index]),
            ],
        ],
      ),
    );
  }

  Widget _operationListsTab() {
    final today = DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final todayDate = DateTime(today.year, today.month, today.day);
    if (_isLoading && _patients.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null && _patients.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('تعذر تحميل المرضى: $_loadError'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _loadPatients,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadPatients,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _operationListSection(
            list: PatientOperationList.tomorrow,
            date: tomorrow,
            patients: _patientsForOperationList(
              PatientOperationList.tomorrow,
              tomorrow,
            ),
          ),
          _operationListSection(
            list: PatientOperationList.evening,
            date: todayDate,
            patients: _patientsForOperationList(
              PatientOperationList.evening,
              todayDate,
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerBanner() {
    final active = _patients
        .where((p) => !p.isEmergency && p.dischargeDate == null)
        .length;
    final emergency = _patients
        .where((p) => p.isEmergency && p.dischargeDate == null)
        .length;
    final discharged = _patients.where((p) => p.dischargeDate != null).length;
    final accent = _accent;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [accent, const Color(0xFF22A38A)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.local_hospital_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  _departmentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _bannerStat('في الحجز', active, Icons.bed_rounded),
              const SizedBox(width: 8),
              _bannerStat('حالات طوارئ', emergency, Icons.emergency_rounded),
              const SizedBox(width: 8),
              _bannerStat('تم الخروج', discharged, Icons.logout_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bannerStat(String label, int value, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 17),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Tab _tab(IconData icon, String label) => Tab(
    height: 42,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 18), const SizedBox(width: 6), Text(label)],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 5,
        child: Scaffold(
          backgroundColor: const Color(0xFFF2F6FB),
          appBar: AppBar(
            title: Text('قوائم $_departmentName'),
            actions: [
              const AccountButton(),
              IconButton(
                tooltip: 'تحديث',
                onPressed: _isLoading ? null : _loadPatients,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                _headerBanner(),
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE1EAF3)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    indicator: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_accent, const Color(0xFF22A38A)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    labelColor: Colors.white,
                    unselectedLabelColor: const Color(0xFF47607A),
                    labelStyle: const TextStyle(fontWeight: FontWeight.w800),
                    dividerColor: Colors.transparent,
                    splashBorderRadius: BorderRadius.circular(18),
                    tabs: [
                      _tab(Icons.bed_rounded, 'حجز نشط'),
                      _tab(Icons.emergency_rounded, 'طوارئ'),
                      _tab(Icons.logout_rounded, 'خروج'),
                      _tab(Icons.event_note_rounded, 'قائمة العمليات'),
                      _tab(Icons.calendar_month_rounded, 'الجداول'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _activeBookingTab(),
                      _emergencyTab(),
                      _dischargeTab(),
                      _operationListsTab(),
                      DepartmentSchedulesTab(
                        repository: _repository,
                        department: widget.department,
                        accent: _accent,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PatientDetailsPage extends StatefulWidget {
  final PatientRecord patient;
  final String department;
  final SurgeryPatientRepository? repository;

  /// When true the page works as an "add patient" form: it starts blank and
  /// saves a new record to Supabase. Otherwise it edits [patient].
  final bool isNew;

  const PatientDetailsPage({
    super.key,
    required this.patient,
    this.department = SurgeryDepartment.general,
    this.repository,
    this.isNew = false,
  });

  @override
  State<PatientDetailsPage> createState() => _PatientDetailsPageState();
}

class _PatientDetailsPageState extends State<PatientDetailsPage> {
  String get _serviceKey =>
      HospService.serviceKeyForDepartment(widget.department);
  String get _medicalSuggestionScope =>
      '$_serviceKey:${currentPatientSuggestionScope()}';

  void _rememberSavedMedicalSuggestions(PatientRecord record) {
    final suggestions = MedicalFieldSuggestions.instance;
    void remember(String field, String value) {
      suggestions.remember(
        service: _medicalSuggestionScope,
        field: field,
        value: value,
      );
    }

    remember('last_operation', record.lastOperativeDetails);
    remember('current_treatment', record.currentTreatment);
    remember('current_dose', record.currentDose);
    for (final order in record.doctorOrders) {
      remember('doctor_order', order.text);
    }
    for (final reading in record.vitalReadings) {
      final bloodPressureParts = reading.bp.split('/');
      remember('systolic_pressure', bloodPressureParts.first);
      if (bloodPressureParts.length > 1) {
        remember('diastolic_pressure', bloodPressureParts[1]);
      }
      remember('heart_rate', reading.hr);
      remember('respiratory_rate', reading.rr);
      remember('oxygen_saturation', reading.spo2);
      remember('temperature', reading.temp);
    }
    void rememberDrain(DrainRecord drain) {
      remember('drain_name', drain.name);
      remember('drain_nature', drain.nature);
      remember('drain_volume', drain.volume);
      remember('drain_duration', drain.duration);
    }

    for (final drain in record.drains) {
      rememberDrain(drain);
    }
    for (final assessment in record.dailyAssessments) {
      remember('physical_examination', assessment.physicalExamination);
      for (final drain in assessment.drains) {
        rememberDrain(drain);
      }
    }
    for (final test in record.labs) {
      remember('lab_result:${test.name}', test.result);
    }
    for (final test in record.imaging) {
      remember('imaging_result:${test.name}', test.result);
    }
  }

  static const List<String> _signOptions = [
    'Fever',
    'Tachycardia',
    'Bradycardia',
    'Tachypnea',
    'Hypotension',
    'Hypertension',
    'Pallor',
    'Jaundice',
    'Cyanosis',
    'Dehydration',
    'Edema',
    'Bleeding',
    'Discharge',
    'Abdominal distension',
    'Tenderness',
    'Rebound tenderness',
    'Guarding',
    'Rigidity',
    'Swelling',
    'Redness',
    'Warmth',
    'Wound gaping',
  ];
  static const List<String> _symptomOptions = [
    'Pain',
    'Abdominal pain',
    'Chest pain',
    'Headache',
    'Nausea',
    'Vomiting',
    'Dizziness',
    'Shortness of breath',
    'Cough',
    'Palpitations',
    'Fatigue',
    'Loss of appetite',
    'Constipation',
    'Diarrhea',
    'Dysuria',
    'Hematuria',
    'Back pain',
    'Wound pain',
    'Numbness',
    'Weakness',
    'Insomnia',
    'Itching',
  ];
  static const List<String> _pastHistoryOptions = [
    'DM',
    'HTN',
    'IHD',
    'Rheumatoid disease',
    'Bronchial asthma',
    'Chronic kidney disease',
    'Chronic liver disease',
    'Thyroid disease',
    'Epilepsy',
    'Tuberculosis',
  ];
  static const List<String> _operationHistoryOptions = [
    'Appendectomy',
    'Cholecystectomy',
    'Cesarean section',
    'Hernia repair',
    'Thyroid surgery',
    'Laparotomy',
    'Cardiac surgery',
    'Orthopedic surgery',
    'Neurosurgery',
    'No previous operations',
  ];
  static const List<String> _surgicalDiagnosisOptions = [
    'Acute appendicitis',
    'Inguinal hernia',
    'Intestinal obstruction',
    'Acute cholecystitis',
    'Cholelithiasis',
    'Peritonitis',
    'Hemorrhoids',
    'Anal fissure',
    'Pilonidal sinus',
    'Breast lump',
    'Thyroid nodule',
    'Varicose veins',
    'Diabetic foot',
    'Peripheral vascular disease',
    'Hydrocele',
    'Undescended testis',
    'Acute pancreatitis',
    'Peptic perforation',
    'Colorectal mass',
    'Postoperative wound infection',
    'التهاب زائدة حاد',
    'فتق أربي',
  ];
  static const List<_DrugCatalogEntry> _egyptianDrugCatalog = [
    _DrugCatalogEntry(
      tradeName: 'Cataflam',
      genericName: 'Diclofenac potassium',
      strength: '50 mg tablet',
    ),
    _DrugCatalogEntry(
      tradeName: 'Voltaren',
      genericName: 'Diclofenac sodium',
      strength: '75 mg ampoule / gel',
    ),
    _DrugCatalogEntry(
      tradeName: 'Ketolac',
      genericName: 'Ketorolac',
      strength: '30 mg ampoule / 10 mg tablet',
    ),
    _DrugCatalogEntry(
      tradeName: 'Perfalgan',
      genericName: 'Paracetamol',
      strength: '1 g infusion',
    ),
    _DrugCatalogEntry(
      tradeName: 'Panadol',
      genericName: 'Paracetamol',
      strength: '500 mg tablet',
    ),
    _DrugCatalogEntry(
      tradeName: 'Augmentin',
      genericName: 'Amoxicillin + Clavulanic acid',
      strength: '1 g tablet / 1.2 g vial',
    ),
    _DrugCatalogEntry(
      tradeName: 'Unasyn',
      genericName: 'Ampicillin + Sulbactam',
      strength: '1.5 g vial',
    ),
    _DrugCatalogEntry(
      tradeName: 'Rocephin',
      genericName: 'Ceftriaxone',
      strength: '1 g vial',
    ),
    _DrugCatalogEntry(
      tradeName: 'Cefotax',
      genericName: 'Cefotaxime',
      strength: '1 g vial',
    ),
    _DrugCatalogEntry(
      tradeName: 'Flagyl',
      genericName: 'Metronidazole',
      strength: '500 mg infusion / tablet',
    ),
    _DrugCatalogEntry(
      tradeName: 'Ciprocin',
      genericName: 'Ciprofloxacin',
      strength: '500 mg tablet / 200 mg infusion',
    ),
    _DrugCatalogEntry(
      tradeName: 'Tavanic',
      genericName: 'Levofloxacin',
      strength: '500 mg tablet / infusion',
    ),
    _DrugCatalogEntry(
      tradeName: 'Controloc',
      genericName: 'Pantoprazole',
      strength: '40 mg vial / tablet',
    ),
    _DrugCatalogEntry(
      tradeName: 'Nexium',
      genericName: 'Esomeprazole',
      strength: '40 mg vial / tablet',
    ),
    _DrugCatalogEntry(
      tradeName: 'Primperan',
      genericName: 'Metoclopramide',
      strength: '10 mg ampoule / tablet',
    ),
    _DrugCatalogEntry(
      tradeName: 'Zofran',
      genericName: 'Ondansetron',
      strength: '4 mg ampoule / tablet',
    ),
    _DrugCatalogEntry(
      tradeName: 'Clexane',
      genericName: 'Enoxaparin',
      strength: '40 mg prefilled syringe',
    ),
    _DrugCatalogEntry(
      tradeName: 'Lovenox',
      genericName: 'Enoxaparin',
      strength: '40 mg prefilled syringe',
    ),
    _DrugCatalogEntry(
      tradeName: 'Concor',
      genericName: 'Bisoprolol',
      strength: '5 mg tablet',
    ),
    _DrugCatalogEntry(
      tradeName: 'Amrizole',
      genericName: 'Metronidazole',
      strength: '500 mg tablet / suspension',
    ),
  ];
  static const List<String> _labOptions = [
    'CBC',
    'Hemoglobin',
    'TLC',
    'Platelets',
    'CRP',
    'ESR',
    'PT',
    'PTT',
    'INR',
    'RBS',
    'HbA1c',
    'Urea',
    'Creatinine',
    'Sodium',
    'Potassium',
    'ALT',
    'AST',
    'Total bilirubin',
    'Direct bilirubin',
    'Albumin',
    'Amylase',
    'Lipase',
    'ABG',
    'Urinalysis',
    'Stool analysis',
    'Blood culture',
    'Wound swab culture',
    'Cross match',
    'D-dimer',
    'Lactate',
  ];
  static const List<String> _imagingOptions = [
    'Chest X-ray',
    'Abdominal X-ray',
    'Pelvic X-ray',
    'Breast ultrasound',
    'Abdominal ultrasound',
    'Pelvic ultrasound',
    'Thyroid ultrasound',
    'Doppler study',
    'CT brain',
    'CT chest',
    'CT abdomen and pelvis',
    'CT angiography',
    'MRI brain',
    'MRI spine',
    'MRCP',
    'Echocardiography',
    'Mammography',
    'Endoscopy',
    'Colonoscopy',
  ];
  static const List<String> _consciousLevelOptions = [
    'fully conscious',
    'drowsy',
    'confused',
    'responds to voice',
    'responds to pain',
    'unconscious',
  ];
  static const List<String> _doctorOptions = [
    'د. عبد العظيم علي',
    'د. أحمد سعد',
    'د. يحيى محفوظ',
    'د. أحمد رمضان',
    'د. رمضان إبراهيم',
    'د. محمد رضا',
    'د. أحمد خيري',
    'د. نبيل عبد اللطيف',
    'د. محمد ابراهيم',
    'د. حسام صبحي',
    'د. محمد العليمي',
  ];

  final _basicSectionKey = GlobalKey();
  final _complaintSectionKey = GlobalKey();
  final _dailySectionKey = GlobalKey();
  final _historySectionKey = GlobalKey();
  final _testsSectionKey = GlobalKey();
  final _treatmentSectionKey = GlobalKey();
  final _ordersSectionKey = GlobalKey();
  int _activeFormSection = 0;
  late final TextEditingController _nameController;
  late final TextEditingController _ageYearsController;
  late final TextEditingController _ageMonthsController;
  late final TextEditingController _ageDaysController;
  late final TextEditingController _residenceController;
  late final TextEditingController _phoneController;
  late final TextEditingController _fileNumberController;
  late final TextEditingController _roomNumberController;
  late final TextEditingController _diagnosisController;
  final TextEditingController _lastOperativeDetailsController =
      TextEditingController();
  final TextEditingController _currentTreatmentController =
      TextEditingController();
  final TextEditingController _currentDoseController = TextEditingController();
  final TextEditingController _systolicController = TextEditingController();
  final TextEditingController _diastolicController = TextEditingController();
  final TextEditingController _hrController = TextEditingController();
  final TextEditingController _rrController = TextEditingController();
  final TextEditingController _spo2Controller = TextEditingController();
  final TextEditingController _tempController = TextEditingController();
  final TextEditingController _doctorOrderController = TextEditingController();
  final TextEditingController _drainNameController = TextEditingController();
  final TextEditingController _drainNatureController = TextEditingController();
  final TextEditingController _drainVolumeController = TextEditingController();
  final TextEditingController _drainDurationController =
      TextEditingController();
  final TextEditingController _physicalExaminationController =
      TextEditingController();
  final List<VitalReading> _vitalReadings = [];
  final List<DrainRecord> _drains = [];
  final List<DailyPatientAssessment> _dailyAssessments = [];
  final List<DoctorOrder> _doctorOrders = [];
  DateTime? _admissionDate;
  DateTime? _dischargeDate;
  PatientOperationList? _selectedDoctorOrderOperationList;
  bool _isEmergency = false;
  int? _editingDrainIndex;
  String? _selectedDrainDuration = '24 hours';
  DateTime _vitalDate = DateTime.now();
  // The slot (day + shift) whose drains and examination are in the controllers.
  late DateTime _loadedDate = DateTime(
    _vitalDate.year,
    _vitalDate.month,
    _vitalDate.day,
  );
  late VitalShift _loadedShift = _vitalShift;
  VitalShift _vitalShift = DateTime.now().hour < 12
      ? VitalShift.morning
      : VitalShift.evening;
  final List<String> _customSignOptions = [];
  final List<String> _customSymptomOptions = [];
  final List<String> _customPastHistoryOptions = [];
  final List<String> _customOperationHistoryOptions = [];
  final List<String> _customLabOptions = [];
  final List<String> _customImagingOptions = [];
  final List<String> _customDiagnosisOptions = [];
  final List<String> _customDoctorOptions = [];
  final List<String> _customConsciousLevelOptions = [];
  List<String> _selectedSigns = [];
  List<String> _selectedSymptoms = [];
  List<String> _selectedPastHistory = [];
  List<String> _selectedOperationHistory = [];
  final List<String> _selectedLabs = [];
  final List<String> _selectedImaging = [];
  final Map<String, TextEditingController> _labResultControllers = {};
  final Map<String, TextEditingController> _imagingResultControllers = {};
  final Map<String, List<_AttachmentDraft>> _labAttachments = {};
  final Map<String, List<_AttachmentDraft>> _imagingAttachments = {};
  late String _selectedDiagnosis;
  _DrugCatalogEntry? _selectedDrugEntry;
  String? _selectedLabToAdd;
  String? _selectedImagingToAdd;
  late String _selectedDoctor;
  String _selectedConsciousLevel = _consciousLevelOptions.first;
  String? _ageError;
  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  String? _photoPath;
  bool _photoChanged = false;
  bool _isSaving = false;
  late final SurgeryPatientRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SurgeryPatientRepository();
    final patient = widget.patient;
    final ageParts = parsePatientAgeParts(patient.currentAge);
    _nameController = TextEditingController(text: patient.name);
    _ageYearsController = TextEditingController(
      text: ageParts?.years.toString() ?? '',
    );
    _ageMonthsController = TextEditingController(
      text: ageParts?.months.toString() ?? '',
    );
    _ageDaysController = TextEditingController(
      text: ageParts?.days.toString() ?? '',
    );
    _residenceController = TextEditingController(text: patient.residence);
    _phoneController = TextEditingController(text: patient.phone);
    _fileNumberController = TextEditingController(text: patient.fileNumber);
    _roomNumberController = TextEditingController(text: patient.roomNumber);
    _diagnosisController = TextEditingController(text: patient.diagnosis);
    _selectedDiagnosis = patient.diagnosis;
    _admissionDate = patient.admissionDate;
    _dischargeDate = patient.dischargeDate;
    _isEmergency = patient.isEmergency;

    _selectedDoctor = patient.doctor.isNotEmpty
        ? patient.doctor
        : _doctorOptions.first;

    _lastOperativeDetailsController.text = patient.lastOperativeDetails;
    _currentTreatmentController.text = patient.currentTreatment;
    _currentDoseController.text = patient.currentDose;

    _selectedSigns = List.of(patient.signs);
    _selectedSymptoms = List.of(patient.symptoms);
    _selectedPastHistory = List.of(patient.pastHistory);
    _selectedOperationHistory = List.of(patient.operationHistory);
    _dailyAssessments.addAll(patient.dailyAssessments);
    _loadDailyAssessment(_vitalDate, _vitalShift);
    _restoreCustomOptions(_selectedSigns, _signOptions, _customSignOptions);
    _restoreCustomOptions(
      _selectedSymptoms,
      _symptomOptions,
      _customSymptomOptions,
    );
    _restoreCustomOptions(
      _selectedPastHistory,
      _pastHistoryOptions,
      _customPastHistoryOptions,
    );
    _restoreCustomOptions(
      _selectedOperationHistory,
      _operationHistoryOptions,
      _customOperationHistoryOptions,
    );

    _vitalReadings.addAll(patient.vitalReadings);
    _doctorOrders.addAll(
      patient.doctorOrders.map(
        (order) => DoctorOrder(
          text: order.text,
          createdAt: order.createdAt,
          operationList: order.operationList,
          operationDate: order.operationDate,
          done: order.done,
        ),
      ),
    );

    for (final lab in patient.labs) {
      _selectedLabs.add(lab.name);
      _labResultControllers[lab.name] = TextEditingController(text: lab.result);
      _labAttachments[lab.name] = _existingAttachments(lab);
    }
    for (final study in patient.imaging) {
      _selectedImaging.add(study.name);
      _imagingResultControllers[study.name] = TextEditingController(
        text: study.result,
      );
      _imagingAttachments[study.name] = _existingAttachments(study);
    }
    _restoreCustomOptions(_selectedLabs, _labOptions, _customLabOptions);
    _restoreCustomOptions(
      _selectedImaging,
      _imagingOptions,
      _customImagingOptions,
    );

    _photoPath = patient.photoPath;
    _selectedImageName = patient.photoName;
    if (_photoPath != null) {
      _loadExistingPhoto(_photoPath!);
    }

    _syncStoredOptions();
    CustomFieldOptions.instance.load(_serviceKey).then((_) {
      if (!mounted) return;
      setState(_syncStoredOptions);
    });
  }

  /// Pulls items added earlier (by any patient form) into this form's lists.
  void _syncStoredOptions() {
    final store = CustomFieldOptions.instance;
    void merge(String field, List<String> base, List<String> custom) {
      for (final value in store.of(_serviceKey, field)) {
        if (!base.contains(value) && !custom.contains(value)) {
          custom.add(value);
        }
      }
    }

    merge('sign', _signOptions, _customSignOptions);
    merge('symptom', _symptomOptions, _customSymptomOptions);
    merge('past_history', _pastHistoryOptions, _customPastHistoryOptions);
    merge(
      'operation_history',
      _operationHistoryOptions,
      _customOperationHistoryOptions,
    );
    merge('lab', _labOptions, _customLabOptions);
    merge('imaging', _imagingOptions, _customImagingOptions);
    merge('diagnosis', _surgicalDiagnosisOptions, _customDiagnosisOptions);
    merge('doctor', _doctorOptions, _customDoctorOptions);
    merge(
      'conscious_level',
      _consciousLevelOptions,
      _customConsciousLevelOptions,
    );
  }

  /// Keeps a newly added item in this form and saves it for later patients.
  void _rememberCustomOption(
    String field,
    List<String> customOptions,
    String option,
  ) {
    if (!customOptions.contains(option)) customOptions.add(option);
    CustomFieldOptions.instance.add(_serviceKey, field, option);
  }

  List<String> _optionsWithCustom(
    List<String> base,
    List<String> custom, [
    String? current,
  ]) {
    return [
      if (current != null &&
          current.isNotEmpty &&
          !base.contains(current) &&
          !custom.contains(current))
        current,
      ...base,
      ...custom,
    ];
  }

  void _restoreCustomOptions(
    List<String> selected,
    List<String> baseOptions,
    List<String> customOptions,
  ) {
    for (final value in selected) {
      if (!baseOptions.contains(value) && !customOptions.contains(value)) {
        customOptions.add(value);
      }
    }
  }

  List<_AttachmentDraft> _existingAttachments(PatientTest test) => [
    for (final image in test.images)
      _AttachmentDraft(
        name: image.name.isEmpty ? image.path.split('/').last : image.name,
        path: image.path,
        uploadedAt: image.uploadedAt,
        loadingBytes: _repository.downloadFile(image.path),
      ),
  ];

  Future<void> _loadExistingPhoto(String path) async {
    try {
      final bytes = await _repository.downloadFile(path);
      if (!mounted || _photoPath != path) return;
      setState(() {
        _selectedImageBytes = bytes;
      });
    } catch (_) {
      // The photo preview is optional; the stored path is kept regardless.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageYearsController.dispose();
    _ageMonthsController.dispose();
    _ageDaysController.dispose();
    _residenceController.dispose();
    _phoneController.dispose();
    _fileNumberController.dispose();
    _roomNumberController.dispose();
    _diagnosisController.dispose();
    _lastOperativeDetailsController.dispose();
    _currentTreatmentController.dispose();
    _currentDoseController.dispose();
    _systolicController.dispose();
    _diastolicController.dispose();
    _hrController.dispose();
    _rrController.dispose();
    _spo2Controller.dispose();
    _tempController.dispose();
    _doctorOrderController.dispose();
    _drainNameController.dispose();
    _drainNatureController.dispose();
    _drainVolumeController.dispose();
    _drainDurationController.dispose();
    _physicalExaminationController.dispose();
    for (final controller in _labResultControllers.values) {
      controller.dispose();
    }
    for (final controller in _imagingResultControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addDrain() {
    final name = _drainNameController.text.trim();
    final nature = _drainNatureController.text.trim();
    final volume = _drainVolumeController.text.trim();
    final duration = switch (_selectedDrainDuration) {
      '24 hours' => '24',
      '12 hours' => '12',
      'Manual' => _drainDurationController.text.trim(),
      _ => '',
    };
    if (name.isEmpty || nature.isEmpty || volume.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أكمل اسم الـ drain والطبيعة والكمية')),
      );
      return;
    }
    if (_selectedDrainDuration == 'Manual' && duration.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل مدة الـ drain يدويًا')),
      );
      return;
    }

    final drain = DrainRecord(
      name: name,
      nature: nature,
      volume: volume,
      duration: duration,
    );
    setState(() {
      final index = _editingDrainIndex;
      if (index == null) {
        _drains.add(drain);
      } else {
        _drains[index] = drain;
      }
      _clearDrainFields();
    });
  }

  void _editDrain(int index) {
    final drain = _drains[index];
    setState(() {
      _editingDrainIndex = index;
      _drainNameController.text = drain.name;
      _drainNatureController.text = drain.nature;
      _drainVolumeController.text = drain.volume;
      if (drain.duration == '12' || drain.duration == '24') {
        _selectedDrainDuration = '${drain.duration} hours';
        _drainDurationController.clear();
      } else if (drain.duration.isNotEmpty) {
        _selectedDrainDuration = 'Manual';
        _drainDurationController.text = drain.duration;
      } else {
        _selectedDrainDuration = null;
        _drainDurationController.clear();
      }
    });
  }

  void _removeDrain(int index) {
    setState(() {
      _drains.removeAt(index);
      final editingIndex = _editingDrainIndex;
      if (editingIndex == index) {
        _clearDrainFields();
      } else if (editingIndex != null && editingIndex > index) {
        _editingDrainIndex = editingIndex - 1;
      }
    });
  }

  void _clearDrainFields() {
    _editingDrainIndex = null;
    _drainNameController.clear();
    _drainNatureController.clear();
    _drainVolumeController.clear();
    _drainDurationController.clear();
    _selectedDrainDuration = '24 hours';
  }

  String _drainSummary(DrainRecord drain) {
    final summary = '${drain.name} · ${drain.nature} · ${drain.volume} mL';
    return drain.duration.isEmpty
        ? summary
        : '$summary · ${drain.duration} hours';
  }

  Future<void> _savePatient() async {
    final messenger = ScaffoldMessenger.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('من فضلك أدخل اسم المريض')),
      );
      return;
    }
    final age = formatPatientAge(
      years: _ageYearsController.text,
      months: _ageMonthsController.text,
      days: _ageDaysController.text,
    );
    if (age == null) {
      setState(() {
        _ageError = 'أدخل الأشهر من 0 إلى 11 والأيام من 0 إلى 30';
      });
      return;
    }
    if (!_validateBloodPressure()) return;
    _storeDailyAssessment();

    // Keep values the user typed but did not add to the daily logs yet.
    if (VitalReading(
      date: _vitalDate,
      shift: _vitalShift,
      bp: _bloodPressure,
      hr: _hrController.text.trim(),
      rr: _rrController.text.trim(),
      spo2: _spo2Controller.text.trim(),
      temp: _tempController.text.trim(),
      consciousLevel: _selectedConsciousLevel,
    ).hasValues) {
      _addVitalReading();
    }
    if (_doctorOrderController.text.trim().isNotEmpty ||
        _selectedDoctorOrderOperationList != null) {
      _addDoctorOrder();
    }

    setState(() => _isSaving = true);
    final uploadedPaths = <String>[];

    Future<PatientTest> buildTest({
      required String testName,
      required Map<String, TextEditingController> resultControllers,
      required Map<String, List<_AttachmentDraft>> attachments,
    }) async {
      final images = <PatientAttachment>[];
      for (final draft in attachments[testName] ?? const <_AttachmentDraft>[]) {
        final bytes = draft.bytes;
        if (draft.path == null && bytes != null) {
          // Remembered on the draft so a retry after a failure won't re-upload.
          draft.path = await _repository.uploadFile(
            bytes,
            draft.name,
            department: widget.department,
          );
          draft.uploadedAt ??= DateTime.now();
          uploadedPaths.add(draft.path!);
        }
        if (draft.path != null) {
          images.add(
            PatientAttachment(
              path: draft.path!,
              name: draft.name,
              uploadedAt: draft.uploadedAt,
            ),
          );
        }
      }
      return PatientTest(
        name: testName,
        result: resultControllers[testName]?.text.trim() ?? '',
        images: images,
      );
    }

    try {
      var photoPath = _photoPath;
      if (_photoChanged && _selectedImageBytes != null) {
        photoPath = await _repository.uploadFile(
          _selectedImageBytes!,
          _selectedImageName ?? 'patient.jpg',
          department: widget.department,
        );
        uploadedPaths.add(photoPath);
      }

      final labs = <PatientTest>[
        for (final lab in _selectedLabs)
          await buildTest(
            testName: lab,
            resultControllers: _labResultControllers,
            attachments: _labAttachments,
          ),
      ];
      final imaging = <PatientTest>[
        for (final study in _selectedImaging)
          await buildTest(
            testName: study,
            resultControllers: _imagingResultControllers,
            attachments: _imagingAttachments,
          ),
      ];

      final record = PatientRecord(
        id: widget.isNew ? null : widget.patient.id,
        department: widget.department,
        name: name,
        age: age,
        ageRecordedAt: age.isEmpty ? null : DateTime.now(),
        fileNumber: _fileNumberController.text.trim(),
        roomNumber: _roomNumberController.text.trim(),
        diagnosis: _selectedDiagnosis,
        statusLabel: widget.isNew ? 'جديد' : widget.patient.statusLabel,
        accentColor: SurgeryDepartment.accent(widget.department),
        doctor: _selectedDoctor,
        residence: _residenceController.text.trim(),
        phone: _phoneController.text.trim(),
        photoPath: photoPath,
        photoName: photoPath == null ? null : _selectedImageName,
        signs: _selectedSigns,
        symptoms: _selectedSymptoms,
        pastHistory: _selectedPastHistory,
        operationHistory: _selectedOperationHistory,
        vitalReadings: List.of(_vitalReadings),
        drains: widget.isNew ? const [] : widget.patient.drains,
        physicalExamination: widget.isNew
            ? ''
            : widget.patient.physicalExamination,
        dailyAssessments: _dailyAssessmentsForSave(),
        labs: labs,
        imaging: imaging,
        lastOperativeDetails: _lastOperativeDetailsController.text.trim(),
        currentTreatment: _currentTreatmentController.text.trim(),
        currentTreatmentDetail: _selectedDrugEntry == null
            ? ''
            : '${_selectedDrugEntry!.genericName} - ${_selectedDrugEntry!.strength}',
        currentDose: _currentDoseController.text.trim(),
        doctorOrders: List.of(_doctorOrders),
        admissionDate: _admissionDate,
        dischargeDate: _dischargeDate,
        isEmergency: _isEmergency,
        fieldAudit: widget.isNew ? const {} : widget.patient.fieldAudit,
      );

      final auditedRecord = record.withUpdatedFieldAudit(
        previous: widget.isNew ? null : widget.patient,
        updatedBy: currentPatientAuditActor(),
      );
      final saved = await _repository.savePatient(auditedRecord);
      _rememberSavedMedicalSuggestions(saved);

      // Files that were replaced or removed while editing are no longer used.
      final keptPaths = saved.filePaths.toSet();
      await _repository.removeFiles([
        for (final path in widget.patient.filePaths)
          if (!keptPaths.contains(path)) path,
      ]);

      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (error) {
      await _repository.removeFiles(uploadedPaths);
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 8),
          content: Text('فشل حفظ المريض: ${describeSupabaseError(error)}'),
        ),
      );
    }
  }

  Future<void> _pickImage() async {
    final image = await pickPhoto(context);
    if (image == null) return;

    final bytes = await image.readAsBytes();
    setState(() {
      _selectedImageBytes = bytes;
      _selectedImageName = image.name;
      _photoChanged = true;
    });
  }

  Future<void> _showMultiSelectDialog({
    required String title,
    required List<String> options,
    required List<String> selectedValues,
    required ValueChanged<List<String>> onChanged,
    List<String> customOptions = const [],
    ValueChanged<String>? onCustomOptionAdded,
  }) async {
    final tempSelection = List<String>.from(selectedValues);
    final tempCustomOptions = List<String>.from(customOptions);
    final newOptionController = TextEditingController();

    final result = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final allOptions = [...options, ...tempCustomOptions];

            return AlertDialog(
              title: Text(title),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: newOptionController,
                              decoration: const InputDecoration(
                                labelText: 'إضافة عنصر جديد',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () {
                              final newOption = newOptionController.text.trim();
                              if (newOption.isEmpty) {
                                return;
                              }
                              final alreadyExists = allOptions.any(
                                (option) =>
                                    option.toLowerCase() ==
                                    newOption.toLowerCase(),
                              );
                              if (alreadyExists) {
                                final existingOption = allOptions.firstWhere(
                                  (option) =>
                                      option.toLowerCase() ==
                                      newOption.toLowerCase(),
                                );
                                if (!tempSelection.contains(existingOption)) {
                                  tempSelection.add(existingOption);
                                }
                                newOptionController.clear();
                                return;
                              }

                              setDialogState(() {
                                tempCustomOptions.add(newOption);
                                tempSelection.add(newOption);
                                newOptionController.clear();
                              });
                            },
                            child: const Text('إضافة'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...allOptions.map(
                        (option) => CheckboxListTile(
                          value: tempSelection.contains(option),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          title: Text(option),
                          onChanged: (checked) {
                            setDialogState(() {
                              if (checked ?? false) {
                                if (!tempSelection.contains(option)) {
                                  tempSelection.add(option);
                                }
                              } else {
                                tempSelection.remove(option);
                              }
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(tempSelection),
                  child: const Text('تم'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null) return;

    setState(() {
      for (final option in tempCustomOptions) {
        if (!customOptions.contains(option)) {
          onCustomOptionAdded?.call(option);
        }
      }
      onChanged(result);
    });
  }

  List<String> _mergeOptions(
    List<String> baseOptions,
    List<String> customOptions,
  ) {
    return [...baseOptions, ...customOptions];
  }

  static String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}/$month/$day';
  }

  Future<void> _jumpToSection(int index, GlobalKey key) async {
    final target = key.currentContext;
    if (target == null) return;
    setState(() => _activeFormSection = index);
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
      alignment: 0.04,
    );
  }

  Widget _sectionNavigation(Color accent) {
    const sections = [
      ('الأساسيات', Icons.person_outline_rounded),
      ('الشكوى', Icons.sick_outlined),
      ('متابعة اليوم', Icons.monitor_heart_outlined),
      ('التاريخ', Icons.history_rounded),
      ('الفحوصات', Icons.biotech_outlined),
      ('العلاج', Icons.medication_outlined),
      ('الأوامر', Icons.assignment_outlined),
    ];
    final keys = [
      _basicSectionKey,
      _complaintSectionKey,
      _dailySectionKey,
      _historySectionKey,
      _testsSectionKey,
      _treatmentSectionKey,
      _ordersSectionKey,
    ];

    return Container(
      height: 56,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE7EDF4))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var index = 0; index < sections.length; index++) ...[
                if (index > 0) const SizedBox(width: 6),
                _navigationChip(
                  index: index,
                  label: sections[index].$1,
                  icon: sections[index].$2,
                  accent: accent,
                  sectionKey: keys[index],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _navigationChip({
    required int index,
    required String label,
    required IconData icon,
    required Color accent,
    required GlobalKey sectionKey,
  }) {
    final selected = _activeFormSection == index;
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      avatar: Icon(icon, size: 17, color: selected ? Colors.white : accent),
      label: Text(label),
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF42566D),
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      backgroundColor: const Color(0xFFF4F7FB),
      selectedColor: accent,
      side: BorderSide(color: selected ? accent : const Color(0xFFE2E8F0)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      onSelected: (_) => _jumpToSection(index, sectionKey),
    );
  }

  Future<void> _pickRecordDate({
    required DateTime? current,
    required ValueChanged<DateTime?> onChanged,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    onChanged(DateTime(picked.year, picked.month, picked.day));
  }

  Widget _recordDateField({
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime?> onChanged,
  }) {
    return InkWell(
      onTap: () => _pickRecordDate(current: value, onChanged: onChanged),
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          suffixIcon: value == null
              ? const Icon(Icons.calendar_today_outlined)
              : IconButton(
                  tooltip: 'مسح التاريخ',
                  onPressed: () => onChanged(null),
                  icon: const Icon(Icons.close),
                ),
        ),
        child: Text(value == null ? 'اختر التاريخ' : _formatDate(value)),
      ),
    );
  }

  static String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  void _loadDailyAssessment(DateTime date, VitalShift shift) {
    DailyPatientAssessment? assessment;
    for (final item in _dailyAssessments) {
      if (_isSameDay(item.date, date) && item.shift == shift) {
        assessment = item;
        break;
      }
    }
    _loadedDate = _dateOnly(date);
    _loadedShift = shift;
    _drains
      ..clear()
      ..addAll(assessment?.drains ?? const []);
    _physicalExaminationController.text = assessment?.physicalExamination ?? '';
  }

  void _storeDailyAssessment() {
    final index = _dailyAssessments.indexWhere(
      (item) =>
          _isSameDay(item.date, _loadedDate) && item.shift == _loadedShift,
    );
    final physicalExamination = _physicalExaminationController.text.trim();
    if (index == -1 && _drains.isEmpty && physicalExamination.isEmpty) {
      return;
    }

    final assessment = DailyPatientAssessment(
      date: _loadedDate,
      shift: _loadedShift,
      drains: List.of(_drains),
      physicalExamination: physicalExamination,
    );
    if (index == -1) {
      _dailyAssessments.add(assessment);
    } else {
      _dailyAssessments[index] = assessment;
    }
  }

  /// Oldest first, so earlier entries always precede later ones.
  int _compareSlots(
    DateTime a,
    VitalShift shiftA,
    DateTime b,
    VitalShift shiftB,
  ) {
    final byDate = _dateOnly(a).compareTo(_dateOnly(b));
    return byDate != 0 ? byDate : shiftA.index.compareTo(shiftB.index);
  }

  List<DailyPatientAssessment> _dailyAssessmentsForSave() {
    return [
      for (final item in _dailyAssessments)
        if (item.drains.isNotEmpty || item.physicalExamination.isNotEmpty) item,
    ]..sort((a, b) => _compareSlots(a.date, a.shift, b.date, b.shift));
  }

  /// Makes [date] and [shift] the slot that vitals, drains and the physical
  /// examination are recorded for.
  void _selectSlot(DateTime date, VitalShift shift) {
    _storeDailyAssessment();
    setState(() {
      _vitalDate = _dateOnly(date);
      _vitalShift = shift;
      _loadDailyAssessment(_vitalDate, shift);
      if (_editingDrainIndex != null) _clearDrainFields();
    });
  }

  Future<void> _pickSlotDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _vitalDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    _selectSlot(picked, _vitalShift);
  }

  void _clearVitalInputs() {
    _systolicController.clear();
    _diastolicController.clear();
    _hrController.clear();
    _rrController.clear();
    _spo2Controller.clear();
    _tempController.clear();
    _selectedConsciousLevel = _consciousLevelOptions.first;
  }

  String get _bloodPressure {
    final systolic = _systolicController.text.trim();
    final diastolic = _diastolicController.text.trim();
    if (systolic.isEmpty) return diastolic;
    if (diastolic.isEmpty) return systolic;
    return '$systolic/$diastolic';
  }

  bool _validateBloodPressure() {
    final systolic = _systolicController.text.trim();
    final diastolic = _diastolicController.text.trim();
    if (systolic.isEmpty == diastolic.isEmpty) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('أدخل الضغط الانقباضي والانبساطي معًا أو اتركهما فارغين'),
      ),
    );
    return false;
  }

  void _addVitalReading() {
    if (!_validateBloodPressure()) return;
    final reading = VitalReading(
      date: DateTime(_vitalDate.year, _vitalDate.month, _vitalDate.day),
      shift: _vitalShift,
      bp: _bloodPressure,
      hr: _hrController.text.trim(),
      rr: _rrController.text.trim(),
      spo2: _spo2Controller.text.trim(),
      temp: _tempController.text.trim(),
      consciousLevel: _selectedConsciousLevel,
    );

    if (!reading.hasValues) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أدخل قيمة واحدة على الأقل للعلامات الحيوية'),
        ),
      );
      return;
    }

    setState(() {
      _vitalReadings.removeWhere(
        (item) => item.date == reading.date && item.shift == reading.shift,
      );
      _vitalReadings.add(reading);
      _vitalReadings.sort(
        (a, b) => _compareSlots(a.date, a.shift, b.date, b.shift),
      );
      _clearVitalInputs();
    });
  }

  void _editVitalReading(VitalReading reading) {
    _selectSlot(reading.date, reading.shift);
    setState(() {
      _vitalReadings.remove(reading);
      final pressureParts = reading.bp.split('/');
      _systolicController.text = pressureParts.first.trim();
      _diastolicController.text = pressureParts.length > 1
          ? pressureParts[1].trim()
          : '';
      _hrController.text = reading.hr;
      _rrController.text = reading.rr;
      _spo2Controller.text = reading.spo2;
      _tempController.text = reading.temp;
      _selectedConsciousLevel = reading.consciousLevel.isNotEmpty
          ? reading.consciousLevel
          : _consciousLevelOptions.first;
      if (!_consciousLevelOptions.contains(_selectedConsciousLevel) &&
          !_customConsciousLevelOptions.contains(_selectedConsciousLevel)) {
        _customConsciousLevelOptions.add(_selectedConsciousLevel);
      }
    });
  }

  void _addDoctorOrder() {
    final selectedList = _selectedDoctorOrderOperationList;
    final typedText = _doctorOrderController.text.trim();
    if (typedText.isEmpty && selectedList == null) return;
    final text = typedText.isNotEmpty
        ? typedText
        : 'إدخال إلى ${selectedList!.label}';
    final now = DateTime.now();

    setState(() {
      _doctorOrders.add(
        DoctorOrder(
          text: text,
          createdAt: now,
          operationList: selectedList,
          operationDate: selectedList == null
              ? null
              : selectedList == PatientOperationList.tomorrow
              ? DateTime(now.year, now.month, now.day + 1)
              : DateTime(now.year, now.month, now.day),
        ),
      );
      _doctorOrderController.clear();
      _selectedDoctorOrderOperationList = null;
    });
  }

  void _addLab(String labName) {
    if (_selectedLabs.contains(labName)) {
      return;
    }

    setState(() {
      _selectedLabs.add(labName);
      _labResultControllers.putIfAbsent(labName, TextEditingController.new);
      _selectedLabToAdd = null;
    });
  }

  void _removeLab(String labName) {
    final controller = _labResultControllers.remove(labName);
    controller?.dispose();

    setState(() {
      _selectedLabs.remove(labName);
      _labAttachments.remove(labName);
    });
  }

  void _addImaging(String imagingName) {
    if (_selectedImaging.contains(imagingName)) {
      return;
    }

    setState(() {
      _selectedImaging.add(imagingName);
      _imagingResultControllers.putIfAbsent(
        imagingName,
        TextEditingController.new,
      );
      _selectedImagingToAdd = null;
    });
  }

  void _removeImaging(String imagingName) {
    final controller = _imagingResultControllers.remove(imagingName);
    controller?.dispose();

    setState(() {
      _selectedImaging.remove(imagingName);
      _imagingAttachments.remove(imagingName);
    });
  }

  Future<void> _pickAttachmentImages(List<_AttachmentDraft> drafts) async {
    final images = await pickPhotos(context);
    if (images.isEmpty) return;

    final added = [
      for (final image in images)
        _AttachmentDraft(
          name: image.name,
          bytes: await image.readAsBytes(),
          uploadedAt: DateTime.now(),
        ),
    ];
    setState(() => drafts.addAll(added));
  }

  Iterable<_DrugCatalogEntry> _searchDrugOptions(TextEditingValue value) {
    final query = value.text.trim().toLowerCase();
    final catalogMatches = query.isEmpty
        ? _egyptianDrugCatalog
        : _egyptianDrugCatalog.where(
            (drug) =>
                drug.tradeName.toLowerCase().contains(query) ||
                drug.genericName.toLowerCase().contains(query) ||
                drug.strength.toLowerCase().contains(query),
          );
    final savedTreatments = MedicalFieldSuggestions.instance.optionsFor(
      service: _medicalSuggestionScope,
      field: 'current_treatment',
      query: query,
    );
    return [
      ...catalogMatches,
      for (final treatment in savedTreatments)
        if (!_egyptianDrugCatalog.any(
          (drug) => drug.tradeName.toLowerCase() == treatment.toLowerCase(),
        ))
          _DrugCatalogEntry(
            tradeName: treatment,
            genericName: '',
            strength: '',
          ),
    ];
  }

  void _syncSelectedDrugFromText(String value) {
    final normalizedValue = value.trim().toLowerCase();
    final matchedDrug = _egyptianDrugCatalog
        .cast<_DrugCatalogEntry?>()
        .firstWhere(
          (drug) => drug!.tradeName.toLowerCase() == normalizedValue,
          orElse: () => null,
        );

    if (_selectedDrugEntry == matchedDrug) {
      return;
    }

    setState(() {
      _selectedDrugEntry = matchedDrug;
    });
  }

  TextDirection _resolveTextDirection(
    String text, {
    TextDirection fallback = TextDirection.rtl,
  }) {
    for (final rune in text.runes) {
      if (_isArabicRune(rune)) {
        return TextDirection.rtl;
      }
      if (_isLatinRune(rune)) {
        return TextDirection.ltr;
      }
    }
    return fallback;
  }

  bool _isArabicRune(int rune) {
    return (rune >= 0x0600 && rune <= 0x06FF) ||
        (rune >= 0x0750 && rune <= 0x077F) ||
        (rune >= 0x08A0 && rune <= 0x08FF) ||
        (rune >= 0xFB50 && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF);
  }

  bool _isLatinRune(int rune) {
    return (rune >= 0x0041 && rune <= 0x005A) ||
        (rune >= 0x0061 && rune <= 0x007A);
  }

  List<DailyPatientAssessment> _liveAssessments() {
    final live = DailyPatientAssessment(
      date: _loadedDate,
      shift: _loadedShift,
      drains: List.of(_drains),
      physicalExamination: _physicalExaminationController.text.trim(),
    );
    return [
      for (final item in _dailyAssessments)
        if (!(_isSameDay(item.date, _loadedDate) && item.shift == _loadedShift))
          item,
      if (live.drains.isNotEmpty || live.physicalExamination.isNotEmpty) live,
    ];
  }

  static const _morningTint = Color(0xFFFFF4CC);
  static const _eveningTint = Color(0xFFE4E9FF);

  IconData _shiftIcon(VitalShift shift) => shift == VitalShift.morning
      ? Icons.wb_sunny_outlined
      : Icons.nights_stay_outlined;

  String _slotLabel(DateTime date, VitalShift shift) =>
      '${formatPatientWeekday(date)} ${_formatDate(date)} · ${shift.label}';

  /// Shows which day and shift the vitals, drains and examination belong to.
  Widget _slotChip() {
    final morning = _vitalShift == VitalShift.morning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: morning ? _morningTint : _eveningTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _shiftIcon(_vitalShift),
            size: 14,
            color: morning ? const Color(0xFFB7791F) : const Color(0xFF4A5BD0),
          ),
          const SizedBox(width: 5),
          Text(
            _slotLabel(_vitalDate, _vitalShift),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF16324F),
            ),
          ),
        ],
      ),
    );
  }

  /// One selector for the day and shift; everything below it is recorded for
  /// that slot.
  Widget _followUpSlotBanner(ThemeData theme) {
    final accent = SurgeryDepartment.accent(widget.department);
    return Container(
      key: _dailySectionKey,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.10),
            accent.withValues(alpha: 0.03),
          ],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.event_note_rounded, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'المتابعة اليومية',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF16324F),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'اختر اليوم والفترة، وكل ما تسجله بالأسفل (العلامات الحيوية، '
            'drains، الفحص السريري) يُحفظ لهذه الفترة.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: const Color(0xFF5B6B7B),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _pickSlotDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  '${formatPatientWeekday(_vitalDate)} ${_formatDate(_vitalDate)}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SegmentedButton<VitalShift>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: VitalShift.morning,
                      icon: Icon(Icons.wb_sunny_outlined, size: 18),
                      label: Text('صباحًا'),
                    ),
                    ButtonSegment(
                      value: VitalShift.evening,
                      icon: Icon(Icons.nights_stay_outlined, size: 18),
                      label: Text('مساءً'),
                    ),
                  ],
                  selected: {_vitalShift},
                  onSelectionChanged: (selection) =>
                      _selectSlot(_vitalDate, selection.first),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Every recorded day and shift, oldest first, so earlier entries come
  /// before newer ones. Tapping an entry loads it into the inputs above.
  Widget _followUpLog() {
    final readings = {
      for (final reading in _vitalReadings)
        (_dateOnly(reading.date), reading.shift): reading,
    };
    final assessments = {
      for (final item in _liveAssessments())
        (_dateOnly(item.date), item.shift): item,
    };
    final slots = {...readings.keys, ...assessments.keys}.toList()
      ..sort((a, b) => _compareSlots(a.$1, a.$2, b.$1, b.$2));
    if (slots.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.history_toggle_off_rounded, size: 20),
              const SizedBox(width: 6),
              Text(
                'سجل المتابعة (الأقدم أولًا)',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF16324F),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final slot in slots)
            _followUpLogTile(
              date: slot.$1,
              shift: slot.$2,
              reading: readings[slot],
              assessment: assessments[slot],
            ),
        ],
      ),
    );
  }

  Widget _followUpLogTile({
    required DateTime date,
    required VitalShift shift,
    required VitalReading? reading,
    required DailyPatientAssessment? assessment,
  }) {
    final morning = shift == VitalShift.morning;
    final current = _isSameDay(date, _vitalDate) && shift == _vitalShift;
    final accent = SurgeryDepartment.accent(widget.department);
    final values = <String>[
      if (reading != null) ...[
        if (reading.bp.isNotEmpty) 'BP ${reading.bp}',
        if (reading.hr.isNotEmpty) 'HR ${reading.hr}',
        if (reading.rr.isNotEmpty) 'RR ${reading.rr}',
        if (reading.spo2.isNotEmpty) 'SpO2 ${reading.spo2}',
        if (reading.temp.isNotEmpty) 'Temp ${reading.temp}',
        if (reading.consciousLevel.isNotEmpty) reading.consciousLevel,
      ],
    ];
    final drainCount = assessment?.drains.length ?? 0;
    final hasExam = assessment?.physicalExamination.isNotEmpty ?? false;

    Widget tag(IconData icon, String label) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD9E1EA)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF5B6B7B)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: morning ? const Color(0xFFFFFBEA) : const Color(0xFFF1F4FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: current ? accent : const Color(0xFFD9E1EA),
          width: current ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          _selectSlot(date, shift);
          _jumpToSection(2, _dailySectionKey);
        },
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _shiftIcon(shift),
                          size: 16,
                          color: morning
                              ? const Color(0xFFB7791F)
                              : const Color(0xFF4A5BD0),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _slotLabel(date, shift),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF16324F),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (values.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(values.join('   •   ')),
                      ),
                    ],
                    if (drainCount > 0 || hasExam) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (drainCount > 0)
                            tag(
                              Icons.water_drop_outlined,
                              '$drainCount drains',
                            ),
                          if (hasExam)
                            tag(
                              Icons.medical_information_outlined,
                              'فحص سريري',
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (reading != null) ...[
                IconButton(
                  tooltip: 'تعديل القراءة',
                  onPressed: () {
                    _editVitalReading(reading);
                    _jumpToSection(2, _dailySectionKey);
                  },
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'حذف القراءة',
                  onPressed: () =>
                      setState(() => _vitalReadings.remove(reading)),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Adds any number of images to a lab or imaging study.
  Widget _attachmentPicker(
    List<_AttachmentDraft> drafts,
    String noun, {
    Key? galleryKey,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: () => _pickAttachmentImages(drafts),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(
            drafts.isEmpty
                ? 'إضافة صور $noun'
                : 'إضافة المزيد من صور $noun (${drafts.length})',
          ),
        ),
        if (drafts.isNotEmpty) ...[
          const SizedBox(height: 8),
          _AttachmentDraftGallery(
            key: galleryKey,
            drafts: drafts,
            onRemove: (draft) => setState(() => drafts.remove(draft)),
            onDateChanged: (draft, date) => setState(() {
              draft.uploadedAt = date;
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildDrugSearchField(ThemeData theme) {
    return Autocomplete<_DrugCatalogEntry>(
      initialValue: TextEditingValue(text: _currentTreatmentController.text),
      displayStringForOption: (option) => option.tradeName,
      optionsBuilder: _searchDrugOptions,
      onSelected: (option) {
        _currentTreatmentController.text = option.tradeName;
        setState(() {
          _selectedDrugEntry = option.genericName.isEmpty ? null : option;
        });
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topRight,
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: 260,
                minWidth: 280,
                maxWidth: 420,
              ),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options.elementAt(index);
                  return ListTile(
                    dense: true,
                    title: Text(option.tradeName),
                    subtitle: option.genericName.isEmpty
                        ? null
                        : Text('${option.genericName} - ${option.strength}'),
                    onTap: () => onSelected(option),
                  );
                },
              ),
            ),
          ),
        );
      },
      fieldViewBuilder:
          (context, textEditingController, focusNode, onSubmitted) {
            if (textEditingController.text !=
                _currentTreatmentController.text) {
              textEditingController.value = TextEditingValue(
                text: _currentTreatmentController.text,
                selection: TextSelection.collapsed(
                  offset: _currentTreatmentController.text.length,
                ),
              );
            }

            return ValueListenableBuilder<TextEditingValue>(
              valueListenable: textEditingController,
              builder: (context, value, child) {
                final textDirection = _resolveTextDirection(value.text);

                return TextFormField(
                  controller: textEditingController,
                  focusNode: focusNode,
                  textDirection: textDirection,
                  textAlign: textDirection == TextDirection.rtl
                      ? TextAlign.right
                      : TextAlign.left,
                  decoration: InputDecoration(
                    labelText: 'العلاج',
                    hintText: 'ابحث باسم الدواء التجاري أو العلمي',
                    filled: true,
                    fillColor: const Color(0xFFFDFEFF),
                    suffixIcon: const Icon(Icons.medication_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFD9E1EA)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFD9E1EA)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFF0E4D92),
                        width: 1.4,
                      ),
                    ),
                  ),
                  onChanged: (text) {
                    _currentTreatmentController.text = text;
                    _syncSelectedDrugFromText(text);
                  },
                );
              },
            );
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diagnosisOptions = _optionsWithCustom(
      _surgicalDiagnosisOptions,
      _customDiagnosisOptions,
      _selectedDiagnosis,
    );
    final doctorChoices = _optionsWithCustom(
      _doctorOptions,
      _customDoctorOptions,
      _selectedDoctor,
    );
    final consciousLevelChoices = _optionsWithCustom(
      _consciousLevelOptions,
      _customConsciousLevelOptions,
    );
    final labOptions = _mergeOptions(_labOptions, _customLabOptions);
    final imagingOptions = _mergeOptions(
      _imagingOptions,
      _customImagingOptions,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF17324D),
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          title: Text(
            widget.isNew ? 'إضافة مريض' : widget.patient.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          actions: const [AccountButton()],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: _sectionNavigation(
              SurgeryDepartment.accent(widget.department),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF16324F).withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _savePatient,
              style: FilledButton.styleFrom(
                backgroundColor: SurgeryDepartment.accent(widget.department),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _isSaving
                    ? 'جارٍ الحفظ...'
                    : (widget.isNew ? 'حفظ المريض' : 'حفظ التعديلات'),
              ),
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE6ECF3)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF16324F).withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PatientFormHeader(
                  key: _basicSectionKey,
                  isNew: widget.isNew,
                  department: widget.department,
                  accent: SurgeryDepartment.accent(widget.department),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GestureDetector(
                            onTap: _selectedImageBytes == null
                                ? _pickImage
                                : () => showPhotoViewer(
                                    context,
                                    image: Image.memory(
                                      _selectedImageBytes!,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                            child: Container(
                              height: 150,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7FAFD),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFD9E1EA),
                                ),
                              ),
                              child: _selectedImageBytes == null
                                  ? Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: const [
                                        Icon(
                                          Icons.add_a_photo_outlined,
                                          size: 42,
                                          color: Color(0xFF5B6B7B),
                                        ),
                                        SizedBox(height: 10),
                                        Text(
                                          'اضغط لإضافة صورة المريض',
                                          style: TextStyle(
                                            color: Color(0xFF5B6B7B),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Stack(
                                      children: [
                                        Positioned.fill(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            child: Image.memory(
                                              _selectedImageBytes!,
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                            ),
                                          ),
                                        ),
                                        PositionedDirectional(
                                          top: 8,
                                          end: 8,
                                          child: IconButton.filled(
                                            tooltip: 'تغيير الصورة',
                                            onPressed: _pickImage,
                                            icon: const Icon(
                                              Icons.photo_camera_back_rounded,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _PatientDetailsField(
                            controller: _fileNumberController,
                            label: 'رقم الملف',
                            fallbackDirection: TextDirection.ltr,
                          ),
                          const SizedBox(height: 10),
                          _PatientDetailsField(
                            controller: _roomNumberController,
                            label: 'رقم الغرفة',
                            fallbackDirection: TextDirection.ltr,
                          ),
                          const SizedBox(height: 10),
                          _PatientDropdownField(
                            label: 'الطبيب المعالج',
                            value: _selectedDoctor,
                            options: doctorChoices,
                            onAddOption: (option) => setState(() {
                              _rememberCustomOption(
                                'doctor',
                                _customDoctorOptions,
                                option,
                              );
                            }),
                            fillColor: const Color(0xFFF1FBF5),
                            borderColor: const Color(0xFF6FC08D),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 12,
                            ),
                            textStyle: const TextStyle(fontSize: 13),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                _selectedDoctor = value;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _PatientDetailsField(
                        controller: _nameController,
                        label: 'اسم المريض',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PatientDropdownField(
                        label: 'التشخيص',
                        value: _selectedDiagnosis.isEmpty
                            ? null
                            : _selectedDiagnosis,
                        options: diagnosisOptions,
                        onAddOption: (option) => setState(() {
                          _rememberCustomOption(
                            'diagnosis',
                            _customDiagnosisOptions,
                            option,
                          );
                        }),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _selectedDiagnosis = value;
                            _diagnosisController.text = value;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _PatientDetailsField(
                        controller: _residenceController,
                        label: 'محل الإقامة',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PatientDetailsField(
                        controller: _phoneController,
                        label: 'رقم الهاتف',
                        keyboardType: TextInputType.phone,
                        fallbackDirection: TextDirection.ltr,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _recordDateField(
                        label: 'تاريخ الدخول',
                        value: _admissionDate,
                        onChanged: (value) => setState(() {
                          _admissionDate = value;
                        }),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _recordDateField(
                        label: 'تاريخ الخروج',
                        value: _dischargeDate,
                        onChanged: (value) => setState(() {
                          _dischargeDate = value;
                        }),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('حالة طوارئ'),
                  value: _isEmergency,
                  onChanged: (value) => setState(() {
                    _isEmergency = value;
                  }),
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'العمر (اختياري)',
                    style: TextStyle(
                      color: Color(0xFF5B6B7B),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _PatientDetailsField(
                        controller: _ageYearsController,
                        label: 'سنوات',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        fallbackDirection: TextDirection.ltr,
                        onChanged: (_) => setState(() => _ageError = null),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PatientDetailsField(
                        controller: _ageMonthsController,
                        label: 'أشهر',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(2),
                        ],
                        fallbackDirection: TextDirection.ltr,
                        onChanged: (_) => setState(() => _ageError = null),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PatientDetailsField(
                        controller: _ageDaysController,
                        label: 'أيام',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(2),
                        ],
                        fallbackDirection: TextDirection.ltr,
                        onChanged: (_) => setState(() => _ageError = null),
                      ),
                    ),
                  ],
                ),
                if (_ageError != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _ageError!,
                    style: const TextStyle(
                      color: Color(0xFFB91C1C),
                      fontSize: 12,
                    ),
                  ),
                ],
                Container(
                  key: _complaintSectionKey,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF5F5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF5D5D8)),
                    boxShadow: _patientFormCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _PatientFormSectionHeading(
                        icon: Icons.sick_outlined,
                        title: 'الشكوى والأعراض',
                        accent: Color(0xFFD35D6E),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'اختر أكثر من علامة أو عرض حسب حالة المريض.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF5B6B7B),
                        ),
                      ),
                      const SizedBox(height: 14),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _PatientMultiSelectField(
                                label: 'العلامات',
                                values: _selectedSigns,
                                onTap: () => _showMultiSelectDialog(
                                  title: 'اختر العلامات',
                                  options: _signOptions,
                                  selectedValues: _selectedSigns,
                                  customOptions: _customSignOptions,
                                  onCustomOptionAdded: (option) {
                                    _rememberCustomOption(
                                      'sign',
                                      _customSignOptions,
                                      option,
                                    );
                                  },
                                  onChanged: (values) {
                                    _selectedSigns = values;
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: Color(0xFFD9E1EA),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _PatientMultiSelectField(
                                label: 'الأعراض',
                                values: _selectedSymptoms,
                                onTap: () => _showMultiSelectDialog(
                                  title: 'اختر الأعراض',
                                  options: _symptomOptions,
                                  selectedValues: _selectedSymptoms,
                                  customOptions: _customSymptomOptions,
                                  onCustomOptionAdded: (option) {
                                    _rememberCustomOption(
                                      'symptom',
                                      _customSymptomOptions,
                                      option,
                                    );
                                  },
                                  onChanged: (values) {
                                    _selectedSymptoms = values;
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _followUpSlotBanner(theme),
                const SizedBox(height: 12),
                const _PatientFormSectionHeading(
                  icon: Icons.monitor_heart_outlined,
                  title: 'العلامات الحيوية',
                  accent: Color(0xFF1E6FD9),
                ),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _PatientDetailsField(
                              controller: _systolicController,
                              label: 'الانقباضي',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              fallbackDirection: TextDirection.ltr,
                              suggestionService: _medicalSuggestionScope,
                              suggestionField: 'systolic_pressure',
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '/',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          Expanded(
                            child: _PatientDetailsField(
                              controller: _diastolicController,
                              label: 'الانبساطي',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              fallbackDirection: TextDirection.ltr,
                              suggestionService: _medicalSuggestionScope,
                              suggestionField: 'diastolic_pressure',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _PatientDetailsField(
                              controller: _hrController,
                              label: 'HR',
                              fallbackDirection: TextDirection.ltr,
                              suggestionService: _medicalSuggestionScope,
                              suggestionField: 'heart_rate',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PatientDetailsField(
                              controller: _rrController,
                              label: 'RR',
                              fallbackDirection: TextDirection.ltr,
                              suggestionService: _medicalSuggestionScope,
                              suggestionField: 'respiratory_rate',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: [
                      Expanded(
                        child: _PatientDetailsField(
                          controller: _spo2Controller,
                          label: 'SpO2',
                          fallbackDirection: TextDirection.ltr,
                          suggestionService: _medicalSuggestionScope,
                          suggestionField: 'oxygen_saturation',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PatientDetailsField(
                          controller: _tempController,
                          label: 'Temp.',
                          fallbackDirection: TextDirection.ltr,
                          suggestionService: _medicalSuggestionScope,
                          suggestionField: 'temperature',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: _PatientDropdownField(
                          label: 'مستوى الوعي',
                          value: _selectedConsciousLevel,
                          options: consciousLevelChoices,
                          onAddOption: (option) => setState(() {
                            _rememberCustomOption(
                              'conscious_level',
                              _customConsciousLevelOptions,
                              option,
                            );
                          }),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                          textStyle: const TextStyle(fontSize: 13),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _selectedConsciousLevel = value;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _addVitalReading,
                  icon: const Icon(Icons.add),
                  label: Text(
                    'تسجيل قراءة ${_vitalShift.label} - ${_formatDate(_vitalDate)}',
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F9FF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFBAE6FD)),
                    boxShadow: _patientFormCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: _PatientFormSectionHeading(
                              icon: Icons.water_drop_outlined,
                              title: 'drains',
                              accent: Color(0xFF1597C5),
                            ),
                          ),
                          _slotChip(),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _PatientDetailsField(
                        controller: _drainNameController,
                        label: 'اسم المصرف',
                        suggestionService: _medicalSuggestionScope,
                        suggestionField: 'drain_name',
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _PatientDetailsField(
                              controller: _drainNatureController,
                              label: 'الطبيعة',
                              suggestionService: _medicalSuggestionScope,
                              suggestionField: 'drain_nature',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PatientDetailsField(
                              controller: _drainVolumeController,
                              label: 'الكمية (مل)',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              fallbackDirection: TextDirection.ltr,
                              suggestionService: _medicalSuggestionScope,
                              suggestionField: 'drain_volume',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _PatientDropdownField(
                        label: 'المدة',
                        value: _selectedDrainDuration,
                        options: const ['24 hours', '12 hours', 'Manual'],
                        displayLabels: const {
                          '24 hours': '24 ساعة',
                          '12 hours': '12 ساعة',
                          'Manual': 'يدوي',
                        },
                        onChanged: (value) => setState(() {
                          _selectedDrainDuration = value;
                          if (value != 'Manual') {
                            _drainDurationController.clear();
                          }
                        }),
                      ),
                      if (_selectedDrainDuration == 'Manual') ...[
                        const SizedBox(height: 10),
                        _PatientDetailsField(
                          controller: _drainDurationController,
                          label: 'المدة (ساعة)',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          fallbackDirection: TextDirection.ltr,
                          suggestionService: _medicalSuggestionScope,
                          suggestionField: 'drain_duration',
                        ),
                      ],
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: _addDrain,
                        icon: Icon(
                          _editingDrainIndex == null ? Icons.add : Icons.save,
                        ),
                        label: Text(
                          _editingDrainIndex == null
                              ? 'إضافة مصرف'
                              : 'حفظ تعديل المصرف',
                        ),
                      ),
                      if (_drains.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        for (var index = 0; index < _drains.length; index++)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFBAE6FD),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      _drainSummary(_drains[index]),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'تعديل',
                                  onPressed: () => _editDrain(index),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  tooltip: 'حذف',
                                  onPressed: () => _removeDrain(index),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                    boxShadow: _patientFormCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: _PatientFormSectionHeading(
                              icon: Icons.health_and_safety_outlined,
                              title: 'الفحص السريري',
                              accent: Color(0xFFD97706),
                            ),
                          ),
                          _slotChip(),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _PatientDetailsField(
                        controller: _physicalExaminationController,
                        label: 'تفاصيل الفحص السريري',
                        keyboardType: TextInputType.multiline,
                        maxLines: 5,
                        onChanged: (_) => setState(() {}),
                        suggestionService: _medicalSuggestionScope,
                        suggestionField: 'physical_examination',
                      ),
                    ],
                  ),
                ),
                _followUpLog(),
                const SizedBox(height: 12),
                Container(
                  key: _historySectionKey,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F3FF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFDDD6FE)),
                    boxShadow: _patientFormCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _PatientFormSectionHeading(
                        icon: Icons.history_edu_outlined,
                        title: 'التاريخ المرضي والجراحي',
                        accent: Color(0xFF7C5AC7),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'اختر الأمراض المزمنة والتاريخ الجراحي للمريض.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF5B6B7B),
                        ),
                      ),
                      const SizedBox(height: 14),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _PatientMultiSelectField(
                                label: 'تاريخ مرضي',
                                values: _selectedPastHistory,
                                onTap: () => _showMultiSelectDialog(
                                  title: 'اختر التاريخ المرضي',
                                  options: _pastHistoryOptions,
                                  selectedValues: _selectedPastHistory,
                                  customOptions: _customPastHistoryOptions,
                                  onCustomOptionAdded: (option) {
                                    _rememberCustomOption(
                                      'past_history',
                                      _customPastHistoryOptions,
                                      option,
                                    );
                                  },
                                  onChanged: (values) {
                                    _selectedPastHistory = values;
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: Color(0xFFD9E1EA),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _PatientMultiSelectField(
                                label: 'تاريخ العمليات',
                                values: _selectedOperationHistory,
                                onTap: () => _showMultiSelectDialog(
                                  title: 'اختر العمليات السابقة',
                                  options: _operationHistoryOptions,
                                  selectedValues: _selectedOperationHistory,
                                  customOptions: _customOperationHistoryOptions,
                                  onCustomOptionAdded: (option) {
                                    _rememberCustomOption(
                                      'operation_history',
                                      _customOperationHistoryOptions,
                                      option,
                                    );
                                  },
                                  onChanged: (values) {
                                    _selectedOperationHistory = values;
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  key: _testsSectionKey,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FAF3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFCDEAD5)),
                    boxShadow: _patientFormCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _PatientFormSectionHeading(
                        icon: Icons.biotech_outlined,
                        title: 'التحاليل المعملية',
                        accent: Color(0xFF208B58),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'اختر التحليل ثم اكتب النتيجة يدويًا.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF5B6B7B),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedLabToAdd,
                              isExpanded: true,
                              hint: const Text('اختر تحليلًا'),
                              items: labOptions
                                  .map(
                                    (option) => DropdownMenuItem<String>(
                                      value: option,
                                      child: Text(
                                        option,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value == null) return;
                                _addLab(value);
                              },
                              decoration: InputDecoration(
                                labelText: 'تحاليل معملية',
                                filled: true,
                                fillColor: const Color(0xFFFDFEFF),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFD9E1EA),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFD9E1EA),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF0E4D92),
                                    width: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: () => _showMultiSelectDialog(
                              title: 'إضافة تحليل جديد',
                              options: const [],
                              selectedValues: const [],
                              customOptions: _customLabOptions,
                              onCustomOptionAdded: (option) {
                                _rememberCustomOption(
                                  'lab',
                                  _customLabOptions,
                                  option,
                                );
                              },
                              onChanged: (values) {
                                for (final value in values) {
                                  _addLab(value);
                                }
                              },
                            ),
                            child: const Text('إضافة تحليل'),
                          ),
                        ],
                      ),
                      if (_selectedLabs.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        ..._selectedLabs.map(
                          (labName) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _PatientDetailsField(
                                        controller:
                                            _labResultControllers[labName]!,
                                        label: 'نتيجة $labName',
                                        fallbackDirection: TextDirection.ltr,
                                        suggestionService:
                                            _medicalSuggestionScope,
                                        suggestionField: 'lab_result:$labName',
                                      ),
                                      const SizedBox(height: 8),
                                      _attachmentPicker(
                                        _labAttachments.putIfAbsent(
                                          labName,
                                          () => [],
                                        ),
                                        'التحليل',
                                        galleryKey: ValueKey('lab-$labName'),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAF3FF),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      labName,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: const Color(0xFF16324F),
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: () => _removeLab(labName),
                                  icon: const Icon(Icons.close_rounded),
                                  tooltip: 'حذف التحليل',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF9FB),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFC5E9EE)),
                    boxShadow: _patientFormCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _PatientFormSectionHeading(
                        icon: Icons.medical_information_outlined,
                        title: 'الأشعة والفحوصات',
                        accent: Color(0xFF148A9A),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'اختر الأشعة ثم اكتب التقرير أو ارفع الصورة.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF5B6B7B),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedImagingToAdd,
                              isExpanded: true,
                              hint: const Text('اختر نوع الأشعة'),
                              items: imagingOptions
                                  .map(
                                    (option) => DropdownMenuItem<String>(
                                      value: option,
                                      child: Text(
                                        option,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value == null) return;
                                _addImaging(value);
                              },
                              decoration: InputDecoration(
                                labelText: 'فحوص الأشعة',
                                filled: true,
                                fillColor: const Color(0xFFFDFEFF),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFD9E1EA),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFD9E1EA),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF0E4D92),
                                    width: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: () => _showMultiSelectDialog(
                              title: 'إضافة أشعة جديدة',
                              options: const [],
                              selectedValues: const [],
                              customOptions: _customImagingOptions,
                              onCustomOptionAdded: (option) {
                                _rememberCustomOption(
                                  'imaging',
                                  _customImagingOptions,
                                  option,
                                );
                              },
                              onChanged: (values) {
                                for (final value in values) {
                                  _addImaging(value);
                                }
                              },
                            ),
                            child: const Text('إضافة أشعة'),
                          ),
                        ],
                      ),
                      if (_selectedImaging.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        ..._selectedImaging.map(
                          (imagingName) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _PatientDetailsField(
                                        controller:
                                            _imagingResultControllers[imagingName]!,
                                        label: 'تقرير $imagingName',
                                        fallbackDirection: TextDirection.ltr,
                                        suggestionService:
                                            _medicalSuggestionScope,
                                        suggestionField:
                                            'imaging_result:$imagingName',
                                      ),
                                      const SizedBox(height: 8),
                                      _attachmentPicker(
                                        _imagingAttachments.putIfAbsent(
                                          imagingName,
                                          () => [],
                                        ),
                                        'الأشعة',
                                        galleryKey: ValueKey(
                                          'imaging-$imagingName',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAF3FF),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      imagingName,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: const Color(0xFF16324F),
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: () => _removeImaging(imagingName),
                                  icon: const Icon(Icons.close_rounded),
                                  tooltip: 'حذف الأشعة',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF1DEB4)),
                    boxShadow: _patientFormCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _PatientFormSectionHeading(
                        icon: Icons.content_cut_outlined,
                        title: 'تفاصيل آخر عملية',
                        accent: Color(0xFFC17A13),
                      ),
                      const SizedBox(height: 12),
                      _PatientDetailsField(
                        controller: _lastOperativeDetailsController,
                        label: 'تفاصيل آخر عملية',
                        suggestionService: _medicalSuggestionScope,
                        suggestionField: 'last_operation',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  key: _treatmentSectionKey,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3F8),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF2D0E0)),
                    boxShadow: _patientFormCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _PatientFormSectionHeading(
                        icon: Icons.medication_outlined,
                        title: 'العلاج الحالي',
                        accent: Color(0xFFC04E86),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildDrugSearchField(theme),
                                if (_selectedDrugEntry != null) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAF3FF),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      '${_selectedDrugEntry!.genericName} - ${_selectedDrugEntry!.strength}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: const Color(0xFF16324F),
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: _PatientDetailsField(
                              controller: _currentDoseController,
                              label: 'الجرعة',
                              fallbackDirection: TextDirection.ltr,
                              suggestionService: _medicalSuggestionScope,
                              suggestionField: 'current_dose',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  key: _ordersSectionKey,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FAF7),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFCBE9DF)),
                    boxShadow: _patientFormCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _PatientFormSectionHeading(
                        icon: Icons.assignment_outlined,
                        title: 'أوامر الطبيب',
                        accent: Color(0xFF218672),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'أضف أوامر الطبيب تباعًا، وسيتم تسجيل وقت كل أمر.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF5B6B7B),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _PatientDetailsField(
                              controller: _doctorOrderController,
                              label: 'أمر الطبيب',
                              suggestionService: _medicalSuggestionScope,
                              suggestionField: 'doctor_order',
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            onPressed: _addDoctorOrder,
                            icon: const Icon(Icons.add),
                            label: const Text('إضافة'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<PatientOperationList>(
                        initialValue: _selectedDoctorOrderOperationList,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'إضافة إلى قائمة العمليات',
                          border: OutlineInputBorder(),
                        ),
                        hint: const Text('بدون قائمة عمليات'),
                        items: [
                          for (final list in PatientOperationList.values)
                            DropdownMenuItem(
                              value: list,
                              child: Text(list.label),
                            ),
                        ],
                        onChanged: (value) => setState(() {
                          _selectedDoctorOrderOperationList = value;
                        }),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'قائمة باكر لموعد الغد، والمسائية لموعد اليوم.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF5B6B7B),
                        ),
                      ),
                      for (final order in _doctorOrders)
                        Container(
                          margin: const EdgeInsets.only(top: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: order.done
                                ? const Color(0xFFF1FBF5)
                                : const Color(0xFFFDFEFF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFD9E1EA)),
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: order.done,
                                onChanged: (value) {
                                  setState(() {
                                    order.done = value ?? false;
                                  });
                                },
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      order.text,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        decoration: order.done
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_formatDate(order.createdAt)} - ${_formatTime(order.createdAt)}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: const Color(0xFF6B7B8C),
                                          ),
                                    ),
                                    if (order.operationList != null)
                                      Text(
                                        '${order.operationList!.label} · ${_formatDate(order.operationDate ?? order.createdAt)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: const Color(0xFF1E6FD9),
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'حذف',
                                onPressed: () {
                                  setState(() {
                                    _doctorOrders.remove(order);
                                  });
                                },
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An image picked for a lab or imaging study; [path] is set once uploaded.
class _AttachmentDraft {
  _AttachmentDraft({
    required this.name,
    this.bytes,
    this.path,
    this.uploadedAt,
    this.loadingBytes,
  });

  final String name;
  final Uint8List? bytes;
  String? path;
  DateTime? uploadedAt;
  final Future<Uint8List>? loadingBytes;
}

class _AttachmentDraftGallery extends StatefulWidget {
  const _AttachmentDraftGallery({
    super.key,
    required this.drafts,
    required this.onRemove,
    required this.onDateChanged,
  });

  final List<_AttachmentDraft> drafts;
  final ValueChanged<_AttachmentDraft> onRemove;
  final void Function(_AttachmentDraft draft, DateTime date) onDateChanged;

  @override
  State<_AttachmentDraftGallery> createState() =>
      _AttachmentDraftGalleryState();
}

class _AttachmentDraftGalleryState extends State<_AttachmentDraftGallery> {
  Future<void> _changeDate(_AttachmentDraft draft) async {
    final date = await showDatePicker(
      context: context,
      initialDate: draft.uploadedAt ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      widget.onDateChanged(draft, DateTime(date.year, date.month, date.day));
    }
  }

  Future<Uint8List> _bytesForDraft(_AttachmentDraft draft) {
    final bytes = draft.bytes;
    if (bytes != null) return Future<Uint8List>.value(bytes);
    final future = draft.loadingBytes;
    if (future != null) return future;
    return Future<Uint8List>.error(StateError('Image bytes are unavailable.'));
  }

  Future<void> _openGallery(int index) async {
    await showPhotoGalleryViewer(
      context,
      images: [for (final draft in widget.drafts) _bytesForDraft(draft)],
      initialIndex: index,
    );
  }

  Widget _image(_AttachmentDraft draft, int index) {
    Widget imageTapTarget(Uint8List bytes) => InkWell(
      onTap: () => _openGallery(index),
      child: Image.memory(bytes, fit: BoxFit.contain),
    );

    final bytes = draft.bytes;
    if (bytes != null) return imageTapTarget(bytes);
    final future = draft.loadingBytes;
    if (future == null) {
      return const Center(child: Text('تعذر تحميل الصورة'));
    }
    return FutureBuilder<Uint8List>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('تعذر تحميل الصورة'));
        }
        final loadedBytes = snapshot.data;
        if (loadedBytes == null) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        return imageTapTarget(loadedBytes);
      },
    );
  }

  Widget _draftTile(int index) {
    final draft = widget.drafts[index];
    return SizedBox(
      width: 108,
      child: Column(
        children: [
          Stack(
            children: [
              SizedBox(
                width: 108,
                height: 96,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ColoredBox(
                    color: const Color(0xFFEAF3FF),
                    child: _image(draft, index),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 2,
                end: 2,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => widget.onRemove(draft),
                    child: const Padding(
                      padding: EdgeInsets.all(5),
                      child: Icon(Icons.close, size: 15, color: Colors.red),
                    ),
                  ),
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: () => _changeDate(draft),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              draft.uploadedAt == null
                  ? 'تحديد التاريخ'
                  : formatPatientDate(draft.uploadedAt!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (var index = 0; index < widget.drafts.length; index++)
        _draftTile(index),
    ],
  );
}

class _PatientFormHeader extends StatelessWidget {
  const _PatientFormHeader({
    super.key,
    required this.isNew,
    required this.department,
    required this.accent,
  });

  final bool isNew;
  final String department;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final title = isNew ? 'ملف مريض جديد' : 'تحديث ملف المريض';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [accent, Color.lerp(accent, const Color(0xFF10243A), 0.28)!],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
            ),
            child: const Icon(
              Icons.medical_information_outlined,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${SurgeryDepartment.label(department)} · سجل سريري منظّم',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.84),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: Text(
              isNew ? 'جديد' : 'تعديل',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientFormSectionHeading extends StatelessWidget {
  const _PatientFormSectionHeading({
    required this.icon,
    required this.title,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accent, Color.lerp(accent, Colors.black, 0.14)!],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, size: 19, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF17324D),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 28,
                height: 3,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PatientDetailsField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final TextDirection fallbackDirection;
  final int maxLines;
  final String? suggestionService;
  final String? suggestionField;

  const _PatientDetailsField({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.fallbackDirection = TextDirection.rtl,
    this.maxLines = 1,
    this.suggestionService,
    this.suggestionField,
  });

  TextDirection _resolveTextDirection(String text) {
    for (final rune in text.runes) {
      if (_isArabicRune(rune)) {
        return TextDirection.rtl;
      }
      if (_isLatinRune(rune)) {
        return TextDirection.ltr;
      }
    }
    return fallbackDirection;
  }

  bool _isArabicRune(int rune) {
    return (rune >= 0x0600 && rune <= 0x06FF) ||
        (rune >= 0x0750 && rune <= 0x077F) ||
        (rune >= 0x08A0 && rune <= 0x08FF) ||
        (rune >= 0xFB50 && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF);
  }

  bool _isLatinRune(int rune) {
    return (rune >= 0x0041 && rune <= 0x005A) ||
        (rune >= 0x0061 && rune <= 0x007A);
  }

  Widget _textField(
    BuildContext context,
    TextEditingController textController, {
    FocusNode? focusNode,
  }) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: textController,
      builder: (context, value, child) {
        final textDirection = _resolveTextDirection(value.text);

        return TextField(
          controller: textController,
          focusNode: focusNode,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          maxLines: maxLines,
          textDirection: textDirection,
          textAlign: textDirection == TextDirection.rtl
              ? TextAlign.right
              : TextAlign.left,
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: const Color(0xFFFBFCFF),
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: maxLines > 1 ? 12 : 13,
            ),
            labelStyle: const TextStyle(
              color: Color(0xFF708198),
              fontWeight: FontWeight.w500,
            ),
            floatingLabelStyle: const TextStyle(
              color: Color(0xFF0E4D92),
              fontWeight: FontWeight.w700,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFD9E1EA)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFD9E1EA)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: Color(0xFF0E4D92),
                width: 1.6,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = suggestionService;
    final field = suggestionField;
    if (service == null || field == null) {
      return _textField(context, controller);
    }

    return RawAutocomplete<String>(
      textEditingController: controller,
      optionsBuilder: (value) => MedicalFieldSuggestions.instance.optionsFor(
        service: service,
        field: field,
        query: value.text,
      ),
      fieldViewBuilder: (context, textController, focusNode, onSubmitted) =>
          _textField(context, textController, focusNode: focusNode),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: AlignmentDirectional.topStart,
        child: Material(
          elevation: 5,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220, maxWidth: 380),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    dense: true,
                    title: Text(
                      option,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => onSelected(option),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PatientDropdownField extends StatefulWidget {
  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  /// When set, the list ends with an "add new item" entry; the typed item is
  /// passed here and then selected.
  final ValueChanged<String>? onAddOption;
  final Map<String, String>? displayLabels;
  final Color? fillColor;
  final Color? borderColor;
  final EdgeInsetsGeometry? contentPadding;
  final TextStyle? textStyle;

  const _PatientDropdownField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.onAddOption,
    this.displayLabels,
    this.fillColor,
    this.borderColor,
    this.contentPadding,
    this.textStyle,
  });

  @override
  State<_PatientDropdownField> createState() => _PatientDropdownFieldState();
}

class _PatientDropdownFieldState extends State<_PatientDropdownField> {
  static const String _addNewValue = '\u0000add_new';

  // Bumped to rebuild the form field when it must drop the "add new" pick.
  int _generation = 0;

  List<String> get options => widget.options;
  TextStyle? get textStyle => widget.textStyle;
  String _displayLabel(String value) => widget.displayLabels?[value] ?? value;

  Future<void> _handleChanged(String? selected) async {
    if (selected != _addNewValue) {
      widget.onChanged(selected);
      return;
    }
    final newOption = await _askForNewOption();
    if (!mounted) return;
    setState(() => _generation++);
    if (newOption == null) return;
    final existing = options.where(
      (option) => option.toLowerCase() == newOption.toLowerCase(),
    );
    if (existing.isNotEmpty) {
      widget.onChanged(existing.first);
      return;
    }
    widget.onAddOption?.call(newOption);
    widget.onChanged(newOption);
  }

  Future<String?> _askForNewOption() {
    return showDialog<String>(
      context: context,
      builder: (_) => _NewOptionDialog(label: widget.label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fillColor = widget.fillColor;
    final borderColor = widget.borderColor;
    final canAdd = widget.onAddOption != null;
    return DropdownButtonFormField<String>(
      key: ValueKey('$_generation|${widget.value}|${options.length}'),
      initialValue: widget.value,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      items: [
        ...options.map(
          (option) => DropdownMenuItem<String>(
            value: option,
            child: Text(
              _displayLabel(option),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
        ),
        if (canAdd)
          DropdownMenuItem<String>(
            value: _addNewValue,
            child: Row(
              children: [
                const Icon(Icons.add_circle_outline, size: 18),
                const SizedBox(width: 6),
                Text(
                  'إضافة عنصر جديد',
                  style: (textStyle ?? const TextStyle()).copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0E4D92),
                  ),
                ),
              ],
            ),
          ),
      ],
      selectedItemBuilder: (context) {
        return [
          ...options.map(
            (option) => Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _displayLabel(option),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle,
              ),
            ),
          ),
          if (canAdd) const SizedBox.shrink(),
        ];
      },
      onChanged: _handleChanged,
      decoration: InputDecoration(
        labelText: widget.label,
        filled: true,
        fillColor: fillColor ?? const Color(0xFFFDFEFF),
        isDense: true,
        contentPadding:
            widget.contentPadding ??
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor ?? const Color(0xFFD9E1EA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor ?? const Color(0xFFD9E1EA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: borderColor ?? const Color(0xFF0E4D92),
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

class _NewOptionDialog extends StatefulWidget {
  final String label;

  const _NewOptionDialog({required this.label});

  @override
  State<_NewOptionDialog> createState() => _NewOptionDialogState();
}

class _NewOptionDialogState extends State<_NewOptionDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    Navigator.of(context).pop(text.isEmpty ? null : text);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Text('إضافة ${widget.label}'),
        content: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            labelText: 'اسم العنصر الجديد',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(onPressed: _submit, child: const Text('إضافة')),
        ],
      ),
    );
  }
}

class _PatientMultiSelectField extends StatelessWidget {
  final String label;
  final List<String> values;
  final VoidCallback onTap;

  const _PatientMultiSelectField({
    required this.label,
    required this.values,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasValues = values.isNotEmpty;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFFFDFEFF),
          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFD9E1EA)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFD9E1EA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF0E4D92), width: 1.4),
          ),
        ),
        child: hasValues
            ? Wrap(
                spacing: 8,
                runSpacing: 8,
                children: values
                    .map(
                      (value) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF3FF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          value,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF0E4D92),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              )
            : Text(
                'لا يوجد اختيار',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF6B7B8C),
                ),
              ),
      ),
    );
  }
}

class _DrugCatalogEntry {
  final String tradeName;
  final String genericName;
  final String strength;

  const _DrugCatalogEntry({
    required this.tradeName,
    required this.genericName,
    required this.strength,
  });
}

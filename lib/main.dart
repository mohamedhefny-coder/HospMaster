import 'package:flutter/material.dart';
import 'package:hospmaster/auth/account_button.dart';
import 'package:hospmaster/auth/mode_selection_page.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/clinic/obgyn_intake.dart';
import 'package:hospmaster/clinic/obgyn_patient_form_page.dart';
import 'package:hospmaster/clinic/obgyn_patient_profile_page.dart';
import 'package:hospmaster/clinic/obgyn_patient_repository.dart';
import 'package:hospmaster/clinic/obgyn_patient_summary_card.dart';
import 'package:hospmaster/clinic/clinic_contact_actions.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/dermatology_management_views.dart';
import 'package:hospmaster/clinic/pediatric_patient_form_page.dart';
import 'package:hospmaster/clinic/pediatric_accounts_view.dart';
import 'package:hospmaster/clinic/pediatric_patient_profile_page.dart';
import 'package:hospmaster/clinic/pediatric_vaccinations.dart';
import 'package:hospmaster/clinic/plastic_surgery_photo_gallery.dart';
import 'package:hospmaster/clinic/plastic_surgery_patient_profile_page.dart';
import 'package:hospmaster/clinic/dermatology_patient_profile_page.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';
import 'package:hospmaster/clinic/vascular_clinic_view.dart';
import 'package:hospmaster/clinic/vascular_patient_profile_page.dart';
import 'package:hospmaster/parameters/medical_formulas_page.dart';
import 'package:hospmaster/shared/contact_us_page.dart';
import 'package:hospmaster/shared/install_app_buttons.dart';
import 'package:hospmaster/shared/offline_sync_store.dart';
import 'package:hospmaster/surgery/admin_access.dart';
import 'package:hospmaster/surgery/custom_waiting_lists_section.dart';
import 'package:hospmaster/surgery/custom_surgery_departments_section.dart';
import 'package:hospmaster/surgery/patient_follow_up_sheet_page.dart';
import 'package:hospmaster/surgery/patient_repository.dart';
import 'package:hospmaster/surgery/pediatric_surgery_waiting_repository.dart';
import 'package:hospmaster/surgery/surgery_department_page.dart';
import 'package:hospmaster/surgery/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SurgerySupabaseConfig.initialize();
  await OfflineSyncStore.instance.initialize();
  if (SurgerySupabaseConfig.isConfigured) {
    OfflineSyncStore.instance.startSync(Supabase.instance.client);
  }
  runApp(const HospMasterApp());
}

const navy = Color(0xFF102A43);
const teal = Color(0xFF1585A6);
const _englishFontFamily = 'Tinos';

enum AppTab {
  overview,
  hospitalManager,
  clinicManager,
  departments,
  waitingLists,
  queue,
  appointments,
  patients,
}

enum ClinicKind {
  obgyn,
  pediatrics,
  bariatricSurgery,
  internalMedicine,
  nutrition,
  plasticSurgery,
  cardiovascular,
  vascularSurgery,
  dermatology,
  neurosurgery,
}

enum ObgynMainTab { visits, visitReason, accounts, revenue }

enum ObgynPatientTab { antenatal, gynecology, postnatal, fertility }

enum PediatricMainTab { visits, allPatients, vaccinations, accounts, revenue }

enum ObgynDateFilter { today, week, month, custom }

enum DermatologyView { all, acne, chronic, allergy, hair }

enum DermatologyMainTab { cases, followUps, statistics, revenue }

const _obgynRose = Color(0xFFD6457F);
const _pediatricSky = Color(0xFF1E88E5);

enum QueueStatus { waiting, serving, completed }

class QueueEntry {
  QueueEntry(
    this.number,
    this.patient,
    this.clinic,
    this.time,
    this.status, {
    this.priority = false,
  });

  final String number;
  final String patient;
  final String clinic;
  final String time;
  QueueStatus status;
  final bool priority;
}

class HospMasterApp extends StatelessWidget {
  const HospMasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HospMaster',
      debugShowCheckedModeBanner: false,
      builder: (context, child) => SafeArea(
        top: false,
        child: Column(
          children: [Expanded(child: child ?? const SizedBox.shrink())],
        ),
      ),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: teal),
        scaffoldBackgroundColor: const Color(0xFFF7FAFC),
        useMaterial3: true,
        fontFamily: _englishFontFamily,
        fontFamilyFallback: const ['Arial'],
      ),
      home: const ModeSelectionPage(dashboardBuilder: _buildDashboard),
    );
  }
}

Widget _buildDashboard(
  BuildContext context,
  bool isGuest,
  Set<HospService>? services,
) => HospitalDashboard(isGuest: isGuest, services: services);

class HospitalDashboard extends StatefulWidget {
  const HospitalDashboard({
    super.key,
    this.isGuest = false,
    this.services,
    this.obgynPatientRepository,
    this.accountsPermissionLoader,
  });

  final bool isGuest;

  /// Services the signed-in subscriber may open; `null` means unrestricted
  /// (guest mode).
  final Set<HospService>? services;
  final ObgynPatientRepository? obgynPatientRepository;
  final Future<bool> Function(HospService service)? accountsPermissionLoader;

  @override
  State<HospitalDashboard> createState() => _HospitalDashboardState();
}

class _HospitalDashboardState extends State<HospitalDashboard> {
  final List<QueueEntry> _queue = [
    QueueEntry(
      'A-014',
      'Mariam Hassan',
      'Cardiology',
      '09:30',
      QueueStatus.serving,
    ),
    QueueEntry(
      'A-015',
      'Omar Khaled',
      'Cardiology',
      '09:45',
      QueueStatus.waiting,
      priority: true,
    ),
    QueueEntry(
      'B-007',
      'Noura Ali',
      'Dermatology',
      '10:00',
      QueueStatus.waiting,
    ),
    QueueEntry(
      'C-021',
      'Yousef Adel',
      'Orthopedics',
      '10:15',
      QueueStatus.waiting,
    ),
  ];

  AppTab _tab = AppTab.overview;
  ClinicKind? _openClinic;
  ObgynMainTab _obgynMainTab = ObgynMainTab.visits;
  ObgynPatientTab _obgynPatientTab = ObgynPatientTab.antenatal;
  ObgynDateFilter _obgynDateFilter = ObgynDateFilter.today;
  DateTimeRange? _obgynCustomDateRange;
  String _obgynPatientSearch = '';
  final TextEditingController _obgynPatientSearchController =
      TextEditingController();
  final List<ClinicPatient> _clinicPatients = [];
  late final ObgynPatientRepository _obgynPatientRepository =
      widget.obgynPatientRepository ?? SupabaseObgynPatientRepository();
  late final ClinicPatientRepository _clinicPatientRepository =
      ClinicPatientRepository();
  bool _isLoadingObgynPatients = false;
  bool _isSavingObgynPatient = false;
  String? _obgynPatientsError;
  String? _clinicRecordsError;
  final List<PediatricPatient> _pediatricPatients = [];
  PediatricMainTab _pediatricMainTab = PediatricMainTab.visits;
  bool _pediatricUpcomingOnly = false;
  bool _canViewPediatricAccounts = true;
  bool _canViewObgynAccounts = true;
  bool _canViewDermatologyAccounts = true;
  bool _canViewVascularAccounts = true;
  String _pediatricPatientSearch = '';
  final TextEditingController _pediatricPatientSearchController =
      TextEditingController();
  final List<SpecialtyClinicPatient> _specialtyClinicPatients = [];
  String _specialtyPatientSearch = '';
  DermatologyView _dermatologyView = DermatologyView.all;
  DermatologyMainTab _dermatologyMainTab = DermatologyMainTab.cases;
  final TextEditingController _specialtyPatientSearchController =
      TextEditingController();
  final bool _isArabic = true;
  String? _doctorName;
  bool _doctorNamePrompted = false;
  String _search = '';
  final List<SurgeryDepartmentService> _demoSurgeryDepartments = [];

  bool get _rtl => _isArabic;

  bool _can(HospService service) => widget.services?.contains(service) ?? true;
  HospService _serviceFor(HospService service) =>
      widget.services?.where((item) => item.key == service.key).firstOrNull ??
      service;
  bool get _canSurgeryDepartments =>
      widget.services == null ||
      widget.services!.any((service) => service.isSurgicalDepartment);
  bool get _canWaitingLists =>
      _can(HospService.pediatricSurgery) || _can(HospService.otherWaitingLists);
  bool get _canHospital => _canSurgeryDepartments || _canWaitingLists;
  bool get _canClinics =>
      _can(HospService.obgynClinic) ||
      _can(HospService.pediatricsClinic) ||
      _can(HospService.bariatricSurgeryClinic) ||
      _can(HospService.internalMedicineClinic) ||
      _can(HospService.nutritionClinic) ||
      _can(HospService.plasticSurgeryClinic) ||
      _can(HospService.cardiovascularClinic) ||
      _can(HospService.vascularSurgeryClinic) ||
      _can(HospService.dermatologyClinic) ||
      _can(HospService.neurosurgeryClinic);
  bool get _canMedicalParameters =>
      widget.services == null || isCurrentUserAdmin();
  String tr(String ar, String en) => _isArabic ? ar : en;
  TextDirection get _direction => _rtl ? TextDirection.rtl : TextDirection.ltr;

  Future<bool?> _accountsPermission(HospService service) async {
    if (widget.isGuest) return true;
    try {
      return await (widget.accountsPermissionLoader?.call(service) ??
          ServiceAccessRepository().canViewAccounts(service.key));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'تعذر التحقق من صلاحيات الإحصائيات والإيرادات.',
                'Could not verify statistics and revenue permissions.',
              ),
            ),
          ),
        );
      }
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    if (!SurgerySupabaseConfig.isConfigured) return;
    final metadata =
        Supabase.instance.client.auth.currentUser?.userMetadata ?? const {};
    _doctorName = _cleanDoctorName(
      metadata['doctor_name'] ?? metadata['full_name'] ?? metadata['name'],
    );
    _doctorNamePrompted =
        _cleanDoctorName(metadata['doctor_name'])?.isNotEmpty ?? false;
    if (!widget.isGuest) _loadOtherClinicPatients();
  }

  String? _cleanDoctorName(Object? value) {
    if (value is! String) return null;
    final name = value.trim().replaceFirst(
      RegExp(r'^(?:دكتور\s*|د\.?\s*|Dr\.?\s*)', caseSensitive: false),
      '',
    );
    return name.isEmpty ? null : name;
  }

  Future<bool> _ensureDoctorName() async {
    if (widget.isGuest || !SurgerySupabaseConfig.isConfigured) return true;
    final auth = Supabase.instance.client.auth;
    if (_doctorNamePrompted || auth.currentUser == null) return true;

    final controller = TextEditingController(text: _doctorName ?? '');
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('اسم الطبيب'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'اسم الطبيب',
                prefixText: 'د. ',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'أدخل اسم الطبيب'
                  : null,
              onFieldSubmitted: (_) {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context, controller.text.trim());
                }
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context, controller.text.trim());
                }
              },
              child: const Text('حفظ ومتابعة'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (name == null) return false;

    final cleanedName = _cleanDoctorName(name);
    if (cleanedName == null) return false;
    try {
      await auth.updateUser(UserAttributes(data: {'doctor_name': cleanedName}));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('تعذر حفظ اسم الطبيب: $error')));
      }
      return false;
    }

    if (!mounted) return false;
    setState(() {
      _doctorName = cleanedName;
      _doctorNamePrompted = true;
    });
    return true;
  }

  void _callNext() {
    final current = _queue
        .where((entry) => entry.status == QueueStatus.serving)
        .firstOrNull;
    final next = _queue
        .where((entry) => entry.status == QueueStatus.waiting)
        .firstOrNull;
    if (next == null) return;
    setState(() {
      if (current != null) current.status = QueueStatus.completed;
      next.status = QueueStatus.serving;
    });
  }

  void _showNewAppointment() {
    final controller = TextEditingController();
    var clinic = 'Cardiology';
    showDialog<void>(
      context: context,
      builder: (context) => Directionality(
        textDirection: _direction,
        child: AlertDialog(
          title: Text(tr('إضافة موعد جديد', 'Add new appointment')),
          content: StatefulBuilder(
            builder: (context, setDialogState) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: controller,
                  textAlign: _rtl ? TextAlign.right : TextAlign.left,
                  decoration: InputDecoration(
                    labelText: tr('اسم المريض', 'Patient name'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: clinic,
                  decoration: InputDecoration(
                    labelText: tr('العيادة', 'Clinic'),
                    border: const OutlineInputBorder(),
                  ),
                  items: const ['Cardiology', 'Dermatology', 'Orthopedics']
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => clinic = value ?? clinic),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('إلغاء', 'Cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().isEmpty) return;
                setState(() {
                  _queue.add(
                    QueueEntry(
                      'N-${(_queue.length + 14).toString().padLeft(3, '0')}',
                      controller.text.trim(),
                      clinic,
                      '11:00',
                      QueueStatus.waiting,
                    ),
                  );
                  _tab = AppTab.queue;
                });
                Navigator.pop(context);
              },
              child: Text(tr('حفظ الموعد', 'Save appointment')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _obgynPatientSearchController.dispose();
    _pediatricPatientSearchController.dispose();
    _specialtyPatientSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _direction,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _goBack();
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Scaffold(
              body: Column(
                children: [
                  _header(wide),
                  Expanded(child: _body(wide)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _backToModes() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => ModeSelectionPage(
          dashboardBuilder: _buildDashboard,
          isArabic: _isArabic,
          autoOpen: false,
        ),
      ),
      (_) => false,
    );
  }

  void _goBack() {
    if (_tab == AppTab.overview) {
      _backToModes();
      return;
    }
    setState(() {
      if (_tab == AppTab.clinicManager && _openClinic != null) {
        _openClinic = null;
      } else {
        _tab = switch (_tab) {
          AppTab.departments || AppTab.waitingLists => AppTab.hospitalManager,
          _ => AppTab.overview,
        };
      }
    });
  }

  Widget _header(bool wide) {
    final back = IconButton(
      tooltip: tr('رجوع', 'Back'),
      onPressed: _goBack,
      icon: const Icon(Icons.arrow_back),
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ContactUsButton(isArabic: _isArabic, iconOnly: true),
        InstallAppButtons(isArabic: _isArabic),
        IconButton(
          tooltip: tr('العودة إلى الأوضاع', 'Back to modes'),
          onPressed: _backToModes,
          icon: const Icon(Icons.home_outlined),
        ),
        AccountButton(isArabic: _isArabic),
      ],
    );
    final greetingText = _doctorName == null
        ? tr('أهلاً دكتور', 'Welcome, Doctor')
        : tr('أهلاً د. $_doctorName', 'Welcome, Dr. $_doctorName');
    final compact =
        !widget.isGuest &&
        _tab == AppTab.clinicManager &&
        _openClinic == ClinicKind.obgyn;
    final greeting = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greetingText,
          maxLines: compact ? 1 : null,
          overflow: compact ? TextOverflow.ellipsis : null,
          style: TextStyle(
            color: const Color(0xFF172B4D),
            fontSize: compact ? 17 : 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
    final horizontal = wide ? 34.0 : 14.0;
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
        horizontal,
        6 + MediaQuery.paddingOf(context).top,
        horizontal,
        widget.isGuest ? 6 : 12,
      ),
      child: widget.isGuest
          ? Row(children: [back, const Spacer(), controls])
          : compact
          ? Row(
              children: [
                back,
                Expanded(child: greeting),
                controls,
              ],
            )
          : wide
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                back,
                Expanded(child: greeting),
                controls,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [back, const Spacer(), controls]),
                greeting,
              ],
            ),
    );
  }

  Widget _body(bool wide) {
    final content = switch (_tab) {
      AppTab.overview => _overview(wide),
      AppTab.hospitalManager => _hospitalManager(wide),
      AppTab.clinicManager => switch (_openClinic) {
        null => _clinicList(),
        final kind => _clinicManager(kind),
      },
      AppTab.departments => _departmentsManager(wide),
      AppTab.waitingLists => _waitingListsManager(wide),
      AppTab.queue => _queueCard(expanded: true),
      AppTab.appointments => _appointmentsCard(expanded: true),
      AppTab.patients => _patientsCard(),
    };
    return SingleChildScrollView(
      padding: EdgeInsets.all(
        _tab == AppTab.departments ? (wide ? 16 : 10) : (wide ? 30 : 16),
      ),
      child: content,
    );
  }

  Widget _overview(bool wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              colors: [Color(0xFF071E33), Color(0xFF0D3B5E), Color(0xFF1C8FB0)],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x4D176E8F),
                blurRadius: 30,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                PositionedDirectional(
                  top: -60,
                  end: -40,
                  child: _decorCircle(220, 0.08),
                ),
                PositionedDirectional(
                  bottom: -70,
                  start: 40,
                  child: _decorCircle(180, 0.06),
                ),
                PositionedDirectional(
                  bottom: 14,
                  end: 18,
                  child: Icon(
                    Icons.monitor_heart_outlined,
                    size: wide ? 120 : 84,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(wide ? 32 : 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              size: 13,
                              color: Color(0xFFFFD166),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                tr(
                                  'نظام إدارة الرعاية الصحية',
                                  'HEALTHCARE MANAGEMENT SYSTEM',
                                ),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFD6F4FC),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        tr(
                          'مركز التحكم الإداري',
                          'Your management command center',
                        ),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: wide ? 32 : 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tr(
                          'أدر المستشفى والعيادات والإعدادات من مكان واحد.',
                          'Manage hospital operations, clinics, and system settings from one place.',
                        ),
                        style: const TextStyle(
                          color: Color(0xFFD6EAF2),
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (_canHospital)
                            _heroChip(
                              Icons.local_hospital_outlined,
                              tr('المستشفى', 'Hospital'),
                            ),
                          if (_canClinics)
                            _heroChip(
                              Icons.medical_services_outlined,
                              tr('العيادات', 'Clinics'),
                            ),
                          if (_canMedicalParameters)
                            _heroChip(
                              Icons.calculate_outlined,
                              tr('المعادلات الطبية', 'Medical formulas'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          tr('مساحات الإدارة', 'Management workspaces'),
          style: const TextStyle(
            color: Color(0xFF172B4D),
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr('اختر المساحة التي ترغب في إدارتها', 'Choose an area to manage'),
          style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            if (_canHospital)
              SizedBox(
                width: wide ? 280 : double.infinity,
                child: _managerCard(
                  title: 'Hospitals Manager',
                  arabicTitle: 'إدارة المستشفيات',
                  arabicDescription:
                      'الأقسام، الأسرة، الأطباء والعمليات اليومية',
                  description:
                      'Departments, beds, doctors, and daily operations',
                  icon: Icons.local_hospital_outlined,
                  colors: const [Color(0xFF2463C5), Color(0xFF1C4F9B)],
                  onTap: () => setState(() => _tab = AppTab.hospitalManager),
                ),
              ),
            if (_canClinics)
              SizedBox(
                width: wide ? 280 : double.infinity,
                child: _managerCard(
                  title: 'Clinic Manager',
                  arabicTitle: 'إدارة العيادات',
                  arabicDescription:
                      'المواعيد، قوائم الانتظار وسير عمل العيادات',
                  description:
                      'Appointments, waiting lists, and clinic workflow',
                  icon: Icons.medical_services_outlined,
                  colors: const [Color(0xFF008C8A), Color(0xFF006A75)],
                  onTap: () => setState(() {
                    _openClinic = null;
                    _tab = AppTab.clinicManager;
                  }),
                ),
              ),
            if (_canMedicalParameters)
              SizedBox(
                width: wide ? 280 : double.infinity,
                child: _managerCard(
                  title: 'Medical Parameters',
                  arabicTitle: 'المعايير الطبية',
                  arabicDescription: 'المعادلات الطبية والإعدادات السريرية',
                  description: 'Medical formulas and clinical settings',
                  icon: Icons.tune_outlined,
                  colors: const [Color(0xFF7A4CB3), Color(0xFF513086)],
                  onTap: _showParameters,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _hospitalManager(bool wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => _tab = AppTab.overview),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: Text(tr('العودة إلى مركز التحكم', 'Back to command center')),
          style: TextButton.styleFrom(
            alignment: AlignmentDirectional.centerStart,
            foregroundColor: teal,
            padding: EdgeInsets.zero,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: EdgeInsets.all(wide ? 28 : 20),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF5FC),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFF2463C5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.local_hospital_outlined,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hospital Manager',
                      style: TextStyle(
                        color: Color(0xFF172B4D),
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr(
                        'إدارة العمليات والخدمات المركزية للمستشفى',
                        'Manage hospital-wide operations and central services',
                      ),
                      style: const TextStyle(
                        color: Color(0xFF58708A),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Text(
          tr('خدمات المستشفى', 'Hospital services'),
          style: const TextStyle(
            color: Color(0xFF172B4D),
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr('اختر الخدمة التي ترغب في إدارتها', 'Choose a service to manage'),
          style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            if (_canSurgeryDepartments)
              SizedBox(
                width: wide ? 310 : double.infinity,
                child: _managerCard(
                  title: 'Departments Management',
                  arabicTitle: 'إدارة الأقسام',
                  arabicDescription:
                      'إدارة أقسام المستشفى والوصول إلى صفحات الأقسام',
                  description:
                      'Manage hospital departments and open their workspaces',
                  icon: Icons.apartment_outlined,
                  colors: const [Color(0xFF1E6FD9), Color(0xFF22A38A)],
                  onTap: () => setState(() => _tab = AppTab.departments),
                ),
              ),
            if (_canWaitingLists)
              SizedBox(
                width: wide ? 310 : double.infinity,
                child: _managerCard(
                  title: 'Waiting Lists',
                  arabicTitle: 'قوائم الانتظار',
                  arabicDescription:
                      'راقب أدوار المرضى وحالة الخدمة في جميع العيادات',
                  description:
                      'Monitor patient queues and service status across all clinics',
                  icon: Icons.format_list_numbered_rounded,
                  colors: const [Color(0xFFE87920), Color(0xFFC64F12)],
                  onTap: () => setState(() => _tab = AppTab.waitingLists),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _departmentsManager(bool wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => _tab = AppTab.hospitalManager),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: Text(
            tr('العودة إلى إدارة المستشفيات', 'Back to Hospitals Manager'),
          ),
          style: TextButton.styleFrom(
            alignment: AlignmentDirectional.centerStart,
            foregroundColor: teal,
            padding: const EdgeInsets.symmetric(vertical: 2),
            visualDensity: VisualDensity.compact,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tr('إدارة الأقسام', 'Departments Management'),
          style: const TextStyle(
            color: Color(0xFF172B4D),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final service in HospService.surgicalDepartments)
              if (_can(service))
                SizedBox(
                  width: wide ? 250 : double.infinity,
                  child: _managerCard(
                    title: _serviceFor(service).englishName,
                    arabicTitle: _serviceFor(service).arabicName,
                    arabicDescription: 'إدارة ملف المرضى ومتابعة القسم',
                    description: 'Patient records and department follow-up',
                    icon: service.icon,
                    colors: service == HospService.oncologySurgery
                        ? const [Color(0xFF7A4CB3), Color(0xFF513086)]
                        : const [Color(0xFF1E6FD9), Color(0xFF22A38A)],
                    compact: true,
                    onTap: () => _openSurgeryPage(
                      (_) => PatientFollowUpSheetPage(
                        repository: widget.isGuest
                            ? _demoSurgeryRepository
                            : null,
                        department: service.departmentKey ?? service.key,
                        departmentName: _serviceFor(service).label(_isArabic),
                      ),
                    ),
                  ),
                ),
          ],
        ),
        CustomSurgeryDepartmentsSection(
          wide: wide,
          services: widget.services,
          canManage: widget.isGuest || isCurrentUserAdmin(),
          loadDepartments: () => widget.isGuest
              ? Future.value(List.of(_demoSurgeryDepartments))
              : ServiceAccessRepository().listSurgeryDepartments(),
          createDepartment: (name) async {
            if (!widget.isGuest) {
              return ServiceAccessRepository().createSurgeryDepartment(name);
            }
            final department = SurgeryDepartmentService(
              id: 'demo-${DateTime.now().microsecondsSinceEpoch}',
              name: name,
            );
            _demoSurgeryDepartments.add(department);
            return department;
          },
          cardBuilder: _compactManagerCard,
          onOpen: (department) => _openSurgeryPage(
            (_) => PatientFollowUpSheetPage(
              repository: widget.isGuest ? _demoSurgeryRepository : null,
              department: department.id,
              departmentName: department.name,
            ),
          ),
        ),
      ],
    );
  }

  Widget _waitingListsManager(bool wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => _tab = AppTab.hospitalManager),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: Text(
            tr('العودة إلى إدارة المستشفيات', 'Back to Hospitals Manager'),
          ),
          style: TextButton.styleFrom(
            alignment: AlignmentDirectional.centerStart,
            foregroundColor: teal,
            padding: EdgeInsets.zero,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Waiting Lists',
          style: const TextStyle(
            color: Color(0xFF172B4D),
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr('اختر قائمة الانتظار', 'Choose a waiting list'),
          style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
        ),
        const SizedBox(height: 14),
        Wrap(
          children: [
            if (_can(HospService.pediatricSurgery))
              SizedBox(
                width: wide ? 310 : double.infinity,
                child: _managerCard(
                  title: 'Pediatric Surgery',
                  arabicTitle: 'جراحة الأطفال',
                  arabicDescription: 'قائمة انتظار جراحة الأطفال حسب الطبيب',
                  description: 'Pediatric surgery waiting list by doctor',
                  icon: Icons.child_care_outlined,
                  colors: const [Color(0xFFF59E0B), Color(0xFFEF4444)],
                  onTap: () => _openSurgeryPage(
                    (_) => PediatricSurgeryDoctorsPage(
                      waitingRepository: widget.isGuest
                          ? _demoWaitingRepository
                          : null,
                      doctorsRepository: widget.isGuest
                          ? _demoDoctorsRepository
                          : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (_can(HospService.otherWaitingLists) &&
            (widget.isGuest || SurgerySupabaseConfig.isConfigured))
          CustomWaitingListsSection(
            repository: widget.isGuest
                ? _demoListsRepository
                : _listsRepository,
            canManage: widget.isGuest || isCurrentUserAdmin(),
            cardBuilder: _customWaitingListCard,
            wide: wide,
          ),
      ],
    );
  }

  final _listsRepository = WaitingListsRepository();
  final _demoListsRepository = DemoWaitingListsRepository();
  final _demoSurgeryRepository = DemoSurgeryPatientRepository();
  final _demoWaitingRepository = DemoPediatricSurgeryWaitingRepository();
  final _demoDoctorsRepository = DemoPediatricSurgeryDoctorsRepository();

  Widget _customWaitingListCard({
    required String title,
    required String arabicTitle,
    required String arabicDescription,
    required String description,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) => _managerCard(
    title: title,
    arabicTitle: arabicTitle,
    arabicDescription: arabicDescription,
    description: description,
    icon: icon,
    colors: colors,
    onTap: () async {
      if (await _ensureDoctorName() && mounted) onTap();
    },
  );

  Future<void> _openSurgeryPage(WidgetBuilder builder) async {
    // Guests get in-memory demo data, so Supabase is not needed.
    if (!widget.isGuest && !SurgerySupabaseConfig.isConfigured) {
      showDialog<void>(
        context: context,
        builder: (context) => Directionality(
          textDirection: _direction,
          child: AlertDialog(
            title: Text(tr('إعداد Supabase مطلوب', 'Supabase setup required')),
            content: Text(
              tr(
                'لا يمكن فتح قسم الجراحة لأن اتصال Supabase غير مهيأ. شغّل التطبيق مع HOSPMASTER_SUPABASE_URL وHOSPMASTER_SUPABASE_PUBLISHABLE_KEY.',
                'The surgery department cannot open because Supabase is not configured. Run the app with HOSPMASTER_SUPABASE_URL and HOSPMASTER_SUPABASE_PUBLISHABLE_KEY.',
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('حسنًا', 'OK')),
              ),
            ],
          ),
        ),
      );
      return;
    }

    if (!await _ensureDoctorName() || !mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: builder));
  }

  Widget _managerCard({
    required String title,
    required String arabicTitle,
    required String arabicDescription,
    required String description,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
    bool compact = false,
  }) {
    final radius = compact ? 16.0 : 26.0;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: colors.last.withValues(alpha: compact ? 0.2 : 0.35),
                blurRadius: compact ? 12 : 24,
                offset: Offset(0, compact ? 5 : 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Stack(
              children: [
                PositionedDirectional(
                  top: -40,
                  end: -30,
                  child: _decorCircle(150, 0.10),
                ),
                PositionedDirectional(
                  bottom: -50,
                  start: -40,
                  child: _decorCircle(130, 0.07),
                ),
                PositionedDirectional(
                  top: compact ? 8 : 14,
                  end: compact ? 8 : 14,
                  child: Container(
                    width: compact ? 24 : 30,
                    height: compact ? 24 : 30,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _rtl ? Icons.arrow_back : Icons.arrow_forward,
                      color: colors.last,
                      size: compact ? 14 : 17,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(compact ? 10 : 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: compact ? 38 : 46,
                            height: compact ? 38 : 46,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(
                                compact ? 11 : 14,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Icon(
                              icon,
                              color: Colors.white,
                              size: compact ? 22 : 26,
                            ),
                          ),
                          SizedBox(width: compact ? 8 : 12),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsetsDirectional.only(
                                end: compact ? 28 : 34,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    arabicTitle,
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: compact ? 16 : 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (!compact)
                                    Text(
                                      title,
                                      textDirection: TextDirection.ltr,
                                      style: const TextStyle(
                                        color: Color(0xFFD6F4FC),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!compact) ...[
                        const SizedBox(height: 10),
                        Container(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          arabicDescription,
                          textDirection: TextDirection.rtl,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFE9F6FA),
                            fontSize: 11.5,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          textDirection: TextDirection.ltr,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFBFE3EE),
                            fontSize: 10.5,
                            height: 1.4,
                          ),
                        ),
                      ],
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

  Widget _compactManagerCard({
    required String title,
    required String arabicTitle,
    required String arabicDescription,
    required String description,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) => _managerCard(
    title: title,
    arabicTitle: arabicTitle,
    arabicDescription: arabicDescription,
    description: description,
    icon: icon,
    colors: colors,
    onTap: onTap,
    compact: true,
  );

  Widget _heroChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFFD6F4FC)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _decorCircle(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }

  void _showParameters() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MedicalFormulasPage(isArabic: _isArabic),
      ),
    );
  }

  Widget _cardHeader(String title, String subtitle, {Widget? action}) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFF172B4D),
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(color: Color(0xFF7B8EA2), fontSize: 11),
            ),
          ],
        ),
      ),
      ...?(action == null ? null : [action]),
    ],
  );

  Future<void> _showAddClinicPatient(ClinicKind kind) async {
    final navigator = Navigator.of(context);
    if (kind == ClinicKind.obgyn) {
      await _showAddObgynPatient(navigator);
      return;
    }
    if (kind == ClinicKind.pediatrics) {
      final draft = await navigator.push<PediatricPatient>(
        MaterialPageRoute(
          builder: (_) => PediatricPatientFormPage(isArabic: _isArabic),
        ),
      );
      if (draft == null || !mounted) return;
      var patient = draft;
      if (!widget.isGuest) {
        try {
          final row = await _clinicPatientRepository.savePatient(
            service: HospService.pediatricsClinic.key,
            name: patient.name,
            details: patient.toJson(),
            id: patient.id,
            createdAt: patient.createdAt,
          );
          patient = PediatricPatient.fromJson(row);
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'تعذر حفظ ملف الطفل: '
                  '${describeClinicPatientStorageError(error)}',
                ),
              ),
            );
          }
          return;
        }
      }
      if (mounted) setState(() => _pediatricPatients.insert(0, patient));
      return;
    }
    final draft = await navigator.push<SpecialtyClinicPatient>(
      MaterialPageRoute(
        builder: (_) => SpecialtyClinicPatientFormPage(
          type: _specialtyTypeFor(kind),
          isArabic: _isArabic,
          clinicName: _serviceFor(_serviceForClinic(kind)).label(_isArabic),
          medicationSuggestions: _medicationSuggestions,
        ),
      ),
    );
    if (draft == null || !mounted) return;
    var patient = draft;
    if (!widget.isGuest) {
      try {
        final row = await _clinicPatientRepository.savePatient(
          service: _serviceForClinic(kind).key,
          name: patient.name,
          details: patient.toJson(),
          id: patient.id,
          createdAt: patient.createdAt,
        );
        patient = SpecialtyClinicPatient.fromJson(row);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تعذر حفظ ملف المريض: '
                '${describeClinicPatientStorageError(error)}',
              ),
            ),
          );
        }
        return;
      }
    }
    if (mounted) setState(() => _specialtyClinicPatients.insert(0, patient));
    if (mounted && patient.id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (patient.type == SpecialtyClinicType.dermatology) {
          _openDermatologyProfile(patient);
        } else if (patient.type == SpecialtyClinicType.plasticSurgery) {
          _openPlasticSurgeryProfile(patient);
        } else if (patient.type == SpecialtyClinicType.vascularSurgery) {
          _openVascularProfile(patient);
        }
      });
    }
  }

  Future<void> _loadOtherClinicPatients() async {
    final serviceTypes = <String, SpecialtyClinicType>{
      HospService.bariatricSurgeryClinic.key:
          SpecialtyClinicType.bariatricSurgery,
      HospService.internalMedicineClinic.key:
          SpecialtyClinicType.internalMedicine,
      HospService.nutritionClinic.key: SpecialtyClinicType.nutrition,
      HospService.plasticSurgeryClinic.key: SpecialtyClinicType.plasticSurgery,
      HospService.cardiovascularClinic.key: SpecialtyClinicType.cardiovascular,
      HospService.vascularSurgeryClinic.key:
          SpecialtyClinicType.vascularSurgery,
      HospService.dermatologyClinic.key: SpecialtyClinicType.dermatology,
      HospService.neurosurgeryClinic.key: SpecialtyClinicType.neurosurgery,
    };
    final pediatricService = HospService.pediatricsClinic;
    try {
      final pediatricRows = _can(pediatricService)
          ? await _clinicPatientRepository.fetchPatients(pediatricService.key)
          : const <Map<String, dynamic>>[];
      final specialtyRows = <Map<String, dynamic>>[];
      for (final service in serviceTypes.keys) {
        if (_can(HospService.fromKey(service)!)) {
          specialtyRows.addAll(
            await _clinicPatientRepository.fetchPatients(service),
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _clinicRecordsError = null;
        _pediatricPatients
          ..clear()
          ..addAll(pediatricRows.map(PediatricPatient.fromJson));
        _specialtyClinicPatients
          ..clear()
          ..addAll(
            specialtyRows
                .map(SpecialtyClinicPatient.fromJson)
                .where((patient) => serviceTypes.containsValue(patient.type)),
          );
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _clinicRecordsError = error.toString());
    }
  }

  SpecialtyClinicType _specialtyTypeFor(ClinicKind kind) => switch (kind) {
    ClinicKind.bariatricSurgery => SpecialtyClinicType.bariatricSurgery,
    ClinicKind.internalMedicine => SpecialtyClinicType.internalMedicine,
    ClinicKind.nutrition => SpecialtyClinicType.nutrition,
    ClinicKind.plasticSurgery => SpecialtyClinicType.plasticSurgery,
    ClinicKind.cardiovascular => SpecialtyClinicType.cardiovascular,
    ClinicKind.vascularSurgery => SpecialtyClinicType.vascularSurgery,
    ClinicKind.dermatology => SpecialtyClinicType.dermatology,
    ClinicKind.neurosurgery => SpecialtyClinicType.neurosurgery,
    ClinicKind.obgyn || ClinicKind.pediatrics => throw ArgumentError.value(
      kind,
      'kind',
      'This clinic has a dedicated patient form.',
    ),
  };

  HospService _serviceForClinic(ClinicKind kind) => switch (kind) {
    ClinicKind.obgyn => HospService.obgynClinic,
    ClinicKind.pediatrics => HospService.pediatricsClinic,
    ClinicKind.bariatricSurgery => HospService.bariatricSurgeryClinic,
    ClinicKind.internalMedicine => HospService.internalMedicineClinic,
    ClinicKind.nutrition => HospService.nutritionClinic,
    ClinicKind.plasticSurgery => HospService.plasticSurgeryClinic,
    ClinicKind.cardiovascular => HospService.cardiovascularClinic,
    ClinicKind.vascularSurgery => HospService.vascularSurgeryClinic,
    ClinicKind.dermatology => HospService.dermatologyClinic,
    ClinicKind.neurosurgery => HospService.neurosurgeryClinic,
  };

  Future<void> _showAddObgynPatient(NavigatorState navigator) async {
    final hasSignedInAccess =
        SurgerySupabaseConfig.isConfigured &&
        Supabase.instance.client.auth.currentUser != null;
    if (!widget.isGuest &&
        widget.obgynPatientRepository == null &&
        !hasSignedInAccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'يلزم تسجيل الدخول لحفظ سجلات المريضات على Supabase.',
              'Sign in to save patient records to Supabase.',
            ),
          ),
        ),
      );
      return;
    }

    final patient = await navigator.push<ClinicPatient>(
      MaterialPageRoute(
        builder: (_) => ObgynPatientFormPage(
          isGuest: widget.isGuest,
          initialQueueNumber: nextObgynQueueNumber(_clinicPatients),
        ),
      ),
    );
    if (patient == null || !mounted) return;

    if (widget.isGuest) {
      setState(() => _clinicPatients.insert(0, patient));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'وضع الضيف: هذا السجل مؤقت ولن يُحفظ على Supabase.',
              'Guest mode: this record is temporary and is not saved to Supabase.',
            ),
          ),
        ),
      );
      return;
    }

    setState(() {
      _isSavingObgynPatient = true;
      _obgynPatientsError = null;
    });
    try {
      final (savedPatient, warning) = await saveObgynIntake(
        _obgynPatientRepository,
        patient,
      );
      if (!mounted) return;
      setState(() {
        _clinicPatients.insert(0, savedPatient);
        _isSavingObgynPatient = false;
      });
      if (warning != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'تم حفظ الملف لكن تعذر حفظ بعض البيانات:\n$warning',
                'File saved, but some data could not be saved:\n$warning',
              ),
            ),
          ),
        );
      }
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSavingObgynPatient = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(describeObgynPatientStorageError(error))),
      );
    }
  }

  Future<void> _loadObgynPatients() async {
    if (widget.isGuest) return;
    setState(() {
      _isLoadingObgynPatients = true;
      _obgynPatientsError = null;
    });
    try {
      final patients = await _obgynPatientRepository.fetchPatients();
      if (!mounted) return;
      setState(() {
        _clinicPatients
          ..clear()
          ..addAll(patients);
        _isLoadingObgynPatients = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingObgynPatients = false;
        _obgynPatientsError = describeObgynPatientStorageError(error);
      });
    }
  }

  Widget _clinicList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => _tab = AppTab.overview),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: Text(tr('العودة إلى مركز التحكم', 'Back to command center')),
          style: TextButton.styleFrom(
            alignment: AlignmentDirectional.centerStart,
            foregroundColor: teal,
            padding: EdgeInsets.zero,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'إدارة العيادات  ·  Clinic Manager',
          style: TextStyle(
            color: Color(0xFF172B4D),
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tr('اختر العيادة', 'Choose a clinic'),
          style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
        ),
        if (_clinicRecordsError case final error?) ...[
          const SizedBox(height: 8),
          Text(
            'تعذر تحميل بيانات بعض العيادات: $error',
            style: const TextStyle(color: Colors.red),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            if (_can(HospService.obgynClinic))
              SizedBox(
                width: MediaQuery.sizeOf(context).width >= 900
                    ? 280
                    : double.infinity,
                child: _managerCard(
                  title: _serviceFor(HospService.obgynClinic).englishName,
                  arabicTitle: _serviceFor(HospService.obgynClinic).arabicName,
                  arabicDescription: 'إدارة مرضى عيادة النسا والتوليد',
                  description: 'Manage Obstetrics & Gynecology clinic patients',
                  icon: Icons.pregnant_woman_rounded,
                  colors: const [Color(0xFFD6457F), Color(0xFF9B2C62)],
                  onTap: () async {
                    if (await _ensureDoctorName() && mounted) {
                      final canViewAccounts = await _accountsPermission(
                        HospService.obgynClinic,
                      );
                      if (!mounted || canViewAccounts == null) return;
                      setState(() {
                        _canViewObgynAccounts = canViewAccounts;
                        _openClinic = ClinicKind.obgyn;
                        _obgynMainTab = ObgynMainTab.visits;
                        _obgynPatientTab = ObgynPatientTab.antenatal;
                        _obgynDateFilter = ObgynDateFilter.today;
                        _obgynCustomDateRange = null;
                        _obgynPatientSearch = '';
                        _obgynPatientSearchController.clear();
                        _obgynPatientsError = null;
                      });
                      if (!widget.isGuest) await _loadObgynPatients();
                    }
                  },
                ),
              ),
            if (_can(HospService.pediatricsClinic))
              SizedBox(
                width: MediaQuery.sizeOf(context).width >= 900
                    ? 280
                    : double.infinity,
                child: _managerCard(
                  title: _serviceFor(HospService.pediatricsClinic).englishName,
                  arabicTitle: _serviceFor(
                    HospService.pediatricsClinic,
                  ).arabicName,
                  arabicDescription:
                      'إدارة مرضى عيادة الأطفال والنمو والتطعيمات',
                  description:
                      'Manage pediatric patients, growth and vaccinations',
                  icon: Icons.child_care_rounded,
                  colors: const [Color(0xFF29A3F0), Color(0xFF0F5FA8)],
                  onTap: () async {
                    if (await _ensureDoctorName() && mounted) {
                      final canViewAccounts = await _accountsPermission(
                        HospService.pediatricsClinic,
                      );
                      if (!mounted || canViewAccounts == null) return;
                      setState(() {
                        _canViewPediatricAccounts = canViewAccounts;
                        _openClinic = ClinicKind.pediatrics;
                        _pediatricMainTab = PediatricMainTab.visits;
                        _pediatricUpcomingOnly = false;
                        _pediatricPatientSearch = '';
                        _pediatricPatientSearchController.clear();
                      });
                    }
                  },
                ),
              ),
            if (_can(HospService.bariatricSurgeryClinic))
              _specialtyClinicCard(
                kind: ClinicKind.bariatricSurgery,
                service: HospService.bariatricSurgeryClinic,
                descriptionAr:
                    'متابعة الوزن والتاريخ الصحي والتقييم قبل جراحات السمنة',
                descriptionEn:
                    'Weight history and structured bariatric assessment',
                colors: const [Color(0xFF8052C8), Color(0xFF4E2C87)],
              ),
            if (_can(HospService.internalMedicineClinic))
              _specialtyClinicCard(
                kind: ClinicKind.internalMedicine,
                service: HospService.internalMedicineClinic,
                descriptionAr: 'الشكوى والعلامات الحيوية والأمراض المزمنة',
                descriptionEn:
                    'Presenting concerns, vital signs, and chronic conditions',
                colors: const [Color(0xFF1E9B8B), Color(0xFF075C56)],
              ),
            if (_can(HospService.nutritionClinic))
              _specialtyClinicCard(
                kind: ClinicKind.nutrition,
                service: HospService.nutritionClinic,
                descriptionAr: 'التاريخ الغذائي والنشاط والأهداف الفردية',
                descriptionEn:
                    'Diet history, activity, and individual nutrition goals',
                colors: const [Color(0xFF72B85B), Color(0xFF326D32)],
              ),
            if (_can(HospService.plasticSurgeryClinic))
              _specialtyClinicCard(
                kind: ClinicKind.plasticSurgery,
                service: HospService.plasticSurgeryClinic,
                descriptionAr: 'تقييم الحالة والتاريخ الجراحي وخطة العلاج',
                descriptionEn:
                    'Patient assessment, surgical history, and care plan',
                colors: const [Color(0xFFB05D8C), Color(0xFF713858)],
              ),
            if (_can(HospService.cardiovascularClinic))
              _specialtyClinicCard(
                kind: ClinicKind.cardiovascular,
                service: HospService.cardiovascularClinic,
                descriptionAr: 'متابعة القلب والأوعية والعلامات الحيوية',
                descriptionEn: 'Track cardiovascular concerns and vital signs',
                colors: const [Color(0xFFD94B58), Color(0xFF8F2639)],
              ),
            if (_can(HospService.vascularSurgeryClinic))
              _specialtyClinicCard(
                kind: ClinicKind.vascularSurgery,
                service: HospService.vascularSurgeryClinic,
                descriptionAr:
                    'تقييم العوارض الوعائية والتاريخ المرضي والجراحي',
                descriptionEn:
                    'Vascular complaints, medical history, and surgical history',
                colors: const [Color(0xFF397A98), Color(0xFF1E4C66)],
              ),
            if (_can(HospService.dermatologyClinic))
              _specialtyClinicCard(
                kind: ClinicKind.dermatology,
                service: HospService.dermatologyClinic,
                descriptionAr: 'متابعة الشكاوى الجلدية والحساسية والعلاج',
                descriptionEn:
                    'Manage skin concerns, allergies, and treatment plans',
                colors: const [Color(0xFF588C78), Color(0xFF315D50)],
              ),
            if (_can(HospService.neurosurgeryClinic))
              _specialtyClinicCard(
                kind: ClinicKind.neurosurgery,
                service: HospService.neurosurgeryClinic,
                descriptionAr: 'تقييم الأعراض العصبية والتاريخ المرضي',
                descriptionEn:
                    'Assess neurological concerns and medical history',
                colors: const [Color(0xFF6574B8), Color(0xFF3B477C)],
              ),
          ],
        ),
      ],
    );
  }

  Widget _specialtyClinicCard({
    required ClinicKind kind,
    required HospService service,
    required String descriptionAr,
    required String descriptionEn,
    required List<Color> colors,
  }) => SizedBox(
    width: MediaQuery.sizeOf(context).width >= 900 ? 280 : double.infinity,
    child: _managerCard(
      title: _serviceFor(service).englishName,
      arabicTitle: _serviceFor(service).arabicName,
      arabicDescription: descriptionAr,
      description: descriptionEn,
      icon: service.icon,
      colors: colors,
      onTap: () async {
        if (await _ensureDoctorName() && mounted) {
          final canViewAccounts =
              kind == ClinicKind.dermatology ||
                  kind == ClinicKind.vascularSurgery
              ? await _accountsPermission(service)
              : true;
          if (!mounted || canViewAccounts == null) return;
          setState(() {
            _openClinic = kind;
            _specialtyPatientSearch = '';
            _specialtyPatientSearchController.clear();
            if (kind == ClinicKind.dermatology) {
              _canViewDermatologyAccounts = canViewAccounts;
              _dermatologyView = DermatologyView.all;
              _dermatologyMainTab = DermatologyMainTab.cases;
            }
            if (kind == ClinicKind.vascularSurgery) {
              _canViewVascularAccounts = canViewAccounts;
            }
          });
        }
      },
    ),
  );

  Widget _clinicManager(ClinicKind kind) {
    if (kind != ClinicKind.obgyn && kind != ClinicKind.pediatrics) {
      return _specialtyClinicManager(kind);
    }
    final obgyn = kind == ClinicKind.obgyn;
    final accent = obgyn ? _obgynRose : _pediatricSky;
    final Widget addButton = IconButton(
      tooltip: 'Add patient',
      onPressed:
          obgyn &&
              (_isSavingObgynPatient ||
                  _isLoadingObgynPatients ||
                  _obgynPatientsError != null)
          ? null
          : () => _showAddClinicPatient(kind),
      style: IconButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: _isSavingObgynPatient
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.person_add_alt_1_rounded),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (obgyn) ...[
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: TextField(
                    key: const ValueKey('obgyn-patient-search'),
                    controller: _obgynPatientSearchController,
                    onChanged: (value) {
                      setState(() => _obgynPatientSearch = value);
                    },
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'ابحث عن المريضة',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _obgynPatientSearch.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                setState(() => _obgynPatientSearch = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              addButton,
            ],
          ),
          const SizedBox(height: 8),
          _obgynPatientsManager(),
        ] else ...[
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: TextField(
                    key: const ValueKey('pediatric-patient-search'),
                    controller: _pediatricPatientSearchController,
                    onChanged: (value) =>
                        setState(() => _pediatricPatientSearch = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: tr(
                        'ابحث عن الطفل أو رقم الهاتف',
                        'Search child or phone',
                      ),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _pediatricPatientSearch.isEmpty
                          ? null
                          : IconButton(
                              tooltip: tr('مسح البحث', 'Clear search'),
                              onPressed: () {
                                _pediatricPatientSearchController.clear();
                                setState(() => _pediatricPatientSearch = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              addButton,
            ],
          ),
          const SizedBox(height: 8),
          _pediatricPatientsManager(),
        ],
      ],
    );
  }

  Widget _specialtyClinicManager(ClinicKind kind) {
    final service = _serviceForClinic(kind);
    final type = _specialtyTypeFor(kind);
    final accent = switch (type) {
      SpecialtyClinicType.bariatricSurgery => const Color(0xFF7044B8),
      SpecialtyClinicType.internalMedicine => const Color(0xFF147D72),
      SpecialtyClinicType.nutrition => const Color(0xFF4A8B42),
      SpecialtyClinicType.plasticSurgery => const Color(0xFFB05D8C),
      SpecialtyClinicType.cardiovascular => const Color(0xFFD94B58),
      SpecialtyClinicType.vascularSurgery => const Color(0xFF397A98),
      SpecialtyClinicType.dermatology => const Color(0xFF588C78),
      SpecialtyClinicType.neurosurgery => const Color(0xFF6574B8),
    };
    if (type == SpecialtyClinicType.dermatology) {
      return _dermatologyClinicManager(service, accent);
    }
    if (type == SpecialtyClinicType.vascularSurgery) {
      return VascularClinicView(
        patients: _specialtyClinicPatients
            .where((patient) => patient.type == type)
            .toList(),
        isArabic: _isArabic,
        title: _serviceFor(service).label(_isArabic),
        canViewAccounts: _canViewVascularAccounts,
        loadError: _clinicRecordsError,
        onRetry: _loadOtherClinicPatients,
        onAddPatient: () => _showAddClinicPatient(kind),
        onOpenPatient: _openVascularProfile,
        onEditPatient: _editVascularPatient,
      );
    }
    final query = _specialtyPatientSearch.trim().toLowerCase();
    final patients = [
      for (final patient in _specialtyClinicPatients)
        if (patient.type == type &&
            (query.isEmpty ||
                [
                  patient.name,
                  patient.phone,
                  patient.complaint,
                  patient.goal,
                  patient.conditions.join(' '),
                ].join(' ').toLowerCase().contains(query)))
          patient,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: tr('العودة إلى العيادات', 'Back to clinics'),
              onPressed: () => setState(() => _openClinic = null),
              icon: const Icon(Icons.arrow_back_rounded),
              color: teal,
            ),
            Expanded(
              child: Text(
                _serviceFor(service).label(_isArabic),
                style: const TextStyle(
                  color: Color(0xFF172B4D),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Chip(
              avatar: Icon(Icons.people_outline_rounded, color: accent),
              label: Text(
                '${_specialtyClinicPatients.where((p) => p.type == type).length}',
              ),
              side: BorderSide(color: accent.withValues(alpha: 0.18)),
              backgroundColor: accent.withValues(alpha: 0.08),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accent, Color.lerp(accent, Colors.black, 0.22)!],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Icon(service.icon, color: Colors.white, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  _specialtyClinicSubtitle(type),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () => _showAddClinicPatient(kind),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(tr('مريض جديد', 'New patient')),
                style: FilledButton.styleFrom(
                  foregroundColor: accent,
                  backgroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _specialtyPatientSearchController,
          onChanged: (value) => setState(() => _specialtyPatientSearch = value),
          decoration: InputDecoration(
            hintText: tr(
              'ابحث بالاسم أو الهاتف أو الشكوى',
              'Search name, phone, or concern',
            ),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _specialtyPatientSearch.isEmpty
                ? null
                : IconButton(
                    tooltip: tr('مسح البحث', 'Clear search'),
                    onPressed: () {
                      _specialtyPatientSearchController.clear();
                      setState(() => _specialtyPatientSearch = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (patients.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5EAF0)),
            ),
            child: Column(
              children: [
                Icon(
                  query.isEmpty ? service.icon : Icons.search_off_rounded,
                  size: 42,
                  color: accent,
                ),
                const SizedBox(height: 12),
                Text(
                  query.isEmpty
                      ? tr('لا توجد سجلات بعد', 'No patient files yet')
                      : tr('لا توجد نتائج مطابقة', 'No matching results'),
                  style: const TextStyle(
                    color: Color(0xFF26384A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  query.isEmpty
                      ? tr(
                          'ابدأ بإنشاء ملف جديد لهذه العيادة.',
                          'Create the first patient file for this clinic.',
                        )
                      : tr(
                          'غيّر كلمات البحث وحاول مجدداً.',
                          'Try another search.',
                        ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF718096)),
                ),
                if (query.isEmpty) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _showAddClinicPatient(kind),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(tr('إنشاء ملف مريض', 'Create patient file')),
                    style: FilledButton.styleFrom(backgroundColor: accent),
                  ),
                ],
              ],
            ),
          )
        else
          for (final patient in patients)
            _specialtyPatientCard(patient, accent),
      ],
    );
  }

  Widget _dermatologyClinicManager(HospService service, Color accent) {
    final allPatients = _specialtyClinicPatients
        .where((patient) => patient.type == SpecialtyClinicType.dermatology)
        .toList();
    final query = _specialtyPatientSearch.trim().toLowerCase();
    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);
    final weekEnd = todayKey.add(const Duration(days: 7));
    bool matchesView(SpecialtyClinicPatient patient) {
      final conditions = patient.conditions.join(' ').toLowerCase();
      return switch (_dermatologyView) {
        DermatologyView.all => true,
        DermatologyView.acne =>
          conditions.contains('acne') || conditions.contains('حب الشباب'),
        DermatologyView.chronic =>
          conditions.contains('eczema') ||
              conditions.contains('psoriasis') ||
              conditions.contains('إكزيما') ||
              conditions.contains('صدفية'),
        DermatologyView.allergy =>
          conditions.contains('allergy') ||
              conditions.contains('infection') ||
              conditions.contains('حساسية') ||
              conditions.contains('فطرية'),
        DermatologyView.hair =>
          conditions.contains('hair') ||
              conditions.contains('شعر') ||
              patient.complaint.toLowerCase().contains('hair'),
      };
    }

    final patients = allPatients.where((patient) {
      final searchable = [
        patient.name,
        patient.phone,
        patient.complaint,
        patient.conditions.join(' '),
      ].join(' ').toLowerCase();
      final followUp = patient.followUpDate;
      final followUpDay = followUp == null
          ? null
          : DateTime(followUp.year, followUp.month, followUp.day);
      final matchesTab = _dermatologyMainTab == DermatologyMainTab.followUps
          ? followUpDay != null && !followUpDay.isBefore(todayKey)
          : matchesView(patient);
      return matchesTab && (query.isEmpty || searchable.contains(query));
    }).toList();
    final weekFollowUps = allPatients.where((patient) {
      final date = patient.followUpDate;
      if (date == null) return false;
      final day = DateTime(date.year, date.month, date.day);
      return !day.isBefore(todayKey) && !day.isAfter(weekEnd);
    }).length;
    final views = <(DermatologyView, String, String, IconData)>[
      (DermatologyView.all, 'كل الحالات', 'All cases', Icons.grid_view_rounded),
      (
        DermatologyView.acne,
        'حب الشباب',
        'Acne',
        Icons.face_retouching_natural,
      ),
      (DermatologyView.chronic, 'مزمنة', 'Chronic', Icons.healing_rounded),
      (
        DermatologyView.allergy,
        'حساسية / عدوى',
        'Allergy / infection',
        Icons.coronavirus_outlined,
      ),
      (DermatologyView.hair, 'الشعر', 'Hair', Icons.face_3_outlined),
    ];
    const mainTabs = <(DermatologyMainTab, IconData, String, String)>[
      (
        DermatologyMainTab.cases,
        Icons.groups_rounded,
        'Patient files',
        'ملفات المرضى',
      ),
      (
        DermatologyMainTab.followUps,
        Icons.event_available_rounded,
        'Follow-ups',
        'المتابعات',
      ),
      (
        DermatologyMainTab.statistics,
        Icons.bar_chart_rounded,
        'Statistics',
        'الإحصائيات',
      ),
      (
        DermatologyMainTab.revenue,
        Icons.payments_rounded,
        'Revenue',
        'الإيرادات',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: tr('العودة إلى العيادات', 'Back to clinics'),
              onPressed: () => setState(() => _openClinic = null),
              icon: const Icon(Icons.arrow_back_rounded),
              color: teal,
            ),
            Expanded(
              child: Text(
                tr('إدارة عيادة الجلدية', 'Dermatology clinic'),
                style: const TextStyle(
                  color: Color(0xFF172B4D),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: () => _showAddClinicPatient(ClinicKind.dermatology),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
              label: Text(tr('إضافة مريض', 'Add patient')),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accent,
                Color.lerp(accent, const Color(0xFF163B32), 0.3)!,
              ],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(service.icon, color: Colors.white, size: 27),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(
                            'ملفات جلدية ومتابعات منظمة',
                            'Skin cases and follow-up overview',
                          ),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.84),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _dermatologyMetric(
                    tr('إجمالي الملفات', 'Patient files'),
                    '${allPatients.length}',
                    Icons.people_alt_outlined,
                  ),
                  const SizedBox(width: 8),
                  _dermatologyMetric(
                    tr('متابعات 7 أيام', 'Next 7 days'),
                    '$weekFollowUps',
                    Icons.event_note_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  children: [
                    for (final (tab, icon, label, arabicLabel) in mainTabs)
                      if (_canViewDermatologyAccounts ||
                          (tab != DermatologyMainTab.statistics &&
                              tab != DermatologyMainTab.revenue))
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () =>
                                setState(() => _dermatologyMainTab = tab),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: _dermatologyMainTab == tab
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    icon,
                                    size: 19,
                                    color: _dermatologyMainTab == tab
                                        ? accent
                                        : Colors.white,
                                  ),
                                  const SizedBox(height: 3),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      _isArabic ? arabicLabel : label,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: _dermatologyMainTab == tab
                                            ? const Color(0xFF315D50)
                                            : Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_canViewDermatologyAccounts &&
            _dermatologyMainTab == DermatologyMainTab.statistics)
          DermatologyAccountsView(patients: allPatients, isArabic: _isArabic)
        else if (_canViewDermatologyAccounts &&
            _dermatologyMainTab == DermatologyMainTab.revenue)
          DermatologyRevenueView(patients: allPatients, isArabic: _isArabic)
        else ...[
          TextField(
            controller: _specialtyPatientSearchController,
            onChanged: (value) =>
                setState(() => _specialtyPatientSearch = value),
            decoration: InputDecoration(
              hintText: tr(
                'ابحث بالاسم أو الهاتف أو الشكوى',
                'Search name, phone, or skin concern',
              ),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _specialtyPatientSearch.isEmpty
                  ? null
                  : IconButton(
                      tooltip: tr('مسح البحث', 'Clear search'),
                      onPressed: () {
                        _specialtyPatientSearchController.clear();
                        setState(() => _specialtyPatientSearch = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (_dermatologyMainTab == DermatologyMainTab.cases)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (view, ar, en, icon) in views)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 7),
                      child: ChoiceChip(
                        avatar: Icon(icon, size: 16),
                        label: Text(_isArabic ? ar : en),
                        selected: _dermatologyView == view,
                        selectedColor: accent.withValues(alpha: 0.15),
                        onSelected: (_) =>
                            setState(() => _dermatologyView = view),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (_dermatologyMainTab == DermatologyMainTab.followUps)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                tr(
                  'المتابعات القادمة حسب التاريخ المحدد في ملف المريض',
                  'Upcoming follow-ups based on the date saved in each patient file',
                ),
                style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
              ),
            ),
          if (patients.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE5EAF0)),
              ),
              child: Column(
                children: [
                  Icon(
                    query.isEmpty
                        ? Icons.spa_outlined
                        : Icons.search_off_rounded,
                    size: 42,
                    color: accent,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    query.isEmpty
                        ? tr(
                            'لا توجد حالات في هذا التصنيف',
                            'No cases in this category',
                          )
                        : tr('لا توجد نتائج مطابقة', 'No matching results'),
                    style: const TextStyle(
                      color: Color(0xFF26384A),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'جرّب تصنيفًا آخر أو أضف ملفًا جديدًا.',
                      'Choose another category or add a new patient file.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF718096)),
                  ),
                ],
              ),
            )
          else
            for (final patient in patients)
              _specialtyPatientCard(patient, accent),
        ],
      ],
    );
  }

  Widget _dermatologyMetric(String label, String value, IconData icon) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 10,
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

  String _specialtyClinicSubtitle(SpecialtyClinicType type) => switch (type) {
    SpecialtyClinicType.bariatricSurgery => tr(
      'متابعة منظمة للوزن والتاريخ الصحي والتقييم الجراحي',
      'A structured view of weight history and bariatric assessment',
    ),
    SpecialtyClinicType.internalMedicine => tr(
      'متابعة الشكوى والعلامات الحيوية والأمراض المزمنة',
      'Track symptoms, vital signs, and chronic conditions',
    ),
    SpecialtyClinicType.nutrition => tr(
      'ملف متكامل للعادات الغذائية والنشاط والأهداف',
      'A focused record of food habits, activity, and goals',
    ),
    SpecialtyClinicType.plasticSurgery => tr(
      'تقييم الحالة والتاريخ الجراحي وخطة الرعاية',
      'Patient assessment, surgical history, and care plan',
    ),
    SpecialtyClinicType.cardiovascular => tr(
      'متابعة الشكوى القلبية والعلامات الحيوية',
      'Track cardiovascular concerns and vital signs',
    ),
    SpecialtyClinicType.vascularSurgery => tr(
      'تقييم العوارض الوعائية والتاريخ المرضي والجراحي',
      'Assess vascular complaints, medical history, and surgical history',
    ),
    SpecialtyClinicType.dermatology => tr(
      'توثيق الشكوى الجلدية والتاريخ المرضي والعلاج',
      'Record skin concerns, medical history, and treatment',
    ),
    SpecialtyClinicType.neurosurgery => tr(
      'متابعة الأعراض العصبية والتاريخ المرضي',
      'Track neurological concerns and medical history',
    ),
  };

  void _updateSpecialtyClinicPatient(SpecialtyClinicPatient updated) {
    final index = _specialtyClinicPatients.indexWhere(
      (current) => current.id == updated.id,
    );
    if (index >= 0) {
      setState(() => _specialtyClinicPatients[index] = updated);
    }
  }

  Widget _plasticSurgeryPhotoGallery(
    SpecialtyClinicPatient patient, {
    bool modal = false,
  }) => PlasticSurgeryPhotoGallery(
    key: ValueKey('plastic-gallery-${patient.id}${modal ? '-modal' : ''}'),
    patient: patient,
    repository: _clinicPatientRepository,
    isArabic: _isArabic,
    onPatientChanged: _updateSpecialtyClinicPatient,
  );

  void _openPlasticSurgeryProfile(SpecialtyClinicPatient patient) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlasticSurgeryPatientProfilePage(
          patient: patient,
          repository: _clinicPatientRepository,
          isArabic: _isArabic,
          onPatientChanged: _updateSpecialtyClinicPatient,
        ),
      ),
    );
  }

  void _openDermatologyProfile(SpecialtyClinicPatient patient) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DermatologyPatientProfilePage(
          patient: patient,
          repository: _clinicPatientRepository,
          isArabic: _isArabic,
          onPatientChanged: _updateSpecialtyClinicPatient,
        ),
      ),
    );
  }

  void _openVascularProfile(SpecialtyClinicPatient patient) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VascularPatientProfilePage(
          patient: patient,
          repository: _clinicPatientRepository,
          isArabic: _isArabic,
          onEdit: _editVascularPatient,
          onPatientChanged: _updateSpecialtyClinicPatient,
          doctorName: _doctorName ?? '',
        ),
      ),
    );
  }

  List<String> get _medicationSuggestions => [
    for (final patient in _specialtyClinicPatients)
      if (patient.medications.trim().isNotEmpty) patient.medications,
    for (final patient in _pediatricPatients)
      if (patient.currentMedications.trim().isNotEmpty)
        patient.currentMedications,
  ];

  Future<SpecialtyClinicPatient?> _editVascularPatient(
    SpecialtyClinicPatient current, {
    bool newVisit = false,
  }) async {
    var updated = await Navigator.of(context).push<SpecialtyClinicPatient>(
      MaterialPageRoute(
        builder: (_) => SpecialtyClinicPatientFormPage(
          type: current.type,
          isArabic: _isArabic,
          clinicName: _serviceFor(
            HospService.vascularSurgeryClinic,
          ).label(_isArabic),
          medicationSuggestions: _medicationSuggestions,
          patient: current,
          newVisit: newVisit,
        ),
      ),
    );
    if (updated == null || !mounted) return null;
    int indexOfCurrent() => _specialtyClinicPatients.indexWhere(
      (patient) =>
          identical(patient, current) ||
          (current.id != null && patient.id == current.id),
    );
    // Images may have been uploaded while the form was open.
    final latestIndex = indexOfCurrent();
    if (latestIndex >= 0) {
      updated = updated.withAttachmentsFrom(
        _specialtyClinicPatients[latestIndex],
      );
    }
    if (!widget.isGuest) {
      try {
        final row = await _clinicPatientRepository.savePatient(
          service: HospService.vascularSurgeryClinic.key,
          name: updated.name,
          details: updated.toJson(),
          id: updated.id,
          createdAt: updated.createdAt,
        );
        updated = SpecialtyClinicPatient.fromJson(row);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tr(
                  'تعذر تحديث ملف المريض: ${describeClinicPatientStorageError(error)}',
                  'Could not update patient: $error',
                ),
              ),
            ),
          );
        }
        return null;
      }
    }
    if (!mounted) return null;
    final index = indexOfCurrent();
    if (index >= 0) {
      setState(() => _specialtyClinicPatients[index] = updated!);
    }
    return updated;
  }

  void _openPlasticSurgeryPhotoGallery(SpecialtyClinicPatient patient) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.9,
        child: SingleChildScrollView(
          child: _plasticSurgeryPhotoGallery(patient, modal: true),
        ),
      ),
    );
  }

  Widget _specialtyPatientCard(SpecialtyClinicPatient patient, Color accent) {
    final serviceIcon = switch (patient.type) {
      SpecialtyClinicType.bariatricSurgery =>
        HospService.bariatricSurgeryClinic.icon,
      SpecialtyClinicType.internalMedicine =>
        HospService.internalMedicineClinic.icon,
      SpecialtyClinicType.nutrition => HospService.nutritionClinic.icon,
      SpecialtyClinicType.plasticSurgery =>
        HospService.plasticSurgeryClinic.icon,
      SpecialtyClinicType.cardiovascular =>
        HospService.cardiovascularClinic.icon,
      SpecialtyClinicType.vascularSurgery =>
        HospService.vascularSurgeryClinic.icon,
      SpecialtyClinicType.dermatology => HospService.dermatologyClinic.icon,
      SpecialtyClinicType.neurosurgery => HospService.neurosurgeryClinic.icon,
    };
    final detailRows = <(String, String)>[
      if (patient.phone.isNotEmpty) (tr('الهاتف', 'Phone'), patient.phone),
      if (patient.formattedAge.isNotEmpty) ('Age', patient.formattedAge),
      if (patient.whatsapp.isNotEmpty)
        (tr('واتساب', 'WhatsApp'), patient.whatsapp),
      if (patient.address.isNotEmpty)
        (tr('العنوان', 'Address'), patient.address),
      if (patient.birthDate != null)
        (
          tr('تاريخ الميلاد', 'Birth date'),
          _formatClinicDate(patient.birthDate!),
        ),
      if (patient.sex.isNotEmpty)
        (
          tr('النوع', 'Sex'),
          switch (patient.sex) {
            'male' => tr('ذكر', 'Male'),
            'female' => tr('أنثى', 'Female'),
            _ => tr('غير محدد', 'Not recorded'),
          },
        ),
      if (patient.type == SpecialtyClinicType.dermatology &&
          patient.dermatology.skinType.isNotEmpty)
        (tr('نوع البشرة', 'Skin type'), patient.dermatology.skinType),
      if (patient.type == SpecialtyClinicType.dermatology &&
          patient.dermatology.bodyAreas.isNotEmpty)
        (
          tr('مناطق الإصابة', 'Affected areas'),
          patient.dermatology.bodyAreas.join('، '),
        ),
      if (patient.type == SpecialtyClinicType.dermatology &&
          patient.dermatology.procedures.isNotEmpty)
        (
          tr('الإجراءات', 'Procedures'),
          [
            for (final item in patient.dermatology.procedures)
              '${item.name} (${item.completedSessions}/${item.totalSessions})',
          ].join('، '),
        ),
      if (patient.complaint.isNotEmpty)
        (tr('الشكوى / الهدف', 'Concern / goal'), patient.complaint),
      if (patient.duration.isNotEmpty)
        (tr('المدة', 'Duration'), patient.duration),
      if (patient.weight.isNotEmpty)
        (tr('الوزن', 'Weight'), '${patient.weight} kg'),
      if (patient.height.isNotEmpty)
        (tr('الطول', 'Height'), '${patient.height} cm'),
      if (patient.type == SpecialtyClinicType.plasticSurgery &&
          patient.bmi != null)
        (tr('مؤشر كتلة الجسم', 'BMI'), patient.bmi!.toStringAsFixed(1)),
      if (patient.waist.isNotEmpty)
        (tr('محيط الخصر', 'Waist'), '${patient.waist} cm'),
      if (patient.hipCircumference.isNotEmpty)
        (
          tr('محيط الحوض', 'Hip circumference'),
          '${patient.hipCircumference} cm',
        ),
      if (patient.bloodPressure.isNotEmpty)
        (tr('ضغط الدم', 'Blood pressure'), patient.bloodPressure),
      if (patient.pulse.isNotEmpty)
        (tr('النبض', 'Pulse'), '${patient.pulse} bpm'),
      if (patient.temperature.isNotEmpty)
        (tr('الحرارة', 'Temperature'), '${patient.temperature} °C'),
      if (patient.oxygenSaturation.isNotEmpty)
        (tr('الأكسجين', 'Oxygen saturation'), '${patient.oxygenSaturation}%'),
      if (patient.bloodGlucose.isNotEmpty)
        (tr('سكر الدم', 'Blood glucose'), patient.bloodGlucose),
      if (patient.conditions.isNotEmpty)
        (tr('حالات مصاحبة', 'Conditions'), patient.conditions.join('، ')),
      if (patient.medicalHistoryFlags.isNotEmpty)
        (
          tr('مؤشرات التاريخ الصحي', 'Medical history flags'),
          patient.medicalHistoryFlags.join('، '),
        ),
      if (patient.smokingStatus.isNotEmpty)
        (
          tr('حالة التدخين', 'Smoking status'),
          switch (patient.smokingStatus) {
            'never' => tr('لا يدخن', 'Never'),
            'current' => tr('مدخن حاليًا', 'Current'),
            'former' => tr('مدخن سابقًا', 'Former'),
            _ => tr('غير معروف', 'Unknown'),
          },
        ),
      if (patient.medicalHistory.isNotEmpty)
        (tr('التاريخ المرضي', 'Medical history'), patient.medicalHistory),
      if (patient.previousSurgeries.isNotEmpty)
        (
          tr('العمليات السابقة', 'Previous surgeries'),
          patient.previousSurgeries,
        ),
      if (patient.anesthesiaHistory.isNotEmpty)
        (tr('تاريخ التخدير', 'Anesthesia history'), patient.anesthesiaHistory),
      if (patient.allergies.isNotEmpty)
        (tr('الحساسية', 'Allergies'), patient.allergies),
      if (patient.medications.isNotEmpty)
        (tr('الأدوية الحالية', 'Current medicines'), patient.medications),
      if (patient.previousWeightTreatments.isNotEmpty)
        (
          tr('محاولات سابقة', 'Previous attempts'),
          patient.previousWeightTreatments,
        ),
      if (patient.dietHistory.isNotEmpty)
        (tr('النمط الغذائي', 'Diet pattern'), patient.dietHistory),
      if (patient.activity.isNotEmpty)
        (tr('النشاط', 'Activity'), patient.activity),
      if (patient.goal.isNotEmpty) (tr('الهدف', 'Goal'), patient.goal),
      if (patient.assessment.isNotEmpty)
        (tr('التقييم', 'Assessment'), patient.assessment),
      if (patient.plan.isNotEmpty) (tr('الخطة', 'Plan'), patient.plan),
      if (patient.followUpDate != null)
        (tr('المتابعة', 'Follow-up'), _formatClinicDate(patient.followUpDate!)),
    ];
    final summary = switch (patient.type) {
      SpecialtyClinicType.bariatricSurgery => [
        if (patient.weight.isNotEmpty) '${patient.weight} kg',
        if (patient.waist.isNotEmpty) '${patient.waist} cm',
        ...patient.conditions.take(2),
      ].join(' · '),
      SpecialtyClinicType.internalMedicine => [
        if (patient.complaint.isNotEmpty) patient.complaint,
        if (patient.bloodPressure.isNotEmpty)
          '${tr('ضغط', 'BP')} ${patient.bloodPressure}',
        if (patient.temperature.isNotEmpty) '${patient.temperature} °C',
      ].join(' · '),
      SpecialtyClinicType.nutrition => [
        if (patient.goal.isNotEmpty) patient.goal,
        if (patient.weight.isNotEmpty) '${patient.weight} kg',
        if (patient.activity.isNotEmpty) patient.activity,
      ].join(' · '),
      SpecialtyClinicType.plasticSurgery => [
        if (patient.complaint.isNotEmpty) patient.complaint,
        if (patient.bmi != null)
          '${tr('BMI', 'BMI')} ${patient.bmi!.toStringAsFixed(1)}',
        if (patient.waist.isNotEmpty)
          '${tr('الخصر', 'Waist')} ${patient.waist} cm',
        if (patient.hipCircumference.isNotEmpty)
          '${tr('الحوض', 'Hip')} ${patient.hipCircumference} cm',
        ...patient.conditions.take(2),
      ].join(' · '),
      SpecialtyClinicType.cardiovascular => [
        if (patient.complaint.isNotEmpty) patient.complaint,
        if (patient.bloodPressure.isNotEmpty)
          '${tr('ضغط', 'BP')} ${patient.bloodPressure}',
        if (patient.pulse.isNotEmpty) '${patient.pulse} bpm',
      ].join(' · '),
      SpecialtyClinicType.vascularSurgery => [
        if (patient.complaint.isNotEmpty) patient.complaint,
        if (patient.duration.isNotEmpty)
          '${tr('المدة', 'Duration')} ${patient.duration}',
        ...patient.conditions.take(2),
      ].join(' · '),
      SpecialtyClinicType.dermatology => [
        if (patient.complaint.isNotEmpty) patient.complaint,
        ...patient.conditions.take(2),
      ].join(' · '),
      SpecialtyClinicType.neurosurgery => [
        if (patient.complaint.isNotEmpty) patient.complaint,
        ...patient.conditions.take(2),
      ].join(' · '),
    };
    if (patient.type == SpecialtyClinicType.dermatology) {
      final sessionsDone = patient.dermatology.procedures.fold<int>(
        0,
        (sum, e) => sum + e.completedSessions,
      );
      final sessionsTotal = patient.dermatology.procedures.fold<int>(
        0,
        (sum, e) => sum + e.totalSessions,
      );
      Widget chip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
      return Container(
        key: ValueKey('dermatology-card-${patient.id}'),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1F7A63), Color(0xFF2E9F83), Color(0xFF7ED6BC)],
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E9F83).withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('dermatology-profile-open-${patient.id}'),
            onTap: patient.id == null
                ? null
                : () => _openDermatologyProfile(patient),
            child: Stack(
              children: [
                PositionedDirectional(
                  top: -18,
                  end: -14,
                  child: Icon(
                    Icons.spa_rounded,
                    size: 100,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                            width: 3,
                          ),
                        ),
                        child: Icon(serviceIcon, color: accent, size: 28),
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
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              summary.isEmpty
                                  ? tr(
                                      'اضغط لعرض ملف المريض',
                                      'Tap to open patient file',
                                    )
                                  : summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFE6FAF3),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (patient.formattedAge.isNotEmpty)
                                  chip(
                                    Icons.cake_outlined,
                                    patient.formattedAge,
                                  ),
                                if (sessionsTotal > 0)
                                  chip(
                                    Icons.healing_outlined,
                                    '$sessionsDone/$sessionsTotal ${tr('جلسة', 'sessions')}',
                                  ),
                                if (patient.followUpDate != null)
                                  chip(
                                    Icons.event_available_outlined,
                                    _formatClinicDate(patient.followUpDate!),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        _isArabic
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (patient.type == SpecialtyClinicType.plasticSurgery) {
      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE4EAF0)),
        ),
        child: ListTile(
          key: ValueKey('plastic-profile-open-${patient.id}'),
          onTap: () => _openPlasticSurgeryProfile(patient),
          leading: CircleAvatar(
            backgroundColor: accent.withValues(alpha: 0.12),
            child: Icon(serviceIcon, color: accent),
          ),
          title: Text(
            patient.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF26384A),
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Text(
            summary.isEmpty
                ? tr('اضغط لعرض ملف المريض', 'Tap to open patient file')
                : summary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Icon(
            _isArabic
                ? Icons.chevron_left_rounded
                : Icons.chevron_right_rounded,
            color: accent,
          ),
        ),
      );
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE4EAF0)),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.12),
          child: Icon(serviceIcon, color: accent),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                patient.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF26384A),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (patient.type == SpecialtyClinicType.dermatology)
              IconButton(
                key: ValueKey('dermatology-profile-open-${patient.id}'),
                tooltip: tr(
                  'ملف المريض والإجراءات',
                  'Patient file & procedures',
                ),
                onPressed: patient.id == null
                    ? null
                    : () => _openDermatologyProfile(patient),
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.folder_shared_outlined,
                  color: Color(0xFF2E9F83),
                ),
              ),
            if (patient.type == SpecialtyClinicType.plasticSurgery)
              IconButton(
                key: ValueKey('plastic-gallery-open-${patient.id}'),
                tooltip: tr('فتح معرض الصور', 'Open photo gallery'),
                onPressed: patient.id == null
                    ? null
                    : () => _openPlasticSurgeryPhotoGallery(patient),
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFFB05D8C),
                ),
              ),
          ],
        ),
        subtitle: Text(
          summary.isEmpty
              ? tr('اضغط لعرض تفاصيل الملف', 'Tap to view file details')
              : summary,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        children: [
          if (patient.type == SpecialtyClinicType.plasticSurgery)
            _plasticSurgeryPhotoGallery(patient),
          for (final (label, value) in detailRows)
            ListTile(
              dense: true,
              title: Text(
                label,
                style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
              ),
              subtitle: Text(value),
            ),
          if (detailRows.isEmpty)
            ListTile(
              dense: true,
              title: Text(tr('لا توجد تفاصيل إضافية', 'No additional details')),
            ),
        ],
      ),
    );
  }

  String _formatClinicDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Widget _pediatricPatientsManager() {
    const tabs = <(PediatricMainTab, IconData, String, String)>[
      (
        PediatricMainTab.visits,
        Icons.today_rounded,
        "Today's visits",
        'زيارات اليوم',
      ),
      (
        PediatricMainTab.allPatients,
        Icons.groups_rounded,
        'All children',
        'كل الأطفال',
      ),
      (
        PediatricMainTab.vaccinations,
        Icons.vaccines_rounded,
        'Vaccines',
        'التطعيمات',
      ),
      (
        PediatricMainTab.accounts,
        Icons.bar_chart_rounded,
        'Statistics',
        'الإحصائيات',
      ),
      (
        PediatricMainTab.revenue,
        Icons.payments_rounded,
        'Revenue',
        'الإيرادات',
      ),
    ];
    final patients = _pediatricPatientsForCurrentView();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F5FA8), Color(0xFF29A3F0)],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1E88E5).withValues(alpha: 0.24),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                top: -38,
                end: -30,
                child: _decorCircle(120, 0.10),
              ),
              PositionedDirectional(
                bottom: -46,
                start: -32,
                child: _decorCircle(110, 0.08),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.17),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                        child: const Icon(
                          Icons.child_care_rounded,
                          color: Colors.white,
                          size: 27,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _serviceFor(
                                HospService.pediatricsClinic,
                              ).label(_isArabic),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'PEDIATRICS • Growth, Care & Vaccines',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                color: Color(0xFFE1F3FF),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Row(
                      children: [
                        for (final (tab, icon, label, arabicLabel)
                            in tabs.where(
                              (t) =>
                                  _canViewPediatricAccounts ||
                                  (t.$1 != PediatricMainTab.accounts &&
                                      t.$1 != PediatricMainTab.revenue),
                            ))
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () =>
                                  setState(() => _pediatricMainTab = tab),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _pediatricMainTab == tab
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: _pediatricMainTab == tab
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.18,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      icon,
                                      size: 20,
                                      color: _pediatricMainTab == tab
                                          ? _pediatricSky
                                          : Colors.white,
                                    ),
                                    const SizedBox(height: 3),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        _isArabic ? arabicLabel : label,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: _pediatricMainTab == tab
                                              ? const Color(0xFF0F5FA8)
                                              : Colors.white.withValues(
                                                  alpha: 0.9,
                                                ),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_pediatricMainTab == PediatricMainTab.accounts)
          PediatricAccountsView(
            patients: _pediatricPatients,
            isArabic: _isArabic,
          )
        else if (_pediatricMainTab == PediatricMainTab.revenue)
          PediatricRevenueView(
            patients: _pediatricPatients,
            isArabic: _isArabic,
          )
        else
          ..._pediatricListSection(patients),
      ],
    );
  }

  List<Widget> _pediatricListSection(List<PediatricPatient> patients) {
    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilterChip(
            label: Text(tr('كل الزيارات', 'All visits')),
            selected: !_pediatricUpcomingOnly,
            onSelected: (_) => setState(() => _pediatricUpcomingOnly = false),
            selectedColor: const Color(0xFFEAF5FC),
          ),
          FilterChip(
            label: Text(tr('لديهم مراجعة قادمة', 'Upcoming follow-up')),
            selected: _pediatricUpcomingOnly,
            onSelected: (_) => setState(() => _pediatricUpcomingOnly = true),
            selectedColor: const Color(0xFFEAF5FC),
          ),
        ],
      ),
      const SizedBox(height: 14),
      if (_clinicRecordsError case final error?)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            children: [
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFB42318)),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _loadOtherClinicPatients,
                icon: const Icon(Icons.refresh),
                label: Text(tr('إعادة المحاولة', 'Retry')),
              ),
            ],
          ),
        ),
      if (patients.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 34),
          child: Column(
            children: [
              Icon(
                Icons.child_care_rounded,
                size: 52,
                color: _pediatricSky.withValues(alpha: 0.34),
              ),
              const SizedBox(height: 10),
              Text(
                tr('لا توجد ملفات مطابقة.', 'No matching child files.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF718096)),
              ),
            ],
          ),
        )
      else
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 760 ? 2 : 1;
            final gap = 12.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: 0,
              children: [
                for (final patient in patients)
                  SizedBox(width: width, child: _pediatricTile(patient)),
              ],
            );
          },
        ),
    ];
  }

  List<PediatricPatient> _pediatricPatientsForCurrentView() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final filtered = _pediatricPatients.where((patient) {
      if (_pediatricUpcomingOnly &&
          (patient.followUpDate == null ||
              patient.followUpDate!.isBefore(today))) {
        return false;
      }
      if (_pediatricMainTab == PediatricMainTab.visits) {
        if (!_pediatricVisitedOn(patient, today)) return false;
      }
      if (_pediatricMainTab == PediatricMainTab.vaccinations) {
        final age = patient.age();
        final hasDueDose =
            age != null &&
            dueWhoVaccineDoses(
              ageMonths: age.$1 * 12 + age.$2 + age.$3 / 30.4,
              completedIds: patient.completedVaccinationIds.toSet(),
            ).isNotEmpty;
        if (patient.vaccinationStatus !=
                PediatricVaccinationStatus.needsReview &&
            patient.completedVaccinationIds.isEmpty &&
            patient.additionalVaccinations.isEmpty &&
            !hasDueDose) {
          return false;
        }
      }
      return true;
    });
    final query = _pediatricPatientSearch.trim().toLowerCase();
    return filtered
        .where(
          (patient) =>
              query.isEmpty ||
              patient.name.toLowerCase().contains(query) ||
              patient.phone.toLowerCase().contains(query) ||
              patient.whatsapp.toLowerCase().contains(query) ||
              patient.diagnosis.toLowerCase().contains(query),
        )
        .toList();
  }

  bool _pediatricVisitedOn(PediatricPatient patient, DateTime day) {
    final visited = patient.visits.any(
      (visit) =>
          visit.date.year == day.year &&
          visit.date.month == day.month &&
          visit.date.day == day.day,
    );
    if (visited) return true;
    final created = patient.createdAt;
    return created != null &&
        created.year == day.year &&
        created.month == day.month &&
        created.day == day.day;
  }

  Widget _obgynPatientsManager() {
    const mainTabs = <(ObgynMainTab, IconData, String, String)>[
      (
        ObgynMainTab.visits,
        Icons.today_rounded,
        "Today's visits",
        'زيارات اليوم',
      ),
      (
        ObgynMainTab.visitReason,
        Icons.category_rounded,
        'Visit reason',
        'سبب الزيارة',
      ),
      (
        ObgynMainTab.accounts,
        Icons.bar_chart_rounded,
        'Statistics',
        'الإحصائيات',
      ),
      (ObgynMainTab.revenue, Icons.payments_rounded, 'Revenue', 'الإيرادات'),
    ];
    const reasonTabs = <(ObgynPatientTab, String)>[
      (ObgynPatientTab.antenatal, 'Antenatal'),
      (ObgynPatientTab.gynecology, 'Gynecology'),
      (ObgynPatientTab.postnatal, 'Postnatal'),
      (ObgynPatientTab.fertility, 'Fertility'),
    ];
    const dateFilters = <(ObgynDateFilter, String)>[
      (ObgynDateFilter.week, 'This week'),
      (ObgynDateFilter.month, 'This month'),
      (ObgynDateFilter.custom, 'Custom range'),
    ];
    final patients = _obgynPatientsForCurrentTab();
    final customDateRange = _obgynCustomDateRange;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFB92F6B), Color(0xFFD6457F)],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD6457F).withValues(alpha: 0.22),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                top: -38,
                end: -30,
                child: _decorCircle(120, 0.10),
              ),
              PositionedDirectional(
                bottom: -46,
                start: -32,
                child: _decorCircle(110, 0.08),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.17),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                        child: const Icon(
                          Icons.pregnant_woman_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _serviceFor(
                                HospService.obgynClinic,
                              ).label(_isArabic),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'OB/GYN • Women & Pregnancy Care',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                color: Color(0xFFFFDDEA),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Row(
                      children: [
                        for (final (tab, icon, label, arabicLabel)
                            in mainTabs.where(
                              (t) =>
                                  _canViewObgynAccounts ||
                                  (t.$1 != ObgynMainTab.accounts &&
                                      t.$1 != ObgynMainTab.revenue),
                            ))
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => setState(() => _obgynMainTab = tab),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _obgynMainTab == tab
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: _obgynMainTab == tab
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.18,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      icon,
                                      size: 20,
                                      color: _obgynMainTab == tab
                                          ? _obgynRose
                                          : Colors.white,
                                    ),
                                    const SizedBox(height: 3),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        _isArabic ? arabicLabel : label,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: _obgynMainTab == tab
                                              ? const Color(0xFF9B2C62)
                                              : Colors.white.withValues(
                                                  alpha: 0.9,
                                                ),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_obgynMainTab == ObgynMainTab.accounts)
          ObgynAccountsView(patients: _clinicPatients, isArabic: _isArabic)
        else if (_obgynMainTab == ObgynMainTab.revenue)
          ObgynRevenueView(patients: _clinicPatients, isArabic: _isArabic)
        else
          ..._obgynListSection(
            patients,
            customDateRange,
            dateFilters,
            reasonTabs,
          ),
      ],
    );
  }

  List<Widget> _obgynListSection(
    List<ClinicPatient> patients,
    DateTimeRange? customDateRange,
    List<(ObgynDateFilter, String)> dateFilters,
    List<(ObgynPatientTab, String)> reasonTabs,
  ) {
    return [
      const SizedBox(height: 10),
      if (_obgynMainTab == ObgynMainTab.visits)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (filter, label) in dateFilters)
              ChoiceChip(
                label: Text(label),
                selected: _obgynDateFilter == filter,
                onSelected: (selected) {
                  if (selected) {
                    _selectObgynDateFilter(filter);
                  } else {
                    setState(() => _obgynDateFilter = ObgynDateFilter.today);
                  }
                },
                selectedColor: const Color(0xFFEAF5FC),
                labelStyle: TextStyle(
                  color: _obgynDateFilter == filter
                      ? const Color(0xFF2463C5)
                      : const Color(0xFF52657A),
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        )
      else
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (tab, label) in reasonTabs)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: _obgynPatientTab == tab,
                    onSelected: (selected) {
                      if (selected) setState(() => _obgynPatientTab = tab);
                    },
                    selectedColor: _obgynRose.withValues(alpha: 0.18),
                    labelStyle: TextStyle(
                      color: _obgynPatientTab == tab
                          ? const Color(0xFF9B2C62)
                          : const Color(0xFF52657A),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      if (_obgynMainTab == ObgynMainTab.visits &&
          _obgynDateFilter == ObgynDateFilter.custom &&
          customDateRange != null) ...[
        const SizedBox(height: 8),
        Text(
          '${_formatObgynDate(customDateRange.start)} – ${_formatObgynDate(customDateRange.end)}',
          style: const TextStyle(
            color: Color(0xFF52657A),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
      const SizedBox(height: 14),
      if (_isLoadingObgynPatients)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_obgynPatientsError case final error?)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            children: [
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFB42318)),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _loadObgynPatients,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        )
      else if (patients.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Text(
            _obgynMainTab == ObgynMainTab.visits
                ? 'لا توجد زيارات في هذه الفترة.'
                : 'لا توجد مريضة في هذا التصنيف بعد.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF718096)),
          ),
        )
      else
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 760 ? 2 : 1;
            final gap = 12.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: 0,
              children: [
                for (final patient in patients)
                  SizedBox(width: width, child: _obgynPatientTile(patient)),
              ],
            );
          },
        ),
    ];
  }

  List<ClinicPatient> _obgynPatientsForCurrentTab() {
    final Iterable<ClinicPatient> filtered;
    if (_obgynMainTab == ObgynMainTab.visits) {
      filtered = _clinicPatients.where(_isInSelectedObgynDateRange);
    } else {
      filtered = switch (_obgynPatientTab) {
        ObgynPatientTab.antenatal => _clinicPatients.where(
          (patient) => patient.visitType == 'Antenatal',
        ),
        ObgynPatientTab.gynecology => _clinicPatients.where(
          (patient) => patient.visitType == 'Gynecology',
        ),
        ObgynPatientTab.postnatal => _clinicPatients.where(
          (patient) => patient.visitType == 'Postnatal',
        ),
        ObgynPatientTab.fertility => _clinicPatients.where(
          (patient) => patient.visitType == 'Fertility',
        ),
      };
    }
    final patients = filtered.toList()
      ..sort((first, second) {
        if (_obgynMainTab == ObgynMainTab.visits &&
            _obgynDateFilter == ObgynDateFilter.today) {
          final firstQueue = first.queueNumber;
          final secondQueue = second.queueNumber;
          if (firstQueue != null && secondQueue != null) {
            final queueOrder = firstQueue.compareTo(secondQueue);
            if (queueOrder != 0) return queueOrder;
          } else if (firstQueue != null) {
            return -1;
          } else if (secondQueue != null) {
            return 1;
          }
          return first.createdAt.compareTo(second.createdAt);
        }
        return second.createdAt.compareTo(first.createdAt);
      });
    final query = _obgynPatientSearch.trim().toLowerCase();
    if (query.isEmpty) return patients;
    return patients
        .where(
          (patient) =>
              patient.name.toLowerCase().contains(query) ||
              patient.phone.toLowerCase().contains(query) ||
              patient.whatsappNumber.toLowerCase().contains(query),
        )
        .toList();
  }

  bool _isInSelectedObgynDateRange(ClinicPatient patient) {
    final date = DateTime(
      patient.createdAt.year,
      patient.createdAt.month,
      patient.createdAt.day,
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final customRange = _obgynCustomDateRange;
    return switch (_obgynDateFilter) {
      ObgynDateFilter.today => date == today,
      ObgynDateFilter.week =>
        !date.isBefore(
              today.subtract(Duration(days: today.weekday - DateTime.monday)),
            ) &&
            date.isBefore(
              today
                  .subtract(Duration(days: today.weekday - DateTime.monday))
                  .add(const Duration(days: 7)),
            ),
      ObgynDateFilter.month =>
        date.year == today.year && date.month == today.month,
      ObgynDateFilter.custom =>
        customRange != null &&
            !date.isBefore(
              DateTime(
                customRange.start.year,
                customRange.start.month,
                customRange.start.day,
              ),
            ) &&
            date.isBefore(
              DateTime(
                customRange.end.year,
                customRange.end.month,
                customRange.end.day,
              ).add(const Duration(days: 1)),
            ),
    };
  }

  Future<void> _selectObgynDateFilter(ObgynDateFilter filter) async {
    if (filter != ObgynDateFilter.custom) {
      setState(() => _obgynDateFilter = filter);
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange:
          _obgynCustomDateRange ?? DateTimeRange(start: today, end: today),
      helpText: 'Select visit date range',
      cancelText: 'Cancel',
      saveText: 'Apply',
    );
    if (range == null || !mounted) return;
    setState(() {
      _obgynDateFilter = ObgynDateFilter.custom;
      _obgynCustomDateRange = range;
    });
  }

  String _formatObgynDate(DateTime date) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year}';
  }

  Widget _obgynPatientTile(ClinicPatient patient) {
    return ObgynPatientSummaryCard(
      patient: patient,
      showChevron: true,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ObgynPatientProfilePage(
            patient: patient,
            repository: widget.isGuest ? null : _obgynPatientRepository,
            onPatientChanged: _replaceObgynPatient,
            onPatientDeleted: _removeObgynPatient,
            doctorName: _doctorName ?? '',
          ),
        ),
      ),
    );
  }

  void _removeObgynPatient(ClinicPatient patient) {
    if (!mounted) return;
    setState(
      () => _clinicPatients.removeWhere(
        (p) =>
            identical(p, patient) || (patient.id != null && p.id == patient.id),
      ),
    );
  }

  void _replaceObgynPatient(ClinicPatient updated) {
    if (!mounted) return;
    final index = _clinicPatients.indexWhere((p) => p.id == updated.id);
    if (index == -1) return;
    setState(() => _clinicPatients[index] = updated);
  }

  Future<void> _editPediatricPatient(
    PediatricPatient current, {
    bool newVisit = false,
  }) async {
    var updated = await Navigator.of(context).push<PediatricPatient>(
      MaterialPageRoute(
        builder: (_) => PediatricPatientFormPage(
          isArabic: _isArabic,
          patient: current,
          newVisit: newVisit,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    await _savePediatricPatientUpdate(current, updated);
  }

  Future<void> _savePediatricPatientUpdate(
    PediatricPatient current,
    PediatricPatient updated,
  ) async {
    if (!widget.isGuest) {
      try {
        final row = await _clinicPatientRepository.savePatient(
          service: HospService.pediatricsClinic.key,
          name: updated.name,
          details: updated.toJson(),
          id: updated.id,
          createdAt: updated.createdAt,
        );
        updated = PediatricPatient.fromJson(row);
      } on Exception catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tr(
                  'تعذر تحديث ملف الطفل: ${describeClinicPatientStorageError(error)}',
                  'Could not update child: $error',
                ),
              ),
            ),
          );
        }
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      final index = _pediatricPatients.indexWhere(
        (patient) =>
            identical(patient, current) ||
            (current.id != null && patient.id == current.id),
      );
      if (index >= 0) _pediatricPatients[index] = updated;
    });
  }

  Widget _pediatricTile(PediatricPatient child) {
    final color = child.isBoy ? _pediatricSky : const Color(0xFFEC5B9A);
    final deep = child.isBoy
        ? const Color(0xFF0B3E8A)
        : const Color(0xFF8E1F59);
    final age = child.age();
    final ageText = age == null
        ? ''
        : age.$1 > 0
        ? tr('${age.$1} سنة و ${age.$2} شهر', '${age.$1}y ${age.$2}m')
        : age.$2 > 0
        ? tr('${age.$2} شهر', '${age.$2}m')
        : tr('${age.$3} يوم', '${age.$3}d');
    final concern = child.diagnosis.isNotEmpty
        ? '${tr('تشخيص', 'Diagnosis')}: ${child.diagnosis}'
        : child.complaint.isNotEmpty
        ? '${tr('شكوى', 'Complaint')}: ${child.complaint}'
        : child.reasons.isNotEmpty
        ? child.reasons.join(' · ')
        : '';
    final vaccineCount = child.completedVaccinationIds
        .where((id) => whoVaccineSchedule.any((dose) => dose.id == id))
        .length;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [deep, color, color.withValues(alpha: 0.84)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PediatricPatientProfilePage(
                patient: child,
                isArabic: _isArabic,
                onEdit: () {
                  Navigator.of(context).pop();
                  _editPediatricPatient(child);
                },
                onNewVisit: () {
                  Navigator.of(context).pop();
                  _editPediatricPatient(child, newVisit: true);
                },
                onAddAdditionalVaccination: (vaccination) {
                  Navigator.of(context).pop();
                  final updated = PediatricPatient.fromJson({
                    'id': child.id,
                    'patient_name': child.name,
                    'created_at': child.createdAt?.toIso8601String(),
                    'details': {
                      ...child.toJson(),
                      'additional_vaccinations': [
                        ...child.additionalVaccinations.map(
                          (item) => item.toJson(),
                        ),
                        vaccination.toJson(),
                      ],
                    },
                  });
                  _savePediatricPatientUpdate(child, updated);
                },
              ),
            ),
          ),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Icon(
                    child.isBoy ? Icons.boy_rounded : Icons.girl_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        child.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (ageText.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.cake_outlined,
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.84),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              ageText,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (child.visitType.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          switch (child.visitType) {
                            'exam' => tr('كشف', 'Examination'),
                            'follow_up' => tr('متابعة', 'Follow-up'),
                            _ => tr('أخرى', 'Other'),
                          },
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                      if (child.address.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.84),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                child.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (concern.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(
                          concern,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      if (child.allergies.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: Color(0xFFFFE1E1),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${tr('حساسية', 'Allergy')}: ${child.allergies}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFD32F2F),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (child.followUpDate != null) ...[
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(
                              Icons.event_available_outlined,
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${tr('المراجعة', 'Follow-up')}: ${child.followUpDate!.day.toString().padLeft(2, '0')}/${child.followUpDate!.month.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                color: color,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (vaccineCount > 0 ||
                          child.additionalVaccinations.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF2E7D32,
                            ).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.vaccines_rounded,
                                color: Color(0xFF2E7D32),
                                size: 14,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                tr(
                                  '$vaccineCount/${whoVaccineSchedule.length} جرعة أساسية',
                                  '$vaccineCount/${whoVaccineSchedule.length} core doses',
                                ),
                                style: const TextStyle(
                                  color: Color(0xFF2E7D32),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: tr('تعديل الملف', 'Edit profile'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _editPediatricPatient(child),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                    if (child.phone.trim().isNotEmpty ||
                        child.whatsapp.trim().isNotEmpty)
                      ClinicContactButtons(
                        phone: child.phone,
                        whatsApp: child.whatsapp,
                        size: 31,
                      ),
                    const SizedBox(height: 4),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _queueCard({bool expanded = false}) {
    final visible = expanded ? _queue : _queue.take(4);
    return _panel(
      Column(
        children: [
          _cardHeader(
            tr('قائمة الانتظار المباشرة', 'Live waiting list'),
            tr('تحديثات فورية للعيادات', 'Real-time clinic updates'),
            action: FilledButton.icon(
              onPressed: _callNext,
              icon: const Icon(Icons.campaign_outlined, size: 16),
              label: Text(tr('استدعاء التالي', 'Call next')),
            ),
          ),
          const SizedBox(height: 15),
          for (final entry in visible) _queueRow(entry),
        ],
      ),
    );
  }

  Widget _queueRow(QueueEntry entry) {
    final status = switch (entry.status) {
      QueueStatus.serving => (
        tr('يتم خدمته', 'Serving'),
        const Color(0xFFDCF6F5),
        const Color(0xFF087B83),
      ),
      QueueStatus.waiting => (
        tr('في الانتظار', 'Waiting'),
        const Color(0xFFFFF3DF),
        const Color(0xFFA55D00),
      ),
      QueueStatus.completed => (
        tr('مكتمل', 'Completed'),
        const Color(0xFFEAF0F5),
        const Color(0xFF5C7083),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFEEF2F6))),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: entry.status == QueueStatus.serving
                ? const Color(0xFFDCF6F5)
                : const Color(0xFFEDF3F8),
            child: Text(
              entry.number.split('-').last,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF405B75),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.patient}${entry.priority ? ' • VIP' : ''}',
                  style: const TextStyle(
                    color: Color(0xFF263E59),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.number} · ${entry.clinic} · ${entry.time}',
                  style: const TextStyle(
                    color: Color(0xFF8495A8),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: status.$2,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status.$1,
              style: TextStyle(
                color: status.$3,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _appointmentsCard({bool expanded = false}) {
    const appointments = [
      (
        '09:30',
        'Mariam Hassan',
        'Cardiology · Dr. Ahmed Saleh',
        Color(0xFF2563EB),
      ),
      (
        '09:45',
        'Omar Khaled',
        'Cardiology · Dr. Ahmed Saleh',
        Color(0xFF7C3AED),
      ),
      ('10:00', 'Noura Ali', 'Dermatology · Dr. Mona Fathy', Color(0xFF059669)),
      (
        '10:15',
        'Yousef Adel',
        'Orthopedics · Dr. Karim Samir',
        Color(0xFFEA580C),
      ),
    ];
    return _panel(
      Column(
        children: [
          _cardHeader(
            tr('جدول اليوم', "Today's schedule"),
            'Thursday, 18 October',
            action: FilledButton(
              onPressed: _showNewAppointment,
              child: Text('+ ${tr('موعد', 'Appointment')}'),
            ),
          ),
          const SizedBox(height: 15),
          for (final item in appointments.take(
            expanded ? appointments.length : 3,
          ))
            Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFEEF2F6))),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      item.$1,
                      style: const TextStyle(
                        color: Color(0xFF526A84),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: item.$4,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$2,
                          style: const TextStyle(
                            color: Color(0xFF263E59),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.$3,
                          style: const TextStyle(
                            color: Color(0xFF8495A8),
                            fontSize: 10,
                          ),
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

  Widget _patientsCard() {
    const patients = [
      ('Mariam Hassan', 'MR-104822', '47', 'Today, 09:20'),
      ('Omar Khaled', 'MR-103910', '34', 'Today, 09:35'),
      ('Noura Ali', 'MR-102715', '29', 'Today, 09:50'),
      ('Yousef Adel', 'MR-101064', '55', 'Today, 10:05'),
    ];
    final results = patients.where(
      (patient) => '${patient.$1} ${patient.$2}'.toLowerCase().contains(
        _search.toLowerCase(),
      ),
    );
    return _panel(
      Column(
        children: [
          _cardHeader(
            tr('آخر المرضى', 'Recent patients'),
            tr('ملفات المرضى', 'Patient records'),
            action: FilledButton(
              onPressed: _showNewAppointment,
              child: Text('+ ${tr('مريض جديد', 'New patient')}'),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            onChanged: (value) => setState(() => _search = value),
            textAlign: _rtl ? TextAlign.right : TextAlign.left,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: tr(
                'ابحث بالاسم أو رقم الملف',
                'Search name or medical record',
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
          const SizedBox(height: 10),
          for (final patient in results)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFEEF2F6))),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFFE0F3F7),
                    child: Text(
                      patient.$1.split(' ').map((word) => word[0]).join(),
                      style: const TextStyle(
                        color: teal,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          patient.$1,
                          style: const TextStyle(
                            color: Color(0xFF263E59),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${patient.$2} · ${patient.$3} ${tr('سنة', 'years')}',
                          style: const TextStyle(
                            color: Color(0xFF8495A8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    patient.$4,
                    style: const TextStyle(
                      color: Color(0xFF667B91),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _panel(Widget child) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE8EEF4)),
    ),
    child: child,
  );
}

extension IterableFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

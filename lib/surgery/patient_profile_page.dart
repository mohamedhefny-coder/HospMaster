import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:hospmaster/auth/account_button.dart';
import 'package:hospmaster/shared/photo_tools.dart';
import 'package:url_launcher/url_launcher.dart';

import 'patient_follow_up_sheet_page.dart';
import 'patient_repository.dart';

const Color _ink = Color(0xFF16324F);
const Color _muted = Color(0xFF5B6B7B);
const Color _line = Color(0xFFD9E1EA);
const Color _canvas = Color(0xFFF4F7FC);
const Color _complaintBackground = Color(0xFFFFF0F1);
const Color _historyBackground = Color(0xFFF2EEFF);
const Color _vitalsBackground = Color(0xFFEDF5FF);
const Color _labsBackground = Color(0xFFECF8F0);
const Color _imagingBackground = Color(0xFFE8F7FA);
const Color _operativeBackground = Color(0xFFFFF5DF);
const Color _treatmentBackground = Color(0xFFFFF0F6);
const Color _ordersBackground = Color(0xFFECF8F4);

/// Read-only profile that shows everything stored for a patient.
class PatientProfilePage extends StatefulWidget {
  final PatientRecord patient;
  final SurgeryPatientRepository? repository;

  const PatientProfilePage({super.key, required this.patient, this.repository});

  @override
  State<PatientProfilePage> createState() => _PatientProfilePageState();
}

class _PatientProfilePageState extends State<PatientProfilePage> {
  late PatientRecord _patient = widget.patient;
  late final SurgeryPatientRepository _repository =
      widget.repository ?? SurgeryPatientRepository();
  Future<Uint8List>? _photoFuture;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  void _loadPhoto() {
    final path = _patient.photoPath;
    _photoFuture = path == null ? null : _repository.downloadFile(path);
  }

  Future<void> _callPatient(String phone) async {
    final numbers = phone
        .split(RegExp(r'[,;\n]+'))
        .map((number) => number.replaceAll(RegExp(r'[\s-]'), '').trim())
        .where((number) => number.isNotEmpty)
        .toList(growable: false);
    if (numbers.isEmpty) return;

    final number = numbers.length == 1
        ? numbers.first
        : await showDialog<String>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('اختر رقم الاتصال'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: numbers
                    .map(
                      (number) => ListTile(
                        leading: const Icon(Icons.phone_outlined),
                        title: Text(number, textDirection: TextDirection.ltr),
                        onTap: () => Navigator.of(dialogContext).pop(number),
                      ),
                    )
                    .toList(),
              ),
            ),
          );
    if (number == null || !mounted) return;

    try {
      final launched = await launchUrl(
        Uri(scheme: 'tel', path: number),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تعذر فتح تطبيق الاتصال')));
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('تعذر فتح تطبيق الاتصال: $error')));
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<PatientRecord>(
      MaterialPageRoute(
        builder: (_) => PatientDetailsPage(
          patient: _patient,
          department: _patient.department,
          repository: _repository,
        ),
      ),
    );
    if (saved == null || !mounted) return;

    setState(() {
      _patient = saved;
      _loadPhoto();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم تحديث بيانات المريض')));
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف المريض'),
          content: Text('هل تريد حذف ${_patient.name} وكل بياناته نهائيًا؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _isBusy = true);
    try {
      await _repository.deletePatient(_patient);
      messenger.showSnackBar(const SnackBar(content: Text('تم حذف المريض')));
      navigator.pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('فشل حذف المريض: ${describeSupabaseError(error)}'),
        ),
      );
    }
  }

  Future<void> _toggleOrder(int index, bool done) async {
    final previous = _patient;
    final orders = [
      for (var i = 0; i < previous.doctorOrders.length; i++)
        DoctorOrder(
          text: previous.doctorOrders[i].text,
          createdAt: previous.doctorOrders[i].createdAt,
          operationList: previous.doctorOrders[i].operationList,
          operationDate: previous.doctorOrders[i].operationDate,
          done: i == index ? done : previous.doctorOrders[i].done,
        ),
    ];
    final updated = previous.copyWith(doctorOrders: orders);
    setState(() => _patient = updated);

    try {
      final saved = await _repository.savePatient(
        updated.withUpdatedFieldAudit(
          previous: previous,
          updatedBy: currentPatientAuditActor(),
        ),
      );
      if (!mounted) return;
      setState(() => _patient = saved);
    } catch (error) {
      if (!mounted) return;
      setState(() => _patient = previous);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('تعذر تحديث الأمر: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final patient = _patient;
    final accent = SurgeryDepartment.accent(patient.department);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _canvas,
        appBar: AppBar(
          title: const Text('الملف السريري'),
          centerTitle: true,
          actions: [
            const AccountButton(),
            IconButton(
              tooltip: 'تعديل',
              onPressed: _isBusy ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'حذف',
              onPressed: _isBusy ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: SafeArea(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_canvas, Color(0xFFEAF0FA)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
              children: [
                _buildHeader(patient, accent),
                _buildComplaint(patient, accent),
                _buildHistory(patient, accent),
                _buildDailyTimeline(patient, accent),
                _buildTests(
                  title: 'التحاليل المعملية',
                  icon: Icons.biotech_outlined,
                  tests: patient.labs,
                  accent: accent,
                  backgroundColor: _labsBackground,
                  audit: patient.fieldAudit['labs'],
                ),
                _buildTests(
                  title: 'الأشعة والفحوصات',
                  icon: Icons.medical_information_outlined,
                  tests: patient.imaging,
                  accent: accent,
                  backgroundColor: _imagingBackground,
                  audit: patient.fieldAudit['imaging'],
                ),
                _buildOperative(patient, accent),
                _buildTreatment(patient, accent),
                _buildDoctorOrders(patient, accent),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(PatientRecord patient, Color accent) {
    final photoFuture = _photoFuture;
    final hasBasicData =
        patient.fileNumber.isNotEmpty ||
        patient.roomNumber.isNotEmpty ||
        (patient.statusLabel.isNotEmpty && patient.statusLabel != 'جديد') ||
        patient.diagnosis.isNotEmpty ||
        patient.doctor.isNotEmpty ||
        patient.residence.isNotEmpty ||
        patient.phone.isNotEmpty ||
        patient.admissionDate != null ||
        patient.dischargeDate != null;

    Widget avatar(Widget child) => Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.2),
        border: Border.all(color: Colors.white, width: 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );

    const fallbackAvatar = Icon(Icons.person, color: Colors.white, size: 36);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.lerp(accent, Colors.white, 0.08)!,
            Color.lerp(accent, Colors.black, 0.38)!,
          ],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              avatar(
                photoFuture == null
                    ? fallbackAvatar
                    : FutureBuilder<Uint8List>(
                        future: photoFuture,
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            return Image.memory(
                              snapshot.data!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => fallbackAvatar,
                            );
                          }
                          return fallbackAvatar;
                        },
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            patient.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _PatientFieldAuditMarker(
                          label: 'اسم المريض',
                          audit: patient.fieldAudit['name'],
                          color: Colors.white,
                        ),
                      ],
                    ),
                    if (patient.currentAge.isNotEmpty)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              patient.currentAge,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          _PatientFieldAuditMarker(
                            label: 'العمر',
                            audit: patient.fieldAudit['age'],
                            color: Colors.white,
                          ),
                        ],
                      ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ],
          ),
          if (hasBasicData) ...[
            const SizedBox(height: 10),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.24)),
            const SizedBox(height: 8),
            const Text(
              'البيانات الأساسية',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            LayoutBuilder(
              builder: (context, constraints) {
                final cellWidth = (constraints.maxWidth - 8) / 2;
                final roomFilePhoneFields = <Widget>[
                  if (patient.roomNumber.isNotEmpty)
                    _headerInfo(
                      label: 'الغرفة',
                      value: patient.roomNumber,
                      icon: Icons.bed_outlined,
                      audit: patient.fieldAudit['room_number'],
                    ),
                  if (patient.fileNumber.isNotEmpty)
                    _headerInfo(
                      label: 'رقم الملف',
                      value: patient.fileNumber,
                      icon: Icons.folder_open_outlined,
                      audit: patient.fieldAudit['file_number'],
                    ),
                  if (patient.phone.isNotEmpty)
                    SizedBox(
                      height: 48,
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'الاتصال بالمريض',
                              onPressed: () => _callPatient(patient.phone),
                              icon: const Icon(Icons.call_outlined),
                              color: Colors.white,
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.14,
                                ),
                              ),
                            ),
                            _PatientFieldAuditMarker(
                              label: 'رقم الهاتف',
                              audit: patient.fieldAudit['phone'],
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                ];
                final fields = <Widget>[
                  if (patient.diagnosis.isNotEmpty)
                    SizedBox(
                      width: constraints.maxWidth,
                      child: _headerInfo(
                        label: 'التشخيص',
                        value: patient.diagnosis,
                        icon: Icons.medical_information_outlined,
                        audit: patient.fieldAudit['diagnosis'],
                      ),
                    ),
                  if (roomFilePhoneFields.isNotEmpty)
                    SizedBox(
                      width: constraints.maxWidth,
                      child: Row(
                        children: [
                          for (
                            var index = 0;
                            index < roomFilePhoneFields.length;
                            index++
                          ) ...[
                            if (index > 0) const SizedBox(width: 6),
                            Expanded(child: roomFilePhoneFields[index]),
                          ],
                        ],
                      ),
                    ),
                  if (patient.statusLabel.isNotEmpty &&
                      patient.statusLabel != 'جديد')
                    SizedBox(
                      width: cellWidth,
                      child: _headerInfo(
                        label: 'الحالة',
                        value: patient.statusLabel,
                        icon: Icons.flag_outlined,
                        audit: patient.fieldAudit['status_label'],
                      ),
                    ),
                  if (patient.doctor.isNotEmpty)
                    SizedBox(
                      width: cellWidth,
                      child: _headerInfo(
                        label: 'الطبيب المعالج',
                        value: patient.doctor,
                        icon: Icons.medical_services_outlined,
                        audit: patient.fieldAudit['doctor'],
                      ),
                    ),
                  if (patient.residence.isNotEmpty)
                    SizedBox(
                      width: cellWidth,
                      child: _headerInfo(
                        label: 'محل الإقامة',
                        value: patient.residence,
                        icon: Icons.home_outlined,
                        audit: patient.fieldAudit['residence'],
                      ),
                    ),
                  if (patient.admissionDate != null)
                    SizedBox(
                      width: cellWidth,
                      child: _headerInfo(
                        label: 'تاريخ الدخول',
                        value: formatPatientDate(patient.admissionDate!),
                        icon: Icons.login_outlined,
                        audit: patient.fieldAudit['admission_date'],
                      ),
                    ),
                  if (patient.dischargeDate != null)
                    SizedBox(
                      width: cellWidth,
                      child: _headerInfo(
                        label: 'تاريخ الخروج',
                        value: formatPatientDate(patient.dischargeDate!),
                        icon: Icons.logout_outlined,
                        audit: patient.fieldAudit['discharge_date'],
                      ),
                    ),
                ];
                return Wrap(spacing: 8, runSpacing: 8, children: fields);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _headerInfo({
    required String label,
    required String value,
    required IconData icon,
    required PatientFieldAudit? audit,
    bool ltr = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: Colors.white.withValues(alpha: 0.9)),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: ltr
                            ? TextDirection.ltr
                            : TextDirection.rtl,
                        textAlign: ltr ? TextAlign.right : TextAlign.start,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _PatientFieldAuditMarker(
                      label: label,
                      audit: audit,
                      color: Colors.white,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComplaint(PatientRecord patient, Color accent) {
    return _SectionCard(
      icon: Icons.sick_outlined,
      title: 'Complaint',
      accent: accent,
      backgroundColor: _complaintBackground,
      compact: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LabeledChips(
            label: 'Signs',
            values: patient.signs,
            accent: accent,
            audit: patient.fieldAudit['signs'],
          ),
          Divider(
            height: 9,
            thickness: 1,
            color: accent.withValues(alpha: 0.16),
          ),
          _LabeledChips(
            label: 'Symptoms',
            values: patient.symptoms,
            accent: accent,
            audit: patient.fieldAudit['symptoms'],
          ),
        ],
      ),
    );
  }

  Widget _buildHistory(PatientRecord patient, Color accent) {
    return _SectionCard(
      icon: Icons.history_edu_outlined,
      title: 'History',
      accent: accent,
      backgroundColor: _historyBackground,
      compact: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LabeledChips(
            label: 'Past history',
            values: patient.pastHistory,
            accent: accent,
            audit: patient.fieldAudit['past_history'],
          ),
          Divider(
            height: 9,
            thickness: 1,
            color: accent.withValues(alpha: 0.16),
          ),
          _LabeledChips(
            label: 'Operation history',
            values: patient.operationHistory,
            accent: accent,
            audit: patient.fieldAudit['operation_history'],
          ),
        ],
      ),
    );
  }

  Widget _buildDailyTimeline(PatientRecord patient, Color accent) {
    final byDate = <DateTime, Map<VitalShift, VitalReading>>{};
    for (final reading in patient.vitalReadings) {
      final day = DateTime(
        reading.date.year,
        reading.date.month,
        reading.date.day,
      );
      byDate.putIfAbsent(day, () => {})[reading.shift] = reading;
    }
    final assessmentsByDate =
        <DateTime, Map<VitalShift, DailyPatientAssessment>>{};
    for (final assessment in patient.dailyAssessments) {
      final day = DateTime(
        assessment.date.year,
        assessment.date.month,
        assessment.date.day,
      );
      assessmentsByDate.putIfAbsent(day, () => {})[assessment.shift] =
          assessment;
    }
    // Oldest day first; the latest day is expanded.
    final days = {...byDate.keys, ...assessmentsByDate.keys}.toList()
      ..sort((a, b) => a.compareTo(b));
    final hasLegacyData =
        patient.drains.isNotEmpty ||
        patient.physicalExamination.trim().isNotEmpty;

    return _SectionCard(
      icon: Icons.timeline_rounded,
      title: 'المتابعة اليومية',
      accent: accent,
      backgroundColor: _vitalsBackground,
      trailing: _PatientFieldAuditMarker(
        label: 'المتابعة اليومية',
        audit:
            patient.fieldAudit['daily_assessments'] ??
            patient.fieldAudit['vital_readings'],
      ),
      child: days.isEmpty && !hasLegacyData
          ? const _EmptyHint()
          : Column(
              children: [
                if (patient.ageInMonths == null &&
                    patient.vitalReadings.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7E6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'أدخل عمر المريض لتحديد المجال المرجعي للنبض والتنفس.',
                      style: TextStyle(color: _ink, fontSize: 12),
                    ),
                  ),
                for (var index = 0; index < days.length; index++)
                  _VitalsDayCard(
                    day: days[index],
                    readings: byDate[days[index]] ?? const {},
                    previousReadings: index > 0
                        ? byDate[days[index - 1]]
                        : null,
                    assessments: assessmentsByDate[days[index]] ?? const {},
                    ageInMonths: patient.ageInMonths,
                    fieldAudit: patient.fieldAudit,
                    accent: accent,
                    initiallyExpanded: index == days.length - 1,
                  ),
                if (hasLegacyData)
                  _legacyDailyData(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final drain in patient.drains)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${drain.name} · ${drain.nature} · ${drain.volume} mL'
                              '${drain.duration.isEmpty ? '' : ' · ${drain.duration} hours'}',
                              textDirection: TextDirection.ltr,
                            ),
                          ),
                        if (patient.physicalExamination.trim().isNotEmpty)
                          Text(patient.physicalExamination),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildTests({
    required String title,
    required IconData icon,
    required List<PatientTest> tests,
    required Color accent,
    required Color backgroundColor,
    required PatientFieldAudit? audit,
  }) {
    return _SectionCard(
      icon: icon,
      title: title,
      accent: accent,
      backgroundColor: backgroundColor,
      trailing: _PatientFieldAuditMarker(label: title, audit: audit),
      child: tests.isEmpty
          ? const _EmptyHint()
          : Column(
              children: [
                for (final test in tests)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FBFF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                test.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _ink,
                                ),
                              ),
                            ),
                            _PatientFieldAuditMarker(
                              label: test.name,
                              audit: audit,
                            ),
                          ],
                        ),
                        if (test.result.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(test.result),
                        ],
                        if (test.images.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          _PatientAttachmentGallery(
                            attachments: test.images,
                            repository: _repository,
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _legacyDailyData({required Widget child}) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 4),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'بيانات سابقة غير مؤرخة',
          style: TextStyle(
            color: _muted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        child,
      ],
    ),
  );

  Widget _buildOperative(PatientRecord patient, Color accent) {
    return _SectionCard(
      icon: Icons.content_cut_outlined,
      title: 'Last operative details',
      accent: accent,
      backgroundColor: _operativeBackground,
      trailing: _PatientFieldAuditMarker(
        label: 'تفاصيل آخر عملية',
        audit: patient.fieldAudit['last_operative_details'],
      ),
      child: patient.lastOperativeDetails.isEmpty
          ? const _EmptyHint()
          : Text(patient.lastOperativeDetails),
    );
  }

  Widget _buildTreatment(PatientRecord patient, Color accent) {
    final hasTreatment = patient.currentTreatment.isNotEmpty;

    return _SectionCard(
      icon: Icons.medication_outlined,
      title: 'العلاج الحالي',
      accent: accent,
      backgroundColor: _treatmentBackground,
      child: !hasTreatment && patient.currentDose.isEmpty
          ? const _EmptyHint()
          : Column(
              children: [
                _InfoRow(
                  label: 'الدواء',
                  value: patient.currentTreatment,
                  audit: patient.fieldAudit['current_treatment'],
                ),
                _InfoRow(
                  label: 'التفاصيل',
                  value: patient.currentTreatmentDetail,
                  audit: patient.fieldAudit['current_treatment_detail'],
                ),
                _InfoRow(
                  label: 'الجرعة',
                  value: patient.currentDose,
                  audit: patient.fieldAudit['current_dose'],
                ),
              ],
            ),
    );
  }

  Widget _buildDoctorOrders(PatientRecord patient, Color accent) {
    final orders = patient.doctorOrders;

    return _SectionCard(
      icon: Icons.assignment_outlined,
      title: 'Doctor orders',
      accent: accent,
      backgroundColor: _ordersBackground,
      trailing: _PatientFieldAuditMarker(
        label: 'أوامر الطبيب',
        audit: patient.fieldAudit['doctor_orders'],
      ),
      child: orders.isEmpty
          ? const _EmptyHint()
          : Column(
              children: [
                for (var i = 0; i < orders.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: orders[i].done
                          ? const Color(0xFFF1FBF5)
                          : const Color(0xFFFDFEFF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _line),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: orders[i].done,
                          onChanged: (value) => _toggleOrder(i, value ?? false),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                orders[i].text,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  decoration: orders[i].done
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              Text(
                                '${formatPatientDate(orders[i].createdAt)} - ${formatPatientTime(orders[i].createdAt)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _muted,
                                ),
                              ),
                              if (orders[i].operationList != null)
                                Text(
                                  '${orders[i].operationList!.label} · ${formatPatientDate(orders[i].operationDate ?? orders[i].createdAt)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF1E6FD9),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        _PatientFieldAuditMarker(
                          label: 'أمر الطبيب',
                          audit: patient.fieldAudit['doctor_orders'],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _PatientAttachmentGallery extends StatefulWidget {
  const _PatientAttachmentGallery({
    required this.attachments,
    required this.repository,
  });

  final List<PatientAttachment> attachments;
  final SurgeryPatientRepository repository;

  @override
  State<_PatientAttachmentGallery> createState() =>
      _PatientAttachmentGalleryState();
}

class _PatientAttachmentGalleryState extends State<_PatientAttachmentGallery> {
  late List<Future<Uint8List>> _imageFutures;

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  @override
  void didUpdateWidget(covariant _PatientAttachmentGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attachments != widget.attachments ||
        oldWidget.repository != widget.repository) {
      _loadImages();
    }
  }

  void _loadImages() {
    _imageFutures = [
      for (final attachment in widget.attachments)
        widget.repository.downloadFile(attachment.path),
    ];
  }

  Future<void> _openGallery(int index) async {
    await showPhotoGalleryViewer(
      context,
      images: _imageFutures,
      initialIndex: index,
    );
  }

  Widget _imageTile(int index) {
    final attachment = widget.attachments[index];
    return SizedBox(
      width: 96,
      child: Column(
        children: [
          SizedBox(
            height: 92,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Material(
                color: _canvas,
                child: FutureBuilder<Uint8List>(
                  future: _imageFutures[index],
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text(
                          'تعذر تحميل الصورة',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10, color: _muted),
                        ),
                      );
                    }
                    final bytes = snapshot.data;
                    if (bytes == null) {
                      return const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      );
                    }
                    return InkWell(
                      onTap: () => _openGallery(index),
                      child: Image.memory(bytes, fit: BoxFit.contain),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            attachment.uploadedAt == null
                ? 'تاريخ غير محدد'
                : formatPatientDate(attachment.uploadedAt!),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      for (var index = 0; index < widget.attachments.length; index++)
        _imageTile(index),
    ],
  );
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color accent;
  final Color backgroundColor;
  final Widget child;
  final Widget? trailing;
  final bool compact;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.accent,
    required this.backgroundColor,
    required this.child,
    this.trailing,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: compact ? 8 : 10),
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(compact ? 6 : 7),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, size: 20, color: accent),
                      ),
                      SizedBox(width: compact ? 7 : 9),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                  SizedBox(height: compact ? 8 : 10),
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PatientFieldAuditMarker extends StatelessWidget {
  final String label;
  final PatientFieldAudit? audit;
  final Color color;

  const _PatientFieldAuditMarker({
    required this.label,
    required this.audit,
    this.color = _muted,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'سجل تعديل: $label',
      onPressed: () => showDialog<void>(
        context: context,
        builder: (_) => _AuditDialog(label: label, audit: audit),
      ),
      icon: Icon(Icons.info_outline, size: 16, color: color),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
    );
  }
}

/// Who last edited a field, with the day and the 12-hour time.
class _AuditDialog extends StatelessWidget {
  final String label;
  final PatientFieldAudit? audit;

  const _AuditDialog({required this.label, required this.audit});

  Widget _infoTile({
    required IconData icon,
    required Color color,
    required String caption,
    required Widget value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(caption, style: TextStyle(color: color, fontSize: 11)),
            const SizedBox(height: 4),
            value,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final updatedAt = audit?.updatedAt?.toLocal();
    final updatedBy = audit?.updatedBy.trim() ?? '';
    final time = updatedAt == null ? null : formatPatientTime12(updatedAt);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(label, style: const TextStyle(fontSize: 16)),
        content: updatedBy.isEmpty
            ? const Text('لا يوجد سجل سابق لهذا الحقل.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1585A6), Color(0xFF102A43)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: Color(0x33FFFFFF),
                            child: Icon(
                              Icons.person_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'By :',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              updatedBy,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (updatedAt != null && time != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _infoTile(
                          icon: Icons.calendar_month_rounded,
                          color: const Color(0xFF1E6FD9),
                          caption: formatPatientWeekday(updatedAt),
                          value: Text(
                            formatPatientDate(updatedAt),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _infoTile(
                          icon: Icons.schedule_rounded,
                          color: const Color(0xFFE09B00),
                          caption: 'الساعة',
                          value: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  time.time,
                                  style: const TextStyle(
                                    color: _ink,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  time.period,
                                  style: const TextStyle(
                                    color: Color(0xFFE09B00),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final PatientFieldAudit? audit;

  const _InfoRow({required this.label, required this.value, this.audit});

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(color: _muted)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, color: _ink),
            ),
          ),
          _PatientFieldAuditMarker(label: label, audit: audit),
        ],
      ),
    );
  }
}

class _LabeledChips extends StatelessWidget {
  final String label;
  final List<String> values;
  final Color accent;
  final PatientFieldAudit? audit;

  const _LabeledChips({
    required this.label,
    required this.values,
    required this.accent,
    required this.audit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            _PatientFieldAuditMarker(label: label, audit: audit),
            const SizedBox(width: 8),
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: values.isEmpty
                    ? const [
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 5),
                          child: Text(
                            'لا توجد بيانات',
                            style: TextStyle(color: _muted, fontSize: 12),
                          ),
                        ),
                      ]
                    : [
                        for (final value in values)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Text(
                              value,
                              style: TextStyle(
                                color: Color.lerp(accent, Colors.black, 0.3),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

enum _VitalMetric {
  bloodPressure,
  heartRate,
  respiratoryRate,
  oxygenSaturation,
  temperature,
  consciousness;

  String get label => switch (this) {
    bloodPressure => 'BP',
    heartRate => 'HR',
    respiratoryRate => 'RR',
    oxygenSaturation => 'SpO₂',
    temperature => 'Temp.',
    consciousness => 'الوعي',
  };

  String get auditKey => switch (this) {
    bloodPressure => 'bp',
    heartRate => 'hr',
    respiratoryRate => 'rr',
    oxygenSaturation => 'spo2',
    temperature => 'temp',
    consciousness => 'conscious_level',
  };

  String value(VitalReading? reading) => switch (this) {
    bloodPressure => reading?.bp ?? '',
    heartRate => reading?.hr ?? '',
    respiratoryRate => reading?.rr ?? '',
    oxygenSaturation => reading?.spo2 ?? '',
    temperature => reading?.temp ?? '',
    consciousness => reading?.consciousLevel ?? '',
  };
}

class _VitalReferenceRange {
  final double min;
  final double max;
  final double? secondMin;
  final double? secondMax;
  final String label;

  const _VitalReferenceRange({
    required this.min,
    required this.max,
    this.secondMin,
    this.secondMax,
    required this.label,
  });
}

_VitalReferenceRange? _referenceRange(
  _VitalMetric metric,
  double? ageInMonths,
) {
  // Pediatric HR/RR/BP bands reuse the app's reference pages. Adult ranges
  // follow MedlinePlus: https://medlineplus.gov/ency/article/002341.htm.
  final pediatricBand = ageInMonths == null
      ? null
      : ageInMonths < 3
      ? 0
      : ageInMonths < 12
      ? 1
      : ageInMonths < 36
      ? 2
      : ageInMonths < 72
      ? 3
      : ageInMonths < 144
      ? 4
      : ageInMonths < 216
      ? 5
      : null;

  switch (metric) {
    case _VitalMetric.heartRate:
      if (ageInMonths == null) return null;
      const ranges = [
        (110.0, 160.0),
        (90.0, 150.0),
        (80.0, 125.0),
        (70.0, 115.0),
        (60.0, 100.0),
        (60.0, 100.0),
      ];
      final range = pediatricBand == null
          ? (60.0, 100.0)
          : ranges[pediatricBand];
      return _VitalReferenceRange(
        min: range.$1,
        max: range.$2,
        label: '${range.$1.toInt()}–${range.$2.toInt()} نبضة/دقيقة',
      );
    case _VitalMetric.respiratoryRate:
      if (ageInMonths == null) return null;
      const ranges = [
        (30.0, 60.0),
        (25.0, 45.0),
        (20.0, 30.0),
        (20.0, 25.0),
        (14.0, 22.0),
        (12.0, 18.0),
      ];
      final range = pediatricBand == null
          ? (12.0, 18.0)
          : ranges[pediatricBand];
      return _VitalReferenceRange(
        min: range.$1,
        max: range.$2,
        label: '${range.$1.toInt()}–${range.$2.toInt()} نفس/دقيقة',
      );
    case _VitalMetric.bloodPressure:
      return _VitalReferenceRange(
        min: 90,
        max: 145,
        secondMin: 50,
        secondMax: 95,
        label: '90–145/50–95 mmHg',
      );
    case _VitalMetric.oxygenSaturation:
      // Healthy sea-level reference range: https://www.ncbi.nlm.nih.gov/books/NBK525974/.
      return const _VitalReferenceRange(min: 95, max: 100, label: '95–100%');
    case _VitalMetric.temperature:
      return const _VitalReferenceRange(
        min: 36.5,
        max: 37.3,
        label: '36.5–37.3 °C',
      );
    case _VitalMetric.consciousness:
      return null;
  }
}

List<double> _vitalNumbers(String value) => RegExp(r'-?\d+(?:[.,]\d+)?')
    .allMatches(value)
    .map((match) {
      return double.parse(match.group(0)!.replaceAll(',', '.'));
    })
    .toList(growable: false);

bool _isOutsideReference(
  _VitalMetric metric,
  String value,
  _VitalReferenceRange? range,
) {
  if (range == null || value.isEmpty) return false;
  if (metric == _VitalMetric.bloodPressure) {
    return isBloodPressureOutsideNormalRange(value);
  }
  final numbers = _vitalNumbers(value);
  if (numbers.isEmpty) return false;
  return numbers.first < range.min || numbers.first > range.max;
}

String? _vitalTrend(String current, String? previous) {
  if (previous == null || current.isEmpty || previous.isEmpty) return null;
  final currentValues = _vitalNumbers(current);
  final previousValues = _vitalNumbers(previous);
  if (currentValues.isEmpty || previousValues.isEmpty) return null;

  final difference = currentValues.first - previousValues.first;
  if (difference == 0) return null;
  final change = difference.abs() == difference.abs().roundToDouble()
      ? difference.abs().toStringAsFixed(0)
      : difference.abs().toStringAsFixed(1);
  final arrow = difference > 0 ? '↑' : '↓';
  return '$arrow$change';
}

class _VitalsDayCard extends StatefulWidget {
  final DateTime day;
  final Map<VitalShift, VitalReading> readings;
  final Map<VitalShift, VitalReading>? previousReadings;
  final Map<VitalShift, DailyPatientAssessment> assessments;
  final double? ageInMonths;
  final Map<String, PatientFieldAudit> fieldAudit;
  final Color accent;
  final bool initiallyExpanded;

  const _VitalsDayCard({
    required this.day,
    required this.readings,
    required this.previousReadings,
    required this.assessments,
    required this.ageInMonths,
    required this.fieldAudit,
    required this.accent,
    required this.initiallyExpanded,
  });

  @override
  State<_VitalsDayCard> createState() => _VitalsDayCardState();
}

class _VitalsDayCardState extends State<_VitalsDayCard> {
  late bool _expanded;

  DateTime get day => widget.day;
  Map<VitalShift, VitalReading> get readings => widget.readings;
  Map<VitalShift, VitalReading>? get previousReadings =>
      widget.previousReadings;
  Map<VitalShift, DailyPatientAssessment> get assessments => widget.assessments;
  int get _drainCount =>
      assessments.values.fold(0, (sum, item) => sum + item.drains.length);
  bool get _hasExamination => assessments.values.any(
    (item) => item.physicalExamination.trim().isNotEmpty,
  );
  double? get ageInMonths => widget.ageInMonths;
  Map<String, PatientFieldAudit> get fieldAudit => widget.fieldAudit;
  Color get accent => widget.accent;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  Widget _summaryMetric(_VitalMetric metric) {
    final morning = metric.value(readings[VitalShift.morning]);
    final evening = metric.value(readings[VitalShift.evening]);
    if (morning.isEmpty && evening.isEmpty) return const SizedBox.shrink();

    final range = _referenceRange(metric, ageInMonths);
    final morningOutside = _isOutsideReference(metric, morning, range);
    final eveningOutside = _isOutsideReference(metric, evening, range);
    final outside = morningOutside || eveningOutside;
    final valueStyle = TextStyle(
      color: outside ? const Color(0xFFB91C1C) : _ink,
      fontSize: 10,
      fontWeight: FontWeight.w700,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: outside ? const Color(0xFFFEE2E2) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: outside ? const Color(0xFFFCA5A5) : _line),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${metric.label} ',
              style: const TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (morning.isNotEmpty)
              TextSpan(text: 'ص $morning', style: valueStyle),
            if (morning.isNotEmpty && evening.isNotEmpty)
              const TextSpan(text: '  '),
            if (evening.isNotEmpty)
              TextSpan(text: 'م $evening', style: valueStyle),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }

  Widget _shiftHeader(String title, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _valueCell(_VitalMetric metric, VitalShift shift) {
    final reading = readings[shift];
    final value = metric.value(reading);
    final previous = metric.value(previousReadings?[shift]);
    final range = _referenceRange(metric, ageInMonths);
    final outside = _isOutsideReference(metric, value, range);
    final trend = _vitalTrend(value, previous);
    final audit = fieldAudit[patientVitalAuditKey(day, shift, metric.auditKey)];

    return Expanded(
      child: Tooltip(
        message: range == null
            ? 'لا يوجد مجال رقمي محدد لهذا القياس'
            : 'المجال المرجعي: ${range.label}',
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: outside ? const Color(0xFFFEE2E2) : Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: outside ? const Color(0xFFFCA5A5) : _line,
            ),
          ),
          alignment: Alignment.center,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 3,
            children: [
              Text(
                value.isEmpty ? '—' : value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: outside ? const Color(0xFFB91C1C) : _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (trend != null)
                Tooltip(
                  message: metric == _VitalMetric.bloodPressure
                      ? 'تغير الضغط الانقباضي عن اليوم السابق لنفس الفترة'
                      : 'التغير عن اليوم السابق لنفس الفترة',
                  child: Text(
                    trend,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (value.isNotEmpty || audit != null)
                _PatientFieldAuditMarker(
                  label: '${metric.label} - ${shift.label}',
                  audit: audit,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const morningColor = Color(0xFFE09B00);
    const eveningColor = Color(0xFF4A5BD0);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: ExpansionTile(
        key: PageStorageKey<String>('vitals-${day.toIso8601String()}'),
        initiallyExpanded: _expanded,
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        title: Row(
          children: [
            Icon(Icons.calendar_today_outlined, size: 16, color: accent),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatPatientDate(day),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                Text(
                  formatPatientWeekday(day),
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
            if (!_expanded) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    if (readings.isNotEmpty)
                      Expanded(
                        child: SingleChildScrollView(
                          key: PageStorageKey<String>(
                            'vitals-summary-${day.toIso8601String()}',
                          ),
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final metric in _VitalMetric.values) ...[
                                _summaryMetric(metric),
                                const SizedBox(width: 5),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (_drainCount > 0) ...[
                      if (readings.isNotEmpty) const SizedBox(width: 6),
                      _dailyCountChip(
                        Icons.water_drop_outlined,
                        '$_drainCount',
                      ),
                    ],
                    if (_hasExamination)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 5),
                        child: _dailyCountChip(
                          Icons.medical_information_outlined,
                          'فحص',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
        onExpansionChanged: (expanded) {
          setState(() => _expanded = expanded);
        },
        children: [
          if (readings.isNotEmpty) ...[
            if (previousReadings != null)
              const Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  'التغير عن اليوم السابق المسجل',
                  style: TextStyle(color: _muted, fontSize: 10),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                const SizedBox(
                  width: 48,
                  child: Text(
                    'العلامة',
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ),
                _shiftHeader('صباحًا', morningColor),
                const SizedBox(width: 6),
                _shiftHeader('مساءً', eveningColor),
              ],
            ),
            const Divider(height: 10, color: _line),
            for (
              var index = 0;
              index < _VitalMetric.values.length;
              index++
            ) ...[
              if (index > 0) const SizedBox(height: 5),
              Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Text(
                      _VitalMetric.values[index].label,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _valueCell(_VitalMetric.values[index], VitalShift.morning),
                  const SizedBox(width: 6),
                  _valueCell(_VitalMetric.values[index], VitalShift.evening),
                ],
              ),
            ],
          ],
          if (_drainCount > 0) ...[
            if (readings.isNotEmpty) const SizedBox(height: 12),
            const Divider(height: 1, color: _line),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.water_drop_outlined, size: 17, color: _ink),
                const SizedBox(width: 6),
                const Text(
                  'المصارف',
                  style: TextStyle(fontWeight: FontWeight.w700, color: _ink),
                ),
                const Spacer(),
                _PatientFieldAuditMarker(
                  label: 'المصارف',
                  audit: fieldAudit['daily_assessments'],
                ),
              ],
            ),
            for (final shift in VitalShift.values)
              if (assessments[shift]?.drains.isNotEmpty ?? false) ...[
                _shiftTag(shift),
                for (final drain in assessments[shift]!.drains)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 22,
                      top: 3,
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '${drain.name} · ${drain.nature} · ${drain.volume} mL'
                        '${drain.duration.isEmpty ? '' : ' · ${drain.duration} hours'}',
                        style: const TextStyle(color: _ink, fontSize: 12),
                      ),
                    ),
                  ),
              ],
          ],
          if (_hasExamination) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: _line),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.medical_information_outlined,
                  size: 17,
                  color: _ink,
                ),
                const SizedBox(width: 6),
                const Text(
                  'الفحص السريري',
                  style: TextStyle(fontWeight: FontWeight.w700, color: _ink),
                ),
                const Spacer(),
                _PatientFieldAuditMarker(
                  label: 'الفحص السريري',
                  audit: fieldAudit['daily_assessments'],
                ),
              ],
            ),
            for (final shift in VitalShift.values)
              if (assessments[shift]?.physicalExamination.trim().isNotEmpty ??
                  false) ...[
                _shiftTag(shift),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 22, top: 3),
                  child: Text(
                    assessments[shift]!.physicalExamination,
                    style: const TextStyle(color: _ink, fontSize: 12),
                  ),
                ),
              ],
          ],
        ],
      ),
    );
  }

  Widget _shiftTag(VitalShift shift) {
    final morning = shift == VitalShift.morning;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 22, top: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: morning ? const Color(0xFFFFF4CC) : const Color(0xFFE4E9FF),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          shift.label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: morning ? const Color(0xFFB7791F) : const Color(0xFF4A5BD0),
          ),
        ),
      ),
    );
  }

  Widget _dailyCountChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: accent),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(color: accent, fontSize: 10)),
      ],
    ),
  );
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint();

  @override
  Widget build(BuildContext context) {
    return const Text('لا توجد بيانات', style: TextStyle(color: _muted));
  }
}

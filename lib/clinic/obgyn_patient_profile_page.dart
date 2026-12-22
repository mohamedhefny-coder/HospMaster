import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/clinic_contact_actions.dart';
import 'package:hospmaster/clinic/obgyn_document_actions.dart';
import 'package:hospmaster/clinic/obgyn_documents.dart';
import 'package:hospmaster/clinic/obgyn_patient_form_page.dart';
import 'package:hospmaster/clinic/obgyn_patient_repository.dart';
import 'package:hospmaster/clinic/obgyn_records.dart';
import 'package:hospmaster/clinic/obgyn_widgets.dart';
import 'package:hospmaster/clinic/obgyn_followup_sections.dart';
import 'package:hospmaster/shared/photo_tools.dart';

const _rose = Color(0xFFD6457F);
const _roseDark = Color(0xFF8F2858);
const _violet = Color(0xFF7C4DFF);
const _teal = Color(0xFF0EA5A4);
const _amber = Color(0xFFF59E0B);
const _blue = Color(0xFF3B82F6);
const _red = Color(0xFFEF4444);
const _ink = Color(0xFF1E1B3A);
const _muted = Color(0xFF6B7280);

const _chipPalette = [_rose, _violet, _teal, _amber, _blue];

class ObgynPatientProfilePage extends StatefulWidget {
  const ObgynPatientProfilePage({
    super.key,
    required this.patient,
    this.repository,
    this.onPatientChanged,
    this.onPatientDeleted,
    this.doctorName = '',
  });

  final ClinicPatient patient;

  /// Needed to attach photos; without it the photos section is read-only.
  final ObgynPatientRepository? repository;
  final ValueChanged<ClinicPatient>? onPatientChanged;

  /// When set, the profile offers deleting the patient file.
  final ValueChanged<ClinicPatient>? onPatientDeleted;
  final String doctorName;

  @override
  State<ObgynPatientProfilePage> createState() =>
      _ObgynPatientProfilePageState();
}

class _ObgynPatientProfilePageState extends State<ObgynPatientProfilePage> {
  static const _maxImageBytes = 10 * 1024 * 1024;

  late ClinicPatient patient = widget.patient;
  final _urls = <String, Future<String>>{};
  bool _reportedImageError = false;
  bool _busy = false;

  Future<void> _showReport() async {
    final repository = widget.repository;
    final id = patient.id;
    await showObgynDocumentActions(
      context,
      title: 'تقرير حالة المريضة',
      fileName: obgynPatientReportFileName(patient.name),
      patient: patient,
      repository: repository,
      whatsAppMessage:
          'مرحبًا ${patient.name}، أرسلنا لك تقريرك الطبي باللغة العربية بصيغة PDF من عيادة النساء والتوليد. افتحي الرابط لتنزيل الملف:',
      build: () async {
        final hasRecords = repository != null && id != null;
        return buildObgynReportPdf(
          patient: patient,
          doctorName: widget.doctorName,
          visits: hasRecords ? await repository.fetchVisits(id) : const [],
          scans: hasRecords ? await repository.fetchUltrasounds(id) : const [],
        );
      },
    );
  }

  Future<void> _showPrescription() async {
    final data = await showObgynPrescriptionSheet(
      context,
      patient: patient,
      doctorName: widget.doctorName,
    );
    if (data == null || !mounted) return;
    await showObgynDocumentActions(
      context,
      title: 'الروشتة',
      fileName: 'prescription_${_fileStamp()}',
      patient: patient,
      repository: widget.repository,
      whatsAppMessage:
          'مرحبًا ${patient.name}، هذه روشتتك من عيادة النساء والتوليد:',
      build: () => buildPrescriptionPdf(patient: patient, data: data),
    );
  }

  String _fileStamp() {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _deletePatient() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: _red, size: 34),
        title: const Text('حذف ملف المريضة؟'),
        content: Text(
          'سيتم حذف ملف ${patient.name} نهائيًا مع كل زياراته وفحوصات السونار '
          'والصور والمستندات، ولا يمكن التراجع.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: _red),
            child: const Text('حذف نهائيًا'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      if (widget.repository != null && patient.id != null) {
        await widget.repository!.deletePatient(patient);
      }
      widget.onPatientDeleted?.call(patient);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('تم حذف الملف')));
    } on Exception catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(describeObgynPatientStorageError(error))),
      );
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _documentActions() {
    Widget button(
      IconData icon,
      String label,
      List<Color> colors,
      VoidCallback onTap,
    ) => Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _busy ? null : onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: colors.last.withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 19),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Row(
      children: [
        button(Icons.assignment_rounded, 'تقرير الحالة', const [
          Color(0xFF1E6FD9),
          Color(0xFF22A38A),
        ], _showReport),
        const SizedBox(width: 10),
        button(Icons.medication_rounded, 'كتابة روشتة', const [
          _violet,
          _rose,
        ], _showPrescription),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final gestationalAge = patient.pregnant ? patient.gestationalAge() : null;
    final expectedDelivery = patient.pregnant ? patient.edd : null;
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF4F1FA),
      appBar: AppBar(
        title: const Text(
          'ملف المريضة · Patient profile',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: _ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        actions: [
          if (widget.onPatientDeleted != null)
            PopupMenuButton<String>(
              tooltip: 'المزيد',
              onSelected: (value) {
                if (value == 'delete') _deletePatient();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded, color: _red),
                      SizedBox(width: 8),
                      Text('حذف الملف', style: TextStyle(color: _red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Stack(
        children: [
          const _AuroraBackground(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _hero(context, gestationalAge, expectedDelivery),
                      const SizedBox(height: 12),
                      _documentActions(),
                      const SizedBox(height: 12),
                      _obstetric(gestationalAge, expectedDelivery),
                      const SizedBox(height: 12),
                      _visit(),
                      const SizedBox(height: 12),
                      _history(),
                      const SizedBox(height: 12),
                      _photos(),
                      if (widget.repository != null && patient.id != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: ObgynFollowUpSections(
                            repository: widget.repository!,
                            patient: patient,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(
    BuildContext context,
    (int, int)? gestationalAge,
    DateTime? expectedDelivery,
  ) {
    final status = _visitStatus(patient.visitType);
    final initials = _initials(patient.name);
    final hasContact =
        patient.phone.trim().isNotEmpty ||
        patient.whatsappNumber.trim().isNotEmpty;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_roseDark, _rose, _violet],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _rose.withValues(alpha: 0.30),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -50,
            end: -30,
            child: _orb(160, Colors.white.withValues(alpha: 0.10)),
          ),
          PositionedDirectional(
            bottom: -60,
            start: -36,
            child: _orb(140, _amber.withValues(alpha: 0.18)),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initials.isEmpty ? 'M' : initials,
                        style: const TextStyle(
                          color: _roseDark,
                          fontSize: 20,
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
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (patient.age.trim().isNotEmpty)
                            _heroChip(
                              Icons.cake_outlined,
                              '${patient.age} سنة',
                            ),
                          if (patient.bloodGroup.trim().isNotEmpty)
                            _heroChip(
                              Icons.bloodtype_outlined,
                              patient.bloodGroup,
                            ),
                          _heroChip(status.$2, status.$1),
                        ],
                      ),
                    ),
                    if (hasContact) ...[
                      const SizedBox(width: 10),
                      ClinicContactButtons(
                        phone: patient.phone,
                        whatsApp: patient.whatsappNumber,
                        size: 40,
                      ),
                    ],
                  ],
                ),
                if (patient.pregnant && gestationalAge != null) ...[
                  const SizedBox(height: 14),
                  _pregnancyProgress(gestationalAge, expectedDelivery),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pregnancyProgress((int, int) age, DateTime? edd) {
    final progress = ((age.$1 * 7 + age.$2) / 280).clamp(0.0, 1.0);
    return _heroGlass(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pregnant_woman_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${age.$1} أسبوع · ${age.$2} يوم',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (edd != null)
                Text(
                  'EDD ${_formatDate(edd)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD166)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroGlass(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: child,
    );
  }

  Widget _heroChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _obstetric((int, int)? gestationalAge, DateTime? expectedDelivery) {
    final extras = <(String, String, IconData, Color)>[
      (
        'حالة الحمل · Status',
        patient.pregnant ? 'حامل' : 'غير حامل',
        Icons.favorite_border_rounded,
        patient.pregnant ? _rose : _muted,
      ),
      if (patient.lmp != null)
        (
          'آخر دورة · LMP',
          _formatDate(patient.lmp!),
          Icons.event_outlined,
          _violet,
        ),
      if (expectedDelivery != null)
        (
          'موعد الولادة · EDD',
          _formatDate(expectedDelivery),
          Icons.event_available_rounded,
          _teal,
        ),
      if (gestationalAge case final age?)
        (
          'عمر الحمل · GA',
          '${age.$1}w · ${age.$2}d',
          Icons.timelapse_rounded,
          _amber,
        ),
    ];
    return _section(
      'التاريخ التوليدي · Obstetric',
      Icons.pregnant_woman_rounded,
      _rose,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _gpaBadge('G', 'حمل', patient.gravida, _rose)),
              const SizedBox(width: 8),
              Expanded(child: _gpaBadge('P', 'ولادة', patient.para, _violet)),
              const SizedBox(width: 8),
              Expanded(
                child: _gpaBadge('A', 'إجهاض', patient.abortions, _amber),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _tileGrid(extras),
        ],
      ),
    );
  }

  Widget _gpaBadge(String letter, String label, Object value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.95),
            color.withValues(alpha: 0.65),
          ],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            '$letter$value',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _visit() {
    return _section(
      'تفاصيل الزيارة · Visit',
      Icons.event_note_rounded,
      _teal,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _tileGrid([
            if (patient.visitKind.isNotEmpty)
              (
                'نوع الزيارة · Visit type',
                patient.visitKindLabel,
                Icons.medical_services_outlined,
                _rose,
              ),
            if (patient.queueNumber != null)
              (
                'رقم الدور · Queue number',
                '${patient.queueNumber}',
                Icons.format_list_numbered_rounded,
                _blue,
              ),
            (
              'سبب الزيارة · Reason',
              patient.visitType,
              Icons.medical_information_rounded,
              _teal,
            ),
            (
              'التاريخ · Date',
              _formatDate(patient.createdAt),
              Icons.calendar_month_rounded,
              _blue,
            ),
            if (patient.bp.isNotEmpty)
              ('الضغط · BP', patient.bp, Icons.favorite_border, _red),
            if (patient.weight.isNotEmpty)
              (
                'الوزن · Weight',
                '${patient.weight} kg',
                Icons.monitor_weight_outlined,
                _teal,
              ),
            if (patient.height.isNotEmpty)
              ('الطول · Height', '${patient.height} cm', Icons.height, _blue),
            if (patient.bmi case final bmi?)
              (
                'BMI (الوزن الحالي)',
                bmi.toStringAsFixed(1),
                Icons.calculate_outlined,
                _violet,
              ),
          ]),
          if (patient.address.isNotEmpty) ...[
            const SizedBox(height: 8),
            _wideNote(
              'العنوان · Address',
              patient.address,
              Icons.location_on_rounded,
              _amber,
            ),
          ],
          if (patient.complaint.isNotEmpty) ...[
            const SizedBox(height: 8),
            _complaintPreview(),
          ],
        ],
      ),
    );
  }

  Widget _complaintPreview() {
    final summary = ObgynComplaintSummary.parse(patient.complaint);
    final complaint = summary.complaint.isEmpty
        ? 'عرض تفاصيل الشكوى'
        : summary.complaint;
    return InkWell(
      onTap: _showComplaintDetails,
      borderRadius: BorderRadius.circular(14),
      child: _wideNote(
        'الشكوى · اضغط لعرض التفاصيل',
        complaint,
        Icons.chat_bubble_rounded,
        _rose,
      ),
    );
  }

  Future<void> _showComplaintDetails() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) {
      final summary = ObgynComplaintSummary.parse(patient.complaint);
      final maxHeight = MediaQuery.of(context).size.height * 0.75;
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'سبب الزيارة والشكوى',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                _complaintDetail(
                  'الفئة',
                  obgynVisitTypeLabel(patient.visitType),
                  _teal,
                  Icons.medical_information_rounded,
                ),
                if (summary.complaint.isNotEmpty)
                  _complaintDetail(
                    'الشكوى الرئيسية',
                    summary.complaint,
                    _rose,
                    Icons.chat_bubble_rounded,
                  ),
                for (final detail in summary.details.entries)
                  _complaintDetail(
                    detail.key,
                    detail.value,
                    _violet,
                    Icons.notes_rounded,
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _complaintDetail(
    String label,
    String value,
    Color color,
    IconData icon,
  ) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      border: BorderDirectional(start: BorderSide(color: color, width: 3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _history() {
    return _section(
      'التاريخ المرضي · History',
      Icons.history_edu_rounded,
      _violet,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (patient.history.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (index, item) in patient.history.indexed)
                  _pill(item, _chipPalette[index % _chipPalette.length]),
              ],
            )
          else
            const _Empty('لا توجد أمراض مسجلة'),
          if (patient.drugHistory.isNotEmpty) ...[
            const SizedBox(height: 8),
            _wideNote(
              'التاريخ الدوائي · Drugs',
              patient.drugHistory,
              Icons.medication_rounded,
              _teal,
            ),
          ],
          if (patient.operativeHistory.isNotEmpty) ...[
            const SizedBox(height: 8),
            _wideNote(
              'التاريخ الجراحي · Surgeries',
              patient.operativeHistory,
              Icons.medical_services_rounded,
              _blue,
            ),
          ],
          if (patient.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            _wideNote(
              'ملاحظات · Notes',
              patient.notes,
              Icons.notes_rounded,
              _amber,
            ),
          ],
        ],
      ),
    );
  }

  Widget _photos() {
    final repository = widget.repository;
    final canEdit = repository != null && patient.id != null;
    final images = patient.images;
    return _section(
      'صور الفحوصات الطبية · Medical examination images',
      Icons.medical_information_outlined,
      _blue,
      repository == null && images.isEmpty
          ? const _Empty('لا توجد صور فحوصات طبية')
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, path) in images.indexed)
                  _photoTile(path, index, canEdit),
                if (canEdit) _addPhotoTile(),
                if (repository != null && patient.id == null && images.isEmpty)
                  const _Empty('إضافة صور الفحوصات متاحة بعد حفظ الملف'),
              ],
            ),
    );
  }

  Widget _addPhotoTile() {
    return InkWell(
      onTap: _busy ? null : _addPhotos,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: _photoSize,
        height: _photoSize,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _blue.withValues(alpha: 0.16),
              _violet.withValues(alpha: 0.16),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _blue.withValues(alpha: 0.35)),
        ),
        child: _busy
            ? const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              )
            : const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_rounded, color: _blue, size: 26),
                  SizedBox(height: 4),
                  Text(
                    'إضافة',
                    style: TextStyle(
                      color: _blue,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  static const double _photoSize = 92;

  Widget _photoTile(String path, int index, bool canEdit) {
    return SizedBox(
      width: _photoSize,
      height: _photoSize,
      child: Stack(
        children: [
          Positioned.fill(
            child: InkWell(
              onTap: () => _openViewer(index),
              borderRadius: BorderRadius.circular(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ObgynPhotoImage(
                  url: _urlFor(path),
                  fit: BoxFit.cover,
                  onRetry: () {
                    if (!mounted) return;
                    setState(() {
                      _urls.remove(path);
                      _reportedImageError = false;
                    });
                  },
                ),
              ),
            ),
          ),
          if (canEdit)
            PositionedDirectional(
              top: 4,
              end: 4,
              child: InkWell(
                onTap: _busy ? null : () => _deletePhoto(path),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 15,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<String> _urlFor(String path) => _urls.putIfAbsent(path, () async {
    try {
      return await widget.repository!.imageUrl(path);
    } on Exception catch (error) {
      if (!_reportedImageError) {
        _reportedImageError = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تعذر تحميل صورة الفحص: ${describeObgynPatientStorageError(error)}',
              ),
            ),
          );
        });
      }
      rethrow;
    }
  });

  Future<void> _openViewer(int index) {
    return showDialog<void>(
      context: context,
      builder: (_) => ObgynPhotoViewer(
        count: patient.images.length,
        initialIndex: index,
        urlAt: (i) => _urlFor(patient.images[i]),
      ),
    );
  }

  Future<void> _addPhotos() async {
    final picked = await pickPhotos(
      context,
      imageQuality: 85,
      maxWidth: 2048,
      maxHeight: 2048,
    );
    if (picked.isEmpty || !mounted) return;

    final repository = widget.repository!;
    final patientId = patient.id!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final uploaded = <String>[];
    try {
      for (final file in picked) {
        final bytes = await file.readAsBytes();
        if (bytes.lengthInBytes > _maxImageBytes) {
          throw Exception('حجم الصورة يتجاوز الحد المسموح (10 ميجابايت)');
        }
        final extension = file.name.split('.').last.toLowerCase();
        final contentType =
            file.mimeType ??
            switch (extension) {
              'png' => 'image/png',
              'webp' => 'image/webp',
              'heic' => 'image/heic',
              _ => 'image/jpeg',
            };
        uploaded.add(
          await repository.uploadImage(
            patientId,
            bytes,
            file.name,
            contentType,
          ),
        );
      }
      final images = [...patient.images, ...uploaded];
      await repository.updateImages(patientId, images);
      _applyImages(images);
    } on Exception catch (error) {
      await repository.removeImages(uploaded);
      messenger.showSnackBar(
        SnackBar(content: Text(describeObgynPatientStorageError(error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deletePhoto(String path) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الصورة؟'),
        content: const Text('سيتم حذف الصورة من ملف المريضة.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final repository = widget.repository!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final images = patient.images.where((p) => p != path).toList();
      await repository.updateImages(patient.id!, images);
      await repository.removeImages([path]);
      _applyImages(images);
    } on Exception catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(describeObgynPatientStorageError(error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _applyImages(List<String> images) {
    final updated = patient.withImages(images);
    widget.onPatientChanged?.call(updated);
    if (mounted) setState(() => patient = updated);
  }

  Widget _section(String title, IconData icon, Color color, Widget content) {
    return ObgynGlassSection(
      title: title,
      icon: icon,
      color: color,
      child: content,
    );
  }

  Widget _tileGrid(
    List<(String, String, IconData, Color)> items, {
    int minColumns = 1,
  }) {
    final available = items
        .where((item) => item.$2.trim().isNotEmpty)
        .toList(growable: false);
    if (available.isEmpty) return const _Empty('لا توجد بيانات مسجلة');
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600
            ? 3
            : constraints.maxWidth >= 300
            ? 2
            : 1;
        final count = columns < minColumns ? minColumns : columns;
        final width = (constraints.maxWidth - 8 * (count - 1)) / count;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, value, icon, color) in available)
              SizedBox(width: width, child: _tile(label, value, icon, color)),
          ],
        );
      },
    );
  }

  Widget _tile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _wideNote(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: BorderDirectional(start: BorderSide(color: color, width: 3.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _orb(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );

  (String, IconData) _visitStatus(String visitType) => switch (visitType) {
    'Antenatal' => (
      obgynVisitTypeLabel(visitType),
      Icons.pregnant_woman_rounded,
    ),
    'Gynecology' => (
      obgynVisitTypeLabel(visitType),
      Icons.favorite_outline_rounded,
    ),
    'Postnatal' => (
      obgynVisitTypeLabel(visitType),
      Icons.baby_changing_station_outlined,
    ),
    'Fertility' => (
      obgynVisitTypeLabel(visitType),
      Icons.favorite_border_rounded,
    ),
    _ => ('زيارة نسائية', Icons.medical_information_outlined),
  };

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .toList(growable: false);
    if (parts.isEmpty) return '';
    return parts.map((part) => part.substring(0, 1)).join();
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

class _AuroraBackground extends StatelessWidget {
  const _AuroraBackground();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFCE7F1), Color(0xFFEDE7FF), Color(0xFFE0F7F6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            _blob(top: -80, right: -60, size: 260, color: _rose),
            _blob(top: 340, left: -100, size: 280, color: _violet),
            _blob(bottom: -90, right: -40, size: 260, color: _teal),
          ],
        ),
      ),
    );
  }

  Widget _blob({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required double size,
    required Color color,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      color: _muted,
      fontSize: 12.5,
      fontStyle: FontStyle.italic,
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';
import 'package:hospmaster/clinic/vascular_document_actions.dart';
import 'package:hospmaster/clinic/vascular_documents.dart';
import 'package:hospmaster/clinic/vascular_surgery_photo_gallery.dart';

const _accent = Color(0xFF397A98);
const _accentDark = Color(0xFF1E4C66);
const _ink = Color(0xFF233B55);
const _muted = Color(0xFF708197);
const _canvas = Color(0xFFF3F7FB);

/// Opens the sheet for [patient] and returns the saved file, or `null` when
/// nothing was saved.
typedef VascularPatientEditor =
    Future<SpecialtyClinicPatient?> Function(
      SpecialtyClinicPatient patient, {
      bool newVisit,
    });

String vascularVisitTypeLabel(String type, {required bool isArabic}) =>
    switch (type) {
      'exam' => isArabic ? 'كشف' : 'Examination',
      'follow_up' => isArabic ? 'متابعة' : 'Follow-up',
      'other' => isArabic ? 'أخرى' : 'Other',
      _ => '',
    };

String formatVascularDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

class VascularPatientProfilePage extends StatefulWidget {
  const VascularPatientProfilePage({
    super.key,
    required this.patient,
    required this.repository,
    required this.isArabic,
    required this.onEdit,
    required this.onPatientChanged,
    this.doctorName = '',
  });

  final SpecialtyClinicPatient patient;
  final ClinicPatientRepository repository;
  final bool isArabic;
  final VascularPatientEditor onEdit;
  final ValueChanged<SpecialtyClinicPatient> onPatientChanged;
  final String doctorName;

  @override
  State<VascularPatientProfilePage> createState() =>
      _VascularPatientProfilePageState();
}

class _VascularPatientProfilePageState
    extends State<VascularPatientProfilePage> {
  late SpecialtyClinicPatient _patient = widget.patient;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  Future<void> _edit({bool newVisit = false}) async {
    final updated = await widget.onEdit(_patient, newVisit: newVisit);
    if (updated != null && mounted) setState(() => _patient = updated);
  }

  void _attachmentsChanged(SpecialtyClinicPatient updated) {
    widget.onPatientChanged(updated);
    if (mounted) setState(() => _patient = updated);
  }

  Future<void> _showReport() => showVascularDocumentActions(
    context,
    title: tr('تقرير الحالة', 'Case report'),
    fileName: vascularDocumentFileName(_patient.name, 'تقرير_حالة'),
    build: () => buildVascularReportPdf(
      patient: _patient,
      doctorName: widget.doctorName,
    ),
  );

  Future<void> _showPrescription() async {
    final data = await showVascularPrescriptionSheet(
      context,
      patient: _patient,
      doctorName: widget.doctorName,
    );
    if (data == null || !mounted) return;
    await showVascularDocumentActions(
      context,
      title: tr('الروشتة', 'Prescription'),
      fileName: vascularDocumentFileName(_patient.name, 'روشتة'),
      build: () => buildVascularPrescriptionPdf(patient: _patient, data: data),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
    child: DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: _canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(),
              Container(
                color: Colors.white,
                child: TabBar(
                  labelColor: _accent,
                  unselectedLabelColor: _muted,
                  indicatorColor: _accent,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                  tabs: [
                    Tab(
                      icon: const Icon(Icons.dashboard_customize_rounded),
                      text: tr('نظرة عامة', 'Overview'),
                    ),
                    Tab(
                      icon: const Icon(Icons.photo_library_outlined),
                      text: tr('الصور والفحوصات', 'Images'),
                    ),
                    Tab(
                      icon: const Icon(Icons.history_rounded),
                      text: tr('السجل', 'History'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _page(_overview()),
                    // Kept alive so an upload survives switching tabs.
                    _KeepAlive(child: _page(_images())),
                    _page(_history()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _header() {
    final id = _patient.id;
    final age = _patient.ageYears;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: const [_accent, _accentDark],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: 0.20),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: tr('رجوع', 'Back'),
                onPressed: () => Navigator.of(context).maybePop(),
                color: Colors.white,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(
                child: Text(
                  tr('ملف المريض', 'Patient profile'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                key: const Key('vascular-profile-edit'),
                tooltip: tr('تعديل الملف', 'Edit profile'),
                onPressed: _edit,
                color: Colors.white,
                icon: const Icon(Icons.edit_rounded),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                child: Icon(Icons.bloodtype_outlined, color: _accent, size: 38),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _patient.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      children: [
                        if (age.isNotEmpty)
                          _headerChip(
                            Icons.cake_outlined,
                            tr('$age سنة', '$age years'),
                          ),
                        _headerChip(
                          Icons.event_note_rounded,
                          tr(
                            'الزيارات: ${_patient.visitHistory.length}',
                            'Visits: ${_patient.visitHistory.length}',
                          ),
                        ),
                        if (id != null)
                          _headerChip(
                            Icons.folder_open_rounded,
                            '#${id.substring(0, id.length > 8 ? 8 : id.length).toUpperCase()}',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerChip(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.17),
      borderRadius: BorderRadius.circular(20),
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
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _page(List<Widget> children) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 980),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: children,
      ),
    ),
  );

  Widget _newVisitButton() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: FilledButton.icon(
      key: const Key('vascular-new-visit'),
      onPressed: () => _edit(newVisit: true),
      icon: const Icon(Icons.add_rounded),
      label: Text(tr('زيارة جديدة', 'New visit')),
      style: FilledButton.styleFrom(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );

  List<Widget> _overview() {
    final bmi = _patient.bmi;
    final vitals = <(IconData, String, String)>[
      if (_patient.bloodPressure.isNotEmpty)
        (
          Icons.favorite_border_rounded,
          tr('ضغط الدم', 'Blood pressure'),
          _patient.bloodPressure,
        ),
      if (_patient.pulse.isNotEmpty)
        (Icons.monitor_heart_outlined, tr('النبض', 'Pulse'), _patient.pulse),
      if (_patient.oxygenSaturation.isNotEmpty)
        (
          Icons.air_rounded,
          tr('الأكسجين', 'Oxygen'),
          '${_patient.oxygenSaturation}%',
        ),
      if (_patient.temperature.isNotEmpty)
        (
          Icons.thermostat_outlined,
          tr('الحرارة', 'Temperature'),
          '${_patient.temperature} °C',
        ),
      if (_patient.bloodGlucose.isNotEmpty)
        (
          Icons.bloodtype_outlined,
          tr('سكر الدم', 'Glucose'),
          _patient.bloodGlucose,
        ),
      if (_patient.weight.isNotEmpty)
        (
          Icons.monitor_weight_outlined,
          tr('الوزن', 'Weight'),
          '${_patient.weight} kg',
        ),
      if (_patient.height.isNotEmpty)
        (Icons.height_rounded, tr('الطول', 'Height'), '${_patient.height} cm'),
      if (bmi != null)
        (Icons.calculate_outlined, 'BMI', bmi.toStringAsFixed(1)),
    ];
    return [
      _documentActions(),
      _newVisitButton(),
      if (vitals.isNotEmpty) _vitalsGrid(vitals),
      _card(
        Icons.medical_information_outlined,
        tr('الزيارة الحالية', 'Current visit'),
        [
          (
            tr('نوع الزيارة', 'Visit type'),
            vascularVisitTypeLabel(
              _patient.visitType,
              isArabic: widget.isArabic,
            ),
          ),
          (tr('الشكوى', 'Complaint'), _patient.complaint),
          (tr('التقييم السريري', 'Clinical assessment'), _patient.assessment),
          (tr('الخطة', 'Plan'), _patient.plan),
          (
            tr('المتابعة', 'Follow-up'),
            _patient.followUpDate == null
                ? ''
                : formatVascularDate(_patient.followUpDate!),
          ),
        ],
      ),
      _card(
        Icons.history_edu_outlined,
        tr('التاريخ المرضي', 'Medical history'),
        [
          (tr('الأمراض الوعائية', 'Vascular conditions'), _conditions()),
          (
            tr('التاريخ الوعائي والمرضي', 'Vascular & medical history'),
            _patient.medicalHistory,
          ),
          (
            tr('العمليات السابقة', 'Previous surgeries'),
            _patient.previousSurgeries,
          ),
          (
            tr('تاريخ التخدير', 'Anesthesia history'),
            _patient.anesthesiaHistory,
          ),
          (tr('الأدوية الحالية', 'Current medications'), _patient.medications),
        ],
      ),
    ];
  }

  Widget _documentActions() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 420;
        Widget action({
          required Key key,
          required IconData icon,
          required String label,
          required List<Color> colors,
          required VoidCallback onTap,
        }) => Material(
          color: Colors.transparent,
          child: InkWell(
            key: key,
            onTap: onTap,
            borderRadius: BorderRadius.circular(17),
            child: Ink(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: colors),
                borderRadius: BorderRadius.circular(17),
                boxShadow: [
                  BoxShadow(
                    color: colors.last.withValues(alpha: 0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        final report = action(
          key: const Key('vascular-report'),
          icon: Icons.assignment_rounded,
          label: tr('تقرير الحالة', 'Case report'),
          colors: const [Color(0xFF1E6FD9), _accent],
          onTap: _showReport,
        );
        final prescription = action(
          key: const Key('vascular-prescription'),
          icon: Icons.medication_rounded,
          label: tr('كتابة روشتة', 'Write prescription'),
          colors: const [Color(0xFF6D5BD0), Color(0xFF4A3B9B)],
          onTap: _showPrescription,
        );
        if (stacked) {
          return Column(
            children: [report, const SizedBox(height: 10), prescription],
          );
        }
        return Row(
          children: [
            Expanded(child: report),
            const SizedBox(width: 10),
            Expanded(child: prescription),
          ],
        );
      },
    ),
  );

  String _conditions() => _patient.conditions
      .map(
        (condition) => SpecialtyClinicPatientFormPage.conditionLabel(
          _patient.type,
          condition,
          isArabic: widget.isArabic,
        ),
      )
      .join('، ');

  Widget _vitalsGrid(List<(IconData, String, String)> vitals) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 4 : 2;
        final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (icon, label, value) in vitals)
              Container(
                width: width,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.white, _accent.withValues(alpha: 0.035)],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _accent.withValues(alpha: 0.16)),
                ),
                child: Column(
                  children: [
                    Icon(icon, color: _accent, size: 22),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      label,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );

  Widget _card(
    IconData icon,
    String title,
    List<(String, String)> rows, {
    bool showEmpty = false,
  }) {
    final filled = rows.where((row) => row.$2.isNotEmpty).toList();
    if (filled.isEmpty && !showEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _accent.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: _accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (filled.isEmpty && showEmpty)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                tr(
                  'لم تُسجل تفاصيل لهذه الزيارة.',
                  'No visit details recorded.',
                ),
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
            ),
          for (final (label, value) in filled)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEDF2F5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      color: _ink,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _images() => [
    if (_patient.id == null)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 34),
        child: Text(
          tr(
            'الصور متاحة بعد حفظ الملف على الحساب.',
            'Images are available once the file is saved to an account.',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted),
        ),
      )
    else
      VascularSurgeryPhotoGallery(
        patient: _patient,
        repository: widget.repository,
        isArabic: widget.isArabic,
        onPatientChanged: _attachmentsChanged,
      ),
  ];

  List<Widget> _history() => [
    _newVisitButton(),
    for (final visit in _patient.visitHistory)
      _card(
        Icons.event_note_rounded,
        [
          formatVascularDate(visit.date),
          vascularVisitTypeLabel(visit.visitType, isArabic: widget.isArabic),
        ].where((part) => part.isNotEmpty).join(' · '),
        [
          (tr('الشكوى', 'Complaint'), visit.complaint),
          (tr('التقييم السريري', 'Clinical assessment'), visit.assessment),
          (
            tr('القياسات', 'Vitals'),
            [
              if (visit.bloodPressure.isNotEmpty)
                '${tr('الضغط', 'BP')} ${visit.bloodPressure}',
              if (visit.pulse.isNotEmpty)
                '${tr('النبض', 'Pulse')} ${visit.pulse}',
              if (visit.oxygenSaturation.isNotEmpty)
                'SpO2 ${visit.oxygenSaturation}%',
              if (visit.temperature.isNotEmpty) '${visit.temperature} °C',
              if (visit.bloodGlucose.isNotEmpty)
                '${tr('السكر', 'Glucose')} ${visit.bloodGlucose}',
              if (visit.weight.isNotEmpty) '${visit.weight} kg',
            ].join(' · '),
          ),
          (tr('الأدوية', 'Medications'), visit.medications),
          (tr('الخطة', 'Plan'), visit.plan),
          (
            tr('موعد المتابعة', 'Follow-up date'),
            visit.followUpDate == null
                ? ''
                : formatVascularDate(visit.followUpDate!),
          ),
        ],
        showEmpty: true,
      ),
  ];
}

class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/clinic_contact_actions.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/dermatology_models.dart';
import 'package:hospmaster/clinic/dermatology_visit_sheet.dart';
import 'package:hospmaster/clinic/plastic_surgery_photo_gallery.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';

const _accent = Color(0xFF2E9F83);
const _ink = Color(0xFF26384A);
const _muted = Color(0xFF718096);

const dermatologyPrescriptionTemplates =
    <(String, List<(String, String, String)>)>[
      (
        'حب الشباب',
        [
          ('Adapalene 0.1% gel', 'مساءً على الوجه', '3 شهور'),
          ('Benzoyl peroxide 2.5%', 'صباحًا على البثور', '8 أسابيع'),
          ('Sunscreen SPF 50', 'صباحًا', 'باستمرار'),
        ],
      ),
      (
        'الإكزيما',
        [
          ('Moisturizer (emollient)', '3 مرات يوميًا', 'باستمرار'),
          (
            'Hydrocortisone 1% cream',
            'مرتين يوميًا على المناطق الملتهبة',
            '7 أيام',
          ),
          ('Cetirizine 10 mg', 'قرص مساءً', '7 أيام'),
        ],
      ),
      (
        'الفطريات',
        [
          ('Terbinafine 1% cream', 'مرتين يوميًا', '2-4 أسابيع'),
          ('Ketoconazole 2% shampoo', 'مرتين أسبوعيًا', '4 أسابيع'),
        ],
      ),
      (
        'الكلف والتصبغات',
        [
          ('Tranexamic acid cream', 'مساءً', '12 أسبوع'),
          ('Vitamin C serum', 'صباحًا', '12 أسبوع'),
          ('Sunscreen SPF 50+', 'صباحًا وتجديدها كل 3 ساعات', 'باستمرار'),
        ],
      ),
    ];

class DermatologyPatientProfilePage extends StatefulWidget {
  const DermatologyPatientProfilePage({
    super.key,
    required this.patient,
    required this.repository,
    required this.isArabic,
    required this.onPatientChanged,
  });

  final SpecialtyClinicPatient patient;
  final ClinicPatientRepository repository;
  final bool isArabic;
  final ValueChanged<SpecialtyClinicPatient> onPatientChanged;

  @override
  State<DermatologyPatientProfilePage> createState() =>
      _DermatologyPatientProfilePageState();
}

class _DermatologyPatientProfilePageState
    extends State<DermatologyPatientProfilePage> {
  late SpecialtyClinicPatient _patient = widget.patient;
  bool _saving = false;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  String get _contact =>
      _patient.whatsapp.isNotEmpty ? _patient.whatsapp : _patient.phone;

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  void _error(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('تعذر الحفظ: $error', 'Save failed: $error'))),
    );
  }

  Future<void> _saveExam(DermatologyExam exam) async {
    final id = _patient.id;
    if (id == null || _saving) return;
    setState(() => _saving = true);
    try {
      final updated = _patient.copyWithDermatology(exam);
      final row = await widget.repository.savePatient(
        service: 'dermatology_clinic',
        name: updated.name,
        details: updated.toJson(),
        id: id,
        createdAt: updated.createdAt,
      );
      final saved = SpecialtyClinicPatient.fromJson(row);
      if (!mounted) return;
      setState(() => _patient = saved);
      widget.onPatientChanged(saved);
    } on Exception catch (error) {
      _error(error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<String?> _ask(String title, List<(String, String)> fields) async {
    final controllers = [for (final _ in fields) TextEditingController()];
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < fields.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: TextField(
                    key: Key('derm-dialog-${fields[i].$1}'),
                    controller: controllers[i],
                    decoration: InputDecoration(labelText: fields[i].$2),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            key: const Key('derm-dialog-ok'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
    final values = [for (final c in controllers) c.text.trim()];
    return ok == true ? values.join('\u0000') : null;
  }

  Future<void> _addProcedure() async {
    final result = await _ask(tr('إضافة إجراء', 'Add procedure'), [
      ('name', tr('الإجراء (ليزر، تقشير، ميزوثيرابي...)', 'Procedure')),
      ('sessions', tr('عدد الجلسات', 'Number of sessions')),
      ('price', tr('سعر الجلسة', 'Session price')),
    ]);
    if (result == null) return;
    final parts = result.split('\u0000');
    if (parts[0].isEmpty) return;
    final exam = _patient.dermatology;
    await _saveExam(
      exam.copyWith(
        procedures: [
          ...exam.procedures,
          DermatologyProcedure(
            name: parts[0],
            totalSessions: (int.tryParse(parts[1]) ?? 1).clamp(1, 999),
            sessionPrice: double.tryParse(parts[2]) ?? 0,
          ),
        ],
      ),
    );
  }

  Future<void> _completeSession(int index) {
    final exam = _patient.dermatology;
    final procedure = exam.procedures[index];
    if (procedure.remainingSessions == 0) return Future.value();
    final procedures = [...exam.procedures];
    procedures[index] = procedure.copyWith(
      completedSessions: procedure.completedSessions + 1,
    );
    return _saveExam(exam.copyWith(procedures: procedures));
  }

  Future<void> _removeProcedure(int index) {
    final exam = _patient.dermatology;
    return _saveExam(
      exam.copyWith(
        procedures: [
          for (var i = 0; i < exam.procedures.length; i++)
            if (i != index) exam.procedures[i],
        ],
      ),
    );
  }

  Future<void> _addPrescriptionItem() async {
    final result = await _ask(tr('إضافة دواء', 'Add medicine'), [
      ('drug', tr('الدواء', 'Medicine')),
      ('dose', tr('الجرعة وطريقة الاستخدام', 'Dose / usage')),
      ('duration', tr('المدة', 'Duration')),
    ]);
    if (result == null) return;
    final parts = result.split('\u0000');
    if (parts[0].isEmpty) return;
    final exam = _patient.dermatology;
    await _saveExam(
      exam.copyWith(
        prescriptions: [
          ...exam.prescriptions,
          DermatologyPrescriptionItem(
            drug: parts[0],
            dose: parts[1],
            duration: parts[2],
          ),
        ],
      ),
    );
  }

  Future<void> _applyTemplate() async {
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('قوالب الوصفات', 'Prescription templates')),
        children: [
          for (var i = 0; i < dermatologyPrescriptionTemplates.length; i++)
            SimpleDialogOption(
              key: Key('derm-template-$i'),
              onPressed: () => Navigator.pop(context, i),
              child: Text(dermatologyPrescriptionTemplates[i].$1),
            ),
        ],
      ),
    );
    if (selected == null) return;
    final exam = _patient.dermatology;
    await _saveExam(
      exam.copyWith(
        prescriptions: [
          ...exam.prescriptions,
          for (final (drug, dose, duration)
              in dermatologyPrescriptionTemplates[selected].$2)
            DermatologyPrescriptionItem(
              drug: drug,
              dose: dose,
              duration: duration,
            ),
        ],
      ),
    );
  }

  Future<void> _removePrescriptionItem(int index) {
    final exam = _patient.dermatology;
    return _saveExam(
      exam.copyWith(
        prescriptions: [
          for (var i = 0; i < exam.prescriptions.length; i++)
            if (i != index) exam.prescriptions[i],
        ],
      ),
    );
  }

  String prescriptionText() {
    final lines = [
      '${tr('وصفة طبية', 'Prescription')} - ${_patient.name}',
      _date(DateTime.now()),
      '',
      for (final (i, item) in _patient.dermatology.prescriptions.indexed)
        '${i + 1}. ${item.drug}'
            '${item.dose.isEmpty ? '' : ' - ${item.dose}'}'
            '${item.duration.isEmpty ? '' : ' (${item.duration})'}',
    ];
    return lines.join('\n');
  }

  String reminderText() {
    final date = _patient.followUpDate;
    return tr(
      'مرحبًا ${_patient.name}، نذكّرك بموعد المتابعة في عيادة الجلدية'
          '${date == null ? '' : ' بتاريخ ${_date(date)}'}. نتمنى لك الشفاء.',
      'Hello ${_patient.name}, a reminder of your dermatology follow-up'
          '${date == null ? '' : ' on ${_date(date)}'}.',
    );
  }

  String _bmiLabel(double bmi) {
    if (bmi < 18.5) return tr('نحافة', 'Underweight');
    if (bmi < 25) return tr('طبيعي', 'Normal');
    if (bmi < 30) return tr('زيادة وزن', 'Overweight');
    return tr('سمنة', 'Obese');
  }

  Future<void> _addVisit() async {
    final visit = await showModalBottomSheet<DermatologyVisit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => DermatologyVisitSheet(
        isArabic: widget.isArabic,
        initialWeight: _patient.weight,
        initialHeight: _patient.height,
      ),
    );
    if (visit == null) return;
    final exam = _patient.dermatology;
    await _saveExam(exam.copyWith(visits: [...exam.visits, visit]));
  }

  String _visitTypeLabel(String type) {
    for (final t in dermatologyVisitTypes) {
      if (t.$1 == type) return tr(t.$2, t.$3);
    }
    return type;
  }

  Widget _visitCard(DermatologyVisit visit) {
    final details = <(String, String)>[
      (tr('الشكوى', 'Complaint'), visit.complaint),
      (tr('الفحص', 'Findings'), visit.findings),
      (tr('التشخيص', 'Diagnosis'), visit.diagnosis),
      (tr('العلاج / الخطة', 'Treatment / plan'), visit.treatment),
      (tr('ملاحظات', 'Notes'), visit.notes),
    ];
    final vitals = [
      if (visit.bloodPressure.isNotEmpty) 'BP ${visit.bloodPressure}',
      if (visit.weight.isNotEmpty) '${visit.weight} kg',
      if (visit.height.isNotEmpty) '${visit.height} cm',
      if (SpecialtyClinicPatient.calculateBmi(
            weight: visit.weight,
            height: visit.height,
          ) !=
          null)
        'BMI ${SpecialtyClinicPatient.calculateBmi(weight: visit.weight, height: visit.height)!.toStringAsFixed(1)}',
    ].join(' · ');
    return Container(
      key: Key('derm-visit-${visit.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _accent.withValues(alpha: 0.22)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          title: Text(
            '${_visitTypeLabel(visit.type)} · ${_date(visit.date)}',
            style: const TextStyle(
              color: _ink,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            visit.diagnosis.isNotEmpty
                ? visit.diagnosis
                : (visit.complaint.isNotEmpty ? visit.complaint : vitals),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          children: [
            if (vitals.isNotEmpty) _row(tr('القياسات', 'Vitals'), vitals),
            for (final (label, value) in details) _row(label, value),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  tr('صور المقارنة', 'Comparison photos'),
                  style: const TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            PlasticSurgeryPhotoGallery(
              key: ValueKey('derm-visit-gallery-${visit.id}'),
              service: 'dermatology_clinic',
              visitId: visit.id,
              patient: _patient,
              repository: widget.repository,
              isArabic: widget.isArabic,
              onPatientChanged: (updated) {
                setState(() => _patient = updated);
                widget.onPatientChanged(updated);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _patient;
    final exam = p.dermatology;
    final scoreLabel = exam.severityScore.isEmpty
        ? ''
        : '${exam.severityScale} ${exam.severityScore}'.trim();
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: const Color(0xFFF6F8FB),
          body: Column(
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
                      icon: const Icon(Icons.history_rounded),
                      text: tr('السجل', 'History'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _tab([
                      _vitals(),
                      if (p.followUpDate != null)
                        _card(
                          Icons.event_outlined,
                          tr('المتابعة', 'Follow-up'),
                          [
                            _text(_date(p.followUpDate!)),
                            if (_contact.isNotEmpty)
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton.icon(
                                  key: const Key('derm-send-reminder'),
                                  onPressed: () => openWhatsApp(
                                    context,
                                    _contact,
                                    message: reminderText(),
                                  ),
                                  icon: const Icon(
                                    Icons.notifications_active_outlined,
                                  ),
                                  label: Text(
                                    tr(
                                      'تذكير بالموعد عبر واتساب',
                                      'WhatsApp reminder',
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      if (p.allergies.isNotEmpty || exam.pastHistory.isNotEmpty)
                        _card(
                          Icons.health_and_safety_outlined,
                          tr('الحساسية والتاريخ المرضي', 'Allergies & history'),
                          [
                            _row(tr('الحساسية', 'Allergies'), p.allergies),
                            _row(
                              tr('التاريخ المرضي', 'Past history'),
                              exam.pastHistory,
                            ),
                          ],
                        ),
                      if (p.complaint.isNotEmpty)
                        _card(
                          Icons.chat_bubble_outline_rounded,
                          tr('الشكوى', 'Complaint'),
                          [_text(p.complaint)],
                        ),
                      if (exam.hasFindings)
                        _card(
                          Icons.biotech_outlined,
                          tr('الفحص الجلدي', 'Exam'),
                          [
                            _row(tr('نوع البشرة', 'Skin type'), exam.skinType),
                            _row(
                              tr('مناطق الإصابة', 'Affected areas'),
                              exam.bodyAreas.join('، '),
                            ),
                            _row(
                              tr('نوع الآفة', 'Lesion type'),
                              exam.lesionTypes.join('، '),
                            ),
                            _row(tr('الحجم', 'Size'), exam.lesionSize),
                            _row(tr('اللون', 'Color'), exam.lesionColor),
                            _row(
                              tr('التوزع', 'Distribution'),
                              exam.lesionDistribution,
                            ),
                            _row(tr('الشدة', 'Severity'), scoreLabel),
                            _row(tr('الشمس', 'Sun exposure'), exam.sunExposure),
                            _row(
                              tr('تاريخ عائلي', 'Family history'),
                              exam.familyHistory,
                            ),
                          ],
                        ),
                    ]),
                    _tab([
                      _card(
                        Icons.event_note_rounded,
                        tr('الزيارات', 'Visits'),
                        [
                          for (final visit in exam.visits.reversed)
                            _visitCard(visit),
                          if (exam.visits.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                tr('لا توجد زيارات مسجلة.', 'No visits yet.'),
                                style: const TextStyle(color: _muted),
                              ),
                            ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FilledButton.icon(
                              key: const Key('derm-add-visit'),
                              onPressed: _saving ? null : _addVisit,
                              style: FilledButton.styleFrom(
                                backgroundColor: _accent,
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: Text(tr('إضافة زيارة', 'Add visit')),
                            ),
                          ),
                        ],
                      ),
                      _card(
                        Icons.healing_outlined,
                        tr('الإجراءات والجلسات', 'Procedures & sessions'),
                        [
                          for (final (i, item) in exam.procedures.indexed)
                            ListTile(
                              key: Key('derm-procedure-$i'),
                              contentPadding: EdgeInsets.zero,
                              title: Text(item.name),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${tr('الجلسات', 'Sessions')}: '
                                    '${item.completedSessions}/${item.totalSessions}'
                                    '${item.sessionPrice > 0 ? ' · ${item.sessionPrice.toStringAsFixed(0)} ${tr('ج.م', 'EGP')}' : ''}',
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      value: item.totalSessions == 0
                                          ? 0
                                          : item.completedSessions /
                                                item.totalSessions,
                                      minHeight: 6,
                                      color: _accent,
                                      backgroundColor: _accent.withValues(
                                        alpha: 0.12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: Key('derm-procedure-session-$i'),
                                    tooltip: tr('تسجيل جلسة', 'Log a session'),
                                    onPressed: item.remainingSessions == 0
                                        ? null
                                        : () => _completeSession(i),
                                    icon: const Icon(
                                      Icons.add_task_rounded,
                                      color: _accent,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: tr('حذف', 'Delete'),
                                    onPressed: () => _removeProcedure(i),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              key: const Key('derm-add-procedure'),
                              onPressed: _saving ? null : _addProcedure,
                              icon: const Icon(Icons.add_rounded),
                              label: Text(tr('إضافة إجراء', 'Add procedure')),
                            ),
                          ),
                        ],
                      ),
                      _card(
                        Icons.medication_outlined,
                        tr('الوصفة الطبية', 'Prescription'),
                        [
                          for (final (i, item) in exam.prescriptions.indexed)
                            ListTile(
                              key: Key('derm-prescription-$i'),
                              contentPadding: EdgeInsets.zero,
                              title: Text(item.drug),
                              subtitle: Text(
                                [
                                  item.dose,
                                  item.duration,
                                ].where((e) => e.isNotEmpty).join(' · '),
                              ),
                              trailing: IconButton(
                                tooltip: tr('حذف', 'Delete'),
                                onPressed: () => _removePrescriptionItem(i),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton.icon(
                                key: const Key('derm-add-prescription'),
                                onPressed: _saving
                                    ? null
                                    : _addPrescriptionItem,
                                icon: const Icon(Icons.add_rounded),
                                label: Text(tr('إضافة دواء', 'Add medicine')),
                              ),
                              TextButton.icon(
                                key: const Key('derm-prescription-template'),
                                onPressed: _saving ? null : _applyTemplate,
                                icon: const Icon(Icons.library_books_outlined),
                                label: Text(tr('قالب جاهز', 'Template')),
                              ),
                              if (exam.prescriptions.isNotEmpty &&
                                  _contact.isNotEmpty)
                                FilledButton.icon(
                                  key: const Key('derm-send-prescription'),
                                  onPressed: () => openWhatsApp(
                                    context,
                                    _contact,
                                    message: prescriptionText(),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF25D366),
                                  ),
                                  icon: const Icon(Icons.send_rounded),
                                  label: Text(
                                    tr('إرسال واتساب', 'Send via WhatsApp'),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      _card(
                        Icons.photo_library_outlined,
                        tr('صور قبل وبعد', 'Before & after'),
                        [
                          PlasticSurgeryPhotoGallery(
                            key: ValueKey('derm-gallery-${p.id}'),
                            service: 'dermatology_clinic',
                            patient: p,
                            repository: widget.repository,
                            isArabic: widget.isArabic,
                            onPatientChanged: (updated) {
                              setState(() => _patient = updated);
                              widget.onPatientChanged(updated);
                            },
                          ),
                        ],
                      ),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(List<Widget> children) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: ListView(padding: const EdgeInsets.all(16), children: children),
    ),
  );

  Widget _header() {
    final p = _patient;
    final exam = p.dermatology;
    final sessionsDone = exam.procedures.fold<int>(
      0,
      (sum, e) => sum + e.completedSessions,
    );
    final sessionsTotal = exam.procedures.fold<int>(
      0,
      (sum, e) => sum + e.totalSessions,
    );
    Widget stat(IconData icon, String value, String label) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Color(0xFFD8F5EC), fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
    final meta = [
      if (p.formattedAge.isNotEmpty) p.formattedAge,
      if (exam.skinType.isNotEmpty) exam.skinType,
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 40, 16, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1F7A63), _accent, Color(0xFF7ED6BC)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -30,
            end: -20,
            child: Icon(
              Icons.spa_rounded,
              size: 130,
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: tr('رجوع', 'Back'),
                    onPressed: () => Navigator.of(context).maybePop(),
                    color: Colors.white,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.6),
                        width: 3,
                      ),
                    ),
                    child: const Icon(
                      Icons.face_retouching_natural_rounded,
                      color: _accent,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (meta.isNotEmpty)
                          Text(
                            meta,
                            style: const TextStyle(
                              color: Color(0xFFD8F5EC),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_contact.isNotEmpty)
                    ClinicContactButtons(phone: p.phone, whatsApp: _contact),
                ],
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: Row(
                  children: [
                    stat(
                      Icons.healing_outlined,
                      '$sessionsDone/$sessionsTotal',
                      tr('الجلسات', 'Sessions'),
                    ),
                    const SizedBox(width: 8),
                    stat(
                      Icons.medication_outlined,
                      '${exam.prescriptions.length}',
                      tr('الأدوية', 'Medicines'),
                    ),
                    const SizedBox(width: 8),
                    stat(
                      Icons.event_outlined,
                      p.followUpDate == null ? '—' : _date(p.followUpDate!),
                      tr('المتابعة', 'Follow-up'),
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

  Widget _vitals() {
    final p = _patient;
    final items = <(IconData, String, String)>[
      if (p.bloodPressure.isNotEmpty)
        (Icons.favorite_border_rounded, tr('الضغط', 'BP'), p.bloodPressure),
      if (p.weight.isNotEmpty)
        (
          Icons.monitor_weight_outlined,
          tr('الوزن', 'Weight'),
          '${p.weight} kg',
        ),
      if (p.height.isNotEmpty)
        (Icons.height_rounded, tr('الطول', 'Height'), '${p.height} cm'),
      if (p.waist.isNotEmpty)
        (Icons.straighten_rounded, tr('الخصر', 'Waist'), '${p.waist} cm'),
      if (p.bmi != null)
        (
          Icons.speed_rounded,
          'BMI · ${_bmiLabel(p.bmi!)}',
          p.bmi!.toStringAsFixed(1),
        ),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (icon, label, value) in items)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _accent.withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: _accent, size: 20),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(color: _muted, fontSize: 11),
                      ),
                      Text(
                        value,
                        style: const TextStyle(
                          color: _ink,
                          fontWeight: FontWeight.w900,
                        ),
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

  Widget _text(String value) => Text(
    value,
    style: const TextStyle(color: _ink, fontWeight: FontWeight.w600),
  );

  Widget _row(String label, String value) => value.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
              _text(value),
            ],
          ),
        );

  Widget _card(IconData icon, String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE3E9F0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: _accent, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...children,
      ],
    ),
  );
}

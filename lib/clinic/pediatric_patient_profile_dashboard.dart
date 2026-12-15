import 'package:flutter/material.dart';

import 'advanced_pediatric_growth_charts.dart';
import 'pediatric_growth_model.dart';
import 'pediatric_patient_form_page.dart';
import 'pediatric_vaccinations.dart';
import 'pediatric_vaccination_tabs.dart';

const _sky = Color(0xFF1E88E5);
const _skyDark = Color(0xFF0F5FA8);
const _pink = Color(0xFFEC5B9A);
const _ink = Color(0xFF233B55);
const _muted = Color(0xFF708197);
const _canvas = Color(0xFFF3F7FB);

class PediatricPatientProfileDashboard extends StatelessWidget {
  const PediatricPatientProfileDashboard({
    super.key,
    required this.patient,
    required this.isArabic,
    this.onEdit,
    this.onNewVisit,
    this.onAddAdditionalVaccination,
  });

  final PediatricPatient patient;
  final bool isArabic;
  final VoidCallback? onEdit;
  final VoidCallback? onNewVisit;
  final ValueChanged<PediatricAdditionalVaccination>?
  onAddAdditionalVaccination;

  String tr(String ar, String en) => isArabic ? ar : en;

  Color get accent => patient.isBoy ? _sky : _pink;

  double? get ageMonths {
    final age = patient.age();
    if (age == null) return null;
    return age.$1 * 12 + age.$2 + age.$3 / 30.4;
  }

  String get ageText {
    final age = patient.age();
    if (age == null) return tr('العمر غير مسجل', 'Age not recorded');
    final (years, months, days) = age;
    if (years > 0) {
      return tr('$years سنة · $months شهر', '${years}y · ${months}m');
    }
    if (months > 0) {
      return tr('$months شهر · $days يوم', '${months}m · ${days}d');
    }
    return tr('$days يوم', '${days}d');
  }

  WhoVaccineDose? get nextVaccine {
    final age = ageMonths;
    if (age == null) return null;
    final completed = patient.completedVaccinationIds.toSet();
    final schedule = [...whoVaccineSchedule]
      ..sort((a, b) => a.ageSort.compareTo(b.ageSort));
    for (final dose in schedule) {
      if (!completed.contains(dose.id) && dose.ageSort <= age + 0.5) {
        return dose;
      }
    }
    for (final dose in schedule) {
      if (!completed.contains(dose.id)) return dose;
    }
    return null;
  }

  (AdditionalVaccineOption, DateTime?)? get nextAdditionalVaccine {
    final age = ageMonths;
    if (age == null) return null;
    final takenNames = patient.additionalVaccinations
        .where((vaccine) => vaccine.taken)
        .map((vaccine) => '${vaccine.name}\n${vaccine.nameEn}'.toLowerCase())
        .toSet();
    final options =
        additionalVaccineOptions
            .where((option) => option.dueMonths != null)
            .where(
              (option) => !takenNames.any(
                (name) =>
                    name.contains(option.nameAr.toLowerCase()) ||
                    name.contains(option.nameEn.toLowerCase()),
              ),
            )
            .toList()
          ..sort((a, b) => a.dueMonths!.compareTo(b.dueMonths!));
    AdditionalVaccineOption? selected;
    for (final option in options) {
      if (option.dueMonths! >= age - 0.75) {
        selected = option;
        break;
      }
    }
    selected ??= options.isEmpty ? null : options.last;
    if (selected == null) return null;
    final birthDate = patient.birthDate;
    return (
      selected,
      birthDate == null ? null : vaccineDueDate(birthDate, selected.dueMonths!),
    );
  }

  List<WhoVaccineDose> get dueVaccines {
    final age = ageMonths;
    if (age == null) return const [];
    return dueWhoVaccineDoses(
      ageMonths: age,
      completedIds: patient.completedVaccinationIds.toSet(),
    );
  }

  bool get _hasHealthHistory =>
      patient.history.isNotEmpty ||
      patient.medicalHistoryDetails.isNotEmpty ||
      patient.familyHistory.isNotEmpty ||
      patient.geneticHistory.isNotEmpty ||
      patient.surgicalHistory.isNotEmpty ||
      patient.developmentNotes.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: DefaultTabController(
        length: 4,
        child: Scaffold(
          backgroundColor: _canvas,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _header(context),
                Container(
                  color: Colors.white,
                  child: TabBar(
                    isScrollable: MediaQuery.sizeOf(context).width < 600,
                    labelColor: accent,
                    unselectedLabelColor: _muted,
                    indicatorColor: accent,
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
                        icon: const Icon(Icons.insights_rounded),
                        text: tr('النمو', 'Growth'),
                      ),
                      Tab(
                        icon: const Icon(Icons.vaccines_rounded),
                        text: tr('التطعيمات', 'Vaccines'),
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
                      _page(_growth()),
                      _page(_vaccinations()),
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
  }

  Widget _header(BuildContext context) {
    final fileNumber = patient.id == null
        ? tr('مسودة', 'Draft')
        : '#${patient.id!.substring(0, patient.id!.length > 8 ? 8 : patient.id!.length).toUpperCase()}';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [accent.withValues(alpha: 0.86), accent, _skyDark],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(top: -48, end: -40, child: _orb(142)),
          PositionedDirectional(bottom: -70, start: 30, child: _orb(118)),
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
                  Expanded(
                    child: Text(
                      tr('ملف الطفل · Patient profile', 'Patient profile'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: tr('تعديل الملف', 'Edit profile'),
                    onPressed: onEdit,
                    color: Colors.white,
                    icon: const Icon(Icons.edit_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.55),
                        width: 4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      patient.isBoy ? Icons.boy_rounded : Icons.girl_rounded,
                      color: accent,
                      size: 49,
                    ),
                  ),
                  const SizedBox(width: 14),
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
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 7,
                          runSpacing: 6,
                          children: [
                            _headerChip(Icons.cake_outlined, ageText),
                            _headerChip(
                              patient.isBoy
                                  ? Icons.male_rounded
                                  : Icons.female_rounded,
                              tr(
                                patient.isBoy ? 'ولد' : 'بنت',
                                patient.isBoy ? 'Boy' : 'Girl',
                              ),
                            ),
                            _headerChip(Icons.folder_open_rounded, fileNumber),
                          ],
                        ),
                        if (patient.diagnosis.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            patient.diagnosis,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _orb(double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: 0.08),
    ),
  );

  Widget _headerChip(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.17),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.17)),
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

  List<Widget> _overview() {
    return [
      if (patient.allergies.isNotEmpty) _alertCard(),
      _overviewHero(),
      const SizedBox(height: 12),
      _careJourney(),
      const SizedBox(height: 12),
      if (patient.diagnosis.isNotEmpty ||
          patient.complaint.isNotEmpty ||
          patient.reasons.isNotEmpty)
        _card(
          Icons.medical_information_outlined,
          tr('الزيارة الحالية', 'Current visit'),
          _rows([
            if (patient.diagnosis.isNotEmpty)
              (tr('التشخيص', 'Diagnosis'), patient.diagnosis),
            if (patient.complaint.isNotEmpty)
              (tr('الشكوى', 'Complaint'), patient.complaint),
            if (patient.reasons.isNotEmpty)
              (tr('سبب الزيارة', 'Reason'), patient.reasons.join(' · ')),
          ]),
        ),
      if (patient.followUpDate != null) _followUpCard(patient.followUpDate!),
      if (_hasHealthHistory) _healthHistoryCard(),
      _splitCards(),
    ];
  }

  List<Widget> _growth() {
    final points = _historyPoints();
    final measurements = _measurementRows();
    final hasReadings =
        patient.weight.isNotEmpty ||
        patient.height.isNotEmpty ||
        patient.headCircumference.isNotEmpty ||
        points.$1.isNotEmpty ||
        points.$2.isNotEmpty ||
        points.$3.isNotEmpty;
    if (!hasReadings) {
      return [
        _empty(
          Icons.straighten_rounded,
          tr('لا توجد قياسات نمو بعد.', 'No growth measurements yet.'),
        ),
      ];
    }
    return [
      _sectionHeading(
        Icons.insights_rounded,
        tr('تحليل النمو', 'Growth analysis'),
        tr(
          'مقارنة القياسات الحالية وسجل النمو مع مرجع العمر.',
          'Current readings and growth history compared with age reference.',
        ),
      ),
      const SizedBox(height: 12),
      _collapsibleCard(
        Icons.timeline_rounded,
        tr('المنحنيات السريرية', 'Clinical growth charts'),
        AdvancedPediatricGrowthCharts(
          isBoy: patient.isBoy,
          ageMonths: ageMonths,
          isArabic: isArabic,
          weight: double.tryParse(patient.weight),
          height: double.tryParse(patient.height),
          head: double.tryParse(patient.headCircumference),
          weightHistory: points.$1,
          heightHistory: points.$2,
          headHistory: points.$3,
        ),
        initiallyExpanded: true,
      ),
      if (ageMonths != null)
        _collapsibleCard(
          Icons.accessibility_new_rounded,
          tr('مجسم الطفل والمرجع', 'Child and reference model'),
          PediatricGrowthModel(
            isBoy: patient.isBoy,
            ageMonths: ageMonths!,
            isArabic: isArabic,
            weight: double.tryParse(patient.weight),
            height: double.tryParse(patient.height),
            head: double.tryParse(patient.headCircumference),
          ),
          initiallyExpanded: false,
        ),
      if (measurements.isNotEmpty)
        _card(
          Icons.query_stats_rounded,
          tr('سجل القياسات', 'Measurement history'),
          _measurementHistory(rows: measurements),
        ),
    ];
  }

  List<Widget> _vaccinations() {
    final complete = patient.completedVaccinationIds
        .where((id) => whoVaccineSchedule.any((dose) => dose.id == id))
        .length;
    final hasData =
        complete > 0 ||
        patient.additionalVaccinations.isNotEmpty ||
        patient.vaccinationStatus != PediatricVaccinationStatus.unknown ||
        dueVaccines.isNotEmpty ||
        nextVaccine != null;
    if (!hasData) {
      return [
        _empty(
          Icons.vaccines_outlined,
          tr('لم تُسجل جرعات تطعيم بعد.', 'No vaccines recorded yet.'),
        ),
      ];
    }
    final status = switch (patient.vaccinationStatus) {
      PediatricVaccinationStatus.unknown =>
        dueVaccines.isEmpty
            ? tr('غير مسجلة', 'Not recorded')
            : tr('تحتاج مراجعة', 'Needs review'),
      PediatricVaccinationStatus.upToDate => tr('مكتملة', 'Up to date'),
      PediatricVaccinationStatus.needsReview => tr(
        'تحتاج مراجعة',
        'Needs review',
      ),
    };
    return [
      if (dueVaccines.isNotEmpty)
        _dueVaccinesCard(dueVaccines)
      else if (nextVaccine != null)
        _nextVaccineCard(nextVaccine!),
      if (nextAdditionalVaccine != null)
        _nextAdditionalVaccineCard(nextAdditionalVaccine!),
      _card(
        Icons.verified_user_outlined,
        tr('برنامج التطعيمات', 'Vaccination program'),
        PediatricVaccinationTabs(
          isArabic: isArabic,
          basic: Column(
            children: [
              Row(
                children: [
                  _vaccineRing(complete / whoVaccineSchedule.length),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          status,
                          style: TextStyle(
                            color: accent,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$complete / ${whoVaccineSchedule.length} ${tr('جرعة أساسية', 'core doses')}',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              PediatricVaccinationSchedule(
                completedIds: patient.completedVaccinationIds.toSet(),
                isArabic: isArabic,
                showAll: true,
              ),
            ],
          ),
          additional: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_nextAdditionalReminder case final reminder?)
                _additionalReminderCard(reminder),
              if (patient.additionalVaccinations.isEmpty)
                _emptyInline(
                  tr(
                    'لا توجد تطعيمات إضافية مسجلة.',
                    'No additional vaccines recorded.',
                  ),
                )
              else
                _additionalVaccinations(),
              if (onAddAdditionalVaccination != null) ...[
                const SizedBox(height: 12),
                Builder(
                  builder: (context) => OutlinedButton.icon(
                    key: const Key('add-additional-vaccine'),
                    onPressed: () => _showAddAdditionalVaccination(context),
                    icon: const Icon(Icons.add_task_rounded),
                    label: Text(
                      tr('إضافة تطعيم وموعد تذكير', 'Add vaccine & reminder'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _history() {
    final measurements = _measurementRows();
    return [
      _sectionHeading(
        Icons.history_edu_rounded,
        tr('تاريخ الملف', 'Patient history'),
        tr(
          'الشكوى والتشخيص وتفاصيل كل زيارة بترتيب زمني.',
          'Complaint, diagnosis, and visit details in chronological order.',
        ),
      ),
      const SizedBox(height: 12),
      _card(
        Icons.event_note_rounded,
        tr('سجل الزيارات', 'Visit history'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onNewVisit != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: FilledButton.icon(
                  key: const Key('pediatric-new-visit'),
                  onPressed: onNewVisit,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: Text(tr('تسجيل زيارة جديدة', 'Record new visit')),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
            if (patient.visits.isEmpty)
              _emptyInline(
                tr(
                  'لا توجد زيارات سابقة. استخدم زر الزيارة الجديدة.',
                  'No previous visits. Use the new visit button.',
                ),
              )
            else
              _visitHistory(),
          ],
        ),
      ),
      if (measurements.isNotEmpty)
        _card(
          Icons.monitor_heart_outlined,
          tr('سجل القياسات', 'Measurement history'),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.055),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: 0.1)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.history_toggle_off_rounded,
                      color: accent,
                      size: 17,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        tr(
                          'قراءات كل زيارة مرتبة من الأحدث إلى الأقدم.',
                          'Every visit reading, ordered newest to oldest.',
                        ),
                        style: TextStyle(
                          color: accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _measurementHistory(rows: measurements),
            ],
          ),
        ),
    ];
  }

  Widget _overviewHero() => Container(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          accent,
          accent.withValues(alpha: 0.82),
          const Color(0xFF6D5CE7).withValues(alpha: 0.72),
        ],
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: 0.22),
          blurRadius: 22,
          offset: const Offset(0, 9),
        ),
      ],
    ),
    child: Stack(
      children: [
        PositionedDirectional(end: -26, top: -32, child: _orb(118)),
        PositionedDirectional(start: 42, bottom: -58, child: _orb(104)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.93),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.44),
                      width: 4,
                    ),
                  ),
                  child: Icon(
                    patient.isBoy ? Icons.boy_rounded : Icons.girl_rounded,
                    color: accent,
                    size: 38,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('ملف الرعاية الشامل', 'Complete care profile'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'الصحة الحالية، الخلفية الطبية، بداية الحياة وخطة المتابعة.',
                          'Current health, medical background, birth story and follow-up plan.',
                        ),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 10.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _overviewHeroChip(Icons.cake_outlined, ageText),
                _overviewHeroChip(
                  Icons.favorite_border_rounded,
                  patient.allergies.isEmpty
                      ? tr('لا توجد حساسية مسجلة', 'No allergy recorded')
                      : tr('يوجد تنبيه حساسية', 'Allergy alert present'),
                ),
                _overviewHeroChip(
                  Icons.event_available_outlined,
                  patient.followUpDate == null
                      ? tr('بدون موعد متابعة', 'No follow-up set')
                      : '${tr('المتابعة', 'Follow-up')} ${_shortDate(patient.followUpDate!)}',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );

  Widget _overviewHeroChip(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _careJourney() {
    final steps = <(IconData, String, String, Color)>[
      (
        Icons.child_care_outlined,
        tr('الولادة', 'Birth'),
        patient.birthType.isEmpty
            ? tr('غير مسجلة', 'Not recorded')
            : patient.birthType == 'C-section'
            ? tr('قيصرية', 'C-section')
            : tr('طبيعية', 'Normal'),
        const Color(0xFF6A5AE0),
      ),
      (
        Icons.restaurant_rounded,
        tr('التغذية', 'Feeding'),
        patient.feeding.isEmpty
            ? tr('غير مسجلة', 'Not recorded')
            : _feedingLabel(patient.feeding),
        const Color(0xFF12A58D),
      ),
      (
        Icons.directions_run_rounded,
        tr('التطور', 'Development'),
        patient.developmentNotes.isEmpty
            ? tr('غير موثق', 'Not documented')
            : tr('متابعة موثقة', 'Documented'),
        const Color(0xFFE87924),
      ),
      (
        Icons.medical_services_outlined,
        tr('الخلفية', 'Background'),
        _hasHealthHistory
            ? tr('تاريخ مسجل', 'History recorded')
            : tr('غير مسجل', 'Not recorded'),
        accent,
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFE3EBF3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F2942),
            blurRadius: 15,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 620 ? 4 : 2;
          final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final step in steps)
                SizedBox(
                  width: width,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: step.$4.withValues(alpha: 0.065),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: step.$4.withValues(alpha: 0.11),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(step.$1, color: step.$4, size: 18),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.$2,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                step.$3,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: step.$4,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _splitCards() {
    final cards = <Widget>[
      if (patient.birthType.isNotEmpty ||
          patient.preterm ||
          patient.birthWeight.isNotEmpty ||
          patient.feeding.isNotEmpty)
        _card(
          Icons.child_friendly_outlined,
          tr('الولادة والتغذية', 'Birth & feeding'),
          _rows([
            if (patient.birthType.isNotEmpty)
              (
                tr('نوع الولادة', 'Delivery'),
                patient.birthType == 'C-section'
                    ? tr('قيصرية', 'C-section')
                    : tr('طبيعية', 'Normal'),
              ),
            if (patient.preterm)
              (tr('الولادة', 'Birth'), tr('مبكرة', 'Preterm')),
            if (patient.birthWeight.isNotEmpty)
              (tr('وزن الولادة', 'Birth weight'), '${patient.birthWeight} kg'),
            if (patient.feeding.isNotEmpty)
              (tr('التغذية', 'Feeding'), _feedingLabel(patient.feeding)),
            if (patient.formulaFeeding.isNotEmpty)
              (tr('وصفة التغذية', 'Formula details'), patient.formulaFeeding),
          ]),
        ),
      if (patient.currentMedications.isNotEmpty ||
          patient.allergies.isNotEmpty ||
          patient.developmentNotes.isNotEmpty)
        _card(
          Icons.health_and_safety_outlined,
          tr('السلامة والرعاية', 'Safety & care'),
          _rows([
            if (patient.allergies.isNotEmpty)
              (tr('الحساسية', 'Allergies'), patient.allergies),
            if (patient.currentMedications.isNotEmpty)
              (
                tr('الأدوية الحالية', 'Current medication'),
                patient.currentMedications,
              ),
            if (patient.developmentNotes.isNotEmpty)
              (tr('التطور', 'Development'), patient.developmentNotes),
          ]),
        ),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 700) {
          return Column(children: cards);
        }
        return Wrap(
          spacing: 12,
          runSpacing: 0,
          children: [
            for (final card in cards)
              SizedBox(width: (constraints.maxWidth - 12) / 2, child: card),
          ],
        );
      },
    );
  }

  Widget _alertCard() => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF2F1),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFFFC8C4)),
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            color: Color(0xFFFFE0DD),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFD43838),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('تنبيه حساسية', 'Allergy alert'),
                style: const TextStyle(
                  color: Color(0xFFB42318),
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                patient.allergies,
                style: const TextStyle(
                  color: Color(0xFF7A271A),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _healthHistoryCard() => _card(
    Icons.family_restroom_rounded,
    tr('الخلفية الطبية والوراثية', 'Medical & genetic background'),
    _rows([
      if (patient.history.isNotEmpty)
        (tr('التاريخ المرضي', 'Medical history'), patient.history.join(' · ')),
      if (patient.medicalHistoryDetails.isNotEmpty)
        (
          tr('تفاصيل التاريخ المرضي', 'Medical details'),
          patient.medicalHistoryDetails,
        ),
      if (patient.familyHistory.isNotEmpty)
        (tr('التاريخ العائلي', 'Family history'), patient.familyHistory),
      if (patient.geneticHistory.isNotEmpty)
        (
          tr('التاريخ الجيني/الوراثي', 'Genetic history'),
          patient.geneticHistory,
        ),
      if (patient.surgicalHistory.isNotEmpty)
        (tr('التاريخ الجراحي', 'Surgical history'), patient.surgicalHistory),
      if (patient.developmentNotes.isNotEmpty)
        (tr('التطور الحركي واللغوي', 'Development'), patient.developmentNotes),
    ]),
  );

  Widget _dueVaccinesCard(List<WhoVaccineDose> doses) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFF4E8), Color(0xFFFFFAF3)],
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
      ),
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: const Color(0xFFFFD6A1)),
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
                color: const Color(0xFFFFDDAE),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.notification_important_outlined,
                color: Color(0xFFB45309),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('تطعيمات مستحقة الآن', 'Vaccines due now'),
                    style: const TextStyle(
                      color: Color(0xFF92400E),
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr(
                      '${doses.length} جرعة حسب عمر الطفل وتاريخ الميلاد',
                      '${doses.length} doses based on the child age and birth date',
                    ),
                    style: const TextStyle(
                      color: Color(0xFFA16207),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < doses.length; i++) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF59E0B),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '${doses[i].nameAr} · ${doses[i].nameEn}',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  patient.birthDate == null
                      ? doses[i].age
                      : _shortDate(
                          vaccineDueDate(patient.birthDate!, doses[i].ageSort),
                        ),
                  style: const TextStyle(
                    color: Color(0xFFB45309),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          if (i < doses.length - 1) const SizedBox(height: 7),
        ],
      ],
    ),
  );

  Widget _nextVaccineCard(WhoVaccineDose dose) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          accent.withValues(alpha: 0.10),
          accent.withValues(alpha: 0.035),
        ],
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: accent.withValues(alpha: 0.18)),
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(Icons.vaccines_rounded, color: accent),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('التطعيم التالي المستحق', 'Next vaccine due'),
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${dose.nameAr} · ${dose.nameEn}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 7),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            patient.birthDate == null
                ? dose.age
                : '${dose.age}\n${_date(vaccineDueDate(patient.birthDate!, dose.ageSort))}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _nextAdditionalVaccineCard(
    (AdditionalVaccineOption, DateTime?) suggestion,
  ) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E8),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFFFE3A7)),
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFFFE7AE),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.add_circle_outline_rounded,
            color: Color(0xFFA86405),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('تطعيم إضافي مقترح', 'Optional vaccine suggestion'),
                style: const TextStyle(
                  color: Color(0xFFA86405),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${suggestion.$1.nameAr} · ${suggestion.$1.nameEn}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            suggestion.$2 == null
                ? suggestion.$1.suggestedAge
                : '${suggestion.$1.suggestedAge}\n${_date(suggestion.$2!)}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF8A5A16),
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _followUpCard(DateTime date) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: accent.withValues(alpha: 0.14)),
    ),
    child: Row(
      children: [
        Icon(Icons.event_available_rounded, color: accent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            tr('المراجعة القادمة', 'Next follow-up'),
            style: const TextStyle(
              color: _ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          _date(date),
          style: TextStyle(
            color: accent,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  Widget _vaccineRing(double value) => SizedBox(
    width: 64,
    height: 64,
    child: Stack(
      fit: StackFit.expand,
      children: [
        CircularProgressIndicator(
          value: value.clamp(0, 1),
          strokeWidth: 7,
          backgroundColor: accent.withValues(alpha: 0.10),
          color: accent,
        ),
        Center(
          child: Text(
            '${(value * 100).round()}%',
            style: TextStyle(
              color: accent,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _card(IconData icon, String title, Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE4ECF3)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x080F2942),
          blurRadius: 16,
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
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );

  Widget _collapsibleCard(
    IconData icon,
    String title,
    Widget child, {
    bool initiallyExpanded = false,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE1EAF3)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x080F2942),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Theme(
      data: ThemeData().copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: accent, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: _ink,
            fontSize: 14.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 2, 14, 16),
        children: [child],
      ),
    ),
  );

  Widget _rows(List<(String, String)> rows) => Column(
    children: [
      for (var i = 0; i < rows.length; i++) ...[
        if (i > 0) const Divider(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 118,
              child: Text(
                rows[i].$1,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                rows[i].$2,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ],
    ],
  );

  List<PediatricMeasurementRecord> _measurementRows() {
    final rows = <PediatricMeasurementRecord>[
      ...patient.measurements,
      for (final visit in patient.visits)
        if (visit.weight.isNotEmpty ||
            visit.height.isNotEmpty ||
            visit.headCircumference.isNotEmpty ||
            visit.temperature.isNotEmpty)
          PediatricMeasurementRecord(
            date: visit.date,
            weight: visit.weight,
            height: visit.height,
            headCircumference: visit.headCircumference,
            temperature: visit.temperature,
          ),
    ];
    final unique = <String, PediatricMeasurementRecord>{};
    for (final row in rows) {
      final key =
          '${row.date.year}-${row.date.month}-${row.date.day}|'
          '${row.weight}|${row.height}|${row.headCircumference}|'
          '${row.temperature}';
      unique[key] = row;
    }
    return unique.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  Widget _measurementHistory({List<PediatricMeasurementRecord>? rows}) {
    final records = rows ?? _measurementRows();
    return Column(
      children: [
        for (var i = 0; i < records.length && i < 8; i++) ...[
          Row(
            children: [
              Container(
                width: 66,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _shortDate(records[i].date),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: accent,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _readingChips(
                  weight: records[i].weight,
                  height: records[i].height,
                  head: records[i].headCircumference,
                  temperature: records[i].temperature,
                ),
              ),
            ],
          ),
          if (i < records.length - 1 && i < 7) const Divider(height: 17),
        ],
      ],
    );
  }

  Widget _emptyInline(String message) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: const Color(0xFFF7FAFC),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE3EBF2)),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: const TextStyle(color: _muted, fontSize: 12),
    ),
  );

  Widget _visitHistory() {
    final rows = [...patient.visits]..sort((a, b) => b.date.compareTo(a.date));
    return Column(
      children: [
        for (var i = 0; i < rows.length && i < 8; i++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 34,
                  child: Column(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.24),
                              blurRadius: 7,
                            ),
                          ],
                        ),
                      ),
                      if (i < rows.length - 1 && i < 7)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: accent.withValues(alpha: 0.16),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [accent.withValues(alpha: 0.075), Colors.white],
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                      ),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: accent.withValues(alpha: 0.13)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                _date(rows[i].date),
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.event_note_outlined,
                              size: 16,
                              color: accent.withValues(alpha: 0.72),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        if (rows[i].diagnosis.isNotEmpty)
                          Text(
                            rows[i].diagnosis,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        if (rows[i].complaint.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              '${tr('الشكوى', 'Complaint')}: ${rows[i].complaint}',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 11.5,
                                height: 1.35,
                              ),
                            ),
                          ),
                        if (rows[i].reason.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              '${tr('السبب', 'Reason')}: ${rows[i].reason}',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _readingChips({
    required String weight,
    required String height,
    required String head,
    required String temperature,
  }) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      if (weight.isNotEmpty)
        _readingChip(tr('وزن', 'Weight'), weight, 'kg', accent),
      if (height.isNotEmpty)
        _readingChip(
          tr('طول', 'Height'),
          height,
          'cm',
          const Color(0xFF6A5AE0),
        ),
      if (head.isNotEmpty)
        _readingChip(tr('رأس', 'Head'), head, 'cm', const Color(0xFF12A58D)),
      if (temperature.isNotEmpty)
        _readingChip(
          tr('حرارة', 'Temp'),
          temperature,
          '°C',
          const Color(0xFFE87924),
        ),
    ],
  );

  Widget _readingChip(String label, String value, String unit, Color color) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.11)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          children: [
            Text(
              label,
              style: TextStyle(
                color: color.withValues(alpha: 0.92),
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 5),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    unit,
                    style: TextStyle(
                      color: color,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _additionalVaccinations() => Column(
    children: [
      for (var i = 0; i < patient.additionalVaccinations.length; i++) ...[
        Row(
          children: [
            Icon(
              patient.additionalVaccinations[i].taken
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: patient.additionalVaccinations[i].taken
                  ? const Color(0xFF16865B)
                  : _muted,
              size: 20,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                patient.additionalVaccinations[i].nameEn.isEmpty
                    ? patient.additionalVaccinations[i].name
                    : '${patient.additionalVaccinations[i].name} · ${patient.additionalVaccinations[i].nameEn}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (patient.additionalVaccinations[i].when.isNotEmpty)
              Text(
                patient.additionalVaccinations[i].when,
                style: const TextStyle(color: _muted, fontSize: 10.5),
              ),
            if (patient.additionalVaccinations[i].reminderDate != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      size: 13,
                      color: Color(0xFFA86405),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _date(patient.additionalVaccinations[i].reminderDate!),
                      style: const TextStyle(
                        color: Color(0xFFA86405),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        if (i < patient.additionalVaccinations.length - 1)
          const Divider(height: 18),
      ],
    ],
  );

  PediatricAdditionalVaccination? get _nextAdditionalReminder {
    final reminders =
        patient.additionalVaccinations
            .where((item) => !item.taken && item.reminderDate != null)
            .toList()
          ..sort((a, b) => a.reminderDate!.compareTo(b.reminderDate!));
    return reminders.firstOrNull;
  }

  Widget _additionalReminderCard(PediatricAdditionalVaccination reminder) {
    final date = reminder.reminderDate!;
    final days = date
        .difference(
          DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
          ),
        )
        .inDays;
    final timing = days < 0
        ? tr('متأخر', 'Overdue')
        : days == 0
        ? tr('اليوم', 'Today')
        : tr('بعد $days يوم', 'In $days days');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3D6), Color(0xFFFFFAEF)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD98A)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Color(0xFFFFE2A8),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notification_important_outlined,
              color: Color(0xFFA86405),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('التطعيم الإضافي القادم', 'Next additional vaccine'),
                  style: const TextStyle(
                    color: Color(0xFFA86405),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  reminder.nameEn.isEmpty
                      ? reminder.name
                      : '${reminder.name} · ${reminder.nameEn}',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                _date(date),
                style: const TextStyle(
                  color: Color(0xFFA86405),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                timing,
                style: const TextStyle(
                  color: Color(0xFF8A6A24),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showAddAdditionalVaccination(BuildContext context) async {
    final name = TextEditingController();
    final when = TextEditingController();
    final notes = TextEditingController();
    DateTime? reminderDate;
    var taken = false;
    final result = await showDialog<PediatricAdditionalVaccination>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            tr('تطعيم إضافي وتذكير', 'Additional vaccine & reminder'),
          ),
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
                      labelText: tr(
                        'تاريخ الجرعة أو العمر',
                        'Dose date or age',
                      ),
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
                          ? tr('اختيار موعد التذكير', 'Choose reminder date')
                          : '${tr('التذكير', 'Reminder')}: ${_date(reminderDate!)}',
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
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('إلغاء', 'Cancel')),
            ),
            FilledButton(
              onPressed: () {
                final vaccineName = name.text.trim();
                if (vaccineName.isEmpty) return;
                Navigator.pop(
                  dialogContext,
                  PediatricAdditionalVaccination(
                    name: vaccineName,
                    when: when.text.trim(),
                    reminderDate: reminderDate,
                    taken: taken,
                    notes: notes.text.trim(),
                  ),
                );
              },
              child: Text(tr('حفظ', 'Save')),
            ),
          ],
        ),
      ),
    );
    if (result != null) onAddAdditionalVaccination?.call(result);
  }

  (List<GrowthChartPoint>, List<GrowthChartPoint>, List<GrowthChartPoint>)
  _historyPoints() {
    final weight = <GrowthChartPoint>[];
    final height = <GrowthChartPoint>[];
    final head = <GrowthChartPoint>[];
    final birthDate = patient.birthDate;
    if (birthDate == null) return (weight, height, head);
    final seen = <String>{};
    void add(
      DateTime date,
      String weightText,
      String heightText,
      String headText,
    ) {
      final days = date.difference(birthDate).inDays;
      if (days < 0) return;
      final key =
          '${date.year}-${date.month}-${date.day}|$weightText|$heightText|$headText';
      if (!seen.add(key)) return;
      final months = days / 30.4375;
      final weightValue = double.tryParse(weightText);
      final heightValue = double.tryParse(heightText);
      final headValue = double.tryParse(headText);
      if (weightValue != null) {
        weight.add(GrowthChartPoint(ageMonths: months, value: weightValue));
      }
      if (heightValue != null) {
        height.add(GrowthChartPoint(ageMonths: months, value: heightValue));
      }
      if (headValue != null) {
        head.add(GrowthChartPoint(ageMonths: months, value: headValue));
      }
    }

    for (final record in patient.measurements) {
      add(record.date, record.weight, record.height, record.headCircumference);
    }
    for (final visit in patient.visits) {
      add(visit.date, visit.weight, visit.height, visit.headCircumference);
    }
    return (weight, height, head);
  }

  Widget _sectionHeading(IconData icon, String title, String subtitle) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11.5)),
        ],
      );

  Widget _empty(IconData icon, String message) => Container(
    margin: const EdgeInsets.only(top: 50),
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFE4ECF3)),
    ),
    child: Column(
      children: [
        Icon(icon, color: accent.withValues(alpha: 0.45), size: 48),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _muted,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';

  String _shortDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year.toString().substring(2)}';

  String _feedingLabel(String value) => switch (value) {
    'Breast' => tr('رضاعة طبيعية', 'Breastfeeding'),
    'Formula' => tr('حليب صناعي', 'Formula'),
    'Mixed' => tr('تغذية مختلطة', 'Mixed feeding'),
    'Solid food' => tr('طعام عادي', 'Solid food'),
    _ => value,
  };
}

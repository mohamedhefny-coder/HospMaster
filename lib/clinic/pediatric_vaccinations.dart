import 'package:flutter/material.dart';

class WhoVaccineDose {
  const WhoVaccineDose({
    required this.id,
    required this.age,
    required this.nameAr,
    required this.nameEn,
    required this.ageSort,
  });

  final String id;
  final String age;
  final String nameAr;
  final String nameEn;
  final double ageSort;
}

DateTime vaccineDueDate(DateTime birthDate, double ageMonths) {
  final wholeMonths = ageMonths.floor();
  final fraction = ageMonths - wholeMonths;
  final anchor = DateTime(birthDate.year, birthDate.month + wholeMonths, 1);
  final lastDay = DateTime(anchor.year, anchor.month + 1, 0).day;
  final clampedDay = birthDate.day > lastDay ? lastDay : birthDate.day;
  return DateTime(
    anchor.year,
    anchor.month,
    clampedDay,
  ).add(Duration(days: (fraction * 30.4375).round()));
}

const whoVaccineSchedule = <WhoVaccineDose>[
  WhoVaccineDose(
    id: 'bcg-birth',
    age: 'Birth',
    nameAr: 'بي سي جي (الدرن)',
    nameEn: 'BCG',
    ageSort: 0,
  ),
  WhoVaccineDose(
    id: 'hepb-birth',
    age: 'Birth',
    nameAr: 'الالتهاب الكبدي ب - جرعة الولادة',
    nameEn: 'Hepatitis B birth dose',
    ageSort: 0.1,
  ),
  WhoVaccineDose(
    id: 'hepb-1',
    age: '6 weeks',
    nameAr: 'الالتهاب الكبدي ب - الجرعة 1',
    nameEn: 'Hepatitis B dose 1',
    ageSort: 1.5,
  ),
  WhoVaccineDose(
    id: 'pentavalent-1',
    age: '6 weeks',
    nameAr: 'اللقاح الخماسي - الجرعة 1',
    nameEn: 'Pentavalent vaccine dose 1',
    ageSort: 1.5,
  ),
  WhoVaccineDose(
    id: 'pcv-1',
    age: '6 weeks',
    nameAr: 'المكورات الرئوية - الجرعة 1',
    nameEn: 'Pneumococcal conjugate dose 1',
    ageSort: 1.5,
  ),
  WhoVaccineDose(
    id: 'rota-1',
    age: '6 weeks',
    nameAr: 'فيروس الروتا - الجرعة 1',
    nameEn: 'Rotavirus dose 1',
    ageSort: 1.5,
  ),
  WhoVaccineDose(
    id: 'opv-ipv-1',
    age: '6 weeks',
    nameAr: 'شلل الأطفال - الجرعة 1',
    nameEn: 'Polio dose 1 (IPV/OPV)',
    ageSort: 1.5,
  ),
  WhoVaccineDose(
    id: 'dtp-2',
    age: '10 weeks',
    nameAr: 'اللقاح الثلاثي - الجرعة 2',
    nameEn: 'DTP-containing dose 2',
    ageSort: 2.5,
  ),
  WhoVaccineDose(
    id: 'pcv-2',
    age: '10 weeks',
    nameAr: 'المكورات الرئوية - الجرعة 2',
    nameEn: 'Pneumococcal conjugate dose 2',
    ageSort: 2.5,
  ),
  WhoVaccineDose(
    id: 'rota-2',
    age: '10 weeks',
    nameAr: 'فيروس الروتا - الجرعة 2',
    nameEn: 'Rotavirus dose 2',
    ageSort: 2.5,
  ),
  WhoVaccineDose(
    id: 'opv-ipv-2',
    age: '10 weeks',
    nameAr: 'شلل الأطفال - الجرعة 2',
    nameEn: 'Polio dose 2 (IPV/OPV)',
    ageSort: 2.5,
  ),
  WhoVaccineDose(
    id: 'dtp-3',
    age: '14 weeks',
    nameAr: 'اللقاح الثلاثي - الجرعة 3',
    nameEn: 'DTP-containing dose 3',
    ageSort: 3.5,
  ),
  WhoVaccineDose(
    id: 'pcv-3',
    age: '14 weeks',
    nameAr: 'المكورات الرئوية - الجرعة 3',
    nameEn: 'Pneumococcal conjugate dose 3',
    ageSort: 3.5,
  ),
  WhoVaccineDose(
    id: 'opv-ipv-3',
    age: '14 weeks',
    nameAr: 'شلل الأطفال - الجرعة 3',
    nameEn: 'Polio dose 3 (IPV/OPV)',
    ageSort: 3.5,
  ),
  WhoVaccineDose(
    id: 'measles-1',
    age: '9 months',
    nameAr: 'الحصبة - الجرعة 1',
    nameEn: 'Measles-containing dose 1',
    ageSort: 9,
  ),
  WhoVaccineDose(
    id: 'yellow-fever',
    age: '9–12 months',
    nameAr: 'الحمى الصفراء (في الدول المستوطنة)',
    nameEn: 'Yellow fever (endemic countries)',
    ageSort: 10,
  ),
  WhoVaccineDose(
    id: 'measles-2',
    age: '15–18 months',
    nameAr: 'الحصبة - الجرعة 2',
    nameEn: 'Measles-containing dose 2',
    ageSort: 16,
  ),
  WhoVaccineDose(
    id: 'dtp-booster',
    age: '18 months',
    nameAr: 'جرعة منشطة للثلاثي',
    nameEn: 'DTP booster',
    ageSort: 18,
  ),
  WhoVaccineDose(
    id: 'polio-booster',
    age: '4–6 years',
    nameAr: 'جرعة منشطة لشلل الأطفال',
    nameEn: 'Polio booster',
    ageSort: 60,
  ),
];

List<WhoVaccineDose> dueWhoVaccineDoses({
  required double ageMonths,
  required Set<String> completedIds,
}) {
  return [
    for (final dose in whoVaccineSchedule)
      if (!completedIds.contains(dose.id) && dose.ageSort <= ageMonths + 0.05)
        dose,
  ]..sort((a, b) => a.ageSort.compareTo(b.ageSort));
}

class AdditionalVaccineOption {
  const AdditionalVaccineOption({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.suggestedAge,
    this.dueMonths,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String suggestedAge;
  final double? dueMonths;
}

const additionalVaccineOptions = <AdditionalVaccineOption>[
  AdditionalVaccineOption(
    id: 'influenza',
    nameAr: 'الإنفلونزا الموسمية',
    nameEn: 'Seasonal influenza',
    suggestedAge: 'سنويًا من 6 أشهر',
    dueMonths: 6,
  ),
  AdditionalVaccineOption(
    id: 'hepatitis-a',
    nameAr: 'الالتهاب الكبدي أ',
    nameEn: 'Hepatitis A',
    suggestedAge: 'من 12 شهرًا',
    dueMonths: 12,
  ),
  AdditionalVaccineOption(
    id: 'varicella',
    nameAr: 'الجديري المائي',
    nameEn: 'Varicella / Chickenpox',
    suggestedAge: 'من 12 شهرًا',
    dueMonths: 12,
  ),
  AdditionalVaccineOption(
    id: 'mmr',
    nameAr: 'الحصبة والنكاف والحصبة الألمانية',
    nameEn: 'MMR',
    suggestedAge: 'حسب البرنامج الوطني',
    dueMonths: 12,
  ),
  AdditionalVaccineOption(
    id: 'meningococcal',
    nameAr: 'المكورات السحائية',
    nameEn: 'Meningococcal',
    suggestedAge: 'حسب العمر وخطر التعرض',
    dueMonths: 11,
  ),
  AdditionalVaccineOption(
    id: 'typhoid',
    nameAr: 'التيفوئيد',
    nameEn: 'Typhoid',
    suggestedAge: 'حسب السفر والانتشار',
    dueMonths: 24,
  ),
  AdditionalVaccineOption(
    id: 'hpv',
    nameAr: 'فيروس الورم الحليمي',
    nameEn: 'Human papillomavirus (HPV)',
    suggestedAge: 'حسب البرنامج الوطني',
    dueMonths: 108,
  ),
  AdditionalVaccineOption(
    id: 'covid',
    nameAr: 'كوفيد-19',
    nameEn: 'COVID-19',
    suggestedAge: 'حسب الإرشادات الحالية',
    dueMonths: 6,
  ),
];

class PediatricAdditionalVaccination {
  const PediatricAdditionalVaccination({
    required this.name,
    this.nameEn = '',
    this.when = '',
    this.dueMonths,
    this.reminderDate,
    this.taken = false,
    this.notes = '',
  });

  final String name;
  final String nameEn;
  final String when;
  final double? dueMonths;
  final DateTime? reminderDate;
  final bool taken;
  final String notes;

  factory PediatricAdditionalVaccination.fromJson(Map<String, dynamic> json) =>
      PediatricAdditionalVaccination(
        name: json['name']?.toString() ?? '',
        nameEn: json['name_en']?.toString() ?? '',
        when: json['when']?.toString() ?? '',
        dueMonths: (json['due_months'] as num?)?.toDouble(),
        reminderDate: DateTime.tryParse(
          json['reminder_date']?.toString() ?? '',
        ),
        taken: json['taken'] == true,
        notes: json['notes']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'name_en': nameEn,
    'when': when,
    'due_months': dueMonths,
    'reminder_date': reminderDate?.toIso8601String(),
    'taken': taken,
    'notes': notes,
  };

  PediatricAdditionalVaccination copyWith({
    bool? taken,
    DateTime? reminderDate,
  }) => PediatricAdditionalVaccination(
    name: name,
    nameEn: nameEn,
    when: when,
    dueMonths: dueMonths,
    reminderDate: reminderDate ?? this.reminderDate,
    taken: taken ?? this.taken,
    notes: notes,
  );
}

class PediatricVaccinationSchedule extends StatelessWidget {
  const PediatricVaccinationSchedule({
    super.key,
    required this.completedIds,
    required this.isArabic,
    this.onChanged,
    this.showAll = true,
  });

  final Set<String> completedIds;
  final bool isArabic;
  final ValueChanged<Set<String>>? onChanged;
  final bool showAll;

  String tr(String ar, String en) => isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final doses = showAll
        ? whoVaccineSchedule
        : whoVaccineSchedule
              .where((dose) => completedIds.contains(dose.id))
              .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${completedIds.length}/${whoVaccineSchedule.length}',
                style: const TextStyle(
                  color: Color(0xFF1E88E5),
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
            ),
            Text(
              tr('جرعة تم أخذها', 'doses completed'),
              style: const TextStyle(
                color: Color(0xFF718096),
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
            if (onChanged != null) ...[
              const SizedBox(width: 10),
              TextButton(
                onPressed: () => onChanged!(
                  completedIds.length == whoVaccineSchedule.length
                      ? <String>{}
                      : whoVaccineSchedule.map((dose) => dose.id).toSet(),
                ),
                child: Text(
                  completedIds.length == whoVaccineSchedule.length
                      ? tr('إلغاء الكل', 'Clear all')
                      : tr('تحديد الكل', 'Select all'),
                ),
              ),
            ],
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Table(
            columnWidths: const {
              0: FlexColumnWidth(1.05),
              1: FlexColumnWidth(2.3),
              2: FixedColumnWidth(48),
            },
            border: TableBorder.symmetric(
              inside: const BorderSide(color: Color(0xFFE2EDF7)),
            ),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: Color(0xFFF0F7FE)),
                children: [
                  _cell('العمر\nAge', header: true),
                  _cell('التطعيم\nVaccine', header: true),
                  _cell('تم\nDone', header: true, center: true),
                ],
              ),
              for (final dose in doses)
                TableRow(
                  decoration: BoxDecoration(
                    color: completedIds.contains(dose.id)
                        ? const Color(0xFFF0FAF3)
                        : Colors.white,
                  ),
                  children: [
                    _cell('${_ageLabel(dose.age)}\n${dose.age}'),
                    _cell('${dose.nameAr}\n${dose.nameEn}'),
                    Checkbox(
                      value: completedIds.contains(dose.id),
                      onChanged: onChanged == null
                          ? null
                          : (_) {
                              final next = <String>{...completedIds};
                              if (!next.remove(dose.id)) next.add(dose.id);
                              onChanged!(next);
                            },
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (doses.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              tr('لم تُسجل جرعات بعد.', 'No doses recorded yet.'),
              style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          tr(
            'مرجع عام لمنظمة الصحة العالمية؛ قد يختلف برنامج الدولة وإرشادات طبيب الطفل وفق الحالة الصحية.',
            'General WHO reference; the national schedule and clinician guidance may differ for an individual child.',
          ),
          style: const TextStyle(
            color: Color(0xFF718096),
            fontSize: 10.5,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  String _ageLabel(String age) {
    if (!isArabic) return age;
    return switch (age) {
      'Birth' => 'الولادة',
      '6 weeks' => '6 أسابيع',
      '10 weeks' => '10 أسابيع',
      '14 weeks' => '14 أسابيع',
      '9 months' => '9 أشهر',
      '9–12 months' => '9–12 شهرًا',
      '15–18 months' => '15–18 شهرًا',
      '18 months' => '18 شهرًا',
      '4–6 years' => '4–6 سنوات',
      _ => age,
    };
  }

  Widget _cell(String text, {bool header = false, bool center = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Text(
          text,
          textAlign: center ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: header ? 11 : 10.5,
            color: header ? const Color(0xFF0F5FA8) : const Color(0xFF263E59),
            fontWeight: header ? FontWeight.w900 : FontWeight.w600,
          ),
        ),
      );
}

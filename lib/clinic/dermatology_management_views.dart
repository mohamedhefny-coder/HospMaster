import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';

const _green = Color(0xFF2E9F83);
const _greenDark = Color(0xFF1F7A63);
const _ink = Color(0xFF172B4D);
const _muted = Color(0xFF718096);
const _line = Color(0xFFE2E8F0);

enum _Period { today, week, month, custom }

class _VisitEvent {
  const _VisitEvent(this.patient, this.date, this.type);

  final SpecialtyClinicPatient patient;
  final DateTime date;
  final String type;
}

/// The file creation counts as the first examination; later visits are added
/// from the patient's history tab.
List<_VisitEvent> _eventsOf(List<SpecialtyClinicPatient> patients) {
  final events = <_VisitEvent>[];
  for (final patient in patients) {
    if (patient.createdAt != null) {
      events.add(_VisitEvent(patient, patient.createdAt!.toLocal(), 'exam'));
    }
    for (final visit in patient.dermatology.visits) {
      events.add(_VisitEvent(patient, visit.date, visit.type));
    }
  }
  return events;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

String _fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String _fmtMoney(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

int? _ageOf(SpecialtyClinicPatient patient) {
  final years = int.tryParse(patient.ageYears.trim());
  if (years != null) return years;
  final match = RegExp(r'\d+').firstMatch(patient.age);
  return match == null ? null : int.tryParse(match.group(0)!);
}

class DermatologyFeeSettings {
  static const _boxName = 'dermatology_fees';

  static Future<Map<String, double>> load() async {
    final box = await Hive.openBox<dynamic>(_boxName);
    final legacy = (box.get('consultation') as num?)?.toDouble() ?? 0;
    return {
      for (final key in const ['exam', 'follow_up', 'other'])
        key: (box.get(key) as num?)?.toDouble() ?? (key == 'exam' ? legacy : 0),
    };
  }

  static Future<void> save(String key, double value) async {
    final box = await Hive.openBox<dynamic>(_boxName);
    await box.put(key, value);
  }
}

mixin _PeriodState<T extends StatefulWidget> on State<T> {
  _Period period = _Period.month;
  DateTimeRange? custom;

  bool get isArabic;
  String tr(String ar, String en) => isArabic ? ar : en;

  (DateTime, DateTime) get range {
    final today = _day(DateTime.now());
    return switch (period) {
      _Period.today => (today, today),
      _Period.week => (today.subtract(const Duration(days: 6)), today),
      _Period.month => (DateTime(today.year, today.month), today),
      _Period.custom =>
        custom == null
            ? (today, today)
            : (_day(custom!.start), _day(custom!.end)),
    };
  }

  bool inRange(DateTime d) {
    final (from, to) = range;
    final day = _day(d);
    return !day.isBefore(from) && !day.isAfter(to);
  }

  Future<void> pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1),
      initialDateRange: custom,
    );
    if (picked != null) {
      setState(() {
        custom = picked;
        period = _Period.custom;
      });
    }
  }

  Widget periodChips() {
    final labels = {
      _Period.today: tr('اليوم', 'Today'),
      _Period.week: tr('آخر 7 أيام', 'Last 7 days'),
      _Period.month: tr('هذا الشهر', 'This month'),
      _Period.custom: custom == null || period != _Period.custom
          ? tr('مدة محددة', 'Custom range')
          : '${_fmtDate(custom!.start)} - ${_fmtDate(custom!.end)}',
    };
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final p in _Period.values)
          ChoiceChip(
            label: Text(labels[p]!),
            selected: period == p,
            selectedColor: _green.withValues(alpha: 0.16),
            avatar: p == _Period.custom
                ? const Icon(Icons.date_range_rounded, size: 16)
                : null,
            onSelected: (_) =>
                p == _Period.custom ? pickRange() : setState(() => period = p),
          ),
      ],
    );
  }
}

Widget _card(List<Widget> children) => Container(
  margin: const EdgeInsets.only(bottom: 12),
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: _line),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  ),
);

Widget _stat(
  String label,
  String value,
  IconData icon, {
  Color color = _green,
}) {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _statGrid(List<Widget> items) => LayoutBuilder(
  builder: (context, c) {
    final cols = c.maxWidth >= 620 ? 4 : 2;
    final w = (c.maxWidth - 10 * (cols - 1)) / cols;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [for (final i in items) SizedBox(width: w, child: i)],
    );
  },
);

Widget _barRow(String label, int value, int max, Color color) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 4),
  child: Row(
    children: [
      SizedBox(
        width: 92,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: _ink),
        ),
      ),
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: max == 0 ? 0 : value / max,
            minHeight: 10,
            color: color,
            backgroundColor: color.withValues(alpha: 0.12),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        '$value',
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
      ),
    ],
  ),
);

Widget _title(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Text(
    text,
    style: const TextStyle(
      color: _greenDark,
      fontWeight: FontWeight.w900,
      fontSize: 14,
    ),
  ),
);

class DermatologyAccountsView extends StatefulWidget {
  const DermatologyAccountsView({
    super.key,
    required this.patients,
    required this.isArabic,
  });

  final List<SpecialtyClinicPatient> patients;
  final bool isArabic;

  @override
  State<DermatologyAccountsView> createState() =>
      _DermatologyAccountsViewState();
}

class _DermatologyAccountsViewState extends State<DermatologyAccountsView>
    with _PeriodState<DermatologyAccountsView> {
  final _address = TextEditingController();
  final _minAge = TextEditingController();
  final _maxAge = TextEditingController();
  final _condition = TextEditingController();
  String _sex = '';

  @override
  bool get isArabic => widget.isArabic;

  @override
  void dispose() {
    _address.dispose();
    _minAge.dispose();
    _maxAge.dispose();
    _condition.dispose();
    super.dispose();
  }

  bool _matches(SpecialtyClinicPatient p) {
    if (_sex.isNotEmpty && p.sex != _sex) return false;
    final address = _address.text.trim().toLowerCase();
    if (address.isNotEmpty && !p.address.toLowerCase().contains(address)) {
      return false;
    }
    final condition = _condition.text.trim().toLowerCase();
    if (condition.isNotEmpty &&
        !([
          p.complaint,
          ...p.conditions,
        ].join(' ').toLowerCase().contains(condition))) {
      return false;
    }
    final minAge = int.tryParse(_minAge.text.trim());
    final maxAge = int.tryParse(_maxAge.text.trim());
    if (minAge != null || maxAge != null) {
      final age = _ageOf(p);
      if (age == null) return false;
      if (minAge != null && age < minAge) return false;
      if (maxAge != null && age > maxAge) return false;
    }
    return true;
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, size: 19, color: _green),
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  @override
  Widget build(BuildContext context) {
    final events = _eventsOf(
      widget.patients.where(_matches).toList(),
    ).where((e) => inRange(e.date)).toList();
    final patients = {for (final e in events) e.patient};
    final women = patients.where((p) => p.sex == 'female').length;
    final men = patients.where((p) => p.sex == 'male').length;
    int ofType(String t) => events.where((e) => e.type == t).length;

    final byAddress = <String, int>{};
    final byCondition = <String, int>{};
    for (final e in events) {
      final a = e.patient.address.trim();
      final key = a.isEmpty ? tr('غير محدد', 'Unspecified') : a;
      byAddress[key] = (byAddress[key] ?? 0) + 1;
    }
    for (final p in patients) {
      for (final c in p.conditions) {
        byCondition[c] = (byCondition[c] ?? 0) + 1;
      }
    }
    final addressRows = byAddress.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final conditionRows = byCondition.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final groups = <(String, int, int)>[
      (tr('أقل من 13', '< 13'), 0, 12),
      (tr('13 - 25', '13 - 25'), 13, 25),
      (tr('26 - 40', '26 - 40'), 26, 40),
      (tr('41 - 60', '41 - 60'), 41, 60),
      (tr('أكبر من 60', '> 60'), 61, 200),
    ];
    final ageCounts = <String, int>{for (final g in groups) g.$1: 0};
    for (final e in events) {
      final age = _ageOf(e.patient);
      if (age == null) continue;
      for (final g in groups) {
        if (age >= g.$2 && age <= g.$3) {
          ageCounts[g.$1] = ageCounts[g.$1]! + 1;
          break;
        }
      }
    }
    final maxAge = ageCounts.values.fold<int>(0, (a, b) => a > b ? a : b);
    final maxAddr = addressRows.isEmpty ? 0 : addressRows.first.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card([
          _title(tr('الفترة', 'Period')),
          periodChips(),
          const SizedBox(height: 14),
          _title(tr('فلاتر', 'Filters')),
          TextField(
            controller: _address,
            onChanged: (_) => setState(() {}),
            decoration: _dec(
              tr('العنوان', 'Address'),
              Icons.location_on_outlined,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _condition,
            onChanged: (_) => setState(() {}),
            decoration: _dec(
              tr('الحالة أو الشكوى', 'Condition or concern'),
              Icons.spa_outlined,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minAge,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: _dec(
                    tr('العمر من (سنة)', 'Age from (y)'),
                    Icons.cake_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _maxAge,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: _dec(
                    tr('إلى (سنة)', 'To (y)'),
                    Icons.cake_outlined,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final (value, label) in [
                ('', tr('الكل', 'All')),
                ('female', tr('إناث', 'Female')),
                ('male', tr('ذكور', 'Male')),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _sex == value,
                  selectedColor: _green.withValues(alpha: 0.16),
                  onSelected: (_) => setState(() => _sex = value),
                ),
            ],
          ),
        ]),
        _statGrid([
          _stat(
            tr('عدد الحالات', 'Total cases'),
            '${events.length}',
            Icons.groups_rounded,
          ),
          _stat(
            tr('عدد المرضى', 'Patients'),
            '${patients.length}',
            Icons.person_rounded,
            color: const Color(0xFF2E7D32),
          ),
          _stat(
            tr('إناث', 'Female'),
            '$women',
            Icons.female_rounded,
            color: const Color(0xFFEC5B9A),
          ),
          _stat(
            tr('ذكور', 'Male'),
            '$men',
            Icons.male_rounded,
            color: const Color(0xFF1E88E5),
          ),
          _stat(
            tr('كشف', 'Examinations'),
            '${ofType('exam')}',
            Icons.medical_services_outlined,
            color: _greenDark,
          ),
          _stat(
            tr('متابعة', 'Follow-ups'),
            '${ofType('follow_up')}',
            Icons.event_repeat_rounded,
            color: const Color(0xFFFF8F00),
          ),
          _stat(
            tr('أخرى', 'Other'),
            '${ofType('other')}',
            Icons.more_horiz_rounded,
            color: _muted,
          ),
        ]),
        const SizedBox(height: 12),
        _card([
          _title(tr('حسب العنوان', 'By address')),
          if (addressRows.isEmpty)
            Text(
              tr('لا توجد بيانات', 'No data'),
              style: const TextStyle(color: _muted),
            )
          else
            for (final row in addressRows.take(8))
              _barRow(row.key, row.value, maxAddr, _green),
        ]),
        _card([
          _title(tr('حسب العمر', 'By age')),
          for (final g in groups)
            _barRow(g.$1, ageCounts[g.$1]!, maxAge, const Color(0xFF2E7D32)),
        ]),
        _card([
          _title(tr('أكثر الحالات المسجلة', 'Most recorded conditions')),
          if (conditionRows.isEmpty)
            Text(
              tr('لا توجد بيانات', 'No data'),
              style: const TextStyle(color: _muted),
            )
          else
            for (final row in conditionRows.take(6))
              _barRow(
                row.key,
                row.value,
                conditionRows.first.value,
                const Color(0xFFFF8F00),
              ),
        ]),
      ],
    );
  }
}

class DermatologyRevenueView extends StatefulWidget {
  const DermatologyRevenueView({
    super.key,
    required this.patients,
    required this.isArabic,
  });

  final List<SpecialtyClinicPatient> patients;
  final bool isArabic;

  @override
  State<DermatologyRevenueView> createState() => _DermatologyRevenueViewState();
}

class _DermatologyRevenueViewState extends State<DermatologyRevenueView>
    with _PeriodState<DermatologyRevenueView> {
  final _controllers = {
    'exam': TextEditingController(),
    'follow_up': TextEditingController(),
    'other': TextEditingController(),
  };

  @override
  bool get isArabic => widget.isArabic;

  @override
  void initState() {
    super.initState();
    DermatologyFeeSettings.load().then((fees) {
      if (!mounted) return;
      setState(() {
        for (final entry in fees.entries) {
          _controllers[entry.key]!.text = entry.value == 0
              ? ''
              : _fmtMoney(entry.value);
        }
      });
    });
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _fee(String type) =>
      double.tryParse(_controllers[type]?.text.trim() ?? '') ?? 0;

  Widget _feeField(String key, String label, IconData icon) => TextField(
    controller: _controllers[key],
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
    onChanged: (v) {
      DermatologyFeeSettings.save(key, double.tryParse(v.trim()) ?? 0);
      setState(() {});
    },
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 19, color: _green),
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final events = _eventsOf(
      widget.patients,
    ).where((e) => inRange(e.date)).toList();
    final counts = <String, int>{'exam': 0, 'follow_up': 0, 'other': 0};
    final perDay = <DateTime, double>{};
    var total = 0.0;
    for (final e in events) {
      if (!counts.containsKey(e.type)) continue;
      counts[e.type] = counts[e.type]! + 1;
      final fee = _fee(e.type);
      total += fee;
      final day = _day(e.date);
      perDay[day] = (perDay[day] ?? 0) + fee;
    }
    final days = perDay.keys.toList()..sort((a, b) => b.compareTo(a));
    final procedureRevenue = <String, double>{};
    for (final patient in widget.patients) {
      for (final procedure in patient.dermatology.procedures) {
        if (procedure.revenue <= 0) continue;
        procedureRevenue.update(
          procedure.name,
          (value) => value + procedure.revenue,
          ifAbsent: () => procedure.revenue,
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card([
          _title(tr('أسعار الخدمات', 'Service fees')),
          Row(
            children: [
              Expanded(
                child: _feeField(
                  'exam',
                  tr('سعر الكشف', 'Examination fee'),
                  Icons.medical_services_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _feeField(
                  'follow_up',
                  tr('سعر المتابعة', 'Follow-up fee'),
                  Icons.event_repeat_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _feeField('other', tr('سعر أخرى', 'Other fee'), Icons.more_horiz),
          const SizedBox(height: 14),
          _title(tr('الفترة', 'Period')),
          periodChips(),
        ]),
        _statGrid([
          _stat(
            tr('إجمالي الإيرادات', 'Total revenue'),
            _fmtMoney(total),
            Icons.payments_rounded,
            color: const Color(0xFF2E7D32),
          ),
          _stat(
            tr('عدد الزيارات', 'Visits'),
            '${events.length}',
            Icons.groups_rounded,
          ),
          _stat(
            tr('كشف', 'Examinations'),
            '${counts['exam']} × ${_fmtMoney(_fee('exam'))}',
            Icons.medical_services_outlined,
            color: _greenDark,
          ),
          _stat(
            tr('متابعة', 'Follow-ups'),
            '${counts['follow_up']} × ${_fmtMoney(_fee('follow_up'))}',
            Icons.event_repeat_rounded,
            color: const Color(0xFFFF8F00),
          ),
        ]),
        const SizedBox(height: 12),
        _card([
          _title(tr('الإيرادات اليومية', 'Daily revenue')),
          if (days.isEmpty)
            Text(
              tr('لا توجد بيانات', 'No data'),
              style: const TextStyle(color: _muted),
            )
          else
            for (final d in days)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(child: Text(_fmtDate(d))),
                    Text(
                      _fmtMoney(perDay[d]!),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
        ]),
        _card([
          _title(tr('إيراد الإجراءات (جلسات منفذة)', 'Procedure revenue')),
          if (procedureRevenue.isEmpty)
            Text(
              tr('لا توجد إجراءات مسجلة.', 'No procedures recorded.'),
              style: const TextStyle(color: _muted),
            )
          else
            for (final entry in procedureRevenue.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(child: Text(entry.key)),
                    Text(
                      '${_fmtMoney(entry.value)} ${tr('ج.م', 'EGP')}',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
        ]),
      ],
    );
  }
}

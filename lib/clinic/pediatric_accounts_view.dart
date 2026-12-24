import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:hospmaster/clinic/obgyn_patient_form_page.dart';
import 'package:hospmaster/clinic/pediatric_patient_form_page.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';

part 'obgyn_accounts_view.dart';
part 'vascular_accounts_view.dart';

const _sky = Color(0xFF1E88E5);
const _skyDark = Color(0xFF0F5FA8);
const _ink = Color(0xFF172B4D);
const _muted = Color(0xFF718096);
const _line = Color(0xFFE2E8F0);

enum _Period { today, week, month, custom }

class _VisitEvent {
  const _VisitEvent(this.patient, this.date, this.type);

  final PediatricPatient patient;
  final DateTime date;
  final String type;
}

List<_VisitEvent> _eventsOf(List<PediatricPatient> patients) {
  final events = <_VisitEvent>[];
  for (final patient in patients) {
    if (patient.visits.isNotEmpty) {
      for (final visit in patient.visits) {
        events.add(
          _VisitEvent(
            patient,
            visit.date,
            visit.visitType.isNotEmpty ? visit.visitType : patient.visitType,
          ),
        );
      }
    } else if (patient.createdAt != null) {
      events.add(
        _VisitEvent(patient, patient.createdAt!.toLocal(), patient.visitType),
      );
    }
  }
  return events;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

String _fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String _fmtMoney(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

class PediatricFeeSettings {
  static const _boxName = 'pediatric_fees';

  static Future<Map<String, double>> load() async {
    final box = await Hive.openBox<dynamic>(_boxName);
    return {
      for (final key in const ['exam', 'follow_up', 'other'])
        key: (box.get(key) as num?)?.toDouble() ?? 0,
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
            selectedColor: const Color(0xFFEAF5FC),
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

Widget _stat(String label, String value, IconData icon, {Color color = _sky}) {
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
      color: _skyDark,
      fontWeight: FontWeight.w900,
      fontSize: 14,
    ),
  ),
);

class PediatricAccountsView extends StatefulWidget {
  const PediatricAccountsView({
    super.key,
    required this.patients,
    required this.isArabic,
  });

  final List<PediatricPatient> patients;
  final bool isArabic;

  @override
  State<PediatricAccountsView> createState() => _PediatricAccountsViewState();
}

class _PediatricAccountsViewState extends State<PediatricAccountsView>
    with _PeriodState<PediatricAccountsView> {
  final _address = TextEditingController();
  final _minAge = TextEditingController();
  final _maxAge = TextEditingController();
  bool? _isBoy;

  @override
  bool get isArabic => widget.isArabic;

  @override
  void dispose() {
    _address.dispose();
    _minAge.dispose();
    _maxAge.dispose();
    super.dispose();
  }

  bool _matches(PediatricPatient p) {
    if (_isBoy != null && p.isBoy != _isBoy) return false;
    final address = _address.text.trim().toLowerCase();
    if (address.isNotEmpty && !p.address.toLowerCase().contains(address)) {
      return false;
    }
    final minAge = int.tryParse(_minAge.text.trim());
    final maxAge = int.tryParse(_maxAge.text.trim());
    if (minAge != null || maxAge != null) {
      final age = p.age();
      if (age == null) return false;
      if (minAge != null && age.$1 < minAge) return false;
      if (maxAge != null && age.$1 > maxAge) return false;
    }
    return true;
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, size: 19, color: _sky),
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  @override
  Widget build(BuildContext context) {
    final events = _eventsOf(
      widget.patients.where(_matches).toList(),
    ).where((e) => inRange(e.date)).toList();
    final patientIds = {for (final e in events) e.patient};
    final boys = patientIds.where((p) => p.isBoy).length;
    int ofType(String t) => events.where((e) => e.type == t).length;

    final byAddress = <String, int>{};
    for (final e in events) {
      final a = e.patient.address.trim();
      final key = a.isEmpty ? tr('غير محدد', 'Unspecified') : a;
      byAddress[key] = (byAddress[key] ?? 0) + 1;
    }
    final addressRows = byAddress.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final groups = <(String, int, int)>[
      (tr('أقل من سنة', '< 1 year'), 0, 0),
      (tr('1 - 3 سنوات', '1 - 3 years'), 1, 3),
      (tr('4 - 6 سنوات', '4 - 6 years'), 4, 6),
      (tr('7 - 12 سنة', '7 - 12 years'), 7, 12),
      (tr('أكبر من 12', '> 12 years'), 13, 200),
    ];
    final ageCounts = <String, int>{for (final g in groups) g.$1: 0};
    for (final e in events) {
      final age = e.patient.age();
      if (age == null) continue;
      for (final g in groups) {
        if (age.$1 >= g.$2 && age.$1 <= g.$3) {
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
                (null, tr('الكل', 'All')),
                (true, tr('ولد', 'Boy')),
                (false, tr('بنت', 'Girl')),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _isBoy == value,
                  selectedColor: const Color(0xFFEAF5FC),
                  onSelected: (_) => setState(() => _isBoy = value),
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
            tr('عدد الأطفال', 'Children'),
            '${patientIds.length}',
            Icons.child_care_rounded,
            color: const Color(0xFF2E7D32),
          ),
          _stat(tr('أولاد', 'Boys'), '$boys', Icons.boy_rounded),
          _stat(
            tr('بنات', 'Girls'),
            '${patientIds.length - boys}',
            Icons.girl_rounded,
            color: const Color(0xFFEC5B9A),
          ),
          _stat(
            tr('كشف', 'Examinations'),
            '${ofType('exam')}',
            Icons.medical_services_outlined,
            color: _skyDark,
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
          _stat(
            tr('غير محدد النوع', 'Type not set'),
            '${events.where((e) => e.type.isEmpty).length}',
            Icons.help_outline_rounded,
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
              _barRow(row.key, row.value, maxAddr, _sky),
        ]),
        _card([
          _title(tr('حسب العمر', 'By age')),
          for (final g in groups)
            _barRow(g.$1, ageCounts[g.$1]!, maxAge, const Color(0xFF2E7D32)),
        ]),
      ],
    );
  }
}

class PediatricRevenueView extends StatefulWidget {
  const PediatricRevenueView({
    super.key,
    required this.patients,
    required this.isArabic,
  });

  final List<PediatricPatient> patients;
  final bool isArabic;

  @override
  State<PediatricRevenueView> createState() => _PediatricRevenueViewState();
}

class _PediatricRevenueViewState extends State<PediatricRevenueView>
    with _PeriodState<PediatricRevenueView> {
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
    PediatricFeeSettings.load().then((fees) {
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
      PediatricFeeSettings.save(key, double.tryParse(v.trim()) ?? 0);
      setState(() {});
    },
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 19, color: _sky),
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
    final unset = events.where((e) => !counts.containsKey(e.type)).length;
    final days = perDay.keys.toList()..sort((a, b) => b.compareTo(a));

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
            color: _skyDark,
          ),
          _stat(
            tr('متابعة', 'Follow-ups'),
            '${counts['follow_up']} × ${_fmtMoney(_fee('follow_up'))}',
            Icons.event_repeat_rounded,
            color: const Color(0xFFFF8F00),
          ),
        ]),
        if (unset > 0)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              tr(
                '$unset زيارة بدون نوع (كشف/متابعة) لم تُحتسب في الإيرادات.',
                '$unset visits have no type (exam/follow-up) and are not counted.',
              ),
              style: const TextStyle(color: Color(0xFFB45309), fontSize: 12),
            ),
          ),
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
      ],
    );
  }
}

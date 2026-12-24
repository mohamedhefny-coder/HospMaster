part of 'pediatric_accounts_view.dart';

const _vascular = Color(0xFF397A98);
const _vascularDark = Color(0xFF1E4C66);

const _vascularTypes = <(String, String, String, IconData)>[
  ('exam', 'كشف', 'Examinations', Icons.medical_services_outlined),
  ('follow_up', 'متابعة', 'Follow-ups', Icons.event_repeat_rounded),
  ('other', 'أخرى', 'Other', Icons.more_horiz_rounded),
];

typedef _VascularEvent = (
  SpecialtyClinicPatient patient,
  SpecialtyVisitRecord visit,
);

Iterable<_VascularEvent> _vascularEvents(
  Iterable<SpecialtyClinicPatient> patients,
) => [
  for (final patient in patients)
    for (final visit in patient.visitHistory) (patient, visit),
];

class VascularFeeSettings {
  static const _boxName = 'vascular_fees';

  static Future<Map<String, double>> load() async {
    final box = await Hive.openBox<dynamic>(_boxName);
    return {
      for (final type in _vascularTypes)
        type.$1: (box.get(type.$1) as num?)?.toDouble() ?? 0,
    };
  }

  static Future<void> save(String key, double value) async {
    final box = await Hive.openBox<dynamic>(_boxName);
    await box.put(key, value);
  }
}

class VascularAccountsView extends StatefulWidget {
  const VascularAccountsView({
    super.key,
    required this.patients,
    required this.isArabic,
  });

  final List<SpecialtyClinicPatient> patients;
  final bool isArabic;

  @override
  State<VascularAccountsView> createState() => _VascularAccountsViewState();
}

class _VascularAccountsViewState extends State<VascularAccountsView>
    with _PeriodState<VascularAccountsView> {
  final _address = TextEditingController();
  final _minAge = TextEditingController();
  final _maxAge = TextEditingController();

  @override
  bool get isArabic => widget.isArabic;

  @override
  void dispose() {
    _address.dispose();
    _minAge.dispose();
    _maxAge.dispose();
    super.dispose();
  }

  bool _matches(SpecialtyClinicPatient p) {
    final address = _address.text.trim().toLowerCase();
    if (address.isNotEmpty && !p.address.toLowerCase().contains(address)) {
      return false;
    }
    final minAge = int.tryParse(_minAge.text.trim());
    final maxAge = int.tryParse(_maxAge.text.trim());
    if (minAge != null || maxAge != null) {
      final age = int.tryParse(p.ageYears);
      if (age == null) return false;
      if (minAge != null && age < minAge) return false;
      if (maxAge != null && age > maxAge) return false;
    }
    return true;
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, size: 19, color: _vascular),
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  Widget _ageField(TextEditingController controller, String label) => Expanded(
    child: TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (_) => setState(() {}),
      decoration: _dec(label, Icons.cake_outlined),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final events = _vascularEvents(
      widget.patients.where(_matches),
    ).where((e) => inRange(e.$2.date)).toList();
    final patients = {for (final e in events) e.$1};

    final byAddress = <String, int>{};
    final byCondition = <String, int>{};
    for (final p in patients) {
      final a = p.address.trim();
      final key = a.isEmpty ? tr('غير محدد', 'Unspecified') : a;
      byAddress[key] = (byAddress[key] ?? 0) + 1;
      for (final condition in p.conditions) {
        final label = SpecialtyClinicPatientFormPage.conditionLabel(
          p.type,
          condition,
          isArabic: isArabic,
        );
        byCondition[label] = (byCondition[label] ?? 0) + 1;
      }
    }

    final groups = <(String, int, int)>[
      (tr('أقل من 30', '< 30'), 0, 29),
      (tr('30 - 44', '30 - 44'), 30, 44),
      (tr('45 - 59', '45 - 59'), 45, 59),
      (tr('60 فأكثر', '60+'), 60, 200),
    ];
    final ageCounts = <String, int>{
      for (final g in groups)
        g.$1: patients.where((p) {
          final age = int.tryParse(p.ageYears);
          return age != null && age >= g.$2 && age <= g.$3;
        }).length,
    };

    Widget bars(String title, Map<String, int> counts) {
      final rows = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final max = rows.isEmpty ? 0 : rows.first.value;
      return _card([
        _title(title),
        if (rows.isEmpty)
          Text(
            tr('لا توجد بيانات', 'No data'),
            style: const TextStyle(color: _muted),
          )
        else
          for (final row in rows.take(8))
            _barRow(row.key, row.value, max, _vascular),
      ]);
    }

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
              _ageField(_minAge, tr('العمر من', 'Age from')),
              const SizedBox(width: 10),
              _ageField(_maxAge, tr('إلى', 'To')),
            ],
          ),
        ]),
        _statGrid([
          _stat(
            tr('عدد الزيارات', 'Visits'),
            '${events.length}',
            Icons.event_note_rounded,
            color: _vascular,
          ),
          _stat(
            tr('عدد المرضى', 'Patients'),
            '${patients.length}',
            Icons.groups_rounded,
            color: _vascularDark,
          ),
          for (final type in _vascularTypes)
            _stat(
              tr(type.$2, type.$3),
              '${events.where((e) => e.$2.visitType == type.$1).length}',
              type.$4,
              color: _vascular,
            ),
        ]),
        const SizedBox(height: 12),
        bars(tr('حسب الحالة', 'By condition'), byCondition),
        bars(tr('حسب العنوان', 'By address'), byAddress),
        _card([
          _title(tr('حسب العمر', 'By age')),
          for (final g in groups)
            _barRow(g.$1, ageCounts[g.$1]!, patients.length, _vascularDark),
        ]),
      ],
    );
  }
}

class VascularRevenueView extends StatefulWidget {
  const VascularRevenueView({
    super.key,
    required this.patients,
    required this.isArabic,
  });

  final List<SpecialtyClinicPatient> patients;
  final bool isArabic;

  @override
  State<VascularRevenueView> createState() => _VascularRevenueViewState();
}

class _VascularRevenueViewState extends State<VascularRevenueView>
    with _PeriodState<VascularRevenueView> {
  final _controllers = {
    for (final type in _vascularTypes) type.$1: TextEditingController(),
  };

  @override
  bool get isArabic => widget.isArabic;

  @override
  void initState() {
    super.initState();
    VascularFeeSettings.load().then((fees) {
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

  @override
  Widget build(BuildContext context) {
    final events = _vascularEvents(
      widget.patients,
    ).where((e) => inRange(e.$2.date)).toList();
    final counts = {for (final type in _vascularTypes) type.$1: 0};
    final perDay = <DateTime, double>{};
    var total = 0.0;
    for (final (_, visit) in events) {
      if (!counts.containsKey(visit.visitType)) continue;
      counts[visit.visitType] = counts[visit.visitType]! + 1;
      final fee = _fee(visit.visitType);
      total += fee;
      final day = _day(visit.date);
      perDay[day] = (perDay[day] ?? 0) + fee;
    }
    final unset = events
        .where((e) => !counts.containsKey(e.$2.visitType))
        .length;
    final days = perDay.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card([
          _title(tr('أسعار الخدمات', 'Service fees')),
          for (final type in _vascularTypes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                key: Key('vascular-fee-${type.$1}'),
                controller: _controllers[type.$1],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                onChanged: (v) {
                  VascularFeeSettings.save(
                    type.$1,
                    double.tryParse(v.trim()) ?? 0,
                  );
                  setState(() {});
                },
                decoration: InputDecoration(
                  labelText: tr(type.$2, type.$3),
                  prefixIcon: Icon(type.$4, size: 19, color: _vascular),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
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
            Icons.event_note_rounded,
            color: _vascular,
          ),
          for (final type in _vascularTypes)
            _stat(
              tr(type.$2, type.$3),
              '${counts[type.$1]} × ${_fmtMoney(_fee(type.$1))}',
              type.$4,
              color: _vascularDark,
            ),
        ]),
        if (unset > 0)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              tr(
                '$unset زيارة بدون نوع لم تُحتسب في الإيرادات.',
                '$unset visits have no type and are not counted.',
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

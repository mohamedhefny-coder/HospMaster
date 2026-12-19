part of 'pediatric_accounts_view.dart';

const _obgynTypes = <(String, String, String)>[
  ('Antenatal', 'متابعة حمل', 'Antenatal'),
  ('Gynecology', 'نساء', 'Gynecology'),
  ('Postnatal', 'ما بعد الولادة', 'Postnatal'),
  ('Fertility', 'خصوبة', 'Fertility'),
];

const _rose = Color(0xFFD6457F);

int? _ageYears(String age) {
  final match = RegExp(r'\d+').firstMatch(age);
  return match == null ? null : int.tryParse(match.group(0)!);
}

class ObgynFeeSettings {
  static const _boxName = 'obgyn_fees';

  static Future<Map<String, double>> load() async {
    final box = await Hive.openBox<dynamic>(_boxName);
    return {
      for (final type in _obgynTypes)
        type.$1: (box.get(type.$1) as num?)?.toDouble() ?? 0,
    };
  }

  static Future<void> save(String key, double value) async {
    final box = await Hive.openBox<dynamic>(_boxName);
    await box.put(key, value);
  }
}

class ObgynAccountsView extends StatefulWidget {
  const ObgynAccountsView({
    super.key,
    required this.patients,
    required this.isArabic,
  });

  final List<ClinicPatient> patients;
  final bool isArabic;

  @override
  State<ObgynAccountsView> createState() => _ObgynAccountsViewState();
}

class _ObgynAccountsViewState extends State<ObgynAccountsView>
    with _PeriodState<ObgynAccountsView> {
  final _address = TextEditingController();
  final _minAge = TextEditingController();
  final _maxAge = TextEditingController();
  String _type = '';

  @override
  bool get isArabic => widget.isArabic;

  @override
  void dispose() {
    _address.dispose();
    _minAge.dispose();
    _maxAge.dispose();
    super.dispose();
  }

  bool _matches(ClinicPatient p) {
    if (_type.isNotEmpty && p.visitType != _type) return false;
    final address = _address.text.trim().toLowerCase();
    if (address.isNotEmpty && !p.address.toLowerCase().contains(address)) {
      return false;
    }
    final minAge = int.tryParse(_minAge.text.trim());
    final maxAge = int.tryParse(_maxAge.text.trim());
    if (minAge != null || maxAge != null) {
      final age = _ageYears(p.age);
      if (age == null) return false;
      if (minAge != null && age < minAge) return false;
      if (maxAge != null && age > maxAge) return false;
    }
    return true;
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, size: 19, color: _rose),
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  @override
  Widget build(BuildContext context) {
    final cases = widget.patients
        .where((p) => _matches(p) && inRange(p.createdAt))
        .toList();
    final pregnant = cases.where((p) => p.pregnant).length;

    final byAddress = <String, int>{};
    for (final p in cases) {
      final a = p.address.trim();
      final key = a.isEmpty ? tr('غير محدد', 'Unspecified') : a;
      byAddress[key] = (byAddress[key] ?? 0) + 1;
    }
    final addressRows = byAddress.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final groups = <(String, int, int)>[
      (tr('أقل من 20', '< 20'), 0, 19),
      (tr('20 - 29', '20 - 29'), 20, 29),
      (tr('30 - 39', '30 - 39'), 30, 39),
      (tr('40 فأكثر', '40+'), 40, 200),
    ];
    final ageCounts = <String, int>{for (final g in groups) g.$1: 0};
    for (final p in cases) {
      final age = _ageYears(p.age);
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
    int ofType(String t) => cases.where((p) => p.visitType == t).length;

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
                    tr('العمر من', 'Age from'),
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
                  decoration: _dec(tr('إلى', 'To'), Icons.cake_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: Text(tr('الكل', 'All')),
                selected: _type.isEmpty,
                selectedColor: _rose.withValues(alpha: 0.16),
                onSelected: (_) => setState(() => _type = ''),
              ),
              for (final type in _obgynTypes)
                ChoiceChip(
                  label: Text(tr(type.$2, type.$3)),
                  selected: _type == type.$1,
                  selectedColor: _rose.withValues(alpha: 0.16),
                  onSelected: (_) => setState(() => _type = type.$1),
                ),
            ],
          ),
        ]),
        _statGrid([
          _stat(
            tr('عدد الحالات', 'Total cases'),
            '${cases.length}',
            Icons.groups_rounded,
            color: _rose,
          ),
          _stat(
            tr('حالات حامل', 'Pregnant'),
            '$pregnant',
            Icons.pregnant_woman_rounded,
            color: const Color(0xFF2E7D32),
          ),
          for (final type in _obgynTypes)
            _stat(
              tr(type.$2, type.$3),
              '${ofType(type.$1)}',
              Icons.favorite_outline_rounded,
              color: const Color(0xFF9B2C62),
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
              _barRow(row.key, row.value, maxAddr, _rose),
        ]),
        _card([
          _title(tr('حسب العمر', 'By age')),
          for (final g in groups)
            _barRow(g.$1, ageCounts[g.$1]!, maxAge, const Color(0xFF9B2C62)),
        ]),
      ],
    );
  }
}

class ObgynRevenueView extends StatefulWidget {
  const ObgynRevenueView({
    super.key,
    required this.patients,
    required this.isArabic,
  });

  final List<ClinicPatient> patients;
  final bool isArabic;

  @override
  State<ObgynRevenueView> createState() => _ObgynRevenueViewState();
}

class _ObgynRevenueViewState extends State<ObgynRevenueView>
    with _PeriodState<ObgynRevenueView> {
  final _controllers = {
    for (final type in _obgynTypes) type.$1: TextEditingController(),
  };

  @override
  bool get isArabic => widget.isArabic;

  @override
  void initState() {
    super.initState();
    ObgynFeeSettings.load().then((fees) {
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
    final cases = widget.patients.where((p) => inRange(p.createdAt)).toList();
    final counts = {for (final type in _obgynTypes) type.$1: 0};
    final perDay = <DateTime, double>{};
    var total = 0.0;
    for (final p in cases) {
      if (!counts.containsKey(p.visitType)) continue;
      counts[p.visitType] = counts[p.visitType]! + 1;
      final fee = _fee(p.visitType);
      total += fee;
      final day = _day(p.createdAt);
      perDay[day] = (perDay[day] ?? 0) + fee;
    }
    final unset = cases.where((p) => !counts.containsKey(p.visitType)).length;
    final days = perDay.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card([
          _title(tr('أسعار الخدمات', 'Service fees')),
          LayoutBuilder(
            builder: (context, c) {
              final w = (c.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final type in _obgynTypes)
                    SizedBox(
                      width: w,
                      child: TextField(
                        controller: _controllers[type.$1],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        onChanged: (v) {
                          ObgynFeeSettings.save(
                            type.$1,
                            double.tryParse(v.trim()) ?? 0,
                          );
                          setState(() {});
                        },
                        decoration: InputDecoration(
                          labelText: tr(type.$2, type.$3),
                          prefixIcon: const Icon(
                            Icons.payments_outlined,
                            size: 19,
                            color: _rose,
                          ),
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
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
            tr('عدد الحالات', 'Cases'),
            '${cases.length}',
            Icons.groups_rounded,
            color: _rose,
          ),
          for (final type in _obgynTypes)
            _stat(
              tr(type.$2, type.$3),
              '${counts[type.$1]} × ${_fmtMoney(_fee(type.$1))}',
              Icons.favorite_outline_rounded,
              color: const Color(0xFF9B2C62),
            ),
        ]),
        if (unset > 0)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              tr(
                '$unset حالة بدون سبب زيارة لم تُحتسب في الإيرادات.',
                '$unset cases have no visit reason and are not counted.',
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

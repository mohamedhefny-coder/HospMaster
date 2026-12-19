import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';

const _dermGreen = Color(0xFF588C78);
const _dermDark = Color(0xFF315D50);
const _dermInk = Color(0xFF26384A);
const _dermMuted = Color(0xFF718096);

enum _DermPeriod { today, week, month, custom }

DateTime _dermDay(DateTime date) => DateTime(date.year, date.month, date.day);

String _dermDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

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

class _DermatologyAccountsViewState extends State<DermatologyAccountsView> {
  final _address = TextEditingController();
  final _minAge = TextEditingController();
  final _maxAge = TextEditingController();
  final _condition = TextEditingController();
  _DermPeriod _period = _DermPeriod.month;
  DateTimeRange? _customRange;
  String _sex = '';

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void dispose() {
    _address.dispose();
    _minAge.dispose();
    _maxAge.dispose();
    _condition.dispose();
    super.dispose();
  }

  (DateTime, DateTime) get _range {
    final today = _dermDay(DateTime.now());
    return switch (_period) {
      _DermPeriod.today => (today, today),
      _DermPeriod.week => (today.subtract(const Duration(days: 6)), today),
      _DermPeriod.month => (DateTime(today.year, today.month), today),
      _DermPeriod.custom =>
        _customRange == null
            ? (today, today)
            : (_dermDay(_customRange!.start), _dermDay(_customRange!.end)),
    };
  }

  Future<void> _selectPeriod(_DermPeriod period) async {
    if (period == _DermPeriod.custom) {
      final now = DateTime.now();
      final result = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime(now.year + 1),
        initialDateRange: _customRange,
      );
      if (result != null) {
        setState(() {
          _customRange = result;
          _period = period;
        });
      }
      return;
    }
    setState(() => _period = period);
  }

  int? _ageOf(SpecialtyClinicPatient patient) {
    final years = int.tryParse(patient.ageYears.trim());
    if (years != null) return years;
    final match = RegExp(r'\d+').firstMatch(patient.age);
    return match == null ? null : int.tryParse(match.group(0)!);
  }

  List<SpecialtyClinicPatient> get _filteredPatients {
    final (from, to) = _range;
    final address = _address.text.trim().toLowerCase();
    final condition = _condition.text.trim().toLowerCase();
    final minAge = int.tryParse(_minAge.text.trim());
    final maxAge = int.tryParse(_maxAge.text.trim());
    return widget.patients.where((patient) {
      if (patient.createdAt == null) return false;
      final created = _dermDay(patient.createdAt!.toLocal());
      if (created.isBefore(from) || created.isAfter(to)) return false;
      if (_sex.isNotEmpty && patient.sex != _sex) return false;
      if (address.isNotEmpty &&
          !patient.address.toLowerCase().contains(address)) {
        return false;
      }
      if (condition.isNotEmpty &&
          ![
            patient.complaint,
            ...patient.conditions,
          ].join(' ').toLowerCase().contains(condition)) {
        return false;
      }
      if (minAge != null || maxAge != null) {
        final age = _ageOf(patient);
        if (age == null ||
            (minAge != null && age < minAge) ||
            (maxAge != null && age > maxAge)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
  }) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    onChanged: (_) => setState(() {}),
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 19, color: _dermGreen),
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPatients;
    final women = filtered.where((p) => p.sex == 'female').length;
    final men = filtered.where((p) => p.sex == 'male').length;
    final conditionCounts = <String, int>{};
    for (final patient in filtered) {
      for (final condition in patient.conditions) {
        conditionCounts[condition] = (conditionCounts[condition] ?? 0) + 1;
      }
    }
    final topConditions = conditionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final periodLabels = {
      _DermPeriod.today: tr('اليوم', 'Today'),
      _DermPeriod.week: tr('آخر 7 أيام', 'Last 7 days'),
      _DermPeriod.month: tr('هذا الشهر', 'This month'),
      _DermPeriod.custom: _period == _DermPeriod.custom && _customRange != null
          ? '${_dermDate(_customRange!.start)} - ${_dermDate(_customRange!.end)}'
          : tr('مدة محددة', 'Custom range'),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DermCard(
          title: tr('الفترة الزمنية', 'Time period'),
          children: [
            Wrap(
              spacing: 7,
              children: [
                for (final period in _DermPeriod.values)
                  ChoiceChip(
                    label: Text(periodLabels[period]!),
                    selected: _period == period,
                    selectedColor: _dermGreen.withValues(alpha: 0.16),
                    onSelected: (_) => _selectPeriod(period),
                  ),
              ],
            ),
          ],
        ),
        _DermCard(
          title: tr('تصفية الحالات', 'Filter cases'),
          children: [
            _field(_address, tr('العنوان', 'Address'), Icons.location_on),
            const SizedBox(height: 8),
            _field(
              _condition,
              tr('الحالة أو الشكوى', 'Condition or concern'),
              Icons.spa_outlined,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _field(
                    _minAge,
                    tr('العمر من', 'Age from'),
                    Icons.cake_outlined,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _field(
                    _maxAge,
                    tr('إلى', 'To'),
                    Icons.cake_outlined,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
                    onSelected: (_) => setState(() => _sex = value),
                    selectedColor: _dermGreen.withValues(alpha: 0.16),
                  ),
              ],
            ),
          ],
        ),
        _DermCard(
          title: tr('ملخص الحالات', 'Case summary'),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _DermStat(
                  label: tr('عدد الملفات', 'Patient files'),
                  value: '${filtered.length}',
                  icon: Icons.groups_rounded,
                ),
                _DermStat(
                  label: tr('إناث', 'Female'),
                  value: '$women',
                  icon: Icons.female_rounded,
                ),
                _DermStat(
                  label: tr('ذكور', 'Male'),
                  value: '$men',
                  icon: Icons.male_rounded,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              tr('أكثر الحالات المسجلة', 'Most recorded conditions'),
              style: const TextStyle(
                color: _dermDark,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            if (topConditions.isEmpty)
              Text(
                tr('لا توجد بيانات في هذه الفترة.', 'No data for this period.'),
                style: const TextStyle(color: _dermMuted),
              )
            else
              for (final entry in topConditions.take(6))
                _DermBar(
                  label: entry.key,
                  value: entry.value,
                  max: topConditions.first.value,
                ),
          ],
        ),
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

class _DermatologyRevenueViewState extends State<DermatologyRevenueView> {
  static const _boxName = 'dermatology_fees';
  final _consultationFee = TextEditingController();
  double _fee = 0;
  _DermPeriod _period = _DermPeriod.month;
  DateTimeRange? _customRange;
  bool _loaded = false;
  String? _feeError;
  bool _savingFee = false;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _loadFee();
  }

  Future<void> _loadFee() async {
    final box = await Hive.openBox<dynamic>(_boxName);
    if (!mounted) return;
    setState(() {
      _fee = (box.get('consultation') as num?)?.toDouble() ?? 0;
      _consultationFee.text = _fee == _fee.roundToDouble()
          ? _fee.toStringAsFixed(0)
          : _fee.toStringAsFixed(2);
      _loaded = true;
    });
  }

  Future<void> _saveFee() async {
    final fee = double.tryParse(_consultationFee.text.trim());
    if (fee == null || !fee.isFinite || fee < 0) {
      setState(
        () => _feeError = tr('أدخل قيمة صحيحة.', 'Enter a valid amount.'),
      );
      return;
    }
    setState(() {
      _savingFee = true;
      _feeError = null;
    });
    try {
      final box = await Hive.openBox<dynamic>(_boxName);
      await box.put('consultation', fee);
      if (mounted) setState(() => _fee = fee);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('تعذر حفظ سعر الكشف: ', 'Could not save consultation fee: ') +
                error.toString(),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _savingFee = false);
    }
  }

  (DateTime, DateTime) get _range {
    final today = _dermDay(DateTime.now());
    return switch (_period) {
      _DermPeriod.today => (today, today),
      _DermPeriod.week => (today.subtract(const Duration(days: 6)), today),
      _DermPeriod.month => (DateTime(today.year, today.month), today),
      _DermPeriod.custom =>
        _customRange == null
            ? (today, today)
            : (_dermDay(_customRange!.start), _dermDay(_customRange!.end)),
    };
  }

  Future<void> _selectPeriod(_DermPeriod period) async {
    if (period == _DermPeriod.custom) {
      final now = DateTime.now();
      final result = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime(now.year + 1),
        initialDateRange: _customRange,
      );
      if (result != null) {
        setState(() {
          _customRange = result;
          _period = period;
        });
      }
      return;
    }
    setState(() => _period = period);
  }

  @override
  void dispose() {
    _consultationFee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (from, to) = _range;
    final encounters = widget.patients.where((patient) {
      final createdAt = patient.createdAt;
      if (createdAt == null) return false;
      final day = _dermDay(createdAt.toLocal());
      return !day.isBefore(from) && !day.isAfter(to);
    }).length;
    final total = encounters * _fee;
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
    final labels = {
      _DermPeriod.today: tr('اليوم', 'Today'),
      _DermPeriod.week: tr('آخر 7 أيام', 'Last 7 days'),
      _DermPeriod.month: tr('هذا الشهر', 'This month'),
      _DermPeriod.custom: _customRange == null || _period != _DermPeriod.custom
          ? tr('مدة محددة', 'Custom range')
          : '${_dermDate(_customRange!.start)} - ${_dermDate(_customRange!.end)}',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DermCard(
          title: tr('الفترة الزمنية', 'Time period'),
          children: [
            Wrap(
              spacing: 7,
              children: [
                for (final period in _DermPeriod.values)
                  ChoiceChip(
                    label: Text(labels[period]!),
                    selected: _period == period,
                    selectedColor: _dermGreen.withValues(alpha: 0.16),
                    onSelected: (_) => _selectPeriod(period),
                  ),
              ],
            ),
          ],
        ),
        _DermCard(
          title: tr('سعر الكشف الجلدي', 'Dermatology consultation fee'),
          children: [
            TextField(
              controller: _consultationFee,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onSubmitted: (_) => _saveFee(),
              onChanged: (_) {
                if (_feeError != null) setState(() => _feeError = null);
              },
              decoration: InputDecoration(
                labelText: tr('قيمة الكشف', 'Consultation amount'),
                suffixText: tr('ج.م', 'EGP'),
                errorText: _feeError,
                prefixIcon: const Icon(
                  Icons.payments_outlined,
                  color: _dermGreen,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.icon(
                onPressed: _savingFee ? null : _saveFee,
                icon: _savingFee
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(tr('حفظ السعر', 'Save fee')),
                style: FilledButton.styleFrom(backgroundColor: _dermGreen),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'يُحسب التقدير من ملفات المرضى المنشأة خلال الفترة. لا تُحتسب المتابعات تلقائيًا لعدم وجود سجل زيارات مستقل في النموذج الحالي.',
                'Estimate is based on patient files created in this period. Follow-ups are not counted automatically because the current form has no separate visit ledger.',
              ),
              style: const TextStyle(color: _dermMuted, fontSize: 12),
            ),
          ],
        ),
        _DermCard(
          title: tr('ملخص الإيرادات التقديري', 'Estimated revenue summary'),
          children: [
            _DermStat(
              label: tr('ملفات جديدة', 'New patient files'),
              value: '$encounters',
              icon: Icons.person_add_alt_1_rounded,
            ),
            const SizedBox(height: 8),
            _DermStat(
              label: tr('الإجمالي التقديري', 'Estimated total'),
              value: _loaded
                  ? '${total.toStringAsFixed(total == total.roundToDouble() ? 0 : 2)} ${tr('ج.م', 'EGP')}'
                  : '—',
              icon: Icons.account_balance_wallet_outlined,
            ),
          ],
        ),
        _DermCard(
          title: tr('إيراد الإجراءات (جلسات منفذة)', 'Procedure revenue'),
          children: [
            if (procedureRevenue.isEmpty)
              Text(
                tr('لا توجد إجراءات مسجلة.', 'No procedures recorded.'),
                style: const TextStyle(color: _dermMuted),
              )
            else
              for (final entry in procedureRevenue.entries)
                _DermStat(
                  label: entry.key,
                  value:
                      '${entry.value.toStringAsFixed(0)} ${tr('ج.م', 'EGP')}',
                  icon: Icons.healing_outlined,
                ),
          ],
        ),
      ],
    );
  }
}

class _DermCard extends StatelessWidget {
  const _DermCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            title,
            style: const TextStyle(
              color: _dermDark,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        ...children,
      ],
    ),
  );
}

class _DermStat extends StatelessWidget {
  const _DermStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _dermGreen.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(icon, color: _dermGreen, size: 23),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: _dermMuted, fontSize: 12),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: _dermDark,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

class _DermBar extends StatelessWidget {
  const _DermBar({required this.label, required this.value, required this.max});

  final String label;
  final int value;
  final int max;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: _dermInk),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: max == 0 ? 0 : value / max,
              minHeight: 10,
              color: _dermGreen,
              backgroundColor: _dermGreen.withValues(alpha: 0.12),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('$value', style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
}

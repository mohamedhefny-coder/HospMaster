import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/dermatology_models.dart';

const _accent = Color(0xFF2E9F83);

/// Bottom sheet that fills in one dermatology visit and pops a
/// [DermatologyVisit] on save.
class DermatologyVisitSheet extends StatefulWidget {
  const DermatologyVisitSheet({
    super.key,
    required this.isArabic,
    this.initialWeight = '',
    this.initialHeight = '',
  });

  final bool isArabic;
  final String initialWeight;
  final String initialHeight;

  @override
  State<DermatologyVisitSheet> createState() => _DermatologyVisitSheetState();
}

class _DermatologyVisitSheetState extends State<DermatologyVisitSheet> {
  late final _weight = TextEditingController(text: widget.initialWeight);
  late final _height = TextEditingController(text: widget.initialHeight);
  final _bloodPressure = TextEditingController();
  final _complaint = TextEditingController();
  final _findings = TextEditingController();
  final _diagnosis = TextEditingController();
  final _treatment = TextEditingController();
  final _notes = TextEditingController();
  String _type = 'exam';
  DateTime _date = DateTime.now();

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void dispose() {
    for (final c in [
      _weight,
      _height,
      _bloodPressure,
      _complaint,
      _findings,
      _diagnosis,
      _treatment,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    final now = DateTime.now();
    Navigator.of(context).pop(
      DermatologyVisit(
        id: now.microsecondsSinceEpoch.toString(),
        date: _date,
        type: _type,
        complaint: _complaint.text.trim(),
        findings: _findings.text.trim(),
        diagnosis: _diagnosis.text.trim(),
        treatment: _treatment.text.trim(),
        weight: _weight.text.trim(),
        height: _height.text.trim(),
        bloodPressure: _bloodPressure.text.trim(),
        notes: _notes.text.trim(),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int lines = 1,
    TextInputType? keyboardType,
  }) => TextField(
    controller: controller,
    minLines: lines,
    maxLines: lines + 2,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: label,
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final d =
        '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}';
    const gap = SizedBox(height: 10);
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('إضافة زيارة', 'Add visit'),
                style: const TextStyle(
                  color: _accent,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              gap,
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final t in dermatologyVisitTypes)
                    ChoiceChip(
                      key: Key('derm-visit-type-${t.$1}'),
                      label: Text(tr(t.$2, t.$3)),
                      selected: _type == t.$1,
                      selectedColor: _accent.withValues(alpha: 0.18),
                      onSelected: (_) => setState(() => _type = t.$1),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.event_rounded, size: 16),
                    label: Text(d),
                    onPressed: _pickDate,
                  ),
                ],
              ),
              gap,
              Row(
                children: [
                  Expanded(
                    child: _field(
                      _weight,
                      tr('الوزن (كجم)', 'Weight (kg)'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _field(
                      _height,
                      tr('الطول (سم)', 'Height (cm)'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: _field(_bloodPressure, tr('الضغط', 'BP'))),
                ],
              ),
              gap,
              _field(_complaint, tr('الشكوى', 'Complaint'), lines: 2),
              gap,
              _field(_findings, tr('الفحص الجلدي', 'Skin findings'), lines: 2),
              gap,
              _field(_diagnosis, tr('التشخيص', 'Diagnosis')),
              gap,
              _field(
                _treatment,
                tr('العلاج / الخطة', 'Treatment / plan'),
                lines: 2,
              ),
              gap,
              _field(_notes, tr('ملاحظات', 'Notes')),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(tr('إلغاء', 'Cancel')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('derm-visit-save'),
                      onPressed: _save,
                      style: FilledButton.styleFrom(backgroundColor: _accent),
                      child: Text(tr('حفظ الزيارة', 'Save visit')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

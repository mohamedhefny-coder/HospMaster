import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'obgyn_patient_form_page.dart';
import 'obgyn_records.dart';

const obgynVisitTypes = ['Antenatal', 'Gynecology', 'Postnatal', 'Fertility'];
const obgynPresentations = [
  'Cephalic',
  'Breech',
  'Transverse',
  'Oblique',
  'Not engaged',
];
const obgynEdemaOptions = ['None', '+', '++', '+++'];
const obgynProteinOptions = ['Negative', 'Trace', '+', '++', '+++'];

String formatObgynDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

Future<ObgynVisit?> showObgynVisitSheet(
  BuildContext context, {
  required ClinicPatient patient,
}) => showModalBottomSheet<ObgynVisit>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _VisitSheet(patient: patient),
);

Future<(ObgynUltrasound, List<XFile>)?> showObgynUltrasoundSheet(
  BuildContext context, {
  required ClinicPatient patient,
}) => showModalBottomSheet<(ObgynUltrasound, List<XFile>)>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _UltrasoundSheet(patient: patient),
);

InputDecoration _decoration(String label, {String? suffix}) => InputDecoration(
  labelText: label,
  suffixText: suffix,
  isDense: true,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
);

double? _parseNumber(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

Widget _pair(Widget first, Widget second) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(child: first),
    const SizedBox(width: 10),
    Expanded(child: second),
  ],
);

Widget _numberField(
  TextEditingController controller,
  String label, {
  String? suffix,
}) => TextField(
  controller: controller,
  keyboardType: const TextInputType.numberWithOptions(decimal: true),
  decoration: _decoration(label, suffix: suffix),
);

Widget _dropdown(
  String label,
  String? value,
  List<String> options,
  ValueChanged<String?> onChanged,
) => DropdownButtonFormField<String>(
  initialValue: value,
  isExpanded: true,
  decoration: _decoration(label),
  items: [
    for (final option in options)
      DropdownMenuItem(value: option, child: Text(option)),
  ],
  onChanged: onChanged,
);

Widget _dateField(
  BuildContext context, {
  required String label,
  required DateTime? value,
  required ValueChanged<DateTime?> onChanged,
  DateTime? firstDate,
  bool clearable = false,
}) => InkWell(
  borderRadius: BorderRadius.circular(14),
  onTap: () async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? now,
      firstDate: firstDate ?? DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) onChanged(picked);
  },
  child: InputDecorator(
    decoration: _decoration(label).copyWith(
      suffixIcon: clearable && value != null
          ? IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: () => onChanged(null),
            )
          : const Icon(Icons.calendar_month_rounded, size: 18),
    ),
    child: Text(value == null ? '—' : formatObgynDate(value)),
  ),
);

Widget _sheetShell(
  BuildContext context, {
  required String title,
  required Color color,
  required List<Widget> children,
  required VoidCallback onSave,
}) => Padding(
  padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
  child: SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: color,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 14),
        for (final child in children) ...[child, const SizedBox(height: 10)],
        const SizedBox(height: 4),
        FilledButton.icon(
          onPressed: onSave,
          style: FilledButton.styleFrom(
            backgroundColor: color,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.check_rounded),
          label: const Text(
            'حفظ · Save',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  ),
);

Widget _gaChip(int? days, Color color) => Align(
  alignment: AlignmentDirectional.centerStart,
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      days == null
          ? 'عمر الحمل: غير متاح (لا يوجد LMP)'
          : 'عمر الحمل: ${formatGestationalDays(days)}',
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
    ),
  ),
);

class _VisitSheet extends StatefulWidget {
  const _VisitSheet({required this.patient});

  final ClinicPatient patient;

  @override
  State<_VisitSheet> createState() => _VisitSheetState();
}

class _VisitSheetState extends State<_VisitSheet> {
  static const _color = Color(0xFF7C4DFF);

  final _complaint = TextEditingController();
  final _bp = TextEditingController();
  final _weight = TextEditingController();
  final _fundal = TextEditingController();
  final _fhr = TextEditingController();
  final _notes = TextEditingController();
  DateTime _date = DateTime.now();
  DateTime? _next;
  late String _type = widget.patient.pregnant
      ? 'Antenatal'
      : obgynVisitTypes.contains(widget.patient.visitType)
      ? widget.patient.visitType
      : 'Gynecology';
  String? _presentation;
  String? _edema;
  String? _protein;

  @override
  void dispose() {
    for (final controller in [
      _complaint,
      _bp,
      _weight,
      _fundal,
      _fhr,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final antenatal = _type == 'Antenatal';
    Navigator.pop(
      context,
      ObgynVisit(
        patientId: widget.patient.id!,
        visitDate: _date,
        visitType: _type,
        complaint: _complaint.text.trim(),
        bp: _bp.text.trim(),
        weight: _parseNumber(_weight.text),
        gestationalDays: antenatal
            ? gestationalDaysAt(widget.patient, _date)
            : null,
        fundalHeight: antenatal ? _parseNumber(_fundal.text) : null,
        fetalHeartRate: antenatal ? int.tryParse(_fhr.text.trim()) : null,
        presentation: antenatal ? _presentation ?? '' : '',
        edema: antenatal ? _edema ?? '' : '',
        urineProtein: antenatal ? _protein ?? '' : '',
        nextVisit: _next,
        notes: _notes.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final antenatal = _type == 'Antenatal';
    return _sheetShell(
      context,
      title: 'زيارة جديدة · New visit',
      color: _color,
      onSave: _save,
      children: [
        _dateField(
          context,
          label: 'تاريخ الزيارة · Visit date',
          value: _date,
          onChanged: (date) => setState(() => _date = date ?? _date),
        ),
        _dropdown(
          'نوع الزيارة · Type',
          _type,
          obgynVisitTypes,
          (value) => setState(() => _type = value ?? _type),
        ),
        TextField(
          controller: _complaint,
          decoration: _decoration('الشكوى · Complaint'),
        ),
        _pair(
          TextField(
            controller: _bp,
            decoration: _decoration('الضغط · BP', suffix: 'mmHg'),
          ),
          _numberField(_weight, 'الوزن · Weight', suffix: 'kg'),
        ),
        if (antenatal) ...[
          _gaChip(gestationalDaysAt(widget.patient, _date), _color),
          _pair(
            _numberField(_fundal, 'ارتفاع الرحم · Fundal ht', suffix: 'cm'),
            TextField(
              controller: _fhr,
              keyboardType: TextInputType.number,
              decoration: _decoration('نبض الجنين · FHR', suffix: 'bpm'),
            ),
          ),
          _dropdown(
            'وضع الجنين · Presentation',
            _presentation,
            obgynPresentations,
            (value) => setState(() => _presentation = value),
          ),
          _pair(
            _dropdown(
              'وذمة · Edema',
              _edema,
              obgynEdemaOptions,
              (value) => setState(() => _edema = value),
            ),
            _dropdown(
              'بروتين البول · Protein',
              _protein,
              obgynProteinOptions,
              (value) => setState(() => _protein = value),
            ),
          ),
        ],
        _dateField(
          context,
          label: 'موعد المتابعة القادمة · Next visit',
          value: _next,
          firstDate: DateTime.now(),
          clearable: true,
          onChanged: (date) => setState(() => _next = date),
        ),
        TextField(
          controller: _notes,
          maxLines: 3,
          decoration: _decoration('ملاحظات · Notes'),
        ),
      ],
    );
  }
}

class _UltrasoundSheet extends StatefulWidget {
  const _UltrasoundSheet({required this.patient});

  final ClinicPatient patient;

  @override
  State<_UltrasoundSheet> createState() => _UltrasoundSheetState();
}

class _UltrasoundSheetState extends State<_UltrasoundSheet> {
  static const _color = Color(0xFF0EA5A4);

  final _bpd = TextEditingController();
  final _hc = TextEditingController();
  final _ac = TextEditingController();
  final _fl = TextEditingController();
  final _efw = TextEditingController();
  final _afi = TextEditingController();
  final _fhr = TextEditingController();
  final _placenta = TextEditingController();
  final _findings = TextEditingController();
  DateTime _date = DateTime.now();
  String? _presentation;
  List<XFile> _files = [];

  @override
  void dispose() {
    for (final controller in [
      _bpd,
      _hc,
      _ac,
      _fl,
      _efw,
      _afi,
      _fhr,
      _placenta,
      _findings,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 85,
      maxWidth: 2048,
      maxHeight: 2048,
    );
    if (picked.isNotEmpty && mounted) {
      setState(() => _files = [..._files, ...picked]);
    }
  }

  void _save() {
    Navigator.pop(context, (
      ObgynUltrasound(
        patientId: widget.patient.id!,
        scanDate: _date,
        gestationalDays: gestationalDaysAt(widget.patient, _date),
        bpd: _parseNumber(_bpd.text),
        hc: _parseNumber(_hc.text),
        ac: _parseNumber(_ac.text),
        fl: _parseNumber(_fl.text),
        efw: _parseNumber(_efw.text),
        afi: _parseNumber(_afi.text),
        fetalHeartRate: int.tryParse(_fhr.text.trim()),
        placenta: _placenta.text.trim(),
        presentation: _presentation ?? '',
        findings: _findings.text.trim(),
      ),
      _files,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return _sheetShell(
      context,
      title: 'فحص سونار · Ultrasound',
      color: _color,
      onSave: _save,
      children: [
        _dateField(
          context,
          label: 'تاريخ الفحص · Scan date',
          value: _date,
          onChanged: (date) => setState(() => _date = date ?? _date),
        ),
        _gaChip(gestationalDaysAt(widget.patient, _date), _color),
        _pair(
          _numberField(_bpd, 'BPD', suffix: 'mm'),
          _numberField(_hc, 'HC', suffix: 'mm'),
        ),
        _pair(
          _numberField(_ac, 'AC', suffix: 'mm'),
          _numberField(_fl, 'FL', suffix: 'mm'),
        ),
        _pair(
          _numberField(_efw, 'وزن الجنين · EFW', suffix: 'g'),
          _numberField(_afi, 'السائل · AFI', suffix: 'cm'),
        ),
        _pair(
          TextField(
            controller: _fhr,
            keyboardType: TextInputType.number,
            decoration: _decoration('نبض الجنين · FHR', suffix: 'bpm'),
          ),
          _dropdown(
            'وضع الجنين',
            _presentation,
            obgynPresentations,
            (value) => setState(() => _presentation = value),
          ),
        ),
        TextField(
          controller: _placenta,
          decoration: _decoration('المشيمة · Placenta'),
        ),
        TextField(
          controller: _findings,
          maxLines: 3,
          decoration: _decoration('النتائج · Findings'),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _pickImages,
                icon: const Icon(Icons.add_photo_alternate_rounded),
                label: const Text('إرفاق صور السونار'),
              ),
              for (final (index, file) in _files.indexed)
                InputChip(
                  label: SizedBox(
                    width: 90,
                    child: Text(file.name, overflow: TextOverflow.ellipsis),
                  ),
                  onDeleted: () =>
                      setState(() => _files = [..._files]..removeAt(index)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

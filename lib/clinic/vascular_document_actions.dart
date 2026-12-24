import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';
import 'package:hospmaster/clinic/vascular_documents.dart';
import 'package:printing/printing.dart';

const _accent = Color(0xFF397A98);

Future<void> showVascularDocumentActions(
  BuildContext context, {
  required String title,
  required String fileName,
  required Future<Uint8List> Function() build,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) =>
      _VascularDocumentActions(title: title, fileName: fileName, build: build),
);

class _VascularDocumentActions extends StatefulWidget {
  const _VascularDocumentActions({
    required this.title,
    required this.fileName,
    required this.build,
  });

  final String title;
  final String fileName;
  final Future<Uint8List> Function() build;

  @override
  State<_VascularDocumentActions> createState() =>
      _VascularDocumentActionsState();
}

class _VascularDocumentActionsState extends State<_VascularDocumentActions> {
  late final Future<Uint8List> _bytes = widget.build();

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _print(Uint8List bytes) async {
    try {
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: widget.fileName,
      );
    } on Exception catch (error) {
      if (mounted) _snack('تعذرت الطباعة: $error');
    }
  }

  Future<void> _share(Uint8List bytes) async {
    try {
      await Printing.sharePdf(bytes: bytes, filename: '${widget.fileName}.pdf');
    } on Exception catch (error) {
      if (mounted) _snack('تعذرت المشاركة: $error');
    }
  }

  Widget _action({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => ListTile(
    onTap: onTap,
    tileColor: _accent.withValues(alpha: 0.07),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    leading: CircleAvatar(
      backgroundColor: _accent,
      child: Icon(icon, color: Colors.white),
    ),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.title,
          style: const TextStyle(
            color: _accent,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('تعذر تجهيز الملف: ${snapshot.error}');
            }
            final bytes = snapshot.data;
            if (bytes == null) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return Column(
              children: [
                _action(
                  icon: Icons.print_rounded,
                  title: 'طباعة',
                  subtitle: 'اطبع الملف أو احفظه PDF من نافذة الطباعة',
                  onTap: () => _print(bytes),
                ),
                const SizedBox(height: 8),
                _action(
                  icon: Icons.ios_share_rounded,
                  title: 'حفظ / مشاركة PDF',
                  subtitle: 'تنزيل الملف أو مشاركته عبر أي تطبيق',
                  onTap: () => _share(bytes),
                ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

Future<VascularPrescriptionData?> showVascularPrescriptionSheet(
  BuildContext context, {
  required SpecialtyClinicPatient patient,
  String doctorName = '',
}) => showModalBottomSheet<VascularPrescriptionData>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) =>
      _VascularPrescriptionSheet(patient: patient, doctorName: doctorName),
);

class _MedicineControllers {
  final drug = TextEditingController();
  final dose = TextEditingController();
  final duration = TextEditingController();

  void dispose() {
    drug.dispose();
    dose.dispose();
    duration.dispose();
  }
}

class _VascularPrescriptionSheet extends StatefulWidget {
  const _VascularPrescriptionSheet({
    required this.patient,
    required this.doctorName,
  });

  final SpecialtyClinicPatient patient;
  final String doctorName;

  @override
  State<_VascularPrescriptionSheet> createState() =>
      _VascularPrescriptionSheetState();
}

class _VascularPrescriptionSheetState
    extends State<_VascularPrescriptionSheet> {
  final _items = [_MedicineControllers()];
  late final _doctor = TextEditingController(text: widget.doctorName);
  late final _diagnosis = TextEditingController(
    text: widget.patient.assessment,
  );
  late final _advice = TextEditingController(text: widget.patient.plan);
  late DateTime? _nextVisit = widget.patient.followUpDate;
  bool _invalid = false;

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    _doctor.dispose();
    _diagnosis.dispose();
    _advice.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  );

  void _create() {
    final items = [
      for (final item in _items)
        if (item.drug.text.trim().isNotEmpty)
          VascularPrescriptionItem(
            drug: item.drug.text.trim(),
            dose: item.dose.text.trim(),
            duration: item.duration.text.trim(),
          ),
    ];
    if (items.isEmpty) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(
      context,
      VascularPrescriptionData(
        items: items,
        diagnosis: _diagnosis.text.trim(),
        advice: _advice.text.trim(),
        nextVisit: _nextVisit,
        doctorName: _doctor.text.trim(),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _nextVisit ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (date != null) setState(() => _nextVisit = date);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'روشتة جديدة · New prescription',
            style: TextStyle(
              color: _accent,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('vascular-rx-doctor'),
            controller: _doctor,
            decoration: _decoration('اسم الطبيب · Doctor'),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('vascular-rx-diagnosis'),
            controller: _diagnosis,
            maxLines: 2,
            decoration: _decoration('التشخيص · Diagnosis'),
          ),
          const SizedBox(height: 12),
          for (final (index, item) in _items.indexed) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _accent.withValues(alpha: 0.20)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: _accent,
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: Key('vascular-rx-drug-$index'),
                          controller: item.drug,
                          decoration: _decoration('الدواء · Medicine'),
                        ),
                      ),
                      if (_items.length > 1)
                        IconButton(
                          tooltip: 'حذف',
                          onPressed: () => setState(() {
                            _items.removeAt(index).dispose();
                          }),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          key: Key('vascular-rx-dose-$index'),
                          controller: item.dose,
                          decoration: _decoration('الجرعة · Dose'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          key: Key('vascular-rx-duration-$index'),
                          controller: item.duration,
                          decoration: _decoration('المدة · Duration'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (_invalid)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'أضف دواءً واحدًا على الأقل',
                style: TextStyle(color: Color(0xFFEF4444)),
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('vascular-rx-add-medicine'),
              onPressed: () =>
                  setState(() => _items.add(_MedicineControllers())),
              icon: const Icon(Icons.add_rounded),
              label: const Text('إضافة دواء'),
            ),
          ),
          TextField(
            key: const Key('vascular-rx-advice'),
            controller: _advice,
            maxLines: 3,
            decoration: _decoration('تعليمات · Instructions'),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              decoration: _decoration(
                'موعد المتابعة · Next visit',
              ).copyWith(suffixIcon: const Icon(Icons.calendar_month_rounded)),
              child: Text(
                _nextVisit == null
                    ? '—'
                    : '${_nextVisit!.day.toString().padLeft(2, '0')}/'
                          '${_nextVisit!.month.toString().padLeft(2, '0')}/'
                          '${_nextVisit!.year}',
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('vascular-rx-create'),
            onPressed: _create,
            icon: const Icon(Icons.description_rounded),
            label: const Text('إنشاء الروشتة'),
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    ),
  );
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'clinic_contact_actions.dart';
import 'obgyn_documents.dart';
import 'obgyn_followup_forms.dart';
import 'obgyn_patient_form_page.dart';
import 'obgyn_patient_repository.dart';

const _rose = Color(0xFFD6457F);
const _green = Color(0xFF25D366);
const _blue = Color(0xFF3B82F6);

/// Lets the doctor print, share or WhatsApp a generated PDF.
Future<void> showObgynDocumentActions(
  BuildContext context, {
  required String title,
  required String fileName,
  required Future<Uint8List> Function() build,
  required ClinicPatient patient,
  required String whatsAppMessage,
  ObgynPatientRepository? repository,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _DocumentSheet(
    title: title,
    fileName: fileName,
    build: build,
    patient: patient,
    whatsAppMessage: whatsAppMessage,
    repository: repository,
  ),
);

class _DocumentSheet extends StatefulWidget {
  const _DocumentSheet({
    required this.title,
    required this.fileName,
    required this.build,
    required this.patient,
    required this.whatsAppMessage,
    required this.repository,
  });

  final String title;
  final String fileName;
  final Future<Uint8List> Function() build;
  final ClinicPatient patient;
  final String whatsAppMessage;
  final ObgynPatientRepository? repository;

  @override
  State<_DocumentSheet> createState() => _DocumentSheetState();
}

class _DocumentSheetState extends State<_DocumentSheet> {
  late final Future<Uint8List> _bytes = widget.build();
  bool _sending = false;

  void _snack(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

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

  Future<void> _sendWhatsApp(Uint8List bytes) async {
    final patient = widget.patient;
    final number = patient.whatsappNumber.trim();
    if (number.isEmpty) {
      _snack('لا يوجد رقم واتساب مسجل لهذه المريضة');
      return;
    }
    final repository = widget.repository;
    final id = patient.id;
    setState(() => _sending = true);
    try {
      if (repository != null && id != null) {
        final path = await repository.uploadDocument(
          id,
          bytes,
          '${widget.fileName}.pdf',
        );
        final url = await repository.documentUrl(path);
        if (!mounted) return;
        await openWhatsApp(
          context,
          number,
          message: '${widget.whatsAppMessage}\n$url\n(الرابط صالح لمدة 7 أيام)',
        );
      } else {
        // Without storage there is no link to send, so share the file itself.
        await _share(bytes);
        if (mounted) await openWhatsApp(context, number);
      }
    } on Exception catch (error) {
      if (mounted) _snack(describeObgynPatientStorageError(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _action({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    bool busy = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      tileColor: color.withValues(alpha: 0.08),
      leading: CircleAvatar(
        backgroundColor: color,
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(icon, color: Colors.white),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: const TextStyle(
              color: _rose,
              fontSize: 17,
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
                    color: _blue,
                    title: 'طباعة',
                    subtitle: 'اطبع الملف أو احفظه PDF من نافذة الطباعة',
                    onTap: () => _print(bytes),
                  ),
                  _action(
                    icon: Icons.ios_share_rounded,
                    color: _rose,
                    title: 'حفظ / مشاركة PDF',
                    subtitle: 'تنزيل الملف أو مشاركته عبر أي تطبيق',
                    onTap: () => _share(bytes),
                  ),
                  _action(
                    icon: Icons.chat_rounded,
                    color: _green,
                    title: 'إرسال على واتساب',
                    subtitle: widget.patient.whatsappNumber.trim().isEmpty
                        ? 'لا يوجد رقم مسجل'
                        : 'يُرسل رابط الملف إلى ${widget.patient.whatsappNumber}',
                    busy: _sending,
                    onTap: _sending ? null : () => _sendWhatsApp(bytes),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Collects the drugs, advice and next visit for a prescription.
Future<PrescriptionData?> showObgynPrescriptionSheet(
  BuildContext context, {
  required ClinicPatient patient,
  String doctorName = '',
}) => showModalBottomSheet<PrescriptionData>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _PrescriptionSheet(patient: patient, doctorName: doctorName),
);

class _ItemControllers {
  final drug = TextEditingController();
  final dose = TextEditingController();
  final duration = TextEditingController();

  void dispose() {
    drug.dispose();
    dose.dispose();
    duration.dispose();
  }
}

class _PrescriptionSheet extends StatefulWidget {
  const _PrescriptionSheet({required this.patient, required this.doctorName});

  final ClinicPatient patient;
  final String doctorName;

  @override
  State<_PrescriptionSheet> createState() => _PrescriptionSheetState();
}

class _PrescriptionSheetState extends State<_PrescriptionSheet> {
  final _items = [_ItemControllers()];
  final _diagnosis = TextEditingController();
  final _advice = TextEditingController();
  late final _doctor = TextEditingController(text: widget.doctorName);
  DateTime? _nextVisit;
  bool _showError = false;

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    _diagnosis.dispose();
    _advice.dispose();
    _doctor.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  );

  void _save() {
    final items = [
      for (final item in _items)
        if (item.drug.text.trim().isNotEmpty)
          PrescriptionItem(
            drug: item.drug.text.trim(),
            dose: item.dose.text.trim(),
            duration: item.duration.text.trim(),
          ),
    ];
    if (items.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    Navigator.pop(
      context,
      PrescriptionData(
        items: items,
        diagnosis: _diagnosis.text.trim(),
        advice: _advice.text.trim(),
        nextVisit: _nextVisit,
        doctorName: _doctor.text.trim(),
      ),
    );
  }

  Future<void> _pickNextVisit() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextVisit ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) setState(() => _nextVisit = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'روشتة جديدة · New prescription',
              style: TextStyle(
                color: _rose,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _doctor,
              decoration: _decoration('اسم الطبيب · Doctor'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _diagnosis,
              decoration: _decoration('التشخيص · Diagnosis'),
            ),
            const SizedBox(height: 14),
            for (final (index, item) in _items.indexed) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _rose.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _rose.withValues(alpha: 0.2)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: _rose,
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
                            controller: item.drug,
                            decoration: _decoration('الدواء · Drug'),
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
                            controller: item.dose,
                            decoration: _decoration('الجرعة · Dose'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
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
            if (_showError)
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
                onPressed: () => setState(() => _items.add(_ItemControllers())),
                icon: const Icon(Icons.add_rounded),
                label: const Text('إضافة دواء'),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _advice,
              maxLines: 3,
              decoration: _decoration('تعليمات · Advice'),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: _pickNextVisit,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: _decoration('موعد المتابعة · Next visit').copyWith(
                  suffixIcon: _nextVisit == null
                      ? const Icon(Icons.calendar_month_rounded, size: 18)
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => setState(() => _nextVisit = null),
                        ),
                ),
                child: Text(
                  _nextVisit == null ? '—' : formatObgynDate(_nextVisit!),
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: _rose,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.description_rounded),
              label: const Text(
                'إنشاء الروشتة',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

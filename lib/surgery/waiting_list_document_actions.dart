import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

const _teal = Color(0xFF087E8B);

Future<void> showWaitingListDocumentActions(
  BuildContext context, {
  required String fileName,
  required Future<Uint8List> Function() build,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _WaitingListDocumentActions(fileName: fileName, build: build),
);

class _WaitingListDocumentActions extends StatefulWidget {
  const _WaitingListDocumentActions({
    required this.fileName,
    required this.build,
  });

  final String fileName;
  final Future<Uint8List> Function() build;

  @override
  State<_WaitingListDocumentActions> createState() =>
      _WaitingListDocumentActionsState();
}

class _WaitingListDocumentActionsState
    extends State<_WaitingListDocumentActions> {
  late final Future<Uint8List> _bytes = widget.build();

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

  Widget _action({
    required IconData icon,
    required String title,
    required String subtitle,
    required Future<void> Function() onTap,
  }) => ListTile(
    onTap: onTap,
    tileColor: _teal.withValues(alpha: 0.07),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    leading: CircleAvatar(
      backgroundColor: _teal,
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
        const Text(
          'تقرير تفاصيل الحالة',
          style: TextStyle(
            color: _teal,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('تعذر تجهيز التقرير: ${snapshot.error}');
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
                  title: 'طباعة التقرير',
                  subtitle: 'اطبع الملف أو احفظه PDF من نافذة الطباعة',
                  onTap: () => _print(bytes),
                ),
                const SizedBox(height: 8),
                _action(
                  icon: Icons.ios_share_rounded,
                  title: 'حفظ / مشاركة PDF',
                  subtitle: 'تنزيل التقرير أو مشاركته عبر أي تطبيق',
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

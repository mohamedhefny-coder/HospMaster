import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

const _callBlue = Color(0xFF1E88E5);
const _whatsAppGreen = Color(0xFF25D366);

String _primaryPhone(String phone) =>
    phone.split(RegExp(r'[,;\n]+')).first.trim();

/// WhatsApp needs the country code; Egyptian mobiles are often saved locally.
String _whatsAppNumber(String phone) {
  final digits = _primaryPhone(phone).replaceAll(RegExp(r'[^0-9]'), '');
  if (RegExp(r'^01[0125]\d{8}$').hasMatch(digits)) return '2$digits';
  if (digits.startsWith('00')) return digits.substring(2);
  return digits;
}

Future<void> callPhone(BuildContext context, String phone) async {
  final number = _primaryPhone(phone).replaceAll(RegExp(r'[^0-9+]'), '');
  if (number.isEmpty) return;
  await _openExternal(
    context,
    Uri(scheme: 'tel', path: number),
    'Unable to open the phone app',
  );
}

Future<void> openWhatsApp(
  BuildContext context,
  String phone, {
  String? message,
}) async {
  final number = _whatsAppNumber(phone);
  if (number.isEmpty) return;
  await _openExternal(
    context,
    Uri.https('wa.me', '/$number', {'text': ?message}),
    'Unable to open WhatsApp',
  );
}

Future<void> _openExternal(
  BuildContext context,
  Uri uri,
  String errorMessage,
) async {
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  } on Exception catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$errorMessage: $error')));
  }
}

/// Call and WhatsApp buttons using the apps' recognizable brand colors.
class ClinicContactButtons extends StatelessWidget {
  const ClinicContactButtons({
    super.key,
    required this.phone,
    this.whatsApp,
    this.size = 38,
  });

  final String phone;
  final String? whatsApp;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (phone.trim().isNotEmpty) ...[
          _button(
            tooltip: 'Call patient',
            color: _callBlue,
            icon: Icon(
              Icons.call_rounded,
              color: Colors.white,
              size: size * 0.52,
            ),
            onPressed: () => callPhone(context, phone),
          ),
          SizedBox(width: size * 0.22),
        ],
        if ((whatsApp ?? phone).trim().isNotEmpty)
          _button(
            tooltip: 'WhatsApp',
            color: _whatsAppGreen,
            icon: FaIcon(
              FontAwesomeIcons.whatsapp,
              color: Colors.white,
              size: size * 0.58,
            ),
            onPressed: () => openWhatsApp(context, whatsApp ?? phone),
          ),
      ],
    );
  }

  Widget _button({
    required String tooltip,
    required Color color,
    required Widget icon,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: color.withValues(alpha: 0.5),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}

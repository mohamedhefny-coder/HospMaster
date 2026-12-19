import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

const _phone = '01061669006';
const _intlPhone = '201061669006';
const _email = 'admin@smartmedline.com';

/// Compact "Contact us" button for the home page.
class ContactUsButton extends StatelessWidget {
  const ContactUsButton({
    super.key,
    required this.isArabic,
    this.iconOnly = false,
  });

  final bool isArabic;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    if (iconOnly) {
      return IconButton(
        tooltip: 'Contact us',
        onPressed: () => _openContactPage(context),
        icon: const Icon(Icons.support_agent_rounded, color: gold),
      );
    }

    return TextButton.icon(
      onPressed: () => _openContactPage(context),
      icon: const Icon(Icons.support_agent_rounded, color: gold),
      label: const Text(
        'Contact us',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFF172B4D),
        backgroundColor: const Color(0xFFFFF8E1),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: gold.withValues(alpha: 0.45)),
        ),
      ),
    );
  }

  void _openContactPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContactUsPage(isArabic: isArabic),
      ),
    );
  }
}

List<_Channel> _contactChannels(bool isArabic) {
  String tr(String ar, String en) => isArabic ? ar : en;
  return [
    _Channel(
      FontAwesomeIcons.phone,
      tr('اتصال', 'Call'),
      const Color(0xFF1585A6),
      Uri(scheme: 'tel', path: _phone),
    ),
    _Channel(
      FontAwesomeIcons.whatsapp,
      'WhatsApp',
      const Color(0xFF25D366),
      Uri.parse('https://wa.me/$_intlPhone'),
    ),
    _Channel(
      FontAwesomeIcons.telegram,
      'Telegram',
      const Color(0xFF229ED9),
      Uri.parse('https://t.me/+$_intlPhone'),
    ),
    _Channel(
      FontAwesomeIcons.envelope,
      tr('بريد', 'Email'),
      const Color(0xFFE8710A),
      Uri(scheme: 'mailto', path: _email),
    ),
  ];
}

/// Dialog listing the ways to reach the company.
Future<void> showContactDialog(BuildContext context, {required bool isArabic}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: AlertDialog(
        title: Text(isArabic ? 'وسائل التواصل' : 'Contact us'),
        content: Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 24,
          children: [
            for (final channel in _contactChannels(isArabic))
              _ChannelButton(
                channel: channel,
                onTap: () async {
                  var ok = false;
                  try {
                    ok = await launchUrl(
                      channel.uri,
                      mode: LaunchMode.externalApplication,
                    );
                  } catch (_) {}
                  if (!ok && dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic ? 'تعذّر فتح الرابط' : 'Could not open link',
                        ),
                      ),
                    );
                  }
                },
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(isArabic ? 'إغلاق' : 'Close'),
          ),
        ],
      ),
    ),
  );
}

class ContactUsPage extends StatelessWidget {
  const ContactUsPage({super.key, required this.isArabic});

  final bool isArabic;

  String tr(String ar, String en) => isArabic ? ar : en;

  Future<void> _open(BuildContext context, Uri uri) async {
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('تعذّر فتح الرابط', 'Could not open link'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _contactChannels(isArabic);
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: [0, 0.48, 1],
              colors: [Color(0xFF071E33), Color(0xFF0D4F70), Color(0xFF1C8FB0)],
            ),
          ),
          child: Stack(
            children: [
              const Positioned(
                top: -90,
                right: -70,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0x44D4AF37), Color(0x00D4AF37)],
                    ),
                  ),
                  child: SizedBox(width: 260, height: 260),
                ),
              ),
              const Positioned(
                bottom: -110,
                left: -90,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x1AFFFFFF),
                  ),
                  child: SizedBox(width: 300, height: 300),
                ),
              ),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 44, 24, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFD4AF37),
                                width: 2,
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.13),
                              ),
                              child: const Icon(
                                Icons.support_agent_rounded,
                                size: 56,
                                color: Color(0xFFD4AF37),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            tr('تواصل معنا', 'Contact us'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tr(
                              'نحن قريبون منك دائمًا',
                              'We are always close to you',
                            ),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 36),
                          Container(
                            padding: const EdgeInsets.fromLTRB(20, 34, 20, 28),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black38,
                                  blurRadius: 34,
                                  offset: Offset(0, 14),
                                ),
                              ],
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 30,
                              runSpacing: 34,
                              children: [
                                for (final c in items)
                                  _ChannelButton(
                                    channel: c,
                                    onTap: () => _open(context, c.uri),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Text(
                              tr(
                                'الموقع مملوك ومصمم عن طريق شركة Smart for medical software',
                                'This site is owned and designed by Smart for medical software',
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                height: 1.6,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Channel {
  const _Channel(this.icon, this.label, this.color, this.uri);

  final FaIconData icon;
  final String label;
  final Color color;
  final Uri uri;
}

class _ChannelButton extends StatelessWidget {
  const _ChannelButton({required this.channel, required this.onTap});

  final _Channel channel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: channel.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(44),
        child: SizedBox(
          width: 76,
          height: 104,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: channel.color.withValues(alpha: 0.12),
                      border: Border.all(
                        color: channel.color.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                  ),
                  Positioned(
                    top: -13,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: channel.color,
                        boxShadow: [
                          BoxShadow(
                            color: channel.color.withValues(alpha: 0.42),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: Center(
                          child: FaIcon(
                            channel.icon,
                            color: Colors.white,
                            size: 27,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                channel.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: channel.color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

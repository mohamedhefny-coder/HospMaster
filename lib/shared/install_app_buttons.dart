import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class InstallAppButtons extends StatelessWidget {
  const InstallAppButtons({
    super.key,
    required this.isArabic,
    this.isWeb = kIsWeb,
  });

  final bool isArabic;
  final bool isWeb;

  String tr(String ar, String en) => isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    if (!isWeb) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: tr('طريقة التثبيت على أندرويد', 'Install on Android'),
          visualDensity: VisualDensity.compact,
          onPressed: () => _showGuide(context, isAndroid: true),
          icon: const FaIcon(FontAwesomeIcons.googlePlay, size: 18),
        ),
        IconButton(
          tooltip: tr('طريقة التثبيت على آيفون', 'Install on iPhone'),
          visualDensity: VisualDensity.compact,
          onPressed: () => _showGuide(context, isAndroid: false),
          icon: const FaIcon(FontAwesomeIcons.apple, size: 20),
        ),
      ],
    );
  }

  Future<void> _showGuide(BuildContext context, {required bool isAndroid}) =>
      showDialog<void>(
        context: context,
        builder: (_) =>
            _InstallGuideDialog(isArabic: isArabic, isAndroid: isAndroid),
      );
}

class _InstallGuideDialog extends StatelessWidget {
  const _InstallGuideDialog({required this.isArabic, required this.isAndroid});

  final bool isArabic;
  final bool isAndroid;

  String tr(String ar, String en) => isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final title = isAndroid
        ? tr('إضافة HospMaster على أندرويد', 'Add HospMaster on Android')
        : tr('إضافة HospMaster على آيفون', 'Add HospMaster on iPhone');
    final steps = isAndroid
        ? [
            tr(
              'افتح موقع HospMaster في متصفح Chrome.',
              'Open HospMaster in Chrome.',
            ),
            tr(
              'اضغط على قائمة ⋮ أعلى المتصفح.',
              'Tap the ⋮ menu in the browser.',
            ),
            tr(
              'اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية».',
              'Choose “Install app” or “Add to Home screen”.',
            ),
            tr(
              'أكد الإضافة؛ ستظهر الأيقونة على الشاشة الرئيسية.',
              'Confirm. The icon will appear on your home screen.',
            ),
          ]
        : [
            tr(
              'افتح موقع HospMaster في متصفح Safari.',
              'Open HospMaster in Safari.',
            ),
            tr(
              'اضغط زر المشاركة (المربع مع السهم للأعلى).',
              'Tap Share (the square with the upward arrow).',
            ),
            tr(
              'مرّر القائمة واختر «إضافة إلى الشاشة الرئيسية».',
              'Scroll the menu and tap “Add to Home Screen”.',
            ),
            tr(
              'عدّل الاسم إن رغبت، ثم اضغط «إضافة».',
              'Edit the name if you like, then tap “Add”.',
            ),
          ];
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: AlertDialog(
        icon: Icon(
          isAndroid ? Icons.android_rounded : Icons.phone_iphone_rounded,
          color: const Color(0xFF1585A6),
          size: 30,
        ),
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(
                  'اتبع الخطوات التالية لإنشاء اختصار يفتح الموقع كتطبيق.',
                  'Follow these steps to create a shortcut that opens the site like an app.',
                ),
                style: const TextStyle(height: 1.45),
              ),
              const SizedBox(height: 14),
              for (final (index, step) in steps.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: const Color(0xFFE6F3F6),
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Color(0xFF126A80),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(step, style: const TextStyle(height: 1.4)),
                      ),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F7F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isAndroid
                      ? tr(
                          'إذا لم يظهر خيار التثبيت، تأكد من فتح الموقع في Chrome ومن استخدام اتصال آمن.',
                          'If install is unavailable, make sure the site is open in Chrome over a secure connection.',
                        )
                      : tr(
                          'على iPhone يجب استخدام Safari؛ قد لا يظهر خيار الإضافة في المتصفحات الأخرى.',
                          'On iPhone, use Safari; other browsers may not offer the Add to Home Screen option.',
                        ),
                  style: const TextStyle(fontSize: 12, height: 1.4),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                tr(
                  'هذه أيقونة للموقع على الشاشة الرئيسية وليست تنزيلًا من متجر التطبيقات.',
                  'This creates a home-screen website icon; it does not download an app from an app store.',
                ),
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('حسناً', 'Got it')),
          ),
        ],
      ),
    );
  }
}

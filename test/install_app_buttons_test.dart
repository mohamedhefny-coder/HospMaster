import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/shared/install_app_buttons.dart';

void main() {
  testWidgets('install buttons show Android and iPhone home-screen guidance', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: InstallAppButtons(isArabic: true, isWeb: true)),
      ),
    );

    await tester.tap(find.byTooltip('طريقة التثبيت على أندرويد'));
    await tester.pumpAndSettle();
    expect(find.text('افتح موقع HospMaster في متصفح Chrome.'), findsOneWidget);
    expect(
      find.text('اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية».'),
      findsOneWidget,
    );
    await tester.tap(find.text('حسناً'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('طريقة التثبيت على آيفون'));
    await tester.pumpAndSettle();
    expect(find.text('افتح موقع HospMaster في متصفح Safari.'), findsOneWidget);
    expect(
      find.text('اضغط زر المشاركة (المربع مع السهم للأعلى).'),
      findsOneWidget,
    );
    expect(
      find.text('مرّر القائمة واختر «إضافة إلى الشاشة الرئيسية».'),
      findsOneWidget,
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/obgyn_patient_form_page.dart';
import 'package:hospmaster/surgery/supabase_config.dart';
import 'package:hospmaster/surgery/custom_field_options.dart';

void main() {
  testWidgets(
    'failed history storage is shown and patient form stays open',
    (tester) async {
      expect(SurgerySupabaseConfig.isConfigured, isTrue);
      await expectLater(
        Future<void>.sync(
          () => CustomFieldOptions.instance.load(
            'obgyn_clinic',
            reportErrors: true,
          ),
        ),
        throwsA(isA<Object>()),
      );
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      ClinicPatient? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<ClinicPatient>(
                    MaterialPageRoute(
                      builder: (_) => const ObgynPatientFormPage(),
                    ),
                  );
                },
                child: const Text('Open form'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'الاسم *'),
        'Patient',
      );
      final warning = find.text('تعذر تحميل الاقتراحات المحفوظة.');
      await tester.scrollUntilVisible(
        warning,
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(warning, findsOneWidget);
      final drugs = find.widgetWithText(TextFormField, 'التاريخ الدوائي');
      await tester.ensureVisible(drugs);
      await tester.enterText(drugs, 'Example medicine');
      await tester.tap(find.text('حفظ ملف المريضة'));
      await tester.pumpAndSettle();
      expect(result, isNull);
      expect(find.textContaining('تعذر حفظ بعض الاقتراحات'), findsOneWidget);
      expect(find.byType(ObgynPatientFormPage), findsOneWidget);
    },
    skip: !SurgerySupabaseConfig.isConfigured,
  );

  testWidgets('guest history works without an initialized backend', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ClinicPatient? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                result = await Navigator.of(context).push<ClinicPatient>(
                  MaterialPageRoute(
                    builder: (_) => const ObgynPatientFormPage(isGuest: true),
                  ),
                );
              },
              child: const Text('Open guest form'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open guest form'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'الاسم *'),
      'Guest patient',
    );
    final drugs = find.widgetWithText(TextFormField, 'التاريخ الدوائي');
    await tester.scrollUntilVisible(
      drugs,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(drugs);
    await tester.enterText(drugs, 'Guest medicine');
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pumpAndSettle();
    expect(result?.drugHistory, 'Guest medicine');
    expect(
      CustomFieldOptions.instance.of(
        'obgyn_clinic',
        'obgyn_drug_history',
        guest: true,
      ),
      contains('Guest medicine'),
    );
  });
}

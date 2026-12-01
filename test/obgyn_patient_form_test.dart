import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/obgyn_patient_form_page.dart';

void main() {
  test('OB/GYN patient data round-trips through Supabase columns', () {
    final patient = ClinicPatient(
      name: 'Salma Ahmed',
      age: '31',
      phone: '01012345678',
      bloodGroup: 'A+',
      visitType: 'Antenatal',
      complaint: 'Routine antenatal follow-up',
      gravida: 2,
      para: 1,
      abortions: 0,
      pregnant: true,
      lmp: DateTime(2026, 10, 1),
      bp: '120/80',
      weight: '64',
      hemoglobin: '12',
      history: const ['Diabetes'],
      drugHistory: 'Iron supplement',
      operativeHistory: 'Previous C-section',
      notes: 'Follow-up in four weeks',
    );
    final restored = ClinicPatient.fromJson({
      ...patient.toJson(),
      'id': 'patient-id',
      'created_at': '2026-11-29T10:00:00Z',
    });

    expect(restored.id, 'patient-id');
    expect(restored.name, patient.name);
    expect(restored.visitType, patient.visitType);
    expect(restored.complaint, patient.complaint);
    expect(restored.gravida, 2);
    expect(restored.lmp, DateTime(2026, 10, 1));
    expect(restored.history, ['Diabetes']);
    expect(restored.drugHistory, patient.drugHistory);
    expect(restored.operativeHistory, patient.operativeHistory);
    expect(restored.notes, patient.notes);
  });

  testWidgets(
    'obstetrics complaints follow visit reason and accept manual text',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      ClinicPatient? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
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
        ),
      );

      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Salma Ahmed');
      await tester.ensureVisible(find.text('كشف نساء'));
      await tester.tap(find.text('كشف نساء'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('complaint-1-none')),
      );
      await tester.tap(find.byKey(const ValueKey('complaint-1-none')));
      await tester.pumpAndSettle();
      expect(find.text('ألم في الحوض'), findsOneWidget);
      expect(find.text('قلة حركة الجنين'), findsNothing);

      await tester.ensureVisible(find.text('كتابة شكوى يدويًا'));
      await tester.tap(find.text('كتابة شكوى يدويًا'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(TextFormField, 'اكتب الشكوى'),
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'اكتب الشكوى'),
        'Unlisted complaint',
      );
      final systolicField = find.widgetWithText(TextFormField, 'الانقباضي');
      await tester.ensureVisible(systolicField);
      await tester.enterText(systolicField, '120');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'الانبساطي'),
        '80',
      );
      final drugHistoryField = find.widgetWithText(
        TextFormField,
        'التاريخ الدوائي',
      );
      await tester.ensureVisible(drugHistoryField);
      await tester.enterText(drugHistoryField, 'Iron supplement');
      final operativeHistoryField = find.widgetWithText(
        TextFormField,
        'التاريخ الجراحي',
      );
      await tester.ensureVisible(operativeHistoryField);
      await tester.enterText(operativeHistoryField, 'Previous C-section');
      await tester.ensureVisible(find.text('حفظ ملف المريضة'));
      await tester.tap(find.text('حفظ ملف المريضة'));
      await tester.pumpAndSettle();

      expect(result?.name, 'Salma Ahmed');
      expect(result?.complaint, 'Unlisted complaint');
      expect(result?.bp, '120/80');
      expect(result?.drugHistory, 'Iron supplement');
      expect(result?.operativeHistory, 'Previous C-section');
    },
  );

  testWidgets(
    'pregnancy reveals the antenatal card and fills the first visit',
    (tester) async {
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
      await tester.enterText(find.byType(TextFormField).first, 'Salma Ahmed');

      expect(find.text('متابعة الحمل'), findsNothing);
      await tester.ensureVisible(find.text('حامل حالياً'));
      await tester.tap(find.text('حامل حالياً'));
      await tester.pumpAndSettle();
      expect(find.text('متابعة الحمل'), findsOneWidget);

      final fundal = find.widgetWithText(TextFormField, 'ارتفاع الرحم (سم)');
      await tester.ensureVisible(fundal);
      await tester.enterText(fundal, '22');
      await tester.ensureVisible(find.text('حفظ ملف المريضة'));
      await tester.tap(find.text('حفظ ملف المريضة'));
      await tester.pumpAndSettle();

      expect(result?.pregnant, isTrue);
      expect(result?.intake?.visit?.fundalHeight, 22);
      expect(result?.intake?.scan, isNull);
    },
  );

  testWidgets('history items and drugs are remembered as suggestions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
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
      'Dina',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'العنوان'),
      'Cairo',
    );

    await tester.ensureVisible(find.byTooltip('إضافة عنصر جديد'));
    await tester.tap(find.byTooltip('إضافة عنصر جديد'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'فقر دم منجلي');
    await tester.tap(find.text('إضافة').last);
    await tester.pumpAndSettle();
    expect(find.text('فقر دم منجلي'), findsOneWidget);

    final drugs = find.widgetWithText(TextFormField, 'التاريخ الدوائي');
    await tester.ensureVisible(drugs);
    await tester.enterText(drugs, 'Folic acid, Ferrous sulfate');
    await tester.ensureVisible(find.text('حفظ ملف المريضة'));
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pumpAndSettle();

    expect(result?.address, 'Cairo');
    expect(result?.history, contains('فقر دم منجلي'));
    expect(result?.drugHistory, 'Folic acid, Ferrous sulfate');

    // A new form suggests what was typed before.
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    final newDrugs = find.widgetWithText(TextFormField, 'التاريخ الدوائي');
    await tester.ensureVisible(newDrugs);
    await tester.enterText(newDrugs, 'Folic acid, fer');
    await tester.pumpAndSettle();
    expect(find.text('Ferrous sulfate'), findsOneWidget);
    await tester.tap(find.text('Ferrous sulfate'));
    await tester.pumpAndSettle();
    expect(find.text('Folic acid, Ferrous sulfate، '), findsOneWidget);
  });

  testWidgets('a new complaint is added to the visit-specific list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ClinicPatient? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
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
      ),
    );

    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Salma Ahmed');
    await tester.ensureVisible(find.text('كشف نساء'));
    await tester.tap(find.text('كشف نساء'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('complaint-1-none')));
    await tester.tap(find.byKey(const ValueKey('complaint-1-none')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('إضافة شكوى جديدة'));
    await tester.tap(find.text('إضافة شكوى جديدة'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Chronic pelvic pain');
    await tester.tap(find.text('إضافة').last);
    await tester.pumpAndSettle();
    expect(find.text('Chronic pelvic pain'), findsOneWidget);

    await tester.ensureVisible(find.text('حفظ ملف المريضة'));
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pumpAndSettle();
    expect(result?.complaint, 'Chronic pelvic pain');

    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('كشف نساء'));
    await tester.tap(find.text('كشف نساء'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('complaint-1-none')));
    await tester.tap(find.byKey(const ValueKey('complaint-1-none')));
    await tester.pumpAndSettle();
    expect(find.text('Chronic pelvic pain'), findsOneWidget);
  });
}

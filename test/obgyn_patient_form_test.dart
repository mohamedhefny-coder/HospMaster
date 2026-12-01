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
      expect(find.text('Pelvic pain'), findsOneWidget);
      expect(find.text('Reduced fetal movement'), findsNothing);

      await tester.ensureVisible(find.text('Enter a complaint manually'));
      await tester.tap(find.text('Enter a complaint manually'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(TextFormField, 'Enter complaint'),
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter complaint'),
        'Unlisted complaint',
      );
      final bloodPressureField = find.widgetWithText(
        TextFormField,
        'Blood pressure (systolic/diastolic)',
      );
      await tester.ensureVisible(bloodPressureField);
      await tester.enterText(bloodPressureField, '120/80');
      final drugHistoryField = find.widgetWithText(
        TextFormField,
        'Drug history',
      );
      await tester.ensureVisible(drugHistoryField);
      await tester.enterText(drugHistoryField, 'Iron supplement');
      final operativeHistoryField = find.widgetWithText(
        TextFormField,
        'Operative history',
      );
      await tester.ensureVisible(operativeHistoryField);
      await tester.enterText(operativeHistoryField, 'Previous C-section');
      await tester.tap(find.text('Save patient file'));
      await tester.pumpAndSettle();

      expect(result?.name, 'Salma Ahmed');
      expect(result?.complaint, 'Unlisted complaint');
      expect(result?.bp, '120/80');
      expect(result?.drugHistory, 'Iron supplement');
      expect(result?.operativeHistory, 'Previous C-section');
    },
  );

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
    await tester.ensureVisible(find.text('Gynecology'));
    await tester.tap(find.text('Gynecology'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('complaint-1-none')));
    await tester.tap(find.byKey(const ValueKey('complaint-1-none')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add new complaint'));
    await tester.tap(find.text('Add new complaint'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Chronic pelvic pain');
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    expect(find.text('Chronic pelvic pain'), findsOneWidget);

    await tester.tap(find.text('Save patient file'));
    await tester.pumpAndSettle();
    expect(result?.complaint, 'Chronic pelvic pain');

    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Gynecology'));
    await tester.tap(find.text('Gynecology'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('complaint-1-none')));
    await tester.tap(find.byKey(const ValueKey('complaint-1-none')));
    await tester.pumpAndSettle();
    expect(find.text('Chronic pelvic pain'), findsOneWidget);
  });
}

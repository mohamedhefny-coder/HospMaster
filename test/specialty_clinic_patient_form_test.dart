import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';

void main() {
  final cases = <(SpecialtyClinicType, String, String)>[
    (
      SpecialtyClinicType.bariatricSurgery,
      'bariatric-previous-treatments',
      'محاولات إنقاص الوزن السابقة',
    ),
    (
      SpecialtyClinicType.internalMedicine,
      'internal-blood-pressure',
      'ضغط الدم (مم زئبق)',
    ),
    (
      SpecialtyClinicType.nutrition,
      'nutrition-diet-history',
      'نمط الوجبات المعتاد',
    ),
  ];

  for (final (type, key, label) in cases) {
    testWidgets('${type.name} form shows its specialty-specific fields', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: SpecialtyClinicPatientFormPage(type: type)),
      );
      await tester.pumpAndSettle();

      final field = find.byKey(Key(key));
      await tester.scrollUntilVisible(
        field,
        300,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text(label), findsOneWidget);
      expect(field, findsOneWidget);
    });
  }

  testWidgets('nutrition intake returns the entered patient and diet history', (
    tester,
  ) async {
    SpecialtyClinicPatient? savedPatient;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  savedPatient = await Navigator.of(context)
                      .push<SpecialtyClinicPatient>(
                        MaterialPageRoute(
                          builder: (_) => const SpecialtyClinicPatientFormPage(
                            type: SpecialtyClinicType.nutrition,
                          ),
                        ),
                      );
                },
                child: const Text('Open nutrition form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open nutrition form'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('specialty-patient-name')),
      'سلمى',
    );

    final dietHistory = find.byKey(const Key('nutrition-diet-history'));
    await tester.scrollUntilVisible(
      dietHistory,
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(dietHistory, 'ثلاث وجبات يومياً');
    await tester.ensureVisible(find.text('حفظ ملف المريض'));
    await tester.tap(find.text('حفظ ملف المريض'));
    await tester.pumpAndSettle();

    expect(savedPatient?.type, SpecialtyClinicType.nutrition);
    expect(savedPatient?.name, 'سلمى');
    expect(savedPatient?.dietHistory, 'ثلاث وجبات يومياً');
  });
}

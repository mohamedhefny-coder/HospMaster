import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/pediatric_patient_form_page.dart';
import 'package:hospmaster/clinic/pediatric_patient_profile_page.dart';
import 'package:hospmaster/clinic/pediatric_formula_catalog.dart';
import 'package:hospmaster/clinic/pediatric_vaccinations.dart';

void main() {
  testWidgets('pediatric WhatsApp number follows phone by default', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: PediatricPatientFormPage()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('pediatric-phone')),
      '01012345678',
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('pediatric-whatsapp')))
          .controller
          ?.text,
      '01012345678',
    );

    await tester.enterText(
      find.byKey(const Key('pediatric-whatsapp')),
      '01111111111',
    );
    await tester.pump();
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const Key('pediatric-same-whatsapp')),
          )
          .value,
      isFalse,
    );
  });

  test(
    'formula suggestions use age and clinical concern without prescribing',
    () {
      final options = formulaOptionsFor(
        ageMonths: 4,
        complaint: 'قيء وارتجاع',
        diagnosis: 'GERD',
      );
      expect(options.first.tags, contains('reflux'));
      expect(options.every((option) => option.minMonths <= 4), isTrue);
    },
  );

  test('vaccine due date follows the recorded birth date', () {
    expect(vaccineDueDate(DateTime(2026, 1, 31), 6), DateTime(2026, 7, 31));
  });

  testWidgets(
    'pediatric profile shows filled sections and hides empty fields',
    (tester) async {
      var editPressed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: PediatricPatientProfilePage(
            patient: PediatricPatient(
              name: 'ليان',
              birthDate: DateTime.now().subtract(const Duration(days: 400)),
              diagnosis: 'التهاب رئوي',
              reasons: const ['Cough'],
            ),
            isArabic: true,
            onEdit: () => editPressed = true,
          ),
        ),
      );

      expect(find.text('ليان'), findsWidgets);
      expect(find.text('التهاب رئوي'), findsWidgets);
      expect(find.text('التواصل'), findsNothing);
      await tester.tap(find.byTooltip('تعديل الملف'));
      expect(editPressed, isTrue);
    },
  );

  testWidgets(
    'pediatric growth tab renders advanced charts and comparison model',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PediatricPatientProfilePage(
            patient: PediatricPatient(
              name: 'يوسف',
              isBoy: true,
              birthDate: DateTime.now().subtract(const Duration(days: 365)),
              weight: '9.5',
              height: '74',
              headCircumference: '46',
            ),
            isArabic: true,
          ),
        ),
      );

      await tester.tap(find.text('النمو'));
      await tester.pumpAndSettle();
      expect(find.text('المنحنيات السريرية'), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await tester.drag(find.byType(ListView).last, const Offset(0, -500));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('مجسم مقارنة النمو'));
      await tester.pumpAndSettle();
      expect(find.text('طفلك'), findsOneWidget);
      expect(find.text('المرجع العمري'), findsOneWidget);
    },
  );

  testWidgets(
    'pediatric intake captures safety details without assuming vaccines are complete',
    (tester) async {
      PediatricPatient? savedPatient;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    savedPatient = await Navigator.of(context)
                        .push<PediatricPatient>(
                          MaterialPageRoute(
                            builder: (_) => const PediatricPatientFormPage(),
                          ),
                        );
                  },
                  child: const Text('Open pediatric form'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open pediatric form'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'ليان');
      await tester.tap(find.text('بنت · Girl'));

      Future<void> reveal(Finder finder) async {
        for (var attempt = 0; attempt < 8; attempt++) {
          if (finder.evaluate().isNotEmpty) {
            await tester.ensureVisible(finder);
            await tester.pumpAndSettle();
            return;
          }
          await tester.drag(find.byType(ListView), const Offset(0, -500));
          await tester.pumpAndSettle();
        }
        expect(finder, findsOneWidget);
      }

      final allergyField = find.byKey(const Key('pediatric-allergies'));
      await reveal(allergyField);
      await tester.enterText(allergyField, 'حساسية دواء');

      final medicationField = find.byKey(const Key('pediatric-medications'));
      await reveal(medicationField);
      await tester.enterText(medicationField, 'دواء مسجل');

      final developmentField = find.byKey(const Key('pediatric-development'));
      await reveal(developmentField);
      await tester.enterText(developmentField, 'حسب إفادة ولي الأمر');

      await tester.ensureVisible(find.text('حفظ ملف الطفل'));
      await tester.tap(find.text('حفظ ملف الطفل'));
      await tester.pumpAndSettle();

      expect(savedPatient?.name, 'ليان');
      expect(savedPatient?.allergies, 'حساسية دواء');
      expect(savedPatient?.currentMedications, 'دواء مسجل');
      expect(savedPatient?.developmentNotes, 'حسب إفادة ولي الأمر');
      expect(
        savedPatient?.vaccinationStatus,
        PediatricVaccinationStatus.unknown,
      );
    },
  );
}

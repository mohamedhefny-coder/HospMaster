import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/pediatric_patient_form_page.dart';

void main() {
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

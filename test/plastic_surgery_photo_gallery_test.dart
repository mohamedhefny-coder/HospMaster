import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/plastic_surgery_photo_gallery.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';

void main() {
  testWidgets('plastic surgery profile presents a private before/after gallery', (
    tester,
  ) async {
    final patient = SpecialtyClinicPatient(
      id: 'patient-1',
      type: SpecialtyClinicType.plasticSurgery,
      name: 'Patient',
      photoComparisons: [
        PlasticSurgeryPhotoComparison(
          id: 'comparison-1',
          createdAt: DateTime.utc(2026, 12, 9),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlasticSurgeryPhotoGallery(
              patient: patient,
              repository: ClinicPatientRepository(),
              isArabic: false,
              onPatientChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Before & after gallery'), findsOneWidget);
    expect(
      find.text(
        'Private clinical images, restricted to this clinic workspace. Obtain patient consent before capturing.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Comparison 1'), findsOneWidget);
    expect(find.text('Before'), findsOneWidget);
    expect(find.text('After'), findsOneWidget);
  });

  testWidgets('photo action stays visible until the patient file is saved', (
    tester,
  ) async {
    final patient = SpecialtyClinicPatient(
      type: SpecialtyClinicType.plasticSurgery,
      name: 'New patient',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlasticSurgeryPhotoGallery(
              patient: patient,
              repository: ClinicPatientRepository(),
              isArabic: false,
              onPatientChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Before & after gallery'), findsOneWidget);
    expect(find.text('Save file first'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/plastic_surgery_patient_profile_page.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';

void main() {
  testWidgets('plastic surgery profile shows summary, BMI and gallery', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PlasticSurgeryPatientProfilePage(
          patient: const SpecialtyClinicPatient(
            id: 'p1',
            type: SpecialtyClinicType.plasticSurgery,
            name: 'Sara',
            ageYears: '30',
            weight: '70',
            height: '170',
            smokingStatus: 'never',
            complaint: 'Rhinoplasty',
          ),
          repository: ClinicPatientRepository(),
          isArabic: false,
          onPatientChanged: (_) {},
        ),
      ),
    );

    expect(find.text('Sara'), findsOneWidget);
    expect(find.textContaining('30 Years'), findsOneWidget);
    expect(find.text('24.2'), findsOneWidget);
    expect(find.text('Rhinoplasty'), findsOneWidget);
    expect(find.text('Never'), findsOneWidget);
  });
}

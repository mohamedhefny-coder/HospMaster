import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/pediatric_patient_form_page.dart';
import 'package:hospmaster/clinic/pediatric_vaccinations.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';

void main() {
  test('clinic storage explains the broken workspace trigger migration', () {
    expect(
      describeClinicPatientStorageError(
        'No approved workspace for service service',
      ),
      contains('20261211_fix_clinic_patient_workspace.sql'),
    );
  });

  test('pediatric patient data survives the local record JSON shape', () {
    final patient = PediatricPatient(
      id: 'pediatric-1',
      name: 'Child',
      isBoy: false,
      whatsapp: '01000000001',
      diagnosis: 'Upper respiratory infection',
      completedVaccinationIds: const ['bcg-birth', 'hepb-birth'],
      familyHistory: 'Asthma',
      medicalHistoryDetails: 'Previous pneumonia',
      geneticHistory: 'Beta thalassemia trait',
      surgicalHistory: 'Tonsillectomy',
      formulaFeeding: 'Standard infant formula, 60 ml',
      followUpDate: DateTime(2027, 1, 15),
      visits: [
        PediatricVisitRecord(
          date: DateTime(2026, 12, 10),
          complaint: 'Cough',
          diagnosis: 'Upper respiratory infection',
          weight: '8.5',
          temperature: '37.2',
        ),
      ],
      measurements: [
        PediatricMeasurementRecord(
          date: DateTime(2026, 12, 10),
          weight: '8.5',
          height: '72',
          temperature: '37.2',
        ),
      ],
      additionalVaccinations: const [
        PediatricAdditionalVaccination(
          name: 'Influenza',
          when: '12 months',
          taken: true,
        ),
      ],
      reasons: const ['Fever'],
      vaccinationStatus: PediatricVaccinationStatus.needsReview,
      notes: 'Follow up',
    );

    final restored = PediatricPatient.fromJson({
      'id': patient.id,
      'patient_name': patient.name,
      'service': 'pediatrics_clinic',
      'details': patient.toJson(),
      'created_at': '2026-12-09T00:00:00Z',
    });

    expect(restored.id, patient.id);
    expect(restored.name, patient.name);
    expect(restored.isBoy, isFalse);
    expect(restored.reasons, patient.reasons);
    expect(restored.vaccinationStatus, patient.vaccinationStatus);
    expect(restored.notes, patient.notes);
    expect(restored.whatsapp, '01000000001');
    expect(restored.diagnosis, 'Upper respiratory infection');
    expect(restored.completedVaccinationIds, ['bcg-birth', 'hepb-birth']);
    expect(restored.additionalVaccinations.single.name, 'Influenza');
    expect(restored.additionalVaccinations.single.taken, isTrue);
    expect(restored.familyHistory, 'Asthma');
    expect(restored.medicalHistoryDetails, 'Previous pneumonia');
    expect(restored.geneticHistory, 'Beta thalassemia trait');
    expect(restored.surgicalHistory, 'Tonsillectomy');
    expect(restored.formulaFeeding, 'Standard infant formula, 60 ml');
    expect(restored.followUpDate, DateTime(2027, 1, 15));
    expect(restored.visits.single.diagnosis, 'Upper respiratory infection');
    expect(restored.visits.single.temperature, '37.2');
    expect(restored.measurements.single.weight, '8.5');
    expect(restored.measurements.single.temperature, '37.2');
  });

  test('specialty patient data retains its clinic type and assessment', () {
    final patient = SpecialtyClinicPatient(
      id: 'specialty-1',
      type: SpecialtyClinicType.nutrition,
      name: 'Patient',
      conditions: const ['Diabetes'],
      dietHistory: 'Three meals',
      plan: 'Review in one month',
    );

    final restored = SpecialtyClinicPatient.fromJson({
      'id': patient.id,
      'patient_name': patient.name,
      'service': 'nutrition_clinic',
      'details': patient.toJson(),
      'created_at': '2026-12-09T00:00:00Z',
    });

    expect(restored.id, patient.id);
    expect(restored.type, patient.type);
    expect(restored.conditions, patient.conditions);
    expect(restored.dietHistory, patient.dietHistory);
    expect(restored.plan, patient.plan);
  });

  test('new specialty clinic records restore their service type', () {
    const services = {
      SpecialtyClinicType.plasticSurgery: 'plastic_surgery_clinic',
      SpecialtyClinicType.cardiovascular: 'cardiovascular_clinic',
      SpecialtyClinicType.dermatology: 'dermatology_clinic',
      SpecialtyClinicType.neurosurgery: 'neurosurgery_clinic',
    };

    for (final entry in services.entries) {
      final restored = SpecialtyClinicPatient.fromJson({
        'patient_name': 'Patient',
        'service': entry.value,
        'details': const {'complaint': 'Follow-up'},
      });

      expect(restored.type, entry.key);
      expect(restored.complaint, 'Follow-up');
    }
  });

  test('plastic surgery details and BMI survive offline serialization', () {
    final patient = SpecialtyClinicPatient(
      type: SpecialtyClinicType.plasticSurgery,
      name: 'Patient',
      age: '34',
      ageYears: '34',
      ageMonths: '2',
      ageDays: '5',
      phone: '01000000000',
      whatsapp: '01111111111',
      address: 'Cairo',
      weight: '72',
      height: '180',
      waist: '82',
      hipCircumference: '98',
      bloodPressure: '120/80',
      medicalHistoryFlags: const ['Diabetes', 'Blood thinner use'],
      medicalHistory: 'No other concerns',
      previousSurgeries: 'Appendectomy, 2019',
      anesthesiaHistory: 'Nausea after anesthesia',
      smokingStatus: 'former',
      photoComparisons: [
        PlasticSurgeryPhotoComparison(
          id: 'comparison-1',
          createdAt: DateTime.utc(2026, 12, 9),
          beforeImagePath: 'workspaces/ws/patient/comparison-1/before.jpg',
          afterImagePath: 'workspaces/ws/patient/comparison-1/after.jpg',
        ),
      ],
    );

    final restored = SpecialtyClinicPatient.fromJson({
      'patient_name': patient.name,
      'service': 'plastic_surgery_clinic',
      'details': patient.toJson(),
    });

    expect(restored.age, '34');
    expect(restored.ageYears, '34');
    expect(restored.ageMonths, '2');
    expect(restored.ageDays, '5');
    expect(restored.formattedAge, '34 Years, 2 Months, 5 Days');
    expect(restored.phone, '01000000000');
    expect(restored.whatsapp, '01111111111');
    expect(restored.address, 'Cairo');
    expect(restored.hipCircumference, '98');
    expect(restored.medicalHistoryFlags, ['Diabetes', 'Blood thinner use']);
    expect(restored.medicalHistory, 'No other concerns');
    expect(restored.previousSurgeries, 'Appendectomy, 2019');
    expect(restored.anesthesiaHistory, 'Nausea after anesthesia');
    expect(restored.smokingStatus, 'former');
    expect(restored.bmi, closeTo(22.22, 0.01));
    expect(restored.photoComparisons, hasLength(1));
    expect(
      restored.photoComparisons.single.beforeImagePath,
      'workspaces/ws/patient/comparison-1/before.jpg',
    );
    expect(
      restored.photoComparisons.single.afterImagePath,
      'workspaces/ws/patient/comparison-1/after.jpg',
    );
    expect(
      SpecialtyClinicPatient(
        type: SpecialtyClinicType.plasticSurgery,
        name: 'Patient',
        weight: '72',
        height: '0',
      ).bmi,
      isNull,
    );
  });
}

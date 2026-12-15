import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/advanced_pediatric_growth_charts.dart';
import 'package:hospmaster/clinic/pediatric_patient_form_page.dart';
import 'package:hospmaster/clinic/pediatric_patient_profile_dashboard.dart';
import 'package:hospmaster/clinic/pediatric_vaccinations.dart';

void main() {
  test('due vaccine helper excludes completed doses', () {
    final due = dueWhoVaccineDoses(
      ageMonths: 12,
      completedIds: const {'bcg-birth', 'hepb-birth'},
    );

    expect(due, isNotEmpty);
    expect(due.map((dose) => dose.id), isNot(contains('bcg-birth')));
    expect(due.last.ageSort, lessThanOrEqualTo(12));
  });

  testWidgets('profile exposes overdue vaccines in the vaccine tab', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final patient = PediatricPatient(
      name: 'Youssef',
      birthDate: DateTime(now.year - 1, now.month, now.day),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PediatricPatientProfileDashboard(
          patient: patient,
          isArabic: false,
        ),
      ),
    );

    await tester.tap(find.text('Vaccines'));
    await tester.pumpAndSettle();

    expect(find.text('Vaccines due now'), findsOneWidget);
    expect(find.textContaining('doses based on the child age'), findsOneWidget);
    expect(find.textContaining('BCG'), findsWidgets);
  });

  testWidgets('visit measurements become chart points and layered model', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final birthDate = DateTime(now.year - 1, now.month, now.day);
    final patient = PediatricPatient(
      name: 'Lina',
      isBoy: false,
      birthDate: birthDate,
      measurements: [
        PediatricMeasurementRecord(
          date: birthDate.add(const Duration(days: 180)),
          weight: '7.5',
          height: '67',
          headCircumference: '43',
        ),
      ],
      visits: [
        PediatricVisitRecord(
          date: birthDate.add(const Duration(days: 270)),
          weight: '8.8',
          height: '72',
          headCircumference: '44',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PediatricPatientProfileDashboard(
          patient: patient,
          isArabic: false,
        ),
      ),
    );

    await tester.tap(find.text('Growth'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('pediatric-growth-curve-weight-2')),
      findsOneWidget,
    );

    final modelTitle = find.text('Child and reference model');
    await tester.ensureVisible(modelTitle);
    await tester.tap(modelTitle);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('pediatric-growth-layered-model')),
      findsOneWidget,
    );
    expect(find.text('Your child'), findsOneWidget);
    expect(find.text('Age P50 reference'), findsOneWidget);
  });

  testWidgets('measurement-only edit creates a visit record', (tester) async {
    tester.view.physicalSize = const Size(1000, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    PediatricPatient? saved;
    final patient = PediatricPatient(
      name: 'Omar',
      birthDate: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                saved = await Navigator.of(context).push<PediatricPatient>(
                  MaterialPageRoute(
                    builder: (_) => PediatricPatientFormPage(
                      patient: patient,
                      isArabic: false,
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final weightField = find.ancestor(
      of: find.text('Weight'),
      matching: find.byType(TextFormField),
    );
    expect(weightField, findsOneWidget);
    await tester.ensureVisible(weightField);
    await tester.enterText(weightField, '8.4');
    await tester.tap(find.text('Save child file'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.measurements.single.weight, '8.4');
    expect(saved!.visits.single.weight, '8.4');
  });

  testWidgets('new visit form keeps history and clears current visit fields', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    PediatricPatient? saved;
    final previousVisit = PediatricVisitRecord(
      date: DateTime(2026, 1, 10),
      complaint: 'Old cough',
      diagnosis: 'Old diagnosis',
      weight: '7.2',
    );
    final patient = PediatricPatient(
      name: 'Omar',
      birthDate: DateTime(2025, 10, 1),
      complaint: 'Old cough',
      diagnosis: 'Old diagnosis',
      weight: '7.2',
      visits: [previousVisit],
      measurements: [
        PediatricMeasurementRecord(
          date: previousVisit.date,
          weight: previousVisit.weight,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                saved = await Navigator.of(context).push<PediatricPatient>(
                  MaterialPageRoute(
                    builder: (_) => PediatricPatientFormPage(
                      patient: patient,
                      isArabic: false,
                      newVisit: true,
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Record new visit'), findsOneWidget);
    expect(find.text('Old cough'), findsNothing);
    expect(find.text('Old diagnosis'), findsNothing);

    final complaint = find.ancestor(
      of: find.text('Complaint details'),
      matching: find.byType(TextFormField),
    );
    final temperature = find.ancestor(
      of: find.text('Temperature'),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(complaint, 'New fever');
    await tester.enterText(temperature, '38.5');
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.visits, hasLength(2));
    expect(saved!.visits.last.complaint, 'New fever');
    expect(saved!.visits.last.temperature, '38.5');
    expect(saved!.measurements, hasLength(2));
  });

  testWidgets('overview shows care history without measurements or vaccines', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final patient = PediatricPatient(
      name: 'Mariam',
      isBoy: false,
      birthDate: DateTime(2025, 1, 1),
      phone: '01000000000',
      whatsapp: '01000000000',
      temperature: '38.6',
      birthType: 'C-section',
      feeding: 'Formula',
      formulaFeeding: 'Comfort formula',
      familyHistory: 'Asthma',
      geneticHistory: 'Thalassemia',
      medicalHistoryDetails: 'Previous admission',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PediatricPatientProfileDashboard(
          patient: patient,
          isArabic: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Complete care profile'), findsOneWidget);
    expect(find.text('Birth'), findsOneWidget);
    expect(find.text('Feeding'), findsWidgets);
    expect(find.text('Development'), findsOneWidget);
    expect(find.text('Background'), findsOneWidget);
    expect(find.text('Medical & genetic background'), findsOneWidget);
    expect(find.text('Birth & feeding'), findsOneWidget);
    expect(find.text('Measurement alert'), findsNothing);
    expect(find.text('Vaccines complete'), findsNothing);
    expect(find.text('38.6 °C'), findsNothing);
    expect(find.text('Contact'), findsNothing);
    expect(find.text('01000000000'), findsNothing);
  });

  testWidgets('history tab adds a visit and shows visit measurements chart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var newVisitTapped = false;
    final patient = PediatricPatient(
      name: 'Adam',
      birthDate: DateTime(2025, 1, 1),
      visits: [
        PediatricVisitRecord(
          date: DateTime(2026, 10, 1),
          complaint: 'Fever',
          diagnosis: 'Viral infection',
          weight: '8.5',
          height: '72',
          headCircumference: '44',
          temperature: '38.2',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PediatricPatientProfileDashboard(
          patient: patient,
          isArabic: false,
          onNewVisit: () => newVisitTapped = true,
        ),
      ),
    );

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('pediatric-new-visit')));
    expect(newVisitTapped, isTrue);
    expect(find.text('Readings on the curve'), findsNothing);
    expect(find.byType(AdvancedPediatricGrowthCharts), findsNothing);
    expect(find.text('Measurement history'), findsOneWidget);
    expect(find.text('8.5'), findsOneWidget);
  });

  testWidgets('additional vaccine can be added with a reminder date', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    PediatricAdditionalVaccination? added;
    await tester.pumpWidget(
      MaterialApp(
        home: PediatricPatientProfileDashboard(
          patient: PediatricPatient(
            name: 'Adam',
            birthDate: DateTime(2025, 1, 1),
            additionalVaccinations: [
              PediatricAdditionalVaccination(
                name: 'Hepatitis A',
                reminderDate: DateTime.now().add(const Duration(days: 14)),
              ),
            ],
          ),
          isArabic: false,
          onAddAdditionalVaccination: (value) => added = value,
        ),
      ),
    );

    await tester.tap(find.text('Vaccines'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Additional'));
    await tester.pumpAndSettle();
    expect(find.text('Next additional vaccine'), findsOneWidget);
    expect(find.text('Hepatitis A'), findsWidgets);
    await tester.tap(find.byKey(const Key('add-additional-vaccine')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Vaccine name *'),
      'Influenza',
    );
    await tester.tap(find.text('Vaccine completed'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    expect(added, isNotNull);
    expect(added!.name, 'Influenza');
    expect(added!.taken, isTrue);

    final restored = PediatricAdditionalVaccination.fromJson(
      added!
          .copyWith(reminderDate: DateTime.now().add(const Duration(days: 21)))
          .toJson(),
    );
    expect(restored.reminderDate, isNotNull);
  });

  testWidgets('history fields support common custom and suggested items', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    PediatricPatient? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                saved = await Navigator.of(context).push<PediatricPatient>(
                  MaterialPageRoute(
                    builder: (_) => PediatricPatientFormPage(
                      isArabic: false,
                      patient: PediatricPatient(
                        name: 'Salma',
                        isBoy: false,
                        birthDate: DateTime(2024, 1, 1),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final medicalPicker = find.byKey(
      const ValueKey('history-picker-pediatric_medical_history'),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
    await tester.pumpAndSettle();
    await tester.ensureVisible(medicalPicker);
    await tester.tap(medicalPicker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asthma'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    final surgicalField = find.ancestor(
      of: find.text('Surgical history'),
      matching: find.byType(TextFormField),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(surgicalField);
    await tester.enterText(surgicalField, 'Ton');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tonsillectomy'));
    await tester.pump();

    await tester.ensureVisible(find.text('Save child file'));
    await tester.tap(find.text('Save child file'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.medicalHistoryDetails, contains('Asthma'));
    expect(saved!.surgicalHistory, contains('Tonsillectomy'));
  });
}

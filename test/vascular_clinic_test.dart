import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';
import 'package:hospmaster/clinic/vascular_clinic_view.dart';
import 'package:hospmaster/clinic/vascular_documents.dart';
import 'package:hospmaster/clinic/vascular_patient_profile_page.dart';
import 'package:hospmaster/main.dart';

final _saved = SpecialtyClinicPatient.fromJson({
  'id': 'patient-1',
  'patient_name': 'أحمد علي',
  'service': 'vascular_surgery_clinic',
  'created_at': '2026-01-05T10:00:00',
  'details': {
    'age_years': '55',
    'phone': '01012345678',
    'whatsapp': '01098765432',
    'address': 'المنصورة',
    'complaint':
        'تورم الطرف السفلي | البداية: مفاجئة · المسار: متزايدة ↑ · المدة: 3 شهور',
    'blood_pressure': '140/90',
    'medications': 'أسبيرين',
    'visit_type': 'exam',
    'complaint_image_paths': ['workspaces/w/p/complaint.jpg'],
  },
});

Future<SpecialtyClinicPatient?> Function() _openForm(
  WidgetTester tester, {
  required bool newVisit,
}) {
  tester.view.physicalSize = const Size(900, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SpecialtyClinicPatient? result;
  return () async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await Navigator.of(context).push(
              MaterialPageRoute<SpecialtyClinicPatient>(
                builder: (_) => SpecialtyClinicPatientFormPage(
                  type: SpecialtyClinicType.vascularSurgery,
                  patient: _saved,
                  newVisit: newVisit,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(newVisit ? 'حفظ الزيارة' : 'حفظ التعديلات'));
    await tester.pumpAndSettle();
    return result;
  };
}

void main() {
  testWidgets('vascular care plan templates can be saved and selected', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: SpecialtyClinicPatientFormPage(
          type: SpecialtyClinicType.vascularSurgery,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final plan = find.byKey(const Key('vascular-plan-field'));
    await tester.scrollUntilVisible(
      plan,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(plan, 'رفع الطرف ومراجعة الجرح بعد أسبوع');
    await tester.tap(find.byKey(const Key('vascular-plan-template-add')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('vascular-plan-template-name')),
      'متابعة الجرح',
    );
    await tester.tap(find.byKey(const Key('vascular-plan-template-confirm')));
    await tester.pumpAndSettle();

    await tester.enterText(plan, '');
    await tester.tap(find.byKey(const Key('vascular-plan-template-picker')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('vascular-plan-template-متابعة الجرح')),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextFormField>(plan).controller!.text,
      'رفع الطرف ومراجعة الجرح بعد أسبوع',
    );
  });

  test('vascular case report and prescription PDFs are generated', () async {
    final report = await buildVascularReportPdf(
      patient: _saved,
      doctorName: 'د. سامح',
      now: DateTime(2026, 12, 24),
    );
    final prescription = await buildVascularPrescriptionPdf(
      patient: _saved,
      data: const VascularPrescriptionData(
        doctorName: 'د. سامح',
        diagnosis: 'متابعة وعائية',
        advice: 'رفع الطرف والالتزام بالمراجعة',
        items: [
          VascularPrescriptionItem(
            drug: 'Aspirin 81 mg',
            dose: 'قرص يوميًا بعد الطعام',
            duration: '30 يومًا',
          ),
        ],
      ),
      now: DateTime(2026, 12, 24),
    );

    expect(String.fromCharCodes(report.take(4)), '%PDF');
    expect(report.length, greaterThan(1000));
    expect(String.fromCharCodes(prescription.take(4)), '%PDF');
    expect(prescription.length, greaterThan(1000));
  });

  testWidgets('vascular contact details appear only on the manager card', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: VascularClinicView(
              patients: [_saved],
              isArabic: true,
              title: 'عيادة جراحة الأوعية الدموية',
              canViewAccounts: true,
              onAddPatient: () {},
              onOpenPatient: (_) {},
              onEditPatient: (_) {},
              onRetry: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('كل المرضى'));
    await tester.pumpAndSettle();

    expect(find.text('01012345678'), findsOneWidget);
    expect(find.text('01098765432'), findsOneWidget);
    expect(find.text('المنصورة'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: VascularPatientProfilePage(
          patient: _saved,
          repository: ClinicPatientRepository(),
          isArabic: true,
          onEdit: (patient, {bool newVisit = false}) async => patient,
          onPatientChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('01012345678'), findsNothing);
    expect(find.text('01098765432'), findsNothing);
    expect(find.text('المنصورة'), findsNothing);
    expect(find.text('بيانات التواصل'), findsNothing);
    expect(find.byKey(const Key('vascular-report')), findsOneWidget);
    expect(find.byKey(const Key('vascular-prescription')), findsOneWidget);

    await tester.tap(find.byKey(const Key('vascular-prescription')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('vascular-rx-drug-0')),
      'Aspirin 81 mg',
    );
    await tester.enterText(
      find.byKey(const Key('vascular-rx-dose-0')),
      'قرص بعد الطعام',
    );
    final createPrescription = find.byKey(const Key('vascular-rx-create'));
    await tester.scrollUntilVisible(
      createPrescription,
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(createPrescription);
    await tester.pumpAndSettle();
    expect(find.text('حفظ / مشاركة PDF'), findsOneWidget);
  });

  testWidgets('vascular measurements are arranged in two columns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: SpecialtyClinicPatientFormPage(
          type: SpecialtyClinicType.vascularSurgery,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final pairs = [
      (
        const Key('dermatology-blood-pressure-systolic'),
        const Key('vascular-pulse'),
      ),
      (
        const Key('vascular-temperature'),
        const Key('vascular-oxygen-saturation'),
      ),
      (const Key('vascular-blood-glucose'), const Key('vascular-weight')),
      (const Key('vascular-height'), const Key('plastic-bmi-card')),
    ];
    final scrollable = find.byType(Scrollable).first;
    for (final (first, second) in pairs) {
      await tester.scrollUntilVisible(
        find.byKey(first),
        120,
        scrollable: scrollable,
      );
      await tester.scrollUntilVisible(
        find.byKey(second),
        120,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(first)).dy,
        closeTo(tester.getTopLeft(find.byKey(second)).dy, 12),
      );
    }
  });

  testWidgets('editing a vascular file keeps its data and attachments', (
    tester,
  ) async {
    final updated = (await _openForm(tester, newVisit: false)())!;

    expect(updated.id, 'patient-1');
    expect(updated.createdAt, _saved.createdAt);
    expect(updated.complaint, _saved.complaint);
    expect(updated.bloodPressure, '140/90');
    expect(updated.complaintImagePaths, _saved.complaintImagePaths);
    expect(updated.visits, hasLength(1));
    expect(updated.visits.single.date, _saved.createdAt);
  });

  testWidgets('a new vascular visit keeps the earlier visit', (tester) async {
    final updated = (await _openForm(tester, newVisit: true)())!;

    expect(updated.visits, hasLength(2));
    expect(updated.visits.first.visitType, 'follow_up');
    expect(updated.visits.first.bloodPressure, isEmpty);
    expect(updated.visits.first.medications, 'أسبيرين');
    expect(updated.visits.last.complaint, _saved.complaint);
    expect(updated.visits.last.bloodPressure, '140/90');
    expect(updated.complaintImagePaths, _saved.complaintImagePaths);
  });

  testWidgets('a picked medicine is added to the typed list', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: SpecialtyClinicPatientFormPage(
          type: SpecialtyClinicType.vascularSurgery,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = find.byKey(const Key('vascular-medications'));
    await tester.enterText(field, 'أسبيرين، وار');
    await tester.pumpAndSettle();
    await tester.tap(find.text('وارفارين'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(field).controller!.text,
      'أسبيرين، وارفارين',
    );
  });

  testWidgets('vascular manager opens a file and records another visit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: HospitalDashboard(
          isGuest: true,
          services: {HospService.vascularSurgeryClinic},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدارة العيادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عيادة جراحة الأوعية الدموية'));
    await tester.pumpAndSettle();

    for (final tab in ['زيارات اليوم', 'كل المرضى', 'الإيرادات']) {
      expect(find.text(tab), findsOneWidget);
    }

    await tester.tap(find.byKey(const ValueKey('vascular-add-patient')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('specialty-patient-name')),
      'سالم',
    );
    await tester.tap(find.text('حفظ ملف المريض'));
    await tester.pumpAndSettle();

    // Guest files have no id, so they are opened from their card.
    await tester.tap(find.text('سالم'));
    await tester.pumpAndSettle();
    expect(find.text('الزيارات: 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('vascular-new-visit')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ الزيارة'));
    await tester.pumpAndSettle();
    expect(find.text('الزيارات: 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('vascular-profile-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('specialty-patient-name')),
      'سالم محمد',
    );
    await tester.tap(find.text('حفظ التعديلات'));
    await tester.pumpAndSettle();
    expect(find.text('الزيارات: 2'), findsOneWidget);
    expect(find.text('سالم محمد'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('سالم محمد'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('vascular-tab-accounts')));
    await tester.pumpAndSettle();
    expect(find.text('عدد الزيارات'), findsOneWidget);
  });
}

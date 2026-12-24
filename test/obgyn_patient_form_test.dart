import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/clinic_contact_actions.dart';
import 'package:hospmaster/clinic/obgyn_followup_forms.dart';
import 'package:hospmaster/clinic/obgyn_documents.dart';
import 'package:hospmaster/clinic/obgyn_patient_form_page.dart';
import 'package:hospmaster/clinic/obgyn_patient_profile_page.dart';
import 'package:hospmaster/clinic/obgyn_patient_summary_card.dart';
import 'package:hospmaster/clinic/obgyn_records.dart';
import 'package:hospmaster/clinic/obgyn_patient_repository.dart';
import 'package:hospmaster/surgery/custom_field_options.dart';

void main() {
  test('OB/GYN report filename includes the patient name in Arabic', () {
    expect(
      obgynPatientReportFileName(
        'سارة أحمد / يوسف',
        now: DateTime(2026, 12, 22),
      ),
      'تقرير_حالة_سارة_أحمد_يوسف_20261222',
    );
  });

  test('OB/GYN Arabic report generates a PDF', () async {
    final bytes = await buildObgynReportPdf(
      patient: ClinicPatient(
        name: 'سارة أحمد',
        visitType: 'Gynecology',
        visitKind: 'examination',
      ),
      now: DateTime(2026, 12, 22),
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('OB/GYN patient data round-trips through Supabase columns', () {
    final patient = ClinicPatient(
      name: 'Salma Ahmed',
      age: '31',
      phone: '01012345678',
      whatsapp: '01112345678',
      bloodGroup: 'A+',
      fatherBloodGroup: 'O-',
      visitType: 'Antenatal',
      visitKind: 'follow_up',
      queueNumber: 4,
      complaint: 'Routine antenatal follow-up',
      gravida: 2,
      para: 1,
      abortions: 0,
      pregnant: true,
      lmp: DateTime(2026, 10, 1),
      bp: '120/80',
      weight: '64',
      height: '160',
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
    expect(restored.whatsappNumber, '01112345678');
    expect(restored.height, '160');
    expect(restored.bmi, closeTo(25, 0.001));
    expect(restored.withImages(['photo']).whatsappNumber, '01112345678');
    expect(restored.withImages(['photo']).height, '160');
    expect(restored.fatherBloodGroup, 'O-');
    expect(restored.visitType, patient.visitType);
    expect(restored.visitKind, 'follow_up');
    expect(restored.queueNumber, 4);
    expect(restored.toJson()['visit_kind'], 'follow_up');
    expect(restored.toJson()['queue_number'], 4);
    expect(restored.complaint, patient.complaint);
    expect(restored.gravida, 2);
    expect(restored.lmp, DateTime(2026, 10, 1));
    expect(restored.history, ['Diabetes']);
    expect(restored.drugHistory, patient.drugHistory);
    expect(restored.operativeHistory, patient.operativeHistory);
    expect(restored.notes, patient.notes);
  });

  test('next queue number uses the highest number from today only', () {
    final today = DateTime(2026, 12, 22, 10);
    final patients = [
      ClinicPatient(
        name: 'Yesterday',
        createdAt: today.subtract(const Duration(days: 1)),
        queueNumber: 30,
      ),
      ClinicPatient(
        name: 'First today',
        createdAt: DateTime(2026, 12, 22, 8),
        queueNumber: 2,
      ),
      ClinicPatient(
        name: 'Second today',
        createdAt: DateTime(2026, 12, 22, 9),
        queueNumber: 5,
      ),
    ];

    expect(nextObgynQueueNumber(patients, now: today), 6);
  });

  test('legacy patients retain contact and recorded pregnancy data', () {
    final oldPatient = ClinicPatient.fromJson({
      'patient_name': 'Patient',
      'phone': '01000000000',
      'visit_type': 'Antenatal',
      'pregnant': false,
    });
    expect(oldPatient.whatsappNumber, '01000000000');
    expect(oldPatient.pregnant, isTrue);
    expect(
      ClinicPatient.fromJson({
        'visit_type': 'Gynecology',
        'pregnant': true,
        'whatsapp': '',
        'phone': '01000000000',
      }).pregnant,
      isTrue,
    );
    expect(
      ClinicPatient.fromJson({
        'whatsapp': '',
        'phone': '01000000000',
      }).whatsappNumber,
      isEmpty,
    );
    expect(ClinicPatient(name: '', height: '0', weight: '60').bmi, isNull);
  });

  test('missing contact migration is reported explicitly', () {
    expect(
      describeObgynPatientStorageError("Could not find the 'whatsapp' column"),
      contains('20261221_obgyn_contact_height.sql'),
    );
  });

  test('missing address migration is reported explicitly', () {
    expect(
      describeObgynPatientStorageError(
        "PGRST204 Could not find the 'address' column in the schema cache",
      ),
      contains('20261202_obgyn_patient_address.sql'),
    );
  });

  test('missing visit queue migration is reported explicitly', () {
    expect(
      describeObgynPatientStorageError(
        "Could not find the 'queue_number' column",
      ),
      contains('20261224_obgyn_visit_type_queue.sql'),
    );
  });

  test('missing hemoglobin migration is reported explicitly', () {
    expect(
      describeObgynPatientStorageError(
        "PGRST204 Could not find the 'hemoglobin' column in the schema cache",
      ),
      contains('20261224_obgyn_visit_vitals_repair.sql'),
    );
  });

  testWidgets('summary and profile use the dedicated WhatsApp number', (
    tester,
  ) async {
    final patient = ClinicPatient(
      name: 'Patient',
      phone: '01000000000',
      whatsapp: '01100000000',
      height: '160',
      weight: '64',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ObgynPatientSummaryCard(patient: patient)),
      ),
    );
    var contact = tester.widget<ClinicContactButtons>(
      find.byType(ClinicContactButtons),
    );
    expect(contact.phone, '01000000000');
    expect(contact.whatsApp, '01100000000');
    await tester.pumpWidget(
      MaterialApp(home: ObgynPatientProfilePage(patient: patient)),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('صور الفحوصات الطبية · Medical examination images'),
      findsOneWidget,
    );
    contact = tester.widget<ClinicContactButtons>(
      find.byType(ClinicContactButtons),
    );
    expect(contact.whatsApp, '01100000000');
    expect(find.text('160 cm'), findsOneWidget);
    expect(find.text('25.0'), findsOneWidget);
  });

  testWidgets('patient card displays visit kind and queue number', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ObgynPatientSummaryCard(
            patient: ClinicPatient(
              name: 'Salma Ahmed',
              visitType: 'Antenatal',
              visitKind: 'follow_up',
              queueNumber: 6,
            ),
          ),
        ),
      ),
    );

    expect(find.text('الدور 6'), findsOneWidget);
    expect(find.text('متابعة · Follow-up'), findsOneWidget);
    expect(find.text('الفئة: متابعة حمل'), findsOneWidget);
  });

  test('complaint summary separates the main complaint and details', () {
    final summary = ObgynComplaintSummary.parse(
      'نزيف | Onset: تدريجية · Course: متزايدة ↑ · Duration: 3 أيام',
    );

    expect(summary.complaint, 'نزيف');
    expect(summary.details, {
      'البداية': 'تدريجية',
      'المسار': 'متزايدة ↑',
      'المدة': '3 أيام',
    });
  });

  testWidgets('complaint preview opens an organized details sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ObgynPatientProfilePage(
          patient: ClinicPatient(
            name: 'Salma Ahmed',
            visitType: 'Antenatal',
            complaint:
                'نزيف | البداية: تدريجية · المسار: متزايدة ↑ · المدة: 3 أيام',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final preview = find.text('الشكوى · اضغط لعرض التفاصيل');
    await tester.ensureVisible(preview);
    await tester.tap(preview);
    await tester.pumpAndSettle();

    expect(find.text('سبب الزيارة والشكوى'), findsOneWidget);
    expect(find.text('متابعة حمل'), findsNWidgets(2));
    expect(find.text('الشكوى الرئيسية'), findsOneWidget);
    expect(find.text('نزيف'), findsNWidgets(2));
    expect(find.text('البداية'), findsOneWidget);
    expect(find.text('المسار'), findsOneWidget);
    expect(find.text('المدة'), findsOneWidget);
    Navigator.of(tester.element(find.text('سبب الزيارة والشكوى'))).pop();
    await tester.pumpAndSettle();
  });

  test('Rh injection estimate uses both parents Rh factors', () {
    ClinicPatient patient(String mother, String father) => ClinicPatient(
      name: 'Patient',
      bloodGroup: mother,
      fatherBloodGroup: father,
    );

    expect(patient('A-', 'B+').mayNeedRhInjection, isTrue);
    expect(patient('A-', 'B-').mayNeedRhInjection, isFalse);
    expect(patient('A+', 'B+').mayNeedRhInjection, isFalse);
    expect(patient('', 'B+').mayNeedRhInjection, isNull);
  });

  testWidgets('patient card omits blood group details to stay compact', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ObgynPatientSummaryCard(
            patient: ClinicPatient(
              name: 'Salma Ahmed',
              bloodGroup: 'A-',
              fatherBloodGroup: 'B+',
            ),
          ),
        ),
      ),
    );

    expect(find.text('الأب: B+'), findsNothing);
    expect(find.text('قد تحتاج Anti-D · يلزم تقييم الطبيب'), findsNothing);
  });

  testWidgets('patient form saves the selected father blood group', (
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
      'Salma Ahmed',
    );
    await tester.ensureVisible(find.text('A-').first);
    await tester.tap(find.text('A-').first);
    await tester.ensureVisible(find.text('فصيلة دم الأب'));
    await tester.tap(find.text('B+').last);
    await tester.ensureVisible(find.text('حفظ ملف المريضة'));
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pumpAndSettle();

    expect(result?.bloodGroup, 'A-');
    expect(result?.fatherBloodGroup, 'B+');
    expect(result?.mayNeedRhInjection, isTrue);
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
      final systolic = find.byKey(const Key('obgyn-bp-systolic'));
      final diastolic = find.byKey(const Key('obgyn-bp-diastolic'));
      await tester.ensureVisible(systolic);
      await tester.enterText(systolic, '120');
      await tester.enterText(diastolic, '80');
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
      tester.view.physicalSize = const Size(900, 2000);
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

      expect(find.text('حامل حالياً'), findsNothing);
      expect(find.text('متابعة الحمل'), findsOneWidget);
      await tester.ensureVisible(find.text('كشف نساء'));
      await tester.tap(find.text('كشف نساء'));
      await tester.pumpAndSettle();
      expect(find.text('متابعة الحمل'), findsNothing);
      await tester.ensureVisible(find.text('متابعة حمل'));
      await tester.tap(find.text('متابعة حمل'));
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

  testWidgets('saves independent WhatsApp, split BP and BMI from height', (
    tester,
  ) async {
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
    await tester.enterText(
      find.widgetWithText(TextFormField, 'الاسم *'),
      'Salma',
    );
    final phone = find.widgetWithText(TextFormField, 'رقم الهاتف');
    final whatsapp = find.widgetWithText(TextFormField, 'رقم واتساب');
    await tester.enterText(phone, '01012345678');
    expect(
      tester.widget<TextFormField>(whatsapp).controller!.text,
      '01012345678',
    );
    await tester.tap(find.byKey(const Key('obgyn-same-whatsapp')));
    await tester.enterText(whatsapp, '01112345678');
    await tester.enterText(phone, '01212345678');
    expect(
      tester.widget<TextFormField>(whatsapp).controller!.text,
      '01112345678',
    );
    await tester.tap(find.byKey(const Key('obgyn-same-whatsapp')));
    expect(
      tester.widget<TextFormField>(whatsapp).controller!.text,
      '01212345678',
    );
    await tester.tap(find.byKey(const Key('obgyn-same-whatsapp')));
    await tester.enterText(whatsapp, '01112345678');

    await tester.ensureVisible(find.text('كشف نساء'));
    await tester.tap(find.text('كشف نساء'));
    await tester.pumpAndSettle();
    final systolic = find.byKey(const Key('obgyn-bp-systolic'));
    final diastolic = find.byKey(const Key('obgyn-bp-diastolic'));
    await tester.ensureVisible(systolic);
    await tester.enterText(systolic, '120');
    await tester.ensureVisible(find.text('حفظ ملف المريضة'));
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pump();
    expect(result, isNull);
    expect(find.text('اكتب الضغط بالشكل 120/80'), findsOneWidget);
    await tester.ensureVisible(diastolic);
    await tester.enterText(diastolic, '80');
    final weight = find.widgetWithText(TextFormField, 'الوزن (كجم)');
    final height = find.widgetWithText(TextFormField, 'الطول (سم)');
    await tester.ensureVisible(weight);
    await tester.enterText(weight, '65');
    await tester.enterText(height, '0');
    await tester.ensureVisible(find.text('حفظ ملف المريضة'));
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pump();
    expect(result, isNull);
    expect(find.text('أدخل الطول برقم أكبر من صفر'), findsOneWidget);
    await tester.ensureVisible(height);
    await tester.enterText(height, '170');
    await tester.pumpAndSettle();
    expect(find.textContaining('22.5'), findsOneWidget);

    await tester.ensureVisible(find.text('حفظ ملف المريضة'));
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pumpAndSettle();
    expect(result?.phone, '01212345678');
    expect(result?.whatsappNumber, '01112345678');
    expect(result?.visitType, 'Gynecology');
    expect(result?.pregnant, isFalse);
    expect(result?.bp, '120/80');
    expect(result?.intake?.visit?.bp, '120/80');
    expect(result?.height, '170');
    expect(result?.bmi, closeTo(22.491, 0.001));
  });

  testWidgets(
    'surgical operations can be added and selected for later patients',
    (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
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
                      builder: (_) => const ObgynPatientFormPage(isGuest: true),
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
      final picker = find.byKey(const ValueKey('obgyn-operative-picker-0'));
      await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
      await tester.pumpAndSettle();
      await tester.ensureVisible(picker);
      await tester.tap(picker);
      await tester.pumpAndSettle();
      expect(find.text('استئصال كيس المبيض'), findsOneWidget);
      await tester.tap(find.text('استئصال كيس المبيض'));
      await tester.pumpAndSettle();

      final addOperation = find.byKey(const ValueKey('obgyn-operative-add'));
      await tester.ensureVisible(addOperation);
      await tester.tap(addOperation);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'اسم العملية'),
        'Example surgery',
      );
      await tester.tap(find.text('إضافة').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('حفظ ملف المريضة'));
      await tester.tap(find.text('حفظ ملف المريضة'));
      await tester.pumpAndSettle();
      expect(result?.operativeHistory, 'استئصال كيس المبيض، Example surgery');

      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();
      final newPicker = find.byKey(const ValueKey('obgyn-operative-picker-0'));
      await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
      await tester.pumpAndSettle();
      await tester.ensureVisible(newPicker);
      await tester.tap(newPicker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Example surgery').last);
      await tester.pumpAndSettle();
      expect(find.text('Example surgery'), findsOneWidget);
    },
  );

  testWidgets('all matching drug suggestions remain reachable', (tester) async {
    for (var index = 1; index <= 8; index++) {
      await CustomFieldOptions.instance.add(
        'obgyn_clinic',
        'obgyn_drug_history',
        'UniqueMedicine$index',
        guest: true,
      );
    }
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: ObgynPatientFormPage(isGuest: true)),
    );
    await tester.pumpAndSettle();
    final drugs = find.widgetWithText(TextFormField, 'التاريخ الدوائي');
    await tester.scrollUntilVisible(
      drugs,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(drugs);
    await tester.enterText(drugs, 'UniqueMedicine');
    await tester.pumpAndSettle();
    expect(find.text('UniqueMedicine1'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('UniqueMedicine8'), findsOneWidget);
  });

  testWidgets('follow-up visit stores both blood pressure readings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ObgynVisit? visit;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                visit = await showObgynVisitSheet(
                  context,
                  patient: ClinicPatient(id: 'patient', name: 'Salma'),
                );
              },
              child: const Text('Open visit'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open visit'));
    await tester.pumpAndSettle();
    final systolic = find.byKey(const Key('obgyn-visit-bp-systolic'));
    final diastolic = find.byKey(const Key('obgyn-visit-bp-diastolic'));
    await tester.ensureVisible(systolic);
    await tester.enterText(systolic, '118');
    await tester.enterText(diastolic, '75');
    await tester.ensureVisible(find.text('حفظ · Save'));
    await tester.tap(find.text('حفظ · Save'));
    await tester.pumpAndSettle();
    expect(visit?.bp, '118/75');
  });

  testWidgets('split blood pressure fits a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ObgynPatientFormPage()));
    await tester.pumpAndSettle();
    final systolic = find.byKey(const Key('obgyn-bp-systolic'));
    await tester.scrollUntilVisible(
      systolic,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(systolic);
    await tester.pumpAndSettle();
    expect(systolic, findsOneWidget);
    expect(find.byKey(const Key('obgyn-bp-diastolic')), findsOneWidget);
  });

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

    await tester.scrollUntilVisible(
      find.byTooltip('إضافة عنصر جديد'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('إضافة عنصر جديد'));
    await tester.pumpAndSettle();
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
    await tester.scrollUntilVisible(
      newDrugs,
      400,
      scrollable: find.byType(Scrollable).first,
    );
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

  testWidgets('patient form saves visit kind and editable queue number', (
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
            body: FilledButton(
              onPressed: () async {
                result = await Navigator.of(context).push<ClinicPatient>(
                  MaterialPageRoute(
                    builder: (_) =>
                        const ObgynPatientFormPage(initialQueueNumber: 8),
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
    final queueField = find.byKey(const ValueKey('obgyn-queue-number'));
    expect(tester.widget<TextFormField>(queueField).controller!.text, '8');
    final visitKind = find.byKey(const ValueKey('obgyn-visit-kind'));
    expect(
      tester.widget<DropdownButtonFormField<String>>(visitKind).initialValue,
      'examination',
    );

    await tester.enterText(queueField, '17');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();

    final nameField = find.widgetWithText(TextFormField, 'الاسم *');
    await tester.ensureVisible(nameField);
    await tester.enterText(nameField, 'Salma Ahmed');
    await tester.ensureVisible(find.text('حفظ ملف المريضة'));
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pumpAndSettle();

    expect(result?.visitKind, 'examination');
    expect(result?.queueNumber, 17);
  });
}

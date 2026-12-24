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
      'internalMedicine-blood-pressure',
      'ضغط الدم (انقباضي/انبساطي)',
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

  final newClinics = <(SpecialtyClinicType, String)>[
    (SpecialtyClinicType.plasticSurgery, 'عيادة جراحة التجميل'),
    (SpecialtyClinicType.cardiovascular, 'عيادة القلب والأوعية الدموية'),
    (SpecialtyClinicType.vascularSurgery, 'عيادة جراحة الأوعية الدموية'),
    (SpecialtyClinicType.dermatology, 'عيادة الجلدية'),
    (SpecialtyClinicType.neurosurgery, 'عيادة جراحة المخ والأعصاب'),
  ];

  for (final (type, title) in newClinics) {
    testWidgets('${type.name} form uses its clinic title', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: SpecialtyClinicPatientFormPage(type: type)),
      );
      await tester.pumpAndSettle();

      expect(find.text(title), findsOneWidget);
    });
  }

  testWidgets('vascular surgery form uses split BP and vascular fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SpecialtyClinicPatientFormPage(
          type: SpecialtyClinicType.vascularSurgery,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('vascular-age-years')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('vascular-complaint')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('vascular-complaint')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('dermatology-blood-pressure-systolic')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.byKey(const Key('dermatology-blood-pressure-systolic')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('dermatology-blood-pressure-diastolic')),
      findsOneWidget,
    );
    expect(find.text('تاريخ الميلاد (اختياري)'), findsNothing);
    expect(find.text('الحساسية المعروفة'), findsNothing);
  });

  testWidgets('dermatology personal fields and WhatsApp sync are available', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SpecialtyClinicPatientFormPage(
          type: SpecialtyClinicType.dermatology,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('specialty-patient-name')), findsOneWidget);
    expect(find.byKey(const Key('plastic-age-toggle')), findsOneWidget);
    expect(find.byKey(const Key('specialty-phone')), findsOneWidget);
    expect(find.byKey(const Key('specialty-whatsapp')), findsOneWidget);
    expect(find.byKey(const Key('specialty-address')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('specialty-phone')),
      '01012345678',
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('specialty-whatsapp')))
          .controller
          ?.text,
      '01012345678',
    );

    await tester.enterText(
      find.byKey(const Key('specialty-whatsapp')),
      '01111111111',
    );
    await tester.pump();
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const Key('specialty-same-whatsapp')),
          )
          .value,
      isFalse,
    );
  });

  testWidgets('dermatology vitals combine blood pressure and compute BMI', (
    tester,
  ) async {
    SpecialtyClinicPatient? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                saved = await Navigator.of(context)
                    .push<SpecialtyClinicPatient>(
                      MaterialPageRoute(
                        builder: (_) => const SpecialtyClinicPatientFormPage(
                          type: SpecialtyClinicType.dermatology,
                        ),
                      ),
                    );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('specialty-patient-name')),
      'مريض',
    );
    Future<void> enter(String key, String text) async {
      final finder = find.byKey(Key(key));
      await tester.scrollUntilVisible(
        finder,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(finder, text);
    }

    await enter('dermatology-blood-pressure-systolic', '120');
    await tester.enterText(
      find.byKey(const Key('dermatology-blood-pressure-diastolic')),
      '80',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plastic-pulse')), findsNothing);
    final weight = find.widgetWithText(TextFormField, 'الوزن (كجم)');
    final height = find.widgetWithText(TextFormField, 'الطول (سم)');
    await tester.ensureVisible(weight);
    await tester.enterText(weight, '72');
    await tester.enterText(height, '180');
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('plastic-bmi-value'))).data,
      '22.2',
    );
    await tester.ensureVisible(find.text('حفظ ملف المريض'));
    await tester.tap(find.text('حفظ ملف المريض'));
    await tester.pumpAndSettle();
    expect(saved?.bloodPressure, '120/80');
    expect(saved?.bmi, closeTo(22.22, 0.01));
  });

  testWidgets('dermatology exam findings are saved with the patient', (
    tester,
  ) async {
    SpecialtyClinicPatient? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                saved = await Navigator.of(context)
                    .push<SpecialtyClinicPatient>(
                      MaterialPageRoute(
                        builder: (_) => const SpecialtyClinicPatientFormPage(
                          type: SpecialtyClinicType.dermatology,
                        ),
                      ),
                    );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('specialty-patient-name')),
      'مريض',
    );
    Future<void> reveal(String key) async {
      await tester.scrollUntilVisible(
        find.byKey(Key(key)),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    await reveal('derm-area-Face');
    await tester.tap(find.byKey(const Key('derm-area-Face')));
    await reveal('derm-lesion-Papules');
    await tester.tap(find.byKey(const Key('derm-lesion-Papules')));
    await tester.pumpAndSettle();
    await reveal('dermatology-severity-score');
    await tester.enterText(
      find.byKey(const Key('dermatology-severity-score')),
      '12.5',
    );
    await tester.ensureVisible(find.text('حفظ ملف المريض'));
    await tester.tap(find.text('حفظ ملف المريض'));
    await tester.pumpAndSettle();

    final exam = SpecialtyClinicPatient.fromJson({
      'patient_name': 'مريض',
      'service': 'dermatology_clinic',
      'details': saved!.toJson(),
    }).dermatology;
    expect(exam.bodyAreas, ['الوجه']);
    expect(exam.lesionTypes, ['حطاطات']);
    expect(exam.severityScore, '12.5');
  });

  testWidgets('dermatology complaints support multiple and custom choices', (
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
                            type: SpecialtyClinicType.dermatology,
                          ),
                        ),
                      );
                },
                child: const Text('Open dermatology form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open dermatology form'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('specialty-patient-name')),
      'مريض جلدية',
    );

    final dropdown = find.byKey(const Key('dermatology-complaints-dropdown'));
    await tester.scrollUntilVisible(
      dropdown,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dermatology-complaint-حب الشباب')));
    await tester.tap(
      find.byKey(const Key('dermatology-complaint-حساسية جلدية')),
    );
    await tester.tap(find.byKey(const Key('dermatology-add-complaint')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('dermatology-new-complaint-field')),
      'جفاف شديد بالبشرة',
    );
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();

    final onset = find.byKey(const Key('complaint-onset'));
    await tester.scrollUntilVisible(
      onset,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(onset);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مفاجئة · Sudden').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('complaint-course-up')));
    await tester.enterText(
      find.byKey(const Key('complaint-duration-value')),
      '3',
    );

    await tester.ensureVisible(find.text('حفظ ملف المريض'));
    await tester.tap(find.text('حفظ ملف المريض'));
    await tester.pumpAndSettle();
    expect(savedPatient?.complaint, contains('حب الشباب'));
    expect(savedPatient?.complaint, contains('حساسية جلدية'));
    expect(savedPatient?.complaint, contains('جفاف شديد بالبشرة'));
    expect(savedPatient?.complaint, contains('البداية: مفاجئة'));
    expect(savedPatient?.complaint, contains('المسار: متزايدة ↑'));
    expect(savedPatient?.duration, '3 أيام');
  });

  testWidgets(
    'plastic surgery layout pairs fields and places visit after vitals',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SpecialtyClinicPatientFormPage(
            type: SpecialtyClinicType.plasticSurgery,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final nameY = tester
          .getTopLeft(find.byKey(const Key('specialty-patient-name')))
          .dy;
      final ageY = tester
          .getTopLeft(find.byKey(const Key('plastic-age-toggle')))
          .dy;
      final phoneY = tester
          .getTopLeft(find.byKey(const Key('plastic-phone')))
          .dy;
      final whatsappY = tester
          .getTopLeft(find.byKey(const Key('plastic-whatsapp')))
          .dy;
      expect(ageY, greaterThan(nameY));
      expect(whatsappY, closeTo(phoneY, 1));

      final scrollable = find.byType(Scrollable).first;
      final measurements = find.byKey(
        const Key('plastic-measurements-section'),
      );
      await tester.scrollUntilVisible(
        measurements,
        300,
        scrollable: scrollable,
      );
      final measurementsY =
          tester.getTopLeft(measurements).dy +
          tester.state<ScrollableState>(scrollable).position.pixels;

      final concern = find.byKey(const Key('plastic-concern-section'));
      await tester.scrollUntilVisible(concern, 300, scrollable: scrollable);
      final concernY =
          tester.getTopLeft(concern).dy +
          tester.state<ScrollableState>(scrollable).position.pixels;

      expect(measurementsY, lessThan(concernY));
    },
  );

  testWidgets('plastic surgery form pairs fields on a standard phone width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: SpecialtyClinicPatientFormPage(
          type: SpecialtyClinicType.plasticSurgery,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final nameY = tester
        .getTopLeft(find.byKey(const Key('specialty-patient-name')))
        .dy;
    final ageY = tester
        .getTopLeft(find.byKey(const Key('plastic-age-toggle')))
        .dy;
    final phoneY = tester.getTopLeft(find.byKey(const Key('plastic-phone'))).dy;
    final whatsappY = tester
        .getTopLeft(find.byKey(const Key('plastic-whatsapp')))
        .dy;

    expect(ageY, greaterThan(nameY));
    expect(whatsappY, closeTo(phoneY, 1));

    await tester.tap(find.byKey(const Key('plastic-age-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plastic-age-years')), findsOneWidget);
    expect(find.byKey(const Key('plastic-age-months')), findsOneWidget);
    expect(find.byKey(const Key('plastic-age-days')), findsOneWidget);
  });

  testWidgets('plastic surgery complaint analysis highlights documentation', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SpecialtyClinicPatientFormPage(
          type: SpecialtyClinicType.plasticSurgery,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final complaint = find.byKey(const Key('plastic-complaint'));
    await tester.scrollUntilVisible(
      complaint,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(complaint, 'ألم وتورم في الأنف');
    await tester.pumpAndSettle();

    expect(find.textContaining('ألم، تورم'), findsOneWidget);
    expect(find.textContaining('الشدة'), findsOneWidget);
    expect(
      find.text('مساعد للتوثيق فقط، ولا يقدم تشخيصًا أو قرارًا علاجيًا.'),
      findsOneWidget,
    );
  });

  testWidgets('plastic surgery form captures details and calculates BMI', (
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
                            type: SpecialtyClinicType.plasticSurgery,
                          ),
                        ),
                      );
                },
                child: const Text('Open plastic surgery form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open plastic surgery form'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('specialty-patient-name')),
      'سلمى',
    );
    await tester.tap(find.byKey(const Key('plastic-age-toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('plastic-age-years')), '34');
    await tester.enterText(
      find.byKey(const Key('plastic-phone')),
      '01000000000',
    );
    await tester.enterText(
      find.byKey(const Key('plastic-whatsapp')),
      '01111111111',
    );
    await tester.enterText(find.byKey(const Key('plastic-address')), 'القاهرة');

    final weightField = find.byKey(const Key('plastic-weight'));
    await tester.scrollUntilVisible(
      weightField,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(weightField, '72');
    final heightField = find.byKey(const Key('plastic-height'));
    await tester.scrollUntilVisible(
      heightField,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(heightField, '180');
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(weightField).controller!.text, '72');
    expect(tester.widget<TextFormField>(heightField).controller!.text, '180');
    await tester.scrollUntilVisible(
      find.byKey(const Key('plastic-bmi-card')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('plastic-bmi-value'))).data,
      '22.2',
    );

    await tester.enterText(
      find.byKey(const Key('plastic-hip-circumference')),
      '98',
    );
    await tester.ensureVisible(find.text('حفظ ملف المريض'));
    await tester.tap(find.text('حفظ ملف المريض'));
    await tester.pumpAndSettle();

    expect(savedPatient?.age, '34 Years');
    expect(savedPatient?.formattedAge, '34 Years');
    expect(savedPatient?.ageYears, '34');
    expect(savedPatient?.phone, '01000000000');
    expect(savedPatient?.whatsapp, '01111111111');
    expect(savedPatient?.address, 'القاهرة');
    expect(savedPatient?.hipCircumference, '98');
    expect(savedPatient?.bmi, closeTo(22.22, 0.01));
  });

  testWidgets('plastic surgery intake records structured medical history', (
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
                            type: SpecialtyClinicType.plasticSurgery,
                          ),
                        ),
                      );
                },
                child: const Text('Open history form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open history form'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('specialty-patient-name')),
      'سلمى',
    );
    await tester.tap(find.byKey(const Key('plastic-age-toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('plastic-age-years')), '34');

    final scrollable = find.byType(Scrollable).first;
    final bloodThinner = find.text('استخدام مميعات الدم');
    await tester.scrollUntilVisible(bloodThinner, 300, scrollable: scrollable);
    await tester.ensureVisible(bloodThinner);
    await tester.pumpAndSettle();
    await tester.tap(bloodThinner);
    final formerSmoker = find.text('مدخن سابقًا');
    await tester.scrollUntilVisible(formerSmoker, 200, scrollable: scrollable);
    await tester.ensureVisible(formerSmoker);
    await tester.pumpAndSettle();
    await tester.tap(formerSmoker);

    final surgeryHistory = find.byKey(const Key('plastic-previous-surgeries'));
    await tester.scrollUntilVisible(
      surgeryHistory,
      300,
      scrollable: scrollable,
    );
    await tester.enterText(surgeryHistory, 'استئصال الزائدة، 2019');
    final anesthesiaHistory = find.byKey(
      const Key('plastic-anesthesia-history'),
    );
    await tester.scrollUntilVisible(
      anesthesiaHistory,
      200,
      scrollable: scrollable,
    );
    await tester.enterText(anesthesiaHistory, 'غثيان بعد التخدير');
    final notes = find.byKey(const Key('plastic-medical-history-notes'));
    await tester.scrollUntilVisible(notes, 200, scrollable: scrollable);
    await tester.enterText(notes, 'لا توجد أمراض أخرى');

    await tester.ensureVisible(find.text('حفظ ملف المريض'));
    await tester.tap(find.text('حفظ ملف المريض'));
    await tester.pumpAndSettle();

    expect(savedPatient?.medicalHistoryFlags, ['Blood thinner use']);
    expect(savedPatient?.smokingStatus, 'former');
    expect(savedPatient?.previousSurgeries, 'استئصال الزائدة، 2019');
    expect(savedPatient?.anesthesiaHistory, 'غثيان بعد التخدير');
    expect(savedPatient?.medicalHistory, 'لا توجد أمراض أخرى');
  });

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

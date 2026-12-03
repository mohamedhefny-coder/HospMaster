import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hospmaster/main.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/clinic/obgyn_intake.dart';
import 'package:hospmaster/clinic/obgyn_patient_form_page.dart';
import 'package:hospmaster/clinic/obgyn_patient_profile_page.dart';
import 'package:hospmaster/clinic/obgyn_patient_repository.dart';
import 'package:hospmaster/clinic/obgyn_records.dart';
import 'package:hospmaster/surgery/department_schedule.dart';
import 'package:hospmaster/surgery/oncology_surgery_page.dart';
import 'package:hospmaster/surgery/patient_follow_up_sheet_page.dart';
import 'package:hospmaster/surgery/patient_profile_page.dart';
import 'package:hospmaster/surgery/patient_repository.dart';

Future<void> pumpDashboard(WidgetTester tester) async {
  await tester.pumpWidget(const HospMasterApp());
  await tester.tap(find.text('Guest Mode'));
  await tester.pumpAndSettle();
}

void main() {
  test('patient field audit preserves the last editor in JSON', () {
    final patient = PatientRecord(
      name: 'مريض تجريبي',
      fileNumber: '1',
      roomNumber: '2',
      diagnosis: '',
      statusLabel: '',
      accentColor: Color(0xFF1E6FD9),
      vitalReadings: [
        VitalReading(
          date: DateTime(2026, 11, 29),
          shift: VitalShift.morning,
          bp: '120/80',
          hr: '75',
          rr: '16',
          spo2: '98',
          temp: '37.0',
          consciousLevel: 'fully conscious',
        ),
      ],
    );
    final createdAt = DateTime.utc(2026, 11, 29, 8);
    final created = patient.withUpdatedFieldAudit(
      previous: null,
      updatedBy: 'مستخدم أول',
      updatedAt: createdAt,
    );
    final editedAt = DateTime.utc(2026, 11, 29, 9);
    final edited = created
        .copyWith(age: '12 سنة')
        .withUpdatedFieldAudit(
          previous: created,
          updatedBy: 'مستخدم ثان',
          updatedAt: editedAt,
        );
    final restored = PatientRecord.fromJson(edited.toJson());

    expect(restored.fieldAudit['name']?.updatedBy, 'مستخدم أول');
    expect(restored.fieldAudit['age']?.updatedBy, 'مستخدم ثان');
    expect(restored.fieldAudit['age']?.updatedAt, editedAt);
    expect(
      restored
          .fieldAudit[patientVitalAuditKey(
            DateTime(2026, 11, 29),
            VitalShift.morning,
            'bp',
          )]
          ?.updatedBy,
      'مستخدم أول',
    );
  });

  test('patient workflow fields persist in the patient JSON', () {
    final admissionDate = DateTime(2026, 11, 29);
    final dischargeDate = DateTime(2026, 12, 2);
    final operationDate = DateTime(2026, 11, 30);
    final patient = PatientRecord(
      name: 'مريض تجريبي',
      fileNumber: '1',
      roomNumber: '2',
      diagnosis: '',
      statusLabel: '',
      accentColor: const Color(0xFF1E6FD9),
      admissionDate: admissionDate,
      dischargeDate: dischargeDate,
      isEmergency: true,
      doctorOrders: [
        DoctorOrder(
          text: 'عملية',
          createdAt: DateTime(2026, 11, 29, 10),
          operationList: PatientOperationList.tomorrow,
          operationDate: operationDate,
        ),
      ],
    );

    final restored = PatientRecord.fromJson(patient.toJson());

    expect(restored.admissionDate, admissionDate);
    expect(restored.dischargeDate, dischargeDate);
    expect(restored.isEmergency, isTrue);
    expect(
      restored.doctorOrders.single.operationList,
      PatientOperationList.tomorrow,
    );
    expect(restored.doctorOrders.single.operationDate, operationDate);
  });

  test(
    'daily drains and examination persist per day and shift, oldest first',
    () {
      final patient = PatientRecord(
        name: 'مريض تجريبي',
        fileNumber: '1',
        roomNumber: '2',
        diagnosis: '',
        statusLabel: '',
        accentColor: const Color(0xFF1E6FD9),
        // Deliberately newest first: loading must reorder to oldest first.
        dailyAssessments: [
          DailyPatientAssessment(
            date: DateTime(2026, 12, 2),
            shift: VitalShift.evening,
            physicalExamination: 'تحسن بالفحص',
          ),
          DailyPatientAssessment(
            date: DateTime(2026, 12, 1),
            shift: VitalShift.evening,
            physicalExamination: 'مساء',
          ),
          DailyPatientAssessment(
            date: DateTime(2026, 12, 1),
            drains: [DrainRecord(name: 'JP', nature: 'Serous', volume: '30')],
            physicalExamination: 'بطن لين',
          ),
        ],
        vitalReadings: [
          VitalReading(
            date: DateTime(2026, 12, 2),
            shift: VitalShift.morning,
            bp: '120/80',
            hr: '',
            rr: '',
            spo2: '',
            temp: '',
            consciousLevel: '',
          ),
          VitalReading(
            date: DateTime(2026, 12, 1),
            shift: VitalShift.evening,
            bp: '110/70',
            hr: '',
            rr: '',
            spo2: '',
            temp: '',
            consciousLevel: '',
          ),
        ],
        doctorOrders: [
          DoctorOrder(text: 'حديث', createdAt: DateTime(2026, 12, 2, 9)),
          DoctorOrder(text: 'قديم', createdAt: DateTime(2026, 12, 1, 9)),
        ],
      );

      final restored = PatientRecord.fromJson(patient.toJson());

      expect(
        [
          for (final item in restored.dailyAssessments)
            (item.date.day, item.shift, item.physicalExamination),
        ],
        [
          (1, VitalShift.morning, 'بطن لين'),
          (1, VitalShift.evening, 'مساء'),
          (2, VitalShift.evening, 'تحسن بالفحص'),
        ],
      );
      expect(restored.dailyAssessments.first.drains.single.volume, '30');
      expect(restored.dailyAssessments.last.drains, isEmpty);
      expect(restored.vitalReadings.map((reading) => reading.bp), [
        '110/70',
        '120/80',
      ]);
      expect(restored.doctorOrders.map((order) => order.text), [
        'قديم',
        'حديث',
      ]);
    },
  );

  test('a lab keeps several images and still reads the old single image', () {
    final lab = PatientTest(
      name: 'CBC',
      images: const [
        PatientAttachment(path: 'a/1.jpg', name: '1.jpg'),
        PatientAttachment(path: 'a/2.jpg', name: '2.jpg'),
      ],
    );
    final restored = PatientTest.fromJson(lab.toJson());
    expect(restored.images.map((image) => image.path), ['a/1.jpg', 'a/2.jpg']);

    final legacy = PatientTest.fromJson({
      'name': 'CBC',
      'image_path': 'old/x.jpg',
      'image_name': 'x.jpg',
    });
    expect(legacy.images.single.path, 'old/x.jpg');
    expect(legacy.images.single.name, 'x.jpg');

    final record = PatientRecord(
      name: 'مريض',
      fileNumber: '',
      roomNumber: '',
      diagnosis: '',
      statusLabel: '',
      accentColor: const Color(0xFF1E6FD9),
      labs: [lab],
      imaging: [legacy],
    );
    expect(record.filePaths, ['a/1.jpg', 'a/2.jpg', 'old/x.jpg']);
  });

  test('the 12-hour clock uses ص and م with a 12 at midnight and noon', () {
    expect(formatPatientTime12(DateTime(2026, 12, 2, 0, 5)), (
      time: '12:05',
      period: 'ص',
    ));
    expect(formatPatientTime12(DateTime(2026, 12, 2, 12, 0)), (
      time: '12:00',
      period: 'م',
    ));
    expect(formatPatientTime12(DateTime(2026, 12, 2, 19, 45)), (
      time: '07:45',
      period: 'م',
    ));
    expect(formatPatientWeekday(DateTime(2026, 12, 2)), 'الأربعاء');
  });

  test('blood pressure warning thresholds flag only values outside bounds', () {
    expect(isBloodPressureOutsideNormalRange('90/50'), isFalse);
    expect(isBloodPressureOutsideNormalRange('145/95'), isFalse);
    expect(isBloodPressureOutsideNormalRange('89/80'), isTrue);
    expect(isBloodPressureOutsideNormalRange('146/80'), isTrue);
    expect(isBloodPressureOutsideNormalRange('100/49'), isTrue);
    expect(isBloodPressureOutsideNormalRange('100/96'), isTrue);
    expect(isBloodPressureOutsideNormalRange('120'), isFalse);
  });

  testWidgets('shows guest and subscriber mode cards on launch', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HospMasterApp());

    expect(find.text('Guest Mode'), findsOneWidget);
    expect(find.text('Subscriber Mode'), findsOneWidget);
  });

  testWidgets('shows the HospMaster dashboard', (WidgetTester tester) async {
    await pumpDashboard(tester);

    expect(find.text('صباح الخير، د. أحمد'), findsNothing);
    expect(find.text('إليك ملخص العمل اليوم'), findsNothing);
    expect(find.text('مركز التحكم الإداري'), findsOneWidget);
  });

  testWidgets(
    'general surgery active booking shows only the add patient action',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PatientFollowUpSheetPage(
            repository: DemoSurgeryPatientRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('إضافة مريض'), findsOneWidget);
      expect(find.text('ابحث باسم المريض أو رقم الملف'), findsNothing);
      expect(find.text('المرضى الحاليون'), findsNothing);
      expect(find.byType(TextFormField), findsNothing);

      await tester.tap(find.text('إضافة مريض'));
      await tester.pumpAndSettle();

      expect(find.byType(PatientDetailsPage), findsOneWidget);
    },
  );

  testWidgets('patient form navigation jumps between sections', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PatientDetailsPage(
          isNew: true,
          patient: const PatientRecord(
            name: '',
            fileNumber: '',
            roomNumber: '',
            diagnosis: '',
            statusLabel: 'جديد',
            accentColor: Color(0xFF1E6FD9),
          ),
          repository: DemoSurgeryPatientRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('حفظ المريض'), findsOneWidget);
    await tester.tap(find.text('التاريخ'));
    await tester.pumpAndSettle();

    final historyTop = tester.getTopLeft(find.text('history')).dy;
    expect(historyTop, greaterThan(0));
    expect(historyTop, lessThan(tester.view.physicalSize.height));
  });

  testWidgets('morning and evening keep their own drains and examination', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: PatientDetailsPage(
          isNew: true,
          patient: const PatientRecord(
            name: '',
            fileNumber: '',
            roomNumber: '',
            diagnosis: '',
            statusLabel: 'جديد',
            accentColor: Color(0xFF1E6FD9),
          ),
          repository: DemoSurgeryPatientRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('صباحًا'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Name of drain'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Name of drain'),
      'JP morning',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Nature'), 'Serous');
    await tester.enterText(find.widgetWithText(TextField, 'Volume (mL)'), '35');
    await tester.tap(find.text('إضافة drain'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Examination details'),
      'morning exam',
    );
    expect(find.textContaining('JP morning · Serous'), findsOneWidget);

    await tester.ensureVisible(find.text('مساءً'));
    await tester.tap(find.text('مساءً'));
    await tester.pumpAndSettle();
    expect(find.textContaining('JP morning · Serous'), findsNothing);
    expect(find.text('morning exam'), findsNothing);
    expect(find.textContaining('سجل المتابعة'), findsOneWidget);

    await tester.ensureVisible(find.text('صباحًا'));
    await tester.tap(find.text('صباحًا'));
    await tester.pumpAndSettle();
    expect(find.textContaining('JP morning · Serous'), findsOneWidget);
    expect(find.text('morning exam'), findsOneWidget);
  });

  testWidgets('the info mark shows who edited and the 12-hour time', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PatientProfilePage(
          repository: _FakePatientRepository(),
          patient: PatientRecord(
            name: 'مريض تجريبي',
            fileNumber: '',
            roomNumber: '',
            diagnosis: '',
            statusLabel: '',
            accentColor: const Color(0xFF1E6FD9),
            fieldAudit: {
              'name': PatientFieldAudit(
                updatedBy: 'د. أحمد',
                updatedAt: DateTime(2026, 12, 2, 19, 45).toUtc(),
              ),
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('سجل تعديل: اسم المريض'));
    await tester.pumpAndSettle();

    expect(find.text('By :'), findsOneWidget);
    expect(find.text('د. أحمد'), findsOneWidget);
    expect(find.text('الأربعاء'), findsOneWidget);
    expect(find.text('2026/12/02'), findsOneWidget);
    expect(find.text('07:45'), findsOneWidget);
    expect(find.text('م'), findsOneWidget);
  });

  testWidgets('schedules tab shows the current month card and its sections', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PatientFollowUpSheetPage(
          repository: DemoSurgeryPatientRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('الجداول'));
    await tester.pumpAndSettle();

    final monthTitle =
        'جداول شهر ${scheduleMonthName(scheduleMonthOf(DateTime.now()))}';
    expect(find.text(monthTitle), findsOneWidget);
    expect(find.text('الشهر الحالي'), findsOneWidget);

    await tester.tap(find.text(monthTitle));
    await tester.pumpAndSettle();

    expect(find.text('جدول الطوارئ'), findsOneWidget);
    expect(find.text('جدول الداخلي'), findsOneWidget);
    expect(find.text('جدول العيادات'), findsOneWidget);
    expect(find.byIcon(Icons.add_photo_alternate_rounded), findsNWidgets(3));
  });

  testWidgets('a surgery sheet lists patients only for its department', (
    WidgetTester tester,
  ) async {
    final repository = _FakePatientRepository();
    for (final (department, name) in [
      (SurgeryDepartment.general, 'مريض عام'),
      (SurgeryDepartment.oncology, 'مريض أورام'),
    ]) {
      repository.saved.add(
        PatientRecord(
          department: department,
          name: name,
          fileNumber: '',
          roomNumber: '',
          diagnosis: '',
          statusLabel: '',
          accentColor: SurgeryDepartment.accent(department),
        ),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: PatientFollowUpSheetPage(
          department: SurgeryDepartment.oncology,
          departmentName: 'جراحة الأورام',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مريض أورام'), findsOneWidget);
    expect(find.text('مريض عام'), findsNothing);
  });

  testWidgets('a patient added from emergency stays out of active booking', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakePatientRepository();
    await tester.pumpWidget(
      MaterialApp(home: PatientFollowUpSheetPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('طوارئ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة حالة طوارئ'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'اسم المريض'),
      'حالة طوارئ',
    );
    await tester.ensureVisible(find.text('حفظ المريض'));
    await tester.tap(find.text('حفظ المريض'));
    await tester.pumpAndSettle();

    expect(repository.saved.single.isEmergency, isTrue);
    expect(repository.saved.single.department, SurgeryDepartment.general);
    expect(find.text('حالة طوارئ'), findsOneWidget);

    await tester.tap(find.text('حجز نشط'));
    await tester.pumpAndSettle();
    expect(find.text('حالة طوارئ'), findsNothing);
  });

  testWidgets('doctor order selection adds a patient to tomorrow operations', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakePatientRepository();
    await tester.pumpWidget(
      MaterialApp(home: PatientFollowUpSheetPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة مريض'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'اسم المريض'),
      'مريض عمليات الغد',
    );
    await tester.ensureVisible(find.text('إضافة إلى قائمة العمليات'));
    await tester.tap(
      find.byType(DropdownButtonFormField<PatientOperationList>),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(PatientOperationList.tomorrow.label).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('حفظ المريض'));
    await tester.tap(find.text('حفظ المريض'));
    await tester.pumpAndSettle();

    expect(
      repository.saved.single.doctorOrders.single.operationList,
      PatientOperationList.tomorrow,
    );

    await tester.tap(find.text('قائمة العمليات'));
    await tester.pumpAndSettle();
    expect(find.text('مريض عمليات الغد'), findsOneWidget);
  });

  testWidgets('operation lists include oncology patients', (
    WidgetTester tester,
  ) async {
    final today = DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final repository = _FakePatientRepository();
    repository.saved.add(
      PatientRecord(
        department: SurgeryDepartment.oncology,
        name: 'مريض أورام للعمليات',
        fileNumber: '3',
        roomNumber: '4',
        diagnosis: '',
        statusLabel: '',
        accentColor: SurgeryDepartment.accent(SurgeryDepartment.oncology),
        doctorOrders: [
          DoctorOrder(
            text: 'تحضير عملية',
            createdAt: today,
            operationList: PatientOperationList.tomorrow,
            operationDate: tomorrow,
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PatientFollowUpSheetPage(
          repository: repository,
          department: SurgeryDepartment.oncology,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('قائمة العمليات'));
    await tester.pumpAndSettle();
    expect(find.text('مريض أورام للعمليات'), findsOneWidget);
  });

  testWidgets('setting a discharge date moves the patient to discharge', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakePatientRepository();
    await tester.pumpWidget(
      MaterialApp(home: PatientFollowUpSheetPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة مريض'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'اسم المريض'),
      'مريض خرج',
    );
    tester.testTextInput.hide();
    await tester.ensureVisible(find.text('تاريخ الخروج'));
    await tester.ensureVisible(find.text('اختر التاريخ').last);
    await tester.tap(find.text('اختر التاريخ').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('${DateTime.now().day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('حفظ المريض'));
    await tester.tap(find.text('حفظ المريض'));
    await tester.pumpAndSettle();

    expect(repository.saved.single.dischargeDate, isNotNull);
    expect(find.text('مريض خرج'), findsNothing);
    await tester.tap(find.text('خروج'));
    await tester.pumpAndSettle();
    expect(find.text('مريض خرج'), findsOneWidget);
  });

  testWidgets('a saved general surgery patient appears in the active list', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakePatientRepository();
    await tester.pumpWidget(
      MaterialApp(home: PatientFollowUpSheetPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة مريض'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'اسم المريض'),
      'مريض الجراحة العامة',
    );
    await tester.ensureVisible(find.widgetWithText(TextField, 'الانقباضي'));
    await tester.tap(find.text('صباحًا'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'الانقباضي'), '120');
    await tester.enterText(find.widgetWithText(TextField, 'الانبساطي'), '80');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('تسجيل قراءة'));
    await tester.tap(find.textContaining('تسجيل قراءة'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Name of drain'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Name of drain'),
      'JP drain',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Nature'), 'Serous');
    await tester.enterText(find.widgetWithText(TextField, 'Volume (mL)'), '35');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    final firstDurationDropdown = find.ancestor(
      of: find.text('Duration'),
      matching: find.byType(DropdownButtonFormField<String>),
    );
    await tester.ensureVisible(firstDurationDropdown);
    await tester.tap(firstDurationDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manual').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Duration (hours)'),
      '18',
    );
    await tester.tap(find.text('إضافة drain'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Name of drain'),
      'JP drain 2',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Nature'), 'Clear');
    await tester.enterText(find.widgetWithText(TextField, 'Volume (mL)'), '20');
    await tester.ensureVisible(find.text('Duration'));
    await tester.tap(
      find.ancestor(
        of: find.text('Duration'),
        matching: find.byType(DropdownButtonFormField<String>),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('12 hours'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة drain'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Examination details'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Examination details'),
      'Abdomen soft and non-tender',
    );
    await tester.ensureVisible(find.text('حفظ المريض'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ المريض'));
    await tester.pumpAndSettle();

    expect(repository.saved, hasLength(1));
    expect(find.text('مريض الجراحة العامة'), findsOneWidget);
    expect(
      repository.saved.single.dailyAssessments.single.drains.map(
        (drain) => drain.duration,
      ),
      ['18', '12'],
    );
    expect(
      repository.saved.single.dailyAssessments.single.physicalExamination,
      'Abdomen soft and non-tender',
    );
    expect(
      repository.saved.single.dailyAssessments.single.date,
      repository.saved.single.vitalReadings.single.date,
    );

    await tester.tap(find.text('مريض الجراحة العامة'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('المتابعة اليومية'), 300);
    await tester.scrollUntilVisible(find.text('المصارف'), 300);
    expect(find.text('JP drain · Serous · 35 mL · 18 hours'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('الفحص السريري'), 300);
    expect(find.text('Abdomen soft and non-tender'), findsOneWidget);
  });

  testWidgets('a diagnosis added in the patient form shows in later forms', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> openForm() async {
      await tester.pumpWidget(
        MaterialApp(
          home: PatientDetailsPage(
            isNew: true,
            repository: DemoSurgeryPatientRepository(),
            patient: const PatientRecord(
              department: SurgeryDepartment.general,
              name: '',
              fileNumber: '',
              roomNumber: '',
              diagnosis: '',
              statusLabel: 'جديد',
              accentColor: Color(0xFF1E6FD9),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await openForm();
    await tester.tap(find.text('التشخيص'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة عنصر جديد').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Rare diagnosis X');
    await tester.tap(find.text('إضافة').last);
    await tester.pumpAndSettle();

    expect(find.text('Rare diagnosis X'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await openForm();
    await tester.tap(find.text('التشخيص'));
    await tester.pumpAndSettle();
    expect(find.text('Rare diagnosis X'), findsOneWidget);
  });

  testWidgets('adds an obstetrics patient from the clinic manager', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpDashboard(tester);
    await tester.tap(find.text('إدارة العيادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عيادة النسا والتوليد'));
    await tester.pumpAndSettle();
    expect(
      find.text('Obstetrics & Gynecology  ·  عيادة النسا والتوليد'),
      findsNothing,
    );
    expect(find.text('العودة إلى العيادات'), findsNothing);
    expect(find.byTooltip('Back to clinics'), findsOneWidget);
    expect(find.byTooltip('Add patient'), findsOneWidget);
    expect(find.byKey(const ValueKey('obgyn-patient-search')), findsOneWidget);
    await tester.tap(find.byTooltip('Add patient'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pumpAndSettle();
    expect(find.text('هذا الحقل مطلوب'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Salma Ali');
    final ageField = find.byType(TextFormField).at(1);
    await tester.ensureVisible(ageField);
    await tester.enterText(ageField, '28');
    final phoneField = find.byType(TextFormField).at(2);
    await tester.ensureVisible(phoneField);
    await tester.enterText(phoneField, '01012345678');
    final drugHistoryField = find.widgetWithText(
      TextFormField,
      'التاريخ الدوائي',
    );
    await tester.scrollUntilVisible(
      drugHistoryField,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(drugHistoryField, 'Iron and folic acid');
    final operativeHistoryField = find.widgetWithText(
      TextFormField,
      'التاريخ الجراحي',
    );
    await tester.scrollUntilVisible(
      operativeHistoryField,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(operativeHistoryField, 'Appendectomy');
    await tester.scrollUntilVisible(
      find.text('حفظ ملف المريضة'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Salma Ali'), findsOneWidget);
    expect(find.textContaining('Antenatal'), findsOneWidget);
    expect(find.text('28 yrs'), findsOneWidget);
    expect(find.textContaining('01012345678'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            RegExp(r'^\d+w \d+d$').hasMatch(widget.data ?? ''),
      ),
      findsNothing,
    );
    expect(find.textContaining('EDD:'), findsNothing);
    expect(
      find.textContaining('Drug history: Iron and folic acid'),
      findsNothing,
    );
    expect(
      find.textContaining('Operative history: Appendectomy'),
      findsNothing,
    );

    final patientSearch = find.byKey(const ValueKey('obgyn-patient-search'));
    await tester.enterText(patientSearch, 'unknown patient');
    await tester.pumpAndSettle();
    expect(find.textContaining('Salma Ali'), findsNothing);
    await tester.enterText(patientSearch, 'sAlMa');
    await tester.pumpAndSettle();
    expect(find.textContaining('Salma Ali'), findsOneWidget);
    await tester.enterText(patientSearch, '01012345678');
    await tester.pumpAndSettle();
    expect(find.textContaining('Salma Ali'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Salma Ali'), findsOneWidget);

    expect(find.text("Today's visits"), findsOneWidget);
    expect(find.text('Visit reason'), findsOneWidget);
    final visitsTab = find.ancestor(
      of: find.text("Today's visits"),
      matching: find.byType(InkWell),
    );
    final reasonTab = find.ancestor(
      of: find.text('Visit reason'),
      matching: find.byType(InkWell),
    );
    final visitsTabPosition = tester.getCenter(visitsTab);
    final reasonTabPosition = tester.getCenter(reasonTab);
    expect((visitsTabPosition.dy - reasonTabPosition.dy).abs(), lessThan(2));

    await tester.tap(find.text('Visit reason'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Gynecology'));
    await tester.tap(find.text('Gynecology'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Salma Ali'), findsNothing);
    await tester.ensureVisible(find.text('Antenatal'));
    await tester.tap(find.text('Antenatal'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Salma Ali'), findsOneWidget);

    await tester.tap(find.text("Today's visits"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('This week'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Salma Ali'), findsOneWidget);
    await tester.tap(find.text('This month'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Salma Ali'), findsOneWidget);
    await tester.tap(find.text('Custom range'));
    await tester.pumpAndSettle();
    expect(find.text('Select visit date range'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Salma Ali'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('adds a pediatric patient from the clinic manager', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpDashboard(tester);
    await tester.tap(find.text('إدارة العيادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عيادة الأطفال'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Add patient'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Yassin Omar');
    await tester.tap(find.text('حفظ ملف الطفل'));
    await tester.pumpAndSettle();

    expect(find.text('Yassin Omar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loads and saves OB/GYN patients through its repository', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final today = DateTime.now();
    final repository = _FakeObgynPatientRepository([
      ClinicPatient(
        name: 'Existing patient',
        age: '34',
        visitType: 'Antenatal',
        createdAt: today,
        pregnant: true,
        lmp: today.subtract(const Duration(days: 70)),
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: HospitalDashboard(
          isGuest: false,
          services: {HospService.obgynClinic},
          obgynPatientRepository: repository,
        ),
      ),
    );
    await tester.tap(find.text('إدارة العيادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عيادة النسا والتوليد'));
    await tester.pumpAndSettle();

    expect(repository.fetchCount, 1);
    expect(find.textContaining('Existing patient'), findsOneWidget);
    expect(find.text('34 yrs'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            RegExp(r'^\d+w \d+d$').hasMatch(widget.data ?? ''),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('EDD '), findsOneWidget);

    await tester.tap(find.byTooltip('Add patient'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'New patient');
    final ageField = find.byType(TextFormField).at(1);
    await tester.ensureVisible(ageField);
    await tester.enterText(ageField, '31');
    final phoneField = find.byType(TextFormField).at(2);
    await tester.ensureVisible(phoneField);
    await tester.enterText(phoneField, '+201012345678');
    await tester.tap(find.text('حفظ ملف المريضة'));
    await tester.pumpAndSettle();

    expect(repository.savedPatients, hasLength(1));
    expect(repository.savedPatients.single.name, 'New patient');
    expect(repository.savedPatients.single.id, 'saved-patient');
    expect(find.textContaining('New patient'), findsOneWidget);
    expect(find.text('31 yrs'), findsOneWidget);

    await tester.tap(find.textContaining('New patient'));
    await tester.pumpAndSettle();
    expect(find.text('ملف المريضة · Patient profile'), findsOneWidget);
    expect(find.text('+201012345678'), findsNothing);
    expect(find.byTooltip('Call patient'), findsOneWidget);
    expect(find.byTooltip('WhatsApp'), findsOneWidget);
    await tester.ensureVisible(find.text('الصور · Photos'));
    expect(find.text('إضافة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows follow-up visits and the antenatal card', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakeObgynPatientRepository([]);
    final patient = ClinicPatient(
      id: 'p1',
      name: 'Sara',
      visitType: 'Antenatal',
      pregnant: true,
      lmp: DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day - 100,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ObgynPatientProfilePage(patient: patient, repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('سجل الزيارات · Visits (0)'), findsOneWidget);
    expect(find.text('متابعة الحمل · Antenatal card'), findsOneWidget);
    expect(find.text('السونار · Ultrasound (0)'), findsOneWidget);

    await tester.ensureVisible(find.text('زيارة'));
    await tester.tap(find.text('زيارة'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'الضغط · BP (انقباضي)'),
      '120',
    );
    await tester.enterText(find.widgetWithText(TextField, 'انبساطي'), '80');
    await tester.tap(find.text('حفظ · Save'));
    await tester.pumpAndSettle();

    expect(repository.visits, hasLength(1));
    expect(repository.visits.single.gestationalDays, 100);
    expect(find.text('سجل الزيارات · Visits (1)'), findsOneWidget);
    expect(find.text('120/80'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deleting a patient removes the file and closes the profile', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final patient = ClinicPatient(
      id: 'p1',
      name: 'Sara',
      visitType: 'Gynecology',
    );
    final repository = _FakeObgynPatientRepository([patient]);
    ClinicPatient? deleted;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ObgynPatientProfilePage(
                    patient: patient,
                    repository: repository,
                    onPatientDeleted: (value) => deleted = value,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('المزيد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الملف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف نهائيًا'));
    await tester.pumpAndSettle();

    expect(repository.deletedPatients, ['p1']);
    expect(deleted?.id, 'p1');
    expect(find.byType(ObgynPatientProfilePage), findsNothing);
  });

  testWidgets('a prescription can be created and sent through WhatsApp', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakeObgynPatientRepository([]);

    await tester.pumpWidget(
      MaterialApp(
        home: ObgynPatientProfilePage(
          patient: ClinicPatient(
            id: 'p1',
            name: 'Sara',
            phone: '01012345678',
            visitType: 'Gynecology',
          ),
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('كتابة روشتة'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'الدواء · Drug'),
      'Folic acid',
    );
    await tester.tap(find.text('إنشاء الروشتة'));
    await tester.pumpAndSettle();

    // The PDF is rendered with real asynchronous work (fonts, document save).
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump();
    expect(find.text('إرسال على واتساب'), findsOneWidget);

    await tester.tap(find.text('إرسال على واتساب'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();

    expect(repository.documents.keys.single, startsWith('documents/p1/'));
  });

  testWidgets('intake saves the first visit and an ultrasound scan', (
    WidgetTester tester,
  ) async {
    final repository = _FakeObgynPatientRepository([]);
    final draft = ClinicPatient(
      name: 'Sara',
      pregnant: true,
      intake: ObgynIntake(
        visit: ObgynVisit(
          patientId: '',
          visitDate: DateTime(2026, 12, 1),
          visitType: 'Antenatal',
          fundalHeight: 22,
        ),
        scan: ObgynUltrasound(
          patientId: '',
          scanDate: DateTime(2026, 12, 1),
          efw: 480,
        ),
      ),
    );

    final (saved, warning) = await saveObgynIntake(repository, draft);

    expect(warning, isNull);
    expect(saved.id, 'saved-patient');
    expect(repository.visits.single.patientId, 'saved-patient');
    expect(repository.visits.single.fundalHeight, 22);
    expect(repository.scans.single.patientId, 'saved-patient');
    expect(repository.scans.single.efw, 480);
  });

  testWidgets('shows a sign-in button that opens the auth page', (
    WidgetTester tester,
  ) async {
    await pumpDashboard(tester);

    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();

    expect(find.text('سجّل الدخول بحساب Google للمتابعة'), findsOneWidget);
    expect(find.text('المتابعة باستخدام Google'), findsOneWidget);
  });

  testWidgets('requires Supabase configuration for surgery waiting lists', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HospitalDashboard()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إدارة المستشفيات'));
    await tester.pumpAndSettle();
    expect(find.text('إدارة الأقسام'), findsOneWidget);
    expect(find.text('Waiting Lists'), findsOneWidget);
    await tester.ensureVisible(find.text('إدارة الأقسام'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدارة الأقسام'));
    await tester.pumpAndSettle();
    expect(find.text('Waiting Lists'), findsNothing);
    await tester.ensureVisible(find.text('الجراحة العامة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الجراحة العامة'));
    await tester.pumpAndSettle();

    expect(find.text('إعداد Supabase مطلوب'), findsOneWidget);
  });

  testWidgets('shows pediatric surgery under waiting lists', (
    WidgetTester tester,
  ) async {
    await pumpDashboard(tester);

    await tester.tap(find.text('إدارة المستشفيات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Waiting Lists'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Waiting Lists'));
    await tester.pumpAndSettle();

    expect(find.text('جراحة الأطفال'), findsOneWidget);
    expect(find.text('الجراحة العامة'), findsNothing);
  });

  testWidgets('requires Supabase configuration for oncology surgery', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HospitalDashboard()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إدارة المستشفيات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إدارة الأقسام'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدارة الأقسام'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('جراحة الأورام'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('جراحة الأورام'));
    await tester.pumpAndSettle();

    expect(find.text('إعداد Supabase مطلوب'), findsOneWidget);
  });

  testWidgets('saves an oncology patient and shows the patient profile', (
    WidgetTester tester,
  ) async {
    final repository = _FakePatientRepository();
    await tester.pumpWidget(
      MaterialApp(home: OncologySurgeryPage(repository: repository)),
    );
    await tester.pumpAndSettle();
    expect(find.text('لا يوجد مرضى بعد'), findsOneWidget);

    await tester.tap(find.byTooltip('إضافة مريض').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'اسم المريض'),
      'مريض تجريبي',
    );
    await tester.enterText(find.widgetWithText(TextField, 'سنوات'), '12');
    await tester.enterText(
      find.widgetWithText(TextField, 'أمر الطبيب'),
      'NPO after midnight',
    );
    await tester.ensureVisible(find.widgetWithText(TextField, 'الانقباضي'));
    expect(find.text('/'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'الانقباضي'), '120');
    await tester.enterText(find.widgetWithText(TextField, 'الانبساطي'), '80');
    await tester.ensureVisible(find.textContaining('تسجيل قراءة'));
    await tester.tap(find.textContaining('تسجيل قراءة'));
    await tester.pumpAndSettle();
    expect(find.text('بيانات المريض'), findsOneWidget);
    await tester.ensureVisible(find.text('حفظ المريض'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ المريض'));
    await tester.pumpAndSettle();

    expect(repository.saved, hasLength(1));
    expect(repository.saved.single.currentAge, '12 سنة');
    expect(repository.saved.single.vitalReadings.single.bp, '120/80');
    expect(repository.saved.single.fieldAudit['name']?.updatedBy, 'ضيف');
    expect(
      repository.saved.single.fieldAudit['vital_readings']?.updatedBy,
      'ضيف',
    );
    expect(
      repository.saved.single.doctorOrders.single.text,
      'NPO after midnight',
    );
    expect(find.text('مريض تجريبي'), findsOneWidget);

    await tester.tap(find.text('مريض تجريبي'));
    await tester.pumpAndSettle();

    expect(find.text('الملف السريري'), findsOneWidget);
    expect(find.text('البيانات الأساسية'), findsOneWidget);
    expect(find.text('الحالة'), findsNothing);
    expect(find.text('جديد'), findsNothing);
    expect(find.text('ملخص الحالة'), findsNothing);
    expect(find.text('PATIENT OVERVIEW'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Doctor orders'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Doctor orders'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('NPO after midnight'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('NPO after midnight'), findsOneWidget);
  });

  testWidgets('patient essentials are grouped in a compact top card', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: PatientProfilePage(
          repository: _FakePatientRepository(),
          patient: PatientRecord(
            department: SurgeryDepartment.general,
            name: 'مريض تجريبي',
            age: '5 شهر',
            ageRecordedAt: DateTime(2026, 11, 29),
            fileNumber: '12345',
            roomNumber: '8',
            diagnosis: 'تشخيص تجريبي',
            statusLabel: 'مستقر',
            accentColor: Color(0xFF1E6FD9),
            doctor: 'د. أحمد',
            phone: '01012345678',
            signs: ['Fever'],
            symptoms: ['Abdominal pain'],
            pastHistory: ['Diabetes'],
            operationHistory: ['Appendectomy'],
            vitalReadings: [
              VitalReading(
                date: DateTime(2026, 11, 28),
                shift: VitalShift.morning,
                bp: '70/50',
                hr: '100',
                rr: '30',
                spo2: '98',
                temp: '37.0',
                consciousLevel: 'fully conscious',
              ),
              VitalReading(
                date: DateTime(2026, 11, 29),
                shift: VitalShift.morning,
                bp: '70/50',
                hr: '105',
                rr: '24',
                spo2: '98',
                temp: '37.0',
                consciousLevel: 'fully conscious',
              ),
              VitalReading(
                date: DateTime(2026, 11, 29),
                shift: VitalShift.evening,
                bp: '101/66',
                hr: '151',
                rr: '46',
                spo2: '94',
                temp: '38.0',
                consciousLevel: 'drowsy',
              ),
            ],
            drains: [
              DrainRecord(name: 'JP drain', nature: 'Serous', volume: '35'),
            ],
            physicalExamination: 'Abdomen soft and non-tender',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('البيانات الأساسية'), findsOneWidget);
    expect(find.textContaining('5 شهر'), findsOneWidget);
    expect(find.text('الجراحة العامة'), findsNothing);
    expect(find.text('01012345678'), findsNothing);
    expect(find.byTooltip('الاتصال بالمريض'), findsOneWidget);
    final roomCenter = tester.getCenter(find.text('8'));
    final fileCenter = tester.getCenter(find.text('12345'));
    final callCenter = tester.getCenter(find.byTooltip('الاتصال بالمريض'));
    expect((roomCenter.dy - callCenter.dy).abs(), lessThan(24));
    expect((fileCenter.dy - callCenter.dy).abs(), lessThan(24));
    expect(find.text('التشخيص'), findsOneWidget);
    expect(find.text('رقم الملف'), findsOneWidget);
    expect(find.text('الحالة'), findsOneWidget);
    expect(find.text('Signs'), findsOneWidget);
    expect(find.text('Fever'), findsOneWidget);
    final signsAudit = find.byTooltip('سجل تعديل: Signs');
    await tester.ensureVisible(signsAudit);
    await tester.tap(signsAudit);
    await tester.pumpAndSettle();
    expect(find.text('لا يوجد سجل سابق لهذا الحقل.'), findsOneWidget);
    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.text('Symptoms'), findsOneWidget);
    expect(find.text('Abdominal pain'), findsOneWidget);
    expect(find.text('Past history'), findsOneWidget);
    expect(find.text('Diabetes'), findsOneWidget);
    expect(find.text('Operation history'), findsOneWidget);
    expect(find.text('Appendectomy'), findsOneWidget);
    expect(find.byType(Divider), findsAtLeastNWidgets(2));
    expect(find.text('ملخص الحالة'), findsNothing);
    expect(find.text('PATIENT OVERVIEW'), findsNothing);
    const sectionBackgrounds = {
      'Complaint': 0xFFFFF1F2,
      'History': 0xFFF3F0FF,
      'المتابعة اليومية': 0xFFEFF6FF,
      'التحاليل المعملية': 0xFFECFDF5,
      'الأشعة والفحوصات': 0xFFECFEFF,
      'Last operative details': 0xFFFFF7E6,
      'العلاج الحالي': 0xFFFFF0F6,
      'Doctor orders': 0xFFF0FDFA,
    };
    for (final section in sectionBackgrounds.entries) {
      final title = find.text(section.key);
      await tester.scrollUntilVisible(
        title,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      final background = find.ancestor(
        of: title,
        matching: find.byWidgetPredicate((widget) {
          if (widget is! Container) return false;
          final decoration = widget.decoration;
          return decoration is BoxDecoration &&
              decoration.color?.toARGB32() == section.value;
        }),
      );
      expect(background, findsOneWidget, reason: section.key);
      if (section.key == 'المتابعة اليومية') {
        expect(
          find.text(
            'الأحمر يعني أن القراءة خارج المجال المرجعي، وليس تشخيصًا.',
          ),
          findsNothing,
        );
        expect(find.text('↑5'), findsOneWidget);
        expect(
          tester.widget<Text>(find.text('151')).style?.color,
          const Color(0xFFB91C1C),
        );
        expect(
          tester.widget<Text>(find.text('105')).style?.color,
          const Color(0xFF16324F),
        );
        expect(
          tester.widget<Text>(find.text('101/66')).style?.color,
          const Color(0xFF16324F),
        );
        expect(
          tester.widget<Text>(find.text('24')).style?.color,
          const Color(0xFFB91C1C),
        );
        expect(
          tester.widget<Text>(find.text('94')).style?.color,
          const Color(0xFFB91C1C),
        );
        expect(find.byTooltip('سجل تعديل: BP - صباحًا'), findsOneWidget);
        expect(find.text('2026/11/28'), findsOneWidget);
        expect(find.textContaining('HR ص 100'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('2026/11/28')).dy,
          lessThan(tester.getTopLeft(find.text('2026/11/29')).dy),
        );
        expect(find.text('100'), findsNothing);
        await tester.ensureVisible(find.text('2026/11/28'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('2026/11/28'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('100'));
        expect(find.text('100'), findsOneWidget);
        final bloodPressureAudit = find
            .byTooltip('سجل تعديل: BP - صباحًا')
            .last;
        await tester.ensureVisible(bloodPressureAudit);
        await tester.tap(bloodPressureAudit);
        await tester.pumpAndSettle();
        expect(find.text('لا يوجد سجل سابق لهذا الحقل.'), findsOneWidget);
        await tester.tap(find.text('إغلاق'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('2026/11/28'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('2026/11/28'));
        await tester.pumpAndSettle();
        expect(find.text('100'), findsNothing);
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('adult vital readings use adult reference ranges', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: PatientProfilePage(
          repository: _FakePatientRepository(),
          patient: PatientRecord(
            name: 'مريض بالغ',
            age: '20 سنة',
            ageRecordedAt: DateTime(2026, 11, 29),
            fileNumber: '',
            roomNumber: '',
            diagnosis: '',
            statusLabel: '',
            accentColor: const Color(0xFF1E6FD9),
            vitalReadings: [
              VitalReading(
                date: DateTime(2026, 11, 29),
                shift: VitalShift.morning,
                bp: '146/95',
                hr: '101',
                rr: '18',
                spo2: '95',
                temp: '37.0',
                consciousLevel: 'fully conscious',
              ),
              VitalReading(
                date: DateTime(2026, 11, 29),
                shift: VitalShift.evening,
                bp: '90/50',
                hr: '80',
                rr: '16',
                spo2: '98',
                temp: '37.0',
                consciousLevel: 'fully conscious',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('المتابعة اليومية'),
      250,
      scrollable: find.byType(Scrollable).first,
    );

    expect(
      tester.widget<Text>(find.text('101')).style?.color,
      const Color(0xFFB91C1C),
    );
    expect(
      tester.widget<Text>(find.text('18')).style?.color,
      const Color(0xFF16324F),
    );
    expect(
      tester.widget<Text>(find.text('146/95')).style?.color,
      const Color(0xFFB91C1C),
    );
    expect(
      tester.widget<Text>(find.text('90/50')).style?.color,
      const Color(0xFF16324F),
    );
  });
}

class _FakeObgynPatientRepository implements ObgynPatientRepository {
  _FakeObgynPatientRepository(Iterable<ClinicPatient> initialPatients)
    : patients = List.of(initialPatients);

  final List<ClinicPatient> patients;
  final List<ClinicPatient> savedPatients = [];
  int fetchCount = 0;

  @override
  Future<List<ClinicPatient>> fetchPatients() async {
    fetchCount++;
    return List.of(patients);
  }

  @override
  Future<ClinicPatient> savePatient(ClinicPatient patient) async {
    final saved = ClinicPatient.fromJson({
      ...patient.toJson(),
      'id': 'saved-patient',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    savedPatients.add(saved);
    patients.insert(0, saved);
    return saved;
  }

  final Map<String, List<String>> storedImages = {};

  @override
  Future<String> uploadImage(
    String patientId,
    Uint8List bytes,
    String fileName,
    String contentType,
  ) async => '$patientId/$fileName';

  @override
  Future<String> imageUrl(String path) async => 'https://example.test/$path';

  @override
  Future<void> updateImages(String patientId, List<String> images) async {
    storedImages[patientId] = images;
  }

  @override
  Future<void> removeImages(List<String> paths) async {}

  final List<ObgynVisit> visits = [];
  final List<ObgynUltrasound> scans = [];

  @override
  Future<List<ObgynVisit>> fetchVisits(String patientId) async => [
    for (final visit in visits)
      if (visit.patientId == patientId) visit,
  ];

  @override
  Future<ObgynVisit> addVisit(ObgynVisit visit) async {
    final saved = ObgynVisit.fromJson({
      ...visit.toJson(),
      'id': 'visit-${visits.length + 1}',
    });
    visits.add(saved);
    return saved;
  }

  @override
  Future<void> deleteVisit(String visitId) async =>
      visits.removeWhere((visit) => visit.id == visitId);

  @override
  Future<List<ObgynUltrasound>> fetchUltrasounds(String patientId) async => [
    for (final scan in scans)
      if (scan.patientId == patientId) scan,
  ];

  @override
  Future<ObgynUltrasound> addUltrasound(ObgynUltrasound scan) async {
    final saved = ObgynUltrasound.fromJson({
      ...scan.toJson(),
      'id': 'scan-${scans.length + 1}',
    });
    scans.add(saved);
    return saved;
  }

  @override
  Future<void> deleteUltrasound(ObgynUltrasound scan) async =>
      scans.removeWhere((item) => item.id == scan.id);

  final List<String> deletedPatients = [];
  final Map<String, Uint8List> documents = {};

  @override
  Future<void> deletePatient(ClinicPatient patient) async {
    deletedPatients.add(patient.id ?? '');
    patients.removeWhere((item) => item.id == patient.id);
  }

  @override
  Future<String> uploadDocument(
    String patientId,
    Uint8List bytes,
    String fileName,
  ) async {
    final path = 'documents/$patientId/$fileName';
    documents[path] = bytes;
    return path;
  }

  @override
  Future<String> documentUrl(String path) async => 'https://example.test/$path';
}

class _FakePatientRepository extends SurgeryPatientRepository {
  final List<PatientRecord> saved = [];

  @override
  Future<List<PatientRecord>> fetchPatients(String department) async =>
      saved.where((patient) => patient.department == department).toList();

  @override
  Future<PatientRecord> savePatient(PatientRecord patient) async {
    final stored = PatientRecord.fromJson({
      ...patient.toJson(),
      'id': patient.id ?? 'patient-${saved.length + 1}',
    });
    saved
      ..removeWhere((item) => item.id == stored.id)
      ..insert(0, stored);
    return stored;
  }

  @override
  Future<void> removeFiles(List<String> paths) async {}
}

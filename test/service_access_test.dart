import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/main.dart';
import 'package:hospmaster/parameters/medical_formulas_page.dart';
import 'package:hospmaster/surgery/patient_follow_up_sheet_page.dart';

ServiceAccessEntry entry(
  String service,
  AccessStatus status, {
  String? userId,
  String email = 'doc@example.com',
}) => ServiceAccessEntry(
  id: '$service-$email',
  userId: userId,
  email: email,
  service: HospService.fromKey(service),
  status: status,
);

void main() {
  group('ServiceAccess', () {
    test('specialty clinics are registered as independent services', () {
      expect(
        HospService.values.map((service) => service.key),
        containsAll([
          'bariatric_surgery_clinic',
          'internal_medicine_clinic',
          'nutrition_clinic',
        ]),
      );
    });

    test('only approved services of the signed-in user are allowed', () {
      final access = ServiceAccess.forUser(
        [
          entry('oncology_surgery', AccessStatus.approved, userId: 'u1'),
          entry('general_surgery', AccessStatus.pending, userId: 'u1'),
          entry('obgyn_clinic', AccessStatus.approved, email: 'other@x.com'),
        ],
        isAdmin: false,
        userId: 'u1',
        email: 'Doc@Example.com',
      );

      expect(access.approved, {HospService.oncologySurgery});
      expect(access.hasAccess, isTrue);
      expect(access.statuses[HospService.generalSurgery], AccessStatus.pending);
    });

    test('admin-added email rows apply before the user has a user id', () {
      final access = ServiceAccess.forUser(
        [entry('pediatric_surgery', AccessStatus.approved)],
        isAdmin: false,
        userId: 'u2',
        email: 'doc@example.com',
      );

      expect(access.approved, {HospService.pediatricSurgery});
    });

    test('approved access retains its assigned workspace code', () {
      final access = ServiceAccess.forUser(
        [
          ServiceAccessEntry.fromRow({
            'id': 'grouped-obgyn',
            'user_id': 'u1',
            'email': 'doc@example.com',
            'service': 'obgyn_clinic',
            'status': 'approved',
            'workspace_id': 'workspace-1',
            'service_workspaces': {'code': 'HM-ABC123'},
          }),
        ],
        isAdmin: false,
        userId: 'u1',
        email: 'doc@example.com',
      );

      expect(access.workspaceIds[HospService.obgynClinic], 'workspace-1');
      expect(access.workspaceCodes[HospService.obgynClinic], 'HM-ABC123');
    });

    test('approved service uses its workspace display name', () {
      final service = HospService.obgynClinic;
      final entry = ServiceAccessEntry.fromRow(
        {
          'id': 'named-obgyn',
          'user_id': 'u1',
          'email': 'doc@example.com',
          'service': service.key,
          'status': 'approved',
          'workspace_id': 'workspace-1',
          'service_workspaces': {
            'code': 'HM-ABC123',
            'display_name': 'عيادة د. أحمد',
          },
        },
        availableServices: [service],
      );
      final access = ServiceAccess.forUser(
        [entry],
        isAdmin: false,
        userId: 'u1',
        email: 'doc@example.com',
        availableServices: [service],
      );

      expect(access.approved.single.label(true), 'عيادة د. أحمد');
      expect(access.approved.single, service);
      expect(access.workspaceCodes[service], 'HM-ABC123');
    });

    test(
      'custom surgery departments are available as independent services',
      () {
        final service = HospService.customDepartment(
          id: 'department-id',
          name: 'جراحة تجريبية',
        );
        final access = ServiceAccess.forUser(
          [
            ServiceAccessEntry(
              id: 'custom-service',
              email: 'doc@example.com',
              service: service,
              status: AccessStatus.approved,
            ),
          ],
          isAdmin: false,
          userId: 'u1',
          email: 'doc@example.com',
          availableServices: [...HospService.values, service],
        );

        expect(access.approved, {service});
        expect(access.availableServices, contains(service));
        expect(
          HospService.fromKey(service.key, additionalServices: [service]),
          service,
        );
      },
    );

    test('pending or rejected rows give no access; admins get everything', () {
      final entries = [
        entry('general_surgery', AccessStatus.pending, userId: 'u1'),
        entry('obgyn_clinic', AccessStatus.rejected, userId: 'u1'),
      ];

      expect(
        ServiceAccess.forUser(
          entries,
          isAdmin: false,
          userId: 'u1',
          email: 'doc@example.com',
        ).hasAccess,
        isFalse,
      );
      expect(
        ServiceAccess.forUser(
          const [],
          isAdmin: true,
          userId: 'admin',
          email: 'a@x.com',
        ).approved,
        HospService.values.toSet(),
      );
    });
  });

  group('formatLastSeen', () {
    final now = DateTime.utc(2026, 11, 27, 12);

    test('shows relative time and a never-seen fallback', () {
      expect(formatLastSeen(null, false, now: now), 'Never seen');
      expect(
        formatLastSeen(
          now.subtract(const Duration(minutes: 5)),
          false,
          now: now,
        ),
        '5 min ago',
      );
      expect(
        formatLastSeen(now.subtract(const Duration(hours: 3)), true, now: now),
        'منذ 3 ساعة',
      );
    });
  });

  testWidgets('five quick taps on the logo open the protected admin panel', (
    tester,
  ) async {
    await tester.pumpWidget(const HospMasterApp());

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byType(Image));
    }
    await tester.pumpAndSettle();
    expect(find.text('لوحة تحكم المدير'), findsNothing);

    await tester.tap(find.byType(Image));
    await tester.pumpAndSettle();
    expect(find.text('لوحة تحكم المدير'), findsOneWidget);
    expect(find.text('المستخدمون والطلبات'), findsNothing);
  });

  testWidgets('dashboard shows only the approved services', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HospitalDashboard(
          services: <HospService>{HospService.oncologySurgery},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('إدارة العيادات'), findsNothing);
    expect(find.text('العيادات'), findsNothing);
    expect(find.text('المعايير الطبية'), findsNothing);

    await tester.tap(find.text('إدارة المستشفيات'));
    await tester.pumpAndSettle();
    expect(find.text('Waiting Lists'), findsNothing);

    await tester.ensureVisible(find.text('إدارة الأقسام'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدارة الأقسام'));
    await tester.pumpAndSettle();

    expect(find.text('جراحة الأورام'), findsOneWidget);
    expect(find.text('الجراحة العامة'), findsNothing);
  });

  testWidgets('dashboard displays the assigned service name', (tester) async {
    final service = HospService.obgynClinic.withDisplayName('عيادة د. أحمد');
    await tester.pumpWidget(
      MaterialApp(home: HospitalDashboard(services: <HospService>{service})),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('إدارة العيادات'));
    await tester.pumpAndSettle();

    expect(find.text('عيادة د. أحمد'), findsNWidgets(2));
  });

  testWidgets('each newer specialty clinic opens the clinic manager', (
    tester,
  ) async {
    for (final service in [
      HospService.plasticSurgeryClinic,
      HospService.cardiovascularClinic,
      HospService.dermatologyClinic,
      HospService.neurosurgeryClinic,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(service.key),
          home: HospitalDashboard(isGuest: true, services: {service}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('إدارة العيادات'), findsOneWidget);
      await tester.tap(find.text('إدارة العيادات'));
      await tester.pumpAndSettle();
      expect(find.text(service.arabicName), findsOneWidget);
    }
  });

  testWidgets('dermatology hides statistics and revenue without permission', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: HospitalDashboard(
          services: {HospService.dermatologyClinic},
          accountsPermissionLoader: (_) async => false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدارة العيادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عيادة الجلدية'));
    await tester.pumpAndSettle();
    expect(find.text('ملفات المرضى'), findsOneWidget);
    expect(find.text('الإحصائيات'), findsNothing);
    expect(find.text('الإيرادات'), findsNothing);
  });

  testWidgets('clinic stays closed when permission verification fails', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: HospitalDashboard(
          services: {HospService.dermatologyClinic},
          accountsPermissionLoader: (_) async => throw StateError('offline'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدارة العيادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عيادة الجلدية'));
    await tester.pumpAndSettle();
    expect(
      find.text('تعذر التحقق من صلاحيات الإحصائيات والإيرادات.'),
      findsOneWidget,
    );
    expect(find.text('ملفات المرضى'), findsNothing);
  });

  testWidgets('clinic manager lists all three specialty clinics', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HospitalDashboard(
          isGuest: true,
          services: <HospService>{
            HospService.bariatricSurgeryClinic,
            HospService.internalMedicineClinic,
            HospService.nutritionClinic,
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('إدارة العيادات'));
    await tester.tap(find.text('إدارة العيادات'));
    await tester.pumpAndSettle();

    expect(find.text('عيادة جراحات السمنة'), findsOneWidget);
    expect(find.text('عيادة الباطنة'), findsOneWidget);
    expect(find.text('عيادة التغذية'), findsOneWidget);
  });

  testWidgets('department manager uses compact department cards', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HospitalDashboard(
          services: <HospService>{HospService.oncologySurgery},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('إدارة المستشفيات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إدارة الأقسام'));
    await tester.tap(find.text('إدارة الأقسام'));
    await tester.pumpAndSettle();

    expect(find.text('Oncology Surgery'), findsNothing);
    final card = find
        .ancestor(
          of: find.text('جراحة الأورام'),
          matching: find.byType(Material),
        )
        .first;
    expect(tester.getSize(card).height, lessThan(90));
  });

  testWidgets('dashboard and medical formulas stay Arabic without selectors', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HospitalDashboard()));
    await tester.pumpAndSettle();

    expect(find.text('أهلاً دكتور'), findsOneWidget);
    expect(find.byType(DropdownButton<String>), findsNothing);
    expect(find.text('Admin'), findsNothing);
    expect(find.text('English'), findsNothing);

    await tester.pumpWidget(
      const MaterialApp(home: MedicalFormulasPage(isArabic: true)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Switch), findsNothing);
    expect(find.text('English'), findsNothing);
  });

  testWidgets('oncology department opens the shared patient sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HospitalDashboard(
          isGuest: true,
          services: <HospService>{HospService.oncologySurgery},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('إدارة المستشفيات'));
    await tester.tap(find.text('إدارة المستشفيات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إدارة الأقسام'));
    await tester.tap(find.text('إدارة الأقسام').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('جراحة الأورام'));
    await tester.pumpAndSettle();

    expect(find.byType(PatientFollowUpSheetPage), findsOneWidget);
    expect(find.text('قوائم جراحة الأورام'), findsOneWidget);
  });

  testWidgets('a custom department can be added and opens the shared sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: HospitalDashboard(isGuest: true)),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('إدارة المستشفيات'));
    await tester.tap(find.text('إدارة المستشفيات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إدارة الأقسام'));
    await tester.tap(find.text('إدارة الأقسام').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إضافة قسم'));
    await tester.tap(find.text('إضافة قسم'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'اسم القسم'),
      'جراحة تجريبية',
    );
    await tester.tap(find.text('إضافة').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('جراحة تجريبية').last);
    await tester.tap(find.text('جراحة تجريبية').last);
    await tester.pumpAndSettle();

    expect(find.byType(PatientFollowUpSheetPage), findsOneWidget);
    expect(find.text('قوائم جراحة تجريبية'), findsOneWidget);
  });
}

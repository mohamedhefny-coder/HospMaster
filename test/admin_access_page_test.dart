import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/auth/admin_access_page.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _AdminRepository extends ServiceAccessRepository {
  _AdminRepository()
    : super(
        SupabaseClient(
          'https://example.supabase.co',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  bool failDirectory = false;
  final users = [
    const RegisteredUser(
      userId: '1',
      email: 'unassigned@example.com',
      fullName: 'Unassigned Doctor',
    ),
    const RegisteredUser(
      userId: '2',
      email: 'member@example.com',
      fullName: 'Member Doctor',
      suspended: true,
    ),
  ];
  final entries = [
    const ServiceAccessEntry(
      id: 'access-1',
      email: 'member@example.com',
      service: HospService.obgynClinic,
      status: AccessStatus.approved,
      workspaceName: 'Clinic One',
      workspaceCode: 'CODE1',
    ),
  ];
  String? revokedId;
  String? grantedEmail;
  List<ServiceWorkspaceAssignment>? grantedAssignments;
  final List<AccountManagementRequest> accountRequests = [];
  String? resolvedRequest;
  bool? requestApproved;

  @override
  Future<void> touchLastSeen() async {}

  @override
  Future<List<ServiceAccessEntry>> listAll() async => entries;

  @override
  Future<List<HospService>> listServices() async => [HospService.obgynClinic];

  @override
  Future<List<RegisteredUser>> listUsersDetailed() async {
    if (failDirectory) throw StateError('directory unavailable');
    return users;
  }

  @override
  Future<List<AccountManagementRequest>> listAccountRequests() async =>
      accountRequests;

  @override
  Future<void> resolveAccountRequest(String id, {required bool approve}) async {
    resolvedRequest = id;
    requestApproved = approve;
    accountRequests.clear();
  }

  @override
  Future<List<ServiceWorkspace>> listWorkspaces(HospService service) async =>
      [];

  @override
  Future<void> grant(
    String email,
    Iterable<ServiceWorkspaceAssignment> assignments,
  ) async {
    grantedEmail = email;
    grantedAssignments = assignments.toList();
  }

  @override
  Future<void> setStatus(String id, AccessStatus status) async {
    revokedId = id;
    entries.clear();
  }
}

void main() {
  Future<void> openAdmin(
    WidgetTester tester,
    _AdminRepository repository,
  ) async {
    tester.view.physicalSize = const Size(700, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: AdminAccessPage(isArabic: false, repository: repository),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'mobile directory includes unassigned users and filters by name',
    (tester) async {
      final repository = _AdminRepository();
      await openAdmin(tester, repository);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Users'));
      await tester.pumpAndSettle();

      expect(find.text('Unassigned Doctor'), findsOneWidget);
      expect(find.text('Grant service'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Unassigned Doctor');
      await tester.pumpAndSettle();
      expect(find.text('unassigned@example.com'), findsOneWidget);
      expect(find.text('member@example.com'), findsNothing);
      await tester.tap(find.text('Grant service'));
      await tester.pumpAndSettle();
      expect(find.text('unassigned@example.com'), findsWidgets);
      expect(find.text('Grant service access'), findsOneWidget);
    },
  );

  testWidgets('mobile users show service name and code or an unassigned code', (
    tester,
  ) async {
    final repository = _AdminRepository();
    repository.entries.add(
      const ServiceAccessEntry(
        id: 'pending-1',
        email: 'requester@example.com',
        requesterName: 'Requesting Doctor',
        service: HospService.obgynClinic,
        status: AccessStatus.pending,
      ),
    );
    await openAdmin(tester, repository);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Users'));
    await tester.pumpAndSettle();
    expect(find.text('Member Doctor'), findsOneWidget);
    expect(find.text('Clinic One'), findsOneWidget);
    expect(find.textContaining('Service code: CODE1'), findsOneWidget);
    expect(find.text('Requesting Doctor'), findsOneWidget);
    expect(find.text('Obstetrics & Gynecology Clinic'), findsWidgets);
    expect(find.text('Service code: Not assigned'), findsOneWidget);
  });

  testWidgets('service access can be revoked only after confirmation', (
    tester,
  ) async {
    final repository = _AdminRepository();
    await openAdmin(tester, repository);
    await tester.tap(find.text('Access'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Member Doctor');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obstetrics & Gynecology Clinic'));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Text && widget.data == 'Member Doctor',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('CODE1'), findsOneWidget);
    await tester.tap(find.byTooltip('Revoke access'));
    await tester.pumpAndSettle();
    expect(repository.revokedId, isNull);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repository.revokedId, 'access-1');
  });

  testWidgets('granting an existing service warns before replacing workspace', (
    tester,
  ) async {
    final repository = _AdminRepository();
    await openAdmin(tester, repository);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Access'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obstetrics & Gynecology Clinic'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Grant service'));
    await tester.pumpAndSettle();
    final emailField = find.descendant(
      of: find.byType(DropdownMenu<String>),
      matching: find.byType(TextField),
    );
    await tester.enterText(emailField, 'member@example.com');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Change service workspace'), findsOneWidget);
    expect(repository.grantedEmail, isNull);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repository.grantedEmail, 'member@example.com');
    expect(
      repository.grantedAssignments!.single.service,
      HospService.obgynClinic,
    );
  });

  testWidgets('desktop directory filters suspended and unassigned accounts', (
    tester,
  ) async {
    final repository = _AdminRepository();
    await openAdmin(tester, repository);
    tester.view.physicalSize = const Size(1400, 1200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Users').first);
    await tester.pumpAndSettle();
    expect(find.text('unassigned@example.com'), findsOneWidget);
    expect(find.text('Member Doctor'), findsOneWidget);
    expect(find.text('Clinic One'), findsOneWidget);
    expect(find.text('CODE1'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Suspended'));
    await tester.pumpAndSettle();
    expect(find.text('member@example.com'), findsOneWidget);
    expect(find.text('unassigned@example.com'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'No service'));
    await tester.pumpAndSettle();
    expect(find.text('unassigned@example.com'), findsOneWidget);
    expect(find.text('member@example.com'), findsNothing);
  });

  testWidgets('Arabic service filters work on a narrow screen', (tester) async {
    final repository = _AdminRepository();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: AdminAccessPage(repository: repository)),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(350, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'الصلاحيات'));
    await tester.pumpAndSettle();
    expect(find.text('عيادة النسا والتوليد'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'إدارة مستشفيات'));
    await tester.pumpAndSettle();
    expect(find.text('عيادة النسا والتوليد'), findsNothing);
    expect(find.text('لا توجد نتائج مطابقة'), findsOneWidget);
  });

  testWidgets('admin reviews account deletion requests before approval', (
    tester,
  ) async {
    final repository = _AdminRepository();
    repository.accountRequests.add(
      const AccountManagementRequest(
        id: 'request-1',
        email: 'member@example.com',
        kind: 'delete_account',
        status: 'pending',
      ),
    );
    await openAdmin(tester, repository);
    tester.view.physicalSize = const Size(1400, 1200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account requests'));
    await tester.pumpAndSettle();
    expect(find.text('Account deletion request'), findsOneWidget);
    expect(find.text('member@example.com'), findsOneWidget);
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(repository.resolvedRequest, isNull);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repository.resolvedRequest, 'request-1');
    expect(repository.requestApproved, isTrue);
    expect(find.text('No pending account requests'), findsOneWidget);
  });

  testWidgets('directory failure is shown instead of an incomplete user list', (
    tester,
  ) async {
    final repository = _AdminRepository()..failDirectory = true;
    await openAdmin(tester, repository);
    expect(find.text('Could not load admin data'), findsOneWidget);
    expect(find.text('Could not connect. Please try again.'), findsOneWidget);
  });
}

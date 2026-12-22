import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/auth/account_page.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _AccountRepository extends ServiceAccessRepository {
  _AccountRepository()
    : super(
        SupabaseClient(
          'https://example.supabase.co',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  bool owner = true;
  bool allowed = true;
  bool failMembers = false;
  bool deletionRequested = false;
  bool signedOut = false;
  String? transferredTo;
  String? addedEmail;
  String? addedService;
  String? removedAccessId;
  String? cancelled;
  final List<AccountManagementRequest> extraRequests = [];

  @override
  User? get currentUser => const User(
    id: 'one',
    email: 'one@example.com',
    appMetadata: {},
    userMetadata: {'full_name': 'First Doctor'},
    aud: 'authenticated',
    createdAt: '2026-01-01',
  );

  @override
  Future<List<ServiceAccessEntry>> listMySubscriptions() async => [
    ServiceAccessEntry(
      id: 'access-one',
      email: 'one@example.com',
      service: HospService.obgynClinic,
      status: AccessStatus.approved,
      workspaceId: 'workspace',
      workspaceName: 'Clinic One',
      workspaceCode: 'HM-123',
      workspaceJoinedAt: DateTime(2026, 12, 12),
      decidedAt: DateTime(2026, 12, 20),
    ),
  ];

  @override
  Future<List<WorkspaceMember>> workspaceMembers(String service) async {
    if (failMembers) throw StateError('failed');
    return [
      WorkspaceMember(
        accessId: 'access-one',
        email: 'one@example.com',
        fullName: 'First Doctor',
        isOwner: owner,
        isMe: true,
        canViewAccounts: true,
      ),
      WorkspaceMember(
        accessId: 'access-two',
        email: 'two@example.com',
        fullName: 'Second Doctor',
        isOwner: !owner,
        isMe: false,
        canViewAccounts: allowed,
      ),
    ];
  }

  @override
  Future<List<AccountManagementRequest>> listAccountRequests() async => [
    ...extraRequests,
    if (deletionRequested)
      const AccountManagementRequest(
        id: 'delete',
        email: 'one@example.com',
        kind: 'delete_account',
        status: 'pending',
      ),
    if (cancelled == 'requested')
      const AccountManagementRequest(
        id: 'cancel',
        accessId: 'access-one',
        email: 'one@example.com',
        kind: 'cancel_service',
        status: 'pending',
      ),
  ];

  @override
  Future<void> setMemberAccountsPermission(String accessId, bool value) async {
    expect(accessId, 'access-two');
    allowed = value;
  }

  @override
  Future<void> transferWorkspaceOwner(String accessId) async {
    transferredTo = accessId;
    owner = false;
  }

  @override
  Future<void> addWorkspaceMember(String email, String service) async {
    addedEmail = email;
    addedService = service;
  }

  @override
  Future<void> removeWorkspaceMember(String accessId) async {
    removedAccessId = accessId;
  }

  @override
  Future<void> requestAccountDeletion() async => deletionRequested = true;

  @override
  Future<String> cancelMyService(String accessId, String service) async {
    expect(accessId, 'access-one');
    expect(service, HospService.obgynClinic.key);
    return cancelled = owner ? 'requested' : 'cancelled';
  }

  @override
  Future<void> signOut() async => signedOut = true;
}

void main() {
  Future<void> openAccount(WidgetTester tester, _AccountRepository repo) async {
    tester.view.physicalSize = const Size(700, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: AccountPage(isArabic: false, repository: repo)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows subscription and owner can manage and transfer access', (
    tester,
  ) async {
    final repo = _AccountRepository();
    await openAccount(tester, repo);
    expect(find.text('Clinic One'), findsNothing);
    expect(find.text('Department / clinic: Clinic One'), findsOneWidget);
    expect(find.text('Service code: HM-123'), findsOneWidget);
    expect(find.text('Subscription date: 2026-12-12'), findsOneWidget);
    expect(find.text('Second Doctor'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(repo.allowed, isFalse);
    await tester.tap(find.text('Transfer ownership to Second Doctor'));
    await tester.pumpAndSettle();
    expect(repo.transferredTo, isNull);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repo.transferredTo, 'access-two');
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('owner can add and remove members from the current code', (
    tester,
  ) async {
    final repo = _AccountRepository();
    await openAccount(tester, repo);

    await tester.tap(find.text('Add subscriber to code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'third@example.com');
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    expect(repo.addedEmail, 'third@example.com');
    expect(repo.addedService, HospService.obgynClinic.key);

    await tester.tap(find.byTooltip('Remove from code'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repo.removedAccessId, 'access-two');
  });

  testWidgets('non-owner cannot add or remove code members', (tester) async {
    final repo = _AccountRepository()..owner = false;
    await openAccount(tester, repo);
    expect(find.text('Add subscriber to code'), findsNothing);
    expect(find.byTooltip('Remove from code'), findsNothing);
  });

  testWidgets('owner cancellation and account deletion are reviewed requests', (
    tester,
  ) async {
    final repo = _AccountRepository();
    await openAccount(tester, repo);
    await tester.tap(find.text('Cancel subscription'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repo.cancelled, 'requested');
    expect(repo.signedOut, isFalse);
    expect(find.text('Cancellation pending'), findsOneWidget);
    await tester.tap(find.text('Request account deletion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repo.deletionRequested, isTrue);
    expect(find.text('Account deletion pending'), findsOneWidget);
  });

  testWidgets('non-owner cancellation signs out after cancellation', (
    tester,
  ) async {
    final repo = _AccountRepository()..owner = false;
    await openAccount(tester, repo);
    await tester.tap(find.text('Cancel subscription'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repo.cancelled, 'cancelled');
    expect(repo.signedOut, isTrue);
  });

  testWidgets('member loading errors are not hidden', (tester) async {
    final repo = _AccountRepository()..failMembers = true;
    await openAccount(tester, repo);
    expect(find.text('Could not load account data.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('No active services.'), findsNothing);
  });

  testWidgets('declined account requests are visible and can be resubmitted', (
    tester,
  ) async {
    final repo = _AccountRepository();
    repo.extraRequests.add(
      const AccountManagementRequest(
        id: 'declined',
        email: 'one@example.com',
        kind: 'delete_account',
        status: 'rejected',
      ),
    );
    await openAccount(tester, repo);
    expect(
      find.text(
        'Your previous deletion request was declined. You can submit another.',
      ),
      findsOneWidget,
    );
    expect(find.text('Request account deletion'), findsOneWidget);
  });

  testWidgets('account dashboard fits a narrow Arabic screen', (tester) async {
    final repo = _AccountRepository();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: AccountPage(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('كود الخدمة: HM-123'), findsOneWidget);
    expect(find.text('تاريخ الاشتراك: 2026-12-12'), findsOneWidget);
    expect(find.text('Second Doctor'), findsOneWidget);
  });
}

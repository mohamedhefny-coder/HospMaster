import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hospmaster/auth/account_page.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/shared/contact_us_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef DashboardBuilder =
    Widget Function(
      BuildContext context,
      bool isGuest,
      Set<HospService>? services,
    );

String accessErrorMessage(Object error, bool isArabic) {
  if (error is FunctionException) {
    if (error.status == 404) {
      return isArabic
          ? 'دالة admin-create-user غير منشورة. شغّل: supabase functions deploy admin-create-user'
          : 'The admin-create-user function is not deployed. Run: supabase functions deploy admin-create-user';
    }
    final details = error.details;
    if (details is Map && details['error'] is String) {
      return details['error'] as String;
    }
  }
  final text = error.toString();
  if (text.contains('Transfer workspace ownership before removing the owner')) {
    return isArabic
        ? 'يجب أن ينقل المالك ملكية الكود إلى مشترك آخر قبل تنفيذ الطلب.'
        : 'The owner must transfer the code to another subscriber before this request can be completed.';
  }
  if (text.contains('Account has dependent records or owned storage objects')) {
    return isArabic
        ? 'يتعذر الحذف لوجود ملفات أو سجلات مرتبطة بالحساب. أعد تعيين ملكية الملفات عبر واجهة التخزين أو عالج الارتباطات أولًا؛ لم تُحذف البيانات.'
        : 'Deletion is blocked by owned files or dependent records. Reassign file ownership using the Storage API or resolve dependencies first; no data was deleted.';
  }
  if (text.contains('new owner must be an active registered account')) {
    return isArabic
        ? 'يجب أن يكون المالك الجديد حسابًا مسجلًا ونشطًا.'
        : 'The new owner must be an active registered account.';
  }
  if (text.contains('already has access to a different code')) {
    return isArabic
        ? 'هذا المشترك لديه صلاحية على كود آخر لهذه الخدمة. لا يمكن نقله إلى كودك تلقائيًا.'
        : 'This subscriber already has access to another code for this service and cannot be moved automatically.';
  }
  if (text.contains('Only the workspace owner can add subscribers') ||
      text.contains('Only the workspace owner can remove subscribers')) {
    return isArabic
        ? 'إدارة مشتركي الكود متاحة لمالكه فقط.'
        : 'Only the code owner can manage its subscribers.';
  }
  if (text.contains('Enter a valid email address')) {
    return isArabic
        ? 'أدخل بريدًا إلكترونيًا صحيحًا.'
        : 'Enter a valid email address.';
  }
  if (text.contains('Sync pending changes before cancelling')) {
    return isArabic
        ? 'زامن التغييرات المعلّقة قبل إلغاء الاشتراك.'
        : 'Sync pending changes before cancelling the subscription.';
  }
  if (text.contains('account_management_requests') ||
      text.contains('request_account_deletion') ||
      text.contains('cancel_my_service') ||
      text.contains('transfer_workspace_owner') ||
      text.contains('admin_resolve_account_request') ||
      text.contains('workspace_members')) {
    return isArabic
        ? 'ميزة إدارة الحساب غير مفعّلة. شغّل ترحيل 20261221_account_dashboard.sql ثم أعد المحاولة.'
        : 'Account management is not enabled. Run the 20261221_account_dashboard.sql migration and try again.';
  }
  if (text.contains('ensure_admin_service_workspaces') ||
      text.contains('owner_add_workspace_member') ||
      text.contains('owner_remove_workspace_member')) {
    return isArabic
        ? 'تشغيل الأكواد وإدارة المشتركين غير مفعّل. شغّل supabase/migrations/20261222_manager_service_workspaces.sql في Supabase ثم أعد المحاولة.'
        : 'Manager codes and subscriber management are not enabled. Run supabase/migrations/20261222_manager_service_workspaces.sql in Supabase and try again.';
  }
  if (text.contains('admin_list_users_detailed') ||
      text.contains('admin_set_suspended') ||
      text.contains('admin_delete_user')) {
    return isArabic
        ? 'ميزة إدارة الحسابات غير مفعلة. شغّل supabase/migrations/20261220_account_controls.sql في Supabase ثم أعد المحاولة.'
        : 'Account controls are not enabled. Run supabase/migrations/20261220_account_controls.sql in Supabase and try again.';
  }
  if (text.contains('admin_grant_service') ||
      text.contains('p_display_name') ||
      text.contains('display_name')) {
    return isArabic
        ? 'ميزة أسماء مساحات الخدمة غير مفعلة. شغّل supabase/migrations/20261205_named_service_workspaces.sql في Supabase ثم أعد المحاولة.'
        : 'Named service workspaces are not enabled. Run supabase/migrations/20261205_named_service_workspaces.sql in Supabase and try again.';
  }
  if (text.contains('service_workspaces') ||
      text.contains('admin_resolve_service_access') ||
      text.contains('current_workspace_id')) {
    return isArabic
        ? 'ميزة أكواد مساحات الخدمة غير مفعلة. شغّل supabase/migrations/20261203_service_workspaces.sql في Supabase ثم أعد المحاولة.'
        : 'Service workspace codes are not enabled. Run supabase/migrations/20261203_service_workspaces.sql in Supabase and try again.';
  }
  if (text.contains('requester_name') || text.contains('admin_reply')) {
    return isArabic
        ? 'شغّل supabase/migrations/20261220_service_request_details.sql في Supabase ثم أعد المحاولة.'
        : 'Run supabase/migrations/20261220_service_request_details.sql in Supabase and try again.';
  }
  if (text.contains('PGRST205') || text.contains('service_access')) {
    return isArabic
        ? 'جدول service_access غير موجود. شغّل ملف supabase/migrations/20261118_service_access.sql في Supabase ثم أعد المحاولة.'
        : 'The service_access table is missing. Run supabase/migrations/20261118_service_access.sql in Supabase and try again.';
  }
  if (text.contains('surgery_departments')) {
    return isArabic
        ? 'جدول surgery_departments غير موجود. شغّل ملف supabase/migrations/20261129_surgery_departments.sql ثم أعد المحاولة.'
        : 'The surgery_departments table is missing. Run supabase/migrations/20261129_surgery_departments.sql and try again.';
  }
  if (text.contains('23505')) {
    return isArabic
        ? 'هذا الطلب موجود بالفعل.'
        : 'This request already exists.';
  }
  return isArabic
      ? 'تعذر الاتصال. حاول مرة أخرى.'
      : 'Could not connect. Please try again.';
}

/// Opens the dashboard for a signed-in subscriber with only the services an
/// admin approved. Users without any approved service see the request page
/// until an admin accepts them.
class SubscriberGate extends StatefulWidget {
  const SubscriberGate({
    super.key,
    required this.dashboardBuilder,
    required this.signedOutBuilder,
    this.isArabic = true,
  });

  final DashboardBuilder dashboardBuilder;
  final WidgetBuilder signedOutBuilder;
  final bool isArabic;

  @override
  State<SubscriberGate> createState() => _SubscriberGateState();
}

class _SubscriberGateState extends State<SubscriberGate> {
  ServiceAccess? _access;
  bool _suspended = false;
  Object? _error;
  StreamSubscription<AuthState>? _authSub;
  Timer? _presenceTimer;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedOut && mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: widget.signedOutBuilder),
          (_) => false,
        );
      }
    });
    final repository = ServiceAccessRepository();
    repository.touchLastSeen();
    _presenceTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => repository.touchLastSeen(),
    );
    _load();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _presenceTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final repository = ServiceAccessRepository();
      final access = await repository.loadMine();
      final suspended = !access.isAdmin && await repository.isMySuspended();
      if (mounted) {
        setState(() {
          _access = access;
          _suspended = suspended;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = _access;
    if (access != null && _suspended) {
      return Directionality(
        textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 64,
                      color: Color(0xFFB45309),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr('حسابك مجمّد', 'Your account is frozen'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'تم تعليق حسابك مؤقتاً. تواصل معنا لإعادة التفعيل.',
                        'Your account is temporarily suspended. Contact us to reactivate it.',
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () =>
                          showContactDialog(context, isArabic: widget.isArabic),
                      icon: const Icon(Icons.support_agent_rounded),
                      label: Text(tr('وسائل التواصل', 'Contact us')),
                    ),
                    TextButton(
                      onPressed: _load,
                      child: Text(tr('تحديث', 'Refresh')),
                    ),
                    TextButton(
                      onPressed: () => Supabase.instance.client.auth.signOut(),
                      child: Text(tr('تسجيل الخروج', 'Sign out')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (access != null && access.hasAccess) {
      return widget.dashboardBuilder(context, false, access.approved);
    }
    if (access != null) {
      return ServiceRequestPage(
        isArabic: widget.isArabic,
        initialAccess: access,
        onApproved: (updated) => setState(() => _access = updated),
      );
    }
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Center(
          child: _error == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        accessErrorMessage(_error!, widget.isArabic),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _load,
                        child: Text(tr('إعادة المحاولة', 'Retry')),
                      ),
                      TextButton(
                        onPressed: () =>
                            Supabase.instance.client.auth.signOut(),
                        child: Text(tr('تسجيل الخروج', 'Sign out')),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// Lets a user pick the services they want and shows the status of earlier
/// requests. [onApproved] fires when a refresh finds at least one approved
/// service.
class ServiceRequestPage extends StatefulWidget {
  const ServiceRequestPage({
    super.key,
    this.isArabic = true,
    this.initialAccess,
    this.onApproved,
  });

  final bool isArabic;
  final ServiceAccess? initialAccess;
  final ValueChanged<ServiceAccess>? onApproved;

  @override
  State<ServiceRequestPage> createState() => _ServiceRequestPageState();
}

class _ServiceRequestPageState extends State<ServiceRequestPage> {
  late ServiceAccess? _access = widget.initialAccess;
  final Set<HospService> _selected = {};
  final _nameController = TextEditingController();
  ServiceCategory? _category;
  bool _busy = false;
  String? _error;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    if (_access == null) _refresh();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final access = await ServiceAccessRepository().loadMine();
      if (!mounted) return;
      setState(() {
        _access = access;
        _busy = false;
      });
      if (access.hasAccess) widget.onApproved?.call(access);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = accessErrorMessage(e, widget.isArabic);
      });
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ServiceAccessRepository().request(
        _selected,
        requesterName: _nameController.text,
      );
      _selected.clear();
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = accessErrorMessage(e, widget.isArabic);
      });
    }
  }

  Color _statusColor(AccessStatus status) => switch (status) {
    AccessStatus.approved => const Color(0xFF15803D),
    AccessStatus.rejected => const Color(0xFFB91C1C),
    AccessStatus.pending => const Color(0xFFB45309),
  };

  @override
  Widget build(BuildContext context) {
    final access = _access;
    final hasPending =
        access?.statuses.values.contains(AccessStatus.pending) ?? false;
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('خدماتي', 'My services')),
          actions: [
            IconButton(
              tooltip: tr('حسابي', 'My account'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AccountPage(isArabic: widget.isArabic),
                ),
              ),
              icon: const Icon(Icons.account_circle_outlined),
            ),
            IconButton(
              tooltip: tr('تحديث', 'Refresh'),
              onPressed: _busy ? null : _refresh,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: tr('تسجيل الخروج', 'Sign out'),
              onPressed: () => Supabase.instance.client.auth.signOut(),
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr(
                      'اختر الخدمة التي تريد الاشتراك فيها، وسيصلك الوصول بعد موافقة المسؤول.',
                      'Choose the services you need. Access starts once an admin approves your request.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (hasPending) ...[
                    const SizedBox(height: 12),
                    Text(
                      tr(
                        'طلبك قيد المراجعة. اضغط تحديث للتحقق من الموافقة.',
                        'Your request is under review. Tap refresh to check for approval.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFB45309)),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (access == null)
                    const Center(child: CircularProgressIndicator())
                  else if (_category == null) ...[
                    for (final category in ServiceCategory.values)
                      Card(
                        child: ListTile(
                          leading: Icon(category.icon),
                          title: Text(category.label(widget.isArabic)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => setState(() => _category = category),
                        ),
                      ),
                    for (final service in access.availableServices)
                      if (access.statuses[service] != null)
                        _serviceTile(
                          service,
                          access.statuses[service],
                          access.workspaceCodes[service],
                          access.replies[service],
                        ),
                  ] else ...[
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _category = null),
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: Text(_category!.label(widget.isArabic)),
                      ),
                    ),
                    for (final service in access.availableServices)
                      if (_category!.includes(service))
                        _serviceTile(
                          service,
                          access.statuses[service],
                          access.workspaceCodes[service],
                          access.replies[service],
                        ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameController,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: tr('الاسم', 'Your name'),
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed:
                        _busy ||
                            _selected.isEmpty ||
                            _nameController.text.trim().isEmpty
                        ? null
                        : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(tr('إرسال الطلب', 'Send request')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _serviceTile(
    HospService service,
    AccessStatus? status,
    String? workspaceCode,
    String? reply,
  ) {
    if (status != null) {
      return Card(
        child: ListTile(
          leading: Icon(service.icon),
          title: Text(service.label(widget.isArabic)),
          subtitle: reply != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reply,
                      style: const TextStyle(color: Color(0xFFB45309)),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          showContactDialog(context, isArabic: widget.isArabic),
                      icon: const Icon(Icons.support_agent_rounded, size: 18),
                      label: Text(tr('وسائل التواصل', 'Contact us')),
                    ),
                  ],
                )
              : workspaceCode == null
              ? null
              : Text(
                  '${tr('كود المشاركة', 'Workspace code')}: $workspaceCode',
                  textDirection: TextDirection.ltr,
                ),
          trailing: Text(
            status.label(widget.isArabic),
            style: TextStyle(
              color: _statusColor(status),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }
    return Card(
      child: CheckboxListTile(
        secondary: Icon(service.icon),
        title: Text(service.label(widget.isArabic)),
        value: _selected.contains(service),
        onChanged: _busy
            ? null
            : (value) => setState(() {
                if (value ?? false) {
                  _selected.add(service);
                } else {
                  _selected.remove(service);
                }
              }),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/auth/subscriber_gate.dart';

class _AddWorkspaceMemberDialog extends StatefulWidget {
  const _AddWorkspaceMemberDialog({required this.isArabic});

  final bool isArabic;

  @override
  State<_AddWorkspaceMemberDialog> createState() =>
      _AddWorkspaceMemberDialogState();
}

class _AddWorkspaceMemberDialogState extends State<_AddWorkspaceMemberDialog> {
  late final _email = TextEditingController();

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('إضافة مشترك للكود', 'Add subscriber to code')),
    content: TextField(
      controller: _email,
      autofocus: true,
      keyboardType: TextInputType.emailAddress,
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(
        labelText: tr('البريد الإلكتروني', 'Email'),
        helperText: tr(
          'سيُضاف إلى كود هذه الخدمة فقط.',
          'They will be added to this service code only.',
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('إلغاء', 'Cancel')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _email.text.trim()),
        child: Text(tr('إضافة', 'Add')),
      ),
    ],
  );
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key, this.isArabic = true, this.repository});

  final bool isArabic;
  final ServiceAccessRepository? repository;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountData {
  const _AccountData(this.subscriptions, this.requests);

  final List<(ServiceAccessEntry, List<WorkspaceMember>)> subscriptions;
  final List<AccountManagementRequest> requests;
}

class _AccountPageState extends State<AccountPage> {
  late final _repository = widget.repository ?? ServiceAccessRepository();
  late Future<_AccountData> _future = _load();
  bool _busy = false;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  Future<_AccountData> _load() async {
    final subscriptions = await _repository.listMySubscriptions();
    final requests = await _repository.listAccountRequests();
    final groups = <(ServiceAccessEntry, List<WorkspaceMember>)>[];
    for (final entry in subscriptions) {
      if (entry.service == null || entry.workspaceId == null) {
        throw StateError('An approved subscription has no valid workspace.');
      }
      groups.add((
        entry,
        await _repository.workspaceMembers(entry.service!.key),
      ));
    }
    return _AccountData(groups, requests);
  }

  void _refresh() => setState(() => _future = _load());

  Future<bool> _confirm(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('تراجع', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('تأكيد', 'Confirm')),
          ),
        ],
      ),
    );
    return result == true && mounted;
  }

  Future<void> _perform(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(accessErrorMessage(error, widget.isArabic))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _transfer(WorkspaceMember member) async {
    if (!await _confirm(
      tr('نقل الملكية', 'Transfer ownership'),
      tr(
        'ستنتقل ملكية الكود إلى ${member.email} ولن تتمكن من إدارة الصلاحيات بعد ذلك.',
        'Ownership will transfer to ${member.email}; you will no longer manage permissions.',
      ),
    )) {
      return;
    }
    await _perform(
      () => _repository.transferWorkspaceOwner(member.accessId),
      tr('تم نقل الملكية', 'Ownership transferred'),
    );
  }

  Future<void> _addMember(HospService service) async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _AddWorkspaceMemberDialog(isArabic: widget.isArabic),
    );
    if (email == null || !mounted) return;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'أدخل بريدًا إلكترونيًا صحيحًا.',
              'Enter a valid email address.',
            ),
          ),
        ),
      );
      return;
    }
    await _perform(
      () => _repository.addWorkspaceMember(email, service.key),
      tr('تمت إضافة المشترك إلى الكود', 'Subscriber added to the code'),
    );
  }

  Future<void> _removeMember(WorkspaceMember member) async {
    if (!await _confirm(
      tr('إزالة المشترك من الكود', 'Remove subscriber from code'),
      tr(
        'سيُسحب وصول ${member.email} إلى هذا الكود فقط، ولن تُحذف بيانات الكود.',
        '${member.email} will lose access to this code only. Code data will not be deleted.',
      ),
    )) {
      return;
    }
    await _perform(
      () => _repository.removeWorkspaceMember(member.accessId),
      tr('تمت إزالة المشترك من الكود', 'Subscriber removed from the code'),
    );
  }

  Future<void> _cancel(ServiceAccessEntry entry, bool isOwner) async {
    if (!await _confirm(
      tr('إلغاء الاشتراك', 'Cancel subscription'),
      isOwner
          ? tr(
              'سيُرسل طلب للمدير. إذا كان هناك مشتركون آخرون، انقل الملكية أولًا قبل موافقة المدير. لن تُحذف السجلات المشتركة.',
              'A request will be sent to the admin. Transfer ownership first if other subscribers remain. Shared records are retained.',
            )
          : tr(
              'سيُلغى اشتراكك في هذه الخدمة وسيتم تسجيل خروجك لتحديث صلاحياتك. لن تُحذف السجلات المشتركة.',
              'Your subscription will be cancelled and you will be signed out to refresh access. Shared records are retained.',
            ),
    )) {
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await _repository.cancelMyService(
        entry.id,
        entry.service!.key,
      );
      if (!mounted) return;
      if (result == 'requested') {
        _refresh();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('أُرسل الطلب إلى المدير', 'Request sent to the admin'),
            ),
          ),
        );
      } else {
        try {
          await _repository.signOut();
          if (mounted) Navigator.of(context).maybePop();
        } catch (_) {
          if (!mounted) return;
          _refresh();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tr(
                  'أُلغي الاشتراك، لكن تعذر تسجيل الخروج. سجّل خروجك يدويًا.',
                  'Subscription cancelled, but sign-out failed. Please sign out manually.',
                ),
              ),
            ),
          );
        }
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(accessErrorMessage(error, widget.isArabic))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestDeletion() async {
    if (!await _confirm(
      tr('طلب حذف الحساب', 'Request account deletion'),
      tr(
        'سيُرسل طلب للمدير. بعد الموافقة سيُحذف حسابك وصلاحياتك فقط، وتبقى السجلات المشتركة. انقل ملكية أي كود يضم مشتركين آخرين قبل الموافقة.',
        'The admin will review your request. Approval deletes your account and access, not shared records. Transfer ownership of any shared code first.',
      ),
    )) {
      return;
    }
    await _perform(
      _repository.requestAccountDeletion,
      tr('أُرسل طلب حذف الحساب', 'Account deletion requested'),
    );
  }

  String _date(DateTime? date) {
    if (date == null) return tr('غير متاح', 'Unavailable');
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}';
  }

  @override
  Widget build(BuildContext context) {
    final user = _repository.currentUser;
    final name =
        (user?.userMetadata?['full_name'] ?? user?.userMetadata?['name'] ?? '')
            .toString()
            .trim();
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('لوحة حسابي', 'My account dashboard')),
          actions: [
            IconButton(
              tooltip: tr('تحديث', 'Refresh'),
              onPressed: _busy ? null : _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person_outline),
                    ),
                    title: Text(name.isEmpty ? (user?.email ?? '') : name),
                    subtitle: name.isEmpty ? null : Text(user?.email ?? ''),
                    trailing: IconButton(
                      tooltip: tr('تسجيل الخروج', 'Sign out'),
                      onPressed: _busy
                          ? null
                          : () async {
                              try {
                                await _repository.signOut();
                                if (context.mounted) {
                                  Navigator.of(context).maybePop();
                                }
                              } catch (error) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      accessErrorMessage(
                                        error,
                                        widget.isArabic,
                                      ),
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.logout),
                    ),
                  ),
                ),
                FutureBuilder<_AccountData>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return Column(
                        children: [
                          Text(
                            tr(
                              'تعذر تحميل بيانات الحساب.',
                              'Could not load account data.',
                            ),
                          ),
                          Text(
                            accessErrorMessage(
                              snapshot.error!,
                              widget.isArabic,
                            ),
                          ),
                          TextButton(
                            onPressed: _refresh,
                            child: Text(tr('إعادة المحاولة', 'Retry')),
                          ),
                        ],
                      );
                    }
                    final data = snapshot.requireData;
                    final deletionPending = data.requests.any(
                      (request) =>
                          request.kind == 'delete_account' &&
                          request.status == 'pending',
                    );
                    final deletionRejected =
                        data.requests
                            .where(
                              (request) => request.kind == 'delete_account',
                            )
                            .firstOrNull
                            ?.status ==
                        'rejected';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (data.subscriptions.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              tr(
                                'لا توجد خدمات مفعّلة.',
                                'No active services.',
                              ),
                            ),
                          ),
                        for (final (entry, members) in data.subscriptions)
                          _serviceCard(entry, members, data.requests),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _busy || deletionPending
                              ? null
                              : _requestDeletion,
                          icon: const Icon(Icons.person_remove_outlined),
                          label: Text(
                            deletionPending
                                ? tr(
                                    'طلب حذف الحساب قيد المراجعة',
                                    'Account deletion pending',
                                  )
                                : tr(
                                    'طلب حذف الحساب',
                                    'Request account deletion',
                                  ),
                          ),
                        ),
                        if (deletionRejected)
                          Text(
                            tr(
                              'رُفض طلب حذف الحساب السابق. يمكنك تقديم طلب جديد.',
                              'Your previous deletion request was declined. You can submit another.',
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _serviceCard(
    ServiceAccessEntry entry,
    List<WorkspaceMember> members,
    List<AccountManagementRequest> requests,
  ) {
    final service = entry.service!;
    final isOwner = members.any((member) => member.isMe && member.isOwner);
    final pending = requests.any(
      (request) =>
          request.kind == 'cancel_service' &&
          request.status == 'pending' &&
          request.accessId == entry.id,
    );
    final cancellationRejected =
        requests
            .where(
              (request) =>
                  request.kind == 'cancel_service' &&
                  request.accessId == entry.id,
            )
            .firstOrNull
            ?.status ==
        'rejected';
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  service.icon,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    service.label(widget.isArabic),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (isOwner) Chip(label: Text(tr('المالك', 'Owner'))),
              ],
            ),
            if (entry.workspaceName?.trim().isNotEmpty == true)
              Text(
                '${tr('اسم القسم / العيادة', 'Department / clinic')}: ${entry.workspaceName}',
              ),
            Text(
              '${tr('كود الخدمة', 'Service code')}: ${entry.workspaceCode ?? tr('غير محدد', 'Not assigned')}',
            ),
            Text(
              '${tr('تاريخ الاشتراك', 'Subscription date')}: ${_date(entry.workspaceJoinedAt ?? entry.decidedAt ?? entry.requestedAt)}',
            ),
            const Divider(height: 24),
            Text(
              tr('المشتركون على نفس الكود', 'Subscribers sharing this code'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (isOwner)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _busy ? null : () => _addMember(service),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: Text(
                    tr('إضافة مشترك للكود', 'Add subscriber to code'),
                  ),
                ),
              ),
            for (final member in members)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  member.isOwner
                      ? Icons.workspace_premium
                      : Icons.person_outline,
                ),
                title: Text(
                  member.fullName?.trim().isNotEmpty == true
                      ? member.fullName!
                      : member.email,
                ),
                subtitle: Text(
                  [
                    if (member.fullName?.trim().isNotEmpty == true)
                      member.email,
                    if (member.isOwner) tr('المالك', 'Owner'),
                    if (member.isMe) tr('أنت', 'You'),
                    if (!member.isOwner)
                      member.canViewAccounts
                          ? tr(
                              'الإحصائيات والإيرادات متاحة',
                              'Statistics and revenue allowed',
                            )
                          : tr(
                              'الإحصائيات والإيرادات مخفية',
                              'Statistics and revenue hidden',
                            ),
                  ].join(' · '),
                ),
                trailing: isOwner && !member.isOwner
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: member.canViewAccounts,
                            onChanged: _busy
                                ? null
                                : (value) => _perform(
                                    () =>
                                        _repository.setMemberAccountsPermission(
                                          member.accessId,
                                          value,
                                        ),
                                    tr(
                                      'تم تحديث الصلاحية',
                                      'Permission updated',
                                    ),
                                  ),
                          ),
                          IconButton(
                            tooltip: tr('إزالة من الكود', 'Remove from code'),
                            onPressed: _busy
                                ? null
                                : () => _removeMember(member),
                            icon: const Icon(Icons.person_remove_outlined),
                          ),
                        ],
                      )
                    : null,
              ),
            if (isOwner)
              for (final member in members)
                if (!member.isOwner)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: _busy ? null : () => _transfer(member),
                      icon: const Icon(Icons.swap_horiz),
                      label: Text(
                        '${tr('نقل الملكية إلى', 'Transfer ownership to')} ${member.fullName?.trim().isNotEmpty == true ? member.fullName : member.email}',
                      ),
                    ),
                  ),
            OutlinedButton(
              onPressed: _busy || pending
                  ? null
                  : () => _cancel(entry, isOwner),
              child: Text(
                pending
                    ? tr('طلب الإلغاء قيد المراجعة', 'Cancellation pending')
                    : tr('إلغاء الاشتراك', 'Cancel subscription'),
              ),
            ),
            if (cancellationRejected)
              Text(
                tr(
                  'رُفض طلب إلغاء الاشتراك السابق. يمكنك تقديم طلب جديد.',
                  'Your previous cancellation request was declined. You can submit another.',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

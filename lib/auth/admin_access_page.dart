import 'package:flutter/material.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/auth/subscriber_gate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Admin screen: approve / reject service requests, manage users' services
/// and pre-approve new users by e-mail.
class AdminAccessPage extends StatefulWidget {
  const AdminAccessPage({super.key, this.isArabic = true});

  final bool isArabic;

  @override
  State<AdminAccessPage> createState() => _AdminAccessPageState();
}

class _AdminAccessPageState extends State<AdminAccessPage> {
  final _repository = ServiceAccessRepository();
  final _searchController = TextEditingController();
  List<ServiceAccessEntry>? _entries;
  List<HospService> _services = HospService.values;
  List<RegisteredUser> _registered = const [];
  String? _error;
  String _query = '';
  ServiceCategory? _category;
  AccessStatus _statusFilter = AccessStatus.pending;
  bool _busy = false;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _repository.touchLastSeen();
    _load();
  }

  Future<void> _load() async {
    try {
      final entries = await _repository.listAll();
      final services = await _repository.listServices();
      var registered = _registered;
      try {
        registered = await _repository.listUsers();
      } catch (_) {
        // The directory is optional until 20261127_admin_user_directory.sql runs.
      }
      if (mounted) {
        setState(() {
          _entries = entries;
          _services = services;
          _registered = registered;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = accessErrorMessage(e, widget.isArabic));
      }
    }
  }

  DateTime? _lastSeen(String email) {
    for (final user in _registered) {
      if (user.email == email.toLowerCase()) return user.lastSeen;
    }
    return null;
  }

  Future<void> _approveRequest(ServiceAccessEntry entry) async {
    final service = entry.service;
    if (service == null) return;
    try {
      final workspaces = await _repository.listWorkspaces(service);
      if (!mounted) return;
      final selected = await showDialog<_WorkspaceSelection>(
        context: context,
        builder: (context) => _WorkspacePickerDialog(
          isArabic: widget.isArabic,
          service: service,
          workspaces: workspaces,
        ),
      );
      if (selected == null || !mounted) return;
      await _run(
        () => _repository.approve(
          entry.id,
          workspaceId: selected.workspaceId,
          workspaceName: selected.displayName,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(accessErrorMessage(e, widget.isArabic))),
      );
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      await _load();
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(accessErrorMessage(e, widget.isArabic))),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addUser() async {
    final user = await showDialog<_NewUser>(
      context: context,
      builder: (_) => _AddUserDialog(
        isArabic: widget.isArabic,
        emails: [for (final user in _registered) user.email],
        services: _services,
        loadWorkspaces: _repository.listWorkspaces,
      ),
    );
    if (user == null) return;
    final ok = await _run(
      () => _repository.grant(user.email, user.assignments),
    );
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('تمت إضافة المستخدم', 'User added'))),
    );
  }

  Color _statusColor(AccessStatus status) => switch (status) {
    AccessStatus.approved => const Color(0xFF15803D),
    AccessStatus.rejected => const Color(0xFFB91C1C),
    AccessStatus.pending => const Color(0xFFB45309),
  };

  bool _matches(String value) {
    final query = _query.trim().toLowerCase();
    return query.isEmpty || value.toLowerCase().contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    final allPending = [
      for (final entry in entries ?? <ServiceAccessEntry>[])
        if (entry.status == AccessStatus.pending && entry.service != null)
          entry,
    ];
    final pending = [
      for (final entry in entries ?? <ServiceAccessEntry>[])
        if (entry.status == _statusFilter &&
            entry.service != null &&
            (_category == null || _category!.includes(entry.service!)) &&
            _matches(
              '${entry.email} ${entry.service!.label(widget.isArabic)} '
              '${entry.workspaceName ?? ''} ${entry.workspaceCode ?? ''}',
            ))
          entry,
    ];
    final byEmail = <String, List<ServiceAccessEntry>>{};
    for (final entry in entries ?? <ServiceAccessEntry>[]) {
      if (entry.service == null) continue;
      byEmail.putIfAbsent(entry.email, () => []).add(entry);
    }
    final allUserCount = byEmail.length;
    byEmail.removeWhere(
      (email, userEntries) => !_matches(
        '$email ${userEntries.map((entry) => '${entry.service!.label(widget.isArabic)} ${entry.workspaceName ?? ''} ${entry.workspaceCode ?? ''}').join(' ')}',
      ),
    );
    final allApproved = [
      for (final entry in entries ?? <ServiceAccessEntry>[])
        if (entry.status == AccessStatus.approved && entry.service != null)
          entry,
    ];
    final approved = [
      for (final entry in entries ?? <ServiceAccessEntry>[])
        if (entry.status == AccessStatus.approved &&
            entry.service != null &&
            _matches(
              '${entry.email} ${entry.service!.label(widget.isArabic)} '
              '${entry.workspaceName ?? ''} ${entry.workspaceCode ?? ''}',
            ))
          entry,
    ];
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: const Color(0xFFF3F6F8),
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('مركز الإدارة', 'Admin center')),
                Text(
                  tr('إدارة الحسابات والصلاحيات', 'Accounts & access'),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: tr('تحديث', 'Refresh'),
                onPressed: _busy ? null : _load,
                icon: const Icon(Icons.refresh),
              ),
              IconButton(
                tooltip: tr('تسجيل الخروج', 'Sign out'),
                onPressed: () => Supabase.instance.client.auth.signOut(),
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _busy ? null : _addUser,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(tr('إضافة مستخدم', 'Add user')),
          ),
          body: _error != null
              ? Center(
                  child: _EmptyAdminState(
                    icon: Icons.cloud_off_outlined,
                    title: tr(
                      'تعذر تحميل بيانات الإدارة',
                      'Could not load admin data',
                    ),
                    message: _error!,
                    actionLabel: tr('إعادة المحاولة', 'Try again'),
                    onAction: _load,
                  ),
                )
              : entries == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    _overviewHeader(
                      pendingCount: allPending.length,
                      userCount: allUserCount,
                      accessCount: allApproved.length,
                      serviceCount: _services.length,
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        12,
                        16,
                        8,
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText: tr(
                            'ابحث بالبريد أو العيادة أو الكود',
                            'Search email, clinic, or code',
                          ),
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: tr('مسح البحث', 'Clear search'),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E8EC),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        0,
                        16,
                        8,
                      ),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        child: TabBar(
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          dividerColor: Colors.transparent,
                          indicatorSize: TabBarIndicatorSize.tab,
                          indicator: BoxDecoration(
                            color: const Color(0xFFE5F3F1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          labelColor: const Color(0xFF087F75),
                          unselectedLabelColor: const Color(0xFF61717C),
                          tabs: [
                            _AdminTab(
                              icon: Icons.inbox_outlined,
                              label: tr('الطلبات', 'Requests'),
                              count: pending.length,
                            ),
                            _AdminTab(
                              icon: Icons.people_outline_rounded,
                              label: tr('المستخدمون', 'Users'),
                              count: byEmail.length,
                            ),
                            _AdminTab(
                              icon: Icons.medical_services_outlined,
                              label: tr('الصلاحيات', 'Access'),
                              count: approved.length,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _requestsTab(pending),
                          _usersTab(byEmail),
                          _subscribersTab(approved),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _overviewHeader({
    required int pendingCount,
    required int userCount,
    required int accessCount,
    required int serviceCount,
  }) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF075E59), Color(0xFF118C80)],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x26075E59),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('مرحباً بك في لوحة الإدارة', 'Welcome to admin'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr(
                          'نظرة واضحة على المستخدمين والخدمات',
                          'A clear overview of users and services',
                        ),
                        style: const TextStyle(
                          color: Color(0xFFD4F1EC),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Colors.white,
                    size: 29,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 720 ? 4 : 2;
              final gap = 10.0;
              final cardWidth =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: _AdminStatCard(
                      icon: Icons.pending_actions_rounded,
                      label: tr('طلبات معلقة', 'Pending'),
                      value: pendingCount,
                      color: const Color(0xFFB45309),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _AdminStatCard(
                      icon: Icons.groups_2_outlined,
                      label: tr('حسابات الخدمات', 'Accounts'),
                      value: userCount,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _AdminStatCard(
                      icon: Icons.verified_user_outlined,
                      label: tr('صلاحيات فعّالة', 'Active access'),
                      value: accessCount,
                      color: const Color(0xFF15803D),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _AdminStatCard(
                      icon: Icons.local_hospital_outlined,
                      label: tr('الخدمات', 'Services'),
                      value: serviceCount,
                      color: const Color(0xFF7C3AED),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _bulkSet(
    List<ServiceAccessEntry> entries,
    AccessStatus status,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          status == AccessStatus.approved
              ? tr('قبول كل الطلبات', 'Approve all requests')
              : tr('رفض كل الطلبات', 'Decline all requests'),
        ),
        content: Text(
          tr(
            'سيتم تطبيق ذلك على ${entries.length} طلب.',
            'This applies to ${entries.length} requests.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('تأكيد', 'Confirm')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      for (final entry in entries) {
        await _repository.setStatus(entry.id, status);
      }
    });
  }

  Widget _requestFilters(List<ServiceAccessEntry> visible) {
    final all = _entries ?? const <ServiceAccessEntry>[];
    int count(ServiceCategory? category, AccessStatus status) => all
        .where(
          (e) =>
              e.service != null &&
              e.status == status &&
              (category == null || category.includes(e.service!)),
        )
        .length;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: Text(
                  '${tr('كل الأقسام', 'All sections')} '
                  '(${count(null, _statusFilter)})',
                ),
                selected: _category == null,
                onSelected: (_) => setState(() => _category = null),
              ),
              for (final category in ServiceCategory.values)
                ChoiceChip(
                  avatar: Icon(category.icon, size: 16),
                  label: Text(
                    '${category.label(widget.isArabic)} '
                    '(${count(category, _statusFilter)})',
                  ),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final status in AccessStatus.values)
                ChoiceChip(
                  label: Text(
                    '${status.label(widget.isArabic)} '
                    '(${count(_category, status)})',
                  ),
                  selected: _statusFilter == status,
                  selectedColor: _statusColor(status).withValues(alpha: 0.18),
                  onSelected: (_) => setState(() => _statusFilter = status),
                ),
            ],
          ),
          if (visible.isNotEmpty && _statusFilter != AccessStatus.approved)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 8,
                children: [
                  if (_statusFilter == AccessStatus.pending)
                    TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _bulkSet(visible, AccessStatus.rejected),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text(tr('رفض الكل', 'Decline all')),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFB91C1C),
                      ),
                    ),
                  TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _bulkSet(visible, AccessStatus.approved),
                    icon: const Icon(Icons.done_all_rounded, size: 18),
                    label: Text(tr('قبول الكل', 'Approve all')),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _requestsTab(List<ServiceAccessEntry> pending) {
    return Column(
      children: [
        _requestFilters(pending),
        Expanded(child: _requestsList(pending)),
      ],
    );
  }

  Widget _requestsList(List<ServiceAccessEntry> pending) {
    if (pending.isEmpty) {
      return _EmptyAdminState(
        icon: _query.isEmpty
            ? Icons.task_alt_rounded
            : Icons.search_off_rounded,
        title: _query.isEmpty
            ? tr('أنت على اطلاع كامل', 'You are all caught up')
            : tr('لا توجد نتائج مطابقة', 'No matching results'),
        message: _query.isEmpty
            ? tr(
                'لا توجد طلبات في هذا القسم والحالة.',
                'There are no requests for this section and status.',
              )
            : tr('جرّب كلمة بحث مختلفة.', 'Try a different search term.'),
      );
    }
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
      children: [
        for (final entry in pending) ...[
          _requestCard(entry),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _requestCard(ServiceAccessEntry entry) {
    final service = entry.service!;
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE5EAED)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _ServiceIcon(service: service, color: const Color(0xFFB45309)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.label(widget.isArabic),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        entry.email,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: Color(0xFF61717C),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusPill(
                  label: entry.status.label(widget.isArabic),
                  color: _statusColor(entry.status),
                ),
              ],
            ),
            if (entry.workspaceName?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 12),
              Text(
                '${tr('المساحة المطلوبة', 'Requested workspace')}: ${entry.workspaceName}',
                style: const TextStyle(color: Color(0xFF61717C), fontSize: 13),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(height: 1, color: Color(0xFFE8ECEF)),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 4,
              children: [
                if (entry.status != AccessStatus.pending)
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(() => _repository.remove(entry.id)),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(tr('حذف', 'Delete')),
                  ),
                if (entry.status == AccessStatus.rejected)
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => _repository.setStatus(
                              entry.id,
                              AccessStatus.pending,
                            ),
                          ),
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: Text(tr('إعادة للمراجعة', 'Reopen')),
                  ),
                if (entry.status == AccessStatus.approved)
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => _repository.setStatus(
                              entry.id,
                              AccessStatus.rejected,
                            ),
                          ),
                    icon: const Icon(Icons.block_rounded, size: 18),
                    label: Text(tr('سحب الصلاحية', 'Revoke')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C),
                      side: const BorderSide(color: Color(0xFFF1C7C7)),
                    ),
                  ),
                if (entry.status == AccessStatus.pending)
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => _repository.setStatus(
                              entry.id,
                              AccessStatus.rejected,
                            ),
                          ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: Text(tr('رفض الطلب', 'Decline')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C),
                      side: const BorderSide(color: Color(0xFFF1C7C7)),
                    ),
                  ),
                if (entry.status != AccessStatus.approved)
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _approveRequest(entry),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(tr('مراجعة وقبول', 'Review & approve')),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF087F75),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _usersTab(Map<String, List<ServiceAccessEntry>> byEmail) {
    if (byEmail.isEmpty) {
      return _EmptyAdminState(
        icon: _query.isEmpty
            ? Icons.people_outline_rounded
            : Icons.search_off_rounded,
        title: _query.isEmpty
            ? tr('لا يوجد مستخدمون بعد', 'No users yet')
            : tr('لا توجد نتائج مطابقة', 'No matching results'),
        message: _query.isEmpty
            ? tr(
                'ستظهر الحسابات هنا بعد منحها صلاحية خدمة.',
                'Accounts appear here after they receive service access.',
              )
            : tr('جرّب كلمة بحث مختلفة.', 'Try a different search term.'),
      );
    }
    final emails = byEmail.keys.toList()..sort();
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
      children: [
        for (final email in emails)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE5EAED)),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 8, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 21,
                        backgroundColor: const Color(0xFFE5F3F1),
                        child: Text(
                          email.isEmpty
                              ? '?'
                              : email.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFF087F75),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              email,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${tr('آخر ظهور', 'Last seen')}: ${formatLastSeen(_lastSeen(email), widget.isArabic)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF71808A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _CountPill(
                        count: byEmail[email]!.length,
                        label: tr('خدمات', 'services'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final entry in byEmail[email]!)
                    ListTile(
                      contentPadding: const EdgeInsetsDirectional.only(
                        start: 4,
                        end: 4,
                      ),
                      leading: _ServiceIcon(
                        service: entry.service!,
                        color: _statusColor(entry.status),
                        size: 38,
                      ),
                      title: Text(
                        entry.workspaceName?.trim().isNotEmpty == true
                            ? entry.workspaceName!
                            : entry.service!.label(widget.isArabic),
                      ),
                      subtitle: entry.workspaceName?.trim().isNotEmpty == true
                          ? Text(entry.service!.label(widget.isArabic))
                          : null,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StatusPill(
                            label: entry.status.label(widget.isArabic),
                            color: _statusColor(entry.status),
                          ),
                          PopupMenuButton<String>(
                            enabled: !_busy,
                            onSelected: (value) {
                              if (value == 'approve') {
                                _approveRequest(entry);
                                return;
                              }
                              _run(() async {
                                if (value == 'reject') {
                                  await _repository.setStatus(
                                    entry.id,
                                    AccessStatus.rejected,
                                  );
                                } else {
                                  await _repository.remove(entry.id);
                                }
                              });
                            },
                            itemBuilder: (_) => [
                              if (entry.status != AccessStatus.approved)
                                PopupMenuItem(
                                  value: 'approve',
                                  child: Text(tr('قبول', 'Approve')),
                                ),
                              if (entry.status != AccessStatus.rejected)
                                PopupMenuItem(
                                  value: 'reject',
                                  child: Text(
                                    tr('رفض / سحب', 'Reject / revoke'),
                                  ),
                                ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(tr('حذف', 'Delete')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _subscribersTab(List<ServiceAccessEntry> entries) {
    final services = <Widget>[];
    for (final service in _services) {
      final members = [
        for (final entry in entries)
          if (entry.service == service) entry,
      ];
      if (_matches(service.label(widget.isArabic)) || members.isNotEmpty) {
        services.add(_serviceCard(service, members));
      }
    }
    if (services.isEmpty) {
      return _EmptyAdminState(
        icon: _query.isEmpty
            ? Icons.verified_user_outlined
            : Icons.search_off_rounded,
        title: _query.isEmpty
            ? tr('لا توجد صلاحيات فعّالة', 'No active access')
            : tr('لا توجد نتائج مطابقة', 'No matching results'),
        message: _query.isEmpty
            ? tr(
                'ستظهر الصلاحيات بعد قبول طلبات الوصول.',
                'Access appears here after requests are approved.',
              )
            : tr('جرّب كلمة بحث مختلفة.', 'Try a different search term.'),
      );
    }
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
      children: [...services, const SizedBox(height: 16)],
    );
  }

  Widget _serviceCard(HospService service, List<ServiceAccessEntry> members) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE5EAED)),
      ),
      child: ExpansionTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        leading: _ServiceIcon(service: service, color: const Color(0xFF087F75)),
        title: Text(
          service.label(widget.isArabic),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${tr('صلاحيات فعّالة', 'Active access')}: ${members.length}',
        ),
        children: [
          if (members.isEmpty)
            ListTile(
              dense: true,
              title: Text(
                tr('لا يوجد مشتركون مطابقون', 'No matching subscribers'),
              ),
            ),
          for (final entry in members)
            ListTile(
              contentPadding: const EdgeInsetsDirectional.fromSTEB(
                20,
                0,
                20,
                0,
              ),
              title: Text(entry.email, textDirection: TextDirection.ltr),
              subtitle: Text(
                '${entry.workspaceName?.trim().isNotEmpty == true ? '${tr('اسم القسم / العيادة', 'Department / clinic')}: ${entry.workspaceName} · ' : ''}'
                '${tr('الكود', 'Code')}: ${entry.workspaceCode ?? tr('غير محدد', 'Not assigned')} · '
                '${tr('آخر ظهور', 'Last seen')}: ${formatLastSeen(_lastSeen(entry.email), widget.isArabic)}',
              ),
            ),
        ],
      ),
    );
  }
}

class _AdminTab extends StatelessWidget {
  const _AdminTab({
    required this.icon,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Tab(
    height: 52,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 19),
        const SizedBox(width: 8),
        Text(label),
        const SizedBox(width: 7),
        _CountPill(count: count),
      ],
    ),
  );
}

class _AdminStatCard extends StatelessWidget {
  const _AdminStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 76),
    padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFFE5EAED)),
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 21),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF71808A), fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EmptyAdminState extends StatelessWidget {
  const _EmptyAdminState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: const Color(0xFFE5F3F1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, color: const Color(0xFF087F75), size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF71808A), height: 1.5),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    ),
  );
}

class _ServiceIcon extends StatelessWidget {
  const _ServiceIcon({
    required this.service,
    required this.color,
    this.size = 44,
  });

  final HospService service;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(size * 0.34),
    ),
    child: Icon(service.icon, color: color, size: size * 0.52),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count, this.label});

  final int count;
  final String? label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFF0F4F5),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      label == null ? '$count' : '$count $label',
      style: const TextStyle(
        color: Color(0xFF53636D),
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _NewUser {
  const _NewUser(this.email, this.assignments);

  final String email;
  final List<ServiceWorkspaceAssignment> assignments;
}

class _WorkspaceSelection {
  const _WorkspaceSelection({this.workspaceId, this.displayName});

  final String? workspaceId;
  final String? displayName;
}

class _WorkspacePickerDialog extends StatefulWidget {
  const _WorkspacePickerDialog({
    required this.isArabic,
    required this.service,
    required this.workspaces,
  });

  static const newWorkspace = 'new';

  final bool isArabic;
  final HospService service;
  final List<ServiceWorkspace> workspaces;

  @override
  State<_WorkspacePickerDialog> createState() => _WorkspacePickerDialogState();
}

class _WorkspacePickerDialogState extends State<_WorkspacePickerDialog> {
  late String _selected = _WorkspacePickerDialog.newWorkspace;
  late final TextEditingController _displayName = TextEditingController(
    text: widget.service.label(widget.isArabic),
  );

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void dispose() {
    _displayName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
    child: AlertDialog(
      title: Text(
        '${widget.service.label(widget.isArabic)} · '
        '${tr('تحديد مساحة الخدمة', 'Choose service workspace')}',
      ),
      content: SingleChildScrollView(
        child: RadioGroup<String>(
          groupValue: _selected,
          onChanged: (value) {
            if (value != null) setState(() => _selected = value);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                value: _WorkspacePickerDialog.newWorkspace,
                title: Text(tr('إنشاء كود مستقل جديد', 'Create a new code')),
                subtitle: Text(
                  tr(
                    'لن يرى المستخدم بيانات الأكواد الأخرى.',
                    'The user will not see data from other codes.',
                  ),
                ),
              ),
              for (final workspace in widget.workspaces)
                RadioListTile<String>(
                  value: workspace.id,
                  title: Text(
                    '${workspace.displayName.trim().isEmpty ? widget.service.label(widget.isArabic) : workspace.displayName} · ${tr('الكود', 'Code')} ${workspace.code}',
                    textDirection: TextDirection.rtl,
                  ),
                  subtitle: workspace.isLegacy
                      ? Text(tr('المجموعة الحالية', 'Current group'))
                      : null,
                ),
              if (_selected == _WorkspacePickerDialog.newWorkspace)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _displayName,
                    decoration: InputDecoration(
                      labelText: tr(
                        'اسم القسم / العيادة',
                        'Department / clinic name',
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('إلغاء', 'Cancel')),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              _WorkspaceSelection(
                workspaceId: _selected == _WorkspacePickerDialog.newWorkspace
                    ? null
                    : _selected,
                displayName: _selected == _WorkspacePickerDialog.newWorkspace
                    ? _displayName.text.trim()
                    : null,
              ),
            );
          },
          child: Text(tr('اعتماد', 'Approve')),
        ),
      ],
    ),
  );
}

class _AddUserDialog extends StatefulWidget {
  const _AddUserDialog({
    required this.isArabic,
    required this.emails,
    required this.services,
    required this.loadWorkspaces,
  });

  final bool isArabic;
  final List<String> emails;
  final List<HospService> services;
  final Future<List<ServiceWorkspace>> Function(HospService service)
  loadWorkspaces;

  @override
  State<_AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<_AddUserDialog> {
  static const _newWorkspace = 'new';

  final _email = TextEditingController();
  final Set<HospService> _services = {};
  final Map<HospService, List<ServiceWorkspace>> _workspaces = {};
  final Map<HospService, String> _selectedWorkspaces = {};
  final Map<HospService, TextEditingController> _workspaceNames = {};
  final Set<HospService> _loadingWorkspaces = {};
  final Map<HospService, Object> _workspaceErrors = {};
  String? _error;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void dispose() {
    _email.dispose();
    for (final controller in _workspaceNames.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadWorkspaces(HospService service) async {
    if (_loadingWorkspaces.contains(service)) return;
    setState(() {
      _loadingWorkspaces.add(service);
      _workspaceErrors.remove(service);
    });
    try {
      final workspaces = await widget.loadWorkspaces(service);
      if (!mounted) return;
      setState(() => _workspaces[service] = workspaces);
    } catch (error) {
      if (!mounted) return;
      setState(() => _workspaceErrors[service] = error);
    } finally {
      if (mounted) setState(() => _loadingWorkspaces.remove(service));
    }
  }

  void _toggleService(HospService service, bool selected) {
    if (selected) {
      setState(() {
        _services.add(service);
        _selectedWorkspaces[service] = _newWorkspace;
        _workspaceNames[service] = TextEditingController(
          text: service.label(widget.isArabic),
        );
      });
      _loadWorkspaces(service);
      return;
    }
    setState(() {
      _services.remove(service);
      _workspaces.remove(service);
      _selectedWorkspaces.remove(service);
      _workspaceErrors.remove(service);
      _workspaceNames.remove(service)?.dispose();
    });
  }

  void _save() {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(
        () =>
            _error = tr('أدخل بريدًا إلكترونيًا صحيحًا', 'Enter a valid email'),
      );
      return;
    }
    if (_services.isEmpty) {
      setState(
        () => _error = tr(
          'اختر خدمة واحدة على الأقل',
          'Pick at least one service',
        ),
      );
      return;
    }
    if (_services.any(
      (service) =>
          _loadingWorkspaces.contains(service) ||
          !_workspaces.containsKey(service) ||
          _workspaceErrors.containsKey(service),
    )) {
      setState(
        () => _error = tr(
          'انتظر تحميل الأكواد أو أعد المحاولة للخدمات التي تعذر تحميلها',
          'Wait for codes to load or retry services whose codes failed to load',
        ),
      );
      return;
    }
    for (final service in _services) {
      if (_selectedWorkspaces[service] == _newWorkspace &&
          (_workspaceNames[service]?.text.trim().isEmpty ?? true)) {
        setState(
          () => _error = tr(
            'أدخل اسم القسم أو العيادة للكود الجديد',
            'Enter a department or clinic name for the new code',
          ),
        );
        return;
      }
    }
    Navigator.pop(
      context,
      _NewUser(email, [
        for (final service in _services)
          ServiceWorkspaceAssignment(
            service: service,
            workspaceId: _selectedWorkspaces[service] == _newWorkspace
                ? null
                : _selectedWorkspaces[service],
            displayName: _selectedWorkspaces[service] == _newWorkspace
                ? _workspaceNames[service]!.text.trim()
                : null,
          ),
      ]),
    );
  }

  Widget _workspaceOptions(HospService service) {
    final error = _workspaceErrors[service];
    if (_loadingWorkspaces.contains(service)) {
      return const LinearProgressIndicator();
    }
    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${tr('تعذر تحميل الأكواد', 'Could not load codes')}: $error',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          TextButton(
            onPressed: () => _loadWorkspaces(service),
            child: Text(tr('إعادة المحاولة', 'Retry')),
          ),
        ],
      );
    }
    return Column(
      children: [
        RadioGroup<String>(
          groupValue: _selectedWorkspaces[service] ?? _newWorkspace,
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedWorkspaces[service] = value;
                _error = null;
              });
            }
          },
          child: Column(
            children: [
              RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: _newWorkspace,
                title: Text(
                  tr('إنشاء كود مستقل جديد', 'Create a separate code'),
                ),
              ),
              for (final workspace
                  in _workspaces[service] ?? const <ServiceWorkspace>[])
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: workspace.id,
                  title: Text(
                    '${workspace.displayName.trim().isEmpty ? service.label(widget.isArabic) : workspace.displayName} · ${tr('الكود', 'Code')} ${workspace.code}',
                  ),
                ),
            ],
          ),
        ),
        if (_selectedWorkspaces[service] == _newWorkspace)
          TextField(
            controller: _workspaceNames[service],
            decoration: InputDecoration(
              labelText: tr('اسم القسم / العيادة', 'Department / clinic name'),
              border: const OutlineInputBorder(),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: AlertDialog(
        title: Text(tr('إضافة مستخدم', 'Add user')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(
                  'أدخل بريد Google الخاص بالمستخدم ليحصل على الخدمات عند تسجيل دخوله به.',
                  'Enter the user\'s Google email so they get the services when they sign in with it.',
                ),
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              if (widget.emails.isEmpty)
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: tr('البريد الإلكتروني', 'Email'),
                    border: const OutlineInputBorder(),
                  ),
                )
              else
                DropdownMenu<String>(
                  controller: _email,
                  expandedInsets: EdgeInsets.zero,
                  enableFilter: true,
                  requestFocusOnTap: true,
                  menuHeight: 240,
                  label: Text(tr('البريد الإلكتروني', 'Email')),
                  hintText: tr(
                    'اختر بريدًا مسجلًا أو اكتب بريدًا جديدًا',
                    'Pick a registered email or type a new one',
                  ),
                  dropdownMenuEntries: [
                    for (final email in widget.emails)
                      DropdownMenuEntry(value: email, label: email),
                  ],
                ),
              const SizedBox(height: 8),
              for (final service in widget.services) ...[
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(service.label(widget.isArabic)),
                  value: _services.contains(service),
                  onChanged: (value) => _toggleService(service, value ?? false),
                ),
                if (_services.contains(service))
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 20,
                      bottom: 8,
                    ),
                    child: _workspaceOptions(service),
                  ),
              ],
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(onPressed: _save, child: Text(tr('حفظ', 'Save'))),
        ],
      ),
    );
  }
}

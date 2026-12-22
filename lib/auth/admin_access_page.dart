import 'package:flutter/material.dart';
import 'package:hospmaster/auth/admin_analytics_tab.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/auth/subscriber_gate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum _UserFilter { all, active, suspended, unassigned }

/// Admin screen: approve / reject service requests, manage users' services
/// and pre-approve new users by e-mail.
class AdminAccessPage extends StatefulWidget {
  const AdminAccessPage({super.key, this.isArabic = true, this.repository});

  final bool isArabic;
  final ServiceAccessRepository? repository;

  @override
  State<AdminAccessPage> createState() => _AdminAccessPageState();
}

class _AdminAccessPageState extends State<AdminAccessPage> {
  late final _repository = widget.repository ?? ServiceAccessRepository();
  final _searchController = TextEditingController();
  List<ServiceAccessEntry>? _entries;
  List<HospService> _services = HospService.values;
  List<RegisteredUser> _registered = const [];
  List<AccountManagementRequest> _accountRequests = const [];
  String? _error;
  String _query = '';
  ServiceCategory? _category;
  ServiceCategory? _serviceCategory;
  _UserFilter _userFilter = _UserFilter.all;
  AccessStatus _statusFilter = AccessStatus.pending;
  bool _busy = false;
  int _section = 0;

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

  Future<bool> _load() async {
    try {
      final entries = await _repository.listAll();
      final services = await _repository.listServices();
      final registered = await _repository.listUsersDetailed();
      final accountRequests = await _repository.listAccountRequests();
      if (mounted) {
        setState(() {
          _entries = entries;
          _services = services;
          _registered = registered;
          _accountRequests = accountRequests;
          _error = null;
        });
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() => _error = accessErrorMessage(e, widget.isArabic));
      }
      return false;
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

  Future<bool> _run(
    Future<void> Function() action, {
    bool partialPossible = false,
  }) async {
    setState(() => _busy = true);
    try {
      await action();
      return await _load();
    } catch (e) {
      if (partialPossible) await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${accessErrorMessage(e, widget.isArabic)}'
              '${partialPossible ? '\n${tr('قد تكون بعض التغييرات قد حُفظت؛ راجع البيانات قبل إعادة المحاولة.', 'Some changes may have been saved; review the data before retrying.')}' : ''}',
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addUser({String? email, HospService? service}) async {
    final user = await showDialog<_NewUser>(
      context: context,
      builder: (_) => _AddUserDialog(
        isArabic: widget.isArabic,
        emails: [for (final user in _registered) user.email],
        services: _services,
        loadWorkspaces: _repository.listWorkspaces,
        initialEmail: email,
        initialService: service,
      ),
    );
    if (user == null || !mounted) return;
    final replacesAccess = (_entries ?? const <ServiceAccessEntry>[]).any(
      (entry) =>
          entry.email == user.email.trim().toLowerCase() &&
          entry.status == AccessStatus.approved &&
          user.assignments.any(
            (assignment) => assignment.service == entry.service,
          ),
    );
    if (replacesAccess &&
        !await _confirm(
          tr('تغيير مساحة الخدمة', 'Change service workspace'),
          tr(
            'لدى هذا المستخدم صلاحية فعّالة لإحدى الخدمات المحددة. سيستبدل الحفظ مساحة الخدمة الحالية بالمساحة المختارة.',
            'This user already has active access to a selected service. Saving will replace its current workspace with the selected workspace.',
          ),
        )) {
      return;
    }
    if (!mounted) return;
    final ok = await _run(
      () => _repository.grant(user.email, user.assignments),
      partialPossible: user.assignments.length > 1,
    );
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('تم حفظ الصلاحيات', 'Access saved'))),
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
    final pendingAccountRequests = [
      for (final request in _accountRequests)
        if (request.status == 'pending' &&
            _matches('${request.email} ${request.service ?? ''}'))
          request,
    ];
    final accountRequestCount = _accountRequests
        .where((request) => request.status == 'pending')
        .length;
    final pending = [
      for (final entry in entries ?? <ServiceAccessEntry>[])
        if (entry.status == _statusFilter &&
            entry.service != null &&
            (_category == null || _category!.includes(entry.service!)) &&
            _matches(
              '${entry.email} ${entry.requesterName ?? ''} ${entry.service!.label(widget.isArabic)} '
              '${entry.workspaceName ?? ''} ${entry.workspaceCode ?? ''}',
            ))
          entry,
    ];
    final byEmail = <String, List<ServiceAccessEntry>>{};
    for (final entry in entries ?? <ServiceAccessEntry>[]) {
      if (entry.service == null) continue;
      byEmail.putIfAbsent(entry.email, () => []).add(entry);
    }
    for (final user in _registered) {
      byEmail.putIfAbsent(user.email, () => []);
    }
    final allUserCount = byEmail.length;
    byEmail.removeWhere((email, userEntries) {
      final user = _userFor(email);
      final matchesQuery = _matches(
        '$email ${user?.fullName ?? ''} ${user?.phone ?? ''} '
        '${userEntries.map((entry) => '${entry.requesterName ?? ''} ${entry.service!.label(widget.isArabic)} ${entry.workspaceName ?? ''} ${entry.workspaceCode ?? ''}').join(' ')}',
      );
      final matchesFilter = switch (_userFilter) {
        _UserFilter.all => true,
        _UserFilter.active => user != null && !user.suspended,
        _UserFilter.suspended => user?.suspended == true,
        _UserFilter.unassigned => userEntries.isEmpty,
      };
      return !matchesQuery || !matchesFilter;
    });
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
              '${entry.email} ${_displayName(entry.email, [entry])} '
              '${entry.service!.label(widget.isArabic)} '
              '${entry.workspaceName ?? ''} ${entry.workspaceCode ?? ''}',
            ))
          entry,
    ];
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FA),
        body: _error != null
            ? _ErrorPane(
                error: _error!,
                isArabic: widget.isArabic,
                onRetry: _load,
              )
            : entries == null
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (context, constraints) {
                  final desktop = constraints.maxWidth >= 1100;
                  final content = SafeArea(
                    child: Column(
                      children: [
                        _buildTopBar(desktop: desktop),
                        if (!desktop)
                          _AdminMobileNav(
                            selected: _section,
                            isArabic: widget.isArabic,
                            pendingCount: allPending.length,
                            accountRequestCount: accountRequestCount,
                            onSelected: _selectSection,
                          ),
                        if (_section != 0 && !desktop) _buildSearchBar(),
                        if (_section == 0)
                          _overviewHeader(
                            pendingCount: allPending.length,
                            userCount: allUserCount,
                            accessCount: allApproved.length,
                            serviceCount: _services.length,
                            onSectionSelected: _selectSection,
                          ),
                        Expanded(
                          child: KeyedSubtree(
                            key: ValueKey(_section),
                            child: switch (_section) {
                              0 => AdminAnalyticsTab(
                                entries: entries,
                                registered: _registered,
                                isArabic: widget.isArabic,
                              ),
                              1 => _requestsTab(pending),
                              2 => _usersTab(byEmail),
                              3 => _subscribersTab(approved),
                              _ => _accountRequestsTab(pendingAccountRequests),
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                  if (!desktop) return content;
                  return Row(
                    textDirection: widget.isArabic
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    children: [
                      _AdminSidebar(
                        selected: _section,
                        isArabic: widget.isArabic,
                        pendingCount: allPending.length,
                        userCount: allUserCount,
                        accessCount: allApproved.length,
                        accountRequestCount: accountRequestCount,
                        onSelected: _selectSection,
                        onAddUser: _busy ? null : () => _addUser(),
                        onRefresh: _busy ? null : _load,
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: content),
                    ],
                  );
                },
              ),
      ),
    );
  }

  void _selectSection(int section) {
    if (_section == section) return;
    setState(() {
      _section = section;
      if (section == 1) {
        _statusFilter = AccessStatus.pending;
        _category = null;
      }
    });
  }

  Widget _buildTopBar({required bool desktop}) {
    final titles = [
      tr('لوحة المؤشرات', 'Dashboard'),
      tr('إدارة الطلبات', 'Requests management'),
      tr('إدارة المستخدمين', 'Users management'),
      tr('إدارة الخدمات والصلاحيات', 'Services & access'),
      tr('طلبات الحسابات', 'Account requests'),
    ];
    final descriptions = [
      tr('نظرة فورية على أداء المنصة', 'A live overview of the platform'),
      tr(
        'راجع كل الطلبات واتخذ قرارك من مكان واحد',
        'Review every request in one place',
      ),
      tr(
        'كل حسابات المنشأة والتحكم في حالتها',
        'All accounts and their controls',
      ),
      tr(
        'نظّم الاشتراكات والمساحات المفعّلة',
        'Organize active subscriptions and workspaces',
      ),
      tr(
        'راجع طلبات حذف الحساب وإلغاء الاشتراك',
        'Review account deletion and subscription cancellation requests',
      ),
    ];
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        desktop ? 28 : 16,
        desktop ? 18 : 12,
        desktop ? 28 : 16,
        12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[_section],
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: const Color(0xFF172B4D),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  descriptions[_section],
                  style: const TextStyle(
                    color: Color(0xFF6B7B8C),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          if (desktop && _section != 0)
            SizedBox(width: 320, child: _searchField()),
          if (!desktop || _section == 0)
            IconButton.filledTonal(
              tooltip: tr('منح صلاحية خدمة', 'Grant service access'),
              onPressed: _busy ? null : () => _addUser(),
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: tr('تحديث', 'Refresh'),
            onPressed: _busy ? null : _load,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: tr('حساب المدير', 'Admin account'),
            onSelected: (value) {
              if (value == 'signout') Supabase.instance.client.auth.signOut();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'signout',
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded),
                    const SizedBox(width: 10),
                    Text(tr('تسجيل الخروج', 'Sign out')),
                  ],
                ),
              ),
            ],
            child: Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF087F75), Color(0xFF21A99B)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'A',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
      child: LayoutBuilder(
        builder: (context, constraints) => SizedBox(
          width: constraints.maxWidth >= 1100 ? 720 : double.infinity,
          child: _searchField(),
        ),
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _query = value),
      decoration: InputDecoration(
        isDense: true,
        hintText: tr(
          'ابحث بالاسم، البريد، الخدمة أو الكود…',
          'Search name, email, service or code…',
        ),
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                tooltip: tr('مسح البحث', 'Clear search'),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDDE5EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF0B8C80), width: 1.5),
        ),
      ),
    );
  }

  Widget _overviewHeader({
    required int pendingCount,
    required int userCount,
    required int accessCount,
    required int serviceCount,
    required ValueChanged<int> onSectionSelected,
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
                      onTap: () => onSectionSelected(1),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _AdminStatCard(
                      icon: Icons.groups_2_outlined,
                      label: tr('حسابات الخدمات', 'Accounts'),
                      value: userCount,
                      color: const Color(0xFF2563EB),
                      onTap: () => onSectionSelected(2),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _AdminStatCard(
                      icon: Icons.verified_user_outlined,
                      label: tr('صلاحيات فعّالة', 'Active access'),
                      value: accessCount,
                      color: const Color(0xFF15803D),
                      onTap: () => onSectionSelected(3),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _AdminStatCard(
                      icon: Icons.local_hospital_outlined,
                      label: tr('الخدمات', 'Services'),
                      value: serviceCount,
                      color: const Color(0xFF7C3AED),
                      onTap: () => onSectionSelected(3),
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
    }, partialPossible: entries.length > 1);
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
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 760) return _requestsTable(pending);
        return ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
          children: [
            for (final entry in pending) ...[
              _requestCard(entry),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }

  String _two(int v) => v.toString().padLeft(2, '0');

  Future<void> _replyToRequest(ServiceAccessEntry entry) async {
    final message = contactReplyText(widget.isArabic);
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('الرد على الطلب', 'Reply to request')),
        content: Text(
          '${entry.requesterName ?? entry.email}\n\n"$message"\n\n'
          '${tr('ستظهر هذه الرسالة للمستخدم مع وسائل التواصل.', 'The user will see this message with the contact options.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('إرسال الرد', 'Send reply')),
          ),
        ],
      ),
    );
    if (send != true || !mounted) return;
    await _run(() => _repository.reply(entry.id, message));
  }

  Widget _requestsTable(List<ServiceAccessEntry> entries) {
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: MediaQuery.sizeOf(context).width - 32,
          ),
          child: Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE5EAED)),
            ),
            child: DataTable(
              dataRowMinHeight: 56,
              dataRowMaxHeight: 64,
              columns: [
                DataColumn(label: Text(tr('الحالة', 'Status'))),
                DataColumn(label: Text(tr('التاريخ', 'Date'))),
                DataColumn(label: Text(tr('الوقت', 'Time'))),
                DataColumn(label: Text(tr('الاسم', 'Name'))),
                DataColumn(label: Text(tr('البريد', 'Email'))),
                DataColumn(label: Text(tr('الخدمة', 'Service'))),
                DataColumn(label: Text(tr('الإجراءات', 'Actions'))),
              ],
              rows: [
                for (final entry in entries)
                  DataRow(
                    cells: [
                      DataCell(
                        _StatusPill(
                          label: entry.status.label(widget.isArabic),
                          color: _statusColor(entry.status),
                        ),
                      ),
                      DataCell(Text(_dateText(entry.requestedAt))),
                      DataCell(Text(_timeText(entry.requestedAt))),
                      DataCell(Text(entry.requesterName ?? '—')),
                      DataCell(
                        Text(entry.email, textDirection: TextDirection.ltr),
                      ),
                      DataCell(Text(entry.service!.label(widget.isArabic))),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (entry.status != AccessStatus.approved)
                              IconButton(
                                tooltip: tr('قبول', 'Approve'),
                                color: const Color(0xFF15803D),
                                onPressed: _busy
                                    ? null
                                    : () => _approveRequest(entry),
                                icon: const Icon(Icons.check_circle_outline),
                              ),
                            if (entry.status != AccessStatus.rejected)
                              IconButton(
                                tooltip: entry.status == AccessStatus.approved
                                    ? tr('سحب الصلاحية', 'Revoke')
                                    : tr('رفض', 'Decline'),
                                color: const Color(0xFFB91C1C),
                                onPressed: _busy
                                    ? null
                                    : () => _run(
                                        () => _repository.setStatus(
                                          entry.id,
                                          AccessStatus.rejected,
                                        ),
                                      ),
                                icon: const Icon(Icons.cancel_outlined),
                              ),
                            if (entry.status == AccessStatus.pending)
                              IconButton(
                                tooltip: entry.adminReply == null
                                    ? tr('رد: تواصل معنا', 'Reply: contact us')
                                    : tr(
                                        'تم الرد — إعادة إرسال',
                                        'Replied — resend',
                                      ),
                                color: const Color(0xFF2563EB),
                                onPressed: _busy
                                    ? null
                                    : () => _replyToRequest(entry),
                                icon: Icon(
                                  entry.adminReply == null
                                      ? Icons.reply_rounded
                                      : Icons.mark_chat_read_outlined,
                                ),
                              ),
                            if (entry.status == AccessStatus.rejected)
                              IconButton(
                                tooltip: tr('إعادة للمراجعة', 'Reopen'),
                                onPressed: _busy
                                    ? null
                                    : () => _run(
                                        () => _repository.setStatus(
                                          entry.id,
                                          AccessStatus.pending,
                                        ),
                                      ),
                                icon: const Icon(Icons.undo_rounded),
                              ),
                            if (entry.status != AccessStatus.pending)
                              IconButton(
                                tooltip: tr('حذف', 'Delete'),
                                onPressed: _busy
                                    ? null
                                    : () => _run(
                                        () => _repository.remove(entry.id),
                                      ),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _dateText(DateTime? at) {
    if (at == null) return '—';
    final l = at.toLocal();
    return '${l.year}-${_two(l.month)}-${_two(l.day)}';
  }

  String _timeText(DateTime? at) {
    if (at == null) return '—';
    final l = at.toLocal();
    return '${_two(l.hour)}:${_two(l.minute)}';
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
            if (entry.requesterName?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 12),
              Text(
                '${tr('الاسم', 'Name')}: ${entry.requesterName}',
                style: const TextStyle(fontSize: 13),
              ),
            ],
            if (entry.requestedAt != null) ...[
              const SizedBox(height: 6),
              Text(
                '${_dateText(entry.requestedAt)}  ${_timeText(entry.requestedAt)}',
                style: const TextStyle(color: Color(0xFF61717C), fontSize: 13),
              ),
            ],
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
                if (entry.status == AccessStatus.pending)
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _replyToRequest(entry),
                    icon: const Icon(Icons.reply_rounded, size: 18),
                    label: Text(tr('رد: تواصل معنا', 'Reply: contact us')),
                  ),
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

  RegisteredUser? _userFor(String email) {
    for (final user in _registered) {
      if (user.email == email.toLowerCase()) return user;
    }
    return null;
  }

  String _displayName(
    String email, [
    Iterable<ServiceAccessEntry> entries = const [],
  ]) {
    final name = _userFor(email)?.fullName?.trim();
    if (name != null && name.isNotEmpty) return name;
    for (final entry in entries) {
      final requesterName = entry.requesterName?.trim();
      if (requesterName != null && requesterName.isNotEmpty) {
        return requesterName;
      }
    }
    return email;
  }

  String _workspaceCode(ServiceAccessEntry entry) {
    final code = entry.workspaceCode?.trim();
    return code == null || code.isEmpty ? tr('غير محدد', 'Not assigned') : code;
  }

  Future<void> _toggleSuspended(RegisteredUser user) async {
    final suspend = !user.suspended;
    final ok = await _confirm(
      suspend
          ? tr('تعليق الحساب', 'Suspend account')
          : tr('إلغاء التعليق', 'Reactivate account'),
      suspend
          ? tr(
              'سيتمكن ${user.email} من الدخول لكن الحساب سيبقى مجمداً بدون صلاحيات.',
              '${user.email} can still sign in but stays frozen with no access.',
            )
          : tr(
              'سيستعيد ${user.email} صلاحياته.',
              '${user.email} will get their access back.',
            ),
    );
    if (!ok) return;
    await _run(() => _repository.setSuspended(user.userId, suspend));
  }

  Future<void> _deleteAccount(String email, RegisteredUser? user) async {
    final ok = await _confirm(
      user == null
          ? tr('حذف الطلبات والصلاحيات', 'Delete requests and access')
          : tr('حذف الحساب نهائياً', 'Delete account permanently'),
      user == null
          ? tr(
              'سيتم حذف طلبات وصلاحيات $email ولا يمكن التراجع.',
              'Requests and access for $email will be removed. This cannot be undone.',
            )
          : tr(
              'سيتم حذف $email وكل طلباته وصلاحياته ولا يمكن التراجع.',
              '$email and all of their requests and access will be removed. This cannot be undone.',
            ),
    );
    if (!ok) return;
    await _run(() async {
      if (user != null) {
        await _repository.deleteUser(user.userId);
        return;
      }
      for (final entry in _entries ?? const <ServiceAccessEntry>[]) {
        if (entry.email == email) await _repository.remove(entry.id);
      }
    });
  }

  Future<bool> _confirm(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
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
    return result == true && mounted;
  }

  Widget _usersTab(Map<String, List<ServiceAccessEntry>> byEmail) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: 8,
              children: [
                for (final filter in _UserFilter.values)
                  ChoiceChip(
                    label: Text(switch (filter) {
                      _UserFilter.all => tr('الكل', 'All'),
                      _UserFilter.active => tr('نشط', 'Active'),
                      _UserFilter.suspended => tr('مجمّد', 'Suspended'),
                      _UserFilter.unassigned => tr('بدون خدمة', 'No service'),
                    }),
                    selected: _userFilter == filter,
                    onSelected: (_) => setState(() => _userFilter = filter),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 760
                ? _usersTables(byEmail)
                : _usersCards(byEmail),
          ),
        ),
      ],
    );
  }

  Widget _usersTables(Map<String, List<ServiceAccessEntry>> byEmail) {
    final groups = <HospService, List<ServiceAccessEntry>>{};
    for (final service in _services) {
      final rows = [
        for (final list in byEmail.values)
          for (final entry in list)
            if (entry.service == service) entry,
      ]..sort((a, b) => a.email.compareTo(b.email));
      if (rows.isNotEmpty) groups[service] = rows;
    }
    final unassigned = [
      for (final item in byEmail.entries)
        if (item.value.isEmpty) item.key,
    ];
    if (groups.isEmpty && unassigned.isEmpty) return _usersCards(byEmail);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
      children: [
        for (final group in groups.entries)
          _userGroup(
            title: group.key.label(widget.isArabic),
            icon: group.key.icon,
            rows: [
              for (final entry in group.value)
                _userRow(entry.email, entry: entry),
            ],
          ),
        if (unassigned.isNotEmpty)
          _userGroup(
            title: tr('بدون خدمة', 'No service'),
            icon: Icons.person_off_outlined,
            rows: [for (final email in unassigned) _userRow(email)],
          ),
      ],
    );
  }

  Widget _userGroup({
    required String title,
    required IconData icon,
    required List<DataRow> rows,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: const Color(0xFF087F75)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 8),
              _CountPill(count: rows.length),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: MediaQuery.sizeOf(context).width - 32,
              ),
              child: Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: Color(0xFFE5EAED)),
                ),
                child: DataTable(
                  columns: [
                    DataColumn(label: Text(tr('الاسم', 'Name'))),
                    DataColumn(label: Text(tr('البريد', 'Email'))),
                    DataColumn(
                      label: Text(
                        tr('اسم القسم / العيادة', 'Department / clinic'),
                      ),
                    ),
                    DataColumn(label: Text(tr('كود الخدمة', 'Service code'))),
                    DataColumn(label: Text(tr('الهاتف', 'Phone'))),
                    DataColumn(label: Text(tr('التسجيل', 'Registered'))),
                    DataColumn(label: Text(tr('آخر ظهور', 'Last seen'))),
                    DataColumn(label: Text(tr('الصلاحية', 'Access'))),
                    DataColumn(label: Text(tr('الحساب', 'Account'))),
                    DataColumn(label: Text(tr('تحكم', 'Manage'))),
                  ],
                  rows: rows,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  DataRow _userRow(String email, {ServiceAccessEntry? entry}) {
    final user = _userFor(email);
    final name = _displayName(email, entry == null ? [] : [entry]);
    final suspended = user?.suspended ?? false;
    return DataRow(
      cells: [
        DataCell(Text(name)),
        DataCell(Text(email, textDirection: TextDirection.ltr)),
        DataCell(
          Text(
            entry?.workspaceName?.trim().isNotEmpty == true
                ? entry!.workspaceName!
                : '—',
          ),
        ),
        DataCell(Text(entry == null ? '—' : _workspaceCode(entry))),
        DataCell(Text(user?.phone ?? '—', textDirection: TextDirection.ltr)),
        DataCell(Text(_dateText(user?.createdAt))),
        DataCell(Text(formatLastSeen(user?.lastSeen, widget.isArabic))),
        DataCell(
          entry == null
              ? const Text('—')
              : _StatusPill(
                  label: entry.status.label(widget.isArabic),
                  color: _statusColor(entry.status),
                ),
        ),
        DataCell(
          user == null
              ? Text(tr('غير مسجل', 'Not registered'))
              : _StatusPill(
                  label: suspended
                      ? tr('مجمّد', 'Suspended')
                      : tr('نشط', 'Active'),
                  color: suspended
                      ? const Color(0xFFB91C1C)
                      : const Color(0xFF15803D),
                ),
        ),
        DataCell(
          PopupMenuButton<String>(
            enabled: !_busy,
            onSelected: (value) {
              switch (value) {
                case 'grant':
                  _addUser(email: email);
                case 'approve':
                  _approveRequest(entry!);
                case 'revoke':
                  _run(
                    () =>
                        _repository.setStatus(entry!.id, AccessStatus.rejected),
                  );
                case 'remove':
                  _run(() => _repository.remove(entry!.id));
                case 'suspend':
                  _toggleSuspended(user!);
                case 'delete':
                  _deleteAccount(email, user);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'grant',
                child: Text(tr('إدارة خدمات المستخدم', 'Manage user services')),
              ),
              if (entry != null && entry.status != AccessStatus.approved)
                PopupMenuItem(
                  value: 'approve',
                  child: Text(tr('منح الصلاحية', 'Grant access')),
                ),
              if (entry != null && entry.status == AccessStatus.approved)
                PopupMenuItem(
                  value: 'revoke',
                  child: Text(tr('سحب الصلاحية', 'Revoke access')),
                ),
              if (entry != null)
                PopupMenuItem(
                  value: 'remove',
                  child: Text(tr('إزالة من الخدمة', 'Remove from service')),
                ),
              if (user != null)
                PopupMenuItem(
                  value: 'suspend',
                  child: Text(
                    suspended
                        ? tr('إلغاء تعليق الحساب', 'Reactivate account')
                        : tr('تعليق الحساب', 'Suspend account'),
                  ),
                ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  user == null
                      ? tr(
                          'حذف الطلبات والصلاحيات',
                          'Delete requests and access',
                        )
                      : tr('حذف الحساب', 'Delete account'),
                  style: const TextStyle(color: Color(0xFFB91C1C)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _usersCards(Map<String, List<ServiceAccessEntry>> byEmail) {
    if (byEmail.isEmpty) {
      return _EmptyAdminState(
        icon: _query.isEmpty
            ? Icons.people_outline_rounded
            : Icons.search_off_rounded,
        title: _query.isEmpty && _userFilter == _UserFilter.all
            ? tr('لا يوجد مستخدمون بعد', 'No users yet')
            : tr('لا توجد نتائج مطابقة', 'No matching results'),
        message: _query.isEmpty && _userFilter == _UserFilter.all
            ? tr(
                'ستظهر الحسابات والطلبات هنا.',
                'Accounts and requests appear here.',
              )
            : tr(
                'جرّب بحثاً أو تصفية مختلفة.',
                'Try a different search or filter.',
              ),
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
                              _displayName(email, byEmail[email]!),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (_displayName(email, byEmail[email]!) != email)
                              Text(
                                email,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: Color(0xFF61717C),
                                  fontSize: 12,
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
                      PopupMenuButton<String>(
                        enabled: !_busy,
                        onSelected: (value) {
                          final user = _userFor(email);
                          if (value == 'grant') {
                            _addUser(email: email);
                          } else if (value == 'suspend' && user != null) {
                            _toggleSuspended(user);
                          } else if (value == 'delete') {
                            _deleteAccount(email, user);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'grant',
                            child: Text(
                              tr(
                                'إدارة خدمات المستخدم',
                                'Manage user services',
                              ),
                            ),
                          ),
                          if (_userFor(email) != null)
                            PopupMenuItem(
                              value: 'suspend',
                              child: Text(
                                _userFor(email)!.suspended
                                    ? tr(
                                        'إلغاء تعليق الحساب',
                                        'Reactivate account',
                                      )
                                    : tr('تعليق الحساب', 'Suspend account'),
                              ),
                            ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              _userFor(email) == null
                                  ? tr(
                                      'حذف الطلبات والصلاحيات',
                                      'Delete requests and access',
                                    )
                                  : tr('حذف الحساب', 'Delete account'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_userFor(email)?.suspended == true)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _StatusPill(
                        label: tr('مجمّد', 'Suspended'),
                        color: const Color(0xFFB91C1C),
                      ),
                    ),
                  if (byEmail[email]!.isEmpty)
                    ListTile(
                      title: Text(tr('بدون خدمة', 'No service')),
                      trailing: TextButton(
                        onPressed: _busy ? null : () => _addUser(email: email),
                        child: Text(tr('منح خدمة', 'Grant service')),
                      ),
                    ),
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
                      subtitle: Text(
                        '${entry.workspaceName?.trim().isNotEmpty == true ? '${entry.service!.label(widget.isArabic)}\n' : ''}'
                        '${tr('كود الخدمة', 'Service code')}: ${_workspaceCode(entry)}',
                      ),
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
      if (_serviceCategory != null && !_serviceCategory!.includes(service)) {
        continue;
      }
      final members = [
        for (final entry in entries)
          if (entry.service == service) entry,
      ];
      if (_matches(service.label(widget.isArabic)) || members.isNotEmpty) {
        services.add(_serviceCard(service, members));
      }
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(tr('كل الأقسام', 'All sections')),
                  selected: _serviceCategory == null,
                  onSelected: (_) => setState(() => _serviceCategory = null),
                ),
                for (final category in ServiceCategory.values)
                  ChoiceChip(
                    label: Text(category.label(widget.isArabic)),
                    selected: _serviceCategory == category,
                    onSelected: (_) =>
                        setState(() => _serviceCategory = category),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: services.isEmpty
              ? _EmptyAdminState(
                  icon: Icons.search_off_rounded,
                  title: tr('لا توجد نتائج مطابقة', 'No matching results'),
                  message: tr(
                    'جرّب بحثاً أو تصفية مختلفة.',
                    'Try a different search or filter.',
                  ),
                )
              : ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
                  children: services,
                ),
        ),
      ],
    );
  }

  Future<void> _revokeAccess(ServiceAccessEntry entry) async {
    final confirmed = await _confirm(
      tr('سحب الصلاحية', 'Revoke access'),
      tr(
        'سيُسحب وصول ${entry.email} إلى ${entry.service!.label(true)}.',
        '${entry.email} will lose access to ${entry.service!.label(false)}.',
      ),
    );
    if (confirmed) {
      await _run(() => _repository.setStatus(entry.id, AccessStatus.rejected));
    }
  }

  Future<void> _resolveAccountRequest(
    AccountManagementRequest request,
    bool approve,
  ) async {
    final confirmed = await _confirm(
      approve
          ? tr('الموافقة على الطلب', 'Approve request')
          : tr('رفض الطلب', 'Decline request'),
      approve
          ? tr(
              'سيتم تنفيذ طلب ${request.email}. تبقى السجلات المشتركة. يجب نقل ملكية أي كود يضم أعضاء آخرين أولًا.',
              'The request for ${request.email} will be executed. Shared records remain. Ownership of a shared code must be transferred first.',
            )
          : tr(
              'سيبقى الحساب والاشتراك دون تغيير.',
              'The account and subscription will remain unchanged.',
            ),
    );
    if (!confirmed) return;
    await _run(
      () => _repository.resolveAccountRequest(request.id, approve: approve),
    );
  }

  Widget _accountRequestsTab(List<AccountManagementRequest> requests) {
    if (requests.isEmpty) {
      return _EmptyAdminState(
        icon: Icons.task_alt_rounded,
        title: tr('لا توجد طلبات حسابات معلّقة', 'No pending account requests'),
        message: tr(
          'ستظهر طلبات الحذف والإلغاء هنا.',
          'Deletion and cancellation requests appear here.',
        ),
      );
    }
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
      children: [
        for (final request in requests)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.kind == 'delete_account'
                        ? tr('طلب حذف حساب', 'Account deletion request')
                        : tr(
                            'طلب إلغاء اشتراك المالك',
                            'Owner subscription cancellation',
                          ),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(request.email, textDirection: TextDirection.ltr),
                  if (request.service != null)
                    Text(
                      HospService.fromKey(
                            request.service!,
                            additionalServices: _services,
                          )?.label(widget.isArabic) ??
                          request.service!,
                    ),
                  Text(_dateText(request.requestedAt)),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _resolveAccountRequest(request, false),
                        child: Text(tr('رفض', 'Decline')),
                      ),
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _resolveAccountRequest(request, true),
                        child: Text(tr('موافقة', 'Approve')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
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
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 20),
              child: TextButton.icon(
                onPressed: _busy ? null : () => _addUser(service: service),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(tr('منح الخدمة', 'Grant service')),
              ),
            ),
          ),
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
              title: Text(_displayName(entry.email, [entry])),
              subtitle: Text(
                '${_displayName(entry.email, [entry]) != entry.email ? '${entry.email}\n' : ''}'
                '${entry.workspaceName?.trim().isNotEmpty == true ? '${tr('اسم القسم / العيادة', 'Department / clinic')}: ${entry.workspaceName} · ' : ''}'
                '${tr('كود الخدمة', 'Service code')}: ${_workspaceCode(entry)} · '
                '${tr('آخر ظهور', 'Last seen')}: ${formatLastSeen(_lastSeen(entry.email), widget.isArabic)}',
              ),
              trailing: IconButton(
                tooltip: tr('سحب الصلاحية', 'Revoke access'),
                onPressed: _busy ? null : () => _revokeAccess(entry),
                icon: const Icon(Icons.person_remove_outlined),
              ),
            ),
        ],
      ),
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  const _AdminSidebar({
    required this.selected,
    required this.isArabic,
    required this.pendingCount,
    required this.userCount,
    required this.accessCount,
    required this.accountRequestCount,
    required this.onSelected,
    required this.onAddUser,
    this.onRefresh,
  });

  final int selected;
  final bool isArabic;
  final int pendingCount;
  final int userCount;
  final int accessCount;
  final int accountRequestCount;
  final ValueChanged<int> onSelected;
  final VoidCallback? onAddUser;
  final VoidCallback? onRefresh;

  String tr(String ar, String en) => isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 256,
      child: Material(
        color: Colors.white,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF075E59), Color(0xFF17A296)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33075E59),
                            blurRadius: 12,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('HospMaster', 'HospMaster'),
                            style: const TextStyle(
                              color: Color(0xFF172B4D),
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                          Text(
                            tr('مركز الإدارة', 'Admin workspace'),
                            style: const TextStyle(
                              color: Color(0xFF71808A),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 22),
                child: Divider(height: 1),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    tr('إدارة النظام', 'SYSTEM MANAGEMENT'),
                    style: const TextStyle(
                      color: Color(0xFF9AA8B3),
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _SidebarItem(
                      icon: Icons.space_dashboard_rounded,
                      label: tr('لوحة المؤشرات', 'Dashboard'),
                      selected: selected == 0,
                      onTap: () => onSelected(0),
                    ),
                    _SidebarItem(
                      icon: Icons.inbox_rounded,
                      label: tr('الطلبات', 'Requests'),
                      count: pendingCount,
                      countColor: const Color(0xFFB45309),
                      selected: selected == 1,
                      onTap: () => onSelected(1),
                    ),
                    _SidebarItem(
                      icon: Icons.groups_2_rounded,
                      label: tr('المستخدمون', 'Users'),
                      count: userCount,
                      selected: selected == 2,
                      onTap: () => onSelected(2),
                    ),
                    _SidebarItem(
                      icon: Icons.verified_user_rounded,
                      label: tr('الصلاحيات', 'Access'),
                      count: accessCount,
                      selected: selected == 3,
                      onTap: () => onSelected(3),
                    ),
                    _SidebarItem(
                      icon: Icons.manage_accounts_outlined,
                      label: tr('طلبات الحسابات', 'Account requests'),
                      count: accountRequestCount,
                      selected: selected == 4,
                      onTap: () => onSelected(4),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onAddUser,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF087F75),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: Text(tr('منح صلاحية خدمة', 'Grant service')),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: onRefresh,
                        icon: const Icon(Icons.sync_rounded, size: 18),
                        label: Text(tr('تحديث البيانات', 'Refresh data')),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.countColor,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;
  final Color? countColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE7F5F2) : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 21,
                color: selected
                    ? const Color(0xFF087F75)
                    : const Color(0xFF6B7B8C),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? const Color(0xFF075E59)
                        : const Color(0xFF3D4C5C),
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (count != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: (countColor ?? const Color(0xFF087F75)).withValues(
                      alpha: 0.11,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: countColor ?? const Color(0xFF087F75),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminMobileNav extends StatelessWidget {
  const _AdminMobileNav({
    required this.selected,
    required this.isArabic,
    required this.pendingCount,
    required this.accountRequestCount,
    required this.onSelected,
  });

  final int selected;
  final bool isArabic;
  final int pendingCount;
  final int accountRequestCount;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final labels = isArabic
        ? ['المؤشرات', 'الطلبات', 'المستخدمون', 'الصلاحيات', 'طلبات الحسابات']
        : ['Dashboard', 'Requests', 'Users', 'Access', 'Account requests'];
    final icons = [
      Icons.space_dashboard_rounded,
      Icons.inbox_rounded,
      Icons.groups_2_rounded,
      Icons.verified_user_rounded,
      Icons.manage_accounts_outlined,
    ];
    return SizedBox(
      height: 58,
      child: ListView.separated(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 16, 8),
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) => ChoiceChip(
          showCheckmark: false,
          avatar: Icon(icons[index], size: 17),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(labels[index]),
              if (index == 1 && pendingCount > 0) ...[
                const SizedBox(width: 6),
                Text(
                  '$pendingCount',
                  style: const TextStyle(
                    color: Color(0xFFB45309),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
              if (index == 4 && accountRequestCount > 0) ...[
                const SizedBox(width: 6),
                Text(
                  '$accountRequestCount',
                  style: const TextStyle(
                    color: Color(0xFFB45309),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
          selected: selected == index,
          onSelected: (_) => onSelected(index),
          selectedColor: const Color(0xFFE0F3EF),
          side: BorderSide(
            color: selected == index
                ? const Color(0xFF87C9BE)
                : const Color(0xFFDDE5EB),
          ),
        ),
      ),
    );
  }
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({
    required this.error,
    required this.isArabic,
    required this.onRetry,
  });

  final String error;
  final bool isArabic;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _EmptyAdminState(
        icon: Icons.cloud_off_outlined,
        title: isArabic
            ? 'تعذر تحميل بيانات الإدارة'
            : 'Could not load admin data',
        message: error,
        actionLabel: isArabic ? 'إعادة المحاولة' : 'Try again',
        onAction: onRetry,
      ),
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  const _AdminStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final int value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(17),
    child: Container(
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
                  style: const TextStyle(
                    color: Color(0xFF71808A),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null)
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFFA7B3BC),
              size: 18,
            ),
        ],
      ),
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
    this.initialEmail,
    this.initialService,
  });

  final bool isArabic;
  final List<String> emails;
  final List<HospService> services;
  final Future<List<ServiceWorkspace>> Function(HospService service)
  loadWorkspaces;
  final String? initialEmail;
  final HospService? initialService;

  @override
  State<_AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<_AddUserDialog> {
  static const _newWorkspace = 'new';

  late final _email = TextEditingController(text: widget.initialEmail);
  final Set<HospService> _services = {};
  final Map<HospService, List<ServiceWorkspace>> _workspaces = {};
  final Map<HospService, String> _selectedWorkspaces = {};
  final Map<HospService, TextEditingController> _workspaceNames = {};
  final Set<HospService> _loadingWorkspaces = {};
  final Map<HospService, Object> _workspaceErrors = {};
  String? _error;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    final service = widget.initialService;
    if (service != null) _toggleService(service, true);
  }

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
        title: Text(tr('منح صلاحية خدمة', 'Grant service access')),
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

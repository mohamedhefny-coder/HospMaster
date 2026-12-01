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
  List<ServiceAccessEntry>? _entries;
  List<HospService> _services = HospService.values;
  List<RegisteredUser> _registered = const [];
  String? _error;
  bool _busy = false;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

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
      final selected = await showDialog<String>(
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
          workspaceId: selected == _WorkspacePickerDialog.newWorkspace
              ? null
              : selected,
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
      ),
    );
    if (user == null) return;
    final ok = await _run(() => _repository.grant(user.email, user.services));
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

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    final pending = [
      for (final entry in entries ?? <ServiceAccessEntry>[])
        if (entry.status == AccessStatus.pending && entry.service != null)
          entry,
    ];
    final byEmail = <String, List<ServiceAccessEntry>>{};
    for (final entry in entries ?? <ServiceAccessEntry>[]) {
      if (entry.service == null) continue;
      byEmail.putIfAbsent(entry.email, () => []).add(entry);
    }
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr('المستخدمون والطلبات', 'Users & requests')),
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
            bottom: TabBar(
              tabs: [
                Tab(text: '${tr('الطلبات', 'Requests')} (${pending.length})'),
                Tab(text: tr('المستخدمون', 'Users')),
                Tab(text: tr('المشتركون بالخدمات', 'Subscribers')),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _busy ? null : _addUser,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(tr('إضافة مستخدم', 'Add user')),
          ),
          body: _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                )
              : entries == null
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  children: [
                    _requestsTab(pending),
                    _usersTab(byEmail),
                    _subscribersTab(entries),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _requestsTab(List<ServiceAccessEntry> pending) {
    if (pending.isEmpty) {
      return Center(
        child: Text(tr('لا توجد طلبات معلقة', 'No pending requests')),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
      children: [
        for (final entry in pending)
          Card(
            child: ListTile(
              leading: Icon(entry.service!.icon),
              title: Text(entry.service!.label(widget.isArabic)),
              subtitle: Text(entry.email, textDirection: TextDirection.ltr),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: tr('قبول', 'Approve'),
                    color: const Color(0xFF15803D),
                    onPressed: _busy ? null : () => _approveRequest(entry),
                    icon: const Icon(Icons.check_circle_outline),
                  ),
                  IconButton(
                    tooltip: tr('رفض', 'Reject'),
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
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _usersTab(Map<String, List<ServiceAccessEntry>> byEmail) {
    if (byEmail.isEmpty) {
      return Center(child: Text(tr('لا يوجد مستخدمون بعد', 'No users yet')));
    }
    final emails = byEmail.keys.toList()..sort();
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
      children: [
        for (final email in emails)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      email,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '${tr('آخر ظهور', 'Last seen')}: ${formatLastSeen(_lastSeen(email), widget.isArabic)}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                  for (final entry in byEmail[email]!)
                    ListTile(
                      dense: true,
                      leading: Icon(entry.service!.icon, size: 20),
                      title: Text(entry.service!.label(widget.isArabic)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            entry.status.label(widget.isArabic),
                            style: TextStyle(
                              color: _statusColor(entry.status),
                              fontWeight: FontWeight.bold,
                            ),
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
      children: [
        for (final service in _services)
          _serviceCard(service, [
            for (final entry in entries)
              if (entry.service == service &&
                  entry.status == AccessStatus.approved)
                entry,
          ]),
      ],
    );
  }

  Widget _serviceCard(HospService service, List<ServiceAccessEntry> members) {
    return Card(
      child: ExpansionTile(
        leading: Icon(service.icon),
        title: Text(service.label(widget.isArabic)),
        subtitle: Text(
          '${tr('عدد المشتركين', 'Subscribers')}: ${members.length}',
        ),
        children: [
          if (members.isEmpty)
            ListTile(
              dense: true,
              title: Text(tr('لا يوجد مشتركون', 'No subscribers')),
            ),
          for (final entry in members)
            ListTile(
              dense: true,
              title: Text(entry.email, textDirection: TextDirection.ltr),
              subtitle: Text(
                '${tr('الكود', 'Code')}: ${entry.workspaceCode ?? tr('غير محدد', 'Not assigned')} · '
                '${tr('آخر ظهور', 'Last seen')}: ${formatLastSeen(_lastSeen(entry.email), widget.isArabic)}',
              ),
            ),
        ],
      ),
    );
  }
}

class _NewUser {
  const _NewUser(this.email, this.services);

  final String email;
  final Set<HospService> services;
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

  String tr(String ar, String en) => widget.isArabic ? ar : en;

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
                    '${tr('الانضمام إلى الكود', 'Join code')} ${workspace.code}',
                    textDirection: TextDirection.ltr,
                  ),
                  subtitle: workspace.isLegacy
                      ? Text(tr('المجموعة الحالية', 'Current group'))
                      : null,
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
          onPressed: () => Navigator.pop(context, _selected),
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
  });

  final bool isArabic;
  final List<String> emails;
  final List<HospService> services;

  @override
  State<_AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<_AddUserDialog> {
  final _email = TextEditingController();
  final Set<HospService> _services = {};
  String? _error;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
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
    Navigator.pop(context, _NewUser(email, Set.of(_services)));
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
              for (final service in widget.services)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(service.label(widget.isArabic)),
                  value: _services.contains(service),
                  onChanged: (value) => setState(() {
                    if (value ?? false) {
                      _services.add(service);
                    } else {
                      _services.remove(service);
                    }
                  }),
                ),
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

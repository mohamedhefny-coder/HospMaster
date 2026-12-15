import 'package:flutter/material.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Account page: signed-in user details plus, for every service workspace the
/// user belongs to, the other subscribers and (for the owner) a switch that
/// controls who may open the Statistics and Revenue tabs.
class AccountPage extends StatefulWidget {
  const AccountPage({super.key, this.isArabic = true});

  final bool isArabic;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _repository = ServiceAccessRepository();
  late Future<List<(HospService, List<WorkspaceMember>)>> _future = _load();

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  Future<List<(HospService, List<WorkspaceMember>)>> _load() async {
    final access = await _repository.loadMine();
    final result = <(HospService, List<WorkspaceMember>)>[];
    for (final service in access.workspaceIds.keys) {
      try {
        result.add((service, await _repository.workspaceMembers(service.key)));
      } catch (_) {
        // Services without a reachable workspace are skipped.
      }
    }
    return result;
  }

  Future<void> _toggle(WorkspaceMember member, bool allowed) async {
    try {
      await _repository.setMemberAccountsPermission(member.accessId, allowed);
      setState(() => _future = _load());
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is PostgrestException
                ? error.message
                : tr('تعذر تحديث الصلاحية.', 'Could not update permission.'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final name =
        (user?.userMetadata?['full_name'] ?? user?.userMetadata?['name'] ?? '')
            .toString();
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text(tr('حسابي', 'My account'))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.account_circle_rounded),
                    ),
                    title: Text(name.isEmpty ? (user?.email ?? '') : name),
                    subtitle: name.isEmpty ? null : Text(user?.email ?? ''),
                    trailing: TextButton.icon(
                      onPressed: () async {
                        final navigator = Navigator.of(context);
                        await Supabase.instance.client.auth.signOut();
                        navigator.maybePop();
                      },
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(tr('خروج', 'Sign out')),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FutureBuilder(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          tr(
                            'تعذر تحميل المشتركين. شغّل supabase/migrations/20261215_workspace_member_permissions.sql ثم أعد المحاولة.',
                            'Could not load subscribers. Run supabase/migrations/20261215_workspace_member_permissions.sql and try again.',
                          ),
                        ),
                      );
                    }
                    final groups = snapshot.data ?? const [];
                    if (groups.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          tr(
                            'لا توجد خدمات مفعّلة لحسابك بعد.',
                            'No active services on your account yet.',
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final (service, members) in groups)
                          _serviceCard(service, members),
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

  Widget _serviceCard(HospService service, List<WorkspaceMember> members) {
    final iAmOwner = members.any((m) => m.isMe && m.isOwner);
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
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
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              iAmOwner
                  ? tr(
                      'حدّد من يستطيع الاطلاع على الإحصائيات والإيرادات.',
                      'Choose who can view Statistics and Revenue.',
                    )
                  : tr('المشتركون معك في هذه الخدمة', 'Subscribers with you'),
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            const Divider(),
            for (final member in members)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  member.isOwner
                      ? Icons.workspace_premium_rounded
                      : Icons.person_outline_rounded,
                ),
                title: Text(member.email),
                subtitle: Text(
                  [
                    if (member.isOwner) tr('المالك', 'Owner'),
                    if (member.isMe) tr('أنت', 'You'),
                  ].join(' · '),
                ),
                trailing: member.isOwner
                    ? null
                    : iAmOwner
                    ? Switch(
                        value: member.canViewAccounts,
                        onChanged: (value) => _toggle(member, value),
                      )
                    : Icon(
                        member.canViewAccounts
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

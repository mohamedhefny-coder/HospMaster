import 'package:flutter/material.dart';
import 'package:hospmaster/auth/service_access.dart';

const _pendingColor = Color(0xFFB45309);
const _approvedColor = Color(0xFF15803D);
const _rejectedColor = Color(0xFFB91C1C);
const _accent = Color(0xFF087F75);

/// Analytics overview for the admin: KPIs, request trend, breakdown per
/// facility type, busiest services, stale requests and recent activity.
class AdminAnalyticsTab extends StatelessWidget {
  const AdminAnalyticsTab({
    super.key,
    required this.entries,
    required this.registered,
    required this.isArabic,
    this.now,
  });

  final List<ServiceAccessEntry> entries;
  final List<RegisteredUser> registered;
  final bool isArabic;
  final DateTime? now;

  String tr(String ar, String en) => isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final clock = now ?? DateTime.now();
    final valid = [
      for (final entry in entries)
        if (entry.service != null) entry,
    ];
    int count(AccessStatus status) =>
        valid.where((e) => e.status == status).length;
    final pending = count(AccessStatus.pending);
    final approved = count(AccessStatus.approved);
    final rejected = count(AccessStatus.rejected);
    final decided = approved + rejected;
    final approvalRate = decided == 0 ? null : approved * 100 ~/ decided;
    final online = registered
        .where(
          (u) =>
              u.lastSeen != null && clock.difference(u.lastSeen!).inMinutes < 5,
        )
        .length;
    final weekAgo = clock.subtract(const Duration(days: 7));
    final newThisWeek = valid
        .where((e) => e.requestedAt != null && e.requestedAt!.isAfter(weekAgo))
        .length;
    final stale = [
      for (final entry in valid)
        if (entry.status == AccessStatus.pending &&
            entry.requestedAt != null &&
            clock.difference(entry.requestedAt!).inHours >= 48)
          entry,
    ]..sort((a, b) => a.requestedAt!.compareTo(b.requestedAt!));
    final recent = [
      for (final entry in valid)
        if (entry.requestedAt != null) entry,
    ]..sort((a, b) => b.requestedAt!.compareTo(a.requestedAt!));
    final activeUsers = [
      for (final user in registered)
        if (user.lastSeen != null) user,
    ]..sort((a, b) => b.lastSeen!.compareTo(a.lastSeen!));

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _Kpi(
              icon: Icons.people_alt_rounded,
              label: tr('المستخدمون', 'Users'),
              value:
                  '${registered.isEmpty ? _uniqueEmails(valid) : registered.length}',
              color: const Color(0xFF2563EB),
            ),
            _Kpi(
              icon: Icons.bolt_rounded,
              label: tr('متصلون الآن', 'Online now'),
              value: '$online',
              color: _approvedColor,
            ),
            _Kpi(
              icon: Icons.pending_actions_rounded,
              label: tr('طلبات معلقة', 'Pending'),
              value: '$pending',
              color: _pendingColor,
            ),
            _Kpi(
              icon: Icons.verified_rounded,
              label: tr('صلاحيات مفعلة', 'Active access'),
              value: '$approved',
              color: _accent,
            ),
            _Kpi(
              icon: Icons.trending_up_rounded,
              label: tr('طلبات آخر 7 أيام', 'Last 7 days'),
              value: '$newThisWeek',
              color: const Color(0xFF7C3AED),
            ),
            _Kpi(
              icon: Icons.percent_rounded,
              label: tr('نسبة القبول', 'Approval rate'),
              value: approvalRate == null ? '—' : '$approvalRate%',
              color: _rejectedColor,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _Section(
          title: tr('الطلبات خلال 14 يوماً', 'Requests, last 14 days'),
          child: _TrendChart(entries: valid, now: clock),
        ),
        _Section(
          title: tr('حسب نوع المنشأة', 'By facility type'),
          child: Column(
            children: [
              for (final category in ServiceCategory.values)
                _CategoryRow(
                  label: category.label(isArabic),
                  icon: category.icon,
                  entries: [
                    for (final e in valid)
                      if (category.includes(e.service!)) e,
                  ],
                ),
            ],
          ),
        ),
        _Section(
          title: tr('الأكثر طلباً', 'Most requested services'),
          child: _TopServices(entries: valid, isArabic: isArabic),
        ),
        _Section(
          title: tr(
            'طلبات تحتاج انتباهك (أكثر من 48 ساعة)',
            'Needs attention (waiting 48h+)',
          ),
          child: stale.isEmpty
              ? _Hint(tr('لا توجد طلبات متأخرة 👌', 'Nothing is overdue'))
              : Column(
                  children: [
                    for (final e in stale.take(6))
                      _ActivityTile(
                        entry: e,
                        isArabic: isArabic,
                        trailing: formatLastSeen(
                          e.requestedAt,
                          isArabic,
                          now: clock,
                        ),
                        color: _pendingColor,
                      ),
                  ],
                ),
        ),
        _Section(
          title: tr('آخر الطلبات', 'Recent requests'),
          child: recent.isEmpty
              ? _Hint(tr('لا توجد طلبات بعد', 'No requests yet'))
              : Column(
                  children: [
                    for (final e in recent.take(8))
                      _ActivityTile(
                        entry: e,
                        isArabic: isArabic,
                        trailing: e.status.label(isArabic),
                        color: switch (e.status) {
                          AccessStatus.approved => _approvedColor,
                          AccessStatus.rejected => _rejectedColor,
                          AccessStatus.pending => _pendingColor,
                        },
                      ),
                  ],
                ),
        ),
        if (activeUsers.isNotEmpty)
          _Section(
            title: tr('آخر المستخدمين نشاطاً', 'Recently active users'),
            child: Column(
              children: [
                for (final u in activeUsers.take(6))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.account_circle_outlined),
                    title: Text(
                      u.email,
                      textDirection: TextDirection.ltr,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      formatLastSeen(u.lastSeen, isArabic, now: clock),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static int _uniqueEmails(List<ServiceAccessEntry> entries) =>
      {for (final e in entries) e.email}.length;
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 164,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5EAED)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF61717C),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5EAED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(color: Color(0xFF61717C), fontSize: 13),
  );
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.entries, required this.now});

  final List<ServiceAccessEntry> entries;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final today = DateTime(now.year, now.month, now.day);
    final counts = List<int>.filled(14, 0);
    for (final e in entries) {
      final at = e.requestedAt?.toLocal();
      if (at == null) continue;
      final day = DateTime(at.year, at.month, at.day);
      final index = 13 - today.difference(day).inDays;
      if (index >= 0 && index < 14) counts[index]++;
    }
    final max = counts.fold<int>(1, (m, c) => c > m ? c : m);
    return SizedBox(
      height: 110,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 14; i++)
            Expanded(
              child: Tooltip(
                message: '${counts[i]}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (counts[i] > 0)
                      Text(
                        '${counts[i]}',
                        style: const TextStyle(fontSize: 10),
                      ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: 4 + 70.0 * counts[i] / max,
                      decoration: BoxDecoration(
                        color: counts[i] == 0
                            ? const Color(0xFFE5EAED)
                            : _accent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${today.subtract(Duration(days: 13 - i)).day}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF61717C),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.label,
    required this.icon,
    required this.entries,
  });

  final String label;
  final IconData icon;
  final List<ServiceAccessEntry> entries;

  @override
  Widget build(BuildContext context) {
    int count(AccessStatus s) => entries.where((e) => e.status == s).length;
    final p = count(AccessStatus.pending);
    final a = count(AccessStatus.approved);
    final r = count(AccessStatus.rejected);
    final total = p + a + r;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: _accent),
              const SizedBox(width: 8),
              Expanded(child: Text(label)),
              Text(
                '$total',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: total == 0
                  ? const ColoredBox(color: Color(0xFFE5EAED))
                  : Row(
                      children: [
                        if (a > 0)
                          Expanded(
                            flex: a,
                            child: const ColoredBox(color: _approvedColor),
                          ),
                        if (p > 0)
                          Expanded(
                            flex: p,
                            child: const ColoredBox(color: _pendingColor),
                          ),
                        if (r > 0)
                          Expanded(
                            flex: r,
                            child: const ColoredBox(color: _rejectedColor),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$a ✓   $p …   $r ✕',
            style: const TextStyle(fontSize: 11, color: Color(0xFF61717C)),
          ),
        ],
      ),
    );
  }
}

class _TopServices extends StatelessWidget {
  const _TopServices({required this.entries, required this.isArabic});

  final List<ServiceAccessEntry> entries;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final counts = <HospService, int>{};
    for (final e in entries) {
      counts[e.service!] = (counts[e.service!] ?? 0) + 1;
    }
    final top = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (top.isEmpty) {
      return _Hint(isArabic ? 'لا توجد بيانات بعد' : 'No data yet');
    }
    final max = top.first.value;
    return Column(
      children: [
        for (final item in top.take(8))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    item.key.label(isArabic),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: item.value / max,
                      minHeight: 8,
                      color: _accent,
                      backgroundColor: const Color(0xFFE5EAED),
                    ),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: Text(
                    '${item.value}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.entry,
    required this.isArabic,
    required this.trailing,
    required this.color,
  });

  final ServiceAccessEntry entry;
  final bool isArabic;
  final String trailing;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(entry.service!.icon, color: color),
      title: Text(
        entry.service!.label(isArabic),
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        entry.email,
        textDirection: TextDirection.ltr,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        trailing,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

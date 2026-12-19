import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/auth/admin_analytics_tab.dart';
import 'package:hospmaster/auth/service_access.dart';

void main() {
  testWidgets('shows KPIs and flags requests pending over 48 hours', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 20, 12);
    final entries = [
      ServiceAccessEntry(
        id: '1',
        email: 'old@x.com',
        service: HospService.obgynClinic,
        status: AccessStatus.pending,
        requestedAt: now.subtract(const Duration(days: 3)),
      ),
      ServiceAccessEntry(
        id: '2',
        email: 'ok@x.com',
        service: HospService.generalSurgery,
        status: AccessStatus.approved,
        requestedAt: now.subtract(const Duration(hours: 2)),
      ),
    ];
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminAnalyticsTab(
            entries: entries,
            registered: const [],
            isArabic: false,
            now: now,
          ),
        ),
      ),
    );

    expect(find.text('Approval rate'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Needs attention (waiting 48h+)'), findsOneWidget);
    expect(find.text('old@x.com'), findsWidgets);
  });
}

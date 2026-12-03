// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/daily_reports/daily_report_month_page.dart';
import 'package:sk_works/features/daily_reports/daily_report_month_repository.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'daily_report_pending_site_test.dart' as base;

class Reports extends base.FixtureReports {
  Reports(super.client);
  @override
  Future<List<DailyReportMonthEntry>> list(
    DateTime month, {
    String? workerId,
  }) async => [
    base.entry('unfinished', DateTime(2026, 10, 25), reporter: false),
  ];
}

void main() {
  setUp(() {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
  });
  testWidgets(
    'unfinished day resumes input directly without opening photo preview',
    (t) async {
      final client = SupabaseClient(
        'https://example.invalid',
        'fixture-public',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(() {
        unawaited(client.dispose());
      });
      await t.pumpWidget(
        MaterialApp(
          home: DailyReportMonthPage(
            initialMonth: DateTime(2026, 10),
            initialDate: DateTime(2026, 10, 25),
            repositoryForTesting: Reports(client),
            pendingBuilderForTesting: (entry) =>
                Scaffold(body: Text('Direct input ${entry.id}')),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('daily-report-unfinished-filter')));
      await t.pumpAndSettle();
      final action = find.byKey(
        const ValueKey('daily-report-resume-unfinished'),
      );
      await t.scrollUntilVisible(
        action,
        500,
        scrollable: find.byType(Scrollable).last,
      );
      expect(action, findsOneWidget);
      expect(find.textContaining('続きを入力'), findsOneWidget);
      await t.ensureVisible(action);
      await t.tap(action);
      await t.pumpAndSettle();
      expect(find.text('Direct input unfinished'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/daily_reports/daily_report_month_page.dart';
import 'package:sk_works/features/daily_reports/daily_report_month_repository.dart';
import 'package:sk_works/features/daily_reports/daily_report_repository.dart';

class _Drafts extends DailyReportMonthRepository {
  _Drafts(SupabaseClient client)
    : super(client, DailyReportRepository.forTesting(client));
  final requests = <int>[];
  @override
  String get actor => 'Synthetic QA';
  @override
  void checkActor(String actor) {
    expect(actor, this.actor);
  }

  @override
  Future<List<DailyReportMonthEntry>> list(
    DateTime month, {
    String? workerId,
  }) async {
    requests.add(month.month);
    return [
      for (var i = 0; i < (month.month == 10 ? 72 : 23); i++)
        DailyReportMonthEntry(
          id: 'Synthetic QA-${month.month}-$i',
          date: DateTime(2026, month.month, i % 28 + 1),
          name: 'Synthetic QA site',
          siteId: 'synthetic-site',
          status: 'draft',
        ),
    ];
  }
}

void main() {
  late SupabaseClient client;
  late _Drafts repository;
  setUp(() {
    client = SupabaseClient(
      'https://example.invalid',
      'synthetic-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repository = _Drafts(client);
  });
  tearDown(() async {
    await client.dispose().timeout(const Duration(seconds: 5));
  });
  for (final month in [10, 11]) {
    testWidgets(
      'unsigned historical month $month is discoverable without treating it as signed',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final count = month == 10 ? 72 : 23;
        await tester.pumpWidget(
          MaterialApp(
            home: DailyReportMonthPage(
              initialMonth: DateTime(2026, month),
              repositoryForTesting: repository,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('保存済 (0)'), findsOneWidget);
        expect(find.text('入力待ち ($count)'), findsNWidgets(2));
        expect(
          find.byKey(const ValueKey('daily-report-site-site:synthetic-site')),
          findsNothing,
        );
        final share = find.byKey(const ValueKey('daily-report-month-share'));
        expect(
          tester.widget<FilledButton>(share).onPressed,
          isNull,
          reason: 'Unsigned drafts must not become saved/exportable reports',
        );
        await tester.tap(
          find.byKey(const ValueKey('daily-report-empty-open-unfinished')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('daily-report-site-site:synthetic-site')),
          findsOneWidget,
        );
        expect(find.text('入力途中 $count件'), findsOneWidget);
        expect(repository.requests, [
          month,
        ], reason: 'Switching filters only reveals existing fetched rows');
        await tester.tap(
          find.byKey(const ValueKey('daily-report-saved-filter')),
        );
        await tester.pumpAndSettle();
        expect(find.text('保存済 (0)'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('daily-report-site-site:synthetic-site')),
          findsNothing,
          reason:
              'Revealing drafts must not promote them into the signed/saved category',
        );
        expect(tester.widget<FilledButton>(share).onPressed, isNull);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  }
}

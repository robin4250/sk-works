import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/daily_reports/daily_report_batch_review133_page.dart';
import 'package:sk_works/features/daily_reports/daily_report_month_repository.dart';
import 'package:sk_works/features/daily_reports/daily_report_repository.dart';
import 'package:sk_works/features/daily_reports/shared_daily_report_repository.dart';
import 'package:sk_works/features/daily_reports/signature_capture_page.dart';
import 'daily_report_batch133_test.dart' as base;

class Foreman implements DailyReportRepository {
  @override
  Future<String> loadResponsibleName({
    String? siteId,
    String? routeAssignmentId,
  }) async => 'Foreman';
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class ResumeFixture extends base.Fixture {
  final signed = <String>{};
  bool failSecond = true;
  bool staleProof = false;
  final writes = <String>[];
  @override
  Map<String, dynamic> response() {
    final data = calls.last['p_data'] as Map;
    final id = data['report_id'] as String;
    if (calls.last['p_action'] == 'sign') {
      signed.add(id);
      writes.add(id);
    }
    final r = super.response();
    final date = id == base.report ? '2026-12-01' : '2026-12-02';
    final c = r['context'] as Map;
    c['report_id'] = id;
    c['work_date'] = date;
    c['supervisor_saved'] = signed.contains(id);
    if (id == base.report) {
      c['worker_id'] = base.worker;
      c['source_clock_in_id'] = base.site;
    }
    if (staleProof && id == base.report && signed.contains(id)) {
      c['report_updated_at'] = '2026-12-04T00:00:00Z';
    }
    final b = c['work_basis']['report'] as Map;
    b['id'] = id;
    b['work_date'] = date;
    r['report']['id'] = id;
    r['report']['date'] = date;
    return r;
  }

  @override
  Future<http.Response> handle(http.Request req) async {
    if (req.url.path.endsWith('/site_daily_report_batch133')) {
      final body = jsonDecode(req.body) as Map;
      if (body['p_action'] == 'sign' &&
          body['p_data']['report_id'] == base.other &&
          failSecond) {
        failSecond = false;
        return http.Response(
          '{"message":"fixture interrupted"}',
          500,
          headers: {'content-type': 'application/json'},
        );
      }
    }
    return super.handle(req);
  }
}

DailyReportMonthEntry entry(String id, int day) => DailyReportMonthEntry(
  id: id,
  date: DateTime(2026, 12, day),
  name: 'Site A',
  status: 'draft',
  siteId: base.site,
);
Future<void> mount(WidgetTester t, ResumeFixture f) async {
  await t.runAsync(f.login);
  await t.pumpWidget(
    MaterialApp(
      home: DailyReportBatchReview133Page(
        entries: [entry(base.report, 1), entry(base.other, 2)],
        initialMonth: DateTime(2026, 12),
        repository: DailyReportMonthRepository(f.client, Foreman()),
        sharedRepository: SharedDailyReportRepository(f.client),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> submit(WidgetTester t, int count) async {
  await t.tap(find.text('選択した$count件を確認してサイン'));
  await t.pumpAndSettle();
  expect(find.byType(SignatureCapturePage), findsOneWidget);
  Navigator.of(t.element(find.byType(SignatureCapturePage))).pop(
    const SignatureResult(
      signerName: 'Foreman',
      strokes: [
        [Offset(.1, .1), Offset(.5, .5)],
      ],
      canvasSize: Size(400, 200),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'initial month excludes historical pending before loading snapshots',
    (t) async {
      final f = ResumeFixture();
      addTearDown(() => t.runAsync(f.client.dispose));
      await t.runAsync(f.login);
      await t.pumpWidget(
        MaterialApp(
          home: DailyReportBatchReview133Page(
            initialMonth: DateTime(2026, 12),
            entries: [
              entry(base.report, 1),
              DailyReportMonthEntry(
                id: base.other,
                date: DateTime(2026, 11, 30),
                name: 'Old site',
                status: 'draft',
                siteId: base.site,
              ),
            ],
            repository: DailyReportMonthRepository(f.client, Foreman()),
            sharedRepository: SharedDailyReportRepository(f.client),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(f.calls, isNotEmpty);
      for (final call in f.calls) {
        expect(call['p_data']['report_ids'], [base.report]);
      }
      expect(find.textContaining('Old site'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'oversized period stops before first batch RPC with actionable message',
    (t) async {
      final f = ResumeFixture();
      addTearDown(() => t.runAsync(f.client.dispose));
      await t.runAsync(f.login);
      await t.pumpWidget(
        MaterialApp(
          home: DailyReportBatchReview133Page(
            initialMonth: DateTime(2026, 12),
            entries: List.generate(101, (i) => entry('report-$i', 1)),
            repository: DailyReportMonthRepository(f.client, Foreman()),
            sharedRepository: SharedDailyReportRepository(f.client),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(f.calls, isEmpty);
      expect(find.text('100件以内になるように期間を短くしてください。'), findsOneWidget);
      expect(
        find.byType(FilledButton).evaluate().single.widget,
        (isA<FilledButton>().having((b) => b.onPressed, 'disabled', isNull)),
      );
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'partial success resumes absent day using signed proof without signing original again',
    (t) async {
      final f = ResumeFixture();
      addTearDown(() => t.runAsync(f.client.dispose));
      await mount(t, f);
      await submit(t, 2);
      expect(f.writes, [base.report]);
      expect(find.textContaining('保存確認済み 1件'), findsOneWidget);
      expect(
        find.textContaining('出勤確認日（サイン済み・再署名しません）：2026/12/1'),
        findsOneWidget,
      );
      await submit(t, 1);
      expect(f.writes, [base.report, base.other]);
      final last = f.calls.lastWhere((c) => c['p_action'] == 'sign');
      expect(last['p_data']['report_id'], base.other);
      expect(last['p_data']['report_ids'], [base.other, base.report]);
      expect(find.text('選択した0件を確認してサイン'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'readonly proof changed during live capture prevents all retry writes',
    (t) async {
      final f = ResumeFixture();
      addTearDown(() => t.runAsync(f.client.dispose));
      await mount(t, f);
      await submit(t, 2);
      await t.tap(find.text('選択した1件を確認してサイン'));
      await t.pumpAndSettle();
      f.staleProof = true;
      Navigator.of(t.element(find.byType(SignatureCapturePage))).pop(
        const SignatureResult(
          signerName: 'Foreman',
          strokes: [
            [Offset(.1, .1), Offset(.5, .5)],
          ],
          canvasSize: Size(400, 200),
        ),
      );
      await t.pumpAndSettle();
      expect(f.writes, [base.report]);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('cancel capture preserves pending selection and writes nothing', (
    t,
  ) async {
    final f = ResumeFixture();
    addTearDown(() => t.runAsync(f.client.dispose));
    await mount(t, f);
    await t.tap(find.text('選択した2件を確認してサイン'));
    await t.pumpAndSettle();
    Navigator.of(t.element(find.byType(SignatureCapturePage))).pop();
    await t.pumpAndSettle();
    expect(f.writes, isEmpty);
    expect(find.text('選択した2件を確認してサイン'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}

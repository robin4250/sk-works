import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/companies/shared_company_repository75.dart';
import 'package:sk_works/features/attendance/today_attendance_page.dart';
import 'shared_company75_test.dart'
    show
        session,
        actor,
        company,
        other,
        linkId,
        site,
        NormalTodayFixture,
        settle;

Map<String, dynamic> clock() => {
  'id': '70000000-0000-4000-8000-000000000001',
  'site_id': site,
  'worker_name': '打刻作業員',
  'site_name': '共有打刻現場',
  'work_category': 'night',
  'clock_in_at': '2026-11-27T00:00:00Z',
  'clock_out_at': null,
  'event_type': 'clock_in',
  'base_man_days': null,
  'overtime_hours': null,
  'early_hours': null,
};
Future<SupabaseClient> clientFor(
  Map<String, dynamic> row,
  List<http.Request> calls,
) async {
  final client = SupabaseClient(
    'https://clock75.invalid',
    'fixture',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((r) async {
      calls.add(r);
      final args = jsonDecode(r.body) as Map;
      return http.Response(
        jsonEncode({
          'company_id': company,
          'actor_id': actor,
          'work_date': args['p_work_date'],
          'truncated': false,
          'groups': [
            {
              'link_id': linkId,
              'company_id': other,
              'company_name': '共有打刻会社',
              'attendance': [],
              'current_attendance': [row],
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
        request: r,
      );
    }),
  );
  await client.auth.setInitialSession(session());
  return client;
}

void main() {
  test(
    'unconfirmed clock row preserves null quantities and night category',
    () async {
      final calls = <http.Request>[];
      final client = await clientFor(clock(), calls);
      addTearDown(client.dispose);
      final v = await SharedCompanyRepository75(
        client,
        companyId: company,
      ).today(DateTime(2026, 11, 27));
      final row = (v.groups.single['current_attendance'] as List).single as Map;
      expect(row['base_man_days'], null);
      expect(row['work_category'], 'night');
      expect(calls.length, 1);
    },
  );
  test('clock projection refuses invented man-days and GPS', () async {
    for (final mutation in [
      {'base_man_days': 1},
      {'latitude': 35.0},
    ]) {
      final client = await clientFor({...clock(), ...mutation}, []);
      await expectLater(
        SharedCompanyRepository75(
          client,
          companyId: company,
        ).today(DateTime(2026, 11, 27)),
        throwsStateError,
      );
      await client.dispose();
    }
  });
  testWidgets(
    'working shared employee is visible without completed attendance entry and opens read-only detail',
    (t) async {
      late SupabaseClient client;
      final calls = <http.Request>[];
      await t.runAsync(() async {
        client = await clientFor(clock(), calls);
      });
      await t.pumpWidget(
        MaterialApp(
          home: TodayAttendancePage(
            companyId: company,
            allowShared: true,
            repository: NormalTodayFixture(client),
            sharedRepository: SharedCompanyRepository75(
              client,
              companyId: company,
            ),
          ),
        ),
      );
      await settle(t);
      await t.tap(find.text('共有会社 1社'));
      await t.pumpAndSettle();
      expect(find.text('打刻作業員 / 共有打刻現場'), findsOneWidget);
      expect(find.textContaining('勤務中'), findsOneWidget);
      expect(find.textContaining('未確定で、合計に加算しません'), findsOneWidget);
      await t.tap(find.text('打刻作業員 / 共有打刻現場'));
      await t.pumpAndSettle();
      expect(find.text('人工・残業・早出：未確定'), findsOneWidget);
      expect(find.textContaining('退勤: 未記録'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(calls.length, 1);
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(client.dispose);
    },
  );
}

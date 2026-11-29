import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/home/attendance_update_badge_repository.dart';
import 'package:sk_works/features/notifications/app_notification_repository.dart';

const actor = '10000000-0000-4000-8000-000000000001';
const source = '20000000-0000-4000-8000-000000000001';
String session(String id) {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return jsonEncode({
    'access_token':
        '${part({'alg': 'HS256'})}.${part({'sub': id, 'exp': 4102444800})}.fixture',
    'refresh_token': 'owned-fixture',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {
      'id': id,
      'aud': 'authenticated',
      'created_at': '2026-01-01T00:00:00Z',
    },
  });
}

Map<String, dynamic> notice(int n) => {
  'id': 'n$n',
  'kind': 'attendance',
  'title': '',
  'body': '',
  'action_key': 'attendance_today',
  'action_id': source,
  'read_at': null,
  'created_at': '2026-11-23T01:00:00Z',
};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'actual SDK passive badge uses GET only, preserves seen and strict recipient filter',
    () async {
      final calls = <http.Request>[];
      var seenWrites = 0;
      final client = SupabaseClient(
        'https://badge-fixture.invalid',
        'fixture-public',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          calls.add(request);
          expect(request.method, 'GET');
          Object response;
          if (request.url.path == '/rest/v1/app_notifications') {
            expect(
              request.url.queryParameters['recipient_user_id'],
              'eq.$actor',
            );
            expect(request.url.queryParameters['read_at'], 'is.null');
            response = [notice(1)];
          } else {
            expect(request.url.path, '/rest/v1/attendance_verifications');
            response = [
              {
                'id': source,
                'company_id': 'company',
                'event_type': 'clock_in',
                'confirmed_at': '2026-11-23T01:00:00Z',
              },
            ];
          }
          return http.Response(
            jsonEncode(response),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.dispose);
      await client.auth.setInitialSession(session(actor));
      final notices = AppNotificationRepository.forTesting(client);
      final badge = AttendanceUpdateBadgeRepository(
        currentActor: () => client.auth.currentUser?.id,
        loadUnread: notices.unreadTargetsReadOnly,
        loadSources: (company, ids) async => List<Map<String, dynamic>>.from(
          await client
              .from('attendance_verifications')
              .select('id,company_id,event_type,confirmed_at')
              .eq('company_id', company)
              .inFilter('id', ids),
        ),
        readSeen: (_) async => [],
        writeSeen: (_, _) async {
          seenWrites++;
          throw StateError('Forbidden');
        },
        now: () => DateTime.parse('2026-11-23T03:00:00Z'),
      );
      final scope = AttendanceBadgeScope(actor, 'company', '2026-11-23');
      expect((await badge.load(scope)).count, 1);
      expect((await badge.load(scope)).count, 1);
      expect(calls.length, 4);
      expect(seenWrites, 0);
      expect(calls.every((r) => r.method == 'GET'), true);
    },
  );
  test(
    'readonly pagination remains exact; normal unreadTargets still enqueues',
    () async {
      final methods = <String>[];
      var pages = 0;
      final client = SupabaseClient(
        'https://badge-fixture.invalid',
        'fixture-public',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          methods.add(r.method);
          if (r.method == 'POST') {
            expect(
              r.url.path,
              '/rest/v1/rpc/enqueue_due_invoice_approval_notifications',
            );
            return http.Response(
              'null',
              200,
              headers: {'content-type': 'application/json'},
              request: r,
            );
          }
          expect(r.url.queryParameters['recipient_user_id'], 'eq.$actor');
          expect(r.url.queryParameters['offset'], pages == 0 ? '0' : '500');
          return http.Response(
            jsonEncode(
              pages++ == 0 ? List.generate(500, notice) : [notice(500)],
            ),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      addTearDown(client.dispose);
      await client.auth.setInitialSession(session(actor));
      final repo = AppNotificationRepository.forTesting(client);
      expect((await repo.unreadTargetsReadOnly()).length, 501);
      expect(methods, ['GET', 'GET']);
      methods.clear();
      pages = 0;
      expect((await repo.unreadTargets()).length, 501);
      expect(methods, ['POST', 'GET', 'GET']);
    },
  );
  test(
    'readonly load rejects actor change after actual GET, without mutation',
    () async {
      late SupabaseClient client;
      var calls = 0;
      client = SupabaseClient(
        'https://badge-fixture.invalid',
        'fixture-public',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          calls++;
          expect(r.method, 'GET');
          await client.auth.setInitialSession(session('other-fixture-actor'));
          return http.Response(
            jsonEncode([notice(1)]),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      addTearDown(client.dispose);
      await client.auth.setInitialSession(session(actor));
      await expectLater(
        AppNotificationRepository.forTesting(client).unreadTargetsReadOnly(),
        throwsStateError,
      );
      expect(calls, 1);
    },
  );
  test(
    'read denial remains failure with no enqueue or fallback count',
    () async {
      var calls = 0;
      final client = SupabaseClient(
        'https://badge-fixture.invalid',
        'fixture-public',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          calls++;
          expect(r.method, 'GET');
          return http.Response(
            '{"code":"42501","message":"denied"}',
            403,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      addTearDown(client.dispose);
      await client.auth.setInitialSession(session(actor));
      await expectLater(
        AppNotificationRepository.forTesting(client).unreadTargetsReadOnly(),
        throwsA(isA<PostgrestException>()),
      );
      expect(calls, 1);
    },
  );

  test(
    'JST day change while local seen is read refuses the old snapshot',
    () async {
      var now = DateTime.parse('2026-11-23T14:59:59Z');
      var writes = 0;
      final repo = AttendanceUpdateBadgeRepository(
        currentActor: () => actor,
        loadUnread: () async => [],
        loadSources: (_, _) async => [],
        readSeen: (_) async {
          now = DateTime.parse('2026-11-23T15:00:00Z');
          return [];
        },
        writeSeen: (_, _) async {
          writes++;
          return true;
        },
        now: () => now,
      );
      await expectLater(
        repo.load(const AttendanceBadgeScope(actor, 'company', '2026-11-23')),
        throwsStateError,
      );
      expect(writes, 0);
    },
  );
}

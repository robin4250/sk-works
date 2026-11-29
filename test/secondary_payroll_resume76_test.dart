import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'common_allowance_entry_access_test.dart' show session;

const cid = '00000000-0000-4000-8000-000000000001';
const sid = '00000000-0000-4000-8000-000000000099';
void main() {
  late SupabaseClient client;
  late CommonAllowanceEntryAccess entry;
  late DateTime expiry;
  final calls = <http.Request>[];
  Completer<void>? hold;
  bool deny = false;
  Map<String, Object?>? altered;
  setUp(() async {
    calls.clear();
    hold = null;
    deny = false;
    altered = null;
    expiry = DateTime.now().add(const Duration(minutes: 15));
    client = SupabaseClient(
      'https://resume.invalid',
      'fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        final name = r.url.path.split('/').last;
        Object? value;
        if (name == 'open_individual_common_allowance_access') {
          value = {
            'protocol': 'sko-individual-common-entry-v1',
            'ok': true,
            'company_id': cid,
            'grant': 'a' * 64,
            'expires_at': expiry.toUtc().toIso8601String(),
          };
        } else if (name == 'resume_individual_payroll_entry76') {
          await hold?.future;
          if (deny) {
            return http.Response(
              '{"code":"42501","message":"revoked"}',
              403,
              headers: {'content-type': 'application/json'},
              request: r,
            );
          }
          value =
              altered ??
              {
                'protocol': 'sko-individual-payroll-resume-v1',
                'ok': true,
                'company_id': cid,
                'actor_id': client.auth.currentUser!.id,
                'session_id': sid,
                'access': 'edit',
                'expires_at': expiry.toUtc().toIso8601String(),
              };
        } else if (name != 'close_individual_common_allowance_access') {
          throw StateError(name);
        }
        return http.Response(
          jsonEncode(value),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.setInitialSession(jsonEncode(session(sid)));
    entry = CommonAllowanceEntryAccess(client, cid);
    await entry.prepare();
    await entry.unlock('synthetic-secret');
    calls.clear();
  });
  tearDown(() async {
    hold?.complete();
    await entry.close();
    await Future<void>.delayed(Duration.zero);
    await client.dispose();
    entry.dispose();
  });
  test(
    'background makes proof unusable without closing or extending it',
    () async {
      entry.suspendForBackground();
      expect(entry.isOpen, false);
      expect(entry.isSuspended, true);
      expect(() => entry.access, throwsStateError);
      expect(calls, isEmpty);
      expect(await entry.resumeAfterBackground(), true);
      expect(entry.isOpen, true);
      expect(entry.access, 'a' * 64);
      expect(calls.length, 1);
      final body = jsonDecode(calls.single.body) as Map;
      expect(body, {'p_company_id': cid, 'p_access': 'a' * 64});
      expect(body.containsKey('p_password'), false);
    },
  );
  test(
    'multiple background events retain one proof and require fresh verification',
    () async {
      entry.suspendForBackground();
      entry.suspendForBackground();
      expect(calls, isEmpty);
      expect(await entry.resumeAfterBackground(), true);
      expect(calls.length, 1);
    },
  );
  test('pending verification never exposes proof', () async {
    hold = Completer<void>();
    entry.suspendForBackground();
    final future = entry.resumeAfterBackground();
    await Future<void>.delayed(Duration.zero);
    expect(entry.isOpen, false);
    expect(() => entry.access, throwsStateError);
    hold!.complete();
    hold = null;
    expect(await future, true);
  });
  test('server revocation fails closed and does not repeat password', () async {
    deny = true;
    entry.suspendForBackground();
    expect(await entry.resumeAfterBackground(), false);
    expect(entry.isOpen, false);
    expect(entry.isSuspended, false);
    expect(calls.every((r) => !r.body.contains('synthetic-secret')), true);
  });
  test('logout while hidden cannot reuse proof', () async {
    entry.suspendForBackground();
    await client.auth.setInitialSession(
      jsonEncode(session('00000000-0000-4000-8000-000000000098')),
    );
    await Future<void>.delayed(Duration.zero);
    expect(await entry.resumeAfterBackground(), false);
    expect(entry.isOpen, false);
    expect(
      calls.where(
        (r) => r.url.path.endsWith('resume_individual_payroll_entry76'),
      ),
      isEmpty,
    );
  });
  test('server cannot silently extend original deadline', () async {
    altered = {
      'protocol': 'sko-individual-payroll-resume-v1',
      'ok': true,
      'company_id': cid,
      'actor_id': client.auth.currentUser!.id,
      'session_id': sid,
      'access': 'edit',
      'expires_at': expiry
          .add(const Duration(seconds: 1))
          .toUtc()
          .toIso8601String(),
    };
    entry.suspendForBackground();
    expect(await entry.resumeAfterBackground(), false);
    expect(entry.isOpen, false);
  });
  test('different company or sid receipt never opens', () async {
    altered = {
      'protocol': 'sko-individual-payroll-resume-v1',
      'ok': true,
      'company_id': cid,
      'actor_id': client.auth.currentUser!.id,
      'session_id': 'other',
      'access': 'edit',
      'expires_at': expiry.toUtc().toIso8601String(),
    };
    entry.suspendForBackground();
    expect(await entry.resumeAfterBackground(), false);
    expect(entry.isOpen, false);
  });
  test('late response after real invalidation cannot restore proof', () async {
    hold = Completer<void>();
    entry.suspendForBackground();
    final future = entry.resumeAfterBackground();
    await Future<void>.delayed(Duration.zero);
    entry.invalidate();
    hold!.complete();
    hold = null;
    expect(await future, false);
    expect(entry.isOpen, false);
  });
  test(
    'original deadline expires while hidden without a new password request',
    () async {
      entry.invalidate();
      expiry = DateTime.now().add(const Duration(milliseconds: 100));
      await entry.unlock('synthetic-secret');
      calls.clear();
      entry.suspendForBackground();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(await entry.resumeAfterBackground(), false);
      expect(entry.isOpen, false);
      expect(
        calls.where(
          (r) => r.url.path.endsWith('resume_individual_payroll_entry76'),
        ),
        isEmpty,
      );
    },
  );
  test(
    'fresh password recovers a closed initial context through real prepare',
    () async {
      await entry.close();
      calls.clear();
      expect(await entry.unlock('newly-typed-password'), true);
      expect(entry.isOpen, true);
      expect(
        calls
            .where(
              (r) => r.url.path.endsWith(
                'open_individual_common_allowance_access',
              ),
            )
            .length,
        1,
      );
      expect(jsonDecode(calls.last.body)['p_password'], 'newly-typed-password');
    },
  );
  test(
    'same actor changed JWT requires fresh password and can reprepare',
    () async {
      entry.suspendForBackground();
      await client.auth.setInitialSession(
        jsonEncode(session('00000000-0000-4000-8000-000000000098')),
      );
      await Future<void>.delayed(Duration.zero);
      calls.clear();
      expect(entry.isOpen, false);
      expect(await entry.unlock('freshly-reentered'), true);
      expect(jsonDecode(calls.last.body)['p_password'], 'freshly-reentered');
      expect(
        calls.last.headers['authorization'],
        contains(client.auth.currentSession!.accessToken),
      );
    },
  );
}

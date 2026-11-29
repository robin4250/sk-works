import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/attendance_display_name_repository.dart';

const actor = '20000000-0000-4000-8000-000000000001';
const company = '10000000-0000-4000-8000-000000000001';
const otherCompany = '10000000-0000-4000-8000-000000000002';
const worker = '40000000-0000-4000-8000-000000000001';
const sid = '30000000-0000-4000-8000-000000000001';
const secondSid = '30000000-0000-4000-8000-000000000002';

http.Response jsonResponse(Object? value, {int status = 200}) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json'},
);

class Fixture {
  Fixture() {
    client = SupabaseClient(
      'https://attendance-display.synthetic.invalid',
      'unit-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        requests.add(r);
        if (r.url.path.endsWith('/auth/v1/token')) {
          final expiry = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
          String encoded(Object o) =>
              base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
          // An unverified, HTTP-mock-only token. Never used with a real server.
          final token =
              '${encoded({'alg': 'HS256'})}.${encoded({'sub': actor, 'session_id': currentSid, 'exp': expiry, 'jti': ++tokens})}.unit-signature';
          return jsonResponse({
            'access_token': token,
            'refresh_token': 'mock-refresh',
            'expires_in': 3600,
            'expires_at': expiry,
            'token_type': 'bearer',
            'user': {
              'id': actor,
              'aud': 'authenticated',
              'created_at': '2026-11-01T00:00:00Z',
              'app_metadata': {},
              'user_metadata': {},
            },
          });
        }
        if (r.url.path.endsWith('/auth/v1/logout')) {
          return jsonResponse({});
        }
        if (r.url.path.endsWith('/attendance_display_name_workspace78') ||
            r.url.path.endsWith('/save_attendance_display_name78')) {
          final response = await handler(r);
          return http.Response(
            response.body,
            response.statusCode,
            headers: response.headers,
            request: r,
          );
        }
        throw StateError('Unexpected direct access: ${r.url.path}');
      }),
    );
    repository = AttendanceDisplayNameRepository(
      client,
      expectedCompanyId: company,
    );
  }
  late final SupabaseClient client;
  late final AttendanceDisplayNameRepository repository;
  String currentSid = sid;
  int tokens = 0;
  final requests = <http.Request>[];
  final names = <String, AttendanceDisplayNameParts>{};
  bool editable = true;
  late Future<http.Response> Function(http.Request) handler = (r) async {
    final args = jsonDecode(r.body) as Map;
    if (r.url.path.endsWith('/save_attendance_display_name78')) {
      if (args['p_surname'] == '') {
        names.remove(args['p_worker_id']);
      } else {
        names[args['p_worker_id'] as String] = (
          surname: args['p_surname'] as String,
          givenName: args['p_given_name'] as String,
        );
      }
    }
    return jsonResponse(workspace(args['p_month'] as String));
  };
  Map<String, dynamic> workspace(String month) => {
    'contract_version': 1,
    'company_id': company,
    'user_id': actor,
    'month': month,
    'can_edit': editable,
    'names': [
      for (final entry in names.entries)
        {
          'worker_id': entry.key,
          'surname': entry.value.surname,
          'given_name': entry.value.givenName,
        },
    ],
  };
  Future<void> login() => client.auth
      .signInWithPassword(email: 'owner@example.invalid', password: 'mock-only')
      .then((_) {});
  int get writes => requests
      .where((r) => r.url.path.endsWith('/save_attendance_display_name78'))
      .length;
}

void main() {
  Future<Fixture> fixture() async {
    final f = Fixture();
    addTearDown(f.client.dispose);
    await f.login();
    return f;
  }

  test('only explicit cloud parts are loaded, saved and removed through scoped RPCs', () async {
    final f = await fixture();
    final repo = f.repository;
    expect(await repo.load(DateTime(2026, 11, 28)), isEmpty);
    expect(repo.canEdit, true);
    expect(repo.companyId, company);
    final saved = await repo.save(
      worker,
      DateTime(2026, 11),
      surname: '　山田 ',
      givenName: ' 太郎　',
    );
    expect(saved[worker], (surname: '山田', givenName: '太郎'));
    expect(
      () => saved[worker] = (surname: 'other', givenName: ''),
      throwsUnsupportedError,
    );
    expect((await repo.load(DateTime(2026, 11)))[worker], saved[worker]);
    expect(
      await repo.save(worker, DateTime(2026, 11), surname: '', givenName: ''),
      isEmpty,
    );
    final body = jsonDecode(f.requests.last.body);
    expect(body, {
      'p_worker_id': worker,
      'p_month': '2026-11-01',
      'p_surname': '',
      'p_given_name': '',
    });
    expect(f.requests.every((r) => !r.url.path.contains('/workers')), true);
  });
  test('read capability does not send a writer request', () async {
    final f = await fixture();
    f.editable = false;
    await f.repository.load(DateTime(2026, 11));
    expect(f.repository.canEdit, false);
    await expectLater(
      f.repository.save(
        worker,
        DateTime(2026, 11),
        surname: '山田',
        givenName: '',
      ),
      throwsStateError,
    );
    expect(f.writes, 0);
  });
  test(
    'server revocation fails closed and removes the edit affordance',
    () async {
      final f = await fixture();
      await f.repository.load(DateTime(2026, 11));
      f.handler = (_) async => jsonResponse({
        'code': '42501',
        'message': 'Access revoked',
      }, status: 403);
      await expectLater(
        f.repository.save(
          worker,
          DateTime(2026, 11),
          surname: '山田',
          givenName: '',
        ),
        throwsA(isA<PostgrestException>()),
      );
      expect(f.repository.canEdit, false);
    },
  );
  for (final variation in [
    'actor',
    'company',
    'month',
    'permission',
    'duplicate',
    'private_field',
    'invalid_name',
    'invalid_id',
  ]) {
    test('rejects invalid receipt: $variation', () async {
      final f = await fixture();
      f.handler = (_) async {
        final raw = f.workspace('2026-11-01');
        switch (variation) {
          case 'actor':
            raw['user_id'] = worker;
          case 'company':
            raw['company_id'] = otherCompany;
          case 'month':
            raw['month'] = '2026-10-01';
          case 'permission':
            raw['can_edit'] = 'edit';
          case 'private_field':
            raw['bank_account'] = 'forbidden';
          case 'duplicate':
            raw['names'] = [
              for (var i = 0; i < 2; i++)
                {'worker_id': worker, 'surname': '同姓', 'given_name': ''},
            ];
          case 'invalid_name':
            raw['names'] = [
              {'worker_id': worker, 'surname': '', 'given_name': '不明'},
            ];
          case 'invalid_id':
            raw['names'] = [
              {'worker_id': 'not-a-uuid', 'surname': '姓', 'given_name': ''},
            ];
        }
        return jsonResponse(raw);
      };
      await expectLater(
        f.repository.load(DateTime(2026, 11)),
        throwsFormatException,
      );
      expect(f.repository.canEdit, false);
      expect(f.repository.companyId, isNull);
    });
  }
  test(
    'normal token refresh in the same real session preserves an in-flight read',
    () async {
      final f = await fixture();
      final entered = Completer<void>(), response = Completer<http.Response>();
      f.handler = (_) {
        entered.complete();
        return response.future;
      };
      final first = f.client.auth.currentSession!.accessToken;
      final future = f.repository.load(DateTime(2026, 11));
      await entered.future;
      await f.client.auth.refreshSession();
      expect(f.client.auth.currentSession!.accessToken, isNot(first));
      response.complete(jsonResponse(f.workspace('2026-11-01')));
      expect(await future, isEmpty);
      expect(f.repository.canEdit, true);
    },
  );
  for (final logout in [false, true]) {
    test(
      '${logout ? 'logout' : 'new SID'} during load never installs stale edit permission',
      () async {
        final f = await fixture();
        final entered = Completer<void>(),
            response = Completer<http.Response>();
        f.handler = (_) {
          entered.complete();
          return response.future;
        };
        final future = f.repository.load(DateTime(2026, 11));
        final assertion = expectLater(future, throwsStateError);
        await entered.future;
        if (logout) {
          await f.client.auth.signOut();
        } else {
          f.currentSid = secondSid;
          await f.login();
        }
        response.complete(jsonResponse(f.workspace('2026-11-01')));
        await assertion;
        expect(f.repository.canEdit, false);
        expect(f.repository.companyId, isNull);
      },
    );
  }
  test(
    'old month responses cannot replace the newer view or authorize a write',
    () async {
      final f = await fixture(),
          nov = Completer<http.Response>(),
          dec = Completer<http.Response>();
      f.handler = (r) =>
          ((jsonDecode(r.body) as Map)['p_month'] == '2026-11-01' ? nov : dec)
              .future;
      final old = f.repository.load(DateTime(2026, 11));
      final oldAssertion = expectLater(old, throwsStateError);
      final newer = f.repository.load(DateTime(2026, 12));
      dec.complete(jsonResponse(f.workspace('2026-12-01')));
      await newer;
      nov.complete(jsonResponse(f.workspace('2026-11-01')));
      await oldAssertion;
      expect(f.repository.canEdit, true);
      await expectLater(
        f.repository.save(
          worker,
          DateTime(2026, 11),
          surname: '姓',
          givenName: '',
        ),
        throwsStateError,
      );
      expect(f.writes, 0);
    },
  );
  test('writer receipt must stay in the loaded company and confirm the exact setting', () async {
    final f = await fixture();
    await f.repository.load(DateTime(2026, 11));
    f.handler = (_) async => jsonResponse({
      ...f.workspace('2026-11-01'),
      'company_id': otherCompany,
    });
    await expectLater(
      f.repository.save(
        worker,
        DateTime(2026, 11),
        surname: '姓',
        givenName: '',
      ),
      throwsFormatException,
    );
    expect(f.repository.canEdit, false);
  });
  test('invalid name or worker never reaches the writer', () async {
    final f = await fixture();
    await f.repository.load(DateTime(2026, 11));
    await expectLater(
      f.repository.save(
        worker,
        DateTime(2026, 11),
        surname: '',
        givenName: '名',
      ),
      throwsFormatException,
    );
    await expectLater(
      f.repository.save(
        worker,
        DateTime(2026, 11),
        surname: 'x' * 65,
        givenName: '',
      ),
      throwsFormatException,
    );
    await expectLater(
      f.repository.save(
        'bad-id',
        DateTime(2026, 11),
        surname: '姓',
        givenName: '',
      ),
      throwsStateError,
    );
    expect(f.writes, 0);
  });
}

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/member_permission_repository.dart';

const actor = '82000000-0000-0000-0000-000000000001';
const target = '82000000-0000-0000-0000-000000000002';
const company = '82000000-0000-0000-0000-000000000003';
Map<String, dynamic> snapshot({int revision = 4, String userId = target}) => {
  'contract_version': 2,
  'company_id': company,
  'user_id': userId,
  'role': 'viewer',
  'revision': revision,
  'cards': {
    'company_tax_rates': 'read',
    'payroll_settings': 'edit',
    'payroll_adjustments': 'none',
  },
};
Map<String, dynamic> session(String sid) {
  String p(Object v) =>
      base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
  return {
    'access_token':
        '${p({'alg': 'HS256'})}.${p({'sub': actor, 'session_id': sid, 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.synthetic',
    'refresh_token': 'synthetic-$sid',
    'expires_in': 3600,
    'token_type': 'bearer',
    'user': {
      'id': actor,
      'aud': 'authenticated',
      'created_at': '2026-11-20T00:00:00Z',
      'app_metadata': {},
      'user_metadata': {},
    },
  };
}

void main() {
  test(
    'card receipt rejects other users, unsupported cards and malformed modes',
    () {
      for (final invalid in [
        null,
        {},
        {...snapshot(), 'contract_version': 1},
        snapshot(userId: actor),
        {...snapshot(), 'revision': -1},
        {...snapshot(), 'revision': 9007199254740991},
        {
          ...snapshot(),
          'cards': {'company_tax_rates': 'read'},
        },
        {
          ...snapshot(),
          'cards': {...(snapshot()['cards'] as Map), 'permissions': 'edit'},
        },
        {
          ...snapshot(),
          'cards': {...(snapshot()['cards'] as Map), 'payroll_settings': true},
        },
      ]) {
        expect(
          () => MemberCardGrantSnapshot.fromJson(invalid, userId: target),
          throwsStateError,
        );
      }
    },
  );
  test(
    'known additional cards are accepted only when advertised by the server',
    () {
      final value = MemberCardGrantSnapshot.fromJson({
        ...snapshot(),
        'cards': {...(snapshot()['cards'] as Map), 'admin_sites': 'read'},
      }, userId: target);
      expect(value.cards['admin_sites'], MemberCardAccess.read);
    },
  );
  test('snapshot grants cannot be mutated after capture', () {
    final value = MemberCardGrantSnapshot.fromJson(snapshot(), userId: target);
    expect(
      () => value.cards['payroll_settings'] = MemberCardAccess.none,
      throwsUnsupportedError,
    );
  });
  testWidgets('confirmation names only changed cards and shows revocations', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MemberCardChangeSummary(
            before: {
              'company_tax_rates': MemberCardAccess.read,
              'payroll_settings': MemberCardAccess.edit,
              'payroll_adjustments': MemberCardAccess.none,
            },
            after: {
              'company_tax_rates': MemberCardAccess.edit,
              'payroll_settings': MemberCardAccess.none,
              'payroll_adjustments': MemberCardAccess.none,
            },
          ),
        ),
      ),
    );
    expect(find.text('税率設定'), findsOneWidget);
    expect(find.text('個別給与設定'), findsOneWidget);
    expect(find.text('給与調整'), findsNothing);
    expect(find.text('閲覧のみ → 編集OK'), findsOneWidget);
    expect(find.text('編集OK → 開けない'), findsOneWidget);
  });
  testWidgets('unchanged card grants are stated explicitly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MemberCardChangeSummary(
            before: {'payroll_settings': MemberCardAccess.edit},
            after: {'payroll_settings': MemberCardAccess.edit},
          ),
        ),
      ),
    );
    expect(find.text('カードごとの権限は変更しません。'), findsOneWidget);
    expect(find.text('個別給与設定'), findsNothing);
  });
  testWidgets(
    'each supported card exposes all three modes including viewer editing',
    (tester) async {
      for (final card in memberPermissionCards.where((v) => v.supported)) {
        MemberCardAccess? selected;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MemberCardAccessSelector(
                card: card,
                access: MemberCardAccess.read,
                onChanged: (v) => selected = v,
              ),
            ),
          ),
        );
        await tester.tap(
          find.byType(DropdownButtonFormField<MemberCardAccess>),
        );
        await tester.pumpAndSettle();
        expect(find.text('開けない'), findsOneWidget);
        expect(find.text('編集OK'), findsOneWidget);
        await tester.tap(find.text('編集OK'));
        await tester.pumpAndSettle();
        expect(selected, MemberCardAccess.edit);
      }
    },
  );
  testWidgets('unsupported cards do not offer ineffective edit controls', (
    tester,
  ) async {
    final card = memberPermissionCards.firstWhere((v) => !v.supported);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemberCardAccessSelector(
            card: card,
            access: MemberCardAccess.none,
            onChanged: null,
          ),
        ),
      ),
    );
    expect(
      find.byType(DropdownButtonFormField<MemberCardAccess>),
      findsNothing,
    );
    expect(find.text('このカードの個別設定は準備中です。現在の権限を維持します。'), findsOneWidget);
  });
  group('HTTP repository contract', () {
    late SupabaseClient client;
    late MemberPermissionRepository repository;
    late List<http.Request> requests;
    Object? response;
    int status = 200;
    Completer<void>? wait;
    setUp(() async {
      requests = [];
      response = snapshot();
      status = 200;
      wait = null;
      client = SupabaseClient(
        'https://permission.synthetic.invalid',
        'synthetic-public',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          requests.add(r);
          if (wait != null) await wait!.future;
          return http.Response(
            jsonEncode(response),
            status,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      await client.auth.setInitialSession(jsonEncode(session('sid-a')));
      repository = MemberPermissionRepository.forTesting(client);
    });
    tearDown(() async => client.dispose());
    Future<void> save({String role = 'viewer', String userId = target}) {
      final base = MemberCardGrantSnapshot.fromJson(snapshot(), userId: target);
      return repository.save(
        MemberPermissionRecord(
          userId: userId,
          displayName: 'Fixture',
          role: role,
          permissions: const {},
          cardGrantSnapshot: base,
          cardGrants: base.cards,
        ),
      );
    }

    test('read uses exact user and captured token', () async {
      final bearer = client.auth.currentSession!.accessToken;
      final value = await repository.readCardGrants(target);
      expect(value.cards['payroll_settings'], MemberCardAccess.edit);
      expect(requests.single.url.path, '/rest/v1/rpc/read_member_card_grants');
      expect(jsonDecode(requests.single.body), {'p_user_id': target});
      expect(requests.single.headers['Authorization'], 'Bearer $bearer');
    });
    test(
      'save binds company, prior role/revision/cards and confirms exact receipt',
      () async {
        response = snapshot(revision: 5);
        await save();
        expect(
          requests.single.url.path,
          '/rest/v1/rpc/save_member_card_grants',
        );
        final payload = jsonDecode(requests.single.body) as Map;
        expect(payload['p_company_id'], company);
        expect(payload['p_user_id'], target);
        expect(payload['p_expected_role'], 'viewer');
        expect(payload['p_expected_revision'], 4);
        expect(payload['p_expected_cards'], snapshot()['cards']);
        expect(payload.containsKey('p_feature_permissions'), isFalse);
        expect(payload['p_cards'], snapshot()['cards']);
      },
    );
    test(
      'general user grants and mismatched targets are rejected before request',
      () async {
        await expectLater(save(role: 'worker'), throwsStateError);
        await expectLater(save(userId: actor), throwsStateError);
        expect(requests, isEmpty);
      },
    );
    test(
      'read-only attendance save sends read while retaining original edit in CAS',
      () async {
        final old = {
          ...snapshot(),
          'cards': {...(snapshot()['cards'] as Map), 'attendance_list': 'edit'},
        };
        final base = MemberCardGrantSnapshot.fromJson(old, userId: target);
        final selection = memberCardGrantsForSave(base.cards);
        expect(requests, isEmpty);
        expect(base.cards['attendance_list'], MemberCardAccess.edit);
        response = {
          ...old,
          'revision': 5,
          'cards': {...(old['cards'] as Map), 'attendance_list': 'read'},
        };
        await repository.save(
          MemberPermissionRecord(
            userId: target,
            displayName: 'Fixture',
            role: 'viewer',
            permissions: const {},
            cardGrantSnapshot: base,
            cardGrants: selection,
          ),
        );
        final payload = jsonDecode(requests.single.body) as Map;
        expect(payload['p_expected_cards']['attendance_list'], 'edit');
        expect(payload['p_cards']['attendance_list'], 'read');
        expect(base.cards['attendance_list'], MemberCardAccess.edit);
        expect(payload['p_cards']['payroll_settings'], 'edit');
      },
    );
    test('denied writes have no legacy fallback or automatic retry', () async {
      status = 403;
      response = {'code': '42501', 'message': 'Access denied'};
      await expectLater(save(), throwsA(isA<PostgrestException>()));
      expect(requests, hasLength(1));
    });
    test(
      'wrong company, old revision, changed or additional grants never report success',
      () async {
        for (final reply in [
          {...snapshot(revision: 5), 'company_id': 'other'},
          snapshot(),
          {
            ...snapshot(revision: 5),
            'cards': {
              ...(snapshot()['cards'] as Map),
              'payroll_settings': 'read',
            },
          },
          {
            ...snapshot(revision: 5),
            'cards': {
              ...(snapshot()['cards'] as Map),
              'company_documents': 'edit',
            },
          },
        ]) {
          response = reply;
          await expectLater(save(), throwsStateError);
        }
        expect(requests, hasLength(4));
      },
    );
    test(
      'response from old session cannot populate the permission editor',
      () async {
        wait = Completer<void>();
        final pending = repository.readCardGrants(target);
        while (requests.isEmpty) {
          await Future<void>.delayed(Duration.zero);
        }
        await client.auth.setInitialSession(jsonEncode(session('sid-b')));
        wait!.complete();
        await expectLater(pending, throwsStateError);
      },
    );
  });
}

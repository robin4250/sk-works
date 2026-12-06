import 'package:sk_works/features/auth/secondary_protected_page.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sk_works/features/companies/trade_company_page.dart';
import 'package:sk_works/features/companies/trade_company_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const company = '10000000-0000-0000-0000-000000000001';
const actor = '10000000-0000-0000-0000-000000000002';
const trade = '10000000-0000-0000-0000-000000000003';
const version =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

void main() {
  late SupabaseClient client;
  late TradeCompanyRepository repository;
  late List<http.Request> requests;
  late Map<String, dynamic> workspace;
  var unknownSave = false;
  var saves = 0;
  var authenticationSerial = 0;
  setUp(() async {
    requests = [];
    unknownSave = false;
    saves = 0;
    authenticationSerial = 0;
    final row = <String, dynamic>{
      'id': trade,
      'name': '検証会社',
      'trade_role': 'customer',
      'link_status': 'local',
      'version': version,
    };
    workspace = {
      'company_id': company,
      'actor_id': actor,
      'member_role': 'viewer',
      'access': 'edit',
      'items': [row],
    };
    client = SupabaseClient(
      'https://fixture.example.test',
      'synthetic-anon',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        Object response;
        if (request.url.path == '/auth/v1/token') {
          String part(Object v) =>
              base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
          response = {
            'access_token':
                '${part({'alg': 'HS256'})}.${part({'sub': actor, 'exp': 4102444800, 'session_id': 'synthetic-${authenticationSerial++}'})}.synthetic',
            'refresh_token': 'synthetic-refresh',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': actor,
              'aud': 'authenticated',
              'role': 'authenticated',
              'email': 'fixture@example.test',
              'created_at': '2026-01-01T00:00:00Z',
              'app_metadata': <String, dynamic>{},
              'user_metadata': <String, dynamic>{},
            },
          };
        } else if (request.url.path.endsWith(
          '/rpc/trade_company_directory61',
        )) {
          response = [workspace];
        } else if (request.url.path.endsWith(
          '/rpc/write_trade_company_directory61',
        )) {
          saves++;
          if (unknownSave) {
            return http.Response(
              '{"message":"unknown result"}',
              503,
              request: request,
              headers: {'content-type': 'application/json'},
            );
          }
          final body = jsonDecode(request.body) as Map;
          final deleted = body['p_operation'] == 'delete';
          response = [
            {
              'company_id': company,
              'actor_id': actor,
              'id': trade,
              'deleted': deleted,
              'record': deleted
                  ? null
                  : {
                      ...row,
                      'version':
                          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
                    },
            },
          ];
        } else {
          return http.Response(
            '{"message":"unexpected legacy operation"}',
            400,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode(response),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await client.auth.signInWithPassword(
      email: 'fixture@example.test',
      password: 'synthetic-password',
    );
    repository = TradeCompanyRepository.forTesting(client, companyId: company);
    requests.clear();
  });
  tearDown(() async => client.dispose());

  test(
    'scoped read never runs directory synchronization or full legacy API',
    () async {
      final rows = await repository.loadAll();
      expect(rows.single.id, trade);
      expect(requests.map((r) => r.url.path), [
        '/rest/v1/rpc/trade_company_directory61',
      ]);
    },
  );
  test('edit uses company-bound CAS endpoint with session bearer', () async {
    await repository.loadAll();
    await repository.saveCompany(id: trade, name: '変更', tradeRole: 'customer');
    final request = requests.last;
    final body = jsonDecode(request.body) as Map;
    expect(request.url.path, '/rest/v1/rpc/write_trade_company_directory61');
    expect(body['p_company_id'], company);
    expect(body['p_trade_company_id'], trade);
    expect(body['p_operation'], 'contact');
    expect(body['p_expected_version'], version);
    expect(request.headers['Authorization'], startsWith('Bearer '));
  });
  test('read-only and mismatched company cannot save', () async {
    workspace['access'] = 'read';
    workspace['can_edit'] = false;
    await repository.loadAll();
    await expectLater(
      repository.saveCompany(name: '禁止', tradeRole: 'customer'),
      throwsStateError,
    );
    expect(saves, 0);
    workspace['company_id'] = 'other';
    await expectLater(repository.loadAll(), throwsStateError);
  });
  test(
    'unknown creation result requires reconciliation before another save',
    () async {
      await repository.loadAll();
      unknownSave = true;
      await expectLater(
        repository.saveCompany(name: '新規', tradeRole: 'customer'),
        throwsStateError,
      );
      await expectLater(
        repository.saveCompany(name: '新規', tradeRole: 'customer'),
        throwsStateError,
      );
      expect(saves, 1);
      unknownSave = false;
      await repository.loadAll();
      await repository.saveCompany(name: '照合後', tradeRole: 'customer');
      expect(saves, 2);
    },
  );
  test(
    'English scoped failures show a useful message without SQL internals',
    () async {
      final previous = SkoLanguageController.pack.value;
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      addTearDown(() => SkoLanguageController.pack.value = previous);
      await repository.loadAll();
      unknownSave = true;
      await expectLater(
        repository.saveCompany(name: 'New', tradeRole: 'customer'),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The result could not be confirmed. Reload the directory to check it.',
          ),
        ),
      );
    },
  );
  testWidgets(
    'read-only page has no register, edit, delete, contract or external actions',
    (tester) async {
      workspace['access'] = 'read';
      workspace['can_edit'] = false;
      await tester.pumpWidget(
        MaterialApp(
          home: TradeCompanyPage(
            mode: TradeCompanyPageMode.customer,
            companyId: company,
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('検証会社'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('SKO招待'), findsNothing);
      await tester.tap(find.text('検証会社'));
      await tester.pumpAndSettle();
      expect(find.text('会社情報'), findsOneWidget);
      expect(find.text('その他の操作'), findsNothing);
      await tester.tap(find.text('会社情報'));
      await tester.pumpAndSettle();
      expect(find.text('会社情報を編集'), findsNothing);
      expect(find.text('削除'), findsNothing);
      expect(find.widgetWithText(ListTile, '契約設定'), findsNothing);
      expect(find.text('注文請書生成'), findsNothing);
      expect(find.text('計算元を確認・変更'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'edit delegates see contact/contract operations but no administrator actions',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TradeCompanyPage(
            mode: TradeCompanyPageMode.customer,
            companyId: company,
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.text('SKO招待'), findsNothing);
      await tester.tap(find.text('検証会社'));
      await tester.pumpAndSettle();
      expect(find.text('会社情報'), findsOneWidget);
      expect(find.widgetWithText(ListTile, '契約設定'), findsOneWidget);
      final other = find.text('その他の操作');
      await tester.ensureVisible(other);
      await tester.pumpAndSettle();
      await tester.tap(other);
      await tester.pumpAndSettle();
      expect(find.text('会社情報を編集'), findsOneWidget);
      expect(find.text('削除'), findsOneWidget);
      for (final denied in [
        '計算元を確認・変更',
        '注文請書生成',
        '注文書生成',
        'SKO招待',
        '受領した承認済み書類',
        '共有設定',
      ]) {
        expect(find.text(denied), findsNothing);
      }
      await tester.tap(find.text('会社情報を編集'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '検証会社',
      );
      await tester.tap(find.text('キャンセル').last);
      await tester.pumpAndSettle();
      expect(saves, 0);
      await tester.tap(find.text('検証会社'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('会社情報'));
      await tester.pumpAndSettle();
      expect(find.text('会社情報を編集'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, '契約設定'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, '契約設定'));
      await tester.pumpAndSettle();
      expect(find.byType(SecondaryProtectedPage), findsOneWidget);
      expect(find.text('契約方式'), findsNothing);
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();
      expect(saves, 0);
      expect(
        requests.where((r) => r.url.path.contains('write_trade_company')),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'same actor new session cannot save a company editor opened under an old lease',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TradeCompanyPage(
            mode: TradeCompanyPageMode.customer,
            companyId: company,
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('検証会社'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('会社情報'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('会社情報を編集'));
      await tester.pumpAndSettle();
      final oldToken = client.auth.currentSession!.accessToken;
      await client.auth.signInWithPassword(
        email: 'fixture@example.test',
        password: 'synthetic-password',
      );
      expect(client.auth.currentUser!.id, actor);
      expect(client.auth.currentSession!.accessToken, isNot(oldToken));
      await tester.tap(find.widgetWithText(FilledButton, '保存'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('company-save-error')), findsOneWidget);
      expect(saves, 0);
      expect(
        requests.where((r) => r.url.path.contains('write_trade_company')),
        isEmpty,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '検証会社',
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

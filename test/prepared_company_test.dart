import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/auth/prepared_company_repository.dart';
import 'package:sk_works/features/auth/prepared_company_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

const actor = '10000000-0000-0000-0000-000000000001';
const company = '30000000-0000-0000-0000-000000000001';
const partner = '40000000-0000-0000-0000-000000000001';
String session(String suffix) {
  String enc(Object v) =>
      base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
  return jsonEncode({
    'access_token':
        '${enc({'alg': 'HS256'})}.${enc({'sub': actor, 'role': 'authenticated', 'session_id': suffix, 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.fixture',
    'refresh_token': 'fixture-$suffix',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {
      'id': actor,
      'aud': 'authenticated',
      'created_at': '2026-11-26T00:00:00Z',
      'app_metadata': {},
      'user_metadata': {},
    },
  });
}

Map<String, dynamic> offer({bool test = true, bool claim = false}) => {
  'partner_id': partner,
  'company_id': company,
  'company_name': '試験会社 長い会社名の表示を確認します',
  'representative_name': '試験管理者',
  'revision': 2,
  'can_accept_test': test,
  'can_claim_owner': claim,
};
void main() {
  late SupabaseClient client;
  late PreparedCompanyRepository repository;
  final calls = <http.Request>[];
  dynamic reply;
  Completer<void>? hold;
  setUp(() async {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
    calls.clear();
    hold = null;
    reply = {
      'contract_version': 1,
      'items': [offer()],
    };
    client = SupabaseClient(
      'https://prepared-company-fixture.invalid',
      'fixture-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        await hold?.future;
        return http.Response(
          jsonEncode(reply),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.setInitialSession(session('session-one'));
    repository = PreparedCompanyRepository(client);
  });
  tearDown(() async => client.dispose());
  test('受領可能な会社と版を読み取る', () async {
    final rows = await repository.load();
    expect(rows.single.companyId, company);
    expect(rows.single.canAcceptTest, true);
    expect(calls.single.headers['Authorization'], startsWith('Bearer '));
  });
  test('形式不正な応答を空一覧として隠さない', () async {
    reply = {};
    await expectLater(repository.load(), throwsFormatException);
  });
  test('受領可能なのに会社IDがない応答を拒否', () {
    final value = offer()..remove('company_id');
    expect(() => PreparedCompanyOffer.fromMap(value), throwsFormatException);
  });
  test('本人受領と検証受領の両指定を拒否', () async {
    await expectLater(
      repository.accept(PreparedCompanyOffer.fromMap(offer(claim: true))),
      throwsStateError,
    );
    expect(calls, isEmpty);
  });
  test('検証受領は対象と版と明示確認を送る', () async {
    reply = {'company_id': company, 'state': 'testing'};
    await repository.accept(PreparedCompanyOffer.fromMap(offer()));
    expect(jsonDecode(calls.single.body), {
      'p_action': 'accept_test',
      'p_partner': partner,
      'p_revision': 2,
      'p_values': {'accept': true},
    });
  });
  test('社長受領は専用の操作', () async {
    reply = {'company_id': company, 'state': 'claimed'};
    await repository.accept(
      PreparedCompanyOffer.fromMap(offer(test: false, claim: true)),
    );
    expect(jsonDecode(calls.single.body)['p_action'], 'claim_owner');
  });
  Map<String, dynamic> employeeOffer({bool actionable = true}) => {
    ...offer(test: false),
    'recipient_role': 'employee',
    'person_name': '試験従業員',
    'worker_id': '50000000-0000-0000-0000-000000000001',
    'can_claim_employee': actionable,
  };
  test('従業員受領は会社受領と区別し本登録へ接続する', () async {
    reply = {
      'company_id': company,
      'worker_id': '50000000-0000-0000-0000-000000000001',
      'invite_id': '60000000-0000-0000-0000-000000000001',
      'state': 'profile_pending',
    };
    final item = PreparedCompanyOffer.fromMap(employeeOffer());
    expect(item.isEmployee, true);
    await repository.accept(item);
    expect(jsonDecode(calls.single.body)['p_action'], 'claim_employee');
  });
  test('従業員に管理者権限を混在させた応答を拒否', () {
    expect(
      () => PreparedCompanyOffer.fromMap(
        employeeOffer()..['can_claim_owner'] = true,
      ),
      throwsFormatException,
    );
    expect(
      () => PreparedCompanyOffer.fromMap(employeeOffer()..remove('worker_id')),
      throwsFormatException,
    );
    expect(
      () => PreparedCompanyOffer.fromMap(
        employeeOffer()..['recipient_role'] = 'admin',
      ),
      throwsFormatException,
    );
  });
  test('従業員へ別の履歴IDを返した場合は完了しない', () async {
    reply = {
      'company_id': company,
      'worker_id': partner,
      'invite_id': actor,
      'state': 'profile_pending',
    };
    await expectLater(
      repository.accept(PreparedCompanyOffer.fromMap(employeeOffer())),
      throwsFormatException,
    );
  });
  testWidgets('未受領社長の準備待ちは受領ボタンを出さない', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PreparedCompanyPage(
          offers: [
            PreparedCompanyOffer.fromMap(employeeOffer(actionable: false)),
          ],
          repository: repository,
          onCompleted: () {},
          onRefresh: () {},
          onSignOut: () async {},
        ),
      ),
    );
    expect(find.text('会社の管理者の受領と従業員登録の準備を待っています。'), findsOneWidget);
    expect(find.text('従業員として本登録へ進む'), findsNothing);
  });
  testWidgets('従業員受領の確認には本登録未完了と会社承認を明示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PreparedCompanyPage(
          offers: [PreparedCompanyOffer.fromMap(employeeOffer())],
          repository: repository,
          onCompleted: () {},
          onRefresh: () {},
          onSignOut: () async {},
        ),
      ),
    );
    await tester.tap(find.text('従業員として本登録へ進む'));
    await tester.pumpAndSettle();
    expect(find.textContaining('この操作だけでは本登録は完了しません。'), findsOneWidget);
    await tester.tap(find.text('戻る'));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
  });
  test('別会社の受領応答を拒否', () async {
    reply = {'company_id': partner, 'state': 'testing'};
    await expectLater(
      repository.accept(PreparedCompanyOffer.fromMap(offer())),
      throwsFormatException,
    );
  });
  test('通信中のログイン変更では完了させない', () async {
    hold = Completer<void>();
    final pending = repository.load();
    await Future<void>.delayed(Duration.zero);
    await client.auth.setInitialSession(session('session-two'));
    hold!.complete();
    await expectLater(pending, throwsStateError);
  });
  for (final width in [320.0, 390.0, 768.0]) {
    testWidgets('狭幅$widthと文字拡大でボタンが見える', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: PreparedCompanyPage(
            offers: [PreparedCompanyOffer.fromMap(offer())],
            repository: repository,
            onCompleted: () {},
            onRefresh: () {},
            onSignOut: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('検証用の会社を開く'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('取消は受領処理を呼ばない', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PreparedCompanyPage(
          offers: [PreparedCompanyOffer.fromMap(offer())],
          repository: repository,
          onCompleted: () {},
          onRefresh: () {},
          onSignOut: () async {},
        ),
      ),
    );
    await tester.tap(find.text('検証用の会社を開く'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('戻る'));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
  });
  testWidgets('受領は通信中の連打を止める', (tester) async {
    reply = {'company_id': company, 'state': 'testing'};
    hold = Completer<void>();
    var completed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PreparedCompanyPage(
          offers: [PreparedCompanyOffer.fromMap(offer())],
          repository: repository,
          onCompleted: () => completed++,
          onRefresh: () {},
          onSignOut: () async {},
        ),
      ),
    );
    await tester.tap(find.text('検証用の会社を開く'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('確認して受け取る'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(calls.length, 1);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, '検証用の会社を開く'))
          .onPressed,
      isNull,
    );
    hold!.complete();
    await tester.pumpAndSettle();
    expect(completed, 1);
  });
  testWidgets('英語でも会社名・本人名を改変せず案内する', (tester) async {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    addTearDown(
      () =>
          SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PreparedCompanyPage(
          offers: [PreparedCompanyOffer.fromMap(offer())],
          repository: repository,
          onCompleted: () {},
          onRefresh: () {},
          onSignOut: () async {},
        ),
      ),
    );
    expect(find.text('Open the test company'), findsOneWidget);
    expect(find.text('試験会社 長い会社名の表示を確認します'), findsOneWidget);
    expect(find.text('Representative: 試験管理者'), findsOneWidget);
  });
}

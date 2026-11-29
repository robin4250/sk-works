import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/shared/monthly_trade_document_model99.dart';
import 'package:sk_works/features/shared/monthly_trade_document_repository99.dart';
import 'package:sk_works/features/shared/monthly_trade_document_page99.dart';
import 'package:sk_works/features/shared/trade_document_form_renderer.dart';

const cid = '10000000-0000-4000-8000-000000000001',
    actor = '20000000-0000-4000-8000-000000000001',
    sid = '30000000-0000-4000-8000-000000000001',
    tid = '40000000-0000-4000-8000-000000000001';
Map<String, dynamic> values() => {
  'mode': 'active_until_contract_end',
  'start_month': '2026-10-01',
  'end_month': null,
  'enabled': true,
  'unit_price_yen': 27000,
  'notes': 'Explicit note',
  'work_name': 'Work',
  'work_address': 'Address',
  'payment_conditions': 'Agreed payment',
};
Map<String, dynamic> scope({bool edit = true}) => {
  'contract_version': 2,
  'actor_id': actor,
  'session_id': sid,
  'company_id': cid,
  'card': 'trade_documents',
  'role': edit ? 'owner' : 'viewer',
  'access': edit ? 'edit' : 'read',
  'can_edit': edit,
  'can_administer': edit,
};
Map<String, dynamic> workspace99({
  Map<String, dynamic>? plan,
  bool edit = true,
}) => {
  'contract_version': 1,
  'actor_id': actor,
  'session_id': sid,
  'company_id': cid,
  'trade_company_id': tid,
  'authorization': scope(edit: edit),
  'can_edit': edit,
  'plan': plan,
  'defaults': {
    'work_name': 'Work',
    'work_address': 'Address',
    'payment_conditions': 'Agreed payment',
    'notes': 'Explicit note',
    'intro_text': 'Saved introduction',
    'acceptance_text': 'Saved acceptance',
    'registered_unit_price_yen': 31500,
  },
  'saved': <dynamic>[],
  'has_more': false,
  'next_before_month': null,
};
MonthlyTradeWorkspace99 decode(Object raw, {bool saving = false}) =>
    MonthlyTradeWorkspace99.fromJson(
      raw,
      companyId: cid,
      tradeCompanyId: tid,
      actorId: actor,
      sessionId: sid,
      saving: saving,
    );

class Fake99 extends MonthlyTradeDocumentGateway99 {
  Fake99({this.edit = true}) {
    _w = decode(
      workspace99(
        edit: edit,
        plan: {...values(), 'revision': 1, 'issue_day': 15, 'terms_version': 1},
      ),
    );
  }
  final bool edit;
  late MonthlyTradeWorkspace99 _w;
  MonthlyTradeValues99? received;
  bool unconfirmed = false;
  int saves = 0;
  @override
  MonthlyTradeWorkspace99 get workspace => _w;
  @override
  List<MonthlyTradeSaved99> get saved => _w.saved;
  @override
  bool get canEdit => edit && !unconfirmed;
  @override
  bool get uncertain => unconfirmed;
  @override
  bool get requiresReopen => false;
  @override
  void requireCurrent() {}
  @override
  Future<void> load({bool more = false}) async {
    unconfirmed = false;
    notifyListeners();
  }

  @override
  Future<int> save(MonthlyTradeValues99 v) async {
    received = v;
    saves++;
    _w = decode(
      workspace99(
        plan: {...v.json, 'revision': 2, 'issue_day': 15, 'terms_version': 1},
      ),
    );
    notifyListeners();
    return 0;
  }

  @override
  Future<MonthlyTradeCopy99> copy(MonthlyTradeSaved99 row) =>
      throw UnimplementedError();
  @override
  Future<void> verifyCopy(MonthlyTradeCopy99 initial) async {}
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
  );
  test('strict workspace, null plan, unknown money not coerced', () {
    expect(decode(workspace99()).revision, 0);
    for (final change in [
      {'company_id': tid},
      {'session_id': tid},
      {'trade_company_id': cid},
      {'unknown': true},
    ]) {
      expect(
        () => decode({...workspace99(), ...change}),
        throwsFormatException,
      );
    }
    expect(
      () =>
          MonthlyTradeValues99.fromJson({...values(), 'unit_price_yen': null}),
      throwsFormatException,
    );
    expect(
      () => MonthlyTradeValues99.fromJson({...values(), 'unit_price_yen': 0}),
      throwsFormatException,
    );
    expect(
      () => MonthlyTradeValues99.fromJson({
        ...values(),
        'end_month': '2026-09-01',
      }),
      throwsFormatException,
    );
  });
  test('incomplete saved pair rejected', () {
    final row = {
      'id': '50000000-0000-4000-8000-000000000001',
      'pair_id': '60000000-0000-4000-8000-000000000001',
      'kind': 'order',
      'month': '2026-10-01',
      'issue_date': '2026-09-15',
      'hash': 'a' * 64,
      'created_at': '2026-11-29T00:00:00Z',
      'status': 'unsigned_draft',
    };
    expect(
      () => decode({
        ...workspace99(),
        'saved': [row],
      }),
      throwsFormatException,
    );
  });
  testWidgets('read-only page does not enable settings save', (tester) async {
    final fake = Fake99(edit: false);
    await tester.pumpWidget(
      MaterialApp(
        home: MonthlyTradeDocumentPage99(
          companyId: cid,
          tradeCompanyId: tid,
          companyName: 'Synthetic company',
          repositoryOverride: fake,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('閲覧のみの権限です。'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('monthly99-save')))
          .onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox());
    fake.dispose();
  });
  testWidgets('explicit October plan and price saved, confirmation required', (
    tester,
  ) async {
    final fake = Fake99();
    await tester.pumpWidget(
      MaterialApp(
        home: MonthlyTradeDocumentPage99(
          companyId: cid,
          tradeCompanyId: tid,
          companyName: 'Synthetic company',
          repositoryOverride: fake,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final price = find.byType(TextFormField).first;
    await tester.enterText(price, '24500');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final scroll = Scrollable.ensureVisible(
      tester.element(find.byKey(const ValueKey('monthly99-save'))),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await scroll;
    await tester.tap(find.byKey(const ValueKey('monthly99-save')));
    await tester.pumpAndSettle();
    expect(fake.saves, 0);
    await tester.tap(find.text('保存する'));
    await tester.pumpAndSettle();
    expect(fake.saves, 1);
    expect(fake.received!.json['start_month'], '2026-10-01');
    expect(fake.received!.json['end_month'], isNull);
    expect(fake.received!.json['unit_price_yen'], 24500);
    expect(fake.received!.json['notes'], 'Explicit note');
    await tester.pumpWidget(const SizedBox());
    fake.dispose();
  });
  testWidgets('unknown save disables resend and exposes fact reload', (
    tester,
  ) async {
    final fake = Fake99()..unconfirmed = true;
    await tester.pumpWidget(
      MaterialApp(
        home: MonthlyTradeDocumentPage99(
          companyId: cid,
          tradeCompanyId: tid,
          companyName: 'Synthetic company',
          repositoryOverride: fake,
        ),
      ),
    );
    await tester.pumpAndSettle();
    fake.unconfirmed = true;
    fake.notifyListeners();
    await tester.pump();
    expect(find.byKey(const ValueKey('monthly99-uncertain')), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('monthly99-save')))
          .onPressed,
      isNull,
    );
    expect(find.text('再読み込み'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    fake.dispose();
  });
  group('captured SDK HTTP contract (mock HTTP, not real GoTrue)', () {
    late SupabaseClient client;
    late MonthlyTradeDocumentRepository99 repo;
    late Map<String, dynamic>? plan;
    late List<String> calls;
    late bool loseSave, wrongScope;
    late String token;
    setUp(() async {
      plan = null;
      calls = [];
      loseSave = false;
      wrongScope = false;
      String part(Object x) =>
          base64Url.encode(utf8.encode(jsonEncode(x))).replaceAll('=', '');
      token =
          '${part({'alg': 'HS256'})}.${part({'sub': actor, 'session_id': sid, 'role': 'authenticated', 'exp': 4102444800})}.synthetic';
      client = SupabaseClient(
        'https://fixture.invalid',
        'synthetic-public',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          Object raw;
          if (r.url.path.endsWith('/auth/v1/token')) {
            raw = {
              'access_token': token,
              'refresh_token': 'synthetic',
              'expires_in': 3600,
              'token_type': 'bearer',
              'user': {
                'id': actor,
                'aud': 'authenticated',
                'role': 'authenticated',
                'created_at': '2026-01-01T00:00:00Z',
              },
            };
          } else {
            final name = r.url.path.split('/').last;
            calls.add(name);
            final args = jsonDecode(r.body) as Map;
            expect(args['p_company_id'], cid);
            expect(
              r.headers['Authorization'] ?? r.headers['authorization'],
              'Bearer $token',
            );
            if (name == 'monthly_trade_document_save99') {
              expect(args['p_trade_company_id'], tid);
              expect(args['p_expected_revision'], plan?['revision'] ?? 0);
              monthlyUuid99(args['p_operation_id']);
              plan = {
                ...Map<String, dynamic>.from(args['p_values'] as Map),
                'revision': (plan?['revision'] as int? ?? 0) + 1,
                'issue_day': 15,
                'terms_version': 1,
              };
              if (loseSave) {
                throw TimeoutException('synthetic response loss after commit');
              }
              raw = {
                ...workspace99(plan: plan),
                'save_completed': true,
                'operation_id': args['p_operation_id'],
                'generated_count': 0,
              };
            } else if (name == 'monthly_trade_document_workspace99') {
              expect(args['p_trade_company_id'], tid);
              raw = workspace99(plan: plan);
              if (wrongScope) (raw as Map)['session_id'] = tid;
            } else {
              throw StateError('Unexpected RPC $name');
            }
          }
          return http.Response(
            jsonEncode(raw),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      await client.auth.signInWithPassword(
        email: 'synthetic@example.invalid',
        password: 'not-real',
      );
      repo = MonthlyTradeDocumentRepository99(client, cid, tid);
    });
    tearDown(() async {
      repo.dispose();
      await client.dispose();
    });
    test(
      'CAS/op and save reply independently re-read before success',
      () async {
        await repo.load();
        expect(repo.canEdit, isTrue);
        await repo.save(MonthlyTradeValues99.fromJson(values()));
        expect(repo.uncertain, isFalse);
        expect(repo.workspace!.revision, 1);
        expect(calls, [
          'monthly_trade_document_workspace99',
          'monthly_trade_document_save99',
          'monthly_trade_document_workspace99',
        ]);
      },
    );
    test(
      'committed response loss cannot automatically resend; reload facts',
      () async {
        await repo.load();
        loseSave = true;
        await expectLater(
          repo.save(MonthlyTradeValues99.fromJson(values())),
          throwsStateError,
        );
        expect(repo.uncertain, isTrue);
        expect(repo.canEdit, isFalse);
        await expectLater(
          repo.save(MonthlyTradeValues99.fromJson(values())),
          throwsStateError,
        );
        expect(
          calls.where((v) => v == 'monthly_trade_document_save99').length,
          1,
        );
        expect(repo.requiresReopen, isTrue);
        repo.dispose();
        repo = MonthlyTradeDocumentRepository99(client, cid, tid);
        await repo.load();
        expect(repo.workspace!.revision, 1);
        expect(repo.uncertain, isFalse);
      },
    );
    test('wrong SID receipt denied', () async {
      wrongScope = true;
      await expectLater(repo.load(), throwsFormatException);
      expect(repo.canEdit, isFalse);
    });
  });
  final path = Platform.environment['MONTHLY99_ACTUAL'];
  test(
    'actual native SQL replies strict DTO and canonical PDF (not real HTTP auth)',
    () async {
      final data = jsonDecode(File(path!).readAsStringSync()) as Map;
      MonthlyTradeWorkspace99 parse(Map x, {bool saving = false}) =>
          MonthlyTradeWorkspace99.fromJson(
            x,
            companyId: x['company_id'] as String,
            tradeCompanyId: x['trade_company_id'] as String,
            actorId: x['actor_id'] as String,
            sessionId: x['session_id'] as String,
            saving: saving,
          );
      parse(data['workspace_before'] as Map);
      final save = parse(data['save'] as Map, saving: true);
      parse(data['save_second'] as Map, saving: true);
      parse(data['save_third'] as Map, saving: true);
      final raw = data['copy'] as Map;
      final row = save.saved.firstWhere(
        (r) => r.id == (raw['snapshot'] as Map)['id'],
      );
      MonthlyTradeCopy99 copy(Map x) => MonthlyTradeCopy99.fromJson(
        x,
        companyId: x['company_id'] as String,
        tradeCompanyId: x['trade_company_id'] as String,
        actorId: x['actor_id'] as String,
        sessionId: x['session_id'] as String,
        expected: row,
      );
      final result = copy(raw);
      expect(result.payload['total_amount_yen'], isNull);
      expect(result.payload['tax_amount_yen'], isNull);
      expect(result.payload['signature_status'], 'unsigned');
      final bytes = await TradeDocumentFormRenderer.canonical(result.payload);
      expect(ascii.decode(bytes.take(4).toList()), '%PDF');
      expect(bytes.length, greaterThan(1000));
      for (final patch in [
        {'total_amount_yen': 0},
        {'tax_amount_yen': 0},
        {'signature_status': 'signed'},
      ]) {
        expect(
          () => copy({
            ...raw,
            'payload': {...result.payload, ...patch},
          }),
          throwsFormatException,
        );
      }
    },
    skip: path == null ? 'External native fixture not provided' : false,
  );
}

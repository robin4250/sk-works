import 'dart:math' as math;
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_transport87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late DocumentWarehouseTransport87 repo;
  bool paginated = false, conflicting = false, allowWrite = false;
  Map<String, dynamic>? lastCommand;
  Map<String, dynamic> entry(int revision) => {
    'id': 'template-one',
    'name': 'Form',
    'revision': revision,
    'version': revision,
    'asset_id': 'source-one',
    'layout': [],
  };
  var sid = 'session-one', responseSid = 'session-one', company = 'company-one';
  var reads = 0, mutations = 0, assets = 0;
  Map<String, dynamic> context() => {
    'contract_version': 1,
    'company_id': 'company-one',
    'actor_id': 'actor-one',
    'session_id': responseSid,
  };
  setUp(() async {
    paginated = false;
    conflicting = false;
    allowWrite = false;
    lastCommand = null;
    sid = 'session-one';
    responseSid = sid;
    company = 'company-one';
    reads = 0;
    mutations = 0;
    assets = 0;
    client = SupabaseClient(
      'https://fixture.example.test',
      'synthetic-anon',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        Object data;
        if (r.url.path == '/auth/v1/token') {
          String enc(Object v) =>
              base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
          data = {
            'access_token':
                '${enc({'alg': 'HS256'})}.${enc({'sub': 'actor-one', 'role': 'authenticated', 'session_id': sid, 'exp': 4102444800})}.synthetic',
            'refresh_token': 'fixture',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': 'actor-one',
              'aud': 'authenticated',
              'role': 'authenticated',
              'email': 'fixture@example.test',
              'created_at': '2026-01-01T00:00:00Z',
              'app_metadata': {},
              'user_metadata': {},
            },
          };
        } else if (r.url.path.endsWith('/rpc/document_warehouse_workspace87')) {
          reads++;
          expect(jsonDecode(r.body)['p_company_id'], 'company-one');
          data = {
            ...context(),
            'capabilities': {'template_create': true},
            'templates': paginated
                ? [
                    entry(
                      jsonDecode(r.body)['p_cursor'] == null
                          ? 1
                          : conflicting
                          ? 2
                          : 1,
                    ),
                  ]
                : [],
            'drafts': [],
            'employees': [],
            'next_cursor': paginated && jsonDecode(r.body)['p_cursor'] == null
                ? 'next-one'
                : null,
          };
        } else if (r.url.path.endsWith('/rpc/document_warehouse_read87')) {
          data = {
            ...context(),
            ...entry(1),
            'layout': [
              {
                'id': 'text-one',
                'kind': 'text',
                'page': 1,
                'x': 10,
                'y': 20,
                'width': 100,
                'height': 30,
                'rotation': 90,
                'font_size': 12,
                'text': '登録文字',
              },
            ],
          };
        } else if (r.url.path.endsWith(
          '/rpc/document_warehouse_stamp_catalog119',
        )) {
          expect(jsonDecode(r.body)['p_company_id'], 'company-one');
          data = {
            ...context(),
            'stamps': [
              {'id': 'stamp-one', 'name': '丸印', 'revision': 7, 'hidden': false},
            ],
          };
        } else if (r.url.path.endsWith(
          '/rpc/document_warehouse_stamp_update119',
        )) {
          mutations++;
          lastCommand = Map<String, dynamic>.from(jsonDecode(r.body));
          data = {...context(), 'asset_id': 'stamp-one', 'revision': 8};
        } else if (r.url.path.contains('mutate')) {
          mutations++;
          lastCommand = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
          if (!allowWrite) return http.Response('{}', 503, request: r);
          data = {
            ...context(),
            ...entry(2),
            'layout': lastCommand!['p_payload']['layout'] ?? [],
          };
        } else {
          return http.Response('{}', 400, request: r);
        }
        return http.Response(
          jsonEncode(data),
          200,
          request: r,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await client.auth.signInWithPassword(
      email: 'fixture@example.test',
      password: 'synthetic',
    );
    repo = DocumentWarehouseTransport87(
      client,
      companyId: 'company-one',
      currentCompany: () => company,
      assetClient: MockClient((r) async {
        assets++;
        expect(r.headers['x-company-id'], 'company-one');
        expect(r.headers['x-asset-id'], 'asset-one');
        expect(r.headers['authorization'], startsWith('Bearer '));
        return http.Response.bytes(
          [37, 80, 68, 70],
          200,
          headers: {'cache-control': 'no-store'},
        );
      }),
    );
  });
  tearDown(() async {
    repo.dispose();
    await client.dispose();
  });
  test(
    'real RPC initial admission succeeds; private byte proxy only; no mutation',
    () async {
      final v = await repo.load();
      expect(v.templates, isEmpty);
      expect(reads, 1);
      expect(await repo.asset('asset-one'), [37, 80, 68, 70]);
      expect(assets, 1);
      expect(mutations, 0);
    },
  );
  test(
    'foreign SID receipt rejected and repository permanently invalidated',
    () async {
      responseSid = 'foreign';
      await expectLater(repo.load(), throwsA(anything));
      responseSid = sid;
      await expectLater(repo.load(), throwsA(anything));
      expect(reads, 1);
      expect(assets, 0);
    },
  );
  test('company switch prevents asset request and clears scope', () async {
    await repo.load();
    company = 'company-two';
    await expectLater(repo.asset('asset-one'), throwsStateError);
    expect(assets, 0);
    expect(mutations, 0);
  });
  test('same UID re-login with new SID cannot reuse old repository', () async {
    await repo.load();
    sid = 'session-two';
    await client.auth.signInWithPassword(
      email: 'fixture@example.test',
      password: 'synthetic',
    );
    await Future<void>.delayed(Duration.zero);
    await expectLater(repo.asset('asset-one'), throwsStateError);
    expect(assets, 0);
    expect(mutations, 0);
  });
  test(
    'initial list is bounded; continuation is explicit and deduplicates identical revisions',
    () async {
      paginated = true;
      final first = await repo.load();
      expect(reads, 1);
      expect(first.templates.length, 1);
      expect(repo.hasMore, isTrue);
      final next = await repo.loadMore();
      expect(reads, 2);
      expect(next.templates.length, 1);
      expect(repo.hasMore, isFalse);
      expect(mutations, 0);
    },
  );
  test(
    'changed revision across pages refuses stale merge and retires the scope',
    () async {
      paginated = true;
      await repo.load();
      conflicting = true;
      await expectLater(repo.loadMore(), throwsStateError);
      await expectLater(repo.asset('asset-one'), throwsStateError);
      expect(assets, 0);
      expect(mutations, 0);
    },
  );
  test(
    'template layout save pins CAS and operation ID, maps degrees without changing paper coordinates',
    () async {
      final e = await repo.templateVersion('template-one', 1);
      expect(e.elements.single.rotation, closeTo(math.pi / 2, 0.000001));
      allowWrite = true;
      final saved = await repo.saveTemplateLayout(e, e.elements);
      expect(saved.version, 2);
      expect(mutations, 1);
      expect(lastCommand!['p_operation'], 'template_layout');
      expect(lastCommand!['p_expected_revision'], 1);
      expect(
        lastCommand!['p_operation_id'],
        matches(RegExp(r'^[a-f0-9-]{36}$')),
      );
      final wire = lastCommand!['p_payload']['layout'][0];
      expect(wire['page'], 1);
      expect(wire['rotation'], 90);
      expect(wire['x'], 10);
      expect(wire['y'], 20);
    },
  );
  test(
    'foreign mutation receipt stops further writes and never falls back',
    () async {
      final e = await repo.templateVersion('template-one', 1);
      allowWrite = true;
      responseSid = 'foreign';
      await expectLater(
        repo.saveTemplateLayout(e, e.elements),
        throwsFormatException,
      );
      responseSid = sid;
      await expectLater(
        repo.saveTemplateLayout(e, e.elements),
        throwsStateError,
      );
      expect(mutations, 1);
    },
  );
  test(
    'read-only warehouse grant serializes only read and keeps all editing grants false',
    () async {
      await repo.load();
      allowWrite = true;
      await repo.grantManager(
        const WarehouseManager87('reviewer', 'Reviewer', 0, {}, 'viewer'),
        {'read'},
      );
      expect(lastCommand!['p_operation'], 'grant_subadmin');
      final caps = lastCommand!['p_payload']['capabilities'] as Map;
      expect(caps['read'], isTrue);
      expect(caps.length, 9);
      expect(
        caps.entries
            .where((e) => e.key != 'read')
            .every((e) => e.value == false),
        isTrue,
      );
      expect(
        caps.keys.any(
          (k) =>
              k.toString().contains('payroll') ||
              k.toString().contains('finance'),
        ),
        isFalse,
      );
      expect(mutations, 1);
    },
  );
  test(
    'stamp metadata uses fresh revision and captured company without image writes',
    () async {
      await repo.updateStamp119(
        'stamp-one',
        name: 'すみだ建設株式会社・丸印',
        hidden: true,
      );
      expect(lastCommand!['p_company_id'], 'company-one');
      expect(lastCommand!['p_revision'], 7);
      expect(lastCommand!['p_name'], 'すみだ建設株式会社・丸印');
      expect(lastCommand!['p_hidden'], true);
      expect(mutations, 1);
      expect(assets, 0);
    },
  );
  test('foreign stamp catalog receipt prevents metadata mutation', () async {
    responseSid = 'foreign-session';
    await expectLater(
      repo.updateStamp119('stamp-one', hidden: true),
      throwsFormatException,
    );
    expect(mutations, 0);
    expect(assets, 0);
  });
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/standard_employee_documents111.dart';
import 'package:sk_works/features/people/worker_document_repository.dart';
import 'package:sk_works/features/people/worker_document_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'common_allowance_entry_access_test.dart' show session;

const company = '10000000-0000-4000-8000-000000000001';
Map<String, dynamic> row(String id, String name, {bool active = true}) => {
  'id': id,
  'name': name,
  'company_id': company,
  'scope': 'internal',
  'upstream_name': '',
  'is_active': active,
  'is_required': true,
  'expiry_required': false,
  'archived_at': null,
};

class SettingsFixture111 extends WorkerDocumentRepository {
  SettingsFixture111(SupabaseClient client) : super.forTesting(client);
  @override
  Future<bool> canManageRequirements() async => true;
  @override
  Future<bool> canManageStatuses() async => true;
  @override
  Future<bool Function()> captureAttachmentReadScope() async =>
      () => true;
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll({
    bool includeHiddenRequirements = false,
  }) async => {
    'workers': [],
    'requirements': [],
    'retained_requirements': [],
    'statuses': [],
    'exemptions': [],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late WorkerDocumentRepository repository;
  var records = <Map<String, dynamic>>[];
  var writes = <http.Request>[];
  var role = 'owner';
  var changeSession = false;
  final originalPack = SkoLanguageController.pack.value;
  setUp(() async {
    records = [];
    writes = [];
    role = 'owner';
    changeSession = false;
    client = SupabaseClient(
      'https://standard-documents.invalid',
      'public-fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        expect(request.url.host, 'standard-documents.invalid');
        Object result;
        if (request.url.path == '/rest/v1/company_members') {
          if (changeSession) {
            changeSession = false;
            await client.auth.setInitialSession(
              jsonEncode(session('00000000-0000-4000-8000-000000000099')),
            );
          }
          result = [
            {'company_id': company, 'role': role},
          ];
        } else if (request.url.path == '/rest/v1/document_requirements') {
          if (request.method == 'GET') {
            expect(request.url.queryParameters['company_id'], 'eq.$company');
            result = records;
          } else if (request.method == 'POST') {
            writes.add(request);
            final value = Map<String, dynamic>.from(
              jsonDecode(request.body) as Map,
            );
            expect(value['company_id'], company);
            final created = {
              ...row('new-${records.length}', value['name'] as String),
              ...value,
            };
            records.add(created);
            result = created;
          } else if (request.method == 'PATCH') {
            writes.add(request);
            expect(request.url.queryParameters['company_id'], 'eq.$company');
            final id = request.url.queryParameters['id']!.substring(3);
            final selected = records.singleWhere((r) => r['id'] == id);
            expect(
              request.url.queryParameters['is_active'],
              'eq.${selected['is_active']}',
            );
            selected.addAll(
              Map<String, dynamic>.from(jsonDecode(request.body) as Map),
            );
            result = [
              {'id': id},
            ];
          } else {
            throw StateError('Unexpected document command');
          }
        } else {
          throw StateError(
            'No employee data or attachments may change: ${request.url.path}',
          );
        }
        return http.Response(
          jsonEncode(result),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    await client.auth.setInitialSession(
      jsonEncode(session('00000000-0000-4000-8000-000000000001')),
    );
    repository = WorkerDocumentRepository.forTesting(client);
  });
  tearDown(() async {
    SkoLanguageController.pack.value = originalPack;
    await client.dispose();
  });
  test('three defaults use one either-or identity item', () {
    expect(standardEmployeeDocuments111.map((r) => r.name), [
      '運転免許証',
      identityDocumentName111,
      '銀行口座情報',
    ]);
    expect(
      WorkerDocumentRepository.defaultRequirements.where(
        (r) => r['name'] == identityDocumentName111,
      ),
      hasLength(1),
    );
    expect(
      WorkerDocumentRepository.defaultRequirements.where(
        (r) => const ['住民票', 'マイナンバーカード'].contains(r['name']),
      ),
      isEmpty,
    );
  });
  test(
    'selecting creates one scoped default; repeated selection retains the original ID',
    () async {
      await repository.setStandardEmployeeDocument111('運転免許証', true);
      final id = records.single['id'];
      await repository.setStandardEmployeeDocument111('運転免許証', true);
      expect(records.single['id'], id);
      expect(writes, hasLength(1));
      expect(records.single['expiry_required'], true);
      await repository.setStandardEmployeeDocument111('運転免許証', false);
      expect(records.single['is_active'], false);
      expect(writes.last.body, '{"is_active":false}');
    },
  );
  test(
    'either-or selection retains old record IDs and hides separate identity requirements only',
    () async {
      records = [
        row('my-number', 'マイナンバーカード'),
        row('residence', '住民票'),
        row('license', '運転免許証'),
      ];
      await repository.setStandardEmployeeDocument111(
        identityDocumentName111,
        true,
      );
      expect(records, hasLength(4));
      expect(records[0]['is_active'], false);
      expect(records[1]['is_active'], false);
      expect(records[2]['is_active'], true);
      expect(records.last['expiry_required'], false);
      expect(writes.where((r) => r.method == 'PATCH'), hasLength(2));
      expect(writes.every((r) => r.method != 'DELETE'), true);
    },
  );
  test('an existing identity alias keeps its registered name and ID', () async {
    records = [row('existing-id', 'マイナンバー or 住民票')];
    await repository.setStandardEmployeeDocument111(
      identityDocumentName111,
      true,
    );
    expect(records, hasLength(1));
    expect(records.single['id'], 'existing-id');
    expect(records.single['name'], 'マイナンバー or 住民票');
    expect(writes, isEmpty);
  });
  test(
    'archived original requires explicit restoration and never creates a duplicate',
    () async {
      records = [
        {
          ...row('original', '銀行口座情報', active: false),
          'archived_at': '2026-11-01T00:00:00Z',
        },
      ];
      await expectLater(
        repository.setStandardEmployeeDocument111('銀行口座情報', true),
        throwsStateError,
      );
      expect(writes, isEmpty);
    },
  );
  test('viewer and changed session cannot create requirements', () async {
    role = 'viewer';
    await expectLater(
      repository.setStandardEmployeeDocument111('銀行口座情報', true),
      throwsStateError,
    );
    expect(writes, isEmpty);
    role = 'owner';
    changeSession = true;
    await expectLater(
      repository.setStandardEmployeeDocument111('銀行口座情報', true),
      throwsStateError,
    );
    expect(writes, isEmpty);
  });
  testWidgets(
    'defaults are always visible before any save, checkboxes reflect company choice',
    (tester) async {
      final selections = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StandardEmployeeDocuments111(
                rows: [row('bank', '銀行口座情報')],
                busy: {},
                onChanged: (item, value) =>
                    selections.add('${item.name}:$value'),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(CheckboxListTile), findsNWidgets(3));
      final bank = tester.widget<CheckboxListTile>(
        find.byKey(const ValueKey('standard-document111:銀行口座情報')),
      );
      expect(bank.value, true);
      expect(selections, isEmpty);
      await tester.tap(
        find.byKey(const ValueKey('standard-document111:運転免許証')),
      );
      expect(selections, ['運転免許証:true']);
    },
  );
  testWidgets(
    'English preserves the same three choices and license completion explanation',
    (tester) async {
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StandardEmployeeDocuments111(
                rows: const [],
                busy: {},
                onChanged: (_, __) {},
              ),
            ),
          ),
        ),
      );
      expect(
        find.text('My Number card or residence certificate'),
        findsOneWidget,
      );
      expect(find.textContaining('I do not have one'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNWidgets(3));
    },
  );
  testWidgets(
    'empty company settings shows all three standard choices on a narrow phone',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: WorkerDocumentPage(
            view: WorkerDocumentView.settings,
            repositoryOverride: SettingsFixture111(client),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StandardEmployeeDocuments111), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('standard-document111:銀行口座情報')),
      );
      expect(find.byType(CheckboxListTile), findsNWidgets(3));
      expect(tester.takeException(), isNull);
      expect(writes, isEmpty);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/worker_document_page.dart';
import 'package:sk_works/features/people/worker_document_repository.dart';

// Isolated repository fixture. No JWT or production/network request is used.
class _Repository extends WorkerDocumentRepository {
  _Repository(super.client) : super.forTesting();
  @override
  String get actorId => 'test-only-admin';
  bool editPolicy = true;
  final calls = <({String action, Map<String, dynamic> value})>[];
  final row = <String, dynamic>{
    'id': 'requirement',
    'company_id': 'test-company',
    'name': '動作確認書類',
    'scope': 'internal',
    'is_required': true,
    'expiry_required': false,
    'is_active': true,
    'archived_at': null,
  };
  @override
  Future<bool> canManageRequirements() async => true;
  @override
  Future<bool> canManageStatuses() async => true;
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll({
    bool includeHiddenRequirements = false,
  }) async => {
    'requirements': [Map.of(row)],
    'retained_requirements': [Map.of(row)],
    'workers': [],
    'statuses': [],
  };
  @override
  Future<Map<String, dynamic>> warehouseRequest104(
    String action, [
    Map<String, dynamic> value = const {},
  ]) async {
    calls.add((action: action, value: Map.of(value)));
    if (action == 'bindings') {
      return {
        'bindings': [
          {
            'requirement_id': 'requirement',
            'revision': 7,
            'template_id': 'template',
            'template_version': 2,
            'name': '倉庫確認書式',
            'field_policy': {
              'reviewed': false,
              'fields': [],
              'signer_roles': ['employee'],
              'guarantor_id_required': false,
            },
          },
        ],
      };
    }
    if (action == 'policy_template') {
      return {
        'template_id': 'template',
        'template_version': 2,
        'can_edit_policy': editPolicy,
        'layout': [
          {
            'id': 'name',
            'kind': 'text',
            'page': 1,
            'text': '',
            'field': 'worker.name',
          },
          {'id': 'clause', 'kind': 'text', 'page': 1, 'text': '会社本文'},
        ],
      };
    }
    if (action == 'save') return {};
    throw StateError('Unexpected action $action');
  }
}

void main() {
  late SupabaseClient client;
  late _Repository repo;
  setUp(() {
    client = SupabaseClient(
      'https://synthetic.invalid',
      'fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repo = _Repository(client);
  });
  tearDown(() async => client.dispose());
  Future<void> open(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(1024, 1366));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: WorkerDocumentPage(
          view: WorkerDocumentView.settings,
          repositoryOverride: repo,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('編集'));
    await t.pumpAndSettle();
  }

  testWidgets(
    'metadata-only save preserves pinned version and leaves policy untouched',
    (t) async {
      await open(t);
      await t.ensureVisible(find.widgetWithText(FilledButton, '保存'));
      await t.tap(find.widgetWithText(FilledButton, '保存'));
      await t.pumpAndSettle();
      final save = repo.calls.singleWhere((r) => r.action == 'save').value;
      expect(save['template_id'], 'template');
      expect(save['template_version'], 2);
      expect(save['expected_binding_revision'], 7);
      expect(save.containsKey('field_policy'), isFalse);
      expect(save['expected_requirement']['id'], isNull);
    },
  );
  testWidgets(
    'explicitly reviewed settings are submitted with exact pinned metadata',
    (t) async {
      await open(t);
      await t.ensureVisible(find.text('設定する'));
      await t.tap(find.text('設定する'));
      await t.pumpAndSettle();
      final request = repo.calls
          .singleWhere((r) => r.action == 'policy_template')
          .value;
      expect(request, {
        'template_id': 'template',
        'template_version': 2,
        'requirement_id': 'requirement',
      });
      await t.tap(find.byKey(const ValueKey('policy-enable105-name')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('policy-reviewed105')));
      await t.tap(find.byKey(const ValueKey('policy-reviewed105')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('この入力欄設定を使う'));
      await t.tap(find.text('この入力欄設定を使う'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.widgetWithText(FilledButton, '保存'));
      await t.tap(find.widgetWithText(FilledButton, '保存'));
      await t.pumpAndSettle();
      final save = repo.calls.singleWhere((r) => r.action == 'save').value;
      expect(save['template_version'], 2);
      expect(save['expected_binding_revision'], 7);
      expect(save['field_policy']['reviewed'], isTrue);
      expect((save['field_policy']['fields'] as List).single['key'], 'name');
      expect(save['field_policy']['signer_roles'], ['employee']);
    },
  );
  testWidgets(
    'no warehouse create capability cannot open mutable input settings',
    (t) async {
      repo.editPolicy = false;
      await open(t);
      await t.ensureVisible(find.text('設定する'));
      await t.tap(find.text('設定する'));
      await t.pumpAndSettle();
      expect(find.text('書式の入力欄を設定'), findsNothing);
      expect(find.textContaining('入力欄設定を開けません'), findsOneWidget);
      expect(repo.calls.where((r) => r.action == 'save'), isEmpty);
    },
  );
}

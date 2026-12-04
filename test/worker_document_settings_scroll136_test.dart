import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'fixtures/qualification_ui_session_fixture.dart';
import 'package:sk_works/features/qualifications/qualification_cloud_page.dart';
import 'package:sk_works/features/qualifications/qualification_cloud_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/worker_document_page.dart';
import 'package:sk_works/features/people/worker_document_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

class _Repository extends WorkerDocumentRepository {
  _Repository(super.client) : super.forTesting();
  int reads = 0;
  @override
  Future<bool Function()> captureAttachmentReadScope() async =>
      () => true;
  @override
  String? get actorId => 'fixture-manager';
  @override
  Future<bool> canManageRequirements() async => true;
  @override
  Future<bool> canManageStatuses() async => true;
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll({
    bool includeHiddenRequirements = false,
  }) async {
    reads++;
    return {
      'workers': [
        {'id': 'worker-a', 'name': 'Employee A'},
        {'id': 'worker-b', 'name': 'Employee B'},
      ],
      'statuses': [],
      'requirements': [
        for (var i = 0; i < 20; i++)
          {
            'id': 'row-$i',
            'name': 'Document $i',
            'scope': 'internal',
            'is_active': true,
            'is_required': false,
            'expiry_required': false,
          },
      ],
    };
  }
}

class _Qualifications
    with QualificationUiSessionFixture
    implements QualificationCloudRepository {
  int reads = 0;
  @override
  Future<bool Function()> captureAttachmentReadScope() async =>
      () => false;
  @override
  Future<bool> canManageMaster() async => false;
  @override
  Future<bool> canManageWorkerQualifications() async => false;
  @override
  Future<Map<String, dynamic>> loadAll() async {
    reads++;
    return {
      'workers': [
        {'id': 'worker', 'name': 'Employee'},
      ],
      'masters': [
        for (var i = 0; i < 12; i++)
          {'id': 'master-$i', 'name': 'Qualification $i'},
      ],
      'qualifications': [
        for (var i = 0; i < 12; i++)
          {
            'id': 'qualification-$i',
            'worker_id': 'worker',
            'qualification_master_id': 'master-$i',
          },
      ],
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected mutation');
}

void main() {
  late SupabaseClient client;
  setUp(() {
    client = SupabaseClient(
      'https://example.test',
      'fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDown(() async => client.dispose());
  for (final language in ['ja', 'en']) {
    testWidgets('$language qualifications scroll header away on phone', (
      t,
    ) async {
      final before = SkoLanguageController.pack.value;
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve(language);
      addTearDown(() => SkoLanguageController.pack.value = before);
      await t.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final repository = _Qualifications();
      await t.pumpWidget(
        MaterialApp(home: QualificationCloudPage(repository: repository)),
      );
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Qualification 11'),
        300,
        scrollable: find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        ).first,
        maxScrolls: 100,
      );
      await t.pumpAndSettle();
      expect(find.byType(TextField).hitTestable(), findsNothing);
      expect(find.text('Qualification 11').hitTestable(), findsOneWidget);
      expect(repository.reads, 1);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('$language document employee selection uses one compact row', (
      t,
    ) async {
      final before = SkoLanguageController.pack.value;
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve(language);
      addTearDown(() => SkoLanguageController.pack.value = before);
      await t.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final repository = _Repository(client);
      await t.pumpWidget(
        MaterialApp(
          home: WorkerDocumentPage(
            view: WorkerDocumentView.workers,
            repositoryOverride: repository,
          ),
        ),
      );
      await t.pumpAndSettle();
      final picker = find.byKey(const ValueKey('document-worker-picker136'));
      expect(t.getSize(picker).height, lessThan(65));
      await t.tap(picker);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      expect(
        find.descendant(of: picker, matching: find.text('Employee B')),
        findsOneWidget,
      );
      expect(repository.reads, 1);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets(
      '$language header scrolls away and last document is reachable on phone',
      (t) async {
        final before = SkoLanguageController.pack.value;
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        addTearDown(() => SkoLanguageController.pack.value = before);
        await t.binding.setSurfaceSize(const Size(320, 568));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final repository = _Repository(client);
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.3)),
              child: child!,
            ),
            home: WorkerDocumentPage(
              view: WorkerDocumentView.settings,
              repositoryOverride: repository,
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.byType(CustomScrollView), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.scrollUntilVisible(find.text('Document 19'), 250);
        await t.pumpAndSettle();
        expect(find.text('Document 19').hitTestable(), findsOneWidget);
        expect(
          find.byType(SegmentedButton<String>).hitTestable(),
          findsNothing,
        );
        expect(repository.reads, 1);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}

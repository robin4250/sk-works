import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/features/home/home_attention_repository.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/notifications/attention_center_item.dart';
import 'package:sk_works/features/notifications/attention_center_repository.dart';
import 'package:sk_works/features/notifications/notifications_page.dart';
import 'package:sk_works/features/notifications/required_document_labels.dart';
import 'package:sk_works/features/people/own_document_registration_page.dart';
import 'package:sk_works/features/people/worker_document_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

const observed = <(String, String)>[
  ('健康診断書', 'Medical examination certificate'),
  ('賃金の口座振込同意書', 'Salary bank transfer consent'),
  ('マイナンバー or 住民票', 'My Number card or certificate of residence'),
  ('社員登録票', 'Employee registration form'),
  ('雇用保険被保険者証', 'Employment insurance certificate'),
  ('就業規則  同意書', 'Work rules agreement'),
  ('通勤届', 'Commuting details form'),
  ('扶養親族承認申請書', 'Dependent approval application'),
  ('運転免許証', "Driver's license"),
  ('身分証明用 写真', 'ID photo'),
  ('身元保証書', 'Personal guarantee form'),
  ('銀行口座情報', 'Bank account information'),
];

List<AttentionCenterItem> evidenceItems(List<(String, String)> names) =>
    mapRequiredDocumentAttention({
      'capability_version': 1,
      'evidence_contract_version': 1,
      'company_id': '10000000-0000-4000-8000-000000000001',
      'worker_id': '10000000-0000-4000-8000-000000000002',
      'actor_id': '10000000-0000-4000-8000-000000000003',
      'session_id': '10000000-0000-4000-8000-000000000004',
      'items': [
        for (var i = 0; i < names.length; i++)
          {
            'requirement_id':
                '20000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
            'name': names[i].$1,
            'scope': i.isEven ? 'internal' : 'upstream',
            'state': 'missing',
            'evidence_key': null,
            'status_label': names[i].$1 == '運転免許証' ? '添付待ち' : '未登録',
          },
      ],
      'required_count': names.length,
      'saved_count': 0,
      'missing_count': names.length,
      'unknown_count': 0,
      'exempt_count': 0,
      'missing_names': names.map((v) => v.$1).toList(),
      'unknown_names': <String>[],
    });

class AttentionSource implements AttentionCenterRepository {
  AttentionSource(this.items);
  final List<AttentionCenterItem> items;
  int reads = 0;
  @override
  Future<AttentionCenterData> load({
    Set<String>? availableActionKeys,
    String? companyId,
    String? Function()? currentCompany,
  }) async {
    reads++;
    return AttentionCenterData(
      snapshot: AttentionCenterSnapshot(items, now: DateTime(2026, 11, 22)),
      notificationsById: const {},
      notificationIdsByItemKey: const {},
      unavailableSources: const {},
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected write or repository operation');
}

class Documents implements OwnDocumentRegistrationGateway {
  int reads = 0, writes = 0;
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll() async {
    reads++;
    return {
      'workers': [
        {'id': 'worker', 'name': '保存'},
      ],
      'requirements': [
        {
          'id': 'health',
          'name': '健康診断書',
          'scope': 'both',
          'is_required': true,
          'expiry_required': true,
        },
        {'id': 'custom', 'name': '保存', 'scope': 'internal'},
      ],
      'statuses': [
        {
          'id': 'status',
          'requirement_id': 'health',
          'status': 'submitted',
          'attachment_paths': <String>[],
          'created_at': '2026-11-20T00:00:00Z',
        },
      ],
    };
  }

  @override
  Future<void> saveOwnDocument({
    required String requirementId,
    DateTime? expiresAt,
    required String notes,
    Uint8List? attachmentBytes,
    String? originalFilename,
    bool requireEmptyAttachment = false,
  }) async {
    writes++;
    throw StateError('No document write permitted in language test');
  }
}

Future<void> showLocalized(
  WidgetTester tester,
  Widget page, {
  bool settle = true,
}) async {
  await tester.pumpWidget(
    ValueListenableBuilder(
      valueListenable: SkoLanguageController.pack,
      builder: (_, pack, _) => MaterialApp(
        locale: Locale(pack.languageCode),
        supportedLocales: const [Locale('ja'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: page,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 25));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );

  test(
    'actual Galaxy12 names and statuses translate without changing evidence',
    () {
      final items = evidenceItems(observed);
      final keys = items.map((v) => v.deduplicationKey).toList();
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      for (var i = 0; i < observed.length; i++) {
        expect(attentionItemTitle(items[i]), observed[i].$2);
        expect(
          attentionItemBody(items[i]),
          i == 8 ? 'Attachment pending' : 'Not registered',
        );
        expect(items[i].title, observed[i].$1);
        expect(items[i].state, AttentionCenterState.pending);
        expect(items[i].evidenceRank, 10);
      }
      expect(items.map((v) => v.deduplicationKey), keys);
      for (final row in WorkerDocumentRepository.defaultRequirements) {
        final name = row['name'] as String;
        expect(requiredDocumentName(name), isNot(name), reason: name);
      }
    },
  );

  test(
    'scope atoms are translated while unknown custom names and other sources stay verbatim',
    () {
      final items = evidenceItems([observed[8], observed[8]]);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      expect(attentionItemTitle(items[0]), "Internal: Driver's license");
      expect(attentionItemTitle(items[1]), "Client: Driver's license");
      expect(requiredDocumentName('保存'), '保存');
      expect(
        requiredDocumentLabel(name: '保存', scope: 'both', qualifyScope: true),
        'Internal and client: 保存',
      );
      const other = AttentionCenterItem(
        id: 'note',
        source: 'notification',
        title: '運転免許証',
        body: '未登録',
        state: AttentionCenterState.pending,
      );
      expect(attentionItemPreview(other), '運転免許証：未登録');
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
      expect(attentionItemTitle(items[0]), '社内：運転免許証');
    },
  );

  testWidgets(
    'open notifications rerender required-document atoms without reload or state replacement',
    (tester) async {
      final source = AttentionSource(evidenceItems([observed[0], observed[8]]));
      final page = NotificationsPage(attentionRepository: source);
      await showLocalized(tester, page);
      final state = tester.state(find.byWidget(page));
      expect(find.text('健康診断書'), findsOneWidget);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pumpAndSettle();
      expect(find.text('Medical examination certificate'), findsOneWidget);
      expect(find.text("Driver's license"), findsOneWidget);
      expect(find.text('Attachment pending'), findsOneWidget);
      expect(find.text('未登録'), findsNothing);
      expect(tester.state(find.byWidget(page)), same(state));
      expect(source.reads, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cached home previews translate at render time and preserve unresolved count',
    (tester) async {
      final items = evidenceItems([observed[0], observed[8]]);
      final page = Scaffold(
        body: FriendlyHomeContent(
          identity: const HomeIdentity(
            role: 'worker',
            companyName: '保存',
            displayName: '保存',
          ),
          requiredDocumentAttention: RequiredDocumentAttention(
            missingCount: 2,
            missingNames: items.map((v) => v.title).toList(),
            needsLicense: false,
            needsQualification: false,
            notificationPreviewItems: items,
          ),
          moduleEnabled: (_) => false,
          showAttendanceReport: false,
          showTodayAttendance: false,
          onOpen: (_) async {},
          onRefresh: () async {},
        ),
      );
      await showLocalized(tester, page, settle: false);
      expect(find.textContaining('健康診断書：未登録'), findsOneWidget);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pump();
      expect(
        find.textContaining('Medical examination certificate: Not registered'),
        findsOneWidget,
      );
      expect(
        find.textContaining("Driver's license: Attachment pending"),
        findsOneWidget,
      );
      expect(find.textContaining('健康診断書'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'own document list and open registration dialog switch locale without saving',
    (tester) async {
      final gateway = Documents();
      final page = OwnDocumentRegistrationPage(gateway: gateway);
      await showLocalized(tester, page);
      final state = tester.state(find.byWidget(page));
      expect(find.text('健康診断書'), findsOneWidget);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pumpAndSettle();
      expect(find.text('Medical examination certificate'), findsOneWidget);
      expect(find.text('Attachment pending'), findsOneWidget);
      expect(
        find.textContaining(SkoLanguageController.tr('自社・取引会社で共用（登録は1回）')),
        findsOneWidget,
      );
      expect(
        find.textContaining('${SkoLanguageController.tr('登録日')}:'),
        findsOneWidget,
      );
      expect(find.text('保存'), findsWidgets);
      expect(tester.state(find.byWidget(page)), same(state));
      expect(gateway.reads, 1);
      await tester.tap(
        find.widgetWithText(FilledButton, SkoLanguageController.tr('書類を登録')),
      );
      await tester.pumpAndSettle();
      const note = 'Company note {name} 会社独自';
      await tester.enterText(find.byType(TextField).last, note);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
      await tester.pumpAndSettle();
      expect(find.text('選択済み'), findsOneWidget);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pumpAndSettle();
      expect(find.text('選択済み'), findsNothing);
      expect(find.text('書類種類'), findsNothing);
      expect(find.text(note), findsOneWidget);
      expect(gateway.writes, 0);
      expect(tester.takeException(), isNull);
    },
  );
}

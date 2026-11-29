import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/people/own_document_registration_page.dart';
import 'package:sk_works/features/people/own_form105.dart';
import 'package:sk_works/features/shared/resource_registration_card.dart';

class Gateway implements OwnDocumentRegistrationGateway, OwnFormGateway105 {
  final auth = StreamController<Object?>.broadcast();
  bool tabletReadFails = false;
  bool outsideAge = false, unknownAge = false, invalidBound = false;
  int photoSaves = 0;
  bool previousUpload = false;
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll() async => {
    'workers': [
      {'id': 'worker', 'company_id': 'company', 'name': '検証本人'},
    ],
    'requirements': [
      {
        'id': 'form',
        'company_id': 'company',
        'name': '検証雇用契約',
        'is_active': true,
        'is_required': true,
        'scope': 'internal',
      },
      {
        'id': 'photo',
        'company_id': 'company',
        'name': '検証添付書類',
        'is_active': true,
        'is_required': true,
        'scope': 'internal',
      },
    ],
    'statuses': [
      if (previousUpload)
        {
          'id': 'old',
          'company_id': 'company',
          'worker_id': 'worker',
          'requirement_id': 'form',
          'attachment_path': 'existing.pdf',
          'status': 'approved',
        },
    ],
  };
  @override
  Future<void> saveOwnDocument({
    required String requirementId,
    DateTime? expiresAt,
    required String notes,
    Uint8List? attachmentBytes,
    String? originalFilename,
    bool requireEmptyAttachment = false,
  }) async {
    photoSaves++;
  }

  @override
  Future<Map<String, dynamic>> formRequest105(
    String action, [
    Map<String, dynamic> value = const {},
  ]) async {
    if (action == 'tablet_own_workspace' && tabletReadFails) {
      throw StateError('test-only inaccessible tablet evidence');
    }
    return {
      'contract_version': 1,
      'company_id': 'company',
      'worker_id': 'worker',
      if (action == 'form_workspace') ...{
        'tablet_contract_version': 1,
        'bound_requirement_ids': invalidBound ? [42] : ['form'],
        'company_selection_confirmed': true,
        'tasks': [
          if (!outsideAge)
            {
              'requirement_id': 'form',
              'version_id': 'version',
              'name': '検証雇用契約',
              'stage': unknownAge
                  ? 'needs_age_confirmation'
                  : 'provisionally_signed',
              'available': !unknownAge,
            },
        ],
      } else
        'tasks': [
          {
            'requirement_id': 'form',
            'version_id': 'version',
            'handoff_id': 'handoff',
            'receipt_id': 'receipt',
            'stage': 'employee_signed_waiting_other_signers',
          },
        ],
    };
  }

  @override
  Future<Uint8List> formSource105(String assetId, String companyId) async =>
      throw UnimplementedError();
  @override
  Future<bool Function()> captureFormScope105() async =>
      () => true;
  @override
  Stream<Object?> get formAuthChanges105 => auth.stream;
  @override
  String formOperation105() => 'operation';
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Future<void> open(
    WidgetTester t,
    Gateway g, {
    Future<void> Function()? onOpenProfile,
  }) async {
    await t.binding.setSurfaceSize(const Size(1024, 1366));
    addTearDown(() => t.binding.setSurfaceSize(null));
    addTearDown(g.auth.close);
    await t.pumpWidget(
      MaterialApp(
        home: OwnDocumentRegistrationPage(
          gateway: g,
          companyId: 'company',
          onOpenProfile: onOpenProfile,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets(
    'normal registration uses own form stage, excludes bound form from photo entry, preserves legacy photo list',
    (t) async {
      final g = Gateway();
      await open(t, g);
      expect(find.byKey(const ValueKey('own-form105:form')), findsOneWidget);
      expect(find.text('本人の本サイン済み・保証人等の手続き待ち'), findsOneWidget);
      final photoCards = t.widgetList<ResourceRegistrationCard>(
        find.byType(ResourceRegistrationCard),
      );
      expect(photoCards.map((c) => c.title), contains('検証添付書類'));
      expect(photoCards.map((c) => c.title), isNot(contains('検証雇用契約')));
      expect(g.photoSaves, 0);
    },
  );
  testWidgets(
    'active tablet evidence error blocks false status and photo bypass',
    (t) async {
      final g = Gateway()..tabletReadFails = true;
      await open(t, g);
      expect(
        find.text('会社が指定した入力・署名書類の状況を取得できません。再読み込みして確認してください。'),
        findsOneWidget,
      );
      expect(find.text('本登録済み'), findsNothing);
      final footer = find.text('書類を登録');
      await t.ensureVisible(footer);
      final button = find.ancestor(
        of: footer,
        matching: find.byType(FilledButton),
      );
      expect(t.widget<FilledButton>(button).onPressed, isNull);
      expect(g.photoSaves, 0);
    },
  );
  testWidgets(
    'known outside-age bound form never falls back to legacy photos',
    (t) async {
      final g = Gateway()..outsideAge = true;
      await open(t, g);
      expect(find.byKey(const ValueKey('own-form105:form')), findsNothing);
      final photoCards = t.widgetList<ResourceRegistrationCard>(
        find.byType(ResourceRegistrationCard),
      );
      expect(photoCards.map((c) => c.title), isNot(contains('検証雇用契約')));
      expect(photoCards.map((c) => c.title), contains('検証添付書類'));
      expect(g.photoSaves, 0);
    },
  );
  testWidgets(
    'unknown DOB stays pending and opens only normal profile callback',
    (t) async {
      final g = Gateway()..unknownAge = true;
      var profiles = 0;
      await open(
        t,
        g,
        onOpenProfile: () async {
          profiles++;
        },
      );
      expect(find.text('プロフィールの生年月日を確認してください（登録日時点の18〜19歳対象）'), findsOneWidget);
      expect(find.text('本人の本サイン済み・保証人等の手続き待ち'), findsNothing);
      await t.tap(find.byKey(const ValueKey('own-form105:form')));
      await t.pumpAndSettle();
      expect(profiles, 1);
      expect(g.photoSaves, 0);
    },
  );
  testWidgets(
    'invalid bound-id evidence blocks legacy upload rather than guessing',
    (t) async {
      final g = Gateway()..invalidBound = true;
      await open(t, g);
      expect(
        find.text('会社が指定した入力・署名書類の状況を取得できません。再読み込みして確認してください。'),
        findsOneWidget,
      );
      final footer = find.text('書類を登録');
      await t.ensureVisible(footer);
      expect(
        t
            .widget<FilledButton>(
              find.ancestor(of: footer, matching: find.byType(FilledButton)),
            )
            .onPressed,
        isNull,
      );
    },
  );
  testWidgets(
    'previous uploads remain read-only beneath the main signing flow',
    (t) async {
      final g = Gateway()..previousUpload = true;
      await open(t, g);
      expect(find.byKey(const ValueKey('own-form105:form')), findsOneWidget);
      await t.ensureVisible(find.byKey(const ValueKey('retained-uploads105')));
      await t.tap(find.byKey(const ValueKey('retained-uploads105')));
      await t.pumpAndSettle();
      final card = t.widget<ResourceRegistrationCard>(
        find.byKey(const ValueKey('retained-upload105:form')),
      );
      expect(card.attachments.single.path, 'existing.pdf');
      expect(card.onAction, isNull);
      expect(card.onOpenDetail, isNull);
      expect(g.photoSaves, 0);
    },
  );
}

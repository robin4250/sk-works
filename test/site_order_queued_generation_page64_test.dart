import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/sites/site_order_workflow_page.dart';
import 'package:sk_works/features/sites/site_order_workflow_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'site_order_queued_generation64_test.dart' show queuedPreviewFixture64;

class _GenerationApi extends SiteOrderWorkflowApi {
  String mode = 'generation';
  bool stored = false, pending = false;
  bool oldUnknown = false;
  int previews = 0,
      renders = 0,
      generations = 0,
      oldRecoveries = 0,
      oldPreviews = 0,
      reconciles = 0;
  @override
  bool get invalidated => false;
  @override
  void requireCurrent() {}
  @override
  Future<void> verify() async {}
  @override
  Future<Map<String, dynamic>> detail(String id) async => {
    'package_id': id, 'is_recipient': true, 'is_sender': false,
    'can_write': true, 'approved': true, 'reply_recipient_stored': stored,
    // Missing historical original flag deliberately does not mean absent.
    'body': {'work_name': '保存された現場'},
  };
  @override
  Future<bool> hasPendingQueuedGeneration64(String id) async => pending;
  @override
  Future<bool> hasPendingApproval(String id) async => oldUnknown;
  @override
  Future<String?> reconcileApproval(String id) async {
    if (oldUnknown) throw const SiteOrderResultUnknown();
    return null;
  }

  @override
  Future<String?> reconcileQueuedGeneration64(String id) async {
    reconciles++;
    if (mode == 'mixed') {
      pending = false;
      stored = true;
      return 'accepted';
    }
    return null; // Unknown state never authorizes retry.
  }

  @override
  Future<Map<String, dynamic>> previewQueuedGeneration64(String id) async {
    previews++;
    if (mode == 'saved') throw const SiteOrderSavedReplyAvailable64();
    if (mode == 'network') throw StateError('unavailable');
    return queuedPreviewFixture64();
  }

  @override
  Future<Uint8List> renderReview(Map<String, dynamic> p) async {
    renders++;
    return Uint8List.fromList([1]);
  }

  @override
  Future<Map<String, dynamic>> generateQueuedReply64(
    Map<String, dynamic> p,
    String r,
  ) async {
    generations++;
    if (mode == 'unknown') {
      pending = true;
      throw const SiteOrderResultUnknown();
    }
    stored = true;
    return {
      'result': {'status': 'recipient_stored'},
    };
  }

  @override
  Future<Map<String, dynamic>> previewReplyRecovery(String id) async {
    oldPreviews++;
    return {'package_id': id, 'preview_id': id};
  }

  @override
  Future<Uint8List> renderReplyRecovery(Map<String, dynamic> p) async =>
      Uint8List.fromList([2]);
  @override
  Future<Map<String, dynamic>> recoverReply(
    Map<String, dynamic> p,
    String r,
  ) async {
    oldRecoveries++;
    stored = true;
    return {
      'result': {'status': 'recipient_stored'},
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _open(
  WidgetTester t,
  _GenerationApi api, {
  double scale = 1,
  bool enterReview = true,
}) async {
  await t.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: SiteOrderPackagePage(
        api: api,
        packageId: queuedPreviewFixture64()['package_id'] as String,
        previewBuilder: (_) =>
            const Center(child: Text('Reviewed acceptance PDF')),
      ),
    ),
  );
  await t.pumpAndSettle();
  if (!enterReview) return;
  await t.ensureVisible(
    find.text(SkoLanguageController.tr('内容と自社印を確認して返信を再開')),
  );
  await t.tap(find.text(SkoLanguageController.tr('内容と自社印を確認して返信を再開')));
  await t.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(
    () async => SkoLanguageController.setLanguage('ja', saveCloud: false),
  );
  testWidgets(
    'queued generation requires PDF and explicit checkbox; close writes nothing',
    (t) async {
      final api = _GenerationApi();
      await _open(t, api);
      expect(api.previews, 1);
      expect(api.renders, 1);
      expect(find.text('ログインし直したため、内容と自社印を確認してください。'), findsOneWidget);
      final button = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, '確認して請書を作成・返信'),
      );
      expect(button.onPressed, isNull);
      await t.tap(find.byIcon(Icons.close));
      await t.pumpAndSettle();
      expect(api.generations, 0);
      expect(api.oldRecoveries, 0);
    },
  );
  testWidgets(
    'unknown old approval does not block generation status or clear other journal',
    (t) async {
      final api = _GenerationApi()
        ..mode = 'mixed'
        ..oldUnknown = true
        ..pending = true;
      await _open(t, api, enterReview: false);
      await t.tap(find.text('保存状態を確認'));
      await t.pumpAndSettle();
      expect(api.reconciles, 1);
      expect(api.pending, false);
      expect(api.oldUnknown, true);
      expect(api.generations, 0);
      expect(api.previews, 0);
      expect(find.text('保存状態はまだ確定できません。再送せず、もう一度確認してください。'), findsOneWidget);
      expect(find.text('保存状態を確認'), findsOneWidget);
    },
  );
  testWidgets(
    'new authorization only after explicit confirmation; no old approval/recovery',
    (t) async {
      final api = _GenerationApi();
      await _open(t, api);
      await t.tap(find.byType(CheckboxListTile));
      await t.pump();
      await t.tap(find.text('確認して請書を作成・返信'));
      await t.pumpAndSettle();
      expect(api.generations, 1);
      expect(api.oldRecoveries, 0);
      expect(api.stored, true);
    },
  );
  testWidgets(
    'only explicit saved-original result offers old saved PDF recovery',
    (t) async {
      final api = _GenerationApi()..mode = 'saved';
      await _open(t, api);
      expect(api.oldPreviews, 1);
      expect(api.renders, 0);
      expect(find.text('保存済みの請書・印影を再確認'), findsOneWidget);
      expect(api.generations, 0);
      expect(api.oldRecoveries, 0);
    },
  );
  testWidgets(
    'network error never falls back to saved original or creates authorization',
    (t) async {
      final api = _GenerationApi()..mode = 'network';
      await _open(t, api);
      expect(api.oldPreviews, 0);
      expect(api.generations, 0);
      expect(find.byType(CheckboxListTile), findsNothing);
    },
  );
  testWidgets(
    'unknown result stays quarantined; status check does not resend',
    (t) async {
      final api = _GenerationApi()..mode = 'unknown';
      await _open(t, api);
      await t.tap(find.byType(CheckboxListTile));
      await t.pump();
      await t.tap(find.text('確認して請書を作成・返信'));
      await t.pumpAndSettle();
      await t.tap(find.text('保存状態を確認'));
      await t.pumpAndSettle();
      expect(api.generations, 1);
      expect(api.previews, 1);
      expect(api.reconciles, 1);
      expect(api.pending, true);
      expect(api.oldPreviews, 0);
    },
  );
  for (final lang in ['ja', 'en']) {
    testWidgets('queued review fits 375px 1.3 text in $lang', (t) async {
      t.view.physicalSize = const Size(375, 812);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await SkoLanguageController.setLanguage(lang, saveCloud: false);
      final api = _GenerationApi();
      await _open(t, api, scale: 1.3);
      expect(t.takeException(), isNull);
      expect(find.byType(CheckboxListTile), findsOneWidget);
      expect(
        MediaQuery.textScalerOf(
          t.element(find.byType(CheckboxListTile)),
        ).scale(10),
        13,
      );
      expect(t.getRect(find.byType(CheckboxListTile)).bottom, lessThan(812));
      expect(
        find.text(
          lang == 'en'
              ? 'Review the contents and your company seal after signing in again.'
              : 'ログインし直したため、内容と自社印を確認してください。',
        ),
        findsOneWidget,
      );
      expect(
        find.text(lang == 'en' ? 'Confirm, create and reply' : '確認して請書を作成・返信'),
        findsOneWidget,
      );
      expect(api.generations, 0);
    });
  }
}

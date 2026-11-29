import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/sites/site_order_saved_context64.dart';
import 'package:sk_works/features/sites/site_order_saved_orders_page64.dart';
import 'package:sk_works/features/sites/site_order_outgoing_entry_page.dart';
import 'package:sk_works/features/sites/site_order_outgoing_journal.dart';
import 'package:sk_works/features/sites/site_order_workflow_repository.dart';
import 'support/site_order_saved_fixture64.dart';

// Widget/controller fixtures only. Real Auth/SQL qualification is separate.
class _Api extends SiteOrderWorkflowApi {
  bool retired = false,
      deleteUnknown = false,
      reviseUnknown = false,
      shared = false;
  int deletes = 0, revisions = 0, cancels = 0, checks = 0, pdfs = 0;
  Map<String, dynamic>? pending;
  Map<String, dynamic> pendingFor(
    SiteOrderSavedContext64 c,
    String request,
    String kind, {
    SiteOrderReviewedInput? input,
  }) => {
    'order_id': c.orderId,
    'request_id': request,
    'kind': kind,
    'expected_revision': c.revision,
    'session_id': savedId64(63),
    'prepare': input?.pending.toJson(),
    'connection_fingerprint': input?.connectionFingerprint,
    'old_reference': {
      'site_id': c.siteId,
      'document_id': c.documentId,
      'operation_id': c.operationId,
      'shared': c.shared,
    },
  };
  @override
  bool get invalidated => retired;
  @override
  void requireCurrent() {
    if (retired) throw StateError('retired');
  }

  @override
  Future<void> verify() async => requireCurrent();
  @override
  Future<bool> canManageSavedOrders64() async => !retired;
  @override
  Future<SiteOrderSavedContext64> savedOrderContext64(String id) async {
    requireCurrent();
    return SiteOrderSavedContext64.decode(
      savedContextFixture64(shared: shared),
      companyId: savedId64(1),
      orderId: id,
    );
  }

  @override
  Future<List<Map<String, dynamic>>> savedOrders64(
    String site, {
    String? before,
    String? beforeId,
  }) async => [
    {
      'order_id': savedId64(4),
      'site_id': site,
      'trade_company_id': savedId64(7),
      'work_name': '合成注文現場',
      'expected_revision': 1,
      'sharing_state': 'not_observed',
      'created_at': '2026-11-23T00:00:00Z',
    },
  ];
  @override
  Future<Map<String, dynamic>?> pendingSavedOrderChange64(String id) async =>
      pending;
  @override
  Future<void> deleteSavedOrder64(
    SiteOrderSavedContext64 c,
    String request,
  ) async {
    requireCurrent();
    deletes++;
    if (deleteUnknown) {
      pending = pendingFor(c, request, 'delete');
      throw const SiteOrderResultUnknown();
    }
  }

  @override
  Future<void> reviseSavedOrder64(
    SiteOrderSavedContext64 c,
    SiteOrderReviewedInput input,
    String request,
  ) async {
    revisions++;
    if (reviseUnknown) {
      pending = pendingFor(c, request, 'revise', input: input);
      throw const SiteOrderResultUnknown();
    }
  }

  @override
  Future<Map<String, dynamic>?> reconcileSavedOrder64(String id) async {
    checks++;
    throw const SiteOrderResultUnknown();
  }

  @override
  Future<Map<String, dynamic>?> cancelSavedOrderChange64(String id) async {
    cancels++;
    pending = null;
    return {'operation_state': 'change_cancelled'};
  }

  @override
  Future<Uint8List> savedOrderPdf64(String id) async {
    pdfs++;
    return Uint8List.fromList('%PDF-synthetic original64'.codeUnits);
  }

  void retire() {
    retired = true;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> _pump(
  WidgetTester tester,
  _Api api, {
  bool list = false,
  double textScale = 1,
  Widget Function(SiteOrderSavedContext64)? inputBuilder,
}) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: list
          ? SiteOrderSavedOrdersPage64(api: api, siteId: savedId64(6))
          : SiteOrderSavedOrderPage64(
              api: api,
              orderId: savedId64(4),
              previewBuilder: (_) => const Text('原本PDF'),
              inputBuilder: inputBuilder,
            ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('list opens saved original management without sending anything', (
    tester,
  ) async {
    final api = _Api();
    await _pump(tester, api, list: true);
    await tester.tap(find.text('合成注文現場'));
    await tester.pumpAndSettle();
    expect(find.text('注文書の編集と削除'), findsOneWidget);
    expect(api.deletes, 0);
    expect(api.revisions, 0);
  });
  testWidgets('opening editor only keeps RAM input until explicit save', (
    tester,
  ) async {
    final api = _Api()..reviseUnknown = true;
    await _pump(
      tester,
      api,
      inputBuilder: (saved) => Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            onPressed: () {
              final p = SiteOrderPendingPrepare(
                siteId: saved.siteId,
                tradeId: saved.tradeId,
                documentId: savedId64(60),
                localId: savedId64(61),
                requestId: savedId64(62),
                sessionId: savedId64(63),
              );
              final b = saved.body..['transaction_id'] = p.documentId;
              Navigator.pop(c, SiteOrderReviewedInput(p, b, 'a' * 64));
            },
            child: const Text('入力確定'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('編集'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('入力確定'));
    await tester.pumpAndSettle();
    expect(api.revisions, 0);
    expect(find.text('変更内容を保存して確認へ'), findsOneWidget);
    await tester.tap(find.text('変更内容を保存して確認へ'));
    await tester.pumpAndSettle();
    expect(api.revisions, 1);
    expect(find.text('保存状態を確認'), findsOneWidget);
  });
  testWidgets('delete requires confirmation and cancel sends no mutation', (
    tester,
  ) async {
    final api = _Api();
    await _pump(tester, api);
    await tester.tap(find.text('削除'));
    await tester.pumpAndSettle();
    expect(api.deletes, 0);
    await tester.tap(find.text('戻る'));
    await tester.pumpAndSettle();
    expect(api.deletes, 0);
  });
  testWidgets(
    'shared delete explains own-list hiding and preserves received original',
    (tester) async {
      final api = _Api()..shared = true;
      await _pump(tester, api);
      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();
      expect(find.text('自社の一覧から非表示にします。相手が受領した原本と履歴は残ります。'), findsOneWidget);
      expect(api.deletes, 0);
    },
  );
  testWidgets(
    'unknown deletion quarantines and checks without repeating delete',
    (tester) async {
      final api = _Api()..deleteUnknown = true;
      await _pump(tester, api);
      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '削除'));
      await tester.pumpAndSettle();
      expect(api.deletes, 1);
      await tester.tap(find.text('保存状態を確認'));
      await tester.pumpAndSettle();
      expect(api.checks, 1);
      expect(api.deletes, 1);
      expect(api.pending, isNotNull);
      await tester.tap(find.text('前の変更を停止してやり直す'));
      await tester.pumpAndSettle();
      expect(api.cancels, 0);
      await tester.tap(find.text('停止して確認'));
      await tester.pumpAndSettle();
      expect(api.cancels, 1);
      expect(api.deletes, 1);
      expect(api.pending, isNull);
    },
  );
  testWidgets('scope retirement removes financial body and mutation controls', (
    tester,
  ) async {
    final api = _Api();
    await _pump(tester, api);
    expect(find.text('合成注文現場'), findsOneWidget);
    api.retire();
    await tester.pumpAndSettle();
    expect(find.text('合成注文現場'), findsNothing);
    expect(find.text('削除'), findsNothing);
  });
  testWidgets(
    'legacy pending warning closes to freshly loaded list without clearing or resending',
    (tester) async {
      final api = _Api();
      final c = await api.savedOrderContext64(savedId64(4));
      api.pending = api.pendingFor(c, savedId64(90), 'delete')
        ..remove('old_reference');
      await _pump(tester, api, list: true);
      await tester.tap(find.text('合成注文現場'));
      await tester.pumpAndSettle();
      expect(
        find.text('変更前の注文書を特定できません。再送せず、保存結果を確認して画面を開き直してください。'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('閉じて保存一覧へ戻る'));
      await tester.tap(find.text('閉じて保存一覧へ戻る'));
      await tester.pumpAndSettle();
      expect(find.text('保存した注文書'), findsOneWidget);
      expect(api.pending, isNotNull);
      expect(api.deletes, 0);
      expect(api.revisions, 0);
      expect(api.cancels, 0);
    },
  );
  testWidgets('narrow enlarged-text management stays inside the viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _Api();
    await _pump(tester, api, textScale: 1.3);
    expect(tester.takeException(), isNull);
  });
}

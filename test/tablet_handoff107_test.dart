import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:sk_works/features/people/own_form105.dart';
import 'package:sk_works/features/people/tablet_handoff107_page.dart';

class Gateway implements OwnFormGateway105 {
  final calls = <Map<String, dynamic>>[];
  bool failFirst = false;
  final changes = StreamController<Object?>.broadcast();
  @override
  Future<bool Function()> captureFormScope105() async =>
      () => true;
  @override
  Stream<Object?> get formAuthChanges105 => changes.stream;
  @override
  String formOperation105() => 'operation';
  @override
  Future<Uint8List> formSource105(String assetId, String companyId) async =>
      throw UnimplementedError();
  @override
  Future<Map<String, dynamic>> formRequest105(
    String action, [
    Map<String, dynamic> value = const {},
  ]) async {
    calls.add({'action': action, ...value});
    if (failFirst && calls.length == 1) {
      throw StateError('test-only lost response');
    }
    return {
      'contract_version': 1,
      'company_id': 'company',
      'worker_id': 'worker',
      'handoff_id': 'handoff',
      'expires_at': '2026-11-29T12:00:00Z',
      'stage': action == 'tablet_own_status'
          ? 'employee_signed_waiting_other_signers'
          : 'awaiting_company_ipad',
    };
  }
}

void main() {
  test(
    'handoff codes contain only 32bytes random base64url and no URL data',
    () {
      final codes = List.generate(25, (_) => tabletHandoffCode107());
      expect(codes.toSet().length, 25);
      expect(
        codes.every((c) => RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(c)),
        isTrue,
      );
    },
  );
  Future<void> open(WidgetTester t, Gateway gateway) async {
    await t.binding.setSurfaceSize(const Size(1024, 1366));
    addTearDown(() => t.binding.setSurfaceSize(null));
    addTearDown(gateway.changes.close);
    await t.pumpWidget(
      MaterialApp(
        home: TabletHandoff107Page(
          gateway: gateway,
          companyId: 'company',
          workerId: 'worker',
          tasks: const [
            {
              'name': '動作確認専用書類',
              'version_id': 'version',
              'stage': 'provisionally_signed',
            },
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets(
    'explicit authorization creates a code-only QR, unrelated signer wait is not final',
    (t) async {
      final gateway = Gateway();
      await open(t, gateway);
      final create = find.text('引き継ぎコードを作成');
      expect(
        t
            .widget<FilledButton>(
              find.ancestor(of: create, matching: find.byType(FilledButton)),
            )
            .onPressed,
        isNull,
      );
      await t.tap(find.byType(CheckboxListTile));
      await t.pump();
      await t.tap(create);
      await t.pumpAndSettle();
      expect(gateway.calls.single['version_ids'], ['version']);
      expect(find.byType(QrImageView), findsOneWidget);
      final visibleCode = t.widget<SelectableText>(find.byType(SelectableText));
      expect(visibleCode.data, gateway.calls.single['code']);
      expect(visibleCode.data, hasLength(43));
      final status = find.text('本登録の状況を確認');
      await t.ensureVisible(status);
      await t.tap(status);
      await t.pumpAndSettle();
      expect(find.text('本人の本サイン済み・保証人等の手続き待ち'), findsOneWidget);
      expect(find.text('本登録済み'), findsNothing);
      expect(find.byType(QrImageView), findsNothing);
    },
  );
  testWidgets(
    'uncertain handoff creation retries the exact code and version selection',
    (t) async {
      final gateway = Gateway()..failFirst = true;
      await open(t, gateway);
      await t.tap(find.byType(CheckboxListTile));
      await t.pump();
      await t.tap(find.text('引き継ぎコードを作成'));
      await t.pumpAndSettle();
      expect(find.byType(QrImageView), findsNothing);
      await t.tap(find.text('引き継ぎの作成結果を確認'));
      await t.pumpAndSettle();
      expect(gateway.calls.length, 2);
      expect(gateway.calls.first, gateway.calls.last);
      expect(find.byType(QrImageView), findsOneWidget);
    },
  );
}

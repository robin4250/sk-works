import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_page87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';

class Repo extends DocumentWarehouseRepository87 {
  @override
  WarehouseSnapshot87? get snapshot => null;
  @override
  Future<WarehouseEntry87> saveTemplateLayout(
    WarehouseEntry87 p,
    List<DocumentElement87> e,
  ) async => throw StateError('not called');
  @override
  Future<void> importCompanyStamp() async => throw StateError('not called');
  @override
  Future<void> grantManager(WarehouseManager87 m, Set<String> caps) async =>
      throw StateError('not called');
  @override
  Future<void> grantDraft(
    WarehouseEntry87 d,
    String u, {
    required bool canRead,
    required bool canEdit,
  }) async => throw StateError('not called');
  final activeWatches = <String, int>{};
  @override
  VoidCallback retainDocument({
    required String kind,
    required String id,
    required int version,
  }) {
    requireCurrent();
    final key = '$kind/$id/$version';
    activeWatches[key] = (activeWatches[key] ?? 0) + 1;
    var released = false;
    return () {
      if (released) return;
      released = true;
      final n = (activeWatches[key] ?? 1) - 1;
      if (n <= 0) {
        activeWatches.remove(key);
      } else {
        activeWatches[key] = n;
      }
    };
  }

  bool revoked = false;
  @override
  bool get hasMore => false;
  @override
  Future<WarehouseSnapshot87> loadMore() => load();
  int reads = 0;
  int writes = 0;
  @override
  void requireCurrent() {
    if (revoked) throw StateError('expired');
  }

  @override
  Future<WarehouseSnapshot87> load() async {
    reads++;
    requireCurrent();
    return const WarehouseSnapshot87(
      templates: [],
      drafts: [],
      workers: [],
      permissions: {'template_create'},
    );
  }

  @override
  Future<WarehouseEntry87> readDraft(String id, int version) async =>
      throw StateError('not called');
  @override
  Future<WarehouseEntry87> templateVersion(String id, int version) async =>
      throw StateError('not called');
  @override
  Future<Uint8List> asset(String id) async => throw StateError('no assets');
  @override
  Future<Map<String, String>> autofill(String? workerId) async => {};
  @override
  Future<WarehouseEntry87> saveTemplate({
    WarehouseEntry87? prior,
    required String name,
    Uint8List? pdf,
  }) async {
    writes++;
    throw StateError('not called');
  }

  @override
  Future<void> rename(WarehouseEntry87 e, String n) async {
    writes++;
  }

  @override
  Future<void> trash(WarehouseEntry87 e, bool t) async {
    writes++;
  }

  @override
  Future<WarehouseEntry87> saveDraft({
    WarehouseEntry87? prior,
    required WarehouseEntry87 template,
    required String? workerId,
    required String name,
    required List<DocumentElement87> elements,
    required Uint8List? flattened,
    required Uint8List? thumbnail,
  }) async {
    writes++;
    throw StateError('not called');
  }

  @override
  Future<void> share(WarehouseEntry87 d, bool e) async {
    writes++;
  }

  @override
  Future<String> uploadStamp(Uint8List bytes) async =>
      throw StateError('not called');
  void revoke() {
    revoked = true;
    activeWatches.clear();
    notifyListeners();
  }
}

void main() {
  testWidgets(
    'new warehouse is empty and separate from old orders; phone/back',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final r = Repo();
      await t.pumpWidget(
        MaterialApp(home: DocumentWarehousePage87(repository: r)),
      );
      await t.pumpAndSettle();
      expect(find.text('登録された書類はありません'), findsOneWidget);
      expect(find.text('PDFを追加'), findsOneWidget);
      expect(r.writes, 0);
      await t.tap(find.text('従業員別書類'));
      await t.pumpAndSettle();
      expect(find.text('PDFを追加'), findsNothing);
      r.revoke();
      await t.pump();
      expect(find.text('会社・権限が変更されました。開き直してください。'), findsOneWidget);
      expect(find.text('PDFを追加'), findsNothing);
      expect(r.writes, 0);
    },
  );
}

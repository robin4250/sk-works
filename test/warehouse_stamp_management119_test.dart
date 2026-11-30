import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/document_warehouse/warehouse_stamp_library117.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'warehouse_stamp117_test.dart' show StampRepo;

class ManagedRepo extends StampRepo {
  String name = '印鑑';
  bool hidden = false;
  int revision = 0;
  ManagedRepo() {
    register = true;
  }
  @override
  WarehouseSnapshot87 get snapshot => WarehouseSnapshot87(
    templates: const [],
    drafts: const [],
    workers: const [],
    permissions: const {'stamp_use', 'stamp_register'},
    stamps: hidden ? const {} : {'stamp-1': name},
  );
  @override
  Future<List<WarehouseStampRecord119>> stampCatalog119() async {
    requireCurrent();
    return [WarehouseStampRecord119('stamp-1', name, revision, hidden)];
  }

  @override
  Future<void> updateStamp119(String id, {String? name, bool? hidden}) async {
    requireCurrent();
    expect(id, 'stamp-1');
    if (name != null) this.name = name;
    if (hidden != null) this.hidden = hidden;
    revision++;
    writes++;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  testWidgets(
    'rename, soft delete and restore preserve asset without reading original',
    (t) async {
      final repo = ManagedRepo();
      await t.pumpWidget(
        MaterialApp(home: WarehouseStampLibrary117(repository: repo)),
      );
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('印鑑の管理'));
      await t.pumpAndSettle();
      await t.tap(find.text('名前変更'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), 'すみだ建設株式会社・丸印');
      await t.tap(find.text('保存'));
      await t.pumpAndSettle();
      expect(find.text('すみだ建設株式会社・丸印'), findsOneWidget);
      await t.tap(find.byTooltip('印鑑の管理'));
      await t.pumpAndSettle();
      await t.tap(find.text('削除'));
      await t.pumpAndSettle();
      await t.tap(find.text('削除する'));
      await t.pumpAndSettle();
      expect(find.text('すみだ建設株式会社・丸印'), findsNothing);
      expect(repo.hidden, true);
      await t.tap(find.byTooltip('削除済みの印鑑'));
      await t.pumpAndSettle();
      await t.tap(find.text('すみだ建設株式会社・丸印'));
      await t.pumpAndSettle();
      expect(repo.hidden, false);
      expect(repo.writes, 3);
      expect(repo.reads, 0);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      repo.dispose();
    },
  );
}

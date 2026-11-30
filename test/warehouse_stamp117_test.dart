import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/warehouse_stamp_library117.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'document_warehouse_page87_test.dart' show Repo;

class StampRepo extends Repo {
  bool register = false;
  Completer<Uint8List>? pending;
  @override
  WarehouseSnapshot87 get snapshot => WarehouseSnapshot87(
    templates: const [],
    drafts: const [],
    workers: const [],
    permissions: {'stamp_use', if (register) 'stamp_register'},
    stamps: const {'stamp-1': '保存済み印鑑'},
  );
  @override
  Future<WarehouseSnapshot87> load() async {
    requireCurrent();
    return snapshot;
  }

  @override
  Future<Uint8List> asset(String id) async {
    requireCurrent();
    reads++;
    return pending?.future ??
        Future.value(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
          ),
        );
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUp(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );
  testWidgets(
    'warehouse selection loads no stamp originals until tapped and never writes',
    (t) async {
      final repo = StampRepo();
      WarehouseStampSelection117? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              child: const Text('open'),
              onPressed: () async {
                result = await Navigator.of(context)
                    .push<WarehouseStampSelection117>(
                      MaterialPageRoute(
                        builder: (_) => WarehouseStampLibrary117(
                          repository: repo,
                          choose: true,
                        ),
                      ),
                    );
              },
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(repo.reads, 0);
      expect(find.text('JPEG・PNGファイル'), findsNothing);
      await t.tap(find.text('保存済み印鑑'));
      await t.pumpAndSettle();
      expect(result?.id, 'stamp-1');
      expect(repo.reads, 1);
      expect(repo.writes, 0);
      await t.pumpWidget(const SizedBox());
      repo.dispose();
    },
  );
  testWidgets(
    'revoked warehouse removes names and rejects delayed image receipt',
    (t) async {
      final repo = StampRepo()..pending = Completer<Uint8List>();
      await t.pumpWidget(
        MaterialApp(
          home: WarehouseStampLibrary117(repository: repo, choose: true),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('保存済み印鑑'));
      await t.pump();
      repo.revoked = true;
      repo.notifyListeners();
      await t.pump();
      expect(find.text('保存済み印鑑'), findsNothing);
      repo.pending!.complete(Uint8List.fromList([1]));
      await t.pumpAndSettle();
      expect(find.textContaining('権限が変わりました'), findsOneWidget);
      expect(repo.writes, 0);
      await t.pumpWidget(const SizedBox());
      repo.dispose();
    },
  );
}

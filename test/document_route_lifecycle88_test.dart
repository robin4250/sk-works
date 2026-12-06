import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_reader87.dart';
import 'package:sk_works/features/document_warehouse/document_editor87.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';
import 'document_warehouse_page87_test.dart' show Repo;
import 'document_editor87_test.dart' show PartialRepo87, png;
import 'document_blank_matrix123_test.dart' show MatrixPrinting;
// ignore: implementation_imports
import 'package:printing/src/interface.dart' show PrintingPlatform;

class ReaderRepo88 extends Repo {
  final requested = <String>[];
  @override
  Future<Uint8List> asset(String id) async {
    requested.add(id);
    if (id != 'flattened') {
      throw StateError('Source and stamp originals denied');
    }
    return Uint8List(1);
  }
}

void main() {
  testWidgets(
    'shared reader retains draft only, fetches flattened PDF only, evicts retired pages without clearing unrelated images',
    (t) async {
      final repo = ReaderRepo88();
      final bitmaps = List.generate(4, (_) => Uint8List.fromList(png));
      final unrelated = Uint8List.fromList(png);
      const entry = WarehouseEntry87(
        id: 'shared',
        name: 'Shared PDF',
        version: 3,
        assetId: 'flattened',
        shared: true,
        pageGeometry: [
          Size(595, 842),
          Size(595, 842),
          Size(595, 842),
          Size(595, 842),
        ],
      );
      await t.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              Image.memory(unrelated, width: 2, height: 2),
              Expanded(
                child: DocumentReader87(
                  repository: repo,
                  entry: entry,
                  pageRenderer: (_, index, paper) async =>
                      DocumentPage87(paper.width, paper.height, bitmaps[index]),
                ),
              ),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(repo.requested, ['flattened']);
      expect(repo.activeWatches, {'draft/shared/3': 1});
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byIcon(Icons.chevron_right));
        await t.pumpAndSettle();
      }
      final cache = PaintingBinding.instance.imageCache;
      expect(cache.statusForKey(MemoryImage(bitmaps[0])).keepAlive, isFalse);
      expect(cache.statusForKey(MemoryImage(bitmaps[0])).live, isFalse);
      expect(cache.statusForKey(MemoryImage(unrelated)).live, isTrue);
      repo.revoke();
      await t.pumpAndSettle();
      expect(repo.activeWatches, isEmpty);
      expect(find.textContaining('現在の共有・権限'), findsOneWidget);
      for (final b in bitmaps) {
        final status = cache.statusForKey(MemoryImage(b));
        expect(status.keepAlive || status.live || status.pending, isFalse);
      }
      expect(cache.statusForKey(MemoryImage(unrelated)).live, isTrue);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      expect(repo.activeWatches, isEmpty);
    },
  );
  testWidgets(
    'editor retains pinned source and newest saved draft only, then releases on route disposal',
    (t) async {
      final original = PrintingPlatform.instance;
      PrintingPlatform.instance = MatrixPrinting();
      addTearDown(() => PrintingPlatform.instance = original);
      final repo = PartialRepo87();
      await t.pumpWidget(
        MaterialApp(
          home: DocumentEditor87(
            repository: repo,
            template: const WarehouseEntry87(
              id: 'template',
              name: 'Form',
              version: 1,
              assetId: 'original',
              elements: [
                DocumentElement87(
                  id: 'required-amount',
                  page: 0,
                  kind: 'text',
                  x: 20,
                  y: 30,
                  width: 200,
                  height: 40,
                ),
              ],
            ),
            pageLoader: (_) async* {
              yield DocumentPage87(595, 842, png);
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(repo.activeWatches, {'template/template/1': 1});
      await t.runAsync(() async {
        await (t
                .widget<FilledButton>(
                  find.widgetWithText(FilledButton, '非公開で保存'),
                )
                .onPressed
            as dynamic)();
      });
      await t.pumpAndSettle();
      expect(repo.activeWatches, {
        'template/template/1': 1,
        'draft/draft/1': 1,
      });
      await t.runAsync(() async {
        await (t
                .widget<FilledButton>(
                  find.widgetWithText(FilledButton, '非公開で保存'),
                )
                .onPressed
            as dynamic)();
      });
      await t.pumpAndSettle();
      expect(repo.activeWatches, {
        'template/template/1': 1,
        'draft/draft/2': 1,
      });
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      expect(repo.activeWatches, isEmpty);
    },
  );
}

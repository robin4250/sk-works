import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_editor87.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';
import 'document_editor87_test.dart' show EditorRepo, png;

class StampRepo128 extends EditorRepo {
  @override
  Future<Uint8List> asset(String id) async => png;
}

const stamp = DocumentElement87(
  id: 'stamp',
  page: 0,
  kind: 'stamp',
  x: 100,
  y: 150,
  width: 100,
  height: 80,
  assetId: 'ink',
);
void main() {
  test('all corners preserve aspect, opposite corner and page bounds', () {
    for (final left in [true, false]) {
      for (final top in [true, false]) {
        final grown = stamp.resizeStamp(
          Offset(left ? -25 : 25, top ? -20 : 20),
          const Size(595, 842),
          left: left,
          top: top,
        );
        expect(grown.width, 125);
        expect(grown.height, 100);
        expect(left ? grown.x + grown.width : grown.x, left ? 200 : 100);
        expect(top ? grown.y + grown.height : grown.y, top ? 230 : 150);
        final bounded = stamp.resizeStamp(
          Offset(left ? -9999 : 9999, top ? -9999 : 9999),
          const Size(595, 842),
          left: left,
          top: top,
        );
        expect(bounded.x, greaterThanOrEqualTo(0));
        expect(bounded.y, greaterThanOrEqualTo(0));
        expect(bounded.x + bounded.width, lessThanOrEqualTo(595.00001));
        expect(bounded.y + bounded.height, lessThanOrEqualTo(842.00001));
        final small = stamp.resizeStamp(
          Offset(left ? 9999 : -9999, top ? 9999 : -9999),
          const Size(595, 842),
          left: left,
          top: top,
        );
        expect(small.height, closeTo(12, 0.00001));
        expect(DocumentElement87.parse(grown.toJson()).width, 125);
      }
    }
  });
  testWidgets(
    'corner drag resizes a selected stamp and pencil retains its dimensions',
    (t) async {
      t.view.physicalSize = const Size(1100, 1200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          home: DocumentEditor87(
            repository: StampRepo128(),
            template: const WarehouseEntry87(
              id: 'template',
              name: 'stamp test',
              version: 1,
              assetId: 'pdf',
              elements: [stamp],
            ),
            pageLoader: (_) async* {
              yield DocumentPage87(595, 842, png);
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('document-element-stamp')));
      await t.pumpAndSettle();
      final handle = find.byKey(const ValueKey('stamp-resize-false-false'));
      expect(handle, findsOneWidget);
      final start = t.getCenter(handle);
      final gesture = await t.startGesture(start);
      for (var i = 1; i <= 10; i++) {
        await gesture.moveTo(start + Offset(i * 6, i * 4.8));
        await t.pump();
      }
      await gesture.up();
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.edit));
      await t.pumpAndSettle();
      final fields = t.widgetList<TextField>(find.byType(TextField)).toList();
      expect(double.parse(fields[0].controller!.text), greaterThan(100));
      expect(
        double.parse(fields[0].controller!.text) /
            double.parse(fields[1].controller!.text),
        closeTo(1.25, 0.00001),
      );
    },
  );
}

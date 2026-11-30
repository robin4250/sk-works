import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';
import 'package:sk_works/features/shared/trade_document_stamp117.dart';
import 'package:sk_works/features/shared/trade_document_stamp_page117.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'warehouse_stamp117_test.dart' show StampRepo;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUp(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );
  for (final revoke in [false, true]) {
    testWidgets('stamp resize/apply preserves authority: revoked=$revoke', (
      t,
    ) async {
      final repo = StampRepo();
      final changes = ChangeNotifier();
      List<TradeDocumentStamp117>? result;
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              child: const Text('open'),
              onPressed: () async {
                result = await Navigator.of(context)
                    .push<List<TradeDocumentStamp117>>(
                      MaterialPageRoute(
                        builder: (_) => TradeDocumentStampPage117(
                          repository: repo,
                          canonicalBytes: Uint8List(0),
                          requireSource: () {},
                          refreshSource: () async {},
                          sourceChanges: changes,
                          pageLoader: (_, _) async =>
                              DocumentPage87(595, 842, png),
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
      await t.tap(find.text('倉庫から印鑑PNGを選択'));
      await t.pumpAndSettle();
      await t.tap(find.text('保存済み印鑑'));
      await t.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
      t.widget<Slider>(find.byType(Slider)).onChanged!(120);
      await t.pump();
      if (revoke) {
        repo.revoked = true;
        repo.notifyListeners();
        await t.pumpAndSettle();
        expect(find.textContaining('権限が変わりました'), findsOneWidget);
        expect(
          t
              .widget<TextButton>(find.widgetWithText(TextButton, '配置を反映'))
              .onPressed,
          isNull,
        );
        expect(result, isNull);
      } else {
        await t.tap(find.text('配置を反映'));
        await t.pumpAndSettle();
        expect(result!.single.side, 120);
        expect(result!.single.assetId, 'stamp-1');
      }
      expect(repo.writes, 0);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      repo.dispose();
      changes.dispose();
    });
  }
}

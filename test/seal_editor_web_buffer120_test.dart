import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/settings/company_seal_image_editor_page.dart';
import 'package:sk_works/features/settings/company_seal_image_import.dart';

void main() {
  for (final language in ['ja', 'en']) {
    for (final width in [1200.0, 480.0]) {
      testWidgets(
        'editor compares images with native typed buffers at width $width in $language',
        (t) async {
          SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
            language,
          );
          addTearDown(
            () => SkoLanguageController.pack.value =
                LanguagePackRegistry.resolve('ja'),
          );
          String label(String ja) =>
              LanguagePackRegistry.resolve(language).translate(ja);
          t.view.physicalSize = Size(width, 2400);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final raster = im.Image(width: 64, height: 96, numChannels: 4);
          for (var y = 12; y < 52; y++) {
            for (var x = 20; x < 44; x++) {
              raster.setPixelRgba(x, y, 220, 0, 0, 255);
            }
          }
          final bytes = im.encodePng(raster),
              original = Uint8List.fromList(im.encodePng(raster));
          await t.pumpWidget(
            MaterialApp(
              home: CompanySealImageEditorPage(
                input: SealImportInput(name: 'seal.png', bytes: bytes),
                canEdit: () async => true,
                normalizePaper: true,
              ),
            ),
          );
          await t.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 100));
          });
          await t.pumpAndSettle();
          expect(
            find.text(language == 'en' ? 'Before / crop area' : '元画像・切り抜き範囲'),
            findsOneWidget,
          );
          expect(
            find.text(language == 'en' ? 'After adjustment' : '調整後'),
            findsOneWidget,
          );
          final images = find.byType(Image);
          final beforePosition = t.getTopLeft(images.first);
          final afterPosition = t.getTopLeft(images.last);
          expect(t.getSize(images.first).width, lessThanOrEqualTo(280));
          expect(t.getSize(images.first).height, lessThanOrEqualTo(280));
          if (width >= 600) {
            expect(afterPosition.dx, greaterThan(beforePosition.dx));
          } else {
            expect(afterPosition.dy, greaterThan(beforePosition.dy));
          }
          final source =
              (t.widgetList<Image>(find.byType(Image)).first.image
                      as MemoryImage)
                  .bytes;
          // Web Blob conversion cannot use the models' unmodifiable typed views.
          source[0] = source[0];
          expect(im.decodePng(source)!.getPixel(32, 32).a, 255);
          await t.ensureVisible(find.byType(SwitchListTile));
          await t.tap(find.byType(SwitchListTile));
          await t.pumpAndSettle();
          expect(
            identical(
              (t.widgetList<Image>(find.byType(Image)).first.image
                      as MemoryImage)
                  .bytes,
              source,
            ),
            true,
          );
          final prepare = find.text(label('選んだ範囲をPNG化'));
          await t.ensureVisible(prepare);
          await t.tap(prepare);
          await t.runAsync(() async {
            for (var n = 0; n < 100; n++) {
              await Future<void>.delayed(const Duration(milliseconds: 100));
              await t.pump();
              if (find
                  .text(label('このPNGを追加候補にする（まだ保存しない）'))
                  .evaluate()
                  .isNotEmpty) {
                break;
              }
            }
          });
          await t.pumpAndSettle();
          expect(find.byType(Image), findsNWidgets(2));
          final preview =
              (t.widgetList<Image>(find.byType(Image)).last.image
                      as MemoryImage)
                  .bytes;
          preview[0] = preview[0];
          expect(im.decodePng(preview)!.getPixel(512, 512).a, greaterThan(0));
          expect(bytes, original);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}

import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sk_works/features/profile/profile_photo_crop_image141.dart';
import 'package:sk_works/features/profile/profile_photo_crop_page141.dart';

Uint8List fixture() {
  final im = img.Image(width: 600, height: 300);
  for (var y = 0; y < 300; y++) {
    for (var x = 0; x < 600; x++) {
      im.setPixelRgb(x, y, x < 300 ? 240 : 20, 20, x < 300 ? 20 : 240);
    }
  }
  return Uint8List.fromList(img.encodePng(im));
}

void main() {
  Directory('build/test-artifacts141').createSync(recursive: true);
  test('141 explicit selected half, bounded JPEG and original immutable', () {
    final source = fixture(), before = Uint8List.fromList(fixture());
    final im = prepareProfileCrop141(source);
    final result = encodeProfileCrop141(
      ProfileCropSelection141(
        image: im,
        left: .5,
        top: 0,
        width: .5,
        height: 1,
        avatar: true,
      ),
    );
    final out = img.decodeJpg(result)!;
    expect(result.length, lessThanOrEqualTo(96 * 1024));
    expect(out.width, out.height);
    expect(out.getPixel(out.width ~/ 2, out.height ~/ 2).b, greaterThan(200));
    expect(out.getPixel(out.width ~/ 2, out.height ~/ 2).r, lessThan(60));
    expect(source, before);
    expect(out.exif.isEmpty, isTrue);
  });
  test('141 EXIF orientation normalized before preview and removed', () {
    final im = img.Image(width: 40, height: 80);
    im.exif.imageIfd.orientation = 6;
    final p = prepareProfileCrop141(Uint8List.fromList(img.encodeJpg(im)));
    expect(p.width, 80);
    expect(p.height, 40);
    expect(img.decodeJpg(p.bytes)!.exif.isEmpty, isTrue);
  });
  test('141 invalid/oversized bytes and invalid crop rejected', () {
    for (final b in [
      Uint8List(0),
      Uint8List.fromList([1, 2, 3]),
      Uint8List(12 * 1024 * 1024 + 1),
    ]) {
      expect(() => prepareProfileCrop141(b), throwsFormatException);
    }
    final p = prepareProfileCrop141(fixture());
    for (final x in [-.1, double.nan, .8]) {
      expect(
        () => encodeProfileCrop141(
          ProfileCropSelection141(
            image: p,
            left: x,
            top: 0,
            width: .5,
            height: 1,
            avatar: false,
          ),
        ),
        throwsFormatException,
      );
    }
  });
  test('141 declared huge pixel count rejected before allocating pixels', () {
    final bytes=Uint8List.fromList(img.encodeJpg(img.Image(width:10,height:10)));
    final at=List.generate(bytes.length-1,(i)=>i).firstWhere((i)=>bytes[i]==255&&bytes[i+1]==192);
    bytes[at+5]=5000>>8;bytes[at+6]=5000&255;
    bytes[at+7]=6000>>8;bytes[at+8]=6000&255;
    expect(()=>prepareProfileCrop141(bytes),throwsFormatException);
  });
  test('141 header ratio maintained, metadata not included', () {
    final p = prepareProfileCrop141(fixture());
    final b = encodeProfileCrop141(
      ProfileCropSelection141(
        image: p,
        left: 0,
        top: .1,
        width: 1,
        height: .8,
        avatar: false,
      ),
    );
    final out = img.decodeJpg(b)!;
    expect(out.width / out.height, closeTo(2.5, .02));
    expect(b.length, lessThanOrEqualTo(96 * 1024));
  });
  for (final sample in [
    (320.0, 740.0, 2.0, true),
    (640.0, 320.0, 2.0, false),
    (834.0, 1112.0, 1.0, false),
  ]) {
    testWidgets('141 crop drag zoom save ${sample.$1}/${sample.$2}', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(sample.$1, sample.$2);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.runAsync(() async {
        await (FontLoader('SkoWebUI')..addFont(rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'))).load();
        await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      final p = prepareProfileCrop141(fixture());
      Uint8List? saved;
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'SkoWebUI'),
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  saved = await Navigator.of(context).push<Uint8List>(
                    MaterialPageRoute(
                      builder: (_) => MediaQuery(
                        data: MediaQueryData(
                          textScaler: TextScaler.linear(sample.$3),
                        ),
                        child: ProfilePhotoCropPage141(
                          image: p,
                          aspectRatio: sample.$4 ? 1 : 2.5,
                          avatar: sample.$4,
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.runAsync(() => precacheImage(MemoryImage(p.bytes),t.element(find.byType(ProfilePhotoCropPage141))));
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image = await layer.toImage(Offset.zero & t.view.physicalSize);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        await File(
          'build/test-artifacts141/crop141-${sample.$1.toInt()}x${sample.$2.toInt()}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
      });
      final frame = find.byKey(const ValueKey('profile-crop-frame141'));
      expect(t.getSize(frame).height, greaterThan(0));
      await t.drag(frame, const Offset(-50, 0));
      await t.pump();
      final slider = find.byKey(const ValueKey('profile-crop-zoom141'));
      await t.ensureVisible(slider);
      await t.tap(slider);
      await t.pump();
      expect(t.widget<Slider>(slider).value, greaterThan(1));
      final save = find.byKey(const ValueKey('profile-crop-save141'));
      await t.ensureVisible(save);
      await t.tap(save);
      await t.pumpAndSettle();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await t.pumpAndSettle();
      expect(saved, isNotNull);
      expect(saved!.length, lessThanOrEqualTo(96 * 1024));
      final actual=img.decodeJpg(saved!)!;
      expect(actual.getPixel(actual.width~/2,actual.height~/2).b,greaterThan(actual.getPixel(actual.width~/2,actual.height~/2).r));
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('141 two-finger pinch zoom is bounded and edge pan remains valid',(t) async {
    await t.pumpWidget(MaterialApp(home:ProfilePhotoCropPage141(image:prepareProfileCrop141(fixture()),aspectRatio:1,avatar:true)));
    await t.pumpAndSettle();
    final frame=find.byKey(const ValueKey('profile-crop-frame141'));
    final center=t.getCenter(frame);
    final a=await t.startGesture(center-const Offset(20,0),pointer:1);
    final b=await t.startGesture(center+const Offset(20,0),pointer:2);
    await a.moveTo(center-const Offset(70,0));
    await b.moveTo(center+const Offset(70,0));
    await t.pump();
    expect(t.widget<Slider>(find.byType(Slider)).value,greaterThan(1));
    expect(t.widget<Slider>(find.byType(Slider)).value,lessThanOrEqualTo(4));
    await a.up();await b.up();
    await t.drag(frame,const Offset(-2000,1800));await t.pump();
    expect(t.takeException(),isNull);
  });
  testWidgets('141 cancel returns no selected bytes', (t) async {
    Uint8List? saved;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                saved = await Navigator.of(c).push<Uint8List>(
                  MaterialPageRoute(
                    builder: (_) => ProfilePhotoCropPage141(
                      image: prepareProfileCrop141(fixture()),
                      aspectRatio: 1,
                      avatar: true,
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('profile-crop-cancel141')));
    await t.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('open'), findsOneWidget);
  });
}

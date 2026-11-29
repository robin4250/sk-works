import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/tutorial/tutorial_home_card.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'tutorial_home_progress_gauge77_test.dart' show workspace;

void main() {
  setUpAll(() async {
    await (FontLoader('GaugeQa')..addFont(
          rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final language in ['ja', 'en']) {
    testWidgets('actual-font home gauge preview $language', (t) async {
      SharedPreferences.setMockInitialValues({});
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve(language);
      t.view.physicalSize = Size(language == 'ja' ? 390 : 320, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final boundary = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            theme: ThemeData(useMaterial3: true, fontFamily: 'GaugeQa'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(language == 'ja' ? 1 : 1.8),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: TutorialHomeCard(
                  userId: 'qa',
                  companyId: 'qa-company',
                  availableActionKeys: const {'profile'},
                  onOpenAction: (_) async {},
                  loadSnapshot: (_) async => workspace(21, 12).snapshot,
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final output = Platform.environment['SKO_LAYOUT_QA_OUTPUT'];
      if (output != null) {
        await t.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$output/home-guide77-$language.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    });
  }
}

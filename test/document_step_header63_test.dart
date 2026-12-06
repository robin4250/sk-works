import 'package:sk_works/widgets/task_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/people/own_document_registration_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

import 'required_document_language62_test.dart' as fixtures;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );

  for (final language in ['ja', 'en']) {
    testWidgets(
      '375px 1.3 scale $language expiry header stays readable and cancel preserves saved state',
      (tester) async {
        tester.view.physicalSize = const Size(375, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        final gateway = fixtures.Documents();
        final page = OwnDocumentRegistrationPage(gateway: gateway);
        await tester.pumpWidget(
          ValueListenableBuilder(
            valueListenable: SkoLanguageController.pack,
            builder: (_, pack, _) => MaterialApp(
              locale: Locale(pack.languageCode),
              supportedLocales: const [Locale('ja'), Locale('en')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.3)),
                child: child!,
              ),
              home: page,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final pageState = tester.state(find.byWidget(page));
        await tester.tap(
          find.widgetWithText(FilledButton, SkoLanguageController.tr('書類を登録')),
        );
        await tester.pumpAndSettle();
        final dialog = find.byType(TaskPage);
        final label = find.descendant(
          of: dialog,
          matching: find.text(SkoLanguageController.tr('有効期限')),
        );
        await tester.ensureVisible(label);
        await tester.pumpAndSettle();
        final paragraph = tester.renderObject<RenderParagraph>(label);
        final text = paragraph.text.toPlainText();
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
        );
        expect(
          boxes.length,
          1,
          reason: 'Expiry label must keep a complete readable line',
        );
        final requiredStatus = find.descendant(
          of: dialog,
          matching: find.text(SkoLanguageController.tr('準備完了に必要')),
        );
        expect(requiredStatus, findsOneWidget);
        final statusParagraph = tester.renderObject<RenderParagraph>(
          requiredStatus,
        );
        final statusText = statusParagraph.text.toPlainText();
        if (language == 'en') {
          var offset = 0;
          for (final word in statusText.split(' ')) {
            expect(
              statusParagraph
                  .getBoxesForSelection(
                    TextSelection(
                      baseOffset: offset,
                      extentOffset: offset + word.length,
                    ),
                  )
                  .length,
              1,
              reason:
                  'Status word "$word" must not be split into vertical letters',
            );
            offset += word.length + 1;
          }
        }
        expect(
          find.text(SkoLanguageController.tr('有効期限（準備完了に必要）')),
          findsOneWidget,
        );
        final notes = find
            .descendant(of: dialog, matching: find.byType(TextField))
            .last;
        await tester.ensureVisible(notes);
        await tester.enterText(notes, 'Unsaved note / 未保存');
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language == 'ja' ? 'en' : 'ja',
        );
        await tester.pumpAndSettle();
        expect(find.text('Unsaved note / 未保存'), findsOneWidget);
        final selector = find.descendant(
          of: dialog,
          matching: find.byType(DropdownButtonFormField<String>),
        );
        await tester.ensureVisible(selector);
        await tester.tap(selector);
        await tester.pumpAndSettle();
        final selectedName =
            SkoLanguageController.pack.value.languageCode == 'en'
            ? 'Medical examination certificate'
            : '健康診断書';
        expect(find.text(selectedName), findsWidgets);
        await tester.tap(find.text(selectedName).last);
        await tester.pumpAndSettle();
        expect(find.text('Unsaved note / 未保存'), findsOneWidget);
        expect(gateway.reads, 1);
        expect(gateway.writes, 0);
        await tester.tap(
          find.widgetWithText(TextButton, SkoLanguageController.tr('キャンセル')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TaskPage), findsNothing);
        expect(tester.state(find.byWidget(page)), same(pageState));
        expect(gateway.reads, 1);
        expect(gateway.writes, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

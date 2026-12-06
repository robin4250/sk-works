import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
// ignore: implementation_imports
import 'package:printing/src/interface.dart' show PrintingPlatform;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/help/manual_content.dart';
import 'package:sk_works/features/help/manual_library_page.dart';
import 'package:sk_works/features/help/manual_version.dart';
import 'package:sk_works/features/help/manual_pdf_service.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

class _ManualPrinting extends PrintingPlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError(
    'Unexpected printing operation: ${invocation.memberName}',
  );
  @override
  Future<PrintingInfo> info() async =>
      const PrintingInfo(canRaster: false, canPrint: false, canShare: false);
}

void main() {
  testWidgets(
    'English manual library shows its revision and selected PDF language',
    (tester) async {
      final original = SkoLanguageController.pack.value;
      addTearDown(() => SkoLanguageController.pack.value = original);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: const [Locale('ja'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const ManualLibraryPage(role: ManualRole.general),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Instructions and manuals'), findsOneWidget);
      expect(find.text('Manual for Standard user'), findsOneWidget);
      expect(
        find.text(
          'SKO v${ManualVersion.appVersion} / Beta / ${ManualVersion.revisionDate}',
        ),
        findsOneWidget,
      );
      expect(find.text('PDFs use your selected language.'), findsOneWidget);
      expect(
        find.textContaining('${ManualContent.forRole(ManualRole.general).length} feature chapters'),
        findsOneWidget,
      );
      expect(find.text('Open Standard user Manual PDF'), findsOneWidget);
      expect(ManualContent.forRole(ManualRole.general).length, greaterThan(10));
      expect(
        ManualContent.forRole(ManualRole.subAdmin).length,
        greaterThan(15),
      );
      expect(ManualContent.forRole(ManualRole.admin).length, greaterThan(20));
    },
  );
  testWidgets(
    'manual language controls update the reader and invalidate PDF bytes without replacing the route',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final originalLanguage = SkoLanguageController.pack.value;
      final originalPrinting = PrintingPlatform.instance;
      final originalFontCache = PdfBaseCache.defaultCache;
      addTearDown(() {
        SkoLanguageController.pack.value = originalLanguage;
        PrintingPlatform.instance = originalPrinting;
        PdfBaseCache.defaultCache = originalFontCache;
      });
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
      PrintingPlatform.instance = _ManualPrinting();
      final fontCache = PdfMemoryCache();
      final fontBytes = File(
        'assets/fonts/web-ui/NotoSansJP-Regular.ttf',
      ).readAsBytesSync();
      await fontCache.add('NotoSansJP-Regular', fontBytes);
      await fontCache.add('NotoSansJP-Bold', fontBytes);
      PdfBaseCache.defaultCache = fontCache;
      await tester.pumpWidget(
        ValueListenableBuilder(
          valueListenable: SkoLanguageController.pack,
          builder: (_, pack, _) => MaterialApp(
            locale: Locale(pack.languageCode),
            supportedLocales: const [Locale('ja'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const ManualLibraryPage(role: ManualRole.general),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final libraryElement = tester.element(find.byType(ManualLibraryPage));
      expect(find.byKey(const ValueKey('sko-language-ja')), findsOneWidget);
      expect(find.byKey(const ValueKey('sko-language-en')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sko-language-en')));
      await tester.pumpAndSettle();
      expect(
        tester.element(find.byType(ManualLibraryPage)),
        same(libraryElement),
      );
      expect(find.text('Instructions and manuals'), findsOneWidget);
      final section = ManualContent.forRole(ManualRole.general).first;
      final englishTitle = SkoLanguageController.tr(section.title);
      final contents = find.widgetWithText(ListTile, englishTitle);
      await tester.scrollUntilVisible(contents, 200);
      await tester.tap(contents);
      await tester.pumpAndSettle();
      expect(find.byType(ManualChapterPage), findsOneWidget);
      expect(
        find.text(SkoLanguageController.tr(section.summary)),
        findsOneWidget,
      );
      final chapterElement = tester.element(find.byType(ManualChapterPage));
      await tester.tap(find.byKey(const ValueKey('sko-language-ja')));
      await tester.pumpAndSettle();
      expect(
        tester.element(find.byType(ManualChapterPage)),
        same(chapterElement),
      );
      expect(find.text(section.summary), findsOneWidget);
      final openPdf = find.text('この機能のPDFを開く');
      await tester.scrollUntilVisible(openPdf, 150);
      await tester.ensureVisible(openPdf);
      await tester.pumpAndSettle();
      await tester.tap(openPdf);
      await tester.pumpAndSettle();
      final pdfState = tester.state(find.byType(ManualPdfPreviewPage));
      final japanesePreview = tester.widget<PdfPreview>(
        find.byType(PdfPreview),
      );
      final japaneseBytes = (await tester.runAsync(
        () async => await japanesePreview.build(PdfPageFormat.a4),
      ))!;
      final reusedJapaneseBytes = (await tester.runAsync(
        () async => await japanesePreview.build(PdfPageFormat.a4),
      ))!;
      expect(reusedJapaneseBytes, same(japaneseBytes));
      expect(japanesePreview.pdfFileName, contains(section.title));
      await tester.tap(find.byKey(const ValueKey('sko-language-en')));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(ManualPdfPreviewPage)), same(pdfState));
      final englishPreview = tester.widget<PdfPreview>(find.byType(PdfPreview));
      expect(englishPreview.key, isNot(japanesePreview.key));
      expect(englishPreview.pdfFileName, contains(englishTitle));
      final englishBytes = (await tester.runAsync(
        () async => await englishPreview.build(PdfPageFormat.a4),
      ))!;
      expect(identical(englishBytes, japaneseBytes), isFalse);
      expect(englishBytes, isNot(orderedEquals(japaneseBytes)));
      final reusedEnglishBytes = (await tester.runAsync(
        () async => await englishPreview.build(PdfPageFormat.a4),
      ))!;
      expect(reusedEnglishBytes, same(englishBytes));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

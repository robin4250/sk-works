import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
// Pinned native boundary only; production PDF generation and real editor are used.
// ignore: implementation_imports
import 'package:printing/src/interface.dart' show PrintingPlatform;
import 'package:sk_works/features/document_warehouse/document_editor87.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';
import 'package:sk_works/features/document_warehouse/document_standard_templates87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';
import 'document_warehouse_page87_test.dart' show Repo;

class MatrixPrinting extends PrintingPlatform {
  int prints = 0;
  Uint8List? printed;
  LayoutCallback? retained;
  @override
  Future<PrintingInfo> info() async =>
      const PrintingInfo(canPrint: true, canRaster: true);
  @override
  Stream<PdfRaster> raster(
    Uint8List document,
    List<int>? pages,
    double dpi,
  ) async* {
    // UI/platform boundary stub; every resulting PDF is separately rasterized by Poppler.
    yield PdfRaster(8, 8, Uint8List.fromList(List.filled(8 * 8 * 4, 255)));
  }

  @override
  Future<bool> layoutPdf(
    Printer? printer,
    LayoutCallback onLayout,
    String name,
    PdfPageFormat format,
    bool dynamicLayout,
    bool usePrinterSettings,
    OutputType outputType,
    bool forceCustomPrintPaper,
    bool windowsModernDialog,
  ) async {
    retained = onLayout;
    printed = await onLayout(format);
    prints++;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MatrixRepo extends Repo {
  MatrixRepo(this.original);
  final Uint8List original;
  Uint8List? pdf;
  WarehouseEntry87? saved;
  int autofills = 0;
  @override
  Future<Uint8List> asset(String id) async => id == 'output' ? pdf! : original;
  @override
  Future<Map<String, String>> autofill(String? id) async {
    autofills++;
    return {'worker.name': '自動入力を復活させない'};
  }

  @override
  Future<WarehouseEntry87> saveDraft({
    WarehouseEntry87? prior,
    required WarehouseEntry87 template,
    required String? workerId,
    required String name,
    required List<DocumentElement87> elements,
    required Uint8List? flattened,
    required Uint8List? thumbnail,
  }) async {
    requireCurrent();
    expect(flattened, isNotNull);
    expect(thumbnail, isNotNull);
    pdf = Uint8List.fromList(flattened!);
    // Round trip through exact persisted JSON, never reconstruct defaults.
    final data =
        jsonDecode(jsonEncode(elements.map((e) => e.toJson()).toList()))
            as List;
    return saved = WarehouseEntry87(
      id: 'saved',
      name: name,
      version: (prior?.version ?? 0) + 1,
      revision: (prior?.revision ?? 0) + 1,
      assetId: 'output',
      templateId: template.id,
      templateVersion: template.version,
      canEdit: true,
      elements: data
          .map(
            (e) => DocumentElement87.parse(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = Directory('../proof123/warehouse')..createSync(recursive: true);
  late PrintingPlatform old;
  late MatrixPrinting printing;
  setUp(() {
    old = PrintingPlatform.instance;
    printing = MatrixPrinting();
    PrintingPlatform.instance = printing;
  });
  tearDown(() {
    PrintingPlatform.instance = old;
  });
  setUpAll(() async {
    await (FontLoader('SkoWebUI')..addFont(
          rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'),
        ))
        .load();
  });
  for (final entry in [
    for (final kind in StandardDocument87.values) MapEntry(kind, kind.name),
    const MapEntry(StandardDocument87.contract, 'uploadedPdf'),
  ]) {
    final kind = entry.key;
    final documentName = entry.value;
    for (final mode in ['blank', 'partial', 'normal']) {
      testWidgets(
        '${documentName} $mode: save, JSON reopen, review PDF, native print',
        (t) async {
          t.view.physicalSize = const Size(1200, 1400);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final form = (await t.runAsync(
            () => DocumentStandardTemplates87.build(kind),
          ))!;
          final elements = <DocumentElement87>[];
          var n = 0;
          for (final e in form.elements) {
            final filled =
                !(e.field?.startsWith('system.') ?? false) &&
                (mode == 'normal' || mode == 'partial' && n++ == 0);
            final text = !filled
                ? ''
                : (e.field == 'worker.hire_date' ||
                      e.field == 'worker.birth_date')
                ? '2026-11-01'
                : e.id.endsWith('-amount') || e.id.endsWith('-daily-wage')
                ? '4500'
                : '例';
            elements.add(e.copy(text: text));
          }
          final sourceFile = File('${out.path}/${documentName}-original.pdf');
          await t.runAsync(() async {
            await sourceFile.writeAsBytes(form.pdf);
            final r = await Process.run('pdftoppm', [
              '-r',
              '72',
              '-png',
              sourceFile.path,
              '${out.path}/${documentName}-background',
            ]);
            expect(r.exitCode, 0, reason: r.stderr.toString());
          });
          final imageFiles =
              out
                  .listSync()
                  .whereType<File>()
                  .where(
                    (f) =>
                        f.path.contains('/${documentName}-background-') &&
                        f.path.endsWith('.png'),
                  )
                  .toList()
                ..sort((a, b) => a.path.compareTo(b.path));
          final pages = [
            for (final f in imageFiles)
              DocumentPage87(
                595.2755905511812,
                841.8897637795277,
                f.readAsBytesSync(),
              ),
          ];
          expect(pages, isNotEmpty);
          final template = WarehouseEntry87(
            id: 'template',
            name: kind.name,
            version: 1,
            assetId: 'source',
            elements: form.elements,
            canEdit: true,
          );
          final initial = WarehouseEntry87(
            id: 'draft',
            name: '',
            version: 1,
            assetId: '',
            templateId: 'template',
            templateVersion: 1,
            elements: elements,
            canEdit: true,
          );
          final repo = MatrixRepo(form.pdf);
          Future<void> mount(WarehouseEntry87 d) async {
            await t.pumpWidget(
              MaterialApp(
                home: DocumentEditor87(
                  key: UniqueKey(),
                  repository: repo,
                  template: template,
                  draft: d,
                  pageLoader: (_) async* {
                    yield* Stream.fromIterable(pages);
                  },
                ),
              ),
            );
            await t.pumpAndSettle();
          }

          await mount(initial);
          final dynamic save = t
              .widget<FilledButton>(find.widgetWithText(FilledButton, '非公開で保存'))
              .onPressed;
          await t.runAsync(() async {
            await save();
          });
          await t.pumpAndSettle();
          expect(
            repo.saved,
            isNotNull,
            reason:
                '${documentName} $mode did not save: ${t.widgetList<Text>(find.byType(Text)).map((e) => e.data).join(' | ')}',
          );
          expect(repo.saved!.name, '');
          expect(repo.autofills, 0);
          expect(
            repo.saved!.elements.map((e) => e.text),
            elements.map((e) => e.text),
          );
          final restored = repo.saved!;
          await mount(restored);
          expect(repo.autofills, 0);
          await t.tap(find.byKey(const ValueKey('warehouse-pdf-preview123')));
          for (var i = 0; i < 100; i++) {
            await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await t.pump(const Duration(milliseconds: 20));
            if (find.byType(PdfPreview).evaluate().isNotEmpty &&
                find.byType(CircularProgressIndicator).evaluate().isEmpty)
              break;
          }
          await t.pumpAndSettle();
          expect(find.byType(PdfPreview), findsOneWidget);
          final preview = t.widget<PdfPreview>(find.byType(PdfPreview));
          final bytes = await preview.build(PdfPageFormat.a4);
          expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
          await t.pageBack();
          await t.pumpAndSettle();
          final dynamic print = t
              .widget<TextButton>(find.widgetWithText(TextButton, '印刷'))
              .onPressed;
          await t.runAsync(() async {
            await print();
          });
          await t.pumpAndSettle();
          expect(printing.prints, 1);
          expect(printing.printed, isNotNull);
          final saved = repo.pdf!;
          await t.runAsync(() async {
            await File(
              '${out.path}/${documentName}-$mode-saved.pdf',
            ).writeAsBytes(saved);
            await File(
              '${out.path}/${documentName}-$mode-preview.pdf',
            ).writeAsBytes(bytes);
            await File(
              '${out.path}/${documentName}-$mode-print.pdf',
            ).writeAsBytes(printing.printed!);
          });
          repo.revoke();
          await t.pumpAndSettle();
          await expectLater(
            printing.retained!(PdfPageFormat.a4),
            throwsStateError,
          );
          await t.pumpWidget(const SizedBox.shrink());
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}

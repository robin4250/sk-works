import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_editor87.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';
import 'package:sk_works/features/document_warehouse/document_standard_templates87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';
// ignore: implementation_imports
import 'package:printing/src/interface.dart' show PrintingPlatform;
import 'document_blank_matrix123_test.dart' show MatrixRepo, MatrixPrinting;

void main() {
  late PrintingPlatform prior;
  setUp(() {
    prior = PrintingPlatform.instance;
    PrintingPlatform.instance = MatrixPrinting();
  });
  tearDown(() {
    PrintingPlatform.instance = prior;
  });
  for (final kind in StandardDocument87.values) {
    testWidgets(
      '${kind.name} changes all company-name fields and preserves them on save/reopen',
      (t) async {
        t.view.physicalSize = const Size(1100, 1000);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final form = (await t.runAsync(
          () => DocumentStandardTemplates87.build(kind),
        ))!;
        expect(
          form.elements.where((e) => e.field == 'company.name'),
          isNotEmpty,
        );
        final out = Directory('../proof126/warehouse')
          ..createSync(recursive: true);
        final original = File('${out.path}/${kind.name}-original.pdf')
          ..writeAsBytesSync(form.pdf);
        await t.runAsync(() async {
          final result = await Process.run('pdftoppm', [
            '-r',
            '72',
            '-png',
            original.path,
            '${out.path}/${kind.name}-bg',
          ]);
          expect(result.exitCode, 0, reason: result.stderr.toString());
        });
        final images =
            out
                .listSync()
                .whereType<File>()
                .where(
                  (f) =>
                      f.path.contains('/${kind.name}-bg-') &&
                      f.path.endsWith('.png'),
                )
                .toList()
              ..sort((a, b) => a.path.compareTo(b.path));
        final pages = [
          for (final f in images)
            DocumentPage87(
              595.2755905511812,
              841.8897637795277,
              f.readAsBytesSync(),
            ),
        ];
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
          name: kind.name,
          version: 1,
          assetId: '',
          templateId: 'template',
          templateVersion: 1,
          elements: [
            for (final e in form.elements)
              e.field == 'company.name' ? e.copy(text: '元建設') : e,
          ],
          canEdit: true,
        );
        final repo = MatrixRepo(form.pdf);
        Future<void> open(WarehouseEntry87 value) async {
          await t.pumpWidget(
            MaterialApp(
              home: DocumentEditor87(
                key: UniqueKey(),
                repository: repo,
                template: template,
                draft: value,
                pageLoader: (_) async* {
                  yield* Stream.fromIterable(pages);
                },
              ),
            ),
          );
          await t.pumpAndSettle();
        }

        await open(initial);
        await t.tap(find.byKey(const Key('warehouse-company-name125')));
        await t.pumpAndSettle();
        await t.enterText(
          find.byKey(const Key('warehouse-company-name-input125')),
          '変更建設株式会社',
        );
        const changed = {
          'company.name': '変更建設株式会社',
          'company.address': '変更住所一丁目',
          'company.phone': '03-1234-5678',
          'company.fax': '03-1234-5679',
          'company.postal_code': '100-0001',
          'company.representative_name': '変更代表太郎',
        };
        for (final e in changed.entries.where((e) => e.key != 'company.name')) {
          final f = find.byKey(Key('warehouse-company-input126-${e.key}'));
          if (f.evaluate().isNotEmpty) {
            await t.ensureVisible(f);
            await t.enterText(f, e.value);
          }
        }
        await t.ensureVisible(
          find.byKey(const Key('warehouse-company-name-confirm125')),
        );
        await t.tap(find.byKey(const Key('warehouse-company-name-confirm125')));
        await t.pumpAndSettle();
        final dynamic save = t
            .widget<FilledButton>(find.widgetWithText(FilledButton, '非公開で保存'))
            .onPressed;
        await t.runAsync(() async => await save());
        await t.pumpAndSettle();
        expect(repo.saved, isNotNull);
        for (final e in repo.saved!.elements.where(
          (e) => changed.containsKey(e.field),
        )) {
          expect(e.text, changed[e.field]);
        }
        File(
          '${out.path}/${kind.name}-renamed.pdf',
        ).writeAsBytesSync(repo.pdf!);
        await open(repo.saved!);
        expect(repo.autofills, 0);
        await t.tap(find.byKey(const Key('warehouse-company-name125')));
        await t.pumpAndSettle();
        expect(
          t
              .widget<TextField>(
                find.byKey(const Key('warehouse-company-name-input125')),
              )
              .controller!
              .text,
          '変更建設株式会社',
        );
        for (final key in changed.keys) {
          final f = find.byKey(
            Key(
              key == 'company.name'
                  ? 'warehouse-company-name-input125'
                  : 'warehouse-company-input126-$key',
            ),
          );
          if (f.evaluate().isNotEmpty) {
            await t.ensureVisible(f);
            await t.enterText(f, '');
          }
        }
        await t.ensureVisible(
          find.byKey(const Key('warehouse-company-name-confirm125')),
        );
        await t.tap(find.byKey(const Key('warehouse-company-name-confirm125')));
        await t.pumpAndSettle();
        final dynamic saveBlank = t
            .widget<FilledButton>(find.widgetWithText(FilledButton, '非公開で保存'))
            .onPressed;
        await t.runAsync(() async => await saveBlank());
        await t.pumpAndSettle();
        for (final e in repo.saved!.elements.where(
          (e) => changed.containsKey(e.field),
        )) {
          expect(e.text, '');
        }
        File('${out.path}/${kind.name}-blank.pdf').writeAsBytesSync(repo.pdf!);
      },
    );
  }
}

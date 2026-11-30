import 'package:image/image.dart' as img;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_editor87.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';
import 'document_warehouse_page87_test.dart' show Repo;
import 'document_blank_matrix123_test.dart' show MatrixPrinting;
// ignore: implementation_imports
import 'package:printing/src/interface.dart' show PrintingPlatform;

class EditorRepo extends Repo {
  @override
  Future<Uint8List> asset(String id) async => Uint8List(1);
  @override
  Future<Map<String, String>> autofill(String? id) async => {
    'company.name': '会社情報',
    'worker.name': '本人情報',
  };
}

class PartialRepo87 extends EditorRepo {
  Uint8List? output;
  List<DocumentElement87>? layout;
  String? worker;
  int saves = 0;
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
    saves++;
    output = flattened;
    layout = elements;
    worker = workerId;
    return WarehouseEntry87(
      id: 'draft',
      name: name,
      version: saves,
      revision: saves,
      assetId: '',
      templateId: template.id,
      templateVersion: template.version,
      workerId: workerId,
      canEdit: true,
      elements: elements,
    );
  }
}

final png = Uint8List.fromList(img.encodePng(img.Image(width:8,height:8)..clear(img.ColorRgb8(255,255,255))));
void main() {
  testWidgets(
    'phone full-page text entry and approved autofill affect document only; revocation clears',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final repo = EditorRepo();
      await t.pumpWidget(
        MaterialApp(
          home: DocumentEditor87(
            repository: repo,
            template: const WarehouseEntry87(
              id: 't',
              name: 'ひな型',
              version: 1,
              assetId: 'a',
            ),
            workerId: 'w',
            pageLoader: (_) async* {
              yield DocumentPage87(595, 842, png);
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('非公開で保存'), findsOneWidget);
      await t.tap(find.text('文字'));
      await t.pumpAndSettle();
      expect(find.text('文字・配置の編集'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, '個人入力');
      await t.tap(find.text('配置に反映'));
      await t.pumpAndSettle();
      expect(find.text('個人入力'), findsOneWidget);
      expect(repo.writes, 0);
      repo.revoke();
      await t.pump();
      expect(find.text('個人入力'), findsNothing);
      expect(find.text('書類を開き直してください'), findsOneWidget);
      expect(repo.writes, 0);
    },
  );
  testWidgets('blank actual amount saves a private PDF and allows printing', (
    t,
  ) async {
    final original = PrintingPlatform.instance;
    PrintingPlatform.instance = MatrixPrinting();
    addTearDown(() => PrintingPlatform.instance = original);
    final repo = PartialRepo87();
    await t.pumpWidget(
      MaterialApp(
        home: DocumentEditor87(
          repository: repo,
          template: const WarehouseEntry87(
            id: 'receipt',
            name: '領収書',
            version: 1,
            assetId: 'source',
            elements: [
              DocumentElement87(
                id: 'required-receipt-amount',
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
    expect(find.textContaining('必須欄が未入力'), findsNothing);
    final dynamic save = t
        .widget<FilledButton>(find.widgetWithText(FilledButton, '非公開で保存'))
        .onPressed;
    await t.runAsync(() async {
      await save();
    });
    await t.pumpAndSettle();
    expect(repo.saves, 1);
    expect(String.fromCharCodes(repo.output!.take(5)), '%PDF-');
    expect(repo.layout, hasLength(1));
    expect(repo.worker, isNull);
    final printButton = t.widget<TextButton>(
      find.widgetWithText(TextButton, '印刷'),
    );
    expect(printButton.onPressed, isNotNull);
  });
}

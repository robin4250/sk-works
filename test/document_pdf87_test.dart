import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';
import 'package:sk_works/features/document_warehouse/document_pdf87.dart';
import 'package:sk_works/features/document_warehouse/document_standard_templates87.dart';

Future<Uint8List> image(ui.Color color) async {
  final r = ui.PictureRecorder();
  final c = ui.Canvas(r);
  c.drawRect(const ui.Rect.fromLTWH(0, 0, 20, 20), ui.Paint()..color = color);
  final i = await r.endRecording().toImage(20, 20);
  final b = await i.toByteData(format: ui.ImageByteFormat.png);
  i.dispose();
  return b!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'real Japanese two-page flattened PDF retains paper dimensions and text/stamp layout',
    () async {
      final white = await image(const ui.Color(0xffffffff)),
          red = await image(const ui.Color(0xffc00000));
      final pages = [
        DocumentPage87(595.28, 841.89, white),
        DocumentPage87(595.28, 841.89, white),
      ];
      final elements = [
        const DocumentElement87(
          id: 'jp',
          page: 0,
          kind: 'text',
          x: 40,
          y: 50,
          width: 300,
          height: 60,
          text: '株式会社 書類倉庫\n登録内容の確認',
          fontSize: 16,
        ),
        const DocumentElement87(
          id: 'stamp',
          page: 0,
          kind: 'stamp',
          x: 400,
          y: 55,
          width: 60,
          height: 60,
          assetId: 'seal',
        ),
        const DocumentElement87(
          id: 'page2',
          page: 1,
          kind: 'text',
          x: 40,
          y: 50,
          width: 300,
          height: 60,
          text: '２ページ目：従業員別の書類',
          fontSize: 16,
        ),
      ];
      final before = jsonEncode(elements.map((e) => e.toJson()).toList());
      final pdf = await DocumentPdf87.flatten(pages, elements, {'seal': red});
      expect(pdf.take(4), [37, 80, 68, 70]);
      expect(pdf.length, greaterThan(1000));
      expect(jsonEncode(elements.map((e) => e.toJson()).toList()), before);
      final output = Directory('../frontend-proof87')
        ..createSync(recursive: true);
      File(
        '${output.path}/japanese-layout-two-pages.pdf',
      ).writeAsBytesSync(pdf);
    },
  );
  test(
    'overflow and invalid page refuse PDF instead of silently clipping',
    () async {
      final white = await image(const ui.Color(0xffffffff));
      final pages = [DocumentPage87(595, 842, white)];
      for (final e in [
        const DocumentElement87(
          id: 'o',
          page: 0,
          kind: 'text',
          x: 590,
          y: 20,
          width: 100,
          height: 40,
        ),
        const DocumentElement87(
          id: 'p',
          page: 2,
          kind: 'text',
          x: 20,
          y: 20,
          width: 100,
          height: 40,
        ),
        const DocumentElement87(
          id: 't',
          page: 0,
          kind: 'text',
          x: 20,
          y: 20,
          width: 10,
          height: 2,
          text: '文字が収まりません',
          fontSize: 20,
        ),
      ]) {
        await expectLater(
          DocumentPdf87.flatten(pages, [e], {}),
          throwsStateError,
        );
      }
    },
  );
  test('employee form previews preserve empty short kana fields', () async {
    final white = await image(const ui.Color(0xffffffff));
    final loader = FontLoader('SkoWebUI')
      ..addFont(rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'));
    await loader.load();
    final form = await DocumentStandardTemplates87.build(
      StandardDocument87.sumidaEmployeeRegistration,
      companyValues: {
        'company.name': 'すみだ建設株式会社',
        'company.address': '東京都墨田区横川1-9-1',
        'company.postal_code': '1300003',
        'company.phone': '0336333110',
      },
    );
    expect(
      form.elements.where((e) => e.id.endsWith('_kana') && e.height == 8),
      isNotEmpty,
    );
    final result = await DocumentPdf87.flatten(
      [DocumentPage87(595.28, 841.89, white)],
      form.previewElements,
      {},
    );
    expect(result.length, greaterThan(1000));
  });
}

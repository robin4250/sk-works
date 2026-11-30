import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import '../lib/features/document_scan/document_scan129.dart';
import '../lib/features/document_scan/document_rectify129.dart';
import '../lib/features/document_scan/receipt_thumbnail129.dart';
import '../lib/features/expenses/expense_receipt_amount_recognition.dart';

void main() {
  Uint8List paper() {
    final image = img.Image(width: 300, height: 400);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    img.fillRect(
      image,
      x1: 40,
      y1: 60,
      x2: 90,
      y2: 100,
      color: img.ColorRgb8(255, 0, 0),
    );
    return Uint8List.fromList(img.encodeJpg(image));
  }

  test(
    'perspective correction retains paper content and rejects crossed corners',
    () {
      final bytes = rectifyScan129({
        'bytes': paper(),
        'corners': [
          [0.0, 0.0],
          [1.0, 0.0],
          [1.0, 1.0],
          [0.0, 1.0],
        ],
      });
      final corrected = img.decodeImage(bytes)!;
      expect(corrected.width, 299);
      expect(corrected.height, 399);
      expect(corrected.getPixel(60, 80).r, greaterThan(220));
      expect(corrected.getPixel(60, 80).g, lessThan(40));
      expect(
        () => rectifyScan129({
          'bytes': paper(),
          'corners': [
            [0.0, 0.0],
            [1.0, 1.0],
            [1.0, 0.0],
            [0.0, 1.0],
          ],
        }),
        throwsFormatException,
      );
    },
  );
  test('thumbnail contains a small separate encoded image', () {
    final source = Uint8List.fromList(
      img.encodeJpg(img.Image(width: 1800, height: 2400)),
    );
    final thumb = receiptThumbnail129(source);
    final decoded = img.decodeImage(thumb)!;
    expect(decoded.width, lessThanOrEqualTo(480));
    expect(decoded.height, lessThanOrEqualTo(640));
    expect(thumb.length, lessThan(source.length ~/ 4));
  });
  test('multi-page scans produce PDFs and enforce capture limits', () async {
    final pdf = await DocumentScan129.createPdf([paper(), paper()]);
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
    expect(() => DocumentScan129.createPdf([]), throwsFormatException);
    expect(
      () => DocumentScan129.createPdf(List.generate(9, (_) => paper())),
      throwsFormatException,
    );
  });
  test('itemization excludes totals, card and contact information', () {
    final result = ExpenseReceiptAmountRecognition.parse(
      '養生テープ 600円\n手袋 400円\n合計 1000円\nTEL 0312345678\nカード番号 1234円',
    );
    expect(result.unambiguousTotal, 1000);
    expect(result.itemization, '養生テープ 600円\n手袋 400円');
  });
  testWidgets('receipt must be reviewed; cancel returns no scan', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('sko.document_scan129');
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.arguments, {'maxPages': 1});
      return [paper()];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    DocumentScan129? result;
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await DocumentScan129.capture(
                  context,
                  imageOnly: true,
                );
                finished = true;
              },
              child: const Text('scan'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
    expect(find.text('金額・内訳の確認へ'), findsOneWidget);
    expect(finished, false);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(finished, true);
    expect(result, isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  testWidgets('revoked access hides staged image and cannot accept', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('sko.document_scan129');
    messenger.setMockMethodCallHandler(channel, (_) async => [paper()]);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    var allowed = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => DocumentScan129.capture(
              context,
              imageOnly: true,
              isCurrent: () => allowed,
            ),
            child: const Text('scan'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
    allowed = false;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('金額・内訳の確認へ'), findsNothing);
    expect(find.byType(Image), findsNothing);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}

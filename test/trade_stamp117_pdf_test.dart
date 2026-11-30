import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/trade_document_form_draft.dart';
import 'package:sk_works/features/shared/trade_document_stamp117.dart';
import 'package:sk_works/features/shared/trade_document_output_layout.dart';
import 'trade_document_form_draft_test.dart' show formBody;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final kind in ['order', 'acceptance']) {
    for (final layout in TradeDocumentOutputLayout.values) {
      test(
        'manual warehouse stamp renders vector $kind / ${layout.name} without changing contract payload',
        () async {
          final payload = TradeDocumentFormDraft.fromPayload(
            formBody()..['kind'] = kind,
            allowAmountEditing: false,
            initializeDefaults: true,
            initializeExtendedFields: true,
          ).payload;
          final before = jsonEncode(payload);
          final reference = Platform.environment['STAMP117_PNG'];
          final png = reference != null ? File(reference).readAsBytesSync() : base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
          );
          final output = await renderTradeDocumentStamps117(payload, [
            TradeDocumentStamp117(
              assetId: 'test-stamp',
              png: png,
              x: 400,
              y: 160,
              side: 40,
            ),
          ], layout);
          expect(output.length, greaterThan(1000));
          expect(jsonEncode(payload), before);
          final dir = Directory('build/stamp117-pdf')
            ..createSync(recursive: true);
          File('${dir.path}/$kind-${layout.name}.pdf').writeAsBytesSync(output);
        },
      );
    }
  }
  test(
    'unknown or missing terms never receives a new contract version',
    () async {
      await expectLater(
        renderTradeDocumentStamps117(formBody()..remove('contract_terms'), [
          TradeDocumentStamp117(
            assetId: 'test-stamp',
            png: Uint8List.fromList([1]),
          ),
        ], TradeDocumentOutputLayout.a4TwoPages),
        throwsFormatException,
      );
    },
  );
}

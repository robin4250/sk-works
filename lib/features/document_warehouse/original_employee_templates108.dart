import 'dart:convert';
import 'package:flutter/services.dart';
import 'document_layout87.dart';

/// Clean transcriptions of the company's supplied originals, not adopted new
/// terms. Signature/seal/attachment slots remain separate from text fields.
class OriginalEmployeeTemplate108 {
  const OriginalEmployeeTemplate108(this.pdf, this.elements, this.metadata);
  final Uint8List pdf;
  final List<DocumentElement87> elements;
  final Map<String, dynamic> metadata;

  static Future<OriginalEmployeeTemplate108> load(int sequence) async {
    if (sequence < 2 || sequence > 9) {
      throw const FormatException('Unknown original employee form');
    }
    final stem =
        'assets/employee-forms/original-${sequence.toString().padLeft(2, '0')}-v2';
    final raw = await rootBundle.load('$stem.pdf');
    final metadata = Map<String, dynamic>.from(
      jsonDecode(await rootBundle.loadString('$stem.json')) as Map,
    );
    if (metadata['sequence'] != sequence || metadata['reviewed'] != false) {
      throw const FormatException('Unexpected original form metadata');
    }
    final elements = (metadata['fields'] as List)
        .map(
          (e) => DocumentElement87.parse(Map<String, dynamic>.from(e as Map)),
        )
        .toList(growable: false);
    if (elements.map((e) => e.id).toSet().length != elements.length) {
      throw const FormatException('Duplicate original input field');
    }
    return OriginalEmployeeTemplate108(
      raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
      List.unmodifiable(elements),
      Map.unmodifiable(metadata),
    );
  }
}

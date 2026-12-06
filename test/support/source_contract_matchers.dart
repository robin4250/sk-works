import 'package:flutter_test/flutter_test.dart';

// Dart format changes whitespace and optional trailing commas, not the ordered
// guards, callback calls or arguments that these source contracts verify.
String normalizedCode(String source) => source
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAll(RegExp(r',(?=[)\]}]|$)'), '')
    .replaceAll('"', "'");

Matcher code(String expected) => predicate<String>(
  (source) => normalizedCode(source).contains(normalizedCode(expected)),
  'contains the same code contract: $expected',
);

// A translated literal can use either valid Dart quotation style.
Matcher literal(String expected) => expected.contains("'")
    ? code("'$expected'")
    : anyOf(contains("'$expected'"), contains('"$expected"'));

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_standard_templates87.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final d in DocumentStandardTemplates87.definitions) {
    test(
      'standard ${d.kind.name} is blank, editable, correct page count and requires explicit actual values',
      () async {
        final result = await DocumentStandardTemplates87.build(d.kind);
        final pages = RegExp(
          r'/Type\s*/Page(?!s)',
        ).allMatches(utf8.decode(result.pdf, allowMalformed: true)).length;
        expect(
          pages,
          {'order', 'acknowledgement'}.contains(d.kind.name) ? 2 : 1,
        );
        expect(result.elements.every((e) => e.text.isEmpty), isTrue);
        expect(
          result.elements.where((e) => e.id.endsWith('-amount')),
          hasLength(1),
        );
        expect(
          result.elements.where((e) => e.id.startsWith('required-')),
          isNotEmpty,
        );
        for (final e in result.elements) {
          expect(e.x + e.width, lessThanOrEqualTo(595.28));
          expect(e.y + e.height, lessThanOrEqualTo(841.89));
          expect(e.page, lessThan(pages));
        }
        final out = Directory('../frontend-proof87/standard-forms')
          ..createSync(recursive: true);
        File('${out.path}/${d.kind.name}.pdf').writeAsBytesSync(result.pdf);
      },
    );
  }
  for (final d in DocumentStandardTemplates87.definitions) {
    test(
      'English standard ${d.kind.name} retains blank editable fields and page count',
      () async {
        final result = await DocumentStandardTemplates87.build(
          d.kind,
          english: true,
        );
        final pages = RegExp(
          r'/Type\s*/Page(?!s)',
        ).allMatches(utf8.decode(result.pdf, allowMalformed: true)).length;
        expect(
          pages,
          {'order', 'acknowledgement'}.contains(d.kind.name) ? 2 : 1,
        );
        expect(result.elements.every((e) => e.text.isEmpty), isTrue);
        final out = Directory('../frontend-proof87/standard-forms')
          ..createSync(recursive: true);
        File('${out.path}/${d.kind.name}-en.pdf').writeAsBytesSync(result.pdf);
      },
    );
  }
}

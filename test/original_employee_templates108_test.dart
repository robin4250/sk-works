import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_standard_templates87.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('originals remain separate from general templates', () {
    expect(DocumentStandardTemplates87.definitions, hasLength(4));
    expect(DocumentStandardTemplates87.sumidaOriginals108, hasLength(8));
  });
  for (final definition in DocumentStandardTemplates87.sumidaOriginals108) {
    test(
      '${definition.name} preserves original role slots, supplied defaults and unreviewed typed input',
      () async {
        final result = await DocumentStandardTemplates87.build(definition.kind);
        final metadata = result.metadata;
        expect(sha256.convert(result.pdf).toString(), metadata['pdf_sha256']);
        expect(utf8.decode(result.pdf.take(5).toList()), '%PDF-');
        expect(metadata['reviewed'], isFalse);
        expect((metadata['policy_draft'] as Map)['reviewed'], isFalse);
        expect(result.elements, isNotEmpty);
        expect(
          result.elements.every(
            (e) =>
                e.kind == 'text' &&
                e.text ==
                    ((metadata['fields'] as List).cast<Map>().singleWhere(
                          (raw) => raw['id'] == e.id,
                        )['text'] ??
                        ''),
          ),
          isTrue,
        );
        final slots = (metadata['input_slots'] as List).cast<Map>();
        final reserved = slots.where(
          (s) =>
              ['signature', 'seal', 'attachment'].contains(s['kind']) ||
              ['guarantor', 'guardian'].contains(s['owner']),
        );
        final approved = ((metadata['policy_draft'] as Map)['fields'] as List)
            .cast<Map>();
        for (final slot in reserved) {
          expect(
            approved.where(
              (e) => (e['key'] as String).endsWith('-${slot['key']}'),
            ),
            isEmpty,
          );
        }
        for (final e in result.elements) {
          expect(e.x + e.width, lessThanOrEqualTo(595.28));
          expect(e.y + e.height, lessThanOrEqualTo(841.90));
          expect(e.width, greaterThan(0));
          expect(e.height, greaterThan(0));
        }
      },
    );
  }
  test(
    'formal work rules gate stays closed and guarantor requires separate identity',
    () async {
      final rules = await DocumentStandardTemplates87.build(
        StandardDocument87.sumidaRulesConsent,
      );
      expect(rules.metadata['signing_blocked'], isTrue);
      expect(rules.metadata['requires_formal_work_rules'], isTrue);
      final guarantor = await DocumentStandardTemplates87.build(
        StandardDocument87.sumidaGuarantor,
      );
      expect(guarantor.metadata['signer_roles'], ['employee', 'guarantor']);
      expect(guarantor.metadata['guarantor_id_required'], isTrue);
      final bank = await DocumentStandardTemplates87.build(
        StandardDocument87.sumidaBankConsent,
      );
      expect(bank.elements.every((e) => e.text.isEmpty), isTrue);
      final age = await DocumentStandardTemplates87.build(
        StandardDocument87.sumidaAgeConsent,
      );
      expect(age.metadata['signer_roles'], ['employee', 'guardian']);
    },
  );
}

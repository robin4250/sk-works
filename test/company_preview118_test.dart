import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';
import 'package:sk_works/features/document_warehouse/document_standard_templates87.dart';
import 'package:sk_works/features/people/field_policy_editor105.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'registered company preview is separate from blank immutable source',
    () {
      final values = <String, String>{
        for (final key in registeredCompanyPreviewFields87) key: '登録値:$key',
        'worker.name': '別人',
        'company.representative_title': '未登録役職',
      };
      final elements = [
        for (final key in [
          ...registeredCompanyPreviewFields87,
          'worker.name',
          'company.representative_title',
        ])
          DocumentElement87(
            id: key,
            page: 0,
            kind: 'text',
            x: 1,
            y: 1,
            width: 100,
            height: 20,
            field: key,
            text: '',
            textAlign: 'right',
          ),
      ];
      final source = Uint8List.fromList([1, 2]);
      final result = StandardDocumentResult87(
        source,
        elements,
        companyValues: values,
      );
      values['company.name'] = '後から変更';
      expect(result.pdf, same(source));
      expect(result.elements.every((e) => e.text.isEmpty), isTrue);
      for (final e in result.previewElements) {
        expect(
          e.text,
          registeredCompanyPreviewFields87.contains(e.field)
              ? '登録値:${e.field}'
              : '',
        );
        expect(e.textAlign, 'right');
      }
      expect(result.metadata, isEmpty);
      final blank = StandardDocumentResult87(source, elements);
      expect(blank.previewElements.every((e) => e.text.isEmpty), isTrue);
    },
  );
  test(
    'generic forms preview current company without writing values into source',
    () async {
      for (final definition in DocumentStandardTemplates87.definitions) {
        final form = await DocumentStandardTemplates87.build(
          definition.kind,
          companyValues: {
            'company.name': '動作確認株式会社',
            'company.address': '動作確認住所',
            'company.phone': '000-0000-0000',
          },
        );
        expect(form.pdf.length, greaterThan(1000));
        expect(form.elements.every((e) => e.text.isEmpty), isTrue);
        expect(
          form.previewElements
              .where((e) => e.field == 'company.name')
              .single
              .text,
          '動作確認株式会社',
        );
      }
    },
  );
  test(
    'canonical company sources are company-owned and unknown title is not autofill',
    () {
      for (final key in registeredCompanyPreviewFields87) {
        final policy = RequiredFieldPolicy105([
          {'id': 'slot', 'kind': 'text', 'field': key, 'text': ''},
        ], null);
        policy.toggle(policy.slots.single, true);
        expect(policy.selected['slot']!['owner'], 'company');
        expect(policy.selected['slot']!['autofill_source'], key);
        expect(policy.validate(), isNull);
        policy.change(policy.selected['slot']!, 'owner', 'employee');
        expect(policy.validate(), isNotNull);
      }
      expect(
        RequiredFieldPolicy105.sources.containsKey(
          'company.representative_title',
        ),
        isFalse,
      );
    },
  );
  test(
    'all employee v2 forms load blank company markers and preserve right alignment',
    () async {
      for (final kind in [
        StandardDocument87.sumidaEmploymentStandard,
        StandardDocument87.sumidaEmployment35,
        ...DocumentStandardTemplates87.sumidaOriginals108.map((d) => d.kind),
      ]) {
        final form = await DocumentStandardTemplates87.build(
          kind,
          companyValues: {
            'company.name': '動作確認株式会社',
            'company.representative_name': '確認 太郎',
          },
        );
        final company = form.elements.where(
          (e) => registeredCompanyPreviewFields87.contains(e.field),
        );
        expect(company, isNotEmpty, reason: kind.name);
        expect(company.every((e) => e.text.isEmpty), isTrue, reason: kind.name);
        expect(
          form.previewElements
              .where((e) => e.field == 'company.name')
              .every((e) => e.text == '動作確認株式会社'),
          isTrue,
        );
        if (kind == StandardDocument87.sumidaEmployment35) {
          expect(company.every((e) => e.textAlign == 'left'), isTrue);
          expect(
            form.elements.firstWhere((e) => e.field == 'worker.name').textAlign,
            'left',
          );
          expect(
            company.any((e) => e.field == 'company.representative_name'),
            isTrue,
          );
        }
      }
    },
  );
  test(
    'warehouse layouts retain editable hiring defaults, sex choice and pending rules',
    () async {
      final hiring = await DocumentStandardTemplates87.build(
        StandardDocument87.sumidaHiringNotice,
      );
      final policy = RequiredFieldPolicy105([
        for (final e in hiring.elements) e.toJson(),
      ], null);
      final job = policy.slots.firstWhere(
        (e) => e['id'] == 'original09-job_type',
      );
      policy.toggle(job, true);
      final field = policy.selected['original09-job_type']!;
      expect(field['owner'], 'company');
      expect(field['company_value'], '鳶工');
      policy.change(field, 'company_value', '会社が変更した職種');
      expect(field['company_value'], '会社が変更した職種');
      final employee = await DocumentStandardTemplates87.build(
        StandardDocument87.sumidaEmployeeRegistration,
      );
      final sexPolicy = RequiredFieldPolicy105([
        for (final e in employee.elements) e.toJson(),
      ], null);
      final sex = sexPolicy.initialField(
        sexPolicy.slots.firstWhere((e) => e['id'] == 'original07-sex'),
      );
      expect(sex['kind'], 'choice');
      expect(sex['options'], ['男', '女']);
      final rules = await DocumentStandardTemplates87.build(
        StandardDocument87.sumidaRulesConsent,
      );
      final rulesPolicy = RequiredFieldPolicy105([
        for (final e in rules.elements) e.toJson(),
      ], null);
      expect(rulesPolicy.validate(), contains('正式な就業規則本文'));
    },
  );
}

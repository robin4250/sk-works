import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/field_policy_editor105.dart';

List<Map<String, dynamic>> layout() => [
  {'id': 'name', 'kind': 'text', 'page': 1, 'text': '', 'field': 'worker.name'},
  {
    'id': 'company',
    'kind': 'text',
    'page': 1,
    'text': '',
    'field': 'company.name',
  },
  {'id': 'clause', 'kind': 'text', 'page': 1, 'text': '会社の契約条件'},
  {'id': 'seal', 'kind': 'stamp', 'page': 1},
];

void main() {
  test(
    'only explicitly chosen text slots become inputs and warehouse text is untouched',
    () {
      final original = layout();
      final p = RequiredFieldPolicy105(original, null);
      expect(p.slots.length, 3);
      expect(p.toJson()['fields'], isEmpty);
      p.toggle(p.slots.first, true);
      expect((p.toJson()['fields'] as List).single['key'], 'name');
      expect(original[2]['text'], '会社の契約条件');
      expect(p.toJson()['signer_roles'], ['employee']);
      expect(p.reviewed, isFalse);
    },
  );

  test('editing a reviewed field requires explicit confirmation again', () {
    final p = RequiredFieldPolicy105(layout(), {
      'reviewed': true,
      'fields': [
        {
          'key': 'name',
          'label': '氏名',
          'owner': 'employee',
          'kind': 'text',
          'required': true,
          'autofill_source': 'worker.name',
        },
      ],
    });
    expect(p.reviewed, isTrue);
    p.change(p.selected['name']!, 'required', false);
    expect(p.reviewed, isFalse);
    expect(p.toJson()['fields'], hasLength(1));
  });

  test('company mappings cannot be delegated to employees', () {
    final p = RequiredFieldPolicy105(layout(), null);
    p.toggle(p.slots[1], true);
    expect(p.selected['company']!['owner'], 'company');
    p.change(p.selected['company']!, 'owner', 'employee');
    expect(p.validate(), contains('会社情報'));
    p.toggle(p.slots.first, true);
    p.change(p.selected['name']!, 'autofill_source', 'company.address');
    expect(p.selected['name']!['owner'], 'company');
  });

  test('choice lists and unsupported source data are rejected', () {
    final p = RequiredFieldPolicy105(layout(), null);
    p.toggle(p.slots.first, true);
    final f = p.selected['name']!;
    p.change(f, 'kind', 'choice');
    p.change(f, 'options', ['同じ', '同じ']);
    expect(p.validate(), contains('選択肢'));
    p.change(f, 'options', ['有', '無']);
    expect(p.validate(), isNull);
    p.change(f, 'autofill_source', 'other_worker.name');
    expect(p.validate(), contains('自動入力元'));
  });

  test(
    'guarantor selection requires independent ID and clears confirmation',
    () {
      final p = RequiredFieldPolicy105(layout(), null)..reviewed = true;
      p.setSignerRole('guarantor', true);
      expect(p.reviewed, isFalse);
      expect(p.toJson()['signer_roles'], ['employee', 'guarantor']);
      expect(p.toJson()['guarantor_id_required'], isTrue);
      p.setSignerRole('guarantor', false);
      expect(p.toJson()['guarantor_id_required'], isFalse);
    },
  );

  test(
    'guardian ID choice defaults on for new role and preserves an explicit existing choice',
    () {
      final p = RequiredFieldPolicy105(layout(), null);
      p.setSignerRole('guardian', true);
      expect(p.toJson()['guardian_id_required'], isTrue);
      p.reviewed = true;
      p.setGuardianIdRequired(false);
      expect(p.reviewed, isFalse);
      final saved = p.toJson();
      final restored = RequiredFieldPolicy105(layout(), saved);
      expect(restored.guardianIdRequired, isFalse);
      restored.setSignerRole('guardian', false);
      restored.setSignerRole('guardian', true);
      expect(restored.toJson()['guardian_id_required'], isFalse);
      final original08 = RequiredFieldPolicy105(layout(), {
        ...saved,
        'guardian_id_required': true,
      });
      expect(original08.toJson()['guardian_id_required'], isTrue);
    },
  );

  test(
    'independent signature and seal markers never become employee input slots',
    () {
      final p = RequiredFieldPolicy105([
        ...layout(),
        {
          'id': 'guarantor-ink',
          'kind': 'text',
          'page': 1,
          'field': 'guarantor.signature',
        },
        {
          'id': 'guardian-name',
          'kind': 'text',
          'page': 1,
          'field': 'guardian.name',
        },
        {
          'id': 'company-seal',
          'kind': 'text',
          'page': 1,
          'field': 'company.seal',
        },
      ], null);
      expect(p.slots.map((e) => e['id']), ['name', 'company', 'clause']);
    },
  );

  test('system applicability markers are never input fields', () {
    final p = RequiredFieldPolicy105([
      ...layout(),
      {'id': 'age-marker', 'kind': 'text', 'page': 1, 'field': 'system.age_consent_18_19'},
    ], null);
    expect(p.slots.map((e) => e['id']), ['name', 'company', 'clause']);
  });

  test('policy cannot refer to a stamp or an absent layout slot', () {
    expect(
      () => RequiredFieldPolicy105(layout(), {
        'fields': [
          {'key': 'seal'},
        ],
      }),
      throwsFormatException,
    );
  });

  testWidgets(
    'editor returns reviewed chosen fields and signer roles without changing clauses',
    (t) async {
      await t.binding.setSurfaceSize(const Size(1024, 1366));
      addTearDown(() => t.binding.setSurfaceSize(null));
      Map<String, dynamic>? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  result = await Navigator.of(context)
                      .push<Map<String, dynamic>>(
                        MaterialPageRoute(
                          builder: (_) => FieldPolicyEditor105(
                            name: '確認用書式',
                            version: 2,
                            layout: layout(),
                          ),
                        ),
                      );
                },
                child: const Text('開く'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('開く'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('policy-enable105-name')));
      await t.pumpAndSettle();
      await t.ensureVisible(
        find.byKey(const ValueKey('policy-signer105-guarantor')),
      );
      await t.tap(find.byKey(const ValueKey('policy-signer105-guarantor')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('policy-reviewed105')));
      await t.tap(find.byKey(const ValueKey('policy-reviewed105')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('この入力欄設定を使う'));
      await t.tap(find.text('この入力欄設定を使う'));
      await t.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!['reviewed'], isTrue);
      expect((result!['fields'] as List).single['key'], 'name');
      expect(result!['signer_roles'], ['employee', 'guarantor']);
      expect(result!['guarantor_id_required'], isTrue);
      expect(
        (result!['fields'] as List).any((e) => e['key'] == 'clause'),
        isFalse,
      );
    },
  );
}

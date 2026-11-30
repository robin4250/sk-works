import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/shared/document_creation_new_company115.dart';
import 'package:sk_works/features/shared/document_creation_party_page86.dart';
import 'package:sk_works/features/shared/trade_document_form_geometry.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  setUp(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );
  testWidgets(
    'new contact returns document-only data, without registering a company',
    (t) async {
      Map<String, String>? result;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await enterDocumentCompany115(
                  context,
                  requireScope: () {},
                );
              },
              child: const Text('start'),
            ),
          ),
        ),
      );
      await t.tap(find.text('start'));
      await t.pumpAndSettle();
      expect(find.textContaining('会社登録は行わず'), findsOneWidget);
      await t.tap(find.text('書類作成へ'));
      await t.pump();
      expect(find.text('会社名を入力してください。'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await t.enterText(fields.at(0), ' 新規会社 ');
      await t.enterText(fields.at(1), '東京都1');
      await t.enterText(fields.at(2), '代表者');
      await t.tap(find.text('書類作成へ'));
      await t.pumpAndSettle();
      expect(result, {
        'name': '新規会社',
        'address': '東京都1',
        'representative_name': '代表者',
      });
    },
  );
  testWidgets('revoked scope never returns document contact', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: DocumentCreationNewCompanyPage115(
          requireScope: () {
            throw StateError('revoked');
          },
        ),
      ),
    );
    await t.enterText(find.byType(TextFormField).at(0), '会社');
    await t.enterText(find.byType(TextFormField).at(1), '東京都1');
    await t.enterText(find.byType(TextFormField).at(2), '代表者');
    await t.tap(find.text('書類作成へ'));
    await t.pumpAndSettle();
    expect(find.textContaining('権限・ログイン状態が変わりました'), findsOneWidget);
  });
  testWidgets(
    'empty selector supports entering a new company; revoked scope does not start creation',
    (t) async {
      var calls = 0, valid = true;
      final scope = ValueNotifier<int>(0);
      await t.pumpWidget(
        MaterialApp(
          home: DocumentCreationPartyPage86<String>(
            documentTitle: '請書',
            choices: const [],
            scopeChanges: scope,
            requireScope: () {
              if (!valid) throw StateError('revoked');
            },
            onCreateNewCompany: () async {
              calls++;
              return null;
            },
          ),
        ),
      );
      await t.tap(find.byKey(const Key('document-new-company')));
      await t.pumpAndSettle();
      expect(calls, 1);
      valid = false;
      scope.value++;
      await t.pump();
      expect(
        t
            .widget<OutlinedButton>(
              find.byKey(const Key('document-new-company')),
            )
            .onPressed,
        isNull,
      );
      await t.pumpWidget(const SizedBox());
      scope.dispose();
    },
  );
  test(
    'both unit columns fit horizontal two-character labels with padding',
    () {
      for (final kind in ['order', 'acceptance']) {
        final cols = (tradeDocumentFormGeometry[kind]!['grid_columns'] as List)
            .cast<num>();
        expect(cols[3] - cols[2], greaterThan(31));
        expect(cols[2] - cols[1], greaterThan(40));
        expect(cols.last, closeTo(561.2755905511812, .001));
      }
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/shared/document_creation_party_page86.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  setUp(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );
  testWidgets(
    'full-page company search returns only the caller-provided selected value',
    (tester) async {
      int? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<int>(
                    MaterialPageRoute(
                      builder: (_) => const DocumentCreationPartyPage86<int>(
                        documentTitle: '注文書',
                        choices: [
                          DocumentCreationPartyChoice86(
                            id: 'a',
                            name: 'Alpha company',
                            value: 1,
                          ),
                          DocumentCreationPartyChoice86(
                            id: 'b',
                            name: 'Beta company',
                            value: 2,
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Alpha company'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'beta');
      await tester.pump();
      expect(find.text('Alpha company'), findsNothing);
      expect(find.text('Beta company'), findsOneWidget);
      await tester.tap(find.text('Beta company'));
      await tester.pumpAndSettle();
      expect(result, 2);
      expect(find.text('Start'), findsOneWidget);
    },
  );
  testWidgets('back returns no selection and no generation action', (
    tester,
  ) async {
    var completed = false;
    int? result = 999;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<int>(
                  MaterialPageRoute(
                    builder: (_) => const DocumentCreationPartyPage86<int>(
                      documentTitle: '請書',
                      choices: [],
                    ),
                  ),
                );
                completed = true;
              },
              child: const Text('Start'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('選択できる登録会社がありません。'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(result, isNull);
  });
  testWidgets(
    'scope loss hides choices and cannot revive the same page after sign-in changes',
    (tester) async {
      final changes = ValueNotifier<bool>(true);
      void requireScope() {
        if (!changes.value) throw StateError('scope changed');
      }

      await tester.pumpWidget(
        MaterialApp(
          home: DocumentCreationPartyPage86<int>(
            documentTitle: '注文書',
            choices: const [
              DocumentCreationPartyChoice86(
                id: 'a',
                name: 'Authorized company',
                value: 1,
              ),
            ],
            scopeChanges: changes,
            requireScope: requireScope,
          ),
        ),
      );
      expect(find.text('Authorized company'), findsOneWidget);
      changes.value = false;
      await tester.pump();
      expect(find.text('Authorized company'), findsNothing);
      expect(find.text('権限・ログイン状態が変わりました。戻って開き直してください。'), findsOneWidget);
      changes.value = true;
      await tester.pump();
      expect(find.text('Authorized company'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      changes.dispose();
    },
  );
}

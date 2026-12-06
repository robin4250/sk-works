import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/support/support_alias_dialog144.dart';

void main() {
  testWidgets('private alias editor keeps the issuer name visible and survives dismissal', (tester) async {
    String? saved;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => TextButton(
      onPressed: () async {
        await showDialog<bool>(context: context, builder: (_) => SupportAliasDialog144(issuedName: 'サポートID（仮名）', alias: null, onSave: (value) async { saved = value; }));
      }, child: const Text('開く'),
    ))));
    await tester.tap(find.text('開く'));
    await tester.pumpAndSettle();
    expect(find.textContaining('サポートID（仮名）'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '田中先生');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(saved, '田中先生');
    expect(tester.takeException(), isNull);
  });
}

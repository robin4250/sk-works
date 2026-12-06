import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/widgets/task_page.dart';
import 'package:sk_works/features/expenses/expense_claim.dart';
import 'package:sk_works/features/expenses/expense_edit_dialog.dart';
import 'package:sk_works/features/expenses/expense_review_history_dialog.dart';
import 'package:sk_works/features/expenses/expense_submission_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/core/language_pack.dart';
import 'package:sk_works/international/languages/en/english_language_pack.dart';

ExpenseClaim _claim() => ExpenseClaim(
  id: 'claim',
  companyId: 'company',
  applicantId: 'worker',
  applicantName: '本人',
  incurredOn: DateTime(2026, 9, 30),
  submittedAt: DateTime.utc(2026, 9, 30, 15),
  description: '元の交通費',
  amountYen: 1234,
  approval: ExpenseApproval.pending,
  allocation: ExpenseAllocation(ExpenseCategory.unallocated),
);
Widget _host(Future<void> Function(BuildContext) open) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: const TextScaler.linear(1.4)),
    child: child!,
  ),
  home: Builder(
    builder: (context) => Scaffold(
      body: TextButton(
        onPressed: () => open(context),
        child: const Text('Open'),
      ),
    ),
  ),
);
void main() {
  testWidgets(
    'full-page edit back cancels without submission; explicit save preserves person company date amount',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      ExpenseSubmission? result;
      var returns = 0;
      await t.pumpWidget(
        _host((context) async {
          result = await showTaskPage<ExpenseSubmission>(
            context: context,
            builder: (_) => ExpenseEditDialog(claim: _claim(), actor: 'actor'),
          );
          returns++;
        }),
      );
      Future<void> open() async {
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
      }

      await open();
      expect(find.byType(Scaffold, skipOffstage: false), findsNWidgets(2));
      await t.enterText(find.byType(TextField).first, '編集途中');
      await t.tap(find.byType(BackButtonIcon));
      await t.pumpAndSettle();
      expect(result, isNull);
      expect(returns, 1);
      await open();
      expect(
        t.widget<TextField>(find.byType(TextField).first).controller!.text,
        '元の交通費',
      );
      await t.enterText(find.byType(TextField).first, '変更後の交通費');
      await t.enterText(find.byType(TextField).last, '2345');
      await t.tap(find.text('変更して再申請'));
      await t.pumpAndSettle();
      expect(result!.actor, 'actor');
      expect(result!.company, 'company');
      expect(result!.worker, 'worker');
      expect(result!.date, '2026-09-30');
      expect(result!.description, '変更後の交通費');
      expect(result!.amount, 2345);
      expect(returns, 2);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'long English history remains scrollable; back returns without writes',
    (t) async {
      final old = SkoLanguageController.pack.value;
      SkoLanguageController.pack.value = LanguagePack(
        languageCode: 'en',
        fallbackLanguageCode: 'ja',
        strings: {
          ...englishLanguagePack.strings,
          ...Map<String, String>.from(
            jsonDecode(
                  File(
                    'test/fixtures/contract_settlement83/expense-translations83.json',
                  ).readAsStringSync(),
                )
                as Map,
          ),
        },
      );
      addTearDown(() => SkoLanguageController.pack.value = old);
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final events = List.generate(
        25,
        (i) => <String, dynamic>{
          'occurred_at': '2026-10-01T00:00:00Z',
          'command': {'action': 'edit'},
          'result': {
            'description': 'Trip $i',
            'amount_yen': 100 + i,
            'reviewed_by_name': 'Reviewer',
            'before_row': {'description': 'Before $i', 'amount_yen': 100},
            'review_memo': 'Memo $i',
          },
        },
      );
      var closed = false;
      await t.pumpWidget(
        _host((context) async {
          await showTaskPage<void>(
            context: context,
            builder: (_) => ExpenseReviewHistoryDialog(events: events),
          );
          closed = true;
        }),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      expect(find.byType(Scaffold, skipOffstage: false), findsNWidgets(2));
      expect(find.textContaining('Details edited'), findsWidgets);
      await t.scrollUntilVisible(
        find.textContaining('After: Trip 24'),
        500,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.textContaining('After: Trip 24'), findsOneWidget);
      await t.tap(find.byType(BackButtonIcon));
      await t.pumpAndSettle();
      expect(closed, isTrue);
      expect(t.takeException(), isNull);
    },
  );
}

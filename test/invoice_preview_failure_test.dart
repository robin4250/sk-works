import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/invoices/invoice_preview_failure.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  test('only known expense and version conflicts request a fresh source', () {
    expect(
      invoiceExpenseSourceChanged(
        const PostgrestException(
          message: 'Expense document changed; reload',
          code: 'PT409',
        ),
      ),
      isTrue,
    );
    expect(
      invoiceExpenseSourceChanged(StateError('帳票の版・利用月が変わりました。再読み込みしてください。')),
      isTrue,
    );
    expect(
      invoiceExpenseSourceChanged(
        const PostgrestException(message: 'Different conflict', code: 'PT409'),
      ),
      isFalse,
    );
    expect(
      invoiceExpenseSourceChanged(
        const PostgrestException(
          message: 'Expense document changed; reload',
          code: '42501',
        ),
      ),
      isFalse,
    );
  });
  testWidgets(
    'expense change returns to fresh list without retrying stale PDF',
    (tester) async {
      var reloads = 0, retries = 0;
      const error = PostgrestException(
        message: 'Expense document changed; reload',
        code: 'PT409',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InvoicePreviewFailure(
              title: '請求書プレビューを生成できませんでした',
              message: error.toString(),
              error: error,
              onRetry: () {
                retries++;
              },
              onReloadSource: () {
                reloads++;
              },
            ),
          ),
        ),
      );
      expect(find.textContaining('PostgrestException'), findsNothing);
      expect(find.text('請求書を再読み込みしてください'), findsOneWidget);
      expect(reloads, 0);
      expect(retries, 0);
      await tester.tap(find.byType(FilledButton));
      expect(reloads, 1);
      expect(retries, 0);
    },
  );
  testWidgets('expense reload guidance is translated on a narrow screen', (
    tester,
  ) async {
    final previous = SkoLanguageController.pack.value;
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    addTearDown(() => SkoLanguageController.pack.value = previous);
    tester.view.physicalSize = const Size(320, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const error = PostgrestException(
      message: 'Expense document changed; reload',
      code: 'PT409',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InvoicePreviewFailure(
            title: '請求書プレビューを生成できませんでした',
            message: error.toString(),
            error: error,
            onRetry: () {},
            onReloadSource: () {},
          ),
        ),
      ),
    );
    expect(find.text('Reload the invoice'), findsOneWidget);
    expect(find.text('Return to list and reload'), findsOneWidget);
    expect(find.textContaining('PostgrestException'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('short screen and enlarged text expose retry without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 180);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: InvoicePreviewFailure(
              title: 'PDFを表示できませんでした',
              message: 'PDFの画面表示に時間がかかっています。再試行してください。',
              onRetry: () {
                retries++;
              },
              pdfReady: true,
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    expect(retries, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('English error instructions use common language pack', (
    tester,
  ) async {
    final previous = SkoLanguageController.pack.value;
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    addTearDown(() {
      SkoLanguageController.pack.value = previous;
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InvoicePreviewFailure(
            title: 'PDFを表示できませんでした',
            message: 'Native raster unavailable',
            onRetry: () {},
            pdfReady: true,
          ),
        ),
      ),
    );
    expect(find.text('The PDF could not be displayed'), findsOneWidget);
    expect(find.textContaining('same PDF'), findsOneWidget);
    expect(find.text('再試行'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

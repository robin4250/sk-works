import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/domain/invoice_engine.dart';
import 'package:sk_works/features/invoices/invoice_cloud_page.dart';
import 'package:sk_works/features/invoices/invoice_cloud_repository.dart';
import 'package:sk_works/widgets/collapsible_controls133.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

class _Repository extends InvoiceCloudRepository {
  _Repository(super.client) : super.forTesting();
  int reads = 0;
  @override
  Future<void> refreshSignedCheckoutInvoices() async {}
  @override
  Future<bool> canManageFinancials() async => true;
  @override
  Future<List<InvoiceCalculationResult>> loadAll() async {
    reads++;
    final now = DateTime.now();
    return [
      for (var i = 0; i < 16; i++)
        InvoiceCalculationResult(
          customerId: 'Client $i',
          billingPeriod: '${now.year}/${now.month}',
          detailMode: InvoiceDetailMode.consolidatedOnly,
          siteCalculations: const [],
          taxRateBps: 1000,
        ),
    ];
  }
}

void main() {
  late SupabaseClient client;
  setUp(() {
    client = SupabaseClient(
      'https://example.test',
      'test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDown(() async => client.dispose());
  for (final language in ['ja', 'en']) {
    testWidgets(
      '$language invoice list starts compact and expanded filters scroll away',
      (t) async {
        final before = SkoLanguageController.pack.value;
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        addTearDown(() => SkoLanguageController.pack.value = before);
        await t.binding.setSurfaceSize(const Size(320, 568));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final repository = _Repository(client);
        await t.pumpWidget(
          MaterialApp(home: InvoiceCloudPage(repository: repository)),
        );
        await t.pumpAndSettle();
        expect(
          t
              .widget<CollapsibleControls133>(
                find.byType(CollapsibleControls133),
              )
              .initiallyExpanded,
          isFalse,
        );
        expect(find.text('Client 0').hitTestable(), findsOneWidget);
        expect(find.byIcon(Icons.chevron_left).hitTestable(), findsOneWidget);
        await t.tap(find.byIcon(Icons.chevron_left));
        await t.pumpAndSettle();
        expect(
          find.text(
            language == 'ja'
                ? 'この期間の請求書はありません'
                : 'No invoices for this period.',
          ),
          findsOneWidget,
        );
        await t.tap(find.byIcon(Icons.chevron_right));
        await t.pumpAndSettle();
        await t.tap(
          find.text(language == 'ja' ? '表示・検索' : 'Display and search'),
        );
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.text('Client 15'),
          250,
          scrollable: find
              .descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(Scrollable),
              )
              .first,
          maxScrolls: 100,
        );
        expect(find.text('Client 15').hitTestable(), findsOneWidget);
        expect(find.byType(CollapsibleControls133).hitTestable(), findsNothing);
        expect(repository.reads, 1);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}

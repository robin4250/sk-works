import 'dart:io';
import 'support/source_contract_matchers.dart' as source_match;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/home_action_order_policy.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/features/home/home_attention_repository.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/home/invoice_payments_access.dart';
import 'package:sk_works/features/home/invoice_payments_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

HomeIdentity identity(
  String role, {
  bool invoices = false,
  bool card = false,
  String? companyId = 'company-a',
}) => HomeIdentity(
  role: role,
  companyName: 'Fixture company',
  displayName: 'Fixture user',
  companyId: companyId,
  permissions: {
    'can_view_invoices': invoices,
    'can_view_card_invoice_payments': card,
  },
);

void main() {
  test('both destinations follow the selected company card and module', () {
    Set<String> allowed(
      String role, {
      bool oldInvoice = false,
      bool card = false,
      bool module = true,
      String? company = 'company-a',
    }) => invoicePaymentsChildKeys(
      identity(role, invoices: oldInvoice, card: card, companyId: company),
      invoicesModuleEnabled: module,
    );
    for (final role in ['owner', 'admin']) {
      expect(allowed(role), invoicePaymentsLegacyKeys);
      expect(allowed(role, module: false), isEmpty);
      expect(allowed(role, company: null), isEmpty);
    }
    for (final role in ['manager', 'viewer', 'worker']) {
      expect(allowed(role, oldInvoice: true), isEmpty);
      expect(allowed(role, card: true), invoicePaymentsLegacyKeys);
      expect(allowed(role, card: true, module: false), isEmpty);
      expect(allowed(role, card: true, company: null), isEmpty);
    }
  });

  test(
    'old saved cards merge at their first position without moving other cards',
    () {
      const saved = [
        'help',
        'payment_certificates',
        'settings',
        'invoices',
        'profile',
      ];
      expect(migrateInvoicePaymentsOrder(saved), [
        'help',
        'invoice_payments',
        'settings',
        'profile',
      ]);
      expect(
        normalizeHomeActionOrder(saved, [
          'settings',
          'help',
          'invoice_payments',
          'profile',
        ]),
        ['help', 'invoice_payments', 'settings', 'profile'],
      );
      expect(migrateInvoicePaymentsOrder(['invoice_payments', ...saved]), [
        'invoice_payments',
        'help',
        'settings',
        'profile',
      ]);
      expect(
        migrateInvoicePaymentsOrder(migrateInvoicePaymentsOrder(saved)),
        migrateInvoicePaymentsOrder(saved),
      );
    },
  );

  test('initial order has one combined card at the old invoice position', () {
    expect(
      defaultHomeMenuActionOrder.where(
        (k) => invoicePaymentsLegacyKeys.contains(k),
      ),
      isEmpty,
    );
    final result = effectiveHomeMenuActionOrder([], [
      'payroll_review',
      'invoice_payments',
      'payroll_adjustments',
    ]);
    expect(result, [
      'payroll_review',
      'invoice_payments',
      'payroll_adjustments',
    ]);
  });

  test(
    'hide only when both old cards were hidden, retaining all legacy settings',
    () {
      expect(migrateInvoicePaymentsHidden({'invoices'}), {'invoices'});
      expect(migrateInvoicePaymentsHidden({'payment_certificates'}), {
        'payment_certificates',
      });
      expect(
        migrateInvoicePaymentsHidden({
          'invoices',
          'payment_certificates',
          'help',
        }),
        {'invoices', 'payment_certificates', 'invoice_payments', 'help'},
      );
      expect(migrateInvoicePaymentsHidden({'invoice_payments'}), {
        'invoice_payments',
      });
    },
  );

  test(
    'one-time migration preserves explicit new preferences and protected destinations',
    () {
      final source = File('lib/app_v2.dart').readAsStringSync();
      expect(
        source,
        source_match.code(
          "if (!(prefs.getBool('sko_invoice_payments_layout_v1') ?? false))",
        ),
      );
      expect(
        source,
        source_match.code(
          "prefs.setStringList('sko_home_action_order_before_invoice_payments', originalOrder)",
        ),
      );
      expect(
        source,
        source_match.code(
          "prefs.setBool('sko_invoice_payments_layout_v1', true)",
        ),
      );
      expect(
        source,
        source_match.code(
          'if (!mounted || !_invoicePaymentsChildKeys.contains(childKey)) { return; }',
        ),
      );
      expect(source, source_match.code('await _openHomeAction(childKey);'));
      expect(
        source,
        source_match.code('!_invoicePaymentsChildKeys.contains(key)) {'),
      );
      expect(
        source,
        source_match.code("'invoices': 'can_view_card_invoice_payments'"),
      );
      expect(
        source,
        source_match.code(
          "case 'payment_certificates':\n        if (!_invoicePaymentsChildKeys.contains('payment_certificates')) { return; }\n        page = SecondaryProtectedPage(",
        ),
      );
      expect(
        source,
        source_match.code(
          "title: '請求書',\n          child: InvoiceCloudPage(companyId: legacyOwnerCard ? null : _identity.companyId)",
        ),
      );
      expect(source, source_match.code("'invoice_payments',"));
    },
  );

  for (final language in ['ja', 'en']) {
    for (final keys in <Set<String>>[
      {'invoices'},
      {'payment_certificates'},
      {'invoices', 'payment_certificates'},
      {},
    ]) {
      testWidgets(
        '$language 320px picker only exposes authorized destinations $keys',
        (tester) async {
          final original = SkoLanguageController.pack.value;
          addTearDown(() => SkoLanguageController.pack.value = original);
          SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
            language,
          );
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final opened = <String>[];
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: child!,
              ),
              home: InvoicePaymentsPage(
                availableKeys: keys,
                onOpen: (key) async => opened.add(key),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(language == 'en' ? 'Invoices & payments' : '請求・支払'),
            findsOneWidget,
          );
          for (final entry in {
            'invoices': '請求書',
            'payment_certificates': '支払証明書',
          }.entries) {
            final button = find.widgetWithText(
              ListTile,
              SkoLanguageController.tr(entry.value),
            );
            expect(
              button,
              keys.contains(entry.key) ? findsOneWidget : findsNothing,
            );
            if (keys.contains(entry.key)) await tester.tap(button);
          }
          expect(opened.toSet(), keys);
          expect(opened.length, keys.length);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'combined sub-administrator home card retains the double border',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FriendlyHomeContent(
              identity: identity('owner'),
              requiredDocumentAttention: const RequiredDocumentAttention(
                missingCount: 0,
                missingNames: [],
                needsLicense: false,
                needsQualification: false,
              ),
              moduleEnabled: (_) => true,
              shortcuts: const [
                HomeShortcut(
                  'invoice_payments',
                  '請求・支払',
                  Icons.receipt_long_outlined,
                  access: HomeShortcutAccess.subAdmin,
                ),
              ],
              visibleHomeKeys: const {'invoice_payments'},
              actionOrder: const ['invoice_payments'],
              showAttendanceReport: false,
              showTodayAttendance: false,
              showWeatherForecast: false,
              showTrafficGuidance: false,
              onOpen: (_) async {},
              onRefresh: () async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final containers = tester.widgetList<Container>(
        find.ancestor(of: find.text('請求・支払'), matching: find.byType(Container)),
      );
      final borders = containers
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .map((d) => d.border)
          .whereType<Border>()
          .toList();
      expect(borders.where((b) => b.top.width == 1.8).length, 2);
      expect(tester.takeException(), isNull);
    },
  );
}

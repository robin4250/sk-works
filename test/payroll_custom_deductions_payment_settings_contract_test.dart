import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

String read(String path) => File(path).readAsStringSync();

// Formatting may split translated widget arguments across lines.
Matcher containsUi(String expected) => predicate<String>(
  (source) => source
      .replaceAll(RegExp(r'\s+'), '')
      .contains(expected.replaceAll(RegExp(r'\s+'), '')),
  'contains translated UI contract: $expected',
);

void main() {
  test(
    'individual payroll settings support unlimited named earnings and deductions',
    () {
      final page = read(
        'lib/features/payroll/individual_payroll_settings_page.dart',
      );
      final migration = read(
        'supabase/migrations/20261006142713_payroll_custom_deductions.sql',
      );

      expect(page, contains('bottomNavigationBar:'));
      expect(page, containsUi("label: Text(SkoLanguageController.tr('追加'))"));
      expect(
        page,
        containsUi("_showDeductions ? _customDeductions : _customEarnings,"),
      );
      expect(page, contains("values['custom_earnings'] = customEarnings"));
      expect(page, contains("values['custom_deductions'] = customDeductions"));
      expect(page, contains("sectionName: '支給'"));
      expect(page, contains("sectionName: '控除'"));
      expect(migration, contains('custom_deductions jsonb'));
      expect(migration, contains('payroll_custom_deductions_guard'));
    },
  );

  test('payroll PDF renders configured and payroll-adjustment deductions', () {
    final pdf = read('lib/features/payroll/payroll_pdf_service.dart');
    final adjustmentMigration = read(
      'supabase/migrations/'
      '20260929203000_sync_payroll_adjustments_into_statements.sql',
    );

    for (final key in ['custom_earnings', 'custom_deductions']) {
      expect(
        RegExp(
          '_configuredMoneyEntries\\(\\s*detail,\\s*key: \'$key\'',
          multiLine: true,
        ).hasMatch(pdf),
        isTrue,
        reason:
            'Registered $key must feed the PDF through the common money mapper.',
      );
    }
    expect(pdf, contains('configuredEarnings.entries'));
    expect(pdf, contains('configuredDeductions.entries'));
    expect(pdf, contains('_moneyPanel'));
    expect(pdf, contains('adjustmentDeductions.entries'));
    expect(
      adjustmentMigration,
      contains("when direction = 'deduction' then amount_yen"),
    );
    expect(adjustmentMigration, contains("else -amount_yen"));
  });

  test('payment certificate settings verify save and preview same PDF', () {
    final page = read('lib/features/payroll/payment_certificates_page.dart');
    final repository = read(
      'lib/features/payroll/payment_certificate_repository.dart',
    );

    expect(page, contains("label: CompanyLogoText113("));
    expect(page, contains("'プレビュー'"));
    expect(page, contains('_preview'));
    expect(
      page,
      containsUi(
        'PaymentCertificatePreviewPage(record: record, cardSession: _repository?.cardSession,)',
      ),
    );
    expect(repository, contains("'write_invoice_payment_partner61'"));
    expect(repository, contains("'save_partner_payment_setting'"));
    expect(repository, contains("'partner_payment_settings_workspace'"));
    expect(repository, contains('final refreshed = await loadSettings()'));
    expect(repository, contains('previewForSetting'));
    expect(repository, contains("siteName: '設定プレビュー'"));
  });

  test(
    'payment certificate settings follow the explicit current company card',
    () {
      final app = read('lib/app_v2.dart');
      final migration = read(
        'supabase/migrations/'
        '20261006143007_payment_certificate_settings_management_access.sql',
      );

      final access = read('lib/features/home/invoice_payments_access.dart');
      expect(
        access,
        contains("identity.can('can_view_card_invoice_payments')"),
      );
      expect(access, contains('identity.companyId != null'));
      expect(
        app,
        source_match.code('PartnerPaymentSettingsPage(companyId: legacyOwnerCard ? null : _identity.companyId)'),
      );
      expect(
        app,
        contains("_nestedActionKeys.contains('payment_certificate_settings')"),
      );
      expect(app, contains("case 'payment_certificate_settings':"));
      expect(migration, contains("'owner','admin','manager'"));
    },
  );
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

void main() {
  test(
    'remaining company setting navigation retains owner/admin gates without company writes',
    () {
      final source = File(
        'lib/features/settings/settings_page.dart',
      ).readAsStringSync();
      expect(
        source,
        source_match.code(
          "_canManageCompany = role == 'owner' || role == 'admin';",
        ),
      );
      expect(source, source_match.code('if (_canManageCompany)'));
      expect(source, isNot(source_match.code('CompanyAllowanceIdentityPage(')));
      expect(
        source,
        isNot(source_match.code('CompanyCommonAllowanceEntryPage(')),
      );
      final allowance = File(
        'lib/features/payroll/company_common_allowance_entry_page.dart',
      ).readAsStringSync();
      expect(allowance, source_match.code('if (selected.canEdit)'));
      expect(
        allowance,
        source_match.code(
          'CompanyAllowanceIdentityPage(companyId: selected.companyId, repository:',
        ),
      );
      expect(
        allowance,
        source_match.code("row['role'] == 'owner' || row['role'] == 'admin'"),
      );
      expect(source, isNot(source_match.code(".from('companies').update(")));
      expect(source, isNot(source_match.code('settings_company_name')));
      expect(source, isNot(source_match.code('settings_invoice_detail_mode')));
    },
  );
  test(
    'company data remains the company name authority for new document settings',
    () {
      final sql = File(
        'supabase/migrations/20261003003500_add_company_data_profile.sql',
      ).readAsStringSync();
      expect(sql, source_match.code("'name',coalesce(v.name,'')"));
      expect(
        sql,
        source_match.code("set name=nullif(trim(coalesce(p_name,'')),'')"),
      );
      final repository = File(
        'lib/features/people/company_submitted_document_repository.dart',
      ).readAsStringSync();
      expect(repository, source_match.code("rpc('company_data_state')"));
      expect(repository, source_match.code("'save_company_data76'"));
      final invoice = File(
        'lib/features/invoices/invoice_settings_repository.dart',
      ).readAsStringSync();
      expect(invoice, source_match.code(".from('companies')"));
      expect(
        invoice,
        source_match.code("companyName: company['name']?.toString() ?? ''"),
      );
      final payment = File(
        'lib/features/payroll/payment_certificate_repository.dart',
      ).readAsStringSync();
      expect(payment, source_match.code(".from('companies')"));
      expect(
        payment,
        source_match.code(
          "payerCompanyName: company['name']?.toString() ?? ''",
        ),
      );
      // Saved invoice/payroll snapshots remain authoritative for existing reports;
      // this change neither replaces those values nor backfills historical data.
      expect(
        invoice,
        source_match.code("companyName: row['company_name']?.toString() ?? ''"),
      );
    },
  );
}

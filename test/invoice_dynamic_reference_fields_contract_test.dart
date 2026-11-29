import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

String read(String path) => File(path).readAsStringSync();

void main() {
  test('invoice settings expose subject contact and payment due text', () {
    final repository = read(
      'lib/features/invoices/invoice_settings_repository.dart',
    );
    final page = read('lib/features/invoices/invoice_settings_page.dart');

    expect(repository, source_match.code('invoiceSubject'));
    expect(repository, source_match.code('invoiceContactName'));
    expect(repository, source_match.code('paymentDueText'));
    expect(repository, source_match.code("rpc('invoice_document_settings')"));
    expect(repository, source_match.code("'save_invoice_settings_v2'"));
    expect(repository, source_match.code("'save_invoice_branding'"));
    expect(repository, source_match.code('companyLogoBase64'));
    expect(repository, source_match.code('companySealBase64'));

    expect(page, source_match.code("'件名'"));
    expect(page, source_match.code("'請求書の承認者'"));
    expect(page, source_match.code("'支払約定日'"));
    expect(page, source_match.code("'請求元（会社データから自動反映）'"));
    expect(page, source_match.code("'ロゴ画像を登録'"));
  });

  test(
    'invoice PDF uses month-end date counter company data and branding images',
    () {
      final pdf = read('lib/features/invoices/invoice_pdf_service.dart');

      expect(pdf, source_match.code("'請　求　書'"));
      expect(pdf, source_match.code('size: 20'));
      expect(pdf, source_match.code("align: pw.TextAlign.center"));
      expect(pdf, source_match.code("invoice.invoiceNumber"));
      expect(pdf, source_match.code('_monthEnd(invoice)'));
      expect(pdf, source_match.code('_workPeriod(invoice)'));
      expect(pdf, source_match.code('settings?.invoiceSubject'));
      expect(pdf, source_match.code('settings?.companyAddress'));
      expect(pdf, source_match.code('settings?.companyPhone'));
      expect(pdf, source_match.code('_datedApprovalStamp'));
      expect(pdf, source_match.code('CompanySealPdf.build('));
      expect(pdf, source_match.code('CompanySealPdf.build('));
      expect(
        File('lib/features/shared/company_seal_pdf.dart').readAsStringSync(),
        source_match.code("companyName.trim()"),
      );
      expect(
        File('lib/features/shared/company_seal_pdf.dart').readAsStringSync(),
        source_match.code("name.endsWith('株式会社')"),
      );
      expect(pdf, source_match.code("settings?.companyName ?? ''"));
      expect(pdf, source_match.code('box(316, 80,'));
      expect(pdf, isNot(source_match.code("final shown = sealText.isEmpty ? '会社之印'")));
      expect(pdf, source_match.code('CompanySealPdf.build('));
      expect(pdf, isNot(source_match.code('companySealImage')));
      expect(pdf, source_match.code('settings?.paymentDueText'));
      expect(pdf, source_match.code("'A4を画面幅に合わせて表示します。プレビュー上で拡大・縮小できます。'"));
    },
  );

  test('invoice number assignment is company-scoped and automatic', () {
    final sql = read(
      'supabase/migrations/20261005072500_invoice_number_stamps_and_terms.sql',
    );

    expect(sql, source_match.code('private.invoice_number_counters'));
    expect(sql, source_match.code('assign_invoice_number_and_issue_date'));
    expect(sql, source_match.code('new.invoice_number'));
    expect(sql, source_match.code('new.issue_date := new.billing_period_end'));
    expect(sql, source_match.code('invoice_document_settings'));
    expect(sql, source_match.code('save_invoice_settings_v2'));
    expect(
      sql,
      source_match.code('revoke all on function public.invoice_document_settings()'),
    );
  });

  test('invoice site rows use the adopted seven columns and stored snapshot rows', () {
    final pdf = read('lib/features/invoices/invoice_pdf_service.dart');
    final repository = read(
      'lib/features/invoices/invoice_cloud_repository.dart',
    );
    final sql = read(
      'supabase/migrations/20261005133000_invoice_site_breakdown_rows.sql',
    );

    for (final label in [
      'No.',
      '現場名',
      '工事内容・摘要',
      '期間',
      '人数',
      '単価（円）',
      '金額（円）',
    ]) {
      expect(pdf, source_match.code("'$label'"));
    }
    expect(repository, source_match.code("invoice['snapshot']"));
    expect(repository, source_match.code("line['site_label']"));
    expect(repository, source_match.code("line['work_content']"));
    expect(repository, source_match.code("'通常作業'"));
    expect(pdf, source_match.code('line.siteLabel.trim().isNotEmpty'));
    expect(pdf, source_match.code('line.displayWorkContent'));
    expect(
      read('lib/domain/invoice_engine.dart'),
      source_match.code('String get displayWorkContent'),
    );
    expect(sql, source_match.code("'work_content','夜間作業'"));
    expect(sql, source_match.code("'work_content','（手当て）'"));
    expect(sql, source_match.code("'work_content','（残業）'"));
    expect(sql, source_match.code("'work_content','（法定福利費）'"));
    expect(sql, source_match.code("'work_content','（消費税）'"));
    expect(sql, source_match.code('*1.5'));
    expect(pdf, source_match.code('content: _displayLineLabel(line, site)'));
    final latest = read(
      'supabase/migrations/20261005152000_invoice_allowance_and_early_rows.sql',
    );
    expect(latest, source_match.code("'work_content','（手当て）'"));
    expect(latest, source_match.code("'work_content','（早出）'"));
    expect(latest, source_match.code("'work_content','（残業）'"));
    expect(latest, source_match.code('early_amount'));
    expect(latest, source_match.code('a+b+early_amount+c'));
    expect(latest, source_match.code('group by allowance_name'));
  });

  test('invoice model and repository carry number and billing dates', () {
    final model = read('lib/domain/invoice_engine.dart');
    final repository = read(
      'lib/features/invoices/invoice_cloud_repository.dart',
    );

    expect(model, source_match.code('invoiceNumber'));
    expect(model, source_match.code('issueDate'));
    expect(model, source_match.code('periodStart'));
    expect(model, source_match.code('periodEnd'));

    expect(repository, source_match.code('invoice_number'));
    expect(repository, source_match.code('issue_date'));
    expect(repository, source_match.code('billing_period_end'));
  });
}

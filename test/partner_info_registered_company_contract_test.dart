import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'registered partners use the existing company registration list and details',
    () {
      final page = File(
        'lib/features/companies/trade_company_page.dart',
      ).readAsStringSync();
      final inbox = File(
        'lib/features/people/company_delivery_inbox_page.dart',
      ).readAsStringSync();
      final app = File('lib/app_v2.dart').readAsStringSync();
      expect(
        page,
        source_match.code(
          'TradeCompanyRepository.maybeCreate(companyId: widget.companyId)',
        ),
      );
      expect(
        page,
        source_match.code('widget.companyId == null || repository.cardCanEdit'),
      );
      expect(page, source_match.code('floatingActionButton: !_canEdit'));
      expect(page, source_match.code('item.isSubcontractor'));
      expect(
        page,
        source_match.code('onTap: () => _openDirectoryRow(records)'),
      );
      expect(page, source_match.code('_openCompany(records.single)'));
      expect(page, source_match.code('_openCompany(selected)'));
      expect(page, source_match.code('item.name'));
      expect(page, source_match.code('item.address'));
      expect(page, source_match.code('item.phone'));
      expect(page, source_match.code('onOpenDeliveries'));
      expect(app, source_match.code("case 'company_deliveries':"));
      expect(inbox, isNot(source_match.code('_registeredPartners')));
    },
  );

  test(
    'received company data flow remains available beside registered companies',
    () {
      final page = File(
        'lib/features/people/company_delivery_inbox_page.dart',
      ).readAsStringSync();

      expect(page, source_match.code('repository.listDeliveries()'));
      expect(page, source_match.code('repository.loadConnectionInbox()'));
      expect(page, source_match.literal('受信データはまだありません'));
      expect(page, source_match.code('item.originCompany'));
    },
  );
}

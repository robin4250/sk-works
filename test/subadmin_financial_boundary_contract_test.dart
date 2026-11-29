import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:sk_works/features/people/member_card_permission.dart';

void main() {
  test('sub-admin financial permissions are forced off in DB', () {
    final sql = File(
      'supabase/migrations/20260922022500_enforce_subadmin_financial_boundary.sql',
    ).readAsStringSync();

    for (final marker in [
      'can_view_invoices = false',
      'can_manage_invoices = false',
      'can_view_admin_site_data = false',
      'can_manage_admin_site_data = false',
      'can_manage_payroll = false',
    ]) {
      expect(sql, contains(marker));
    }
  });

  testWidgets('financial delegation is explicitly chosen per card', (
    tester,
  ) async {
    for (final key in [
      'company_tax_rates',
      'payroll_settings',
      'admin_sites',
    ]) {
      var selected = MemberCardAccess.none;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => MemberCardAccessSelector(
                card: memberPermissionCards.singleWhere(
                  (card) => card.key == key,
                ),
                available: true,
                access: selected,
                onChanged: (value) => setState(() => selected = value),
              ),
            ),
          ),
        ),
      );
      expect(selected, MemberCardAccess.none);
      await tester.tap(find.byType(DropdownButtonFormField<MemberCardAccess>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(MemberCardAccess.read.label).last);
      await tester.pumpAndSettle();
      expect(selected, MemberCardAccess.read);
      await tester.tap(find.byType(DropdownButtonFormField<MemberCardAccess>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(MemberCardAccess.edit.label).last);
      await tester.pumpAndSettle();
      expect(selected, MemberCardAccess.edit);
    }
  });
}

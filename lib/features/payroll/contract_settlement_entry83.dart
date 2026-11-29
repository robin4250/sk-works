import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/secondary_protected_page.dart';
import 'common_allowance_entry_access.dart';
import '../../international/language_controller.dart';
import 'contract_settlement_page.dart';

/// partnerId is the issuer-owned public.partner_companies.id, not a trade ID.
/// No target/payroll query runs before the normal secondary entry is unlocked.
Widget contractSettlementEntry83({
  required SupabaseClient client,
  required String companyId,
  required String partnerId,
  required String companyName,
  DateTime? initialMonth,
}) {
  final entry = CommonAllowanceEntryAccess(client, companyId);
  return SecondaryProtectedPage(
    title: SkoLanguageController.tr('契約に基づく精算項目'),
    entryAccess: () => entry,
    child: ContractSettlementPage(
      repository: ContractSettlementRepository(
        client,
        entry,
        companyId,
        partnerId,
        null,
        selectableTargets: true,
      ),
      companyName: companyName,
      initialMonth: initialMonth ?? DateTime.now(),
    ),
  );
}

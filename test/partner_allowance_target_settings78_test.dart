import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/individual_payroll_settings_page.dart';
import 'package:sk_works/features/payroll/individual_payroll_settings_repository.dart';
import 'package:sk_works/features/payroll/resident_tax_capability.dart';
import 'package:sk_works/widgets/rate_formula_editor_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Settings extends IndividualPayrollSettingsRepository {
  _Settings(SupabaseClient client) : super.forTesting(client);
  String? loaded;
  @override
  Future<IndividualPayrollWorkspace> loadWorkspace() async =>
      const IndividualPayrollWorkspace(
        canView: true,
        canEdit: true,
        isAdmin: true,
        companyId: 'issuer',
        workers: [
          IndividualPayrollWorker(id: 'other', name: '別の社員'),
          IndividualPayrollWorker(id: 'owner', name: '対象の社長'),
        ],
      );
  @override
  Future<bool> supportsPaidLeaveWages() async => false;
  @override
  Future<ResidentTaxCapability> residentTaxCapability() async =>
      ResidentTaxCapability.legacy;
  @override
  Future<IndividualPayrollSetting> loadSetting(String workerId) async {
    loaded = workerId;
    return IndividualPayrollSetting(
      workerId: workerId,
      values: {'company_id': 'issuer', 'pay_type': 'daily', 'day_daily': 4500},
    );
  }
}

void main() {
  late SupabaseClient client;
  setUp(
    () => client = SupabaseClient(
      'https://synthetic.invalid',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    ),
  );
  tearDown(() => client.dispose());
  testWidgets(
    'selected partner opens only the mapped existing source setting',
    (t) async {
      final source = _Settings(client);
      await t.pumpWidget(
        MaterialApp(
          home: IndividualPayrollSettingsPage(
            repository: source,
            workerId: 'owner',
            companyId: 'issuer',
            dailyAllowanceMode: true,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(source.loaded, 'owner');
      expect(
        t
            .widget<RateFormulaEditorCard>(find.byType(RateFormulaEditorCard))
            .allowPayTypeChange,
        false,
      );
      final select = t.widget<DropdownButtonFormField<String>>(
        find.byType(DropdownButtonFormField<String>).first,
      );
      expect(select.onChanged, isNull);
      expect(find.text('別の社員'), findsNothing);
      expect(find.text('対象の社長'), findsWidgets);
    },
  );
  for (final entry in [('missing', 'issuer'), ('owner', 'other-company')]) {
    testWidgets(
      'missing recipient or company mismatch never falls back: $entry',
      (t) async {
        final source = _Settings(client);
        await t.pumpWidget(
          MaterialApp(
            home: IndividualPayrollSettingsPage(
              repository: source,
              workerId: entry.$1,
              companyId: entry.$2,
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(source.loaded, isNull);
        expect(find.textContaining('確認できません'), findsWidgets);
        expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      },
    );
  }
}

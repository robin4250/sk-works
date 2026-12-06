import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'package:sk_works/features/payroll/common_allowance_override_panel.dart';
import 'package:sk_works/features/payroll/common_allowance_override_repository.dart';
import 'package:sk_works/features/payroll/individual_payroll_settings_repository.dart';
import 'common_allowance_override_test.dart' as fixture;
import 'features/payroll/resident_tax_section_test.dart' as resident_fixture;
import 'package:sk_works/features/payroll/resident_tax_repository.dart';
import 'package:sk_works/features/payroll/resident_tax_section.dart';
import 'package:sk_works/features/payroll/payroll_fixed_deductions.dart';
import 'package:sk_works/features/payroll/payroll_insurance_settings_entry.dart';

class _ResidentReads extends resident_fixture.FakeResidentTaxRepository {
  _ResidentReads(this.onRead);
  final VoidCallback onRead;
  @override
  Future<ResidentTaxData> read(
    String workerId,
    String month, {
    String? companyId,
  }) async {
    onRead();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return super.read(workerId, month, companyId: companyId);
  }
}

class _Reads extends fixture.Fake {
  _Reads(this.onRead) : super(fixture.parse(fixture.raw()));
  final VoidCallback onRead;
  @override
  Future<CommonAllowanceOverrideWorkspace> load(
    String c,
    String w,
    String m,
  ) async {
    onRead();
    return value;
  }
}

void main() {
  late SupabaseClient client;
  setUp(() {
    client = SupabaseClient(
      'https://payroll-rebuild.invalid',
      'synthetic-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDown(() async => client.dispose());
  testWidgets(
    'insurance entry stays enabled and opens after resident-tax loading rebuilds',
    (tester) async {
      final repository = IndividualPayrollSettingsRepository.forTesting(client);
      final controller = PayrollInsuranceEntryController();
      final transports = <ResidentTaxRepository, _ResidentReads>{};
      var reads = 0, opens = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  PayrollInsuranceSettingsEntry(controller: controller),
                  PayrollFixedDeductions(
                    companyId: 'company',
                    workerId: 'worker',
                    month: '2026-10-01',
                    canEdit: true,
                    entryController: controller,
                    openConditions: (_) async {
                      opens++;
                    },
                    rpc: (name, params) async =>
                        const [
                          'payroll_deduction_overrides_contract_version',
                          'payroll_tax_adjustment_reason_contract_version',
                        ].contains(name)
                        ? 1
                        : {
                            'company_id': 'company',
                            'worker_id': 'worker',
                            'can_edit': true,
                            'items': [
                              {
                                'starts_on': '2026-10-01',
                                'version': 1,
                                'value': {'insurance_mode': 'rates'},
                              },
                            ],
                          },
                    readStatement: (_, __, ___) async => {
                      'calculation_blocked': false,
                      'detail': {
                        'tax_calculation': {
                          'condition_version': 1,
                          'conditions_start': '2026-10-01',
                          'premiums': {'健康保険料': 1000},
                        },
                      },
                    },
                    residentTaxBuilder: (month, changed) => ResidentTaxSection(
                      repository: transports.putIfAbsent(
                        repository.residentTax,
                        () => _ResidentReads(() => reads++),
                      ),
                      workerId: 'worker',
                      companyId: 'company',
                      month: month,
                      legacyAmount: 4000,
                      canEdit: true,
                      onEditingChanged: changed,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      // Bounded frames also detect the old continuous busy/ready feedback loop.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(
        reads,
        1,
        reason:
            'Resident-tax loading must settle, not restart on its own busy-state callback.',
      );
      final button = find.byKey(const ValueKey('insurance-settings-open'));
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 30));
      expect(opens, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );
  testWidgets(
    'parent rebuilds preserve allowance drafts and do not restart reads; revocation still closes controls',
    (tester) async {
      var reads = 0;
      final entry = CommonAllowanceEntryAccess(client, fixture.cid);
      final repository = IndividualPayrollSettingsRepository.forTesting(client);
      // Replace only transport. Each real proof-bound gateway retains its own
      // fake stream/read counter, so rebuilding with a new gateway reproduces the
      // production panel's reload and draft loss without any network or login.
      final transport = <CommonAllowanceOverrideGateway, _Reads>{};
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  final gateway = repository.unitConditions
                      .commonOverridesWithAccess(entry);
                  final fake = transport.putIfAbsent(
                    gateway,
                    () => _Reads(() => reads++),
                  );
                  return CommonAllowanceOverridePanel(
                    gateway: fake,
                    companyId: fixture.cid,
                    workerId: fixture.wid,
                    month: '2021-06-01',
                    parentCanEdit: true,
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      expect(reads, 1);
      final source = find.byKey(
        ValueKey(
          'common-override-item-${fixture.parse(fixture.raw()).sources.firstWhere((s) => s.available).key}',
        ),
      );
      await tester.ensureVisible(source);
      await tester.tap(source);
      await tester.pumpAndSettle();
      final field = find.byKey(
        ValueKey(
          'common-override-amount-${fixture.parse(fixture.raw()).sources.firstWhere((s) => s.available).key}',
        ),
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, '4321');
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        rebuild(() {});
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 3),
        );
      }
      expect(
        reads,
        1,
        reason: 'Unchanged payroll scope must not restart allowance reads.',
      );
      expect(tester.widget<TextField>(field).controller!.text, '4321');
      final active = transport.values.last;
      active.identity = null;
      active.auth.add(null);
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3),
      );
      expect(find.byType(TextField), findsNothing);
      expect(
        transport.values.fold<int>(0, (sum, value) => sum + value.saves),
        0,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      for (final value in transport.values) {
        await value.auth.close();
      }
      entry.dispose();
    },
  );
}

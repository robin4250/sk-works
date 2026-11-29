// Presentation-routing test with MockHTTP, not a server authorization proof.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/individual_payroll_settings_page.dart';
import 'package:sk_works/features/payroll/individual_payroll_settings_repository.dart';
import 'package:sk_works/features/payroll/payroll_unit_conditions_page.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'package:sk_works/features/payroll/resident_tax_capability.dart';
import 'common_allowance_entry_access_test.dart' as auth_fixture show session;
import 'basis_worker88_test.dart' as fixture;

class LegacyRepo88 extends IndividualPayrollSettingsRepository {
  LegacyRepo88(super.c, this.admin) : super.forTesting();
  final bool admin;
  @override
  Future<bool> supportsPaidLeaveWages() async => false;
  @override
  Future<ResidentTaxCapability> residentTaxCapability() async =>
      ResidentTaxCapability.legacy;
  @override
  Future<IndividualPayrollSetting> loadSetting(String id) async =>
      IndividualPayrollSetting(
        workerId: id,
        values: {
          'company_id': fixture.cid88,
          'pay_type': 'daily',
          'day_daily': 10000,
          'custom_earnings': [],
          'custom_deductions': [],
        },
      );
  @override
  Future<void> saveSetting({
    required String workerId,
    required Map<String, dynamic> values,
  }) async {}
}

class Entry88 extends CommonAllowanceEntryAccess {
  Entry88(SupabaseClient c) : super(c, fixture.cid88);
  @override
  bool get isOpen => true;
  @override
  String get access => 'a' * 64;
}

void main() {
  for (final admin in [false, true]) {
    testWidgets(
      '${admin ? 'administrator' : 'delegated settings-only'} retains its intended authorized unit route',
      (t) async {
        final calls = <String>[];
        Map<String, dynamic>? saved;
        var version = 1;
        const item = '55555555-5555-5555-5555-555555555555';
        // Supabase creates a JSON isolate; initialize it outside the fake clock.
        final client = (await t.runAsync(
          () async => SupabaseClient(
            'https://legacy-routing-fixture.invalid',
            'synthetic-publishable',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
            httpClient: MockClient((r) async {
              final name = r.url.path.split('/').last;
              calls.add(name);

              final decoded = r.body.isEmpty ? null : jsonDecode(r.body);
              var p = decoded is Map
                  ? Map<String, dynamic>.from(decoded)
                  : <String, dynamic>{};
              Object? out;
              if (name == 'individual_payroll_settings_workspace') {
                out = {
                  'contract_version': 2,
                  'company_id': fixture.cid88,
                  'permissions': {'view': true, 'edit': true, 'admin': admin},
                  'workers': [
                    {'id': fixture.wid88, 'name': '検証社員'},
                  ],
                };
              } else if (name == 'payroll_unit_conditions_contract_version') {
                out = 1;
              } else if (name == 'payroll_unit_conditions' ||
                  name == 'save_payroll_unit_conditions' ||
                  name == 'save_individual_payroll_condition_with_access') {
                if (name.startsWith('save')) {
                  if (name == 'save_individual_payroll_condition_with_access') {
                    expect(p['p_access'], 'a' * 64);
                    expect(p['p_operation'], 'unit');
                    p = Map<String, dynamic>.from(p['p_values'] as Map);
                  }
                  saved = p;
                  version++;
                }
                out = {
                  'version': version,
                  'month': p['p_month'],
                  'can_edit': true,
                  'items': [
                    {
                      'id': item,
                      'name': '従来日手当',
                      'section': 'earning',
                      'unit': 'day',
                      'rate_yen': saved == null
                          ? 1000
                          : saved!['p_items'][0]['rate_yen'],
                      'source': 'attendance_days',
                      'quantity': null,
                    },
                  ],
                };
              } else if (name == 'payroll_basis_worker_workspace88') {
                out = fixture.workerWire88()
                  ..['month'] = p['p_month']
                  ..['actor_id'] = '00000000-0000-0000-0000-000000000010'
                  ..['items'] = [
                    fixture.itemWire88(item, 'separate_allowance')
                      ..['name'] = '従来日手当',
                  ];
              } else {
                return http.Response(
                  jsonEncode({
                    'code': '42501',
                    'message': 'fixture_unavailable',
                  }),
                  403,
                  headers: {'content-type': 'application/json'},
                  request: r,
                );
              }
              return http.Response(
                jsonEncode(out),
                200,
                headers: {'content-type': 'application/json'},
                request: r,
              );
            }),
          ),
        ))!;

        await t.runAsync(
          () => client.auth.setInitialSession(
            jsonEncode(auth_fixture.session(fixture.sid88)),
          ),
        );

        addTearDown(() => t.runAsync(client.dispose));
        await t.pumpWidget(
          MaterialApp(
            home: IndividualPayrollSettingsPage(
              repository: LegacyRepo88(client, admin),
              commonOverrideAccess: Entry88(client),
            ),
          ),
        );
        await t.pump();
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await t.pump(const Duration(seconds: 1));

        final panel = t.widget<PayrollUnitConditionsPage>(
          find.byType(PayrollUnitConditionsPage),
        );
        expect(panel.basisGateway88 != null, admin);
        if (!admin) {
          expect(
            calls.where((s) => s == 'payroll_basis_worker_workspace88'),
            isEmpty,
          );
          final day = find.text('日単位').first;

          await t.ensureVisible(day);

          await t.pump();
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await t.pump(const Duration(seconds: 1));
          await t.tap(day);

          await t.pump();
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await t.pump(const Duration(seconds: 1));
          final rate = find.byKey(const ValueKey('$item-rate'));

          await t.ensureVisible(rate);

          await t.pump();
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await t.pump(const Duration(seconds: 1));
          await t.enterText(rate, '1200');
          final register = find.byKey(
            const ValueKey('individual-payroll-register'),
          );
          await t.ensureVisible(register);
          await t.pump();
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await t.pump(const Duration(seconds: 1));

          await t.tap(register);

          await t.pump();
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await t.pump(const Duration(seconds: 1));

          expect(saved != null, true);
          expect(saved!['p_items'].length, 1);
          expect(saved!['p_items'][0]['id'], item);
          expect(saved!['p_items'][0]['rate_yen'], 1200);
          expect(
            calls.where((s) => s == 'payroll_basis_worker_workspace88'),
            isEmpty,
          );
        } else {
          expect(
            calls
                .where((s) => s == 'payroll_basis_worker_workspace88')
                .isNotEmpty,
            true,
          );
        }
      },
    );
  }
}

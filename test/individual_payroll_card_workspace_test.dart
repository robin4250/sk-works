import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/individual_payroll_settings_repository.dart';

const company = '86000000-0000-0000-0000-000000000001';
const worker = '86000000-0000-0000-0000-000000000002';
void main() {
  late SupabaseClient client;
  late IndividualPayrollSettingsRepository repository;
  late List<http.Request> requests;
  var status = 200;
  Object? reply;
  setUp(() {
    status = 200;
    requests = [];
    reply = {
      'contract_version': 2,
      'company_id': company,
      'permissions': {'view': true, 'edit': false, 'admin': false},
      'workers': [
        {'id': worker, 'name': 'Fixture'},
      ],
    };
    client = SupabaseClient(
      'https://settings.synthetic.invalid',
      'synthetic-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        requests.add(r);
        if (r.url.path == '/rest/v1/worker_payroll_settings') {
          return http.Response(
            '[]',
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }
        if (r.url.path ==
            '/rest/v1/rpc/individual_payroll_setting_target_company') {
          return http.Response(
            jsonEncode(company),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }
        return http.Response(
          jsonEncode(reply),
          status,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    repository = IndividualPayrollSettingsRepository.forTesting(client);
  });
  tearDown(() async => client.dispose());
  test(
    'formula policy save never falls back before proof-bound card admission',
    () async {
      await expectLater(
        repository.conditionRpc('save_payroll_formula85', {
          'p_company_id': company,
          'p_worker_id': worker,
        }),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            '第2パスワードで給与設定を開き直してください',
          ),
        ),
      );
      expect(requests, isEmpty);
    },
  );
  test(
    'settings reads use dedicated workspace and never the full payroll workspace',
    () async {
      final value = await repository.loadWorkspace();
      expect(value.canView, isTrue);
      expect(value.canEdit, isFalse);
      expect(value.workers.single.id, worker);
      expect(
        requests.single.url.path,
        '/rest/v1/rpc/individual_payroll_settings_workspace',
      );
    },
  );
  test(
    'empty setting resolves worker company through scoped RPC without personnel access',
    () async {
      await repository.loadWorkspace();
      final value = await repository.loadSetting(worker);
      expect(value.values['company_id'], company);
      expect(requests.map((r) => r.url.path), [
        '/rest/v1/rpc/individual_payroll_settings_workspace',
        '/rest/v1/worker_payroll_settings',
        '/rest/v1/rpc/individual_payroll_setting_target_company',
      ]);
      expect(jsonDecode(requests.last.body), {'p_worker_id': worker});
    },
  );
  test(
    'denied dedicated workspace never falls back to whole payroll',
    () async {
      status = 403;
      reply = {'code': '42501', 'message': 'Access denied'};
      await expectLater(
        repository.loadWorkspace(),
        throwsA(isA<PostgrestException>()),
      );
      expect(requests, hasLength(1));
    },
  );
  test(
    'malformed dedicated contract is rejected rather than falling back',
    () async {
      reply = {'contract_version': 1, 'company_id': company};
      await expectLater(repository.loadWorkspace(), throwsStateError);
      expect(requests, hasLength(1));
    },
  );
  test(
    'only missing endpoint permits existing server authorization fallback',
    () async {
      status = 404;
      reply = {'code': 'PGRST202', 'message': 'Function missing'};
      await expectLater(
        repository.loadWorkspace(),
        throwsA(isA<PostgrestException>()),
      );
      expect(requests.map((r) => r.url.path), [
        '/rest/v1/rpc/individual_payroll_settings_workspace',
        '/rest/v1/rpc/payroll_workspace',
      ]);
    },
  );
}

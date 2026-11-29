// Independent client boundary tests. All HTTP is intercepted; the dedicated
// ordinary local GoTrue session is real. Qualified receipts below are explicit
// future-client fixtures, not a claim that hosted writes are qualified.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/sites/site_order_workflow_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _package = 'be6574e1-3d38-4857-b0dc-5ed67631b94b';
const _other = '11111111-1111-4111-8111-111111111111';

class _DetailWire extends http.BaseClient {
  _DetailWire(this.fixture, this.mode) {
    session = Map<String, dynamic>.from(fixture['session'] as Map);
    token = session['access_token'] as String;
    actor = (session['user'] as Map)['id'] as String;
    sid =
        (jsonDecode(
                  utf8.decode(
                    base64Url.decode(base64Url.normalize(token.split('.')[1])),
                  ),
                )
                as Map)['session_id']
            as String;
  }
  final Map<String, dynamic> fixture;
  String mode;
  late final Map<String, dynamic> session;
  late final String token, actor, sid;
  int reads = 0, packageChecks = 0;
  final requests = <String>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    expect(request.url.host, 'isolated-ui.invalid');
    expect(
      request.headers['Authorization'] ?? request.headers['authorization'],
      'Bearer $token',
    );
    final path = request.url.path;
    requests.add(path);
    Object? value;
    var status = 200;
    final scope = <String, dynamic>{
      'actor_id': actor,
      'session_id': sid,
      'company_id': fixture['company'],
      'role': 'owner',
    };
    if (path == '/rest/v1/company_members') {
      value = [
        {'company_id': fixture['company'], 'role': 'owner'},
      ];
    } else if (path == '/rest/v1/rpc/site_order_workflow_capabilities') {
      value = {
        ...scope,
        'contract_version': 1,
        'workflow_contract_version': 1,
        'master_enabled': false,
        'can_read': true,
        'can_create': false,
        'can_mutate': false,
      };
    } else if (path == '/functions/v1/site-order-workflow') {
      expect(jsonDecode((request as http.Request).body), {
        'action': 'detail',
        'package_id': _package,
      });
      reads++;
      value = {
        'result': {
          'package_id': _package,
          'body': {'work_name': 'immutable read fixture'},
          'is_recipient': true, 'is_sender': false, 'approved': false,
          'rejected': false, 'reply_recipient_stored': false,
          'reply_original_registered': false,
          // A legacy or tampered read result must never authorize mutations.
          'can_write': true,
        },
      };
    } else if (path == '/rest/v1/rpc/site_order_workflow_access64') {
      value = {
        ...scope,
        'contract_version': 2,
        'workflow_contract_version': 2,
        'complete_qualified': true,
        'can_create': true,
        'can_mutate': true,
        'can_edit_saved': true,
        'can_delete_saved': true,
      };
      if (mode == 'global-missing') {
        status = 404;
        value = {'code': 'PGRST202', 'message': 'missing'};
      } else if (mode == 'global-closed') {
        for (final key in [
          'complete_qualified',
          'can_create',
          'can_mutate',
          'can_edit_saved',
          'can_delete_saved',
        ]) {
          (value as Map)[key] = false;
        }
      } else if (mode == 'global-no-mutate') {
        for (final key in [
          'can_create',
          'can_mutate',
          'can_edit_saved',
          'can_delete_saved',
        ]) {
          (value as Map)[key] = false;
        }
      }
    } else if (path == '/rest/v1/rpc/site_order_recipient_access64') {
      packageChecks++;
      expect(jsonDecode((request as http.Request).body), {
        'p_package_id': _package,
      });
      value = {
        ...scope,
        'contract_version': 2,
        'workflow_contract_version': 2,
        'package_id': _package,
        'complete_qualified': true,
        'can_write': true,
      };
      final receipt = value as Map;
      switch (mode) {
        case 'package-missing':
          status = 404;
          value = {'code': 'PGRST202', 'message': 'missing'};
        case 'package-error':
          status = 503;
          value = {'code': 'unavailable', 'message': 'closed'};
        case 'other-package':
          receipt['package_id'] = _other;
        case 'other-sid':
          receipt['session_id'] = _other;
        case 'other-actor':
          receipt['actor_id'] = _other;
        case 'other-company':
          receipt['company_id'] = _other;
        case 'other-role':
          receipt['role'] = 'admin';
        case 'viewer-role':
          receipt['role'] = 'viewer';
        case 'hold-deny':
          receipt['can_write'] = false;
        case 'package-unqualified':
          receipt['complete_qualified'] = false;
        case 'extra-field':
          receipt['hold'] = false;
        case 'missing-field':
          receipt.remove('workflow_contract_version');
      }
    } else {
      fail('Unexpected HTTP path; no mutation or external request is allowed');
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(value))),
      status,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final path = Platform.environment['SKO64_UI_REVIEW_SESSION'];
  if (path == null) {
    test(
      'requires dedicated ordinary GoTrue fixture',
      () {},
      skip: 'SKO64_UI_REVIEW_SESSION required; never synthesize auth JWT',
    );
    return;
  }
  final fixture = Map<String, dynamic>.from(
    jsonDecode(File(path).readAsStringSync()) as Map,
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final mode in [
    'qualified',
    'global-missing',
    'global-closed',
    'global-no-mutate',
    'package-missing',
    'package-error',
    'other-package',
    'other-sid',
    'other-actor',
    'other-company',
    'other-role',
    'viewer-role',
    'hold-deny',
    'package-unqualified',
    'extra-field',
    'missing-field',
  ]) {
    test(
      'detail preserves immutable read and binds permission: $mode',
      () async {
        final wire = _DetailWire(fixture, mode);
        final client = SupabaseClient(
          'https://isolated-ui.invalid',
          'isolated-public',
          httpClient: wire,
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        try {
          await client.auth.setInitialSession(jsonEncode(wire.session));
          await client.auth.recoverSession(jsonEncode(wire.session));
          final api = SiteOrderWorkflowRepository(client);
          final detail = await api.detail(_package);
          expect(detail['package_id'], _package);
          expect(detail['body'], {'work_name': 'immutable read fixture'});
          expect(detail['can_write'], mode == 'qualified');
          expect(wire.reads, 1);
          expect(wire.packageChecks, mode.startsWith('global-') ? 0 : 1);
          expect(wire.requests.any((p) => p.contains('write64')), isFalse);
        } finally {
          await client.dispose();
        }
      },
    );
  }
  test(
    'a successful package receipt is never cached after hold or global closure',
    () async {
      final wire = _DetailWire(fixture, 'qualified');
      final client = SupabaseClient(
        'https://isolated-ui.invalid',
        'isolated-public',
        httpClient: wire,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      try {
        await client.auth.setInitialSession(jsonEncode(wire.session));
        await client.auth.recoverSession(jsonEncode(wire.session));
        final api = SiteOrderWorkflowRepository(client);
        expect((await api.detail(_package))['can_write'], true);
        wire.mode = 'hold-deny';
        expect((await api.detail(_package))['can_write'], false);
        wire.mode = 'global-closed';
        expect((await api.detail(_package))['can_write'], false);
        expect(wire.reads, 3);
        expect(wire.packageChecks, 2);
      } finally {
        await client.dispose();
      }
    },
  );
}

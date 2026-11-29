import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/payroll/payroll_review_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// URI routing only. All Auth, RPC responses and authorization are real local
// GoTrue/PostgREST; no response or user token is fabricated.
class _LocalRouter extends http.BaseClient {
  _LocalRouter(this.auth, this.rest);
  final String auth, rest;
  final _inner = http.Client();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    final String base, suffix;
    if (path.startsWith('/auth/v1/')) {
      base = auth;
      suffix = path.substring('/auth/v1'.length);
    } else if (path.startsWith('/rest/v1/')) {
      base = rest;
      suffix = path.substring('/rest/v1'.length);
    } else {
      throw StateError('Unexpected local API path');
    }
    final target = Uri.parse(
      base + suffix,
    ).replace(query: request.url.hasQuery ? request.url.query : null);
    final forwarded = http.Request(request.method, target)
      ..headers.addAll(request.headers)
      ..bodyBytes = await request.finalize().toBytes();
    return _inner.send(forwarded);
  }

  @override
  void close() => _inner.close();
}

Future<String> _sql(String value) async {
  final result = await Process.run('docker', [
    'exec',
    '-i',
    'sko-permissions60-db',
    'psql',
    '-XqAt',
    '-U',
    'postgres',
    '-d',
    Platform.environment['SKO_PAYROLL_CARD60_INTEGRATED'] == '1' ? 'permissions60_integrated_2' : 'permissions60_payroll_review',
    '-v',
    'ON_ERROR_STOP=1',
    '-c',
    value,
  ]);
  if (result.exitCode != 0)
    throw StateError(
      'Local fixture preparation failed: ' + result.stderr.toString(),
    );
  return result.stdout.toString().trim();
}

void main() {
  final enabled = Platform.environment['SKO_PAYROLL_CARD60_REAL_AUTH'] == '1';
  test(
    'actual Dart SDK scopes salary review, status, checks and cancellation',
    () async {
      final config =
          jsonDecode(
                File(
                  Platform.environment['SKO_PAYROLL_CARD60_INTEGRATED'] == '1' ? '../all-card-integrated-runtime60/runtime.private.json' : '../payroll-review-runtime60/runtime.private.json',
                ).readAsStringSync(),
              )
              as Map;
      final integrated = Platform.environment['SKO_PAYROLL_CARD60_INTEGRATED'] == '1';
      expect(config['database'], integrated ? 'permissions60_integrated_2' : 'permissions60_payroll_review');
      expect(config['authUrl'], integrated ? 'http://127.0.0.1:58500' : 'http://127.0.0.1:58210');
      expect(config['restUrl'], integrated ? 'http://127.0.0.1:58501' : 'http://127.0.0.1:58211');
      final clients = <SupabaseClient>[];
      Future<SupabaseClient> signup(String role) async {
        final router = _LocalRouter(
          config['authUrl'] as String,
          config['restUrl'] as String,
        );
        final client = SupabaseClient(
          'http://127.0.0.1:58211',
          'local-fixture-anon',
          httpClient: router,
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        clients.add(client);
        final email =
            'sdk-card60-' +
            DateTime.now().microsecondsSinceEpoch.toString() +
            '-' +
            role +
            '@example.test';
        const password = 'Synthetic-SDK-card60-password';
        final signup = await http.post(
          Uri.parse(config['authUrl'].toString() + '/signup'),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        );
        expect(signup.statusCode, 200);
        await client.auth.signInWithPassword(email: email, password: password);
        expect(
          client.auth.currentUser != null && client.auth.currentSession != null,
          true,
        );
        return client;
      }

      try {
        final owner = await signup('owner');
        final viewer = await signup('viewer');
        final ids = (await _sql(
          "select gen_random_uuid()::text||','||gen_random_uuid()::text||','||gen_random_uuid()::text",
        )).split(',');
        final cid = ids[0], wid = ids[1], statement = ids[2];
        final ownerId = owner.auth.currentUser!.id,
            viewerId = viewer.auth.currentUser!.id;
        final validId = RegExp(r'^[0-9a-f-]{36}$');
        expect(
          [
            cid,
            wid,
            statement,
            ownerId,
            viewerId,
          ].every((id) => validId.hasMatch(id)),
          true,
        );
        // Administrative synthetic fixture setup, not application authorization.
        await _sql(
          """
update private.member_card_capabilities set enabled=true where card='payroll_review';
insert into public.companies(id,name)values('@CID','Synthetic SDK review');
insert into public.company_members(company_id,user_id,role)values('@CID','@OWNER','owner'),('@CID','@VIEWER','viewer');
insert into public.payroll_confirmers(company_id,user_id,position)values('@CID','@VIEWER',2);
insert into public.workers(id,company_id,name,status,affiliation)values('@WID','@CID','Synthetic SDK employee','active','employee');
insert into public.payroll_statements(id,company_id,worker_id,period_start,period_end,gross_pay,deductions,net_pay,detail,revision,workflow_state,automatic_calculation)
values('@PS','@CID','@WID','2026-10-01','2026-10-31',101000,1000,100000,'{}',1,'draft',false);
"""
              .replaceAll('@CID', cid)
              .replaceAll('@OWNER', ownerId)
              .replaceAll('@VIEWER', viewerId)
              .replaceAll('@WID', wid)
              .replaceAll('@PS', statement),
        );
        Future<void> grant(String mode) async {
          final prior = Map<String, dynamic>.from(
            await owner.rpc(
                  'read_member_card_grants',
                  params: {'p_user_id': viewerId},
                )
                as Map,
          );
          final cards = (prior['cards'] as Map).map(
            (key, value) => MapEntry(
              key.toString(),
              key == 'payroll_review' ? mode : 'none',
            ),
          );
          await owner.rpc(
            'save_member_card_grants',
            params: {
              'p_company_id': cid,
              'p_user_id': viewerId,
              'p_role': 'viewer',
              'p_expected_role': prior['role'],
              'p_expected_revision': prior['revision'],
              'p_expected_cards': prior['cards'],
              'p_cards': cards,
            },
          );
        }

        final repository = PayrollReviewRepository.forTesting(
          viewer,
          companyId: cid,
        );
        final confirmation = repository.scopedConfirmationRepository();
        final month = DateTime(2026, 10);
        await expectLater(repository.loadWorkspace(month), throwsStateError);
        await grant('read');
        var workspace = await repository.loadWorkspace(month);
        expect(workspace.items.single.statement.netPay, 100000);
        expect(workspace.canConfirm, false);
        expect(await repository.notificationMonth(statement), month);
        var status = await confirmation.loadStatus(month);
        expect(status.canConfirm, false);
        await expectLater(
          repository.setReviewCheck(
            statementId: statement,
            revision: 1,
            checked: true,
          ),
          throwsStateError,
        );
        await grant('edit');
        workspace = await repository.loadWorkspace(month);
        expect(workspace.canConfirm, true);
        await repository.setReviewCheck(
          statementId: statement,
          revision: 1,
          checked: true,
        );
        status = await confirmation.loadStatus(month);
        expect(status.canConfirm, true);
        expect(await confirmation.confirmMonth(month), 1);
        status = await confirmation.loadStatus(month);
        expect(status.canCancel, true);
        await confirmation.cancelMonth(month);
        status = await confirmation.loadStatus(month);
        expect(status.canCancel, false);
        await grant('none');
        await expectLater(repository.loadWorkspace(month), throwsStateError);
        await expectLater(
          repository.notificationMonth(statement),
          throwsStateError,
        );
        await expectLater(confirmation.cancelMonth(month), throwsStateError);
      } finally {
        for (final client in clients) {
          await client.auth.signOut();
          await client.dispose();
        }
      }
    },
    skip: enabled
        ? false
        : 'Requires the owned loopback GoTrue/PostgREST fixture.',
    timeout: const Timeout(Duration(seconds: 60)),
  );
}

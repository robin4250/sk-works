// SDK client boundary only: every HTTP request is intercepted. The two viewer
// sessions are genuinely issued by dedicated local GoTrue password logins.
// This does not qualify hosted RLS, grants, or full-workflow legal actions.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/sites/site_order_workflow_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _package = 'be6574e1-3d38-4857-b0dc-5ed67631b94b';
const _other = '11111111-1111-4111-8111-111111111111';
const _pdf = '%PDF-isolated immutable original fixture';

class _ViewerWire extends http.BaseClient {
  _ViewerWire(this.fixture, {this.mode = 'viewer'}) {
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
    company = fixture['company'] as String;
    if (mode == 'worker') role = 'worker';
  }
  final Map<String, dynamic> fixture;
  final String mode;
  String role = 'viewer';
  late String company;
  late final Map<String, dynamic> session;
  late final String token, actor, sid;
  int readRequests = 0, mutationRequests = 0, packageAccessRequests = 0;
  Completer<void>? hold, started;
  final commands = <String>[];
  @override
  Future<http.StreamedResponse> send(http.BaseRequest r) async {
    expect(r.url.host, 'isolated-viewer.invalid');
    expect(
      r.headers['Authorization'] ?? r.headers['authorization'],
      'Bearer $token',
    );
    Object? value;
    var status = 200;
    final scope = {
      'actor_id': actor,
      'session_id': sid,
      'company_id': company,
      'role': role,
    };
    switch (r.url.path) {
      case '/rest/v1/company_members':
        // Simulates the active-membership visibility boundary; a separate
        // revoked-capability case below also denies reads with a visible row.
        value = mode == 'retired'
            ? []
            : [
                {'company_id': company, 'role': role},
              ];
      case '/rest/v1/rpc/site_order_workflow_capabilities':
        value = {
          ...scope,
          'contract_version': 1,
          'workflow_contract_version': 1,
          'master_enabled': mode == 'legacy-write-flags',
          'can_read': !const {
            'missing-grant',
            'retired-capability',
          }.contains(mode),
          'can_create': mode == 'legacy-write-flags',
          'can_mutate': mode == 'legacy-write-flags',
        };
        if (mode == 'foreign-company') (value as Map)['company_id'] = _other;
        if (mode == 'stale-sid') (value as Map)['session_id'] = _other;
      case '/rest/v1/rpc/site_order_workflow_access64':
        value = {
          ...scope,
          'contract_version': 2,
          'workflow_contract_version': 2,
          'complete_qualified': true,
          'can_create': false,
          'can_mutate': false,
          'can_edit_saved': false,
          'can_delete_saved': false,
        };
        if (mode == 'forged-new-write') {
          for (final key in [
            'can_create',
            'can_mutate',
            'can_edit_saved',
            'can_delete_saved',
          ]) {
            (value as Map)[key] = true;
          }
        }
        if (mode == 'missing-new-rpc') {
          status = 404;
          value = {'code': 'PGRST202'};
        }
      case '/rest/v1/rpc/site_order_recipient_access64':
        packageAccessRequests++;
        fail(
          'Viewer cannot reach the legal recipient write permission request',
        );
      case '/functions/v1/site-order-workflow':
        final c = Map<String, dynamic>.from(
          jsonDecode((r as http.Request).body) as Map,
        );
        final action = c['action'] as String;
        commands.add(action);
        expect(const {'list', 'detail', 'archive'}.contains(action), true);
        readRequests++;
        if (action == 'list') {
          value = {
            'result': [
              {'package_id': _package, 'work_name': 'Saved original fixture'},
            ],
          };
        } else if (action == 'detail') {
          expect(c, {'action': 'detail', 'package_id': _package});
          value = {
            'result': {
              'package_id': _package,
              'body': {'work_name': 'Saved original fixture'},
              'is_recipient': true, 'approved': true,
              // Even a bad old read cannot elevate a viewer's legal role.
              'can_write': true,
            },
          };
        } else {
          expect(c, {
            'action': 'archive',
            'package_id': _package,
            'kind': 'order',
          });
          if (started?.isCompleted == false) started!.complete();
          await hold?.future;
          return http.StreamedResponse(
            Stream.value(utf8.encode(_pdf)),
            200,
            headers: {'content-type': 'application/octet-stream'},
            request: r,
          );
        }
      default:
        mutationRequests++;
        fail(
          'Unexpected HTTP path: no writer or other external request permitted',
        );
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(value))),
      status,
      headers: {'content-type': 'application/json'},
      request: r,
    );
  }
}

Future<(SupabaseClient, SiteOrderWorkflowRepository)> _fixture(
  _ViewerWire wire,
) async {
  final client = SupabaseClient(
    'https://isolated-viewer.invalid',
    'isolated-public',
    httpClient: wire,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  await client.auth.setInitialSession(jsonEncode(wire.session));
  await client.auth.recoverSession(jsonEncode(wire.session));
  final api = SiteOrderWorkflowRepository(client);
  addTearDown(api.dispose);
  addTearDown(client.dispose);
  return (client, api);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final path = Platform.environment['SKO64_VIEWER_REVIEW_SESSION'];
  if (path == null) {
    test(
      'requires genuine dedicated local viewer sessions',
      () {},
      skip: 'SKO64_VIEWER_REVIEW_SESSION required; no fabricated JWT',
    );
    return;
  }
  final fixture = Map<String, dynamic>.from(
    jsonDecode(File(path).readAsStringSync()) as Map,
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final mode in [
    'viewer',
    'legacy-write-flags',
    'forged-new-write',
    'missing-new-rpc',
  ]) {
    test(
      'viewer reads list/detail/original; all writer paths remain closed: $mode',
      () async {
        final w = _ViewerWire(fixture, mode: mode);
        final (_, api) = await _fixture(w);
        expect(await api.canUseWorkflow(), true);
        expect((await api.history()).single['package_id'], _package);
        final detail = await api.detail(_package);
        expect(detail['body'], {'work_name': 'Saved original fixture'});
        expect(detail['can_write'], false);
        expect(utf8.decode(await api.original(_package, 'order')), _pdf);
        expect(await api.canCreateOutgoing(), false);
        expect(await api.canManageSavedOrders64(), false);
        await expectLater(api.resume(_package), throwsStateError);
        await expectLater(api.refuse(_package, _other), throwsStateError);
        expect(w.commands, ['list', 'detail', 'archive']);
        expect(w.readRequests, 3);
        expect(w.mutationRequests, 0);
        expect(w.packageAccessRequests, 0);
        expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
      },
    );
  }
  for (final mode in [
    'worker',
    'retired',
    'retired-capability',
    'missing-grant',
    'foreign-company',
    'stale-sid',
  ]) {
    test(
      'saved read fails closed without active scoped viewer permission: $mode',
      () async {
        final w = _ViewerWire(fixture, mode: mode);
        final (_, api) = await _fixture(w);
        await expectLater(api.history(), throwsStateError);
        await expectLater(api.detail(_package), throwsStateError);
        await expectLater(api.original(_package, 'order'), throwsStateError);
        expect(w.readRequests, 0);
        expect(w.mutationRequests, 0);
      },
    );
  }
  for (final change in ['role', 'company', 'session']) {
    test(
      'scope $change change discards a late archived original without writer traffic',
      () async {
        final w = _ViewerWire(fixture)
          ..hold = Completer<void>()
          ..started = Completer<void>();
        final (client, api) = await _fixture(w);
        final pending = api.original(_package, 'order');
        await w.started!.future;
        if (change == 'role') w.role = 'manager';
        if (change == 'company') w.company = _other;
        if (change == 'session') {
          final alternate = Map<String, dynamic>.from(
            fixture['alternate_session'] as Map,
          );
          expect(alternate['access_token'] == w.token, false);
          await client.auth.recoverSession(jsonEncode(alternate));
        }
        w.hold!.complete();
        await expectLater(pending, throwsStateError);
        expect(api.invalidated, true);
        expect(w.readRequests, 1);
        expect(w.mutationRequests, 0);
      },
    );
  }
}

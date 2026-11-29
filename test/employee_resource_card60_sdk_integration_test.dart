import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/employee_resource_card_repository.dart';
import 'package:sk_works/features/notifications/notification_bell.dart';

// Actual local Auth/REST/Storage responses; this adapter only routes URLs.
class _LocalRouter extends http.BaseClient {
  _LocalRouter(this.auth, this.rest, this.storage);
  final String auth, rest, storage;
  final _inner = http.Client();
  int basicMutations = 0;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    if (path == '/rest/v1/rpc/save_employee_resource_basic60') basicMutations++;
    final String base, suffix;
    if (path.startsWith('/auth/v1/')) {
      base = auth;
      suffix = path.substring('/auth/v1'.length);
    } else if (path.startsWith('/rest/v1/')) {
      base = rest;
      suffix = path.substring('/rest/v1'.length);
    } else if (path.startsWith('/storage/v1/')) {
      base = storage;
      suffix = path.substring('/storage/v1'.length);
    } else {
      throw StateError('Unexpected local API path');
    }
    final target = Uri.parse(
      base + suffix,
    ).replace(query: request.url.hasQuery ? request.url.query : null);
    // Multipart finalization creates its boundary header. Preserve it after
    // finalizing, exactly as a normal HTTP client does.
    final body = await request.finalize().toBytes();
    final forwarded = http.Request(request.method, target)
      ..headers.addAll(request.headers)
      ..bodyBytes = body;
    final response = await _inner.send(forwarded);
    return response;
  }

  @override
  void close() => _inner.close();
}

// A real account transition after a successful read, before a mutation.
// This does not alter an API response, claim, role, or server permission.
class _SwitchAfterRead extends EmployeeResourceCardRepository {
  _SwitchAfterRead(
    super.client, {
    required super.companyId,
    required this.transition,
  });
  final Future<void> Function() transition;
  bool _once = true;
  @override
  Future<EmployeeResourceCardSnapshot> read() async {
    final value = await super.read();
    if (_once) {
      _once = false;
      await transition();
    }
    return value;
  }
}

Future<String> _sql(String query) async {
  final p = await Process.run('docker', [
    'exec',
    '-i',
    'sko-permissions60-db',
    'psql',
    '-XqAt',
    '-U',
    'postgres',
    '-d',
    Platform.environment['SKO_RESOURCE_CARD60_INTEGRATED'] == '1' ? 'permissions60_integrated_2' : 'permissions60_resources_client1',
    '-v',
    'ON_ERROR_STOP=1',
    '-c',
    query,
  ]);
  if (p.exitCode != 0) {
    throw StateError('Local fixture setup failed: ${p.stderr}');
  }
  return p.stdout.toString().trim();
}

void main() {
  final enabled = Platform.environment['SKO_RESOURCE_CARD60_REAL_AUTH'] == '1';
  test(
    'actual SDK uses safe resource projection, CAS, publication and authenticated Storage',
    () async {
      final cfg =
          jsonDecode(
                File(
                  Platform.environment['SKO_RESOURCE_CARD60_INTEGRATED'] == '1' ? '../all-card-integrated-runtime60/runtime.private.json' : '../employee-resource-client-runtime60/runtime.private.json',
                ).readAsStringSync(),
              )
              as Map;
      final integrated = Platform.environment['SKO_RESOURCE_CARD60_INTEGRATED'] == '1';
      expect(cfg['database'], integrated ? 'permissions60_integrated_2' : 'permissions60_resources_client1');
      expect(cfg['authUrl'], integrated ? 'http://127.0.0.1:58500' : 'http://127.0.0.1:58310');
      expect(cfg['restUrl'], integrated ? 'http://127.0.0.1:58501' : 'http://127.0.0.1:58311');
      expect(cfg['storageUrl'], integrated ? 'http://127.0.0.1:58502' : 'http://127.0.0.1:58312');
      final clients = <SupabaseClient>[];
      final routers = <SupabaseClient, _LocalRouter>{};
      final credentials = <SupabaseClient, Map<String, String>>{};
      String? originalViewerToken;
      Future<SupabaseClient> signup(String role) async {
        final router = _LocalRouter(
          cfg['authUrl'],
          cfg['restUrl'],
          cfg['storageUrl'],
        );
        final c = SupabaseClient(
          cfg['restUrl'] as String,
          'local-fixture-anon',
          httpClient: router,
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        clients.add(c);
        routers[c] = router;
        final email =
            'resource-sdk60-${DateTime.now().microsecondsSinceEpoch}-$role@example.test';
        const password = 'Synthetic-resource-sdk60-password';
        final created = await http.post(
          Uri.parse('${cfg['authUrl']}/signup'),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        );
        expect(created.statusCode, 200);
        await c.auth.signInWithPassword(email: email, password: password);
        expect(c.auth.currentSession != null, true);
        credentials[c] = {'email': email, 'password': password};
        return c;
      }

      try {
        final owner = await signup('owner'), viewer = await signup('viewer');
        final ids = (await _sql(
          "select string_agg(gen_random_uuid()::text,',') from generate_series(1,5)",
        )).split(',');
        final cid = ids[0],
            wid = ids[1],
            mid = ids[2],
            rid = ids[3],
            qid = ids[4];
        final ownerId = owner.auth.currentUser!.id,
            viewerId = viewer.auth.currentUser!.id;
        expect(
          [
            cid,
            wid,
            mid,
            rid,
            qid,
            ownerId,
            viewerId,
          ].every(EmployeeResourceCardSnapshot.uuid),
          true,
        );
        // Explicit administrative seed of a synthetic tenant/worker. All operations
        // below use official ordinary SDK GoTrue sessions and actual application APIs.
        await _sql(
          """
update private.member_card_capabilities set enabled=true where card='employee_resources';
insert into public.companies(id,name)values('@CID','Synthetic resource SDK company');
insert into public.company_members(company_id,user_id,role)values('@CID','@OWNER','owner'),('@CID','@VIEWER','viewer');
insert into public.workers(id,company_id,name,phone,affiliation,status)values('@WID','@CID','Synthetic SDK worker','07000000000','employee','active');
insert into public.qualification_master(id,company_id,name,is_active)values('@MID','@CID','Synthetic SDK qualification',true);
insert into public.document_requirements(id,company_id,name,scope,is_active)values('@RID','@CID','Synthetic safety training record','internal',true);
"""
              .replaceAll('@CID', cid)
              .replaceAll('@OWNER', ownerId)
              .replaceAll('@VIEWER', viewerId)
              .replaceAll('@WID', wid)
              .replaceAll('@MID', mid)
              .replaceAll('@RID', rid),
        );
        final memberships = await viewer
            .from('company_members')
            .select('company_id,user_id')
            .eq('user_id', viewerId)
            .isFilter('employment_ended_at', null)
            .limit(2);
        expect(notificationSingleCompany(memberships, viewerId), cid);
        expect(
          () => notificationSingleCompany([
            ...memberships,
            ...memberships,
          ], viewerId),
          throwsStateError,
        );
        expect(
          () => notificationSingleCompany(memberships, ownerId),
          throwsStateError,
        );
        final admin = EmployeeResourceCardRepository(owner, companyId: cid),
            repo = EmployeeResourceCardRepository(viewer, companyId: cid);
        Future<void> grant(String mode, {String? target}) async {
          final targetId = target ?? viewerId;
          final prior = Map<String, dynamic>.from(
            await owner.rpc(
                  'read_member_card_grants',
                  params: {'p_user_id': targetId},
                )
                as Map,
          );
          final cards = (prior['cards'] as Map).map(
            (k, v) => MapEntry(
              k.toString(),
              k == 'employee_resources' ? mode : 'none',
            ),
          );
          await owner.rpc(
            'save_member_card_grants',
            params: {
              'p_company_id': cid,
              'p_user_id': targetId,
              'p_role': 'viewer',
              'p_expected_role': prior['role'],
              'p_expected_revision': prior['revision'],
              'p_expected_cards': prior['cards'],
              'p_cards': cards,
            },
          );
        }

        await expectLater(repo.read(), throwsStateError);
        await grant('read');
        var s = await repo.read();
        expect(s.canEdit, false);
        expect(s.workers.single['id'], wid);
        expect(s.workers.single.containsKey('address'), false);
        await expectLater(
          repo.saveBasic(s.workers.single, {'name': 'Forbidden read edit'}),
          throwsStateError,
        );
        await grant('edit');
        s = await repo.read();
        final basicStatus = await repo.saveBasic(s.workers.single, {
          'name': 'Synthetic SDK renamed worker',
        });
        expect(const {'saved', 'pending'}.contains(basicStatus), true);
        s = await repo.read();
        await repo.saveQualification(
          workerId: wid,
          id: qid,
          masterId: mid,
          expected: null,
          changes: {
            'certificate_number': 'SDK-1',
            'notes': 'Synthetic metadata',
          },
        );
        s = await repo.read();
        expect(s.qualifications.single['certificate_number'], 'SDK-1');
        await repo.saveQualification(
          workerId: wid,
          id: qid,
          masterId: mid,
          expected: s.qualifications.single,
          changes: {'certificate_number': 'SDK-2'},
        );
        s = await repo.read();
        expect(s.qualifications.single['certificate_number'], 'SDK-2');
        final options = await admin.publicationOptions();
        final option = options.singleWhere((r) => r['id'] == rid);
        await admin.publish(option, true);
        s = await repo.read();
        expect(s.requirements.single['id'], rid);
        final did = (await _sql('select gen_random_uuid()')).trim();
        await repo.saveDocument(
          workerId: wid,
          id: did,
          requirementId: rid,
          expected: null,
          changes: {'status': 'submitted', 'notes': 'SDK submitted'},
        );
        s = await repo.read();
        final row = s.documents.single;
        final png = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        );
        await repo.upload(row, png, 'image/png');
        s = await repo.read();
        final saved = s.documents.single;
        final paths = EmployeeResourceCardRepository.paths(saved);
        expect(paths.length, 1);
        expect(await repo.download('document', saved, paths.single), png);
        await grant('read');
        s = await repo.read();
        expect(
          await repo.download('document', s.documents.single, paths.single),
          png,
        );
        await expectLater(
          repo.upload(s.documents.single, png, 'image/png'),
          throwsStateError,
        );
        await grant('none');
        await expectLater(
          repo.download('document', saved, paths.single),
          throwsStateError,
        );
        await grant('edit');
        s = await repo.read();
        final second = await signup('secondeditor');
        final secondId = second.auth.currentUser!.id;
        expect(EmployeeResourceCardSnapshot.uuid(secondId), true);
        await _sql(
          "insert into public.company_members(company_id,user_id,role)values('$cid','$secondId','viewer')",
        );
        await grant('edit', target: secondId);
        expect(
          (await EmployeeResourceCardRepository(
            second,
            companyId: cid,
          ).read()).canEdit,
          true,
        );
        originalViewerToken = viewer.auth.currentSession!.accessToken;
        final beforeRequests = routers[viewer]!.basicMutations;
        final switching = _SwitchAfterRead(
          viewer,
          companyId: cid,
          transition: () async {
            await viewer.auth.signInWithPassword(
              email: credentials[second]!['email']!,
              password: credentials[second]!['password']!,
            );
          },
        );
        await expectLater(
          switching.saveBasic(s.workers.single, {
            'name': 'Old actor input must not be sent as the new editor',
          }),
          throwsStateError,
        );
        expect(viewer.auth.currentUser!.id, secondId);
        expect(routers[viewer]!.basicMutations, beforeRequests);
      } finally {
        if (originalViewerToken != null) {
          await http.post(
            Uri.parse('${cfg['authUrl']}/logout'),
            headers: {'Authorization': 'Bearer $originalViewerToken'},
          );
        }
        for (final c in clients) {
          await c.auth.signOut();
          await c.dispose();
        }
      }
    },
    skip: enabled
        ? false
        : 'Requires the owned loopback Auth/REST/Storage fixture.',
    timeout: const Timeout(Duration(seconds: 90)),
  );
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/employee_resource_card_repository.dart';

// Actual local Auth/REST/Storage responses; this adapter only routes URLs.
class _LocalRouter extends http.BaseClient {
  _LocalRouter(this.auth, this.rest, this.storage);
  final String auth, rest, storage;
  final _inner = http.Client();
  int basicMutations = 0;
  int recordWrites = 0;
  bool loseNextRecord = false;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    if (path == '/rest/v1/rpc/request_employee_resource_basic_change61') {
      basicMutations++;
    }
    if (path.endsWith('/save_employee_resource_record61')) {
      recordWrites++;
    }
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
    if (path.endsWith('/save_employee_resource_record61') && loseNextRecord) {
      loseNextRecord = false;
      await response.stream.drain<void>();
      throw http.ClientException('Synthetic lost reply after real commit');
    }
    return response;
  }

  @override
  void close() => _inner.close();
}

Future<String> _sql(String query) async {
  final r = await Process.run('docker', [
    'exec',
    '-i',
    Platform.environment['SKO_SDK61_DB_CONTAINER'] ?? 'sko-permissions60-db',
    'psql',
    '-XqAt',
    '-U',
    'postgres',
    '-d',
    'permissions61_employee_resources',
    '-v',
    'ON_ERROR_STOP=1',
    '-c',
    query,
  ]);
  if (r.exitCode != 0) {
    throw StateError('Synthetic fixture failed: ${r.stderr}');
  }
  return r.stdout.toString().trim();
}

void main() {
  for (final role in ['manager', 'viewer']) {
    test(
      'real resource61 SDK read/edit/approval/file/revocation/uncertain commit: $role',
      () async {
        final clients = <SupabaseClient>[];
        final routers = <SupabaseClient, _LocalRouter>{};
        Future<SupabaseClient> signup(String label) async {
          final router = _LocalRouter(
            'http://127.0.0.1:59020',
            'http://127.0.0.1:59021',
            'http://127.0.0.1:59022',
          );
          final c = SupabaseClient(
            'http://127.0.0.1:59021',
            'local-anon',
            httpClient: router,
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          );
          clients.add(c);
          routers[c] = router;
          final email =
              'resource61-sdk-${DateTime.now().microsecondsSinceEpoch}-$label@example.test';
          const password = 'Owned-resource61-fixture-password';
          final r = await http.post(
            Uri.parse('http://127.0.0.1:59020/signup'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          );
          expect(r.statusCode, 200);
          await c.auth.signInWithPassword(email: email, password: password);
          return c;
        }

        try {
          final owner = await signup('owner'), actor = await signup(role);
          final ids = (await _sql(
            "select string_agg(gen_random_uuid()::text,',')from generate_series(1,7)",
          )).split(',');
          final cid = ids[0],
              wid = ids[1],
              ownWid = ids[2],
              mid = ids[3],
              rid = ids[4],
              qid = ids[5],
              did = ids[6];
          final oid = owner.auth.currentUser!.id,
              uid = actor.auth.currentUser!.id;
          await _sql(
            "insert into public.companies(id,name)values('$cid','Synthetic resource61 SDK');"
            "insert into public.company_members(company_id,user_id,role)values('$cid','$oid','owner'),('$cid','$uid','$role');"
            "insert into public.workers(id,company_id,name,status,affiliation)values('$wid','$cid','Synthetic other worker','active','employee');"
            "insert into public.workers(id,company_id,user_id,name,status,affiliation)values('$ownWid','$cid','$uid','Synthetic own worker','active','employee');"
            "insert into public.worker_personnel_profiles(worker_id,company_id,address)values('$wid','$cid','PRIVATE_SDK_ADDRESS');"
            "insert into public.worker_personnel_approvers(company_id,user_id,position)values('$cid','$oid',1);"
            "insert into public.qualification_master(id,company_id,name,is_active)values('$mid','$cid','Synthetic SDK qualification',true);"
            "insert into public.document_requirements(id,company_id,name,is_active)values('$rid','$cid','Synthetic SDK safety document',true);"
            "insert into public.worker_qualifications(id,company_id,worker_id,qualification_master_id,notes)values('$qid','$cid','$wid','$mid','PRIVATE_SDK_QUAL_NOTE');"
            "insert into public.worker_document_statuses(id,company_id,worker_id,requirement_id,status,notes)values('$did','$cid','$wid','$rid','not_submitted','PRIVATE_SDK_DOC_NOTE');"
            "update private.member_card_capabilities set enabled=true where card='employee_resources';",
          );
          Future<void> grant(String access) async {
            final b =
                await owner.rpc(
                      'read_member_card_grants',
                      params: {'p_user_id': uid},
                    )
                    as Map;
            await owner.rpc(
              'save_member_card_grants',
              params: {
                'p_company_id': cid,
                'p_user_id': uid,
                'p_role': role,
                'p_expected_role': b['role'],
                'p_expected_revision': b['revision'],
                'p_expected_cards': b['cards'],
                'p_cards': {
                  ...Map<String, dynamic>.from(b['cards'] as Map),
                  'employee_resources': access,
                },
              },
            );
          }

          final admin = EmployeeResourceCardRepository(owner, companyId: cid),
              repo = EmployeeResourceCardRepository(actor, companyId: cid);
          await grant('read');
          var state = await repo.read();
          expect(state.canEdit, false);
          expect(state.documents, isEmpty);
          final options = await admin.publicationOptions();
          expect(options.length, 2);
          for (final option in options) {
            await admin.publish(option, true);
          }
          state = await repo.read();
          expect(state.documents.length, 1);
          expect(state.qualifications.length, 1);
          expect(state.workers.toString().contains('PRIVATE_'), false);
          expect(state.documents.toString().contains('PRIVATE_'), false);
          expect(state.qualifications.toString().contains('PRIVATE_'), false);
          final worker = state.workers.singleWhere((r) => r['id'] == wid);
          await expectLater(
            repo.saveBasic(worker, {'name': 'Forbidden read write'}),
            throwsStateError,
          );
          expect(routers[actor]!.basicMutations, 0);
          await grant('edit');
          state = await repo.read();
          final status = await repo.saveBasic(
            state.workers.singleWhere((r) => r['id'] == wid),
            {'department': 'SDK department'},
          );
          expect(status, 'pending');
          expect(
            await _sql(
              "select coalesce(department,'')from public.workers where id='$wid'",
            ),
            '',
          );
          final req = await _sql(
            "select request_id from private.employee_resource_operations61 where company_id='$cid'and kind='basic'",
          );
          final approved =
              await owner.rpc(
                    'decide_worker_personnel_change',
                    params: {'p_request_id': req, 'p_approve': true},
                  )
                  as Map;
          expect(approved['status'], 'approved');
          expect(
            await _sql(
              "select address from public.worker_personnel_profiles where worker_id='$wid'",
            ),
            'PRIVATE_SDK_ADDRESS',
          );
          state = await repo.read();
          final q = state.qualifications.single;
          await repo.saveQualification(
            workerId: wid,
            id: qid,
            masterId: mid,
            expected: q,
            changes: {'certificate_number': 'SDK-Q'},
          );
          state = await repo.read();
          expect(state.qualifications.single['certificate_number'], 'SDK-Q');
          final document = state.documents.single;
          await repo.saveDocument(
            workerId: wid,
            id: did,
            requirementId: rid,
            expected: document,
            changes: {'status': 'submitted'},
          );
          state = await repo.read();
          final uploadTarget = state.documents.single;
          final pdf = utf8.encode(
            '%PDF-1.4\nSynthetic normal SDK resource61 bytes\n%%EOF',
          );
          await repo.upload(
            uploadTarget,
            Uint8List.fromList(pdf),
            'application/pdf',
          );
          state = await repo.read();
          final file = state.documents.single;
          final path = EmployeeResourceCardRepository.paths(file).single;
          expect(await repo.download('document', file, path), pdf);
          final expected = state.qualifications.single;
          routers[actor]!.loseNextRecord = true;
          await expectLater(
            repo.saveQualification(
              workerId: wid,
              id: qid,
              masterId: mid,
              expected: expected,
              changes: {'issuer': 'Committed without reply'},
            ),
            throwsA(isA<EmployeeResourceOutcomeUnconfirmed>()),
          );
          final writes = routers[actor]!.recordWrites;
          expect(repo.needsReload, true);
          await expectLater(
            repo.saveQualification(
              workerId: wid,
              id: qid,
              masterId: mid,
              expected: expected,
              changes: {'issuer': 'Forbidden automatic replay'},
            ),
            throwsA(isA<EmployeeResourceOutcomeUnconfirmed>()),
          );
          expect(routers[actor]!.recordWrites, writes);
          state = await repo.read();
          expect(
            state.qualifications.single['issuer'],
            'Committed without reply',
          );
          expect(repo.needsReload, false);
          await grant('none');
          await expectLater(repo.read(), throwsStateError);
          await expectLater(
            repo.download('document', file, path),
            throwsStateError,
          );
          expect(
            await _sql(
              "select notes from public.worker_document_statuses where id='$did'",
            ),
            'PRIVATE_SDK_DOC_NOTE',
          );
        } finally {
          for (final client in clients) {
            await client.dispose();
          }
          await _sql(
            "update private.member_card_capabilities set enabled=false where card='employee_resources'",
          );
        }
      },
    );
  }
}

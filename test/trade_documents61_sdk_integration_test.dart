import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:sk_works/features/shared/trade_document_card_repository.dart';
import 'package:sk_works/features/shared/trade_document_attachment_repository.dart';
import 'package:sk_works/features/shared/trade_document_form_session.dart';
import 'package:sk_works/features/shared/standalone_trade_document_repository.dart';
import 'package:sk_works/features/people/member_permission_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _TradeRouter extends http.BaseClient {
  final _inner = http.Client();
  bool loseNextWrite = false;
  int writes = 0;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final auth = request.url.path.startsWith('/auth/v1/');
    final prefix = auth ? '/auth/v1' : '/rest/v1';
    if (!request.url.path.startsWith('$prefix/')) {
      throw StateError('Unexpected local fixture API');
    }
    final bytes = await request.finalize().toBytes();
    final copy =
        http.Request(
            request.method,
            Uri(
              scheme: 'http',
              host: '127.0.0.1',
              port: auth ? 59030 : 59031,
              path: request.url.path.substring(prefix.length),
              query: request.url.hasQuery ? request.url.query : null,
            ),
          )
          ..headers.addAll(request.headers)
          ..bodyBytes = bytes;
    final response = await _inner.send(copy);
    if (request.url.path.endsWith('/write_trade_company_directory61')) {
      writes++;
      if (loseNextWrite) {
        loseNextWrite = false;
        await response.stream.drain<void>();
        throw http.ClientException('Synthetic lost reply after real commit');
      }
    }
    return response;
  }

  @override
  void close() => _inner.close();
}

Future<String> _sql(String query) async {
  final result = await Process.run('docker', [
    'exec',
    '-i',
    Platform.environment['SKO_SDK61_DB_CONTAINER'] ?? 'sko-permissions60-db',
    'psql',
    '-XqAt',
    '-U',
    'postgres',
    '-d',
    'permissions61_trade_documents_1',
    '-v',
    'ON_ERROR_STOP=1',
    '-c',
    query,
  ]);
  if (result.exitCode != 0) throw StateError('Synthetic fixture setup failed');
  return result.stdout.toString().trim();
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  // This integration suite uses owned loopback servers, not the widget
  // binding's default HTTP-400 fake. Server authentication stays unchanged.
  HttpOverrides.global = null;
  for (final role in ['manager', 'viewer']) {
    test('real SDK saved originals and scoped attachment edit: $role', () async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final clients = <SupabaseClient>[];
      final repos = <TradeDocumentCardRepository>[];
      final sessions = <TradeDocumentFormSession>[];
      Future<SupabaseClient> signup(String label) async {
        final router = _TradeRouter();
        final client = SupabaseClient(
          'http://127.0.0.1:59031',
          'local-anon',
          httpClient: router,
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        clients.add(client);
        final email =
            'trade-docs-sdk61-${DateTime.now().microsecondsSinceEpoch}-$label@example.test';
        const password = 'Local-trade61-fixture-only';
        final created = await http.post(
          Uri.parse('http://127.0.0.1:59030/signup'),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        );
        if (created.statusCode != 200) {
          throw StateError('Local fixture signup rejected: ${created.body}');
        }
        await client.auth.signInWithPassword(email: email, password: password);
        return client;
      }

      try {
        final cid = await _sql('select gen_random_uuid()::text');
        final owner = await signup('owner'), actor = await signup(role);
        final uid = actor.auth.currentUser!.id,
            oid = owner.auth.currentUser!.id;
        expect(
          [cid, uid, oid].every((v) => RegExp(r'^[0-9a-f-]{36}$').hasMatch(v)),
          true,
        );
        await _sql(
          "insert into public.companies(id,name,company_seal_enabled)values('$cid','Synthetic SDK issuer',true);"
          "insert into public.company_members(company_id,user_id,role)values('$cid','$oid','owner'),('$cid','$uid','$role');",
        );
        final customer = await _sql('select gen_random_uuid()::text');
        final partner = await _sql('select gen_random_uuid()::text');
        final invoice = await _sql('select gen_random_uuid()::text');
        final certificate = await _sql('select gen_random_uuid()::text');
        await _sql(
          "insert into public.customers(id,company_id,name)values('$customer','$cid','Synthetic customer');"
          "insert into public.partner_companies(id,company_id,name,address)values('$partner','$cid','Synthetic supplier','Synthetic address');"
          "insert into public.payment_certificates(id,company_id,partner_company_id,period_start,period_end,gross_amount,net_amount,snapshot)values('$certificate','$cid','$partner','2026-11-01','2026-11-30',1100,1100,'{\"tax\":100}');"
          "insert into public.invoices(id,company_id,customer_id,billing_period_start,billing_period_end,grand_total,tax,snapshot)values('$invoice','$cid','$customer','2026-11-01','2026-11-30',2200,200,'{\"tax\":200}');",
        );
        for (final kind in ['invoice', 'payment_certificate']) {
          final id = kind == 'invoice' ? invoice : certificate;
          final revision = await _sql(
            kind == 'invoice'
                ? "set timezone='UTC';select updated_at::text from public.invoices where id='$id'"
                : "select revision::text from public.payment_certificates where id='$id'",
          );
          final params = {
            'p_kind': kind,
            'p_subject': id,
            'p_source_revision': revision,
          };
          final ws =
              await owner.rpc(
                    'trade_document_attachment_workspace',
                    params: params,
                  )
                  as Map;
          final payload = Map<String, dynamic>.from(ws['defaults'] as Map)
            ..addAll({
              'issue_date': '2026-11-22',
              'notes': 'Original SDK notes',
              'work_name': 'Synthetic work',
              'work_address': 'Synthetic site',
              'payment_conditions': 'Synthetic agreed terms',
              'acceptance_text': 'Agreed synthetic order',
              'order_date': '2026-11-21',
            });
          await owner.rpc(
            'save_trade_document_attachment',
            params: {...params, 'p_expected_version': 0, 'p_payload': payload},
          );
        }
        final permissions = MemberPermissionRepository.forTesting(owner);
        Future<void> grant(MemberCardAccess access) async {
          final before = await permissions.readCardGrants(uid);
          final cards = Map<String, MemberCardAccess>.from(before.cards);
          expect(cards.containsKey('trade_documents'), true);
          cards['trade_documents'] = access;
          await permissions.save(
            MemberPermissionRecord(
              userId: uid,
              displayName: 'Synthetic',
              role: role,
              permissions: const {},
              cardGrantSnapshot: before,
              cardGrants: cards,
            ),
          );
        }

        TradeDocumentCardRepository repo() {
          final r = TradeDocumentCardRepository(actor, cid);
          repos.add(r);
          return r;
        }

        await grant(MemberCardAccess.none);
        await expectLater(repo().load(), throwsA(anything));
        await grant(MemberCardAccess.read);
        final reader = repo();
        await reader.load();
        expect(reader.canEdit, false);
        expect(reader.saved, isNotEmpty);
        expect(reader.sources, isEmpty);
        final original = reader.saved.first,
            copy = await reader.copy(reader.saved.first);
        expect(copy['payload'], isA<Map>());
        await reader.verifyCopy(original, copy);
        await grant(MemberCardAccess.edit);
        final editor = repo();
        await editor.load();
        expect(editor.canEdit, true);
        expect(editor.sources, isNotEmpty);
        expect(
          editor.canGenerate,
          false,
          reason: 'The master feature is deliberately OFF',
        );
        expect(editor.parties, isEmpty);
        final source = editor.sources.firstWhere(
          (r) => r['subject_kind'] == 'payment_certificate',
        );
        final scope = TradeDocumentFormSession(
          actor,
          target: source['subject_id'],
          currentTarget: () => source['subject_id'],
        );
        sessions.add(scope);
        final attachments = TradeDocumentAttachmentRepository(
          actor,
          session: scope,
          companyId: cid,
        );
        final before = await attachments.loadWorkspace(
          subjectKind: 'payment_certificate',
          subjectId: source['subject_id'],
          sourceRevision: source['source_revision'],
        );
        expect(before['authorization']['access'], 'edit');
        final id = source['subject_id'];
        final parentBefore = await _sql(
          "select md5(to_jsonb(p)::text)from public.payment_certificates p where id='$id'",
        );
        final current = before['attachment'] as Map;
        final payload = Map<String, dynamic>.from(current['payload'] as Map);
        payload['notes'] = 'Real SDK scoped update $role';
        final saved = await attachments.save(
          subjectKind: 'payment_certificate',
          subjectId: id,
          sourceRevision: source['source_revision'],
          expectedVersion: current['version'],
          payload: payload,
        );
        expect(saved.version, (current['version'] as int) + 1);
        await expectLater(
          attachments.save(
            subjectKind: 'payment_certificate',
            subjectId: id,
            sourceRevision: source['source_revision'],
            expectedVersion: current['version'],
            payload: payload,
          ),
          throwsA(
            isA<PostgrestException>().having((e) => e.code, 'code', 'PT409'),
          ),
        );
        expect(
          await _sql(
            "select md5(to_jsonb(p)::text)from public.payment_certificates p where id='$id'",
          ),
          parentBefore,
        );
        final party =
            await owner.rpc(
                  'save_trade_company_contact',
                  params: {
                    'p_data': {
                      'id': null,
                      'name': 'Synthetic SDK party',
                      'trade_role': 'both',
                      'postal_code': null,
                      'address': null,
                      'phone': null,
                      'email': null,
                      'corporate_number': null,
                      'notes': null,
                      'representative_name': null,
                      'representative_phone': null,
                    },
                  },
                )
                as String;
        await _sql(
          "insert into private.master_feature_settings(feature_key,enabled)values('site_order_documents',true)on conflict(feature_key)do update set enabled=true",
        );
        try {
          await editor.load();
          expect(editor.canGenerate, true);
          expect(editor.parties.any((p) => p['id'] == party), true);
          for (final acceptance in [false, true]) {
            final target = '$party/$acceptance';
            final generationScope = TradeDocumentFormSession(
              actor,
              target: target,
              currentTarget: () => target,
            );
            sessions.add(generationScope);
            final generation = StandaloneTradeDocumentRepository(
              actor,
              session: generationScope,
              managedCompanyId: cid,
              useCardContext: true,
            );
            try {
              final context = await generation.load(
                tradeCompanyId: party,
                acceptance: acceptance,
              );
              expect(context['company_id'], cid);
              expect(context['actor_id'], uid);
            } finally {
              await generation.dispose();
            }
          }
        } finally {
          await _sql(
            "update private.master_feature_settings set enabled=false where feature_key='site_order_documents'",
          );
        }
        await grant(MemberCardAccess.read);
        await expectLater(
          attachments.save(
            subjectKind: 'payment_certificate',
            subjectId: id,
            sourceRevision: source['source_revision'],
            expectedVersion: saved.version,
            payload: payload,
          ),
          throwsA(anything),
        );
        await grant(MemberCardAccess.none);
        await expectLater(editor.refresh(), throwsA(anything));
        expect(editor.saved, isEmpty);
      } finally {
        for (final r in repos) {
          r.dispose();
        }
        for (final s in sessions) {
          s.dispose();
        }
        for (final c in clients) {
          await c.dispose();
        }
      }
    });
  }
}

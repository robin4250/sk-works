import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/people/company_submitted_document_repository.dart';
import 'package:sk_works/features/people/member_permission_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _DocsRouter extends http.BaseClient {
  final _inner = http.Client();
  bool loseNextPatchReply = false;
  int patches = 0;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    final int port;
    final String suffix;
    if (path.startsWith('/auth/v1/')) {
      port = 58940; suffix = path.substring('/auth/v1'.length);
    } else if (path.startsWith('/rest/v1/')) {
      port = 58941; suffix = path.substring('/rest/v1'.length);
    } else if (path.startsWith('/storage/v1/')) {
      port = 58942; suffix = path.substring('/storage/v1'.length);
    } else {
      throw StateError('Unexpected local fixture API path');
    }
    final body = await request.finalize().toBytes();
    final forwarded = http.Request(request.method, Uri(
      scheme: 'http', host: '127.0.0.1', port: port, path: suffix,
      query: request.url.hasQuery ? request.url.query : null,
    ))..headers.addAll(request.headers)
      ..bodyBytes = body;
    final response = await _inner.send(forwarded);
    if (request.method == 'PATCH') {
      patches++;
      if (loseNextPatchReply) {
        loseNextPatchReply = false;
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
  final r = await Process.run('docker', ['exec', '-i', 'sko-permissions60-db',
    'psql', '-XqAt', '-U', 'postgres', '-d', 'permissions61_company_documents_rls',
    '-v', 'ON_ERROR_STOP=1', '-c', query]);
  if (r.exitCode != 0) throw StateError('Isolated fixture setup failed: ${r.stderr}');
  return r.stdout.toString().trim();
}

void main() {
  final enabled = Platform.environment['SKO_COMPANY_DOCS61_REAL_AUTH'] == '1';
  for (final role in ['manager', 'viewer']) {
    test('real SDK company document RLS, storage and uncertain save: $role', () async {
      final clients = <SupabaseClient>[];
      Future<({SupabaseClient client, _DocsRouter router})> signup(String label) async {
        final router = _DocsRouter();
        final client = SupabaseClient('http://127.0.0.1:58941', 'local-fixture-anon',
          httpClient: router, authOptions: const AuthClientOptions(autoRefreshToken: false));
        clients.add(client);
        final email = 'docs61-${DateTime.now().microsecondsSinceEpoch}-$label@example.test';
        const password = 'Local-docs61-fixture-only';
        final created = await http.post(Uri.parse('http://127.0.0.1:58940/signup'),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}));
        expect(created.statusCode, 200);
        await client.auth.signInWithPassword(email: email, password: password);
        expect(client.auth.currentSession, isNotNull);
        return (client: client, router: router);
      }
      try {
        final owner = await signup('owner');
        final actor = await signup(role);
        final other = await signup('other');
        final cid = await _sql('select gen_random_uuid()::text');
        final ownerId = owner.client.auth.currentUser!.id;
        final uid = actor.client.auth.currentUser!.id;
        expect([cid, ownerId, uid].every((v) => RegExp(r'^[0-9a-f-]{36}$').hasMatch(v)), true);
        await _sql("""
insert into public.companies(id,name)values('$cid','SDK document company');
insert into public.company_members(company_id,user_id,role)values
('$cid','$ownerId','owner'),('$cid','$uid','$role');
""");
        final permissions = MemberPermissionRepository.forTesting(owner.client);
        Future<void> grant(MemberCardAccess mode) async {
          final prior = await permissions.readCardGrants(uid);
          final cards = Map<String, MemberCardAccess>.from(prior.cards);
          expect(cards.containsKey('company_documents'), true);
          cards['company_documents'] = mode;
          await permissions.save(MemberPermissionRecord(userId: uid,
            displayName: 'Synthetic', role: role, permissions: const {},
            cardGrantSnapshot: prior, cardGrants: cards));
        }
        final repository = CompanySubmittedDocumentRepository.forTesting(
            actor.client, companyId: cid, rlsContract61: true);
        await expectLater(repository.loadWorkspace(), throwsA(isA<PostgrestException>()));
        await grant(MemberCardAccess.read);
        var workspace = await repository.loadWorkspace();
        expect(workspace['can_edit_documents'], false);
        expect(workspace['bank_visible'], false);
        expect(workspace['can_send'], false);
        await expectLater(repository.createDocument(name: 'Forbidden'), throwsStateError);
        await grant(MemberCardAccess.edit);
        workspace = await repository.loadWorkspace();
        expect(workspace['can_edit_documents'], true);
        var document = await repository.createDocument(name: 'SDK new document');
        final id = document['id'] as String;
        document = await repository.updateMetadata(id: id, name: 'SDK changed', notes: 'notes');
        expect(document['name'], 'SDK changed');
        expect(document['notes'], 'notes');
        await owner.client.from('company_required_documents')
            .update({'notes': 'Concurrent owner update'}).eq('company_id', cid).eq('id', id);
        await expectLater(repository.updateMetadata(id: id, name: 'Stale overwrite'), throwsStateError);
        await repository.loadWorkspace();
        actor.router.loseNextPatchReply = true;
        await expectLater(repository.updateMetadata(id: id, name: 'Reply lost after commit'), throwsA(anything));
        final count = actor.router.patches;
        await expectLater(repository.updateMetadata(id: id, name: 'Unsafe retry'), throwsStateError);
        expect(actor.router.patches, count);
        workspace = await repository.loadWorkspace();
        expect((workspace['documents'] as List).single['name'], 'Reply lost after commit');
        final bytes = Uint8List.fromList([255,216,255,217]);
        document = await repository.savePhotos(id: id, retainedPaths: [],
          files: [(bytes: bytes, filename: 'test.jpg', contentType: 'image/jpeg')]);
        final path = CompanySubmittedDocumentRepository.attachmentPaths(document).single;
        expect(await repository.downloadAttachment(path), bytes);
        await grant(MemberCardAccess.none);
        await expectLater(repository.updateMetadata(id: id, name: 'Revoked'), throwsStateError);
        await expectLater(repository.downloadAttachment(path), throwsA(anything));
        await expectLater(CompanySubmittedDocumentRepository.forTesting(other.client,
          companyId: cid, rlsContract61: true).loadWorkspace(), throwsA(isA<PostgrestException>()));
        await grant(MemberCardAccess.edit);
        await repository.loadWorkspace();
        await repository.archive(id);
        workspace = await repository.loadWorkspace();
        expect(workspace['documents'], isEmpty);
        final archived = await owner.client.from('company_required_documents')
            .select('is_active').eq('company_id', cid).eq('id', id).single();
        expect(archived['is_active'], false);
      } finally {
        for (final c in clients) {
          try { await c.auth.signOut(); } finally { await c.dispose(); }
        }
      }
    }, skip: enabled ? false : 'Requires owned loopback company document fixtures.',
      timeout: const Timeout(Duration(seconds: 90)));
  }
}

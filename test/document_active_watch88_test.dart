import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_transport87.dart';

class Harness88 {
  late SupabaseClient client;
  late DocumentWarehouseTransport87 repository;
  String company = 'company';
  int workspaceReads = 0;
  final documentReads = <Map<String, dynamic>>[];
  final denied = <String>{};
  String? heldId;
  final started = Completer<void>();
  final pending = Completer<http.Response>();
  Map<String, dynamic> context() => {
    'contract_version': 1,
    'company_id': 'company',
    'actor_id': 'actor',
    'session_id': 'session',
  };
  Future<void> start() async {
    client = SupabaseClient(
      'https://fixture.example.test',
      'fixture-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        Object data;
        if (r.url.path == '/auth/v1/token') {
          String part(Object v) =>
              base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
          data = {
            'access_token':
                '${part({'alg': 'HS256'})}.${part({'sub': 'actor', 'role': 'authenticated', 'session_id': 'session', 'exp': 4102444800})}.fixture',
            'refresh_token': 'fixture',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': 'actor',
              'aud': 'authenticated',
              'role': 'authenticated',
              'email': 'fixture@example.test',
              'created_at': '2026-01-01T00:00:00Z',
              'app_metadata': {},
              'user_metadata': {},
            },
          };
        } else if (r.url.path.endsWith('/rpc/document_warehouse_workspace87')) {
          workspaceReads++;
          data = {
            ...context(),
            'capabilities': {'draft_edit': true},
            'templates': [],
            'drafts': [],
            'employees': [],
            'next_cursor': null,
          };
        } else if (r.url.path.endsWith('/rpc/document_warehouse_read87')) {
          final p = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
          documentReads.add(p);
          if (p['p_id'] == heldId) {
            if (!started.isCompleted) started.complete();
            return pending.future;
          }
          if (denied.contains(p['p_id'])) return deny(r);
          data = {
            ...context(),
            'id': p['p_id'],
            'name': 'Document',
            'version': p['p_version'],
            'revision': 1,
            'asset_id': 'flattened-only',
            'layout': [],
          };
        } else {
          return http.Response('{}', 400, request: r);
        }
        return http.Response(
          jsonEncode(data),
          200,
          request: r,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await client.auth.signInWithPassword(
      email: 'fixture@example.test',
      password: 'fixture',
    );
    repository = DocumentWarehouseTransport87(
      client,
      companyId: 'company',
      currentCompany: () => company,
    );
    await repository.load();
  }

  http.Response deny(http.Request? r) => http.Response(
    jsonEncode({
      'code': '42501',
      'message': 'warehouse_access_denied',
      'details': null,
      'hint': null,
    }),
    403,
    request:
        r ??
        http.Request(
          'POST',
          Uri.parse(
            'https://fixture.example.test/rest/v1/rpc/document_warehouse_read87',
          ),
        ),
    headers: {'content-type': 'application/json'},
  );
  Future<void> close() async {
    repository.dispose();
    await client.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Harness88 h;
  setUp(() async {
    h = Harness88();
    await h.start();
  });
  tearDown(() async => h.close());
  test(
    '80 open-read-close cycles leave zero watches and one bounded workspace request per idle poll',
    () async {
      for (var i = 0; i < 80; i++) {
        final e = await h.repository.templateVersion('template-$i', 1);
        final release = h.repository.retainDocument(
          kind: 'template',
          id: e.id,
          version: e.version,
        );
        release();
        release();
      }
      expect(h.repository.activeDocumentWatchCount, 0);
      final reads = h.documentReads.length, workspaces = h.workspaceReads;
      await h.repository.verifyActiveDocumentsNow();
      await h.repository.verifyActiveDocumentsNow();
      expect(h.documentReads.length, reads);
      expect(h.workspaceReads, workspaces + 2);
    },
  );
  test(
    'overlapping routes refcount one current version and release independently',
    () async {
      final a = h.repository.retainDocument(
            kind: 'draft',
            id: 'draft',
            version: 1,
          ),
          b = h.repository.retainDocument(
            kind: 'draft',
            id: 'draft',
            version: 1,
          );
      expect(h.repository.activeDocumentWatchCount, 1);
      a();
      await h.repository.verifyActiveDocumentsNow();
      expect(h.documentReads.length, 1);
      b();
      expect(h.repository.activeDocumentWatchCount, 0);
      await h.repository.verifyActiveDocumentsNow();
      expect(h.documentReads.length, 1);
    },
  );
  test(
    'active document revocation fails closed and clears all watches immediately',
    () async {
      h.repository.retainDocument(kind: 'draft', id: 'private', version: 1);
      h.denied.add('private');
      await h.repository.verifyActiveDocumentsNow();
      expect(h.repository.activeDocumentWatchCount, 0);
      expect(h.repository.requireCurrent, throwsStateError);
    },
  );
  test(
    'company scope change and dispose release retained document leases',
    () async {
      final release = h.repository.retainDocument(
        kind: 'draft',
        id: 'private',
        version: 1,
      );
      h.company = 'other';
      expect(h.repository.requireCurrent, throwsStateError);
      expect(h.repository.activeDocumentWatchCount, 0);
      release();
    },
  );
  test(
    'released in-flight denied reply cannot retire a different active route',
    () async {
      h.heldId = 'old';
      final old = h.repository.retainDocument(
        kind: 'draft',
        id: 'old',
        version: 1,
      );
      final verifying = h.repository.verifyActiveDocumentsNow();
      await h.started.future;
      old();
      final current = h.repository.retainDocument(
        kind: 'draft',
        id: 'current',
        version: 2,
      );
      h.pending.complete(h.deny(null));
      await verifying;
      expect(h.repository.activeDocumentWatchCount, 1);
      h.repository.requireCurrent();
      await h.repository.verifyActiveDocumentsNow();
      expect(h.documentReads.last['p_id'], 'current');
      expect(h.documentReads.last['p_version'], 2);
      current();
    },
  );
  test(
    'dispose clears the retained map even if owners release later',
    () async {
      final release = h.repository.retainDocument(
        kind: 'template',
        id: 'source',
        version: 1,
      );
      h.repository.dispose();
      expect(h.repository.activeDocumentWatchCount, 0);
      release();
    },
  );
  test(
    'released exact-key lease cannot retire a newly retained instance of the same version',
    () async {
      h.heldId = 'same';
      final old = h.repository.retainDocument(
        kind: 'draft',
        id: 'same',
        version: 1,
      );
      final verifying = h.repository.verifyActiveDocumentsNow();
      await h.started.future;
      old();
      final current = h.repository.retainDocument(
        kind: 'draft',
        id: 'same',
        version: 1,
      );
      h.pending.complete(h.deny(null));
      await verifying;
      h.repository.requireCurrent();
      expect(h.repository.activeDocumentWatchCount, 1);
      h.heldId = null;
      await h.repository.verifyActiveDocumentsNow();
      h.repository.requireCurrent();
      current();
    },
  );
}

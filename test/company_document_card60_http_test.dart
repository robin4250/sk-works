import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sk_works/features/people/company_submitted_document_repository.dart';
import 'package:sk_works/features/people/company_submitted_documents_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const company = '10000000-0000-0000-0000-000000000001';
const actor = '10000000-0000-0000-0000-000000000002';
const document = '10000000-0000-0000-0000-000000000003';
const stamp = '2026-11-21T10:00:00Z';

void main() {
  late SupabaseClient client;
  late CompanySubmittedDocumentRepository repository;
  late List<http.Request> requests;
  late Map<String, dynamic> workspace;
  late Map<String, dynamic> saved;
  var unknownSave = false;
  var saveCount = 0;

  setUp(() async {
    requests = [];
    unknownSave = false;
    saveCount = 0;
    final row = <String, dynamic>{
      'id': document,
      'name': '書類',
      'updated_at': stamp,
      'attachment_paths': <String>[],
    };
    workspace = {
      'contract_version': 2,
      'company_id': company,
      'actor_id': actor,
      'role': 'viewer',
      'access': 'edit',
      'can_edit_documents': true,
      'can_edit_company': false,
      'bank_visible': false,
      'can_send': false,
      'company': <String, dynamic>{'name': '検証会社'},
      'documents': [row],
    };
    saved = {
      'contract_version': 2,
      'company_id': company,
      'document': {...row, 'name': '変更後', 'updated_at': '2026-11-21T10:01:00Z'},
    };
    client = SupabaseClient(
      'https://fixture.example.test',
      'synthetic-anon',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        Object response;
        if (request.url.path == '/auth/v1/token') {
          String part(Object value) => base64Url
              .encode(utf8.encode(jsonEncode(value)))
              .replaceAll('=', '');
          response = {
            'access_token':
                '${part({'alg': 'HS256'})}.${part({'sub': actor, 'exp': 4102444800})}.synthetic',
            'refresh_token': 'synthetic-refresh',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': actor,
              'aud': 'authenticated',
              'role': 'authenticated',
              'email': 'fixture@example.test',
              'created_at': '2026-01-01T00:00:00Z',
              'app_metadata': <String, dynamic>{},
              'user_metadata': <String, dynamic>{},
            },
          };
        } else if (request.url.path.endsWith(
          '/rpc/company_document_card_workspace',
        )) {
          response = workspace;
        } else if (request.url.path.endsWith(
          '/rpc/write_company_document_card',
        )) {
          saveCount++;
          if (unknownSave) {
            return http.Response(
              '{"message":"unknown result"}',
              503,
              request: request,
              headers: {'content-type': 'application/json'},
            );
          }
          response = saved;
        } else {
          return http.Response(
            '{"message":"unexpected raw operation"}',
            400,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode(response),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await client.auth.signInWithPassword(
      email: 'fixture@example.test',
      password: 'synthetic-password',
    );
    repository = CompanySubmittedDocumentRepository.forTesting(
      client,
      companyId: company,
    );
    requests.clear();
  });
  tearDown(() async => client.dispose());

  testWidgets(
    'read-only delegates see documents without editing or corporate controls',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      workspace['access'] = 'read';
      workspace['can_edit_documents'] = false;
      await tester.pumpWidget(
        MaterialApp(
          home: CompanySubmittedDocumentsPage(
            companyId: company,
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('会社情報'), findsOneWidget);
      expect(find.text('書類'), findsWidgets);
      expect(find.byTooltip('書類種類を追加'), findsNothing);
      expect(find.byTooltip('会社提出書類を送信'), findsNothing);
      expect(find.text('編集'), findsNothing);
      expect(find.text('一覧から削除'), findsNothing);
      expect(find.text('会社データを保存'), findsNothing);
      expect(find.text('会社角印'), findsNothing);
      final fields = tester.widgetList<TextField>(find.byType(TextField));
      expect(fields, isNotEmpty);
      expect(fields.every((field) => field.readOnly), true);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'scoped document saves use exact company and loaded CAS through dedicated RPC',
    () async {
      await repository.loadWorkspace();
      await repository.updateMetadata(id: document, name: '変更後');
      final request = requests.last;
      expect(request.url.path, endsWith('/rpc/write_company_document_card'));
      final body = jsonDecode(request.body) as Map;
      expect(body['p_company_id'], company);
      expect(body['p_document_id'], document);
      expect(body['p_expected_updated_at'], stamp);
      expect(body['p_operation'], 'metadata');
      expect(request.headers['Authorization'], startsWith('Bearer '));
      expect(
        requests.any((r) => r.url.path.endsWith('/company_required_documents')),
        false,
      );
    },
  );

  test(
    'company mismatch and inconsistent permissions fail before editing',
    () async {
      workspace['company_id'] = '10000000-0000-0000-0000-000000000009';
      await expectLater(repository.loadWorkspace(), throwsStateError);
      await expectLater(
        repository.createDocument(name: '禁止'),
        throwsStateError,
      );
      expect(saveCount, 0);
    },
  );

  test(
    'viewer cannot accept a workspace claiming corporate administration',
    () async {
      workspace['can_edit_company'] = true;
      await expectLater(repository.loadWorkspace(), throwsStateError);
      expect(saveCount, 0);
    },
  );

  test(
    'unknown save outcome blocks repeat until workspace is reloaded',
    () async {
      await repository.loadWorkspace();
      unknownSave = true;
      await expectLater(
        repository.createDocument(name: '新規'),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        repository.createDocument(name: '新規'),
        throwsStateError,
      );
      expect(saveCount, 1);
      unknownSave = false;
      await repository.loadWorkspace();
      await repository.createDocument(name: '照合後の新規');
      expect(saveCount, 2);
    },
  );

  test(
    'wrong save receipt cannot become success or authorize another save',
    () async {
      await repository.loadWorkspace();
      saved['company_id'] = 'other';
      await expectLater(repository.archive(document), throwsStateError);
      await expectLater(repository.archive(document), throwsStateError);
      expect(saveCount, 1);
    },
  );
}

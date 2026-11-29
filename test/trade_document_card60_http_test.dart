import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/shared/trade_document_card_repository.dart';
import 'package:sk_works/features/shared/trade_document_card_page.dart';
import 'package:sk_works/features/shared/document_creation_party_page86.dart';

const actor = '10000000-0000-4000-8000-000000000001',
    company = '10000000-0000-4000-8000-000000000002',
    sid = '30000000-0000-4000-8000-000000000001',
    subject = '40000000-0000-4000-8000-000000000001';
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late TradeDocumentCardRepository repo;
  late List<String> calls;
  late String mode, receiptCompany;
  late bool archived;
  var pageDisposed = false;
  final row = {
    'subject_kind': 'invoice',
    'subject_id': subject,
    'version': 1,
    'source_revision': 'revision1',
    'month': '2026-10',
    'counterparty_name': 'Saved party',
    'archived': false,
  };
  Map<String, dynamic> scope() => {
    'contract_version': 2,
    'actor_id': actor,
    'session_id': sid,
    'company_id': receiptCompany,
    'card': 'trade_documents',
    'role': 'viewer',
    'access': mode,
    'can_edit': mode == 'edit',
    'can_administer': false,
  };
  setUp(() async {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    calls = [];
    mode = 'read';
    receiptCompany = company;
    archived = false;
    pageDisposed = false;
    String part(Object x) =>
        base64Url.encode(utf8.encode(jsonEncode(x))).replaceAll('=', '');
    final token =
        '${part({'alg': 'HS256'})}.${part({'sub': actor, 'session_id': sid, 'role': 'authenticated', 'exp': 4102444800})}.synthetic';
    client = SupabaseClient(
      'https://fixture.invalid',
      'synthetic-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        Object raw;
        if (r.url.path.endsWith('/auth/v1/token')) {
          raw = {
            'access_token': token,
            'refresh_token': 'synthetic',
            'expires_in': 3600,
            'token_type': 'bearer',
            'user': {
              'id': actor,
              'aud': 'authenticated',
              'role': 'authenticated',
              'created_at': '2026-01-01T00:00:00Z',
            },
          };
        } else {
          final name = r.url.path.split('/').last;
          calls.add(name);
          final params = jsonDecode(r.body) as Map;
          expect(params['p_company_id'], company);
          expect(
            r.headers['Authorization'] ?? r.headers['authorization'],
            'Bearer $token',
          );
          raw = switch (name) {
            'trade_document_access61' => scope(),
            'trade_document_saved_rows61' => {
              ...scope(),
              'rows': [row],
            },
            'trade_document_source_rows61' => {...scope(), 'rows': []},
            'trade_company_document_parties61' => [
              {'id': subject, 'name': 'Minimal party', 'trade_role': 'both'},
            ],
            'trade_document_generate_access61' => {
              'contract_version': 1,
              'context_contract_version': 1,
              'role': 'viewer',
              'actor_id': actor,
              'company_id': company,
              'session_id': sid,
              'can_generate': true,
              'master_enabled': true,
            },
            'trade_document_saved_copy61' => {
              ...scope(),
              ...row,
              'archived': archived,
              'payload': {
                'version': 1,
                'kind': 'acceptance',
                'month': '2026-10',
                'issuer': {'name': 'Stored issuer'},
                'counterparty': {'name': 'Stored party'},
                'company_seal_enabled': false,
                'company_seal_snapshot': {
                  'version': 1,
                  'style': 'legacy',
                  'name': 'Stored issuer',
                },
              },
            },
            _ => throw StateError('Unexpected endpoint $name'),
          };
        }
        return http.Response(
          jsonEncode(raw),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.signInWithPassword(
      email: 'fixture@example.invalid',
      password: 'synthetic',
    );
    repo = TradeDocumentCardRepository(client, company);
  });
  tearDown(() async {
    if (!pageDisposed) repo.dispose();
    await client.dispose();
  });
  testWidgets(
    'read loads saved originals only, without directory or generation APIs',
    (t) async {
      await t.runAsync(repo.load);
      expect(repo.canEdit, false);
      expect(repo.canGenerate, false);
      expect(repo.saved.single['counterparty_name'], 'Saved party');
      expect(calls, ['trade_document_saved_rows61']);
    },
  );
  testWidgets(
    'explicit edit reads only purpose-scoped targets and minimal parties',
    (t) async {
      mode = 'edit';
      await t.runAsync(repo.load);
      expect(repo.canEdit, true);
      expect(repo.canGenerate, true);
      expect(calls, [
        'trade_document_saved_rows61',
        'trade_document_source_rows61',
        'trade_document_generate_access61',
        'trade_company_document_parties61',
        'trade_document_access61',
      ]);
      final lease = TradeDocumentCardGenerationLease(repo, subject, true);
      expect(lease.requireCurrent, returnsNormally);
      lease.dispose();
    },
  );
  testWidgets(
    'foreign company receipt retires page without reading other APIs',
    (t) async {
      receiptCompany = subject;
      await t.runAsync(() => expectLater(repo.load(), throwsStateError));
      expect(repo.saved, isEmpty);
      expect(repo.requireCurrent, throwsStateError);
      expect(calls, ['trade_document_saved_rows61']);
    },
  );
  testWidgets(
    'read downgrade after opening an edit page invalidates retained operations',
    (t) async {
      mode = 'edit';
      await t.runAsync(repo.load);
      mode = 'read';
      await t.runAsync(() => expectLater(repo.refresh(), throwsStateError));
      expect(repo.requireCurrent, throwsStateError);
      expect(repo.saved, isEmpty);
    },
  );
  testWidgets(
    'archival status changing before output rejects the retained original',
    (t) async {
      await t.runAsync(repo.load);
      final original = (await t.runAsync(() => repo.copy(row)))!;
      archived = true;
      await t.runAsync(
        () => expectLater(repo.verifyCopy(row, original), throwsStateError),
      );
      expect(repo.requireCurrent, throwsStateError);
    },
  );
  testWidgets('read page exposes saved list and no creation buttons', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: TradeDocumentCardPage(
          companyId: company,
          repositoryOverride: repo,
        ),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pumpAndSettle();
    expect(find.text('Saved party · 2026-10'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    // The page owns its supplied repository, as production routes do.
    await t.pumpWidget(const SizedBox.shrink());
    pageDisposed = true;
  });
  testWidgets(
    'edit creation uses full-page company selection and back performs no generation',
    (t) async {
      mode = 'edit';
      await t.pumpWidget(
        MaterialApp(
          home: TradeDocumentCardPage(
            companyId: company,
            repositoryOverride: repo,
          ),
        ),
      );
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pumpAndSettle();
      expect(find.text('注文書を作成'), findsOneWidget);
      await t.tap(find.text('注文書を作成'));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(
        find.byType(DocumentCreationPartyPage86<Map<String, dynamic>>),
        findsOneWidget,
      );
      await t.enterText(find.byType(TextField), 'Minimal');
      await t.pump();
      expect(find.text('Minimal party'), findsOneWidget);
      await t.tap(find.byType(BackButton));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pumpAndSettle();
      expect(find.text('Saved party · 2026-10'), findsOneWidget);
      expect(
        calls.every(
          (name) => const {
            'trade_document_saved_rows61',
            'trade_document_source_rows61',
            'trade_document_generate_access61',
            'trade_company_document_parties61',
            'trade_document_access61',
          }.contains(name),
        ),
        isTrue,
        reason:
            'Cancelling selection must not request a document body or invoke writes',
      );
      await t.pumpWidget(const SizedBox.shrink());
      pageDisposed = true;
    },
  );
}

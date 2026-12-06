import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/worker_document_repository.dart';
import 'package:sk_works/features/people/worker_document_page.dart';
import 'package:sk_works/features/people/employee_form_receipts113_page.dart';

Map<String, dynamic> workspace({
  String worker = 'worker',
  String stage = 'employee_signed_waiting_other_signers',
}) => {
  'contract_version': 1,
  'company_id': 'company',
  'worker_id': worker,
  'worker_name': '動作確認社員',
  'tasks': [
    {
      'requirement_id': 'form-a',
      'name': '確認用契約書',
      'version_id': 'version-a',
      'saved_at': '2026-11-29T00:30:00Z',
      'stage': stage,
      'status_label': null,
      'receipt_available': true,
    },
    {
      'requirement_id': 'form-b',
      'name': '確認用未登録書類',
      'version_id': null,
      'saved_at': null,
      'stage': 'not_started',
      'status_label': null,
      'receipt_available': false,
    },
  ],
};
Map<String, dynamic> receipt() {
  final pdf = utf8.encode('%PDF-1.4 TEST ONLY NO AGREEMENT STORED RECEIPT');
  return {
    'contract_version': 1,
    'company_id': 'company',
    'worker_id': 'worker',
    'version_id': 'version-a',
    'receipt_id': 'receipt-a',
    'aggregate_receipt_id': 'aggregate-a',
    'stage': 'needs_reconfirmation',
    'pdf_base64': base64Encode(pdf),
    'pdf_sha256': sha256.convert(pdf).toString(),
    'manifest': {},
    'manifest_sha256': 'a' * 64,
  };
}

class _ReadOnlyRepository extends WorkerDocumentRepository {
  _ReadOnlyRepository(super.client) : super.forTesting();
  final auth = StreamController<AuthState>.broadcast();
  final requests = <Map<String, dynamic>>[];
  @override
  String get actorId => 'test-read-actor';
  @override
  Stream<AuthState> get attachmentAuthChanges => auth.stream;
  @override
  Future<bool Function()> captureAttachmentReadScope() async =>
      () => true;
  @override
  Future<bool> canManageRequirements() async => false;
  @override
  Future<bool> canManageStatuses() async => false;
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll({
    bool includeHiddenRequirements = false,
  }) async => {
    'workers': [
      {'id': 'worker', 'company_id': 'company', 'name': '動作確認社員'},
    ],
    'requirements': [],
    'statuses': [],
  };
  @override
  Future<Map<String, dynamic>> warehouseRequest104(
    String action, [
    Map<String, dynamic> value = const {},
  ]) async {
    if (action != 'records_workspace') {
      throw StateError('Unexpected fixture request');
    }
    requests.add(value);
    return workspace();
  }
}

void main() {
  test('selected employee scope and incomplete status are preserved', () {
    final value = EmployeeFormRecords113.parse(
      workspace(),
      companyId: 'company',
      workerId: 'worker',
    );
    expect(value.tasks.first.stage, 'employee_signed_waiting_other_signers');
    expect(value.tasks.first.savedAtLabel, '保存：2026/11/29 09:30（日本時間）');
    expect(value.tasks.last.receiptAvailable, isFalse);
    expect(
      () => EmployeeFormRecords113.parse(
        workspace(),
        companyId: 'other',
        workerId: 'worker',
      ),
      throwsFormatException,
    );
    expect(
      () => EmployeeFormRecords113.parse(
        workspace(),
        companyId: 'company',
        workerId: 'other',
      ),
      throwsFormatException,
    );
  });
  test(
    'duplicate or malformed task evidence is never normalized into completion',
    () {
      final duplicate = workspace();
      (duplicate['tasks'] as List).add((duplicate['tasks'] as List).first);
      expect(
        () => EmployeeFormRecords113.parse(
          duplicate,
          companyId: 'company',
          workerId: 'worker',
        ),
        throwsFormatException,
      );
      final wrong = workspace();
      (wrong['tasks'] as List).first['receipt_available'] = true;
      (wrong['tasks'] as List).first['version_id'] = null;
      expect(
        () => EmployeeFormRecords113.parse(
          wrong,
          companyId: 'company',
          workerId: 'worker',
        ),
        throwsFormatException,
      );
    },
  );
  test(
    'a completed stage cannot replace a missing authoritative PDF receipt',
    () {
      final row = workspace(stage: 'finally_registered');
      (row['tasks'] as List).first['receipt_available'] = false;
      expect(
        () => EmployeeFormRecords113.parse(
          row,
          companyId: 'company',
          workerId: 'worker',
        ),
        throwsFormatException,
      );
    },
  );

  test(
    'stored historical PDF requires exact worker/version and SHA without old host session',
    () {
      final row = receipt();
      expect(
        validatedEmployeeReceipt113(
          row,
          companyId: 'company',
          workerId: 'worker',
          versionId: 'version-a',
        )['stage'],
        'needs_reconfirmation',
      );
      expect(
        () => validatedEmployeeReceipt113(
          row,
          companyId: 'company',
          workerId: 'worker',
          versionId: 'wrong',
        ),
        throwsFormatException,
      );
      expect(
        () => validatedEmployeeReceipt113(
          {...row, 'worker_id': 'other'},
          companyId: 'company',
          workerId: 'worker',
          versionId: 'version-a',
        ),
        throwsFormatException,
      );
      expect(
        () => validatedEmployeeReceipt113(
          {...row, 'pdf_sha256': 'b' * 64},
          companyId: 'company',
          workerId: 'worker',
          versionId: 'version-a',
        ),
        throwsFormatException,
      );
    },
  );

  late StreamController<Object?> auth;
  late SupabaseClient repositoryClient;
  late _ReadOnlyRepository parentRepo;
  bool current = true;
  setUp(() {
    auth = StreamController<Object?>.broadcast();
    current = true;
    repositoryClient = SupabaseClient(
      'https://synthetic.invalid',
      'fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    parentRepo = _ReadOnlyRepository(repositoryClient);
  });
  tearDown(() async {
    await auth.close();
    await parentRepo.auth.close();
    await repositoryClient.dispose();
  });
  Widget page(EmployeeRecordsRequest113 request, {String worker = 'worker'}) =>
      MaterialApp(
        home: EmployeeFormReceipts113Page(
          companyId: 'company',
          workerId: worker,
          request: request,
          captureScope: () async =>
              () => current,
          authChanges: auth.stream,
        ),
      );
  testWidgets(
    'partial and missing receipts remain distinct and only selected worker is requested',
    (t) async {
      final calls = <Map<String, dynamic>>[];
      await t.pumpWidget(
        page((action, value) async {
          expect(action, 'records_workspace');
          calls.add(value);
          return workspace();
        }),
      );
      await t.pumpAndSettle();
      expect(calls, [
        {'worker_id': 'worker'},
      ]);
      expect(find.text('動作確認社員'), findsOneWidget);
      expect(find.text('本人の本サイン保存済み・ほかの署名待ち'), findsOneWidget);
      expect(find.text('本登録済み'), findsNothing);
      expect(find.text('保存済みの署名PDFを確認'), findsOneWidget);
      expect(find.text('本サインPDFはまだ保存されていません。'), findsOneWidget);
    },
  );
  testWidgets(
    'denied current permission shows unknown retrieval without completed claims',
    (t) async {
      await t.pumpWidget(
        page((_, __) async => throw StateError('TEST ONLY permission denied')),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('閲覧権限を確認してください'), findsOneWidget);
      expect(find.text('本登録済み'), findsNothing);
      expect(find.text('動作確認社員'), findsNothing);
    },
  );
  testWidgets(
    'authentication change immediately removes selected employee records',
    (t) async {
      await t.pumpWidget(page((_, __) async => workspace()));
      await t.pumpAndSettle();
      current = false;
      auth.add(null);
      await t.pumpAndSettle();
      expect(find.text('動作確認社員'), findsNothing);
      expect(find.text('確認用契約書'), findsNothing);
      expect(find.textContaining('画面を閉じて開き直してください'), findsOneWidget);
    },
  );
  testWidgets(
    'changing selected worker cannot display the previous worker cached records',
    (t) async {
      var reads = 0;
      Future<Map<String, dynamic>> request(
        String _,
        Map<String, dynamic> __,
      ) async {
        reads++;
        return workspace();
      }

      await t.pumpWidget(page(request));
      await t.pumpAndSettle();
      await t.pumpWidget(page(request, worker: 'other'));
      await t.pumpAndSettle();
      expect(find.text('動作確認社員'), findsNothing);
      expect(reads, 1);
    },
  );
  testWidgets(
    'read-only management entry requests records only after a worker is selected',
    (t) async {
      final repo = parentRepo;
      await t.binding.setSurfaceSize(const Size(1024, 1366));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          home: WorkerDocumentPage(
            view: WorkerDocumentView.workers,
            repositoryOverride: repo,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('選択した社員の署名記録'), findsNothing);
      expect(repo.requests, isEmpty);
      await t.tap(find.byKey(const ValueKey('document-worker-picker136')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      await t.tap(find.text('選択した社員の署名記録'));
      await t.pumpAndSettle();
      expect(find.text('社員の署名記録'), findsOneWidget);
      expect(repo.requests, [
        {'worker_id': 'worker'},
      ]);
      // Dispose the pushed page before awaiting its broadcast auth fixture close.
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    },
  );
  testWidgets(
    'continuation requires explicit current-host permission from records response',
    (t) async {
      var allowed = false;
      final continued = <String>[];
      await t.pumpWidget(
        MaterialApp(
          home: EmployeeFormReceipts113Page(
            companyId: 'company',
            workerId: 'worker',
            captureScope: () async =>
                () => current,
            authChanges: auth.stream,
            request: (_, __) async {
              final row = workspace();
              (row['tasks'] as List).first.addAll({
                'handoff_id': 'claimed-handoff',
                'continue_available': allowed,
              });
              return row;
            },
            onContinue: (handoff) async => continued.add(handoff),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('この端末で保存処理を再開'), findsNothing);
      allowed = true;
      await t.tap(find.byTooltip('再読み込み'));
      await t.pumpAndSettle();
      await t.tap(find.text('この端末で保存処理を再開'));
      await t.pumpAndSettle();
      expect(continued, ['claimed-handoff']);
      allowed = false;
      await t.tap(find.byTooltip('再読み込み'));
      await t.pumpAndSettle();
      expect(find.text('この端末で保存処理を再開'), findsNothing);
    },
  );
}

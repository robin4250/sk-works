import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/form_signature_pad105.dart';
import 'package:sk_works/features/people/role_sign110_page.dart';
import 'package:sk_works/features/people/worker_document_repository.dart';

const company = '11111111-1111-4111-8111-111111111111',
    worker = '22222222-2222-4222-8222-222222222222',
    invitation = '33333333-3333-4333-8333-333333333333',
    version = '44444444-4444-4444-8444-444444444444';
Map<String, dynamic> session(String role, {bool? idRequired}) {
  final source = utf8.encode('%PDF-1.4 TEST ONLY NO AGREEMENT\n');
  final values = {'name': '動作確認社員'};
  return {
    'contract_version': 1,
    'company_id': company,
    'worker_id': worker,
    'invitation_id': invitation,
    'version_id': version,
    'signer_role': role,
    'manifest_sha256': 'a' * 64,
    'identity_required': idRequired ?? role == 'guarantor',
    'stage': 'awaiting_independent_signer',
    'manifest': {
      'company_id': company,
      'worker_id': worker,
      'version_id': version,
      'signer_role': role,
      'version_manifest_sha256': 'b' * 64,
    },
    'source_document': {
      'original_pdf_base64': base64Encode(source),
      'manifest_sha256': 'b' * 64,
      'values': values,
      'layout': [
        {
          'id': 'name',
          'kind': 'text',
          'page': 1,
          'x': 10,
          'y': 10,
          'width': 100,
          'height': 20,
          'font_size': 12,
          'rotation': 0,
          'text': '',
        },
      ],
      'manifest': {
        'company_id': company,
        'worker_id': worker,
        'requirement_id': 'requirement-test',
        'source_sha256': sha256.convert(source).toString(),
        'stage': 'provisionally_signed',
        'values': values,
        'identity_snapshot': {'worker.name': '動作確認社員'},
        'field_policy_snapshot': {
          'reviewed': true,
          'fields': [
            {'key': 'name'},
          ],
        },
      },
    },
  };
}

Map<String, dynamic> result(String role, String stage) => {
  'contract_version': 1,
  'company_id': company,
  'worker_id': worker,
  'invitation_id': invitation,
  'signer_role': role,
  'stage': stage,
  'receipt_id': stage == 'independent_signer_recorded' ? 'receipt-test' : null,
  'document_completed': false,
};
RoleIdentityFile110 testId() => RoleIdentityFile110(
  'TEST ONLY.pdf',
  Uint8List.fromList([
    ...utf8.encode('%PDF-1.4 TEST ONLY ID\n'),
    ...List.filled(80, 0),
  ]),
);

class _Repository extends WorkerDocumentRepository {
  _Repository(super.client) : super.forTesting();
  final auth = StreamController<AuthState>.broadcast();
  String role = 'guarantor', stage = 'awaiting_trusted_render';
  bool current = true;
  final calls = <({String action, Map<String, dynamic> value})>[];
  @override
  Future<bool Function()> captureAttachmentReadScope() async =>
      () => current;
  @override
  Stream<AuthState> get attachmentAuthChanges => auth.stream;
  @override
  Future<Map<String, dynamic>> warehouseRequest104(
    String action, [
    Map<String, dynamic> value = const {},
  ]) async {
    calls.add((action: action, value: Map.of(value)));
    if ({'role_claim', 'role_read', 'role_prepare'}.contains(action)) {
      return session(role);
    }
    if (action == 'role_result') return result(role, stage);
    if (action == 'role_workspace') {
      return {
        'contract_version': 1,
        'company_id': company,
        'worker_id': worker,
        'roles': [
          {
            'version_id': version,
            'signer_role': role,
            'name': '確認用書類',
            'stage': 'not_started',
          },
        ],
      };
    }
    throw StateError('Unexpected action');
  }
}

void main() {
  test(
    'role identity stays separate from employee and guarantor ID is required',
    () {
      final s = RoleSession110.parse(session('guarantor'), company);
      expect(s.document.person, '動作確認社員');
      expect(
        s.validateIdentity({'name': '動作確認保証人', 'address': '確認用住所'}, null),
        contains('身分証'),
      );
      expect(
        s.validateIdentity({
          'name': '動作確認保証人',
          'address': '確認用住所',
          'identity_document_type': '確認用',
        }, testId()),
        isNull,
      );
      expect(
        () => RoleSession110.parse(
          session('guarantor', idRequired: false),
          company,
        ),
        throwsFormatException,
      );
    },
  );
  test(
    'guardian ID follows reviewed policy and files have size/type checks',
    () {
      final s = RoleSession110.parse(
        session('guardian', idRequired: true),
        company,
      );
      expect(
        s.validateIdentity({'name': '動作確認親権者', 'address': '確認用住所'}, null),
        contains('身分証'),
      );
      final optional = RoleSession110.parse(
        session('guardian', idRequired: false),
        company,
      );
      expect(
        optional.validateIdentity({
          'name': '動作確認親権者',
          'address': '確認用住所',
        }, null),
        isNull,
      );
      expect(
        () => RoleIdentityFile110('wrong.txt', Uint8List(80)),
        throwsFormatException,
      );
      expect(
        () => RoleIdentityFile110('large.pdf', Uint8List(8388609)),
        throwsFormatException,
      );
    },
  );
  test('cross-company and substituted role metadata cannot be signed', () {
    expect(
      () => RoleSession110.parse(session('company'), 'other'),
      throwsFormatException,
    );
    final wrong = session('guardian');
    (wrong['manifest'] as Map)['signer_role'] = 'company';
    expect(() => RoleSession110.parse(wrong, company), throwsFormatException);
  });
  test(
    'stored independent receipt verifies PDF hash and exact role identity',
    () {
      final s = RoleSession110.parse(session('guarantor'), company);
      final pdf = utf8.encode('%PDF-1.4 TEST ONLY STORED ROLE RECEIPT');
      final hash = sha256.convert(pdf).toString();
      final row = {
        ...result('guarantor', 'independent_signer_recorded'),
        'pdf_base64': base64Encode(pdf),
        'pdf_sha256': hash,
        'manifest_sha256': 'c' * 64,
        'manifest': {
          'company_id': company,
          'worker_id': worker,
          'signer_role': 'guarantor',
          'version_id': version,
          'pdf_sha256': hash,
        },
      };
      expect(verifiedRoleReceipt110(row, s, company), pdf);
      expect(
        () => verifiedRoleReceipt110(
          {...row, 'signer_role': 'guardian'},
          s,
          company,
        ),
        throwsFormatException,
      );
      expect(
        () => verifiedRoleReceipt110(
          {
            ...row,
            'pdf_base64': base64Encode(
              utf8.encode('changed PDF bytes TEST ONLY'),
            ),
          },
          s,
          company,
        ),
        throwsFormatException,
      );
    },
  );

  late SupabaseClient client;
  late _Repository repo;
  setUp(() {
    client = SupabaseClient(
      'https://synthetic.invalid',
      'fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repo = _Repository(client);
  });
  tearDown(() async {
    await repo.auth.close();
    await client.dispose();
  });
  Future<void> open(
    WidgetTester t,
    RoleSubmit110 submit, {
    String? handoff,
  }) async {
    await t.binding.setSurfaceSize(const Size(1024, 1366));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: RoleSign110Page(
          repository: repo,
          companyId: company,
          submit: submit,
          handoffId: handoff,
          previewForTesting: (_, doc) async => true,
          pickIdentityForTesting: () async => testId(),
          captureForTesting: (_, name) async => FormInk105([
            [
              for (var i = 0; i < 14; i++)
                Offset(.1 + i * .04, .2 + (i % 2) * .4),
            ],
          ], Uint8List.fromList([1, 2, 3])),
        ),
      ),
    );
    await t.pumpAndSettle();
    if (handoff == null) {
      await t.enterText(find.byType(TextField), 'x' * 43);
      await t.tap(find.text('署名用書類を開く'));
    } else {
      await t.tap(find.text('本人が署名する'));
    }
    await t.pumpAndSettle();
  }

  Future<void> fields(WidgetTester t, {bool upload = true}) async {
    await t.tap(find.text('署名者本人が書類を確認'));
    await t.pumpAndSettle();
    for (final e in {
      'name': '動作確認保証人',
      if (repo.role != 'company') 'address': '確認用住所',
      if (repo.role != 'company') 'identity_document_type': '確認用身分証',
    }.entries) {
      final f = find.byKey(ValueKey('role-identity110-${e.key}'));
      await t.ensureVisible(f);
      await t.enterText(f, e.value);
    }
    if (upload && repo.role != 'company') {
      await t.ensureVisible(find.text('本人の身分証を選択'));
      await t.tap(find.text('本人の身分証を選択'));
      await t.pumpAndSettle();
    }
    for (final key in ['role-signer-confirm110', 'role-host-witness110']) {
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
    }
  }

  Future<void> save(WidgetTester t) async {
    await t.ensureVisible(find.text('署名者本人がPencilで本サインする'));
    await t.tap(find.text('署名者本人がPencilで本サインする'));
    await t.pumpAndSettle();
  }

  testWidgets(
    'missing guarantor ID cannot submit; pending saved role is never document completion',
    (t) async {
      final sent = <Map<String, dynamic>>[];
      await open(t, (body) async {
        sent.add(body);
        return result('guarantor', 'awaiting_trusted_render');
      });
      await fields(t, upload: false);
      await save(t);
      expect(sent, isEmpty);
      expect(find.textContaining('身分証と、身分証の種類'), findsOneWidget);
      await t.ensureVisible(find.text('本人の身分証を選択'));
      await t.tap(find.text('本人の身分証を選択'));
      await t.pumpAndSettle();
      final witness = find.byKey(const ValueKey('role-host-witness110'));
      expect(t.widget<CheckboxListTile>(witness).value, isFalse);
      await t.ensureVisible(witness);
      await t.tap(witness);
      await t.pumpAndSettle();
      final confirm = find.byKey(const ValueKey('role-signer-confirm110'));
      await t.ensureVisible(confirm);
      await t.tap(confirm);
      await t.pumpAndSettle();
      await save(t);
      expect(sent, hasLength(1));
      expect(sent.single['declared_identity']['name'], '動作確認保証人');
      expect(sent.single['identity_mime'], 'application/pdf');
      expect(
        sent.single.containsKey('company_issuer_self_confirmation'),
        isFalse,
      );
      expect(find.textContaining('保存の完了はまだ確認'), findsOneWidget);
      repo.stage = 'independent_signer_recorded';
      await t.tap(find.text('署名の保存結果を確認'));
      await t.pumpAndSettle();
      expect(find.textContaining('この署名者の本サインを保存しました'), findsOneWidget);
      expect(find.text('本登録が完了しました。'), findsNothing);
    },
  );
  testWidgets('company issuer requires actual-account self confirmation', (
    t,
  ) async {
    repo.role = 'company';
    final sent = <Map<String, dynamic>>[];
    await open(t, (body) async {
      sent.add(body);
      return result('company', 'independent_signer_recorded');
    });
    await fields(t);
    await t.ensureVisible(find.text('署名者本人がPencilで本サインする'));
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, '署名者本人がPencilで本サインする'),
          )
          .onPressed,
      isNull,
    );
    await t.tap(find.byKey(const ValueKey('role-company-self110')));
    await t.pumpAndSettle();
    await save(t);
    expect(sent.single['company_issuer_self_confirmation'], isTrue);
    expect(sent.single.containsKey('identity_base64'), isFalse);
  });
  testWidgets(
    'authorized bundle prepares role without entering a UUID; retry keeps exact ID and ink',
    (t) async {
      final sent = <Map<String, dynamic>>[];
      await open(t, (body) async {
        sent.add(body);
        if (sent.length == 1) throw StateError('TEST ONLY uncertain');
        return result('guarantor', 'independent_signer_recorded');
      }, handoff: 'authorized-bundle');
      final prepare = repo.calls
          .singleWhere((e) => e.action == 'role_prepare')
          .value;
      expect(prepare['handoff_id'], 'authorized-bundle');
      expect((prepare['code'] as String).length, 43);
      await fields(t);
      await save(t);
      await t.ensureVisible(find.text('同じ署名と身分証で保存を再試行'));
      await t.tap(find.text('同じ署名と身分証で保存を再試行'));
      await t.pumpAndSettle();
      expect(sent, hasLength(2));
      expect(sent.first, equals(sent.last));
    },
  );
  testWidgets(
    'authentication change clears independent identity and ID filename',
    (t) async {
      await open(
        t,
        (_) async => result('guarantor', 'awaiting_trusted_render'),
      );
      await fields(t);
      await save(t);
      repo.current = false;
      repo.auth.add(AuthState(AuthChangeEvent.signedOut, null));
      await t.pumpAndSettle();
      expect(find.textContaining('TEST ONLY.pdf'), findsNothing);
      expect(find.text('動作確認社員'), findsNothing);
      expect(find.textContaining('会社のアカウントで開き直して'), findsOneWidget);
    },
  );
  testWidgets(
    'only an authoritative aggregate receipt allows whole-document completion',
    (t) async {
      repo.role = 'company';
      await open(
        t,
        (_) async => {
          ...result('company', 'finally_registered'),
          'receipt_id': 'role-receipt-test',
          'document_completed': true,
          'aggregate_receipt_id': 'aggregate-receipt-test',
        },
      );
      await fields(t);
      await t.ensureVisible(find.byKey(const ValueKey('role-company-self110')));
      await t.tap(find.byKey(const ValueKey('role-company-self110')));
      await t.pumpAndSettle();
      await save(t);
      expect(find.textContaining('対象書類の本登録が完了しました'), findsOneWidget);
    },
  );
  testWidgets(
    'a completed status without aggregate evidence remains uncertain',
    (t) async {
      repo.role = 'company';
      await open(
        t,
        (_) async => {
          ...result('company', 'finally_registered'),
          'receipt_id': 'role-receipt-test',
          'document_completed': false,
        },
      );
      await fields(t);
      await t.ensureVisible(find.byKey(const ValueKey('role-company-self110')));
      await t.tap(find.byKey(const ValueKey('role-company-self110')));
      await t.pumpAndSettle();
      await save(t);
      expect(find.textContaining('対象書類の本登録が完了しました'), findsNothing);
      expect(find.textContaining('署名を取り直さず'), findsOneWidget);
    },
  );
  testWidgets(
    'stored independent role resumes aggregate without reusing or recapturing identity and ink',
    (t) async {
      repo.stage = 'independent_signer_recorded';
      final sent = <Map<String, dynamic>>[];
      await open(t, (body) async {
        sent.add(body);
        if (sent.length < 3) throw StateError('TEST ONLY aggregate pending');
        return {
          ...result('guarantor', 'finally_registered'),
          'receipt_id': 'role-receipt-test',
          'document_completed': true,
          'aggregate_receipt_id': 'aggregate-test',
        };
      });
      await fields(t);
      await save(t);
      await t.ensureVisible(find.text('同じ署名と身分証で保存を再試行'));
      await t.tap(find.text('同じ署名と身分証で保存を再試行'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('本登録の保存処理を再開'));
      await t.tap(find.text('本登録の保存処理を再開'));
      await t.pumpAndSettle();
      expect(sent, hasLength(3));
      expect(sent[1], equals(sent[2]));
      expect(sent[1].keys.toSet(), {
        'resume',
        'invitation_id',
        'operation_id',
        'render_token',
      });
      expect(sent[1]['resume'], isTrue);
      expect(find.textContaining('対象書類の本登録が完了しました'), findsOneWidget);
    },
  );
}

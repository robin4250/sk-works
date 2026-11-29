import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/form_signature_pad105.dart';
import 'package:sk_works/features/people/tablet_sign107_page.dart';
import 'package:sk_works/features/people/worker_document_repository.dart';

const company = '11111111-1111-4111-8111-111111111111';
const worker = '22222222-2222-4222-8222-222222222222';
const handoff = '33333333-3333-4333-8333-333333333333';
const version = '44444444-4444-4444-8444-444444444444';
const requirement = '55555555-5555-4555-8555-555555555555';
const receipt = '66666666-6666-4666-8666-666666666666';
Map<String, dynamic> bundle() {
  final source = utf8.encode('%PDF-1.4 TEST ONLY NO AGREEMENT\n');
  final values = {'name': '動作確認専用'};
  return {
    'contract_version': 1,
    'company_id': company,
    'worker_id': worker,
    'handoff_id': handoff,
    'manifest_sha256': 'a' * 64,
    'stage': 'awaiting_company_ipad',
    'manifest': {
      'company_id': company,
      'worker_id': worker,
      'versions': [
        {
          'version_id': version,
          'requirement_id': requirement,
          'manifest_sha256': 'b' * 64,
        },
      ],
    },
    'documents': [
      {
        'version_id': version,
        'requirement_id': requirement,
        'manifest_sha256': 'b' * 64,
        'name': '動作確認書類',
        'original_pdf_base64':
            '${base64Encode(source).substring(0, 12)}\n${base64Encode(source).substring(12)}',
        'values': values,
        'layout': [
          {
            'id': 'name',
            'page': 1,
            'kind': 'text',
            'x': 10,
            'y': 10,
            'width': 100,
            'height': 20,
            'font_size': 12,
            'rotation': 0,
            'text': '',
          },
          {
            'id': 'clause',
            'page': 1,
            'kind': 'text',
            'x': 10,
            'y': 40,
            'width': 100,
            'height': 20,
            'font_size': 12,
            'rotation': 0,
            'text': '変更しない本文',
          },
        ],
        'manifest': {
          'company_id': company,
          'worker_id': worker,
          'requirement_id': requirement,
          'stage': 'provisionally_signed',
          'source_sha256': sha256.convert(source).toString(),
          'values': values,
          'identity_snapshot': {'worker.name': '動作確認専用'},
          'field_policy_snapshot': {
            'reviewed': true,
            'fields': [
              {'key': 'name'},
            ],
          },
        },
      },
    ],
  };
}

Map<String, dynamic> result(String stage, {bool wrongWorker = false}) => {
  'contract_version': 1,
  'company_id': company,
  'worker_id': wrongWorker ? 'other' : worker,
  'handoff_id': handoff,
  'stage': stage,
  'receipt_id': stage == 'finally_registered' ? receipt : null,
  'finally_registered': stage == 'finally_registered',
};

// Test-only repository boundary. No login credentials, JWT or network traffic.
class _Repository extends WorkerDocumentRepository {
  _Repository(super.client) : super.forTesting();
  final auth = StreamController<AuthState>.broadcast();
  bool current = true;
  String stage = 'awaiting_trusted_render';
  String claimStage = 'awaiting_company_ipad';
  String? resultReceipt;
  int claims = 0, reads = 0;
  bool resumeAvailable = false;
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
    if (action == 'tablet_claim') {
      claims++;
      return {
        ...bundle(),
        'stage': claimStage,
        if (resumeAvailable) 'resume_available': true,
        if (resumeAvailable) 'capture_id': 'capture-test',
        if (resultReceipt != null) 'receipt_id': resultReceipt,
      };
    }
    if (action == 'tablet_read') {
      reads++;
      return {
        ...bundle(),
        'stage': claimStage,
        if (resumeAvailable) 'resume_available': true,
        if (resumeAvailable) 'capture_id': 'capture-test',
        if (resultReceipt != null) 'receipt_id': resultReceipt,
      };
    }
    if (action == 'tablet_result') {
      return {
        ...result(stage),
        if (resultReceipt != null) 'receipt_id': resultReceipt,
      };
    }
    throw StateError('Unexpected action $action');
  }
}

void main() {
  test(
    'pinned original and values are verified and immutable clauses are kept',
    () {
      final b = TabletBundle107.parse(bundle(), company);
      expect(b.person, '動作確認専用');
      expect(b.documents.single.elements.first.text, '動作確認専用');
      expect(b.documents.single.elements.last.text, '変更しない本文');
      expect(b.documents.single.elements.first.page, 0);
    },
  );
  test(
    'wrong company, changed bytes, wrong version or changed values are rejected',
    () {
      expect(
        () => TabletBundle107.parse(bundle(), 'other'),
        throwsFormatException,
      );
      final bytes = bundle();
      (bytes['documents'] as List).first['original_pdf_base64'] = base64Encode(
        utf8.encode('changed original PDF test only'),
      );
      expect(
        () => TabletBundle107.parse(bytes, company),
        throwsFormatException,
      );
      final v = bundle();
      (v['documents'] as List).first['version_id'] = 'other-version';
      expect(() => TabletBundle107.parse(v, company), throwsFormatException);
      final values = bundle();
      (values['documents'] as List).first['values'] = {'name': '別の値'};
      expect(
        () => TabletBundle107.parse(values, company),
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
    TabletRenderSubmit107 submit, {
    bool realPad = false,
    String? initialHandoffId,
  }) async {
    await t.binding.setSurfaceSize(const Size(1024, 1366));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: TabletSign107Page(
          repository: repo,
          companyId: company,
          submit: submit,
          initialHandoffId: initialHandoffId,
          previewForTesting: (_, doc) async => true,
          captureForTesting: realPad
              ? null
              : (_, name) async => FormInk105([
                  [
                    for (var i = 0; i < 14; i++)
                      Offset(.1 + i * .04, .2 + (i % 2) * .4),
                  ],
                ], Uint8List.fromList([1, 2, 3])),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> claim(WidgetTester t) async {
    await t.enterText(find.byType(TextField), 'x' * 43);
    await t.tap(find.text('本人の書類を開く'));
    await t.pumpAndSettle();
  }

  Future<void> sign(WidgetTester t) async {
    await t.tap(find.text('書類を確認'));
    await t.pumpAndSettle();
    await t.tap(find.byType(CheckboxListTile));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('本人がPencilで本サインする'));
    await t.tap(find.text('本人がPencilで本サインする'));
    await t.pumpAndSettle();
  }

  testWidgets('invalid code cannot claim a bundle', (t) async {
    await open(t, (_) async => result('finally_registered'));
    await t.tap(find.text('本人の書類を開く'));
    await t.pumpAndSettle();
    expect(repo.claims, 0);
    expect(find.textContaining('引き継ぎコードを貼り付けて'), findsOneWidget);
  });
  testWidgets(
    'all review and witness are required; pending renderer is never final',
    (t) async {
      final sent = <Map<String, dynamic>>[];
      await open(t, (body) async {
        sent.add(body);
        return result('awaiting_trusted_render');
      });
      await claim(t);
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, '本人がPencilで本サインする'),
            )
            .onPressed,
        isNull,
      );
      await sign(t);
      expect(sent, hasLength(1));
      expect(sent.single['host_witness_confirmation'], isTrue);
      expect(sent.single['capture_method'], 'company_witnessed_pen_input');
      expect((sent.single['render_token'] as String).length, 43);
      expect(find.text('本登録が完了しました。'), findsNothing);
      expect(find.textContaining('本登録の完了はまだ確認'), findsOneWidget);
      repo.stage = 'finally_registered';
      await t.tap(find.text('保存結果を確認'));
      await t.pumpAndSettle();
      expect(find.text('本登録が完了しました。'), findsOneWidget);
      await t.tap(find.text('情報を消去して次の人へ'));
      await t.pumpAndSettle();
      expect(find.text('動作確認専用'), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
    },
  );
  testWidgets(
    'uncertain retry retains exact operation and signature; another worker result is rejected',
    (t) async {
      final sent = <Map<String, dynamic>>[];
      await open(t, (body) async {
        sent.add(body);
        if (sent.length == 1) throw StateError('TEST ONLY uncertain save');
        return result('finally_registered', wrongWorker: true);
      });
      await claim(t);
      await sign(t);
      await t.tap(find.text('同じ署名の保存を再試行'));
      await t.pumpAndSettle();
      expect(sent, hasLength(2));
      expect(sent.first, equals(sent.last));
      expect(find.text('本登録が完了しました。'), findsNothing);
      expect(find.textContaining('署名を取り直さず'), findsOneWidget);
    },
  );
  testWidgets('authentication changes clear all person and signature data', (
    t,
  ) async {
    await open(t, (_) async => result('awaiting_trusted_render'));
    await claim(t);
    await sign(t);
    repo.current = false;
    repo.auth.add(AuthState(AuthChangeEvent.signedOut, null));
    await t.pumpAndSettle();
    expect(find.text('動作確認専用'), findsNothing);
    expect(find.text('同じ署名の保存を再試行'), findsNothing);
    expect(find.textContaining('会社の管理者で画面を開き直して'), findsOneWidget);
  });
  testWidgets('authentication change closes an open real Pencil pad', (
    t,
  ) async {
    await open(
      t,
      (_) async => result('awaiting_trusted_render'),
      realPad: true,
    );
    await claim(t);
    await sign(t);
    expect(find.byType(FormSignaturePad105), findsOneWidget);
    repo.current = false;
    repo.auth.add(AuthState(AuthChangeEvent.signedOut, null));
    await t.pumpAndSettle();
    expect(find.byType(FormSignaturePad105), findsNothing);
    expect(find.text('動作確認専用'), findsNothing);
  });
  testWidgets(
    'employee receipt with aggregate pending retains original resumable ink body',
    (t) async {
      final sent = <Map<String, dynamic>>[];
      await open(t, (body) async {
        sent.add(body);
        repo.resultReceipt = receipt;
        return sent.length == 1
            ? {...result('awaiting_trusted_render'), 'receipt_id': receipt}
            : result('finally_registered');
      });
      await claim(t);
      await sign(t);
      expect(find.text('同じ署名の保存を再試行'), findsOneWidget);
      expect(find.text('本登録が完了しました。'), findsNothing);
      await t.tap(find.text('同じ署名の保存を再試行'));
      await t.pumpAndSettle();
      expect(sent, hasLength(2));
      expect(sent.first, equals(sent.last));
      expect(sent.last.containsKey('final_strokes'), isTrue);
      expect(find.text('本登録が完了しました。'), findsOneWidget);
    },
  );
  testWidgets(
    'reopened pending employee receipt resumes without new ink and keeps retry tokens',
    (t) async {
      repo.claimStage = 'awaiting_trusted_render';
      repo.resultReceipt = receipt;
      final sent = <Map<String, dynamic>>[];
      await open(t, (body) async {
        sent.add(body);
        if (sent.length == 1) throw StateError('TEST ONLY aggregate not saved');
        return result('finally_registered');
      });
      await claim(t);
      expect(find.text('本人がPencilで本サインする'), findsNothing);
      await t.tap(find.text('保存処理を再開'));
      await t.pumpAndSettle();
      await t.tap(find.text('保存処理を再開'));
      await t.pumpAndSettle();
      expect(sent, hasLength(2));
      expect(sent.first, equals(sent.last));
      expect(sent.last.keys.toSet(), {
        'resume',
        'handoff_id',
        'operation_id',
        'render_token',
      });
      expect(sent.last['resume'], isTrue);
      expect((sent.last['render_token'] as String).length, 43);
      expect(find.byType(FormSignaturePad105), findsNothing);
      expect(find.text('本登録が完了しました。'), findsOneWidget);
    },
  );
  testWidgets(
    'claimed pending capture reopens from record HID without code or new ink',
    (t) async {
      repo.claimStage = 'awaiting_trusted_render';
      repo.resumeAvailable = true;
      final sent = <Map<String, dynamic>>[];
      await open(t, (body) async {
        sent.add(body);
        return result('finally_registered');
      }, initialHandoffId: handoff);
      expect(repo.claims, 0);
      expect(repo.reads, 1);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('本人がPencilで本サインする'), findsNothing);
      await t.tap(find.text('保存処理を再開'));
      await t.pumpAndSettle();
      expect(sent.single.keys.toSet(), {
        'resume',
        'handoff_id',
        'operation_id',
        'render_token',
      });
      expect(find.text('本登録が完了しました。'), findsOneWidget);
    },
  );
  testWidgets('record HID read cannot substitute another handoff', (t) async {
    repo.claimStage = 'awaiting_trusted_render';
    repo.resultReceipt = receipt;
    await open(
      t,
      (_) async => result('finally_registered'),
      initialHandoffId: 'different-handoff',
    );
    expect(find.text('動作確認専用'), findsNothing);
    expect(find.text('保存処理を再開'), findsNothing);
    expect(find.textContaining('引き継ぎを開けません'), findsOneWidget);
  });
}

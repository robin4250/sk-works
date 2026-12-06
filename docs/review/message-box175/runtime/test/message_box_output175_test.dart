import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/message_box/message_box_repository172.dart';
import 'package:sk_works/features/message_box/message_box_page172.dart';
import 'package:sk_works/features/message_box/message_box_pdf175.dart';
import 'package:sk_works/features/security/security_pdf_preview.dart';

const company = '30000000-0000-4000-8000-000000000001';
const sub = '40000000-0000-4000-8000-000000000001';
Map<String, dynamic> row({
  String title = '日本語の伝言：書類の確認',
  int revision = 1,
  String id = '50000000-0000-4000-8000-000000000001',
  String? body,
}) => {
  'id': id,
  'company_id': company,
  'sub_id': sub,
  'title': title,
  'body': body ?? '田中先生へ\n資料を確認してください。金額は記載しません。',
  'revision': revision,
  'display_order': 10,
  'files': [],
};

class ExportRepo extends MessageBoxRepository172 {
  ExportRepo(SupabaseClient client) : super(client, company);
  List<Map<String, dynamic>> rows = [row()];
  bool edit = false;
  final offsets = <int>[];
  @override
  bool get current => true;
  @override
  Future<Map<String, dynamic>> list(
    String sub,
    String query,
    int offset,
  ) async {
    offsets.add(offset);
    return {
      'items': rows.skip(offset).take(50).toList(),
      'total': rows.length,
      'can_edit': edit,
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late ExportRepo repo;
  setUp(() {
    client = SupabaseClient(
      'https://example.supabase.co',
      'fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repo = ExportRepo(client);
  });
  tearDown(() async => client.dispose());
  test('read-only users may export but gain no edit permission', () async {
    expect(
      await repo.authorizeEntry175(
        sub,
        MessageBoxEntry172(row(), company: company, sub: sub),
      ),
      false,
    );
  });
  test(
    'pagination finds the exact item rather than a same-title first result',
    () async {
      repo.rows = [
        for (var n = 0; n < 50; n++)
          row(
            id: '50000000-0000-4000-8000-${(n + 2).toString().padLeft(12, '0')}',
          ),
        row(),
      ];
      await repo.authorizeEntry175(
        sub,
        MessageBoxEntry172(row(), company: company, sub: sub),
      );
      expect(repo.offsets, [0, 50]);
    },
  );
  test('removed and changed revisions cannot export cached contents', () async {
    final entry = MessageBoxEntry172(row(), company: company, sub: sub);
    repo.rows = [];
    await expectLater(repo.authorizeEntry175(sub, entry), throwsStateError);
    repo.rows = [row(revision: 2)];
    await expectLater(repo.authorizeEntry175(sub, entry), throwsStateError);
  });
  testWidgets('read-only detail shows export actions and hides editing', (
    tester,
  ) async {
    final entry = MessageBoxEntry172(row(), company: company, sub: sub);
    await tester.pumpWidget(
      MaterialApp(
        home: MessageBoxDetail172(
          repo: repo,
          sub: sub,
          entry: entry,
          canEdit: false,
        ),
      ),
    );
    expect(find.text('プレビュー'), findsOneWidget);
    expect(find.text('印刷'), findsOneWidget);
    expect(find.text('PDF保存'), findsOneWidget);
    expect(find.text('編集'), findsNothing);
    expect(find.text('削除'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('revoked access blocks printing cached preview bytes', (
    tester,
  ) async {
    var allowed = true;
    var prints = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SecurityPdfPreview(
          title: 'Message preview',
          english: true,
          authorize: () async {
            if (!allowed) throw StateError('revoked');
          },
          buildPdf: () async => Uint8List.fromList([37, 80, 68, 70]),
          previewBuilder: (_) => const Text('Preview ready'),
          printPdf: (_) async {
            prints++;
          },
          sharePdf: (_) async {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Preview ready'), findsOneWidget);
    allowed = false;
    await tester.tap(find.text('Print'));
    await tester.pump();
    await tester.pump();
    expect(prints, 0);
    expect(find.text('Preview ready'), findsNothing);
    expect(find.textContaining('Export unavailable'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  test(
    'Japanese long-body PDF paginates and uses a safe stable file name',
    () async {
      final entry = MessageBoxEntry172(
        row(
          body: List.filled(
            160,
            '日本語の伝言を印刷・保存します。画像とPDFの添付は個別に確認できます。\n',
          ).join(),
        ),
        company: company,
        sub: sub,
      );
      final bytes = await messageBoxPdf175(entry, english: false);
      expect(bytes.take(5).toList(), [37, 80, 68, 70, 45]);
      expect(messageBoxPdfName175(entry), 'SKO-message-50000000.pdf');
      final output = Platform.environment['SKO_PDF_REVIEW_OUTPUT'];
      if (output != null) await File(output).writeAsBytes(bytes);
    },
  );
}

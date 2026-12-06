import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/domain/invoice_engine.dart';
import 'package:sk_works/features/invoices/invoice_pdf_service.dart';
import 'package:sk_works/features/payroll/payment_certificate_pdf_service.dart';
import 'package:sk_works/features/payroll/payment_certificate_repository.dart';
import 'package:sk_works/features/payroll/payment_certificates_page.dart';
import 'package:sk_works/features/shared/invoice_payment_card_boundary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/shared/invoice_payment_card_session.dart';
import 'package:sk_works/features/invoices/invoice_approval_repository.dart';
import 'package:sk_works/features/invoices/invoice_settings_repository.dart';

const actor = '10000000-0000-4000-8000-000000000001',
    company = '10000000-0000-4000-8000-000000000002',
    sid = '30000000-0000-4000-8000-000000000001';
const invoiceId = '40000000-0000-4000-8000-000000000001',
    paymentId = '50000000-0000-4000-8000-000000000001';
const revision = '2026-10-01T00:00:00Z';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late InvoicePaymentCardSession scope;
  late List<String> calls;
  late String mode, receiptCompany, role;
  late List<Map<String, dynamic>> adminCommands;
  late int adminRevision;
  late bool revokeAfterRead;
  late bool denyAppendix;
  late bool sourceReady, revokeAfterSource;
  late String sourceActor;
  late int sourceRevision;
  Map<String, dynamic> receipt() => {
    'contract_version': 2,
    'actor_id': actor,
    'session_id': sid,
    'company_id': receiptCompany,
    'card': 'invoice_payments',
    'role': role,
    'access': mode,
    'can_edit': mode == 'edit',
    'can_administer': role == 'owner' || role == 'admin',
  };
  setUp(() async {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    role = "viewer";
    adminRevision = 1;
    adminCommands = [];
    denyAppendix = true;
    sourceReady = true;
    revokeAfterSource = false;
    sourceActor = actor;
    sourceRevision = 1;
    mode = 'read';
    receiptCompany = company;
    revokeAfterRead = false;
    calls = [];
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
          expect(
            r.headers['Authorization'] ?? r.headers['authorization'],
            'Bearer $token',
          );
          final params = jsonDecode(r.body) as Map;
          if (name == 'invoice_payment_access61' ||
              name == 'invoice_payment_workspace61') {
            expect(params['p_company_id'], company);
          }
          if (name == 'invoice_stamp_surname_rows') {
            return http.Response(
              jsonEncode({'code': 'PGRST202', 'message': 'not deployed'}),
              404,
              headers: {'content-type': 'application/json'},
              request: r,
            );
          }
          if (name == 'trade_document_attachment_workspace' && denyAppendix) {
            return http.Response(
              jsonEncode({'code': '42501', 'message': 'child card denied'}),
              403,
              headers: {'content-type': 'application/json'},
              request: r,
            );
          }
          if (name == 'write_invoice_payment_admin') {
            adminCommands.add(Map<String, dynamic>.from(params));
            expect(params['p_company_id'], company);
            expect(params['p_expected_version'], 'admin-$adminRevision');
            adminRevision++;
          }
          raw = switch (name) {
            'invoice_payment_access61' => receipt(),
            'verify_prepared_certificate_source75' => {
              'contract_version': 1,
              'company_id': company,
              'actor_id': sourceActor,
              'certificate_id': paymentId,
              'revision': sourceRevision,
              'applies': true,
              'ready': sourceReady,
              'reasons': sourceReady
                  ? []
                  : [
                      {'code': 'source_changed'},
                    ],
            },
            'invoice_payment_admin_workspace' ||
            'write_invoice_payment_admin' => {
              ...receipt(),
              'admin_contract_version': 1,
              'version': 'admin-$adminRevision',
              'settings': {
                'company_id': company,
                'company_name': 'Issuer',
                'tax_rate': 10,
                'welfare_rate': 0,
              },
              'approvers': [],
            },
            'invoice_payment_workspace61' => {
              ...receipt(),
              'workspace_contract_version': 1,
              'invoices': [
                {
                  'id': invoiceId,
                  'company_id': receiptCompany,
                  'updated_at': revision,
                  'normalized_sites': [],
                },
              ],
              'payments': [
                {
                  'id': paymentId,
                  'company_id': receiptCompany,
                  'revision': 1,
                  'saved_lines': [],
                },
              ],
            },
            'invoice_approval_status_rows_v2' => [],
            'approve_invoice' => true,
            'invoice_payment_partner_rows61' => {
              ...receipt(),
              'rows': [
                {
                  'partner_company_id': 'party',
                  'partner_company_name': 'Saved subcontractor',
                  'version':
                      '0000000000000000000000000000000000000000000000000000000000000000',
                  'values': {
                    'daily_rate_yen': 25000,
                    'rate_formula': {},
                    'allowances': [],
                    'welfare_rate': 0,
                    'tax_rate': 10,
                  },
                },
              ],
            },
            'invoice_payment_document_settings61' => {
              'company_id': company,
              'company_name': 'Issuer',
              'company_seal_enabled': false,
              'company_seal_style': 'legacy',
              'tax_rate': 10,
              'welfare_rate': 0,
            },
            'trade_document_attachment_workspace' => {
              'company_id': company,
              'source_changed': false,
              'attachment': null,
              'auto_generate': true,
              'defaults': {'kind': 'acceptance'},
            },
            'read_expense_document' => {
              'company_id': company,
              'kind': params['p_kind'],
              'document_id': params['p_document'],
              'subject_id': 'party',
              'month': '2026-10-01',
              'claims': [],
              'revision': 1,
              'updated_at': revision,
            },
            _ => throw StateError('Unexpected endpoint $name'),
          };
          if (name == 'verify_prepared_certificate_source75') {
            expect(params, {
              'p_company_id': company,
              'p_certificate_id': paymentId,
              'p_expected_revision': 1,
            });
            if (revokeAfterSource) mode = 'none';
          }
          if (name == 'invoice_approval_status_rows_v2' && revokeAfterRead) {
            mode = 'none';
          }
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
    scope = InvoicePaymentCardSession(client, company);
  });
  tearDown(() async {
    scope.dispose();
    await client.dispose();
  });
  testWidgets(
    'read workspace uses saved rows without automatic refresh or notification writes',
    (t) async {
      final value = await t.runAsync(scope.workspace);
      expect(value!['invoices'], hasLength(1));
      expect(scope.canEdit, false);
      expect(calls, ['invoice_payment_workspace61']);
    },
  );
  testWidgets('payment export checks live proof and refreshes permission', (
    t,
  ) async {
    await t.runAsync(() => scope.verifyPayment(paymentId, 1));
    expect(calls, [
      'invoice_payment_workspace61',
      'verify_prepared_certificate_source75',
      'invoice_payment_access61',
    ]);
  });
  testWidgets('changed signed source blocks payment export', (t) async {
    sourceReady = false;
    await t.runAsync(
      () => expectLater(scope.verifyPayment(paymentId, 1), throwsStateError),
    );
    expect(calls.last, 'verify_prepared_certificate_source75');
  });
  testWidgets('different actor proof blocks payment export', (t) async {
    sourceActor = 'different-actor';
    await t.runAsync(
      () => expectLater(scope.verifyPayment(paymentId, 1), throwsStateError),
    );
  });
  testWidgets('different document revision blocks payment export', (t) async {
    sourceRevision = 2;
    await t.runAsync(
      () => expectLater(scope.verifyPayment(paymentId, 1), throwsStateError),
    );
  });
  testWidgets('revocation during live source proof blocks payment export', (
    t,
  ) async {
    revokeAfterSource = true;
    await t.runAsync(
      () => expectLater(scope.verifyPayment(paymentId, 1), throwsStateError),
    );
    expect(scope.requireCurrent, throwsStateError);
  });
  testWidgets('read approval cannot dispatch a write', (t) async {
    final repo = InvoiceApprovalRepository.forCard(client, scope);
    await t.runAsync(
      () => expectLater(repo.cancel('saved-invoice'), throwsStateError),
    );
    expect(calls, ['invoice_payment_access61']);
  });
  testWidgets(
    'different company response permanently retires captured financial scope',
    (t) async {
      receiptCompany = 'another-company';
      await t.runAsync(() => expectLater(scope.workspace(), throwsStateError));
      receiptCompany = company;
      expect(scope.requireCurrent, throwsStateError);
    },
  );
  testWidgets('revocation after response discards approval data', (t) async {
    revokeAfterRead = true;
    await t.runAsync(
      () => expectLater(
        scope.rpc('invoice_approval_status_rows_v2', {
          'p_invoice_id': 'saved-invoice',
        }),
        throwsStateError,
      ),
    );
    expect(calls, [
      'invoice_payment_access61',
      'invoice_approval_status_rows_v2',
      'invoice_payment_access61',
    ]);
    expect(scope.requireCurrent, throwsStateError);
  });
  testWidgets('explicit edit rechecks current scope around approval dispatch', (
    t,
  ) async {
    mode = 'edit';
    final approved = await t.runAsync(
      () => scope.rpc('approve_invoice', {
        'p_invoice_id': 'saved-invoice',
      }, edit: true),
    );
    expect(approved, true);
    expect(calls, [
      'invoice_payment_access61',
      'approve_invoice',
      'invoice_payment_access61',
    ]);
  });
  testWidgets('missing saved appendix never generates from defaults', (
    t,
  ) async {
    denyAppendix = false;
    final result = await t.runAsync(
      () => scope.savedAppendix('invoice', invoiceId, revision),
    );
    expect(result, null);
    expect(
      calls.where((name) => name.contains('save') || name.contains('create')),
      isEmpty,
    );
  });
  testWidgets('denied child card leaves financial scope usable', (t) async {
    final result = await t.runAsync(
      () => scope.savedAppendix('invoice', invoiceId, revision),
    );
    expect(result, null);
    expect(scope.isRetired, false);
    await t.runAsync(scope.workspace);
    expect(scope.isRetired, false);
  });
  testWidgets('card cancellation removes cached financial widgets', (t) async {
    await t.runAsync(scope.workspace);
    await t.pumpWidget(
      MaterialApp(
        home: InvoicePaymentCardBoundary(
          scope: scope,
          child: const Text('cached financial data'),
        ),
      ),
    );
    expect(find.text('cached financial data'), findsOneWidget);
    mode = 'none';
    await t.runAsync(() => expectLater(scope.refresh(), throwsStateError));
    await t.pump();
    expect(find.text('cached financial data'), findsNothing);
  });
  testWidgets(
    'main invoice PDF stays standalone without attachment reads',
    (t) async {
      final font = pw.Font.ttf(
        ByteData.sublistView(
          File('assets/fonts/web-ui/NotoSansJP-Regular.ttf').readAsBytesSync(),
        ),
      );
      final invoice = InvoiceCalculationResult(
        invoiceId: invoiceId,
        customerId: 'Client',
        billingPeriod: '2026-10',
        detailMode: InvoiceDetailMode.consolidatedOnly,
        siteCalculations: const [],
        taxRateBps: 1000,
        subtotalYenOverride: 1000,
        taxYenOverride: 100,
        grandTotalYenOverride: 1100,
        periodStart: DateTime(2026, 10, 1),
        periodEnd: DateTime(2026, 10, 31),
        documentUpdatedAt: revision,
      );
      final bytes = await t.runAsync(
        () => InvoicePdfService.buildPdf(
          [invoice],
          cardSession: scope,
          regularFont: font,
          boldFont: font,
        ),
      );
      expect(bytes, isNotNull);
      expect(bytes!.length, greaterThan(1000));
      final output = File(
        'build/invoice-payment-runtime60/scoped-invoice-child-denied.pdf',
      );
      output.parent.createSync(recursive: true);
      output.writeAsBytesSync(bytes);
      expect(calls, isNot(contains('trade_document_attachment_workspace')));
      expect(
        calls.where(
          (name) => name.startsWith('save_') || name.startsWith('create_'),
        ),
        isEmpty,
      );
    },
  );
  testWidgets(
    'main payment PDF stays standalone without attachment reads',
    (t) async {
      final font = pw.Font.ttf(
        ByteData.sublistView(
          File('assets/fonts/web-ui/NotoSansJP-Regular.ttf').readAsBytesSync(),
        ),
      );
      final record = PaymentCertificateRecord(
        id: paymentId,
        partnerCompanyName: 'Client',
        payerCompanyName: 'Issuer',
        payerCompanySealEnabled: false,
        periodStart: DateTime(2026, 10, 1),
        periodEnd: DateTime(2026, 10, 31),
        grossAmount: 1100,
        deductions: 0,
        netAmount: 1100,
        status: 'draft',
        revision: 1,
      );
      final bytes = await t.runAsync(
        () => PaymentCertificatePdfService.buildPdf(
          record,
          cardSession: scope,
          regularFont: font,
          boldFont: font,
        ),
      );
      expect(bytes, isNotNull);
      expect(bytes!.length, greaterThan(1000));
      final output = File(
        'build/invoice-payment-runtime60/scoped-payment-child-denied.pdf',
      );
      output.parent.createSync(recursive: true);
      output.writeAsBytesSync(bytes);
      expect(calls, isNot(contains('trade_document_attachment_workspace')));
      expect(
        calls.where(
          (name) => name.startsWith('save_') || name.startsWith('create_'),
        ),
        isEmpty,
      );
    },
  );
  testWidgets(
    'owner configuration uses one loaded snapshot and returned CAS for subsequent operations',
    (t) async {
      role = 'owner';
      mode = 'edit';
      final settings = InvoiceSettingsRepository.forCard(client, scope);
      final approvals = InvoiceApprovalRepository.forCard(client, scope);
      final value = await t.runAsync(settings.load);
      await t.runAsync(approvals.loadCandidates);
      expect(calls, ['invoice_payment_admin_workspace']);
      await t.runAsync(() => settings.save(value!));
      await t.runAsync(() => approvals.saveApprovers([actor]));
      await t.runAsync(() => approvals.saveDatePolicy('none'));
      expect(adminCommands.map((c) => c['p_operation']), [
        'settings',
        'branding',
        'approvers',
        'date_policy',
      ]);
      expect(adminCommands.map((c) => c['p_expected_version']), [
        'admin-1',
        'admin-2',
        'admin-3',
        'admin-4',
      ]);
      expect(
        calls.where(
          (name) =>
              name == 'save_invoice_settings_v2' ||
              name == 'set_invoice_approvers',
        ),
        isEmpty,
      );
    },
  );
  testWidgets(
    'read partner settings disable inputs and actions while retaining scroll',
    (t) async {
      late PaymentCertificateRepository repo;
      await t.runAsync(() async {
        repo = PaymentCertificateRepository.forCard(client, company);
        await repo.loadSettings();
        await t.pumpWidget(
          MaterialApp(
            home: PartnerPaymentSettingsPage(
              companyId: company,
              repository: repo,
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await t.pump();
      }
      expect(
        find.text('Saved subcontractor'),
        findsOneWidget,
        reason:
            'calls=$calls texts=${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).toList()}',
      );
      final absorber = t.widget<AbsorbPointer>(
        find.byWidgetPredicate(
          (w) => w is AbsorbPointer && w.child is ListView,
        ),
      );
      expect(absorber.absorbing, false);
      expect(
        t.widget<TextFormField>(find.byType(TextFormField).first).enabled,
        false,
      );
      final scroll = t.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.pixels, 0);
      await t.drag(find.byType(ListView), const Offset(0, -1400));
      await t.pumpAndSettle();
      expect(scroll.position.pixels, greaterThan(0));
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await t.pump();
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, '設定を保存'))
            .onPressed,
        null,
      );
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'プレビュー'),
            )
            .onPressed,
        null,
      );
      expect(
        calls.where(
          (name) => name.startsWith('write_') || name.startsWith('save_'),
        ),
        isEmpty,
      );
      await t.pumpWidget(const SizedBox());
    },
  );
}

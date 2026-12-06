import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/invoices/invoice_approval_repository.dart';
import 'package:sk_works/features/invoices/invoice_cloud_repository.dart';
import 'package:sk_works/features/payroll/payment_certificate_repository.dart';
import 'package:sk_works/features/payroll/site_payment_certificates_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// URI routing only. All Auth, RPC responses and authorization are real local
// GoTrue/PostgREST; no response or user token is fabricated.
class _LocalRouter extends http.BaseClient {
  _LocalRouter(this.auth, this.rest);
  final String auth, rest;
  final _inner = http.Client();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    final String base, suffix;
    if (path.startsWith('/auth/v1/')) {
      base = auth;
      suffix = path.substring('/auth/v1'.length);
    } else if (path.startsWith('/rest/v1/')) {
      base = rest;
      suffix = path.substring('/rest/v1'.length);
    } else {
      throw StateError('Unexpected local API path');
    }
    final target = Uri.parse(
      base + suffix,
    ).replace(query: request.url.hasQuery ? request.url.query : null);
    final forwarded = http.Request(request.method, target)
      ..headers.addAll(request.headers)
      ..bodyBytes = await request.finalize().toBytes();
    return _inner.send(forwarded);
  }

  @override
  void close() => _inner.close();
}

final _canonical = Platform.environment['SKO_INVOICE61_CANONICAL'] == '1';
final _database = _canonical
    ? 'permissions61_invoice_unused_root61'
    : 'permissions61_invoice_scoped_root_1';

Future<String> _sql(String value) async {
  final result = await Process.run('docker', [
    'exec',
    '-i',
    Platform.environment['SKO_SDK61_DB_CONTAINER'] ?? 'sko-permissions60-db',
    'psql',
    '-XqAt',
    '-U',
    'postgres',
    '-d',
    _database,
    '-v',
    'ON_ERROR_STOP=1',
    '-c',
    value,
  ]);
  if (result.exitCode != 0) {
    throw StateError('Local fixture preparation failed: ${result.stderr}');
  }
  return result.stdout.toString().trim();
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  HttpOverrides.global = null;
  for (final role in ['manager', 'viewer']) {
    test('actual Dart invoice and payment card for $role', () async {
      final config =
          jsonDecode(
                File(
                  Platform.environment['SKO_INVOICE61_RUNTIME_PATH'] ??
                      (_canonical
                          ? '../safe-server-design61/invoice-payments/runtime-canonical.private.json'
                          : '../safe-server-design61/invoice-payments/runtime.private.json'),
                ).readAsStringSync(),
              )
              as Map;
      expect(config['database'], _database);
      expect(
        config['authUrl'],
        _canonical ? 'http://127.0.0.1:59012' : 'http://127.0.0.1:59010',
      );
      expect(
        config['restUrl'],
        _canonical ? 'http://127.0.0.1:59013' : 'http://127.0.0.1:59011',
      );
      final clients = <SupabaseClient>[];
      final payments = <PaymentCertificateRepository>[];
      final invoices = <InvoiceCloudRepository>[];
      Future<SupabaseClient> signup(String label) async {
        final client = SupabaseClient(
          'http://127.0.0.1:59011',
          'local-fixture-anon',
          httpClient: _LocalRouter(config['authUrl'], config['restUrl']),
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        clients.add(client);
        final email =
            'sdk-invoice61-${DateTime.now().microsecondsSinceEpoch}-$label@example.test';
        const password = 'Synthetic-Invoice61-SDK-password';
        final response = await http.post(
          Uri.parse('${config['authUrl']}/signup'),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        );
        expect(response.statusCode, 200);
        await client.auth.signInWithPassword(email: email, password: password);
        return client;
      }

      try {
        final owner = await signup('owner');
        final actor = await signup(role);
        final ids = (await _sql(
          "select gen_random_uuid()::text||','||gen_random_uuid()::text||','||gen_random_uuid()::text||','||gen_random_uuid()::text||','||gen_random_uuid()::text",
        )).split(',');
        final cid = ids[0],
            customer = ids[1],
            partner = ids[2],
            invoice = ids[3],
            payment = ids[4];
        final uid = actor.auth.currentUser!.id,
            oid = owner.auth.currentUser!.id;
        expect(
          [
            cid,
            customer,
            partner,
            invoice,
            payment,
            uid,
            oid,
          ].every(RegExp(r'^[a-f0-9-]{36}$').hasMatch),
          true,
        );
        await _sql("""
update private.member_card_capabilities set enabled=true where card='invoice_payments';
insert into public.companies(id,name)values('$cid','Synthetic SDK financial61');
insert into public.company_members(company_id,user_id,role)values('$cid','$oid','owner'),('$cid','$uid','$role');
insert into public.customers(id,company_id,name)values('$customer','$cid','Synthetic SDK customer61');
insert into public.partner_companies(id,company_id,name,status)values('$partner','$cid','Synthetic SDK partner61','active');
insert into public.invoices(id,company_id,customer_id,billing_period_start,billing_period_end,subtotal,tax,grand_total,status,automatic_calculation,snapshot)
values('$invoice','$cid','$customer','2026-10-01','2026-10-31',100,10,110,'draft',false,'{"customer_name":"Synthetic SDK customer61"}');
insert into public.payment_certificates(id,company_id,partner_company_id,period_start,period_end,status,gross_amount,deductions,net_amount,automatic_calculation,snapshot)
values('$payment','$cid','$partner','2026-10-01','2026-10-31','finalized',120000,1000,119000,false,'{"calculation_rows":[{"site_name":"Synthetic saved site61","work_content":"Saved original","quantity_label":"1 day","unit_price_yen":120000,"amount_yen":120000}]}');
""");
        await owner.rpc(
          'set_invoice_approvers',
          params: {
            'p_user_ids': [uid],
          },
        );
        Future<void> grant(String mode) async {
          final prior = Map<String, dynamic>.from(
            await owner.rpc(
                  'read_member_card_grants',
                  params: {'p_user_id': uid},
                )
                as Map,
          );
          await owner.rpc(
            'save_member_card_grants',
            params: {
              'p_company_id': cid,
              'p_user_id': uid,
              'p_role': role,
              'p_expected_role': prior['role'],
              'p_expected_revision': prior['revision'],
              'p_expected_cards': prior['cards'],
              'p_cards': {...prior['cards'] as Map, 'invoice_payments': mode},
            },
          );
        }

        await grant('read');
        final read = PaymentCertificateRepository.forCard(actor, cid);
        payments.add(read);
        final scope = read.cardSession!;
        final board = await scope.workspace();
        expect(scope.canEdit, false);
        expect(scope.canAdminister, false);
        expect((board['invoices'] as List).single['grand_total'], 110);
        final records = await read.loadCertificates();
        expect(records.single.id, payment);
        expect(records.single.netAmount, 119000);
        expect(records.single.lines.single.amountYen, 120000);
        final company = await scope.printCompany();
        expect(company['id'], cid);
        expect(
          (await scope.withCurrentSeal(
            company,
          ))['company_seal_uploaded_snapshot'],
          isNull,
        );
        final approval = InvoiceApprovalRepository.forCard(actor, scope);
        final rows = await approval.loadForInvoice(invoice);
        expect(rows.single.userId, uid);
        expect(rows.single.canCurrentUserApprove, false);
        expect(rows.single.canCurrentUserCancel, false);
        expect(rows.single.canCurrentUserEditDisplayDate, false);
        expect(await approval.loadDatePolicy(), isNotNull);
        expect(
          await SitePaymentCertificatesRepository.forCard(
            actor,
            scope,
          ).load(cid),
          isEmpty,
        );
        final defaults = await read.loadSettings();
        expect(defaults.single.partnerCompanyId, partner);
        await expectLater(read.saveSetting(defaults.single), throwsA(anything));
        final inv = InvoiceCloudRepository.forCard(actor, cid);
        invoices.add(inv);
        expect((await inv.loadAll()).single.invoiceId, invoice);
        await grant('edit');
        await expectLater(scope.refresh(), throwsA(anything));
        final edit = PaymentCertificateRepository.forCard(actor, cid);
        payments.add(edit);
        final settings = await edit.loadSettings();
        expect(edit.cardSession!.canEdit, true);
        final setting = PartnerPaymentSetting(
          partnerCompanyId: partner,
          partnerCompanyName: settings.single.partnerCompanyName,
          dailyRateYen: 22000,
          overtimeHourRateYen: 3000,
          earlyHourRateYen: 2000,
          nightHourRateYen: 0,
        );
        await edit.saveSetting(setting);
        expect((await edit.loadSettings()).single.dailyRateYen, 22000);
        // The old financial writer cannot bypass the new CAS route.
        await expectLater(
          actor.rpc(
            'save_partner_payment_setting',
            params: {
              'p_partner_company_id': partner,
              'p_daily_rate_yen': 99999,
              'p_overtime_hour_rate_yen': 0,
              'p_early_hour_rate_yen': 0,
              'p_night_hour_rate_yen': 0,
            },
          ),
          throwsA(
            isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
          ),
        );
        final editApproval = InvoiceApprovalRepository.forCard(
          actor,
          edit.cardSession,
        );
        expect(
          (await editApproval.loadForInvoice(
            invoice,
          )).single.canCurrentUserApprove,
          true,
        );
        expect(await editApproval.approve(invoice), true);
        expect(
          (await editApproval.loadForInvoice(invoice)).single.status,
          'approved',
        );
        await grant('none');
        await expectLater(edit.loadSettings(), throwsA(anything));
        expect(edit.cardSession!.isRetired, true);
        expect(
          await _sql(
            "select daily_rate_yen from public.partner_payment_settings where company_id='$cid'and partner_company_id='$partner'",
          ),
          '22000',
        );
        expect(
          await _sql(
            "select grand_total from public.invoices where id='$invoice'",
          ),
          '110',
        );
        expect(
          await _sql(
            "select net_amount from public.payment_certificates where id='$payment'",
          ),
          '119000',
        );
      } finally {
        for (final repository in payments) {
          repository.dispose();
        }
        for (final repository in invoices) {
          repository.dispose();
        }
        for (final client in clients) {
          await client.dispose();
        }
      }
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}

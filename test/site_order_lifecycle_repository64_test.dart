// Client protocol tests, not hosted writer qualification. Every SDK request is
// intercepted. A dedicated genuine local GoTrue session avoids minting JWTs;
// complete-v2 capability here is an explicit future-client fixture only.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/sites/site_order_lifecycle_journal64.dart';
import 'package:sk_works/features/sites/site_order_outgoing_journal.dart';
import 'package:sk_works/features/sites/site_order_outgoing_entry_page.dart';
import 'package:sk_works/features/sites/site_order_saved_context64.dart';
import 'package:sk_works/features/sites/site_order_workflow_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'support/site_order_saved_fixture64.dart';

class _Wire64 extends http.BaseClient {
  _Wire64(this.fixture, {this.shared = false}) {
    session = Map<String, dynamic>.from(fixture['session'] as Map);
    token = session['access_token'] as String;
    actor = (session['user'] as Map)['id'] as String;
    sid =
        (jsonDecode(
                  utf8.decode(
                    base64Url.decode(base64Url.normalize(token.split('.')[1])),
                  ),
                )
                as Map)['session_id']
            as String;
    context = savedContextFixture64(shared: shared)
      ..['company_id'] = fixture['company']
      ..['site_id'] = fixture['site']
      ..['trade_company_id'] = fixture['trade'];
    (context['body'] as Map)['issuer_company_id'] = fixture['company'];
    (context['body'] as Map)['counterparty_company_id'] = fixture['recipient'];
  }
  final Map<String, dynamic> fixture;
  final bool shared;
  late Map<String, dynamic> session, context;
  late String token, actor, sid;
  String mode = 'valid';
  Map<String, dynamic>? mutation, receipt;
  final commands = <Map<String, dynamic>>[];
  int contexts = 0;
  bool committed = false, cancelled = false;
  Map<String, dynamic> prepared(Map c) => {
    'contract_version': 1,
    'operation_state': 'prepared_review_required',
    'operation_id': savedId64(80),
    'company_id': fixture['company'],
    'request_id': c['prepare_request_id'],
    'site_id': c['site_id'],
    'document_id': c['document_id'],
    'local_document_id': c['local_id'],
    'trade_company_id': c['trade_id'],
    'body_hash': 'a' * 64,
    'source_hash': 'b' * 64,
    'seal_hash': 'c' * 64,
    'prepared_at': '2026-11-23T00:00:00Z',
    'retired': false,
    'journal_clearable': false,
    'retry_automatically': false,
    'may_prepare_again': false,
    'can_send': false,
  };
  @override
  Future<http.StreamedResponse> send(http.BaseRequest r) async {
    Object? value;
    int status = 200;
    final path = r.url.path;
    if (path == '/rest/v1/company_members') {
      value = [
        {'company_id': fixture['company'], 'role': 'owner'},
      ];
    } else if (path == '/rest/v1/rpc/site_order_workflow_access64') {
      value = {
        'contract_version': 2,
        'workflow_contract_version': 2,
        'actor_id': actor,
        'session_id': sid,
        'company_id': fixture['company'],
        'role': 'owner',
        'complete_qualified': true,
        'can_create': true,
        'can_mutate': true,
        'can_edit_saved': true,
        'can_delete_saved': true,
      };
    } else if (path == '/rest/v1/rpc/site_order_workflow_capabilities') {
      // Preserve the actual old standalone/read contract as closed for writes.
      value = {
        'contract_version': 1,
        'workflow_contract_version': 1,
        'actor_id': actor,
        'session_id': sid,
        'company_id': fixture['company'],
        'role': 'owner',
        'master_enabled': false,
        'can_read': true,
        'can_create': false,
        'can_mutate': false,
      };
    } else {
      expect(path, '/functions/v1/site-order-workflow-write64/lifecycle');
      expect(
        (r.headers['Authorization'] ?? r.headers['authorization']) ==
            'Bearer $token',
        isTrue,
        reason: 'same captured ordinary Authorization',
      );
      final c = Map<String, dynamic>.from(
        jsonDecode((r as http.Request).body) as Map,
      );
      commands.add(c);
      switch (c['action']) {
        case 'revise_saved_order':
          expect(c.keys.toSet(), {
            'action',
            'order_id',
            'expected_revision',
            'request_id',
            'site_id',
            'trade_id',
            'document_id',
            'local_id',
            'prepare_request_id',
            'connection_fingerprint',
            'body',
            'confirmed',
          });
          mutation = c;
          committed = mode != 'unknown';
          receipt = {
            'contract_version': 1,
            'operation_state': 'revision_prepared',
            'request_id': c['request_id'],
            'order_id': c['order_id'],
            'previous_revision': 1,
            'new_revision': 2,
            'new_document_id': c['document_id'],
            'new_operation_id': savedId64(80),
            'requires_fresh_preview': true,
            'requires_fresh_consent': true,
            'sent': false,
            'retry_automatically': false,
            'prepare': prepared(c),
            'old_reference_retired': !shared,
          };
          context = {
            ...context,
            'expected_revision': 2,
            'document_id': c['document_id'],
            'operation_id': savedId64(80),
            'sharing_state': 'not_observed',
            'body': c['body'],
          };
          if (mode == 'unknown') {
            status = 503;
            value = {'error': 'result_unconfirmed'};
          } else {
            value = {'result': receipt};
          }
        case 'delete_saved_order':
          expect(c.keys.toSet(), {
            'action',
            'order_id',
            'expected_revision',
            'request_id',
            'confirmed',
          });
          mutation = c;
          committed = mode != 'unknown';
          receipt = {
            'contract_version': 1,
            'operation_state': 'issuer_listing_hidden',
            'request_id': c['request_id'],
            'order_id': c['order_id'],
            'new_revision': 2,
            'recipient_copy_preserved': true,
            'history_preserved': true,
            'physical_deleted': false,
            'retry_automatically': false,
            'old_reference_retired': !shared,
          };
          context = {
            ...context,
            'expected_revision': 2,
            'deleted_for_issuer': true,
            'can_edit': false,
            'can_delete': false,
          };
          if (mode == 'unknown') {
            status = 503;
            value = {'error': 'result_unconfirmed'};
          } else {
            value = {'result': receipt};
          }
        case 'saved_order_change_status':
          expect(c.keys.toSet(), {'action', 'order_id', 'request_id'});
          final copy = receipt == null
              ? null
              : Map<String, dynamic>.from(receipt!);
          if (mode == 'wrong-old-flag' && copy != null) {
            copy['old_reference_retired'] = shared;
          }
          value = {
            'result': {
              'contract_version': 1,
              'operation_state': cancelled
                  ? 'cancelled'
                  : committed
                  ? 'committed'
                  : 'not_observed',
              'request_id': c['request_id'],
              'order_id': c['order_id'],
              'receipt': cancelled
                  ? {
                      'contract_version': 1,
                      'operation_state': 'change_cancelled',
                      'order_id': c['order_id'],
                      'request_id': c['request_id'],
                      'late_request_blocked': true,
                      'business_changed': false,
                      'retry_automatically': false,
                    }
                  : committed
                  ? copy
                  : null,
              'read_only': true,
              'retry_automatically': false,
              'journal_clearable': cancelled || committed,
            },
          };
        case 'saved_order_context':
          contexts++;
          value = {
            'result': mode == 'wrong-active-context'
                ? {
                    ...context,
                    'document_id': savedId64(98),
                    'operation_id': savedId64(99),
                    'body': {
                      ...context['body'] as Map,
                      'transaction_id': savedId64(98),
                    },
                  }
                : context,
          };
        case 'cancel_saved_order_change':
          expect(c.keys.toSet(), {
            'action',
            'order_id',
            'request_id',
            'confirmed',
          });
          expect(c['confirmed'], true);
          cancelled = !committed;
          value = {
            'result': {'ignored_mutation_ack': true},
          };
        default:
          throw StateError('Unexpected isolated lifecycle action');
      }
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(value))),
      status,
      headers: {'content-type': 'application/json'},
      request: r,
    );
  }
}

Future<(SupabaseClient, SiteOrderWorkflowRepository)> _repo64(_Wire64 w) async {
  final c = SupabaseClient(
    'https://isolated-ui.invalid',
    'isolated-public',
    httpClient: w,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  await c.auth.setInitialSession(jsonEncode(w.session));
  await c.auth.recoverSession(jsonEncode(w.session));
  return (c, SiteOrderWorkflowRepository(c));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final path = Platform.environment['SKO64_UI_REVIEW_SESSION'];
  if (path == null) {
    test(
      'requires dedicated ordinary GoTrue fixture for isolated SDK protocol review',
      () {},
      skip:
          'Run with SKO64_UI_REVIEW_SESSION private fixture; never synthesize an auth token',
    );
    return;
  }
  final fixture = Map<String, dynamic>.from(
    jsonDecode(File(path).readAsStringSync()) as Map,
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final shared in [false, true]) {
    test(
      'committed ${shared ? 'shared' : 'unsent'} revision filters only captured old document despite new active context',
      () async {
        final w = _Wire64(fixture, shared: shared);
        final (client, api) = await _repo64(w);
        try {
          final old = SiteOrderSavedContext64.decode(
            w.context,
            companyId: fixture['company'] as String,
          );
          final journal = SiteOrderOutgoingJournal();
          await journal.begin(
            w.actor,
            old.companyId,
            SiteOrderPendingPrepare(
              siteId: old.siteId,
              tradeId: old.tradeId,
              documentId: old.documentId,
              localId: savedId64(70),
              requestId: savedId64(71),
              sessionId: w.sid,
            ),
          );
          final entry = SiteOrderPendingPrepare(
            siteId: old.siteId,
            tradeId: old.tradeId,
            documentId: savedId64(60),
            localId: savedId64(61),
            requestId: savedId64(62),
            sessionId: w.sid,
          );
          final body = old.body..['transaction_id'] = entry.documentId;
          await api.reviseSavedOrder64(
            old,
            SiteOrderReviewedInput(entry, body, 'a' * 64),
            savedId64(63),
          );
          expect(w.commands.map((c) => c['action']), [
            'revise_saved_order',
            'saved_order_change_status',
            'saved_order_context',
          ]);
          expect(await api.pendingSavedOrderChange64(old.orderId), isNull);
          final p = await SharedPreferences.getInstance();
          expect(
            siteOrderRetiredDocuments64(p, w.actor, old.companyId, old.siteId),
            shared ? isEmpty : {old.documentId},
          );
          expect(
            siteOrderSharedLifecycleDocuments64(
              p,
              w.actor,
              old.companyId,
              old.siteId,
            ),
            shared ? {old.documentId} : isEmpty,
          );
          expect(
            (await journal.read(
              w.actor,
              old.companyId,
              old.siteId,
            )).single.documentId,
            entry.documentId,
          );
          expect(
            p.getKeys().any(
              (k) => k.startsWith('sko.site_order.delivery_recorded.'),
            ),
            isFalse,
          );
        } finally {
          api.dispose();
          await client.dispose();
        }
      },
    );
  }
  test(
    'unknown mutation remains quarantined and explicit cancel uses status8 instead of trusting acknowledgement',
    () async {
      final w = _Wire64(fixture)..mode = 'unknown';
      final (client, api) = await _repo64(w);
      try {
        final old = SiteOrderSavedContext64.decode(
          w.context,
          companyId: fixture['company'] as String,
        );
        await expectLater(
          api.deleteSavedOrder64(old, savedId64(63)),
          throwsA(isA<SiteOrderResultUnknown>()),
        );
        final pending = await api.pendingSavedOrderChange64(old.orderId);
        expect(pending?['old_reference'], {
          'site_id': old.siteId,
          'document_id': old.documentId,
          'operation_id': old.operationId,
          'shared': false,
        });
        await expectLater(
          api.reconcileSavedOrder64(old.orderId),
          throwsA(isA<SiteOrderResultUnknown>()),
        );
        expect(await api.pendingSavedOrderChange64(old.orderId), isNotNull);
        final result = await api.cancelSavedOrderChange64(old.orderId);
        expect(result?['operation_state'], 'change_cancelled');
        expect(await api.pendingSavedOrderChange64(old.orderId), isNull);
        expect(
          w.commands.where((c) => c['action'] == 'delete_saved_order').length,
          1,
        );
        expect(
          w.commands
              .where((c) => c['action'] == 'cancel_saved_order_change')
              .length,
          1,
        );
        final p = await SharedPreferences.getInstance();
        expect(
          siteOrderRetiredDocuments64(p, w.actor, old.companyId, old.siteId),
          isEmpty,
        );
      } finally {
        api.dispose();
        await client.dispose();
      }
    },
  );
  test(
    'conflicting old-retirement proof keeps pending and never marks successor or old ref',
    () async {
      final w = _Wire64(fixture)..mode = 'wrong-old-flag';
      final (client, api) = await _repo64(w);
      try {
        final old = SiteOrderSavedContext64.decode(
          w.context,
          companyId: fixture['company'] as String,
        );
        await expectLater(
          api.deleteSavedOrder64(old, savedId64(63)),
          throwsA(isA<SiteOrderResultUnknown>()),
        );
        expect(await api.pendingSavedOrderChange64(old.orderId), isNotNull);
        final p = await SharedPreferences.getInstance();
        expect(
          siteOrderRetiredDocuments64(p, w.actor, old.companyId, old.siteId),
          isEmpty,
        );
      } finally {
        api.dispose();
        await client.dispose();
      }
    },
  );
  test(
    'same-revision context with another active identity cannot clear committed quarantine',
    () async {
      final w = _Wire64(fixture)..mode = 'wrong-active-context';
      final (client, api) = await _repo64(w);
      try {
        final old = SiteOrderSavedContext64.decode(
          w.context,
          companyId: fixture['company'] as String,
        );
        final entry = SiteOrderPendingPrepare(
          siteId: old.siteId,
          tradeId: old.tradeId,
          documentId: savedId64(60),
          localId: savedId64(61),
          requestId: savedId64(62),
          sessionId: w.sid,
        );
        await expectLater(
          api.reviseSavedOrder64(
            old,
            SiteOrderReviewedInput(
              entry,
              old.body..['transaction_id'] = entry.documentId,
              'a' * 64,
            ),
            savedId64(63),
          ),
          throwsA(isA<SiteOrderResultUnknown>()),
        );
        expect(await api.pendingSavedOrderChange64(old.orderId), isNotNull);
        final p = await SharedPreferences.getInstance();
        expect(
          siteOrderRetiredDocuments64(p, w.actor, old.companyId, old.siteId),
          isEmpty,
        );
      } finally {
        api.dispose();
        await client.dispose();
      }
    },
  );
  for (final committed in [false, true]) {
    test(
      'legacy old-ref missing ${committed ? 'committed' : 'absent'} record is never inferred from current context',
      () async {
        final w = _Wire64(fixture)..mode = 'unknown';
        final (client, api) = await _repo64(w);
        try {
          final old = SiteOrderSavedContext64.decode(
            w.context,
            companyId: fixture['company'] as String,
          );
          await expectLater(
            api.deleteSavedOrder64(old, savedId64(63)),
            throwsA(isA<SiteOrderResultUnknown>()),
          );
          final p = await SharedPreferences.getInstance();
          final key = p.getKeys().singleWhere(
            (k) => k.startsWith('sko.site_order.lifecycle_pending.'),
          );
          final raw = Map<String, dynamic>.from(
            jsonDecode(p.getString(key)!) as Map,
          )..remove('old_reference');
          await p.setString(key, jsonEncode(raw));
          w.committed = committed;
          await expectLater(
            api.reconcileSavedOrder64(old.orderId),
            throwsA(isA<SiteOrderResultUnknown>()),
          );
          expect(await api.pendingSavedOrderChange64(old.orderId), isNotNull);
          expect(w.contexts, 0);
          expect(
            siteOrderRetiredDocuments64(p, w.actor, old.companyId, old.siteId),
            isEmpty,
          );
          if (!committed) {
            expect(
              (await api.cancelSavedOrderChange64(
                old.orderId,
              ))?['operation_state'],
              'change_cancelled',
            );
            expect(await api.pendingSavedOrderChange64(old.orderId), isNull);
          }
        } finally {
          api.dispose();
          await client.dispose();
        }
      },
    );
  }
}

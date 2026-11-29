// All HTTP intercepted. Session is genuinely issued by isolated local GoTrue;
// qualified capability is an explicit future-client fixture, not hosted proof.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/sites/site_order_approval_journal.dart';
import 'package:sk_works/features/sites/site_order_workflow_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'site_order_queued_generation64_test.dart' show queuedPreviewFixture64;
import 'support/site_order_saved_fixture64.dart' show savedId64;

class _QueuedWire extends http.BaseClient {
  _QueuedWire(this.fixture, this.mode) {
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
    preview = queuedPreviewFixture64();
    (preview['body'] as Map)['issuer_company_id'] = fixture['company'];
    (preview['body'] as Map)['counterparty_company_id'] = fixture['recipient'];
  }
  final Map<String, dynamic> fixture;
  String mode;
  late final Map<String, dynamic> session, preview;
  late final String token, actor, sid;
  final commands = <Map<String, dynamic>>[];
  @override
  Future<http.StreamedResponse> send(http.BaseRequest r) async {
    expect(r.url.host, 'isolated-ui.invalid');
    expect(
      r.headers['Authorization'] ?? r.headers['authorization'],
      'Bearer $token',
    );
    Object? value;
    var status = 200;
    final scope = {
      'actor_id': actor,
      'session_id': sid,
      'company_id': fixture['company'],
      'role': 'owner',
    };
    if (r.url.path == '/rest/v1/company_members') {
      value = [
        {'company_id': fixture['company'], 'role': 'owner'},
      ];
    } else if (r.url.path == '/rest/v1/rpc/site_order_workflow_capabilities') {
      value = {
        ...scope,
        'contract_version': 1,
        'workflow_contract_version': 1,
        'master_enabled': false,
        'can_read': true,
        'can_create': false,
        'can_mutate': false,
      };
    } else if (r.url.path == '/rest/v1/rpc/site_order_workflow_access64') {
      value = {
        ...scope,
        'contract_version': 2,
        'workflow_contract_version': 2,
        'complete_qualified': true,
        'can_create': true,
        'can_mutate': true,
        'can_edit_saved': true,
        'can_delete_saved': true,
      };
    } else {
      expect(r.url.path, '/functions/v1/site-order-workflow-write64');
      final c = Map<String, dynamic>.from(
        jsonDecode((r as http.Request).body) as Map,
      );
      commands.add(c);
      switch (c['action']) {
        case 'preview_queued_reply_generation64':
          expect(c.keys.toSet(), {'action', 'package_id', 'request_id'});
          expect(c['package_id'], preview['package_id']);
          if (mode == 'saved') {
            status = 409;
            value = {'error': 'saved_original_delivery_required'};
          } else if (mode == 'saved-extra') {
            status = 409;
            value = {
              'error': 'saved_original_delivery_required',
              'unknown': true,
            };
          } else {
            value = {'result': preview};
          }
        case 'confirm_queued_reply_generation64':
          expect(c.keys.toSet(), {
            'action',
            'package_id',
            'preview_id',
            'expected_prior_job_id',
            'body_hash',
            'source_hash',
            'render_hash',
            'seal_hash',
            'confirmed',
            'request_id',
          });
          expect(c['confirmed'], true);
          for (final key in [
            'preview_id',
            'expected_prior_job_id',
            'body_hash',
            'source_hash',
            'render_hash',
            'seal_hash',
          ]) {
            expect(c[key], preview[key]);
          }
          final pending = await SiteOrderApprovalJournal.forQueuedGeneration()
              .read(
                actor,
                fixture['company'] as String,
                preview['package_id'] as String,
              );
          expect(pending, {
            'package_id': c['package_id'],
            'preview_id': c['preview_id'],
            'request_id': c['request_id'],
          }, reason: 'durable identifiers before confirmation');
          if (mode == 'confirm-unknown') {
            status = 503;
            value = {'error': 'result_unknown'};
          } else {
            value = {
              'result': {
                'package_id': preview['package_id'],
                'generation_authorization_id': savedId64(60),
                'job_id': mode == 'reuse-job'
                    ? preview['expected_prior_job_id']
                    : savedId64(61),
                'status': 'generation_reconsent_confirmed',
              },
            };
          }
        case 'process_queued_reply_generation64':
          expect(c, {
            'action': 'process_queued_reply_generation64',
            'package_id': preview['package_id'],
            'generation_authorization_id': savedId64(60),
          });
          if (mode == 'pending') {
            value = {
              'result': {
                'package_id': preview['package_id'],
                'status': 'approved_reply_queued',
                'job_id': savedId64(61),
              },
              'reply_processing': 'pending',
              'retry_automatically': false,
            };
          } else {
            value = {
              'result': {
                'package_id': preview['package_id'],
                'status': 'recipient_stored',
                'original_receipt_id': savedId64(62),
              },
            };
          }
        case 'reconcile_queued_reply_generation64':
          expect(c.keys.toSet(), {
            'action',
            'package_id',
            'preview_id',
            'request_id',
          });
          if (mode == 'reconcile-unknown') {
            status = 409;
            value = {'error': 'result_unknown'};
          } else {
            value = {
              'result': {
                'package_id': c['package_id'],
                'preview_id': c['preview_id'],
                'request_id': c['request_id'],
                'operation_state': mode == 'cancelled'
                    ? 'cancelled'
                    : 'accepted',
              },
            };
          }
        default:
          fail('No old approval/recovery/mutation may be invoked');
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final path = Platform.environment['SKO64_UI_REVIEW_SESSION'];
  if (path == null) {
    test(
      'requires dedicated ordinary GoTrue fixture',
      () {},
      skip: 'SKO64_UI_REVIEW_SESSION required; no fabricated JWT',
    );
    return;
  }
  final fixture = Map<String, dynamic>.from(
    jsonDecode(File(path).readAsStringSync()) as Map,
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final mode in [
    'terminal',
    'pending',
    'confirm-unknown',
    'reconcile-unknown',
    'reuse-job',
  ]) {
    test(
      'queued generation exact new wire and durable unknown handling: $mode',
      () async {
        final w = _QueuedWire(fixture, mode);
        final client = SupabaseClient(
          'https://isolated-ui.invalid',
          'isolated-public',
          httpClient: w,
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        try {
          await client.auth.setInitialSession(jsonEncode(w.session));
          await client.auth.recoverSession(jsonEncode(w.session));
          final api = SiteOrderWorkflowRepository(client);
          final id = w.preview['package_id'] as String;
          final pv = await api.previewQueuedGeneration64(id);
          if (const {
            'confirm-unknown',
            'reconcile-unknown',
            'reuse-job',
          }.contains(mode)) {
            await expectLater(
              api.generateQueuedReply64(pv, savedId64(63)),
              throwsA(isA<SiteOrderResultUnknown>()),
            );
          } else {
            final out = await api.generateQueuedReply64(pv, savedId64(63));
            expect(
              (out['result'] as Map)['status'],
              mode == 'terminal' ? 'recipient_stored' : 'approved_reply_queued',
            );
          }
          expect(
            await api.hasPendingQueuedGeneration64(id),
            mode != 'terminal',
          );
          expect(
            await SiteOrderApprovalJournal().read(
              w.actor,
              fixture['company'] as String,
              id,
            ),
            isNull,
          );
          expect(
            await SiteOrderApprovalJournal.forReplyRecovery().read(
              w.actor,
              fixture['company'] as String,
              id,
            ),
            isNull,
          );
          if (mode == 'confirm-unknown' || mode == 'reuse-job') {
            expect(
              w.commands.where(
                (c) => c['action'] == 'process_queued_reply_generation64',
              ),
              isEmpty,
            );
          }
          if (mode != 'terminal') {
            // Reopening a review while unresolved must not generate a new preview.
            final before = w.commands.length;
            await expectLater(
              api.previewQueuedGeneration64(id),
              throwsA(isA<SiteOrderResultUnknown>()),
            );
            expect(w.commands.length, before);
            w.mode = 'cancelled';
            expect(await api.reconcileQueuedGeneration64(id), 'cancelled');
            expect(await api.hasPendingQueuedGeneration64(id), false);
          }
        } finally {
          await client.dispose();
        }
      },
    );
  }
  for (final mode in ['saved', 'saved-extra']) {
    test(
      'saved-original fallback requires exact finite error: $mode',
      () async {
        final w = _QueuedWire(fixture, mode);
        final client = SupabaseClient(
          'https://isolated-ui.invalid',
          'isolated-public',
          httpClient: w,
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        try {
          await client.auth.setInitialSession(jsonEncode(w.session));
          await client.auth.recoverSession(jsonEncode(w.session));
          final api = SiteOrderWorkflowRepository(client);
          await expectLater(
            api.previewQueuedGeneration64(w.preview['package_id'] as String),
            mode == 'saved'
                ? throwsA(isA<SiteOrderSavedReplyAvailable64>())
                : throwsA(isA<SiteOrderResultUnknown>()),
          );
          expect(w.commands.length, 1);
        } finally {
          await client.dispose();
        }
      },
    );
  }
}

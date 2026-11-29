import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/notifications/shared_company_notification_repository75.dart';
import 'package:sk_works/features/notifications/app_notification_repository.dart';
import 'package:sk_works/features/notifications/attention_center_repository.dart';
import 'package:sk_works/features/notifications/notification_business_status.dart';
import 'package:sk_works/features/notifications/notification_target_policy.dart';
import 'package:sk_works/features/approvals/approval_inbox_repository.dart';
import 'approval_inbox_scope_test.dart' show person;
import 'shared_company75_test.dart' show session, actor, company, linkId;

void main() {
  const nid = '70000000-0000-4000-8000-000000000001';
  late SupabaseClient client;
  late SharedCompanyNotificationRepository75 repo;
  late List<http.Request> calls;
  late Map<String, dynamic> target;
  late List<Map<String, dynamic>> pending;
  Completer<void>? gate;
  setUp(() async {
    calls = [];
    gate = null;
    target = {
      'company_id': company,
      'actor_id': actor,
      'link_id': linkId,
      'status': 'pending',
      'incoming': true,
      'revision': 1,
    };
    pending = [
      {
        'id': linkId,
        'company_id': company,
        'company_name': '検証先',
        'revision': 1,
        'created_at': '2026-11-27T00:00:00Z',
        'status': 'pending',
      },
    ];
    client = SupabaseClient(
      'https://notification75.invalid',
      'fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        final name = r.url.path.split('/').last;
        Object? response;
        if (name == 'pending_shared_company_requests75') {
          if (gate != null) await gate!.future;
          response = pending;
        } else if (name == 'shared_company_notification_target75') {
          response = target;
        } else if (name == 'app_notifications') {
          response = [
            {
              'id': nid,
              'kind': 'shared_company_request',
              'action_key': 'shared_company_request',
              'action_id': linkId,
              'title': '共有申請',
              'body': '確認',
              'created_at': '2026-11-27T00:00:00Z',
              'read_at': '2026-11-27T01:00:00Z',
            },
          ];
        } else if (name != 'enqueue_due_invoice_approval_notifications') {
          throw StateError('unexpected endpoint $name');
        }
        return http.Response(
          jsonEncode(response),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.setInitialSession(session());
    repo = SharedCompanyNotificationRepository75(client);
  });
  tearDown(() async {
    await client.dispose();
  });
  test('pending business approvals remain after notification read', () async {
    final notifications = await AppNotificationRepository.forTesting(
      client,
    ).load();
    expect(notifications.single.read, true);
    expect(notifications.single.hasBusinessTarget, true);
    expect(
      notifications.single.businessStatus.state,
      NotificationBusinessState.pending,
    );
    expect(mapAttentionNotification(notifications.single).needsAction, true);
  });
  test(
    'completed sharing request is no longer an actionable approval',
    () async {
      target['status'] = 'accepted';
      final notifications = await AppNotificationRepository.forTesting(
        client,
      ).load();
      expect(mapAttentionNotification(notifications.single).needsAction, false);
    },
  );
  test(
    'pending scope exact and concurrent badge reads coalesce one RPC',
    () async {
      gate = Completer<void>();
      final a = repo.pending(company),
          b = SharedCompanyNotificationRepository75(client).pending(company);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        calls
            .where(
              (r) => r.url.path.endsWith('/pending_shared_company_requests75'),
            )
            .length,
        1,
      );
      gate!.complete();
      expect((await a).single['id'], linkId);
      expect(await b, await a);
      final args = jsonDecode(calls.single.body) as Map;
      expect(args, {'p_company_id': company});
    },
  );
  test('foreign company pending receipts fail closed', () async {
    pending.single['company_id'] = 'other';
    await expectLater(repo.pending(company), throwsStateError);
  });
  test('financial field leakage in sharing pending is refused', () async {
    pending.single['salary_yen'] = 999;
    await expectLater(repo.pending(company), throwsStateError);
  });
  test(
    'notification validates actor company and exact link before opening',
    () async {
      await repo.target(nid, companyId: company, linkId: linkId);
      target['actor_id'] = 'other';
      await expectLater(repo.target(nid), throwsStateError);
    },
  );
  test(
    'different link receipt and malformed notification never open',
    () async {
      await expectLater(repo.target(nid, linkId: 'wrong'), throwsStateError);
      final count = calls.length;
      await expectLater(repo.target('broken'), throwsStateError);
      expect(calls.length, count);
    },
  );
  test(
    'old account cannot receive a result started by earlier actor',
    () async {
      gate = Completer<void>();
      final request = repo.pending(company);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await client.auth.setInitialSession(
        session(uid: '10000000-0000-4000-8000-000000000002'),
      );
      gate!.complete();
      await expectLater(request, throwsStateError);
    },
  );
  test(
    'sharing category requires owner/admin trade read, not financial or registration scope',
    () {
      expect(
        ApprovalInboxScope(
          person('owner', {'can_view_card_trade_companies': true}),
        ).allowed,
        contains(ApprovalInboxKind.sharedCompany),
      );
      for (final role in ['manager', 'worker', 'viewer']) {
        expect(
          ApprovalInboxScope(
            person(role, {
              'can_view_card_trade_companies': true,
              'can_edit_card_invoice_payments': true,
              'can_review_employee_onboarding': true,
            }),
          ).allowed,
          isNot(contains(ApprovalInboxKind.sharedCompany)),
        );
      }
      expect(
        ApprovalInboxScope(person('owner')).allowed,
        isNot(contains(ApprovalInboxKind.sharedCompany)),
      );
    },
  );
  test('sharing notice requires an exact UUID target', () {
    expect(
      notificationTargetIsValid(sharedCompanyRequestAction75, null),
      false,
    );
    expect(
      notificationTargetIsValid(sharedCompanyRequestAction75, linkId),
      true,
    );
  });
}

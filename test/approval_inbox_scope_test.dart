import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/approvals/approval_inbox_repository.dart';
import 'package:sk_works/features/approvals/approval_pending_badge.dart';
import 'package:sk_works/features/approvals/approvals_hub_page.dart';

HomeIdentity person(String role, [Map<String, bool> p = const {}]) =>
    HomeIdentity(
      role: role,
      companyName: '検証会社',
      displayName: '検証者',
      companyId: '00000000-0000-4000-8000-000000000001',
      permissions: p,
    );

void main() {
  const id = '00000000-0000-4000-8000-000000000002';
  test(
    'registration assignee receives no financial or site categories implicitly',
    () {
      final scope = ApprovalInboxScope(
        person('manager', {'can_review_employee_onboarding': true}),
      );
      expect(scope.allowed, {ApprovalInboxKind.onboarding});
      expect(ApprovalInboxScope(person('manager')).allowed, isEmpty);
      expect(ApprovalInboxScope(person('viewer')).allowed, isEmpty);
      expect(
        ApprovalInboxScope(
          person('viewer', {
            'can_review_employee_onboarding': true,
            'can_approve_daily_report_edits': true,
          }),
        ).allowed,
        isEmpty,
      );
      expect(
        ApprovalInboxScope(
          person('worker', {'can_review_employee_onboarding': true}),
        ).allowed,
        isEmpty,
      );
      expect(ApprovalInboxScope(person('worker')).allowed, isEmpty);
    },
  );
  test(
    'financial category requires an explicit editable financial card for sub-admin',
    () {
      expect(
        ApprovalInboxScope(
          person('manager', {'can_view_card_invoice_payments': true}),
        ).allowed,
        isNot(contains(ApprovalInboxKind.routeBilling)),
      );
      expect(
        ApprovalInboxScope(
          person('manager', {'can_edit_card_invoice_payments': true}),
        ).allowed,
        contains(ApprovalInboxKind.routeBilling),
      );
      expect(
        ApprovalInboxScope(
          person('viewer', {'can_edit_card_invoice_payments': true}),
        ).allowed,
        isNot(contains(ApprovalInboxKind.routeBilling)),
      );
    },
  );
  test(
    'owner keeps access while daily approval still requires its explicit assignment',
    () {
      final allowed = ApprovalInboxScope(person('owner')).allowed;
      expect(allowed, contains(ApprovalInboxKind.onboarding));
      expect(allowed, contains(ApprovalInboxKind.routeBilling));
      expect(allowed, isNot(contains(ApprovalInboxKind.dailyReport)));
    },
  );
  test(
    'one pending request counts once even without notification and duplicate rows',
    () async {
      final snapshot = await readApprovalInbox(
        allowed: {ApprovalInboxKind.onboarding},
        read: (_) async => [
          {'invite_id': id},
          {'invite_id': id},
        ],
      );
      expect(snapshot.count, 1);
      expect(snapshot.complete, isTrue);
    },
  );
  test('unpermitted source is never read', () async {
    final called = <ApprovalInboxKind>[];
    await readApprovalInbox(
      allowed: {ApprovalInboxKind.onboarding},
      read: (kind) async {
        called.add(kind);
        return [];
      },
    );
    expect(called, [ApprovalInboxKind.onboarding]);
  });
  test(
    'failed or malformed sources stay unknown instead of reporting all complete',
    () async {
      for (final raw in [
        null,
        [
          {'invite_id': 'broken'},
        ],
      ]) {
        final snapshot = await readApprovalInbox(
          allowed: {ApprovalInboxKind.onboarding},
          read: (_) async => raw,
        );
        expect(snapshot.complete, isFalse);
        expect(snapshot.counts, isEmpty);
        expect(snapshot.unavailable, {ApprovalInboxKind.onboarding});
      }
    },
  );
  test('one failed source does not erase verified pending tasks', () async {
    final snapshot = await readApprovalInbox(
      allowed: {ApprovalInboxKind.onboarding, ApprovalInboxKind.attendance},
      read: (kind) async {
        if (kind == ApprovalInboxKind.attendance) {
          throw StateError('unavailable');
        }
        return [
          {'invite_id': id},
        ];
      },
    );
    expect(snapshot.count, 1);
    expect(snapshot.complete, isFalse);
  });
  testWidgets(
    'registration-only approver sees registration and no financial category',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ApprovalsHubPage(
            identity: person('manager', {
              'can_review_employee_onboarding': true,
            }),
            load: (_) async => const ApprovalInboxSnapshot(
              counts: {ApprovalInboxKind.onboarding: 1},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('従業員の本登録承認'), findsOneWidget);
      expect(find.text('ルート請求数量の承認待ち'), findsNothing);
      expect(find.text('現場データの承認待ち'), findsNothing);
      expect(find.text('1'), findsOneWidget);
    },
  );
  testWidgets(
    'badge shows unknown on failed source rather than hiding as zero',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ApprovalPendingBadge(
              identity: person('owner'),
              child: const Icon(Icons.fact_check),
              load: () async => const ApprovalInboxSnapshot(
                counts: {},
                unavailable: {ApprovalInboxKind.onboarding},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('?'), findsOneWidget);
    },
  );
  testWidgets('identity change discards a late badge response', (tester) async {
    final delayed = Completer<ApprovalInboxSnapshot>();
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: ApprovalPendingBadge(
          key: key,
          identity: person('owner'),
          child: const Icon(Icons.fact_check),
          load: () => delayed.future,
        ),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        home: ApprovalPendingBadge(
          key: key,
          identity: person('viewer'),
          child: const Icon(Icons.fact_check),
          load: () async => const ApprovalInboxSnapshot(counts: {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    delayed.complete(
      const ApprovalInboxSnapshot(counts: {ApprovalInboxKind.onboarding: 3}),
    );
    await tester.pumpAndSettle();
    expect(find.text('3'), findsNothing);
  });
}

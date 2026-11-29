import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/approvals/approval_inbox_repository.dart';
import 'package:sk_works/features/approvals/approvals_hub_page.dart';

void main() {
  testWidgets(
    'a failed count remains unknown rather than a zero approval badge',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ApprovalsHubPage(
            identity: const HomeIdentity(
              role: 'manager',
              companyName: '検証',
              displayName: '担当者',
              permissions: {'can_review_employee_onboarding': true},
            ),
            load: (_) async => const ApprovalInboxSnapshot(
              counts: {},
              unavailable: {ApprovalInboxKind.onboarding},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('従業員の本登録承認'), findsOneWidget);
      expect(find.text('一部の承認件数を確認できません。再読み込みしてください。'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(find.text('ルート請求数量の承認待ち'), findsNothing);
    },
  );
}

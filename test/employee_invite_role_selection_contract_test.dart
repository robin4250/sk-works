import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('invite stores requested role and approval-assignee intent', () {
    final sql = read(
      'supabase/migrations/20260922024000_add_invite_role_and_approver_selection.sql',
    );

    expect(sql, source_match.code('requested_role'));
    expect(sql, source_match.code('requested_approval_assignee'));
    expect(sql, source_match.code('replace_approval_assignee_user_id'));
    expect(sql, source_match.code("requested_role in ('viewer','manager')"));
    expect(sql, source_match.code('approval_assignee_limit_reached'));
    expect(sql, source_match.code('approval_assignee_replacement_invalid'));
    expect(sql, source_match.code('pg_advisory_xact_lock'));
  });

  test('initial invitations only grant ordinary employee access', () {
    final edge = read('supabase/functions/create-employee-invite/index.ts');

    expect(
      edge,
      source_match.code('callerRole === "owner" || callerRole === "admin"'),
    );
    expect(edge, source_match.code('requestedRole'));
    expect(edge, source_match.code('requestedApprovalAssignee'));
    expect(edge, source_match.code('サブ管理者・承認担当者の指定は管理者だけが行えます。'));
    expect(
      edge,
      source_match.code(
        '!canAssignManagementRole && (requestedRole !== "viewer" || requestedApprovalAssignee || replaceApprovalAssigneeUserId !== null)',
      ),
    );
  });

  test('admin invite UI supports fourth-approver replacement popup', () {
    final page = read('lib/features/people/employee_invite_page.dart');

    expect(page, source_match.code('サブ管理者にする'));
    expect(page, source_match.code('承認担当者にする'));
    expect(page, source_match.code('承認担当者は最大3名です'));
    expect(page, source_match.code('この人を外す'));
    expect(page, source_match.code("child: Text(_tr('閉じる', 'Close'))"));
    expect(page, source_match.code('_makeSubAdmin = true'));
  });

  test('onboarding reviewers can see requested role and replacement', () {
    final migration = read(
      'supabase/migrations/20260922024000_add_invite_role_and_approver_selection.sql',
    );
    final page = read(
      'lib/features/auth/employee_onboarding_approvals_page.dart',
    );
    final repository = read(
      'lib/features/auth/employee_onboarding_repository.dart',
    );

    expect(
      migration,
      source_match.code('pending_employee_onboarding_review_rows'),
    );
    expect(
      repository,
      source_match.code('pending_employee_onboarding_review_rows'),
    );
    expect(page, source_match.code('本登録後の役割'));
    expect(page, source_match.code('承認担当者'));
    expect(page, source_match.code('入れ替え対象'));
  });

  test(
    'unified registration preserves admin initial guidance and sub-admin addition',
    () {
      final app = read('lib/app_v2.dart');

      expect(app, source_match.code("key: 'employee_register'"));
      expect(
        read('lib/features/people/employee_initial_registration_page.dart'),
        source_match.code('EmployeeRegistrationPage()'),
      );
      expect(app, isNot(source_match.code("key: 'initial_registration'")));
      expect(app, source_match.code("case 'initial_registration':"));
      expect(app, source_match.code('EmployeeInitialRegistrationPage'));
      expect(
        app,
        source_match.code(
          "if (!_identity.can('can_view_card_employee_register') || _identity.companyId == null) { return; }",
        ),
      );
      expect(
        app,
        source_match.code(
          'EmployeeInitialRegistrationPage(companyId: _identity.companyId)',
        ),
      );
    },
  );

  test(
    'manuals direct role changes and viewer invitations to permission management',
    () {
      final manual = read('lib/features/help/manual_content.dart');

      expect(manual, source_match.code('従業員を一般ユーザーとして登録'));
      expect(manual, source_match.code('閲覧者を追加する場合は「閲覧者招待」を開く'));
      expect(manual, source_match.code('役割とカード権限の指定・承認担当者の指定は管理者が行います。'));
    },
  );
}

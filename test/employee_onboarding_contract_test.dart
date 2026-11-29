import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('employee registration is available to every company member', () {
    final edge = read('supabase/functions/create-employee-invite/index.ts');
    final app = read('lib/app_v2.dart');

    expect(edge, source_match.code('company_members?user_id=eq.'));
    expect(edge, isNot(source_match.code('can_manage_people')));
    expect(app, source_match.code("key: 'employee_register'"));
    expect(app, source_match.code("SkoLanguageController.tr('従業員登録')"));
  });

  test('employee invite supports temporary password share and QR', () {
    final edge = read('supabase/functions/create-employee-invite/index.ts');
    final page = read('lib/features/people/employee_invite_page.dart');
    final scanner = read('lib/features/auth/employee_invite_scanner_page.dart');

    expect(edge, source_match.code('temporaryPassword'));
    expect(edge, source_match.code('qrPayload'));
    expect(page, source_match.code('SMS・メッセージなどで共有'));
    expect(page, source_match.code('QrImageView'));
    expect(scanner, source_match.code('sko_employee_invite'));
    expect(scanner, source_match.code('MobileScanner'));
  });

  test('invited user must change primary password before profile', () {
    final gate = read('lib/features/auth/auth_gate.dart');
    final pages = read('lib/features/auth/employee_onboarding_pages.dart');
    final repo = read('lib/features/auth/secure_onboarding_repository.dart');

    expect(gate, source_match.code('_GateStatus.employeePassword'));
    expect(gate, source_match.code('_GateStatus.employeeProfile'));
    expect(repo, source_match.code('mark_employee_initial_password_changed'));
    expect(pages, source_match.code('本パスワードを設定して次へ'));
  });

  test('employee profile requires identity and emergency information', () {
    final sql = read(
      'supabase/migrations/20260922004500_add_employee_onboarding_profile_and_approval.sql',
    );
    final pages = read('lib/features/auth/employee_onboarding_pages.dart');

    for (final field in [
      'address',
      'blood_type',
      'family_composition',
      'emergency_relation',
      'emergency_name',
      'emergency_phone',
      'emergency_address',
      'portrait_path',
      'my_number_front_path',
      'my_number_back_path',
    ]) {
      expect(sql, contains(field));
    }

    expect(pages, isNot(source_match.code('マイナンバーカード 表面')));
    expect(pages, isNot(source_match.code('マイナンバーカード 裏面')));
    expect(pages, source_match.code('本人の写真'));
    expect(pages, source_match.code('家族構成'));
    expect(pages, source_match.code('緊急連絡先'));
  });

  test('one reviewer approval completes employee registration', () {
    final sql = read(
      'supabase/migrations/20260922004500_add_employee_onboarding_profile_and_approval.sql',
    );
    final page = read(
      'lib/features/auth/employee_onboarding_approvals_page.dart',
    );

    expect(sql, source_match.code('approve_employee_onboarding'));
    expect(
      sql,
      source_match.code(
        "values(v_invite.company_id, v_invite.auth_user_id, 'viewer')",
      ),
    );
    expect(sql, source_match.code("set status = 'approved'"));
    expect(
      sql,
      source_match.code("action_key = 'employee_onboarding_approval'"),
    );
    expect(
      page,
      source_match.code('child: Text(SkoLanguageController.tr("本登録"))'),
    );
  });

  test('employee onboarding documents remain private', () {
    final sql = read(
      'supabase/migrations/20260922004500_add_employee_onboarding_profile_and_approval.sql',
    );

    expect(sql, source_match.literal('employee-onboarding-documents'));
    expect(sql, source_match.code('false'));
    expect(sql, source_match.code('employee_onboarding_documents_read'));
    expect(
      sql,
      source_match.code('private.can_review_employee_onboarding_user'),
    );
  });

  test('unused temporary invite expires but started onboarding does not', () {
    final sql = read(
      'supabase/migrations/20260922002000_add_employee_invite_foundation.sql',
    );

    expect(sql, source_match.code("v_row.status = 'invited'"));
    expect(sql, source_match.code("set status = 'cancelled'"));
    expect(sql, source_match.code("interval '14 days'"));
  });
}

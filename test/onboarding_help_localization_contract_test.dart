import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/international/languages/en/english_language_pack.dart';

void main() {
  test(
    'login screen keeps administrator signup distinct from employee initial registration',
    () {
      final auth = File(
        'lib/features/auth/secure_onboarding_pages.dart',
      ).readAsStringSync();

      expect(auth, contains('管理者として初めて登録する'));
      expect(auth, contains('class InitialRegistrationChoicePage'));
      expect(auth, contains('SecureAuthEntry.administratorRegistration'));
      expect(auth, contains('SecureAuthEntry.employeeRegistration'));
      expect(auth, contains("ValueKey('initial-registration-entry')"));
      expect(auth, isNot(contains('_registerMode = !_registerMode')));
      expect(auth, isNot(contains("_registerMode ? 'ログインへ戻る' : '初回登録'")));
    },
  );

  test('employee onboarding uses language controller and contextual help', () {
    final pages = File(
      'lib/features/auth/employee_onboarding_pages.dart',
    ).readAsStringSync();
    final scanner = File(
      'lib/features/auth/employee_invite_scanner_page.dart',
    ).readAsStringSync();

    expect(
      pages,
      contains("import '../../international/language_controller.dart';"),
    );
    expect(pages, contains('Icons.help_outline'));
    expect(pages, contains("SkoLanguageController.tr('本パスワード設定')"));
    expect(pages, contains("SkoLanguageController.tr('本人情報登録')"));
    expect(pages, contains("SkoLanguageController.tr('本登録承認待ち')"));
    expect(pages, contains("SkoLanguageController.tr('本登録を申請')"));
    expect(scanner, contains('Icons.help_outline'));
    expect(scanner, contains("SkoLanguageController.tr('従業員登録QRを読み取る')"));
  });

  test('English language pack covers employee onboarding flow', () {
    for (final key in [
      '本パスワード設定',
      '本人情報登録',
      '本登録を申請',
      '本登録承認待ち',
      '承認状況を更新',
      'この従業員登録は期限切れです',
      '従業員登録QRを読み取る',
      'この画面の使い方',
    ]) {
      expect(englishLanguagePack.strings.containsKey(key), isTrue, reason: key);
    }
  });

  test('employee onboarding keeps existing secure workflow links', () {
    final gate = File('lib/features/auth/auth_gate.dart').readAsStringSync();
    final pages = File(
      'lib/features/auth/employee_onboarding_pages.dart',
    ).readAsStringSync();

    expect(gate, contains('_GateStatus.employeePassword'));
    expect(gate, contains('_GateStatus.employeeProfile'));
    expect(gate, contains('_GateStatus.employeeApprovalPending'));
    expect(pages, contains('setEmployeePrimaryPassword'));
    expect(pages, contains('submitProfile'));
  });
}

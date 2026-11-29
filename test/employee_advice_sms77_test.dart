import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_advice_sms77.dart';
import 'package:sk_works/features/people/employee_registration_advice77.dart';
import 'package:sk_works/features/people/employee_registration_progress.dart';

void main() {
  test('SMS body escapes message text without adding another recipient', () {
    final uri = registrationAdviceSmsUri77('09000000000', '手順 A&B\n確認?');
    expect(uri.scheme, 'sms');
    expect(uri.path, '+819000000000');
    expect(uri.queryParameters, {'body': '手順 A&B\n確認?'});
    expect(() => registrationAdviceSmsUri77('09000000000;09011111111', 'test'),
        throwsFormatException);
  });
  test('normal SKO use hands support over to the in-app guide', () {
    expect(employeeRegistrationSms77(name: 'テスト',
      progress: EmployeeRegistrationProgress.registered,
      invitation: EmployeeInvitationStatus.approved, expired: false,
      english: false), isNull);
  });
  test('profile-pending recipient gets submission steps and no credentials', () {
    final body = employeeRegistrationSms77(name: 'テスト',
      progress: EmployeeRegistrationProgress.inProgress,
      invitation: EmployeeInvitationStatus.profilePending, expired: false,
      english: false)!;
    expect(body, contains('申請が届くと会社側で承認できます'));
    expect(body, isNot(contains('サポートする方へ')));
    expect(body, isNot(contains('初回ログインパスワード\n')));
  });
  testWidgets('cancelling preview never invokes permission check or composer', (tester) async {
    var checks = 0; var drafts = 0;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) =>
      TextButton(onPressed: () async { await showRegistrationAdviceSms77(context,
        name: 'テスト', phone: '09000000000', message: '登録申請を送ってください。',
        beforeCompose: () async { checks++; },
        compose: (_) async { drafts++; return true; }); }, child: const Text('案内')))));
    await tester.tap(find.text('案内')); await tester.pumpAndSettle();
    expect(drafts, 0); expect(checks, 0);
    await tester.tap(find.text('戻る')); await tester.pumpAndSettle();
    expect(drafts, 0); expect(checks, 0);
  });
  testWidgets('confirmed preview rechecks permission before opening an OS draft', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) =>
      TextButton(onPressed: () async { await showRegistrationAdviceSms77(context,
        name: 'テスト', phone: '09000000000', message: '本人情報の入力',
        beforeCompose: () async { calls.add('permission'); },
        compose: (uri) async { calls.add('draft'); expect(uri.queryParameters['body'], '本人情報の入力'); return true; }); }, child: const Text('案内')))));
    await tester.tap(find.text('案内')); await tester.pumpAndSettle();
    expect(calls, isEmpty);
    await tester.tap(find.text('SMS作成画面を開く')); await tester.pumpAndSettle();
    expect(calls, ['permission', 'draft']);
  });
  testWidgets('revoked permission after preview blocks the composer', (tester) async {
    var drafts = 0; Object? failure;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) =>
      TextButton(onPressed: () async { try { await showRegistrationAdviceSms77(context,
        name: 'テスト', phone: '09000000000', message: '本人情報の入力',
        beforeCompose: () async { throw StateError('permission revoked'); },
        compose: (_) async { drafts++; return true; }); } catch (error) { failure = error; } }, child: const Text('案内')))));
    await tester.tap(find.text('案内')); await tester.pumpAndSettle();
    await tester.tap(find.text('SMS作成画面を開く')); await tester.pumpAndSettle();
    expect(drafts, 0); expect(failure, isStateError);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/support/support_invitation_sms159.dart';
import 'package:sk_works/features/auth/first_access_policy131.dart';
import 'package:sk_works/features/auth/initial_or_returning_auth131.dart';
import 'package:sk_works/features/auth/invited_first_access_page131.dart';

void main() {
  const id = '00000000-0000-4000-8000-000000000159';
  const phone = '09000000159';
  final code = 'a' * 48;
  Map<String, Object> response() => {'id': id, 'phone': phone, 'code': code};
  test('only the intended phone and a real company registration code are accepted', () {
    expect(() => SupportNewMainInvitation159.parse(response(), '+819000000159'), returnsNormally);
    for (final bad in [
      {...response(), 'phone': '09000000999'},
      {...response(), 'code': 'a' * 64},
      {...response(), 'id': 'https://untrusted.example/'},
    ]) {
      expect(() => SupportNewMainInvitation159.parse(bad, phone), throwsFormatException);
    }
  });
  test('SMS keeps two blank lines and extracts the registration code without mistaking the support token for a password', () {
    final token = 'b' * 64;
    final link = 'https://app.skojapan.com/#/support-invite?token=$token';
    final invite = SupportNewMainInvitation159.parse(response(), phone);
    for (final english in [false, true]) {
      final message = invite.message('Support invitation\n$link', english: english);
      expect(message, startsWith('$code\n\n\n'));
      expect(extractFirstAccessCode131(message), code);
      expect(message, contains(link));
      expect(message, contains('https://skojapan.com/install/invite/'));
      expect(message, isNot(contains('SKO-B-')));
    }
  });
  testWidgets('explicit support first-use entry stays first-use on a device used before', (tester) async {
    SharedPreferences.setMockInitialValues({FirstAccessPresentation131.key: true});
    await tester.pumpWidget(MaterialApp(home: InitialOrReturningAuth131(
      forceFirstUse: true, onAuthenticated: () {},
    )));
    await tester.pumpAndSettle();
    expect(find.byType(InvitedFirstAccessPage131), findsOneWidget);
    expect(find.text('登録準備を送信'), findsOneWidget);
  });
  testWidgets('new recipient cannot copy a code-less SMS; a changed actor discards issued credentials', (tester) async {
    var current = true;
    var calls = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SupportInvitationSmsDialog159(
      draft: 'support invitation', isCurrent: () => current,
      prepare: (name, number) async { calls++; current = false; return response(); },
    ))));
    await tester.tap(find.text('SKO未登録の方（自分の会社を新規登録）'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, '案内文をコピー')).onPressed, isNull);
    await tester.enterText(find.byType(TextField).at(0), '検証担当者');
    await tester.enterText(find.byType(TextField).at(1), phone);
    await tester.ensureVisible(find.text('会社登録コード付きの案内を作成'));
    await tester.tap(find.text('会社登録コード付きの案内を作成'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, '案内文をコピー')).onPressed, isNull);
    expect(find.textContaining(code), findsNothing);
  });
}

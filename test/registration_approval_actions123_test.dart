import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/settings/registration_approval_actions123.dart';

import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/languages/en/english_language_pack.dart';

void main() {
  testWidgets('English uses the same four approval actions', (t) async {
    final previous = SkoLanguageController.pack.value;
    SkoLanguageController.pack.value = englishLanguagePack;
    addTearDown(() => SkoLanguageController.pack.value = previous);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RegistrationApprovalActions123(
            code: 'a' * 48,
            canUse: () => true,
            copyCode: () async {},
            composeSms: () async {},
            shareMessage: () async {},
          ),
        ),
      ),
    );
    for (final label in [
      'Approval code',
      'Copy approval code',
      'Send invitation SMS',
      'Share SMS invitation',
    ])
      expect(find.text(label), findsOneWidget);
  });

  testWidgets(
    'only the issued 48-character code is copied, SMS/shared actions are explicit and scope retirement blocks them',
    (t) async {
      final code = 'a' * 48;
      var current = true;
      final calls = <String>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RegistrationApprovalActions123(
              code: code,
              canUse: () => current,
              copyCode: () async {
                calls.add(code);
              },
              composeSms: () async {
                calls.add('sms');
              },
              shareMessage: () async {
                calls.add('share');
              },
            ),
          ),
        ),
      );
      expect(find.text('承認コード表示'), findsOneWidget);
      expect(find.text(code), findsOneWidget);
      for (final key in ['copy', 'sms', 'share']) {
        await t.tap(find.byKey(ValueKey('registration-approval-${key}123')));
        await t.pumpAndSettle();
      }
      expect(calls, [code, 'sms', 'share']);
      current = false;
      await t.tap(find.byKey(const ValueKey('registration-approval-copy123')));
      await t.pumpAndSettle();
      expect(calls, hasLength(3));
    },
  );
  testWidgets(
    'a referral UUID cannot be presented as a registration approval',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: RegistrationApprovalActions123(
            code: '10000000-0000-4000-8000-000000000001',
            canUse: () => true,
            copyCode: () async {},
            composeSms: () async {},
            shareMessage: () async {},
          ),
        ),
      );
      expect(find.byType(SelectableText), findsNothing);
      expect(find.byType(TextButton), findsNothing);
    },
  );
}

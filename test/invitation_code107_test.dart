import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/referrals/invitation_code107.dart';

void main() {
  const code = '82000000-0000-4000-8000-000000000004';
  testWidgets(
    'existing number and exact invite fragment can be copied without issuing',
    (t) async {
      String? copied;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData')
              copied = call.arguments['text'] as String;
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
      var current = true;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InvitationCode107(code: code, isCurrent: () => current),
          ),
        ),
      );
      expect(find.text(code), findsOneWidget);
      await t.tap(find.text('番号をコピー'));
      await t.pump();
      expect(copied, code);
      await t.tap(find.text('招待リンクをコピー'));
      await t.pump();
      expect(copied, 'https://skojapan.com/install/invite/#invite=$code');
      current = false;
      copied = null;
      await t.tap(find.text('番号をコピー'));
      await t.pump();
      expect(copied, isNull);
    },
  );
  testWidgets('malformed invitation cannot expose a fabricated link', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InvitationCode107(code: 'invalid', isCurrent: () => true),
        ),
      ),
    );
    expect(find.byType(TextButton), findsNothing);
  });
}

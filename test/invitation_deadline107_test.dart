import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/widgets/invitation_deadline107.dart';

void main() {
  final now = DateTime.utc(2026, 11, 29, 13);
  test(
    'same instant has JST deadline and precise remaining days/hours/minutes',
    () {
      final expiry = now.add(const Duration(days: 2, hours: 3, minutes: 4));
      expect(
        invitationDeadlineText107(expiry, now),
        '招待の有効期限：2026/12/02 01:04 JST\n残り2日 3時間4分',
      );
      expect(
        invitationDeadlineText107(expiry.toLocal(), now),
        invitationDeadlineText107(expiry, now),
      );
    },
  );
  test('deadline boundary is expired, never zero hours of validity', () {
    expect(invitationDeadlineText107(now, now), contains('期限切れ'));
    expect(
      invitationDeadlineText107(now.add(const Duration(seconds: 1)), now),
      contains('残り0時間1分'),
    );
  });
  test('used credential is not presented as expired registration', () {
    expect(
      invitationDeadlineText107(
        now.subtract(const Duration(days: 2)),
        now,
        consumed: true,
      ),
      '招待の利用は完了しています',
    );
    expect(
      invitationDeadlineText107(null, now, issued: false),
      contains('まだ発行'),
    );
    expect(invitationDeadlineText107(null, now), contains('未確認'));
  });
  testWidgets(
    'minute timer disposes cleanly and deadline fits mobile large text',
    (t) async {
      await t.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: InvitationDeadline107(
                expiresAt: DateTime.now().add(const Duration(minutes: 2)),
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('招待の有効期限'), findsOneWidget);
      await t.pump(const Duration(minutes: 1));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}

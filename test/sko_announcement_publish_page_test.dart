import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/notifications/sko_announcements.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('official and custom slots have distinct previews', (
    tester,
  ) async {
    final client = (await tester.runAsync(
      () async => SupabaseClient(
        'http://localhost:54321',
        'test-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      ),
    ))!;
    await tester.pumpWidget(
      MaterialApp(home: SkoAnnouncementPublishPage(client: client)),
    );

    expect(find.text('SKOJAPAN.com運営チーム'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'アップデートのお知らせ');
    await tester.tap(find.text('配信内容を確認'));
    await tester.pumpAndSettle();
    expect(find.text('SKOJAPAN.com運営チーム'), findsOneWidget);
    expect(find.text('アップデートのお知らせ'), findsOneWidget);

    await tester.tap(find.text('内容を修正'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SKOJAPAN.com運営チーム'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('告知用枠').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('配信内容を確認'));
    await tester.pumpAndSettle();
    expect(find.text('枠名を入力してください。'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '特別版のご案内');
    await tester.tap(find.text('配信内容を確認'));
    await tester.pumpAndSettle();
    expect(find.text('特別版のご案内'), findsOneWidget);
    expect(find.text('アップデートのお知らせ'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(client.dispose);
  });
}

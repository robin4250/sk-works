import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/chat/chat_audience_notice.dart';

const custom = {'group_type': 'company', 'participants_only': true};
void main() {
  testWidgets(
    'own-only roster is explicit and LINE remains a separate audience',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ChatAudienceNotice(
              group: custom,
              members: [
                {'user_id': 'me'},
              ],
              currentUserId: 'me',
              lineLinked: true,
            ),
          ),
        ),
      );
      expect(find.text('SKOの閲覧範囲：現在はあなたのみ'), findsOneWidget);
      expect(find.textContaining('参加者 1人'), findsOneWidget);
      expect(find.textContaining('元のLINEの参加者とは別です'), findsOneWidget);
      expect(find.textContaining('管理者も、参加していなければ閲覧できません'), findsOneWidget);
    },
  );
  testWidgets('another participant prevents an own-only label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ChatAudienceNotice(
            group: custom,
            members: [
              {'user_id': 'me'},
              {'user_id': 'other'},
            ],
            currentUserId: 'me',
          ),
        ),
      ),
    );
    expect(find.text('SKOの閲覧範囲：参加者限定'), findsOneWidget);
    expect(find.textContaining('参加者 2人'), findsOneWidget);
    expect(find.textContaining('現在はあなたのみ'), findsNothing);
  });
  testWidgets(
    'unloaded roster never claims a person count; tap opens participants',
    (tester) async {
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatAudienceNotice(group: custom, onTap: () => opened = true),
          ),
        ),
      );
      expect(find.textContaining('参加者 0人'), findsNothing);
      await tester.tap(find.textContaining('閲覧範囲・参加者を見る'));
      expect(opened, true);
    },
  );
  testWidgets(
    'role-based chat does not present participants as all eligible viewers',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ChatAudienceNotice(
              group: {'group_type': 'site'},
              members: [
                {'user_id': 'me'},
              ],
              currentUserId: 'me',
            ),
          ),
        ),
      );
      expect(find.textContaining('この一覧は閲覧できる全員の一覧ではありません'), findsOneWidget);
      expect(find.textContaining('現在はあなたのみ'), findsNothing);
      expect(find.textContaining('参加者 1人'), findsNothing);
    },
  );
  testWidgets('narrow screen and enlarged text wrap without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: ChatAudienceNotice(
              group: custom,
              lineLinked: true,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('participant detail preview uses fictitious names', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 660);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final font = FontLoader('SkoWebUI')
      ..addFont(rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'));
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('audience-preview'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'SkoWebUI',
            colorSchemeSeed: const Color(0xff2b59b8),
          ),
          home: Scaffold(
            appBar: AppBar(title: const Text('閲覧範囲・参加者')),
            body: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChatAudienceNotice(
                  group: custom,
                  members: [
                    {'user_id': 'me'},
                  ],
                  currentUserId: 'me',
                  lineLinked: true,
                ),
                Padding(padding: EdgeInsets.all(16), child: Text('参加メンバー　1人')),
                ListTile(
                  leading: CircleAvatar(child: Icon(Icons.person)),
                  title: Text('山田 太郎（仮名）'),
                  trailing: Chip(label: Text('あなた')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('audience-preview')),
      matchesGoldenFile(
        'goldens141/${Platform.isLinux ? 'linux/' : ''}chat-audience.png',
      ),
    );
  });
}

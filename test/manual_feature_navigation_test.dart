import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/help/manual_content.dart';
import 'package:sk_works/features/help/manual_library_page.dart';

void main() {
  testWidgets(
    'contents opens only its selected feature with chapter PDF entry',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ManualLibraryPage(role: ManualRole.general)),
      );
      final first = ManualContent.forRole(ManualRole.general).first;
      final entry = find.widgetWithText(ListTile, first.title);
      await tester.scrollUntilVisible(entry, 200);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(ManualChapterPage), findsOneWidget);
      expect(find.text('この機能のPDFを開く'), findsOneWidget);
      expect(find.text(first.support), findsOneWidget);
      expect(find.text(ManualContent.forRole(ManualRole.general)[1].title), findsNothing);
    },
  );

  testWidgets(
    'brochure contents shares the same feature reader and PDF entry',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ManualLibraryPage(role: ManualRole.general)),
      );
      final contents = find.text('パンフレットの機能別目次');
      await tester.scrollUntilVisible(contents, 200);
      await tester.tap(contents);
      await tester.pumpAndSettle();
      final entry = find.widgetWithText(
        ListTile,
        ManualContent.pamphlet.first.title,
      );
      await tester.scrollUntilVisible(entry, 200);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(ManualChapterPage), findsOneWidget);
      expect(find.text('この機能のPDFを開く'), findsOneWidget);
      expect(find.text(ManualContent.pamphlet.first.support), findsOneWidget);
    },
  );

  test('role sections keep existing order and append new features', () {
    final generalTitles = ManualContent.general.map((s) => s.title).toList();
    final subAdminTitles = ManualContent.subAdmin.map((s) => s.title).toList();
    final adminTitles = ManualContent.admin.map((s) => s.title).toList();
    expect(
      generalTitles,
      containsAllInOrder(['必要書類・資格証', 'プロフィール・ヘルプ・印刷', '交通・雨雲とホームの並べ替え']),
    );
    expect(
      subAdminTitles.indexOf('サブ管理者の役割'),
      subAdminTitles.indexOf('プロフィール・ヘルプ・印刷') + 1,
    );
    expect(
      adminTitles.indexOf('管理者の役割'),
      adminTitles.indexOf('プロフィール・ヘルプ・印刷') + 1,
    );
    expect(ManualContent.pamphlet.map((s) => s.title), contains('ベータ版と実機確認'));
    for (final sections in [
      ManualContent.general,
      ManualContent.subAdmin,
      ManualContent.admin,
      ManualContent.pamphlet,
    ]) {
      expect(
        sections.map((section) => section.title).toSet().length,
        sections.length,
      );
      expect(
        sections.map((section) => section.title),
        contains('交通・雨雲とホームの並べ替え'),
      );
    }
    expect(
      ManualContent.general.map((section) => section.title),
      isNot(contains('LINEトークと月別請求書')),
    );
    expect(
      ManualContent.admin.map((section) => section.title),
      contains('LINEトークと月別請求書'),
    );
  });
}

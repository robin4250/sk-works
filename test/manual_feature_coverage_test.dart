import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/help/manual_content.dart';
import 'package:sk_works/features/help/manual_version.dart';
import 'package:sk_works/features/help/menu_help_catalog.dart';

void main() {
  test(
    'ordinary monthly copy guidance does not promise unsupported identity carry',
    () {
      final guide = ManualContent.admin.singleWhere(
        (section) => section.title == '個別給与設定の確認・登録',
      );
      expect(guide.support, contains('保存済みの月額を参考に新しく追加'));
      expect(guide.support, contains('対象月を登録するまで保存しません'));
      expect(guide.support, contains('重ねて追加せず、その項目を編集'));
      expect(guide.support, contains('共通の0円枠はこの操作の対象ではありません'));
      expect(guide.support, isNot(contains('同じIDで追加')));
    },
  );
  test('basic pay guidance uses the independent company and employee hub', () {
    final help = MenuHelpCatalog.items.singleWhere(
      (item) => item.key == 'payroll_basis_earnings88',
    );
    expect(help.destination, '給料一覧 → 基本給に含める支給');
    expect(help.destination, isNot(contains('社内共通手当')));
    final guide = ManualContent.admin.singleWhere(
      (section) => section.title == '基本給に含める支給（会社）',
    );
    expect(guide.steps.join(' '), contains('会社の項目名・換算条件'));
    expect(guide.steps.join(' '), contains('個人ごとの金額'));
    expect(guide.steps.join(' '), contains('日手当の移行・分類変更'));
    expect(guide.steps.join(' '), contains('基本給に含める支給・別手当'));
    expect(guide.steps.join(' '), contains('個別給与設定から開く場合'));
    expect(guide.steps.join(' '), contains('分類確認を直接開く'));
    expect(guide.steps.join(' '), contains('比較する勤務月は年月で選び'));
    expect(guide.steps.join(' '), contains('ボタンに表示された対象年月'));
    expect(guide.support, contains('許可された社員だけ'));
    expect(guide.support, contains('月を選ぶだけでは保存や給与確定を行いません'));
    expect(guide.steps.join(' '), contains('0円の項目（件数）を設定'));
    expect(guide.support, contains('編集中に0円へ変えても入力行は消えず'));
    expect(guide.support, contains('保存・再読み込み後に整理'));
    expect(guide.support, contains('明細・PDFの0円行は表示しません'));
    expect(guide.support, contains('未確認の数量や金額を0円と認定して隠しません'));
    expect(guide.steps.join(' '), contains('共通項目セットを設定・確認'));
    expect(guide.steps.join(' '), contains('新規従業員の設定を保存'));
    expect(guide.steps.join(' '), contains('不足項目だけ0円で追加'));
    expect(guide.support, contains('保存するだけでは既存の従業員を変更しません'));
    expect(guide.support, contains('既存項目のID・金額・分類・計算条件を保持'));
    expect(guide.support, contains('除外された従業員は変更しません'));
    expect(guide.support, contains('同じ0円項目IDの不足分だけを継承'));
    expect(guide.support, contains('未作成の未来月の設定は新しく作らず'));
    expect(guide.support, contains('同じ支給元・項目ID'));
    expect(guide.support, contains('既に含まれる場合は再度支給しません'));
    expect(guide.support, contains('8時間を7時間に変えません'));
  });
  test(
    'document creation guidance keeps action identity and the two current document types',
    () {
      final item = MenuHelpCatalog.items.singleWhere(
        (item) => item.key == 'trade_documents',
      );
      expect(item.label, '書類制作');
      expect(item.roles, {ManualRole.admin});
      expect(item.destination, contains('書類制作 → 書類倉庫（ひな型）／作成済み書類'));
      expect(item.destination, contains('書類登録 → 会社から共有された書類'));
      final warehouse = ManualContent.admin.singleWhere(
        (section) => section.title == '書類倉庫と従業員別の非公開書類',
      );
      expect(warehouse.support, contains('既存の注文書・請書一覧とは別'));
      expect(warehouse.support, contains('本人へ共有した完成PDFだけ'));
      final guide = ManualContent.admin.singleWhere(
        (section) => section.title == '書類制作で種類と相手会社を選ぶ',
      );
      expect(guide.steps[0], contains('注文書または請書'));
      expect(guide.steps[1], contains('会社名で検索できる通常ページ'));
      expect(guide.steps[2], contains('内容を入力'));
      expect(guide.steps[3], contains('印刷'));
      expect(guide.support, contains('注文書・請書の2種類'));
      expect(guide.support, contains('保存・送信・承認は行いません'));
      for (final unsupported in ['契約書', '領収書', '一括作成']) {
        expect(guide.support, isNot(contains(unsupported)));
      }
    },
  );
  test(
    'every published help feature maps to current chapters and real sources',
    () {
      final inventory =
          jsonDecode(
                File('docs/manual_feature_coverage.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      expect(inventory['revision_date'], ManualVersion.revisionDate);
      final rows = (inventory['items'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final keys = rows.map((row) => row['key'] as String).toList();
      expect(keys.toSet().length, keys.length);
      expect(
        keys.toSet(),
        MenuHelpCatalog.items.map((item) => item.key).toSet(),
      );
      final chapters = [
        for (final role in ManualRole.values) ...ManualContent.forRole(role),
        ...ManualContent.pamphlet,
      ].map((section) => section.title).toSet();
      for (final row in rows) {
        expect(row['chapters'] as List<dynamic>, isNotEmpty);
        expect(row['sources'] as List<dynamic>, isNotEmpty);
        for (final chapter in row['chapters'] as List<dynamic>) {
          expect(
            chapters,
            contains(chapter),
            reason: '${row['key']} links to a missing chapter.',
          );
        }
        for (final source in row['sources'] as List<dynamic>) {
          expect(
            File(source as String).existsSync(),
            isTrue,
            reason: 'Missing reference source for ${row['key']}',
          );
        }
      }
    },
  );

  test(
    'manuals distinguish read-only candidates and formal LINE confirmation',
    () {
      final readOnly = ManualContent.admin.singleWhere(
        (section) => section.title == '本日のLINE出勤候補を確認する',
      );
      expect(readOnly.support, contains('正式な勤怠保存を行いません'));
      final formal = ManualContent.admin.singleWhere(
        (section) => section.title == 'LINE出勤表・請求書の確認と申請',
      );
      expect(formal.steps.join(' '), contains('署名して出勤を申請'));
      expect(formal.support, contains('マスター設定と既存権限'));
    },
  );

  test(
    'manual role guides preserve permission-based payroll settings and admin adjustments',
    () {
      // Viewer is not an employee role and has a separate per-card guide.
      for (final role in [
        ManualRole.general,
        ManualRole.subAdmin,
        ManualRole.admin,
      ]) {
        final titles = ManualContent.forRole(
          role,
        ).map((section) => section.title);
        expect(titles, contains('本人の経費申請と領収書'));
        expect(titles, contains('ノートの作成・検索・ピン留め'));
        expect(titles, contains('アルバムの作成・写真の追加'));
        expect(titles, contains('ルート勤務の現場到着・現場移動'));
      }
      expect(
        ManualContent.viewer.map((section) => section.title),
        contains('閲覧者の使い方'),
      );
      expect(
        ManualContent.viewer.map((section) => section.title),
        contains('閲覧のみと編集可を確認する'),
      );
      expect(
        ManualContent.general.map((section) => section.title),
        isNot(contains('個別給与設定の確認・登録')),
      );
      expect(
        ManualContent.subAdmin.map((section) => section.title),
        contains('個別給与設定の確認・登録'),
      );
      expect(
        ManualContent.subAdmin.map((section) => section.title),
        isNot(contains('給与調整の対象日と登録・修正')),
      );
      expect(
        ManualContent.admin.map((section) => section.title),
        contains('給与調整の対象日と登録・修正'),
      );
      expect(
        ManualContent.subAdmin
            .singleWhere((section) => section.title == '個別給与設定の確認・登録')
            .support,
        contains('閲覧と編集の権限は別'),
      );
    },
  );
  test('retired weather cards are absent from published help and manuals', () {
    expect(
      MenuHelpCatalog.items.map((item) => item.key),
      isNot(contains('weather_forecast')),
    );
    final text = [
      for (final sections in [
        for (final role in ManualRole.values) ManualContent.forRole(role),
        ManualContent.pamphlet,
      ])
        for (final section in sections)
          [
            section.title,
            section.summary,
            section.support,
            ...section.steps,
          ].join(' '),
      for (final item in MenuHelpCatalog.items)
        [item.label, item.purpose, item.destination, item.details].join(' '),
    ].join(' ');
    expect(text, isNot(contains('天気カード')));
    expect(text, isNot(contains('通常ボタン・天気')));
  });
}

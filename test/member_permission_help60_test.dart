import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/help/manual_content.dart';
import 'package:sk_works/features/help/menu_help_catalog.dart';
import 'package:sk_works/features/people/member_card_permission.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  test(
    'viewer is a distinct manual role and unknown membership keeps fallback',
    () {
      expect(ManualContent.fromMembershipRole('viewer'), ManualRole.viewer);
      expect(ManualContent.fromMembershipRole('worker'), ManualRole.general);
      expect(
        ManualContent.fromMembershipRole('unrecognized'),
        ManualRole.general,
      );
      expect(ManualContent.fromMembershipRole('manager'), ManualRole.subAdmin);
      expect(ManualContent.fromMembershipRole('owner'), ManualRole.admin);
      expect(ManualContent.fromMembershipRole('admin'), ManualRole.admin);
      expect(ManualRole.values, hasLength(4));
    },
  );
  test(
    'every role receives fourteen-card access guidance with read-only attendance exception',
    () {
      for (final role in ManualRole.values) {
        final guide = ManualContent.forRole(
          role,
        ).singleWhere((s) => s.title == 'カードごとの閲覧・編集権限');
        final text = [guide.summary, guide.support, ...guide.steps].join('\n');
        for (final definition in memberPermissionCards) {
          expect(text, contains(definition.label));
        }
        for (final label in ['開けない', '閲覧のみ', '編集可']) {
          expect(text, contains(label));
        }
        expect(text, contains('承認担当者'));
        expect(text, contains('本人情報や写真'));
        expect(text, contains('別の権限と手順'));
        expect(text, contains('出勤表一覧は閲覧専用'));
      }
    },
  );
  test(
    'attendance help documents two modes and separate correction authority in both languages',
    () {
      final attendance = MenuHelpCatalog.items.singleWhere(
        (item) => item.key == 'attendance_list',
      );
      expect(attendance.access, isNot(contains('編集')));
      expect(attendance.details, contains('「開けない」「閲覧のみ」の2つ'));
      expect(attendance.details, contains('別の編集権限と承認手順'));
      final english = LanguagePackRegistry.resolve('en');
      expect(
        english.translate(attendance.details),
        contains('No access and View only'),
      );
      for (final role in ManualRole.values) {
        final guide = ManualContent.forRole(
          role,
        ).singleWhere((s) => s.title == 'カードごとの閲覧・編集権限');
        expect(
          guide.steps.map(english.translate),
          contains(
            'Attendance list is view-only. Choose No access or Read only; editing is not available.',
          ),
        );
      }
    },
  );
  test(
    'actual visible keys allow viewer card help without granting extra help keys',
    () {
      const keys = {
        'company_tax_rates',
        'payroll_settings',
        'trade_documents',
        'invoice_payments',
        'trade_companies',
      };
      final visible = MenuHelpCatalog.visibleFor(
        role: ManualRole.viewer,
        visibleKeys: keys,
      );
      expect(visible.map((x) => x.key).toSet(), keys);
      expect(
        MenuHelpCatalog.visibleFor(role: ManualRole.admin, visibleKeys: {}),
        isEmpty,
      );
      final fallback = MenuHelpCatalog.visibleFor(role: ManualRole.viewer);
      expect(fallback.any((x) => keys.contains(x.key)), false);
    },
  );
  test(
    'financial help distinguishes saved reads from creation and separate duties',
    () {
      final items = {for (final item in MenuHelpCatalog.items) item.key: item};
      expect(
        items['payroll_settings']!.destination,
        isNot(contains('閲覧者は閲覧のみ')),
      );
      expect(items['invoices']!.details, contains('未保存の注文請書は自動生成せず'));
      expect(items['payment_certificates']!.details, contains('閲覧だけで自動再計算'));
      expect(items['invoice_payments']!.details, contains('承認担当者への指定'));
      expect(
        ManualContent.forRole(ManualRole.viewer),
        isNot(same(ManualContent.general)),
      );
    },
  );
  test(
    'all manual and help text has an English translation in the shipped language pack',
    () {
      final english = LanguagePackRegistry.resolve('en');
      final japanese = RegExp(r'[ぁ-んァ-ヶ一-龠]');
      final sources = <String>{
        for (final role in ManualRole.values) ManualContent.roleLabel(role),
        for (final sections in [
          for (final role in ManualRole.values) ManualContent.forRole(role),
          ManualContent.pamphlet,
        ])
          for (final section in sections) ...[
            section.title,
            section.summary,
            section.buttonLabel,
            section.support,
            ...section.steps,
          ],
        for (final item in MenuHelpCatalog.items) ...[
          item.label,
          item.purpose,
          item.destination,
          item.access,
          item.details,
        ],
      };
      final missing = <String>[];
      for (final source in sources.where(japanese.hasMatch)) {
        final translated = english.translate(source);
        if (japanese.hasMatch(translated)) missing.add(source);
      }
      expect(missing, isEmpty, reason: 'All shipped help text must have English translations');
    },
  );
}

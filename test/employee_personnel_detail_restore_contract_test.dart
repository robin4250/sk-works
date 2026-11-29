import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/phone_display.dart';

void main() {
  test(
    'employee detail allows scoped viewers while edits remain management-only',
    () {
      final repository = File(
        'lib/features/people/people_cloud_repository.dart',
      ).readAsStringSync();
      final page = File(
        'lib/features/people/people_cloud_page.dart',
      ).readAsStringSync();

      expect(repository, source_match.code("member.role == 'owner'"));
      expect(repository, source_match.code("member.role == 'admin'"));
      expect(
        repository,
        source_match.code("readPersonnel(expectedCompany:companyId)"),
      );
      expect(repository, source_match.code("member.role == 'viewer'"));
      expect(page, source_match.code("onDetails: !_canViewPeople"));
      expect(page, source_match.code("privacySession: session"));
      expect(page, source_match.code("canManage: canManage"));
      expect(repository, source_match.literal('employee_personnel_view'));
    },
  );

  test('employee detail page exposes required personnel fields', () {
    final page = File(
      'lib/features/people/employee_personnel_detail_page.dart',
    ).readAsStringSync();

    for (final label in [
      '名前',
      '区分',
      '血液型',
      '職種',
      '電話番号',
      '住所',
      '緊急連絡先氏名',
      '続柄',
      '緊急連絡先電話番号',
      '緊急連絡先住所',
    ]) {
      expect(page, contains(label));
    }

    expect(page, source_match.literal('送信'));
    expect(page, source_match.literal('印刷'));
    expect(page, source_match.literal('社員一覧'));
    expect(page, source_match.literal('個別'));
    expect(page, source_match.literal('電話番号'));
    expect(page, source_match.literal('緊急連絡先電話番号'));
    final quotedPage = page.replaceAll('"', "'");
    final nameIndex = quotedPage.indexOf("'名前'");
    final kindIndex = quotedPage.indexOf("'区分'");
    final bloodIndex = quotedPage.indexOf("'血液型'");
    final roleIndex = quotedPage.indexOf("'職種'");
    final phoneIndex = quotedPage.indexOf("label: '電話番号'");
    final addressIndex = quotedPage.indexOf("label: '住所'");
    final emergencyNameIndex = quotedPage.indexOf("'緊急連絡先氏名'");
    final relationIndex = quotedPage.indexOf("'続柄'");
    final emergencyPhoneIndex = quotedPage.indexOf("label: '緊急連絡先電話番号'");
    final emergencyAddressIndex = quotedPage.indexOf("label: '緊急連絡先住所'");
    expect(nameIndex, lessThan(kindIndex));
    expect(kindIndex, lessThan(bloodIndex));
    expect(bloodIndex, lessThan(roleIndex));
    expect(roleIndex, lessThan(phoneIndex));
    expect(phoneIndex, lessThan(addressIndex));
    expect(addressIndex, lessThan(emergencyNameIndex));
    expect(emergencyNameIndex, lessThan(relationIndex));
    expect(relationIndex, lessThan(emergencyPhoneIndex));
    expect(emergencyPhoneIndex, lessThan(emergencyAddressIndex));

    expect(page, source_match.literal('Googleマップを開けませんでした'));
    expect(page, source_match.code("scheme: 'tel'"));
    expect(page, source_match.literal('www.google.com'));
    expect(page, source_match.literal('/maps/search/'));
  });

  test(
    'personnel list and individual data use A4 landscape preview before output',
    () {
      final preview = File(
        'lib/features/people/employee_personnel_print_page.dart',
      ).readAsStringSync();
      final detail = File(
        'lib/features/people/employee_personnel_detail_page.dart',
      ).readAsStringSync();
      final list = File(
        'lib/features/people/people_cloud_page.dart',
      ).readAsStringSync();

      expect(preview, source_match.code('PdfPageFormat.a4.landscape'));
      expect(preview, source_match.code('companyName'));
      expect(preview, source_match.code('Alignment.centerRight'));
      expect(preview, source_match.literal('社員一覧 A4横プレビュー'));
      expect(preview, source_match.literal('社員データ A4横プレビュー'));
      expect(preview, source_match.code('EmployeePersonnelPreviewAction.send'));
      expect(preview, source_match.code('このA4プレビュー内容で送信へ進む'));
      expect(preview, source_match.code('このA4プレビュー内容を印刷'));
      expect(preview, source_match.code('InteractiveViewer('));
      expect(preview, source_match.code('maxScale: 5'));
      expect(preview, source_match.code('constrained: false'));
      expect(preview, source_match.code('Printing.layoutPdf'));

      expect(detail, source_match.code('EmployeePersonnelPreviewAction.send'));
      expect(detail, source_match.code('EmployeePersonnelPrintPage('));
      expect(detail, source_match.code('PersonnelBundleSendPage('));

      expect(list, source_match.literal('A4横プレビュー確認後に送信'));
      expect(list, source_match.literal('A4横プレビュー・印刷'));
      expect(list, source_match.code('EmployeePersonnelPreviewAction.send'));
      expect(list, source_match.code('EmployeePersonnelPreviewAction.print'));
      expect(list, source_match.code("SkoLanguageController.tr('社員一覧')"));
      expect(list, source_match.code("SkoLanguageController.tr('個別')"));
      expect(list, source_match.code('社員を1名選んでA4横向きでプレビュー'));
    },
  );

  test('employee list renders domestic phone and exposes call action', () {
    final list = File(
      'lib/features/people/people_cloud_page.dart',
    ).readAsStringSync();
    expect(list, source_match.code('domesticPhoneDisplay(record.phone)'));
    expect(
      list,
      source_match.code("SkoLanguageController.isEnglish ? 'Call' : '電話する'"),
    );
    expect(list, source_match.code("scheme: 'tel'"));
  });

  test('phone display converts +81 to domestic leading zero', () {
    expect(domesticPhoneDisplay('+819012345678'), '09012345678');
    expect(domesticPhoneDisplay('+81-90-1234-5678'), '090-1234-5678');
    expect(domesticPhoneDisplay('090-1234-5678'), '090-1234-5678');
  });

  test(
    'profile and employee registration share configurable one-to-three approver personnel workflow',
    () {
      final profile = File(
        'lib/features/profile/profile_page.dart',
      ).readAsStringSync();
      final peopleForm = File(
        'lib/features/people/people_page.dart',
      ).readAsStringSync();
      final edit = File(
        'lib/features/people/employee_personnel_edit_page.dart',
      ).readAsStringSync();
      final approvals = File(
        'lib/features/people/worker_personnel_change_approvals_page.dart',
      ).readAsStringSync();
      final migration = File(
        'supabase/migrations/'
        '20261006192517_worker_personnel_approvers_one_to_three.sql',
      ).readAsStringSync();
      final firstFill = File(
        'supabase/migrations/'
        '20261002013353_allow_unregistered_personnel_fields_without_approval.sql',
      ).readAsStringSync();

      expect(profile, source_match.literal('社員個人情報'));
      expect(profile, source_match.code('savePersonnelProfile'));
      expect(peopleForm, source_match.literal('血液型'));
      expect(peopleForm, source_match.literal('緊急連絡先'));
      expect(edit, source_match.literal('変更申請を送る'));
      expect(approvals, source_match.code("'承認 {value0}/{value1} 名'"));
      expect(
        approvals,
        source_match.code('{"value0": approvalCount, "value1": required}'),
      );
      expect(approvals, source_match.code('required_approvals'));
      expect(migration, source_match.code('worker_personnel_approvers'));
      expect(migration, source_match.code('required_approvals'));
      expect(migration, source_match.code('between 1 and 3'));
      expect(migration, source_match.code('v_count>=v_required'));
      expect(migration, source_match.code('自分の申請は承認できません'));
      expect(firstFill, source_match.code('if not v_requires_approval then'));
    },
  );

  test('employee details reuse approved onboarding data', () {
    final repository = File(
      'lib/features/people/people_cloud_repository.dart',
    ).readAsStringSync();
    final migration = File(
      'supabase/migrations/20261002011817_add_employee_personnel_rows.sql',
    ).readAsStringSync();

    // Legacy role-only PII RPC must never return as a fallback.
    expect(
      repository,
      isNot(source_match.code("rpc('employee_personnel_rows')")),
    );
    expect(
      repository,
      source_match.code(
        "rpc('employee_personnel_view', params: {'p_company': member.companyId})",
      ),
    );
    expect(
      repository,
      source_match.code("raw['company_id'] != member.companyId"),
    );
    expect(
      repository,
      source_match.code("'bloodType': personnel['bloodType']"),
    );
    expect(
      repository,
      source_match.code("'emergencyRelation': personnel['emergencyRelation']"),
    );
    expect(migration, source_match.code('employee_registration_invites'));
    expect(migration, source_match.code("eri.status='approved'"));
    expect(migration, source_match.literal('blood_type'));
    expect(migration, source_match.literal('emergency_relation'));
  });
}

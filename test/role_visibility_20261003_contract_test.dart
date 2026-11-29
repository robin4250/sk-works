import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('attendance cards are visible to viewer and general roles', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final home =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();

    expect(app, source_match.code("label: SkoLanguageController.tr('本日の勤怠報告')"));
    expect(app, source_match.code("label: SkoLanguageController.tr('本日の出勤')"));
    expect(home, source_match.code("SkoLanguageController.tr('本日の勤怠報告')"));
    expect(
      home,
      isNot(
        contains(
          "identity.isManagement &&\n          moduleEnabled('attendance')",
        ),
      ),
    );
    expect(app, isNot(source_match.code("if (!_identity.can('can_manage_attendance'))")));
  });

  test('all roles retain personal attendance and sites footer while module and management guards remain', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final compact = app.replaceAll(RegExp(r'\s+'), '');
    final footerStart = app.indexOf('final pageIndexes = <int>[');
    final footerEnd = app.indexOf('final selectedPosition', footerStart);
    expect(footerStart, greaterThanOrEqualTo(0));
    expect(footerEnd, greaterThan(footerStart));
    final footer = app.substring(footerStart, footerEnd).replaceAll(RegExp(r'\s+'), '').replaceAll(',]', ']');
    expect(footer, source_match.code('finalpageIndexes=<int>[0,1,2,3,4];'));
    expect(footer, isNot(source_match.code('_isViewer')));
    for (final label in ['出勤表', '現場', 'チャット']) {
      expect(footer, source_match.code("label:SkoLanguageController.tr('$label')"));
    }
    expect(compact, source_match.code("_moduleEnabled('attendance')?WorkerAttendanceSheetPage(isActive:_selectedIndex==1):_ModuleDisabledPage(label:SkoLanguageController.tr('出勤表'))"));
    expect(compact, source_match.code("_moduleEnabled('sites')?constSiteCloudPage():_ModuleDisabledPage(label:SkoLanguageController.tr('現場'))"));
    expect(compact, source_match.code("_identity.can('can_manage_attendance')?constAttendanceCloudPage():constWorkerAttendanceSheetPage()"));
    expect(compact, source_match.code("if(_moduleEnabled('sites')&&_identity.can('can_view_card_admin_sites'))"));
    expect(compact, source_match.code('ChatCloudPage(viewerOnlyFriends:_isViewer'));
  });

  test('viewer chat is limited to registered direct friends', () {
    final chat =
        File('lib/features/chat/chat_cloud_page.dart').readAsStringSync();

    expect(chat, source_match.code('this.viewerOnlyFriends = false'));
    expect(chat, source_match.code('if (widget.viewerOnlyFriends)'));
    expect(chat, source_match.code("workspace['friends']"));
    expect(chat, source_match.code("group['group_type']?.toString() != 'direct'"));
    expect(chat, source_match.code("friendIds.contains(otherUserId)"));
  });

  test('sub-admin classified features require administrator checkboxes', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final repo = File(
      'lib/features/settings/company_module_settings_repository.dart',
    ).readAsStringSync();
    final page = File(
      'lib/features/settings/company_module_settings_page.dart',
    ).readAsStringSync();

    expect(repo, source_match.code('subAdminHomeKeys'));
    expect(repo, contains(r"static String _subAdminKey(String key) => 'subadmin_home:$key'"));
    expect(repo, source_match.code('loadSubAdminHomeStates'));
    expect(repo, source_match.code('setSubAdminHomeEnabled'));
    expect(page, source_match.literal('既存のサブ管理者共通表示設定（保管中）'));
    expect(page, source_match.code('CheckboxListTile'));
    expect(page, source_match.code('onChanged: null'));
    expect(page, isNot(source_match.code('repository.setSubAdminHomeEnabled')));
    expect(
      app,
      source_match.code(
        'CompanyModuleSettingsRepository.subAdminHomeKeys.contains(item.key)',
      ),
    );
    expect(app, source_match.code('_subAdminFeatureEnabled(item.key)'));
  });
}

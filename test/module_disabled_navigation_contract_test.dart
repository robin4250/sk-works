import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('disabled company modules are blocked across all primary routes', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final home =
        File('lib/features/home/friendly_home_content.dart').readAsStringSync();

    expect(app, source_match.literal("clock_in' || 'clock_out"));
    expect(app, source_match.code("_ModuleDisabledPage(label: SkoLanguageController.tr('出勤表'))"));
    expect(app, source_match.code("SkoLanguageController.tr('現場')"));
    expect(app, source_match.code("SkoLanguageController.tr('チャット')"));
    expect(app, source_match.code('この機能は会社設定でOFFになっています'));
    expect(app, source_match.code("_moduleEnabled('invoices')"));
    expect(app, source_match.code("_moduleEnabled('vehicle_routes')"));
    expect(home, source_match.code("moduleEnabled('attendance')"));
    expect(home, source_match.code("moduleEnabled('vehicle_routes')"));
  });

  test('company switches cover alternate routes without replacing permissions', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final start = app.indexOf('final requiredModule = switch (key)');
    final end = app.indexOf('if (requiredModule != null', start);
    final routes = app.substring(start, end);
    for (final key in [
      'attendance_today', 'attendance_management',
      'attendance_method_vehicle', 'workplace_select',
      'admin_sites', 'qualification_register',
      'employee_qualifications', 'document_register',
    ]) {
      expect(routes, source_match.literal('$key'), reason: '$key must honor its company switch');
    }
    final normalized = app.replaceAll(RegExp(r'\s+'), ' ');
    expect(normalized, source_match.code("if (_moduleEnabled('sites') && _identity.can('can_view_card_admin_sites'))"));
    expect(normalized, source_match.code("if (key == 'settings' || key == 'company_documents' || key == 'company_modules')"));
    expect(normalized, isNot(source_match.code("key: 'company_modules'")));
    expect(normalized, source_match.code("if (key == 'company_modules')"));
    expect(normalized, isNot(source_match.code('page = const CompanyModuleSettingsPage();')));
    final settings = File('lib/features/settings/settings_page.dart').readAsStringSync();
    final compactSettings = settings.replaceAll(RegExp(r'\s+'), '');
    const ownerGate = 'if(_isMasterAdmin&&MasterOwnerAccess.currentFor(_client))...[';
    final masterStart = compactSettings.indexOf(ownerGate);
    expect(masterStart, greaterThanOrEqualTo(0));
    final masterSection = compactSettings.substring(masterStart);
    expect(masterSection, source_match.code('child:CompanyModuleSettingsPage()'));
    expect(masterSection, source_match.code('MasterProtectedPage('));
    final repository = File('lib/features/settings/company_module_settings_repository.dart').readAsStringSync();
    expect(repository, isNot(source_match.code('.delete(')));
    expect(repository, source_match.code("membership.role != 'owner' && membership.role != 'admin'"));
  });
}

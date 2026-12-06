import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

void main() {
  test('onboarding approval stays inside the single 承認待ち entry', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final hub = File(
      'lib/features/approvals/approvals_hub_page.dart',
    ).readAsStringSync();
    final settings = File(
      'lib/features/settings/company_module_settings_repository.dart',
    ).readAsStringSync();

    expect(app, source_match.code("case 'approvals':"));
    expect(
      app,
      source_match.code("_identity.can('can_approve_daily_report_edits')"),
    );
    expect(app, source_match.code("key: 'approvals'"));
    expect(app, isNot(source_match.code("key: 'onboarding_approvals'")));
    expect(app, source_match.code('ApprovalsHubPage'));
    expect(
      app,
      isNot(source_match.code("label: SkoLanguageController.tr('本登録承認')")),
    );
    expect(hub, source_match.code('日報の承認待ち'));
    expect(hub, source_match.code('従業員の本登録承認'));
    expect(settings, source_match.code("'approvals'"));
    expect(settings, isNot(source_match.code("'onboarding_approvals'")));
  });

  test(
    'secondary password keeps biometric entry unless server requires fresh password',
    () {
      final source = File(
        'lib/features/auth/secondary_protected_page.dart',
      ).readAsStringSync();

      expect(
        source,
        source_match.code(
          'if (_biometricAvailable && _entryAccess?.requiredByServer != true) ...[',
        ),
      );
      expect(
        source,
        isNot(
          source_match.code(
            'if (_biometricEnabled && _biometricAvailable) ...[',
          ),
        ),
      );
      expect(source, source_match.code('Face ID / Touch IDで開く'));
      expect(
        source,
        source_match.code(r"'sko_secondary_biometric_enabled_$userId'"),
      );
    },
  );
}

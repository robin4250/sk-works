import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('home identity preserves membership role when enrichment fails', () {
    final source = File(
      'lib/features/home/home_membership_repository.dart',
    ).readAsStringSync();

    final code = source_match.normalizedCode(source);
    int codeIndex(String fragment) =>
        code.indexOf(source_match.normalizedCode(fragment));
    final roleRead = codeIndex(
      "final rawRole = rows.first['role']?.toString() ?? 'viewer';",
    );
    final featureRpc = codeIndex(
      "await _client.rpc('current_feature_permissions')",
    );
    final payrollRpc = codeIndex(
      "await _client.rpc('current_payroll_adjustment_permissions')",
    );
    final returnIdentity = codeIndex('return HomeIdentity(\n      role: role,');

    expect(roleRead, greaterThanOrEqualTo(0));
    expect(featureRpc, greaterThan(roleRead));
    expect(payrollRpc, greaterThan(roleRead));
    expect(returnIdentity, greaterThan(featureRpc));
    expect(returnIdentity, greaterThan(payrollRpc));

    expect(
      source,
      source_match.code(
        'optional home\n    // enrichment must never downgrade',
      ),
    );
    expect(
      source,
      source_match.code(
        'Feature permission enrichment must not erase the membership role.',
      ),
    );
    expect(
      source,
      source_match.code(
        'Payroll permission enrichment must not erase the membership role.',
      ),
    );
  });
}

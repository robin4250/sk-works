import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('payroll review supports English display without changing review logic', () {
    final source =
        File('lib/features/payroll/payroll_review_page.dart').readAsStringSync();

    expect(source, source_match.code("import '../../international/language_controller.dart';"));
    expect(source, source_match.literal('Payroll Review'));
    expect(source, source_match.literal('Employees hidden from Sub-administrators'));
    expect(source, source_match.literal('Confirmed'));
    expect(source, source_match.literal('Unconfirmed'));
    expect(source, source_match.literal('Confirm after reviewing all'));

    // Keep the existing hide-from-sub-admin semantics.
    expect(source, source_match.code('value: !worker.visibleToManager'));
    expect(source, source_match.code('visible: !hidden'));
  });
}

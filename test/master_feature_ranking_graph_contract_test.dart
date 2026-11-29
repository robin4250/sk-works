import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Master dashboard shows popular and low-usage feature graph', () {
    final page = File(
      'lib/features/settings/master_operations_dashboard_page.dart',
    ).readAsStringSync();

    expect(page, source_match.literal('機能利用グラフ'));
    expect(page, source_match.literal('人気機能'));
    expect(page, source_match.literal('低利用機能（使用あり）'));
    expect(page, source_match.code('LinearProgressIndicator'));
    expect(page, source_match.code('_lowUsageRows'));
    expect(page, source_match.code('left.count.compareTo(right.count)'));
    expect(page, source_match.literal('有効・未使用'));
  });
}

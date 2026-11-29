import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

void main() {
  test('Master dashboard exposes aggregate future plan analysis indicators', () {
    final page = File(
      'lib/features/settings/master_operations_dashboard_page.dart',
    ).readAsStringSync();

    expect(page, source_match.code("'将来プラン分析指標'"));
    expect(page, source_match.code("'30日利用率 %'"));
    expect(page, source_match.code("'30日 1社あたり利用回数'"));
    expect(page, source_match.code("'1社あたり利用者 平均'"));
    expect(page, source_match.code("'1社あたりストレージ 平均MB'"));
    expect(page, source_match.code("'会社間連携率 %'"));
    expect(page, source_match.code("'30日継続率 %'"));
    expect(page, source_match.code('個別会社のプラン判定や会社名・ID表示は行いません'));
  });
}

import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chat appearance defaults match product specification', () {
    final page =
        File('lib/features/chat/chat_appearance_page.dart').readAsStringSync();

    expect(page, source_match.code('this.backgroundOpacity = 100'));
    expect(page, source_match.code("defaults_20261003"));
    expect(page, source_match.code("setInt(_key(groupId, 'background'), 100)"));
    expect(page, source_match.code("setInt(_key(groupId, 'header'), 80)"));
    expect(page, source_match.code("setInt(_key(groupId, 'footer'), 80)"));
    expect(page, source_match.code("setInt(_key(groupId, 'bubble'), 80)"));
    expect(page, source_match.code('this.headerOpacity = 80'));
    expect(page, source_match.code('this.footerOpacity = 80'));
    expect(page, source_match.code('this.bubbleOpacity = 80'));
    expect(page, source_match.code("?? 100).clamp(1, 100)"));
    expect(page, source_match.code("?? 80).clamp(1, 100)"));
  });
}

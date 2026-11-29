import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('chat header member list is ordered by recent chat activity', () {
    final repository = read('lib/features/chat/chat_cloud_repository.dart');
    final page = read('lib/features/chat/chat_cloud_page.dart');

    expect(repository, source_match.code("'last_message_at': lastMessageByUser[userId]"));
    expect(repository, source_match.code('final byRecent = bDate.compareTo(aDate)'));
    expect(repository, source_match.code("'company_name': companyName"));
    expect(page, source_match.code("member['company_name']"));
    expect(page, source_match.code('onTap: _showSelectedGroupMembers'));
  });

  test('chat opens on the all-conversations list without auto-selecting', () {
    final page = read('lib/features/chat/chat_cloud_page.dart');

    expect(
      page,
      source_match.code("final next = groups.any((g) => g['id']?.toString() == previous)"),
    );
    expect(page, source_match.code(': null;'));
    expect(page, source_match.code('List<Map<String, dynamic>> get _allGroups'));
    expect(page, source_match.code("_ChatTab.all => _selectedGroupId == null"));
    expect(page, isNot(source_match.code("groups.first['id']?.toString()")));
  });

  test('message time is outside the bubble like LINE', () {
    final page = read('lib/features/chat/chat_cloud_page.dart');

    expect(page, source_match.code('final timeWidget = Padding('));
    expect(page, source_match.code('children: own'));
    expect(page, source_match.code('timeWidget,'));
    expect(page, source_match.code('bubble,'));
    expect(
      page,
      isNot(source_match.code("alignment: Alignment.bottomRight")),
    );
  });
}

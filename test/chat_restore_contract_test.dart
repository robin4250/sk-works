import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chat restore covers attachments safety friends and unread contracts', () {
    final page =
        File('lib/features/chat/chat_cloud_page.dart').readAsStringSync();
    final repository =
        File('lib/features/chat/chat_cloud_repository.dart').readAsStringSync();
    final friends =
        File('lib/features/chat/chat_friends_page.dart').readAsStringSync();
    final appearance =
        File('lib/features/chat/chat_appearance_page.dart').readAsStringSync();
    final migration = File(
      'supabase/migrations/20261001212639_add_sko_friend_id_foundation.sql',
    ).readAsStringSync();

    expect(page, source_match.literal('カメラ'));
    expect(page, source_match.code('ImageSource.camera'));
    expect(page, source_match.literal('メッセージを削除しますか？'));
    expect(page, source_match.literal('ブロック解除'));
    expect(page, source_match.code('Badge('));
    expect(page, source_match.code("sko_chat_last_read_"));
    expect(page, source_match.literal('友達一覧'));
    expect(page, source_match.code('_positionInitialMessageView'));
    expect(page, source_match.code('_scrollToBottom()'));
    expect(page, source_match.literal('トーク一覧に戻る'));
    expect(page, source_match.code('_chatPointerMove'));
    expect(page, source_match.literal('背景・透明度'));
    expect(repository, source_match.code("rpc('chat_block_list')"));
    expect(repository, source_match.literal('set_chat_block'));
    expect(repository, source_match.code('userIds.add(currentUser.id)'));
    expect(repository, source_match.code("'display_name': currentUser.userMetadata?['display_name']"));
    expect(page, source_match.code("SkoLanguageController.tr('参加メンバー')"));
    expect(repository, source_match.literal('sko_friend_workspace'));
    expect(repository, source_match.literal('search_personal_sko_id'));
    expect(friends, source_match.literal('SKO ID検索'));
    expect(friends, source_match.literal('届いた申請'));
    expect(friends, source_match.literal('友達一覧'));
    expect(appearance, source_match.literal('チャット背景・透明度'));
    expect(appearance, source_match.literal('ヘッダー・タブの透明度'));
    expect(appearance, source_match.code('min: 1'));
    expect(appearance, source_match.code('max: 100'));
    expect(appearance, source_match.code('this.headerOpacity = 80'));
    expect(appearance, source_match.code('this.footerOpacity = 80'));
    expect(appearance, source_match.code('this.bubbleOpacity = 80'));
    expect(page, source_match.code('alpha: _appearance.headerAlpha'));
    expect(page, source_match.code('selected == null || _chatChromeVisible'));
    expect(page, source_match.code('alpha: _appearance.footerAlpha'));
    expect(page, source_match.code('_chatTabButton'));
    expect(page, source_match.code('_tab == tab'));
    expect(page, source_match.code('delta > 4 && _chatChromeVisible'));
    expect(page, source_match.code('delta < -4 && !_chatChromeVisible'));
    expect(appearance, source_match.literal('このチャットだけの個人設定です。他のユーザーには反映されません。'));
    expect(migration, source_match.code('private.personal_sko_ids'));
    expect(migration, source_match.code('private.sko_friend_requests'));
    expect(migration, source_match.code('private.sko_friends'));
    expect(migration, source_match.code('grant execute'));
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

void main() {
  test('chat exposes all friends site groups partner tabs', () {
    final page = File(
      'lib/features/chat/chat_cloud_page.dart',
    ).readAsStringSync();

    for (final key in [
      '_ChatTab.all',
      '_ChatTab.friends',
      '_ChatTab.site',
      '_ChatTab.groups',
      '_ChatTab.partner',
    ]) {
      expect(page, source_match.code(key));
    }
    expect(page, isNot(source_match.code('_ChatTab.direct')));
    expect(page, source_match.code("'友達一覧'"));
  });

  test('friend picker starts direct chat from a vertical friend list', () {
    final page = File(
      'lib/features/chat/chat_friends_page.dart',
    ).readAsStringSync();
    final chat = File(
      'lib/features/chat/chat_cloud_page.dart',
    ).readAsStringSync();

    expect(page, source_match.code('selectForChat'));
    expect(page, source_match.code('ListView.separated'));
    expect(chat, source_match.code('_openFriendsForChat'));
    expect(chat, source_match.code('_startDirect(friend)'));
  });

  test(
    'custom group workspace supports create invite accept leave and removal',
    () {
      final page = File(
        'lib/features/chat/chat_cloud_page.dart',
      ).readAsStringSync();
      final repo = File(
        'lib/features/chat/chat_cloud_repository.dart',
      ).readAsStringSync();

      expect(page, source_match.code("'グループチャット作成'"));
      expect(page, source_match.code('_inviteFriendToSelectedGroup'));
      expect(page, source_match.code("'友達招待'"));
      expect(page, source_match.code("'脱退'"));
      expect(page, source_match.code("'長押しで追放'"));
      expect(repo, source_match.code("'create_custom_chat_group'"));
      expect(repo, source_match.code("'invite_friend_to_chat_group'"));
      expect(repo, source_match.code("'respond_chat_group_invite'"));
      expect(repo, source_match.code("'leave_custom_chat_group'"));
      expect(repo, source_match.code("'remove_custom_chat_group_member'"));
    },
  );

  test(
    'custom group list exposes swipe pin hide delete and sound controls',
    () {
      final page = File(
        'lib/features/chat/chat_cloud_page.dart',
      ).readAsStringSync();

      expect(page, source_match.code('Dismissible('));
      expect(page, source_match.code("'上位にピン留め'"));
      expect(page, source_match.code("'非表示'"));
      expect(page, source_match.code("'削除'"));
      expect(page, source_match.code("'通知音をOFF'"));
      expect(page, source_match.code('Icons.notifications_active_outlined'));
    },
  );

  test('settings exposes app notification sound switch', () {
    final settings = File(
      'lib/features/settings/settings_page.dart',
    ).readAsStringSync();

    expect(settings, source_match.code("'アプリの通知音設定'"));
    expect(settings, source_match.code("'sko_app_notification_sound_enabled'"));
    expect(settings, source_match.code('_appNotificationSoundEnabled'));
  });

  test(
    'production migration mirror protects participant-only group workflow',
    () {
      final migration = File(
        'supabase/migrations/20261004155625_add_custom_chat_group_membership_workflow.sql',
      ).readAsStringSync();

      expect(migration, source_match.code('participants_only'));
      expect(migration, source_match.code('private.chat_group_invites'));
      expect(migration, source_match.code('private.sko_friends'));
      expect(migration, source_match.code("'chat_group_invite'"));
      expect(migration, source_match.code('if v_remaining=0 then'));
      expect(
        migration,
        source_match.code('revoke execute on function public.'),
      );
      expect(migration, source_match.code('grant execute on function public.'));
    },
  );

  test('site chats keep site-role visibility after custom group rollout', () {
    final migration = File(
      'supabase/migrations/20261004190939_restore_site_chat_visibility_after_custom_groups.sql',
    ).readAsStringSync();

    expect(
      migration,
      source_match.code("v_group_type='company' and v_participants_only"),
    );
    expect(migration, source_match.code("v_group_type='site'"));
    expect(migration, source_match.code("'owner','admin','manager'"));
  });

  test('cross-company friends use explicit participant access', () {
    final repository = File(
      'lib/features/chat/chat_cloud_repository.dart',
    ).readAsStringSync();
    final migration = File(
      'supabase/migrations/20261004161045_allow_cross_company_custom_chat_members.sql',
    ).readAsStringSync();

    expect(repository, source_match.code('participants_only, created_by'));
    expect(repository, source_match.code("'custom_chat_group_members'"));
    expect(migration, source_match.code('if v_participants_only then'));
    expect(migration, source_match.code('where cgm.group_id=p_group_id'));
    expect(migration, source_match.code('custom_chat_group_members'));
    expect(
      migration,
      source_match.code(
        'revoke execute on function public.custom_chat_group_members(uuid) from public, anon',
      ),
    );
  });

  test('conversations stay inside friends and groups tabs', () {
    final page = File(
      'lib/features/chat/chat_cloud_page.dart',
    ).readAsStringSync();

    expect(page, source_match.code("'direct' => _ChatTab.friends"));
    expect(
      page,
      source_match.code('if (_isCustomGroup(group)) return _ChatTab.groups'),
    );
    expect(
      page,
      source_match.code('_ChatTab.groups => _selectedGroupId != null'),
    );
    expect(page, source_match.code('_inviteFriendToSelectedGroup'));
    expect(page, source_match.code('await _closeConversation()'));
    expect(page, source_match.code('setState(() => _tab = tab)'));
  });

  test('cross-company direct chats use friend display names', () {
    final page = File(
      'lib/features/chat/chat_cloud_page.dart',
    ).readAsStringSync();
    final repository = File(
      'lib/features/chat/chat_cloud_repository.dart',
    ).readAsStringSync();

    expect(repository, source_match.code('friendByUser'));
    expect(page, source_match.code("'direct_other_user_id'"));
    expect(
      repository,
      source_match.code(".from('communication_group_members')"),
    );
    expect(
      repository,
      source_match.code(
        "final directMembershipRows = await _client\n"
        "        .from('communication_group_members')\n"
        "        .select('group_id, user_id');",
      ),
    );
  });

  test('custom group members can remove another member but not self', () {
    final migration = File(
      'supabase/migrations/20261004162159_allow_custom_chat_members_to_remove_members.sql',
    ).readAsStringSync();

    expect(migration, source_match.code('and me.user_id=v_user'));
    expect(migration, source_match.code('自分の脱退は脱退ボタンを使用してください'));
    expect(
      migration,
      source_match.code('delete from public.communication_group_members'),
    );
  });
}

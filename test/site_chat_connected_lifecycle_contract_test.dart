import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('site lifecycle creates one site chat and joins attendance users', () {
    final sql = File(
      'supabase/migrations/20260930060000_connect_site_chat_lifecycle.sql',
    ).readAsStringSync();

    expect(sql, source_match.code('one_site_chat_per_site'));
    expect(sql, source_match.code('sync_site_chat_lifecycle'));
    expect(sql, source_match.code('attendance_join_site_chat'));
    expect(sql, source_match.code('verification_join_site_chat'));
    expect(sql, source_match.code("new.event_type='clock_in'"));
    expect(sql, source_match.code('on conflict (group_id,user_id) do nothing'));
    expect(sql, source_match.code('participants_only=true'));
  });

  test('site chat managers can enter without attendance and archived chats cannot send', () {
    final sql = File(
      'supabase/migrations/20260930060000_connect_site_chat_lifecycle.sql',
    ).readAsStringSync();

    expect(
      sql,
      source_match.code("v_group_type='site'\n     and v_role in ('owner','admin','manager')"),
    );
    expect(sql, source_match.code('g.archived_at is null'));
    expect(sql, source_match.code("when s.status='completed'"));
  });

  test('site completion UI confirms and soft-completes instead of deleting', () {
    final page = File('lib/features/sites/site_cloud_page.dart').readAsStringSync();
    final repository =
        File('lib/features/sites/site_cloud_repository.dart').readAsStringSync();

    expect(page, source_match.code('現場終了の確認'));
    expect(page, source_match.code('「{value0}」を終了します'));
    expect(page, source_match.code('SkoLanguageController.trParams('));
    expect(page, source_match.code('{"value0": site.name}'));
    expect(page, isNot(source_match.code('「undefined」を終了します')));
    expect(page, source_match.code('チャットは削除せず、履歴を残したままアーカイブします'));
    expect(page, isNot(source_match.code('await repository.delete(site.id)')));
    expect(repository, source_match.code("update({\n      'status': 'completed'"));
    expect(repository, isNot(source_match.code(".from('sites').delete()")));
  });

  test('archived site chat is read-only in chat UI', () {
    final repository =
        File('lib/features/chat/chat_cloud_repository.dart').readAsStringSync();
    final page = File('lib/features/chat/chat_cloud_page.dart').readAsStringSync();

    expect(repository, source_match.code('archived_at'));
    expect(page, source_match.code('アーカイブ済み'));
    expect(page, source_match.code('_sending || archived ? null : _send'));
    expect(page, source_match.code('_sending || archived ? null : _showAttachMenu'));
  });
}

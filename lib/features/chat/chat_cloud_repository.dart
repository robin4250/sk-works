import 'line_release_access.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/authenticated_storage_download.dart';
import '../../data/supabase_backend.dart';

class ChatCloudRepository {
  ChatCloudRepository._(this._client);

  final SupabaseClient _client;
  static const _attachmentBucket = 'chat-attachments';

  Future<Uint8List> downloadAttachment(
    String path, {
    required bool fromLine,
  }) async {
    final actor = currentUserId;
    if (fromLine) await _requireLineRelease();
    if (actor == null || actor != currentUserId) {
      throw StateError('Session changed');
    }
    final bytes = await downloadAuthenticatedStorageObject(
      _client,
      bucket: _attachmentBucket,
      path: path,
    );
    if (fromLine) await _requireLineRelease();
    if (actor != currentUserId) throw StateError('Session changed');
    return bytes;
  }

  static ChatCloudRepository? maybeCreate() {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return ChatCloudRepository._(client);
  }

  factory ChatCloudRepository.forClient(SupabaseClient client) =>
      ChatCloudRepository._(client);

  @visibleForTesting
  factory ChatCloudRepository.forTesting(SupabaseClient client) =>
      ChatCloudRepository._(client);

  String? get currentUserId => _client.auth.currentUser?.id;
  Stream<String?> watchActorChanges() => _client.auth.onAuthStateChange
      .map((state) => state.session?.user.id)
      .distinct();

  Future<bool> lineReleaseAvailable() =>
      LineReleaseRepository(_client).available();

  Future<void> _requireLineRelease() async {
    if (!await lineReleaseAvailable()) throw StateError('LINEトークは現在利用できません。');
  }

  Future<({String companyId, String role})> membership() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('SKOへのログインが必要です。');

    final rows = await _client
        .from('company_members')
        .select('company_id, role')
        .eq('user_id', user.id)
        .limit(1);
    if (rows.isEmpty) throw StateError('会社情報が見つかりません。');

    return (
      companyId: rows.first['company_id'] as String,
      role: rows.first['role']?.toString() ?? 'viewer',
    );
  }

  Future<String> _companyId() async => (await membership()).companyId;

  Future<String> _groupCompanyId(String groupId) async {
    final rows = await _client
        .from('communication_groups')
        .select('company_id')
        .eq('id', groupId)
        .limit(1);
    if (rows.isEmpty) {
      throw StateError('グループ情報が見つかりません。');
    }
    return rows.first['company_id'].toString();
  }

  Future<bool> canManagePartnerChat() async {
    await membership();
    final value = await _client.rpc('current_feature_permissions');
    if (value is! Map) return false;
    final permissions = Map<String, dynamic>.from(value);
    return permissions['can_manage_partner_chat'] == true;
  }

  Future<List<Map<String, dynamic>>> loadGroups() async {
    final actor = currentUserId;
    final value = await membership();
    final lineAvailable = await lineReleaseAvailable();
    final rawOrigins = lineAvailable
        ? await _client.rpc('line_shared_chat_groups')
        : <dynamic>[];
    if (rawOrigins is! List || currentUserId != actor) {
      throw StateError('LINEグループを読み込めませんでした。');
    }
    final origins = <String, String>{
      for (final row in rawOrigins.whereType<Map>())
        row['group_id'].toString(): row['origin'].toString(),
    };
    final analysisIds = <String>{};
    try {
      final raw = await _client.rpc('line_history_analysis_ids');
      if (raw is! List) throw StateError('分析先の区分を取得できませんでした。');
      analysisIds.addAll(raw.map((id) => id.toString()));
    } on PostgrestException catch (error) {
      // Before the additive migration, no analysis destinations can exist.
      if (error.code != 'PGRST202' && error.code != '42883') rethrow;
    }
    if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
    final canManageLineBinding = value.role == 'owner' || value.role == 'admin';

    final groupRows = await _client
        .from('communication_groups')
        .select(
          'id, name, site_id, group_type, last_activity_at, archived_at, participants_only, created_by, sites(name)',
        )
        .order('last_activity_at', ascending: false);

    final bindingRows = await _client
        .from('line_group_bindings')
        .select('id, communication_group_id, display_name, status')
        .eq('company_id', value.companyId);

    final directMembershipRows = await _client
        .from('communication_group_members')
        .select('group_id, user_id');

    final memberProfileRows = await _client.rpc('company_member_profiles');
    final friendWorkspace = await loadFriendWorkspace();
    final rawFriends = friendWorkspace['friends'];
    final friendByUser = <String, Map<String, dynamic>>{
      if (rawFriends is List)
        for (final raw in rawFriends)
          if (raw is Map && raw['user_id'] != null)
            raw['user_id'].toString(): Map<String, dynamic>.from(raw),
    };

    final profileByUser = <String, Map<String, dynamic>>{};
    for (final raw in (memberProfileRows as List<dynamic>)) {
      final row = Map<String, dynamic>.from(raw as Map);
      final userId = row['user_id']?.toString();
      if (userId != null) profileByUser[userId] = row;
    }

    final directUsersByGroup = <String, List<String>>{};
    for (final raw in directMembershipRows) {
      final groupId = raw['group_id']?.toString();
      final userId = raw['user_id']?.toString();
      if (groupId == null || userId == null) continue;
      directUsersByGroup.putIfAbsent(groupId, () => []).add(userId);
    }

    final bindingsByGroup = <String, Map<String, dynamic>>{};
    for (final binding in List<Map<String, dynamic>>.from(bindingRows)) {
      final groupId = binding['communication_group_id']?.toString();
      if (groupId != null) bindingsByGroup[groupId] = binding;
    }

    final photoByGroup = <String, Map<String, dynamic>>{};
    try {
      final rawPhotos = await _client.rpc('custom_chat_group_photo_workspace');
      if (rawPhotos is List) {
        for (final row in rawPhotos.whereType<Map>()) {
          photoByGroup[row['group_id'].toString()] = Map<String, dynamic>.from(
            row,
          );
        }
      }
    } on PostgrestException catch (error) {
      // Older servers remain usable until this additive migration is deployed.
      if (error.code != 'PGRST202' && error.code != '42883') rethrow;
    }

    final myId = currentUserId;
    final groups = <Map<String, dynamic>>[];

    for (final raw in groupRows) {
      final group = Map<String, dynamic>.from(raw);
      final groupId = group['id']?.toString() ?? '';
      if (analysisIds.contains(groupId)) continue;
      final binding = bindingsByGroup[groupId];
      final site = group['sites'];

      String displayName = group['name']?.toString() ?? '';
      String? avatarPath;
      String? directOtherUserId;

      if (group['group_type'] == 'direct') {
        final members = directUsersByGroup[groupId] ?? const [];
        final otherId = members.firstWhere(
          (id) => id != myId,
          orElse: () => '',
        );
        directOtherUserId = otherId.isEmpty ? null : otherId;
        final profile = profileByUser[otherId];
        final friend = friendByUser[otherId];
        displayName =
            profile?['display_name']?.toString() ??
            friend?['display_name']?.toString() ??
            '個別トーク';
        avatarPath = profile?['avatar_storage_path']?.toString();
      } else if (group['group_type'] == 'site' && site is Map) {
        displayName = site['name']?.toString() ?? displayName;
      }

      String? avatarUrl;
      if (avatarPath != null && avatarPath.isNotEmpty) {
        try {
          avatarUrl = await _client.storage
              .from('profile-photos')
              .createSignedUrl(avatarPath, 3600);
        } catch (_) {
          avatarUrl = null;
        }
      }

      final photo = photoByGroup[groupId];
      final customPath = photo?['storage_path']?.toString();
      if (customPath != null && customPath.isNotEmpty) {
        try {
          avatarUrl = await _client.storage
              .from('custom-chat-photos')
              .createSignedUrl(customPath, 3600);
        } catch (_) {
          avatarUrl = null;
        }
      }
      groups.add({
        ...group,
        'line_origin': origins[groupId],
        'display_name': displayName,
        'avatar_url': avatarUrl,
        'can_edit_group_photo': photo?['can_edit'] == true,
        'can_delete_group':
            group['created_by'] != null && photo?['can_edit'] == true,
        'direct_other_user_id': directOtherUserId,
        'line_binding_present': lineAvailable && binding != null,
        'line_binding_enabled': lineAvailable && binding?['status'] == 'active',
        'line_binding_id': lineAvailable ? (binding?['id']) : null,
        'line_binding_name': lineAvailable ? (binding?['display_name']) : null,
        'line_binding_can_manage': lineAvailable && canManageLineBinding,
      });
    }

    if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
    return groups;
  }

  Future<
    ({
      List<Map<String, dynamic>> groups,
      List<Map<String, dynamic>> linkable,
      bool canManage,
    })
  >
  loadLineTalkGroups() async {
    await _requireLineRelease();
    final member = await membership();
    final canManage = member.role == 'owner' || member.role == 'admin';
    final groups = await loadGroups();
    // Query through existing chat RLS: workers need no new binding permissions.
    final receivedIds = <String>{};
    for (var offset = 0; ; offset += 1000) {
      final received = await _client
          .from('chat_messages')
          .select('id, communication_group_id')
          .eq('origin', 'line')
          .order('id')
          .range(offset, offset + 999);
      receivedIds.addAll(
        received.map((row) => row['communication_group_id'].toString()),
      );
      if (received.length < 1000) break;
    }
    return (
      groups: groups
          .where(
            (group) =>
                receivedIds.contains(group['id']?.toString()) ||
                group['line_binding_enabled'] == true,
          )
          .toList(growable: false),
      linkable: canManage
          ? groups
                .where(
                  (group) =>
                      group['group_type'] != 'direct' &&
                      group['line_binding_enabled'] != true,
                )
                .toList(growable: false)
          : const <Map<String, dynamic>>[],
      canManage: canManage,
    );
  }

  Stream<List<Map<String, dynamic>>> watchLineTalkMessages(String groupId) {
    return _client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('communication_group_id', groupId)
        .asyncMap((_) async {
          await _requireLineRelease();
          final messages = <String, Map<String, dynamic>>{};
          // Stream notifications trigger a paged read so the REST default row cap
          // cannot silently truncate a long saved LINE conversation.
          for (var offset = 0; ; offset += 1000) {
            final rows = await _client
                .from('chat_messages')
                .select('id, body, sender_display_name, sent_at, origin')
                .eq('communication_group_id', groupId)
                .eq('origin', 'line')
                .order('sent_at')
                .order('id')
                .range(offset, offset + 999);
            for (final row in rows) {
              messages[row['id'].toString()] = Map<String, dynamic>.from(row);
            }
            if (rows.length < 1000) break;
          }
          await _requireLineRelease();
          return messages.values.toList(growable: false);
        });
  }

  Future<List<Map<String, dynamic>>> loadSites() async {
    final companyId = await _companyId();
    final rows = await _client
        .from('sites')
        .select('id, name, status')
        .eq('company_id', companyId)
        .order('name');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> loadMembers() async {
    final rows = await _client.rpc('company_member_profiles');
    final list = <Map<String, dynamic>>[];

    for (final raw in (rows as List<dynamic>)) {
      final row = Map<String, dynamic>.from(raw as Map);
      if (row['user_id']?.toString() == currentUserId) continue;

      String? avatarUrl;
      final path = row['avatar_storage_path']?.toString();
      if (path != null && path.isNotEmpty) {
        try {
          avatarUrl = await _client.storage
              .from('profile-photos')
              .createSignedUrl(path, 3600);
        } catch (_) {
          avatarUrl = null;
        }
      }

      list.add({...row, 'avatar_url': avatarUrl});
    }
    return list;
  }

  Future<List<Map<String, dynamic>>> loadCustomGroupMembers(
    String groupId,
  ) async {
    final session = _client.auth.currentSession;
    if (session == null) throw StateError('ログインが必要です。');
    final raw = await _client.rpc(
      'custom_chat_group_members',
      params: {'p_group_id': groupId},
    );
    if (!identical(session, _client.auth.currentSession)) throw StateError('ログイン状態が変わりました。');
    if (raw is! List) throw StateError('参加者を確認できません。');
    final members = raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
    final ids = members.map((m) => m['user_id']).whereType<String>().toList();
    final paths = <String, String>{};
    if (ids.isNotEmpty) {
      try {
        // Existing profile and Storage RLS still decide which photos are visible.
        final profiles = await _client.from('user_profiles')
          .select('user_id, avatar_storage_path').inFilter('user_id', ids);
        for (final profile in profiles) {
          final path = profile['avatar_storage_path']?.toString();
          if (path != null && path.isNotEmpty) paths[profile['user_id'].toString()] = path;
        }
      } catch (_) { /* A restricted/missing photo never hides an authorized member. */ }
    }
    if (!identical(session, _client.auth.currentSession)) throw StateError('ログイン状態が変わりました。');
    for (final member in members) {
      final path = paths[member['user_id']];
      if (path == null) continue;
      try {
        member['avatar_url'] = await _client.storage.from('profile-photos').createSignedUrl(path,3600);
      } catch (_) { /* Use the standard person icon. */ }
      if (!identical(session, _client.auth.currentSession)) throw StateError('ログイン状態が変わりました。');
    }
    return members;
  }

  Future<List<Map<String, dynamic>>> loadGroupMembers(String groupId) async {
    final value = await membership();
    final membershipRows = await _client
        .from('communication_group_members')
        .select('user_id')
        .eq('company_id', value.companyId)
        .eq('group_id', groupId);

    final userIds = membershipRows
        .map((row) => row['user_id']?.toString())
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
    final currentUser = _client.auth.currentUser;
    if (currentUser != null) {
      userIds.add(currentUser.id);
    }

    final profileRows =
        await _client.rpc('company_member_profiles') as List<dynamic>;
    final companyRows = await _client
        .from('companies')
        .select('name')
        .eq('id', value.companyId)
        .limit(1);
    final messageRows = await _client
        .from('chat_messages')
        .select('sender_user_id, sent_at')
        .eq('communication_group_id', groupId)
        .order('sent_at', ascending: false)
        .limit(500);
    final companyName = companyRows.isEmpty
        ? ''
        : companyRows.first['name']?.toString() ?? '';

    final lastMessageByUser = <String, String>{};
    for (final raw in messageRows) {
      final row = Map<String, dynamic>.from(raw as Map);
      final userId = row['sender_user_id']?.toString();
      final sentAt = row['sent_at']?.toString();
      if (userId == null ||
          userId.isEmpty ||
          sentAt == null ||
          sentAt.isEmpty ||
          lastMessageByUser.containsKey(userId)) {
        continue;
      }
      lastMessageByUser[userId] = sentAt;
    }

    final result = <Map<String, dynamic>>[];
    for (final raw in profileRows) {
      final row = Map<String, dynamic>.from(raw as Map);
      final userId = row['user_id']?.toString();
      if (userId == null || !userIds.contains(userId)) continue;

      String? avatarUrl;
      final path = row['avatar_storage_path']?.toString();
      if (path != null && path.isNotEmpty) {
        try {
          avatarUrl = await _client.storage
              .from('profile-photos')
              .createSignedUrl(path, 3600);
        } catch (_) {
          avatarUrl = null;
        }
      }

      result.add({
        ...row,
        'avatar_url': avatarUrl,
        'company_name': companyName,
        'last_message_at': lastMessageByUser[userId],
      });
    }

    if (currentUser != null &&
        !result.any((row) => row['user_id']?.toString() == currentUser.id)) {
      result.add({
        'user_id': currentUser.id,
        'display_name':
            currentUser.userMetadata?['display_name']?.toString() ??
            currentUser.phone ??
            currentUser.email ??
            '自分',
        'avatar_url': null,
        'company_name': companyName,
        'last_message_at': lastMessageByUser[currentUser.id],
      });
    }

    result.sort((a, b) {
      final aDate = DateTime.tryParse(a['last_message_at']?.toString() ?? '');
      final bDate = DateTime.tryParse(b['last_message_at']?.toString() ?? '');
      if (aDate != null || bDate != null) {
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        final byRecent = bDate.compareTo(aDate);
        if (byRecent != 0) return byRecent;
      }
      return (a['display_name'] ?? '').toString().compareTo(
        (b['display_name'] ?? '').toString(),
      );
    });
    return result;
  }

  Future<List<String>> prioritizedSiteGroupIds() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    final groups = await loadGroups();
    final siteGroups = groups
        .where((group) => group['group_type'] == 'site')
        .toList();

    final messageRows = await _client
        .from('chat_messages')
        .select('communication_group_id, sent_at')
        .eq('sender_user_id', user.id)
        .order('sent_at', ascending: false)
        .limit(200);

    final spoken = <String>[];
    for (final raw in messageRows) {
      final id = raw['communication_group_id']?.toString();
      if (id != null && !spoken.contains(id)) spoken.add(id);
    }

    String? workerId;
    try {
      final value = await _client.rpc('ensure_current_user_worker');
      workerId = value?.toString();
    } catch (_) {
      workerId = null;
    }

    final attended = <String>[];
    if (workerId != null && workerId.isNotEmpty) {
      final attendanceRows = await _client
          .from('attendance_verifications')
          .select('site_id, confirmed_at')
          .eq('worker_id', workerId)
          .eq('event_type', 'clock_in')
          .order('confirmed_at', ascending: false)
          .limit(100);

      final groupBySite = <String, String>{
        for (final group in siteGroups)
          if (group['site_id'] != null)
            group['site_id'].toString(): group['id'].toString(),
      };

      for (final raw in attendanceRows) {
        final siteId = raw['site_id']?.toString();
        final groupId = siteId == null ? null : groupBySite[siteId];
        if (groupId != null && !attended.contains(groupId)) {
          attended.add(groupId);
        }
      }
    }

    return [
      ...spoken.where(
        (id) => siteGroups.any((group) => group['id']?.toString() == id),
      ),
      ...attended.where((id) => !spoken.contains(id)),
      ...siteGroups
          .map((group) => group['id'].toString())
          .where((id) => !spoken.contains(id) && !attended.contains(id)),
    ];
  }

  Future<String> startDirectChat(String otherUserId) async {
    final value = await _client.rpc(
      'start_direct_chat',
      params: {'p_other_user_id': otherUserId},
    );
    final id = value?.toString();
    if (id == null || id.isEmpty) {
      throw StateError('個別トークを開始できませんでした。');
    }
    return id;
  }

  Future<Map<String, dynamic>> createGroup({
    required String name,
    String? siteId,
    String groupType = 'company',
  }) async {
    final companyId = await _companyId();
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw StateError('グループ名を入力してください。');
    }

    final row = await _client
        .from('communication_groups')
        .insert({
          'company_id': companyId,
          'site_id': siteId,
          'name': trimmedName,
          'group_type': siteId != null ? 'site' : groupType,
          'last_activity_at': DateTime.now().toUtc().toIso8601String(),
        })
        .select('id, name, site_id, group_type, last_activity_at')
        .single();

    return Map<String, dynamic>.from(row);
  }

  Future<String?> lineLinkCompanyName({
    String? groupId,
    String? creationCompanyId,
  }) async {
    final actor = currentUserId;
    if (actor == null || (groupId == null && creationCompanyId == null)) {
      throw StateError('会社を確認できませんでした。');
    }
    final companyId = groupId == null
        ? creationCompanyId!
        : await _groupCompanyId(groupId);
    if (groupId == null && (await membership()).companyId != companyId) {
      throw StateError('会社を確認できませんでした。');
    }
    final rows = await _client
        .from('companies')
        .select('name')
        .eq('id', companyId)
        .limit(1);
    if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
    final currentCompany = groupId == null
        ? (await membership()).companyId
        : await _groupCompanyId(groupId);
    if (currentUserId != actor || currentCompany != companyId) {
      throw StateError('会社を確認できませんでした。');
    }
    final name = rows.length == 1
        ? rows.single['name']?.toString().trim()
        : null;
    if (groupId == null && (name == null || name.isEmpty)) {
      throw StateError('会社を確認できませんでした。');
    }
    return name == null || name.isEmpty ? null : name;
  }

  Future<bool> canRefreshLineDirectory() async {
    final actor = currentUserId;
    final result = await _client.rpc('is_current_user_master_admin');
    if (actor == null || currentUserId != actor) {
      throw StateError('ログイン状態が変わりました。');
    }
    return result == true;
  }

  Future<void> refreshLineDirectory() async {
    final actor = currentUserId;
    String? cursor;
    var unavailable = 0;
    do {
      if (actor == null || currentUserId != actor) {
        throw StateError('ログイン状態が変わりました。');
      }
      final response = await _client.functions.invoke(
        'line-group-directory-refresh',
        body: {'after': cursor},
      );
      if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
      final data = response.data;
      if (data is! Map) throw StateError('参加状況を更新できませんでした。');
      unavailable += (data['unavailable'] as num?)?.toInt() ?? 0;
      cursor = data['next_cursor']?.toString();
    } while (cursor != null);
    if (unavailable > 0) throw StateError('一部の参加状況を確認できませんでした。');
  }

  Future<List<Map<String, dynamic>>> loadJoinedLineGroups({
    String? targetGroupId,
    String? newGroupCompanyId,
  }) async {
    await _requireLineRelease();
    final actor = currentUserId;
    final raw = await _client.rpc(
      'line_joined_group_workspace',
      params: {
        'p_target_group_id': targetGroupId,
        'p_new_company_id': newGroupCompanyId,
      },
    );
    if (actor == null || currentUserId != actor) {
      throw StateError('ログイン状態が変わりました。');
    }
    return raw is List
        ? raw
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList(growable: false)
        : const [];
  }

  Future<List<Map<String, dynamic>>> loadLinkedLineMessages(
    String groupId,
    String directoryId,
  ) async {
    await _requireLineRelease();
    final actor = currentUserId;
    final rows = <Map<String, dynamic>>[];
    String? afterAt, afterId;
    while (true) {
      if (actor == null || currentUserId != actor) {
        throw StateError('ログイン状態が変わりました。');
      }
      final raw = await _client.rpc(
        'line_linked_talk',
        params: {
          'p_target_group_id': groupId,
          'p_directory_id': directoryId,
          'p_after_at': afterAt,
          'p_after_id': afterId,
        },
      );
      if (currentUserId != actor || raw is! List) {
        throw StateError('受信トークを読み込めませんでした。');
      }
      final page = raw
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList(growable: false);
      rows.addAll(page);
      if (page.length < 200) break;
      final last = page.last;
      final nextAt = last['sent_at']?.toString(),
          nextId = last['id']?.toString();
      if (nextAt == null ||
          nextId == null ||
          (nextAt == afterAt && nextId == afterId)) {
        throw StateError('受信トークを読み込めませんでした。');
      }
      afterAt = nextAt;
      afterId = nextId;
    }
    return rows;
  }

  Future<void> linkLineSource(String groupId, String directoryId) async {
    final actor = currentUserId;
    if (actor == null) throw StateError('ログインが必要です。');
    await _client.rpc(
      'link_line_source_to_chat',
      params: {'p_group_id': groupId, 'p_directory_id': directoryId},
    );
    if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
  }

  Future<Map<String, dynamic>> beginLineBindingClaim(String groupId) async {
    final response = await _client.rpc(
      'begin_line_group_claim',
      params: {'p_communication_group_id': groupId},
    );

    if (response is List && response.isNotEmpty) {
      return Map<String, dynamic>.from(response.first as Map);
    }
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }
    throw StateError('LINE連携コードを発行できませんでした。');
  }

  Future<void> disableLineBinding(String bindingId) async {
    await _client.rpc(
      'disable_line_group_binding',
      params: {'p_binding_id': bindingId},
    );
  }

  /// Realtime supplies only a changed group's identity. Summaries are re-read
  /// through the actor's existing RLS; no message body is copied into a cache.
  Stream<String> watchConversationChanges() {
    final actor = currentUserId;
    if (actor == null) return const Stream.empty();
    late final RealtimeChannel channel;
    late final StreamController<String> controller;
    controller = StreamController<String>(
      onListen: () {
        channel = _client
            .channel(
              'chat-summary-$actor-${DateTime.now().microsecondsSinceEpoch}',
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'chat_messages',
              callback: (payload) {
                if (controller.isClosed || currentUserId != actor) return;
                final ids = {
                  payload.newRecord['communication_group_id'],
                  payload.oldRecord['communication_group_id'],
                }.whereType<String>();
                for (final id in ids) {
                  if (id.isNotEmpty) controller.add(id);
                }
              },
            )
            .subscribe();
      },
      onCancel: () async {
        await _client.removeChannel(channel);
      },
    );
    return controller.stream;
  }

  Stream<List<Map<String, dynamic>>> watchMessages(String groupId) {
    return _client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('communication_group_id', groupId)
        .order('sent_at', ascending: true)
        .asyncMap((rows) async {
          final actor = currentUserId;
          final allowed = await lineReleaseAvailable();
          if (currentUserId != actor) return <Map<String, dynamic>>[];
          final messages = normalizeChatMessageOrder(
            filterLineReleaseMessages(rows, allowed),
          );
          if (messages.isEmpty) return messages;

          final ids = messages.map((row) => row['id'].toString()).toList();

          final attachmentRows = await _client
              .from('chat_attachments')
              .select(
                'id, message_id, storage_path, original_filename, mime_type, attachment_type',
              )
              .inFilter('message_id', ids);

          final attachmentsByMessage = <String, List<Map<String, dynamic>>>{};
          for (final raw in attachmentRows) {
            final row = Map<String, dynamic>.from(raw);
            final messageId = row['message_id']?.toString();
            if (messageId == null) continue;

            attachmentsByMessage.putIfAbsent(messageId, () => []).add(row);
          }

          final stillAllowed = await lineReleaseAvailable();
          if (currentUserId != actor) return <Map<String, dynamic>>[];
          return [
            for (final message in filterLineReleaseMessages(
              messages,
              stillAllowed,
            ))
              {
                ...message,
                'attachments':
                    attachmentsByMessage[message['id']?.toString()] ??
                    const <Map<String, dynamic>>[],
              },
          ];
        });
  }

  Future<String> createSharedLineGroup({
    required String directoryId,
    required String name,
    required String companyId,
  }) async {
    await _requireLineRelease();
    final actor = currentUserId;
    if (actor == null ||
        (await membership()).companyId != companyId ||
        currentUserId != actor) {
      throw StateError('会社を確認できませんでした。');
    }
    final result = await _client.rpc(
      'create_line_shared_chat_group',
      params: {
        'p_directory_id': directoryId,
        'p_name': name,
        'p_origin': 'sko',
        'p_company_id': companyId,
      },
    );
    if (currentUserId != actor || result is! String || result.isEmpty) {
      throw StateError('グループを作成できませんでした。');
    }
    return result;
  }

  Future<String> dispatchLineMessage(String messageId) async {
    await _requireLineRelease();
    final actor = currentUserId;
    if (actor == null) throw StateError('ログインが必要です。');
    final result = await _client.functions.invoke(
      'line-chat-dispatch',
      body: {'message_id': messageId},
    );
    if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
    final data = result.data;
    if (result.status != 200 || data is! Map || data['state'] is! String) {
      throw StateError('LINE送信を確認できませんでした。');
    }
    return data['state'] as String;
  }

  Future<Map<String, dynamic>> lineSenderPreferences(
    String groupId, {
    String? mode,
    String? nickname,
  }) async {
    await _requireLineRelease();
    final actor = currentUserId;
    if (actor == null) throw StateError('ログインが必要です。');
    final value = await _client.rpc(
      'line_chat_sender_preferences',
      params: {'p_group_id': groupId, 'p_mode': mode, 'p_nickname': nickname},
    );
    if (currentUserId != actor || value is! Map) {
      throw StateError('LINE送信名を確認できませんでした。');
    }
    return Map<String, dynamic>.from(value);
  }

  Future<String> sendMessage({
    required String groupId,
    required String body,
  }) async {
    final text = body.trim();
    if (text.isEmpty) return '';
    final companyId = await _groupCompanyId(groupId);
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('SKOへのログインが必要です。');

    final profiles = await _client
        .from('user_profiles')
        .select('display_name')
        .eq('user_id', user.id)
        .limit(1);
    final displayName = profiles.isEmpty
        ? user.phone ?? user.email ?? 'メンバー'
        : profiles.first['display_name']?.toString() ?? 'メンバー';

    final row = await _client
        .from('chat_messages')
        .insert({
          'company_id': companyId,
          'communication_group_id': groupId,
          'body': text,
          'origin': 'sk_works',
          'sender_user_id': user.id,
          'sender_display_name': displayName,
        })
        .select('id')
        .single();

    return row['id']?.toString() ?? '';
  }

  Future<void> sendAttachment({
    required String groupId,
    required Uint8List bytes,
    required String filename,
    required String mimeType,
    required bool isImage,
  }) async {
    final companyId = await _groupCompanyId(groupId);
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('SKOへのログインが必要です。');

    final messageId = await sendMessage(
      groupId: groupId,
      body: isImage ? '写真を送信しました' : filename,
    );
    if (messageId.isEmpty) {
      throw StateError('添付メッセージを作成できませんでした。');
    }

    final safeName = filename
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final storagePath =
        '$companyId/$groupId/$messageId/${DateTime.now().microsecondsSinceEpoch}-$safeName';

    try {
      await _client.from('chat_attachments').insert({
        'company_id': companyId,
        'communication_group_id': groupId,
        'message_id': messageId,
        'storage_path': storagePath,
        'original_filename': filename,
        'mime_type': mimeType,
        'attachment_type': isImage ? 'image' : 'file',
        'uploaded_by': user.id,
      });

      await _client.storage
          .from(_attachmentBucket)
          .uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(upsert: false, contentType: mimeType),
          );
    } catch (_) {
      // Keep metadata in place until Storage cleanup runs because the
      // Storage DELETE policy verifies ownership through this row.
      try {
        await _client.storage.from(_attachmentBucket).remove([storagePath]);
      } catch (_) {
        // The upload may have failed before an object was created.
      }
      try {
        await _client
            .from('chat_attachments')
            .delete()
            .eq('storage_path', storagePath);
      } catch (_) {
        // Best effort; the original attachment error remains primary.
      }
      try {
        await _client.from('chat_messages').delete().eq('id', messageId);
      } catch (_) {
        // Best effort; never hide the original attachment error.
      }
      rethrow;
    }
  }

  Future<void> deleteOwnMessage(String id) async {
    if (id.isEmpty) return;

    final rows = await _client
        .from('chat_attachments')
        .select('storage_path')
        .eq('message_id', id);
    final paths = rows
        .map((row) => row['storage_path']?.toString())
        .whereType<String>()
        .where((path) => path.isNotEmpty)
        .toList(growable: false);

    if (paths.isNotEmpty) {
      await _client.storage.from(_attachmentBucket).remove(paths);
    }

    await _client.from('chat_messages').delete().eq('id', id);
  }

  Future<Set<String>> loadBlockedUserIds() async {
    final raw = await _client.rpc('chat_block_list');
    final rows = raw is List ? raw : const <dynamic>[];
    return {
      for (final item in rows)
        if (item is Map && item['user_id'] != null) item['user_id'].toString(),
    };
  }

  Future<void> setBlocked({
    required String userId,
    required bool blocked,
  }) async {
    if (userId.isEmpty) return;
    await _client.rpc(
      'set_chat_block',
      params: {'p_user': userId, 'p_block': blocked},
    );
  }

  Future<Map<String, dynamic>?> _latestConversationMessage(
    String groupId,
    Set<String> blocked,
  ) async {
    final allowed = await lineReleaseAvailable();
    var query = _client
        .from('chat_messages')
        .select('id,body,sender_user_id,sent_at,origin')
        .eq('communication_group_id', groupId);
    if (!allowed) query = query.neq('origin', 'line');
    final rows =
        await (blocked.isEmpty
                ? query
                : query.or(
                    'sender_user_id.is.null,sender_user_id.not.in.(${blocked.join(',')})',
                  ))
            .order('sent_at', ascending: false)
            .order('id', ascending: false)
            .limit(1);
    final visible = filterLineReleaseMessages(
      List<Map<String, dynamic>>.from(rows),
      await lineReleaseAvailable(),
    );
    return visible.isEmpty ? null : visible.first;
  }

  Future<Map<String, ChatConversationSummary>> loadConversationPreviews(
    Iterable<String> groupIds,
  ) async {
    final actor = currentUserId;
    if (actor == null) throw StateError('ログインが必要です。');
    final blocked = await loadBlockedUserIds();
    final result = <String, ChatConversationSummary>{};
    for (final id in groupIds.toSet()) {
      if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
      final latest = await _latestConversationMessage(id, blocked);
      if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
      result[id] = ChatConversationSummary(
        unread: 0,
        body: latest?['body']?.toString(),
        sentAt: latest?['sent_at']?.toString(),
      );
    }
    return result;
  }

  Future<Map<String, int>> loadUnreadCounts(
    Map<String, DateTime> lastReadByGroup,
  ) async => (await loadConversationSummaries(
    lastReadByGroup,
  )).map((id, summary) => MapEntry(id, summary.unread));

  Future<Map<String, ChatConversationSummary>> loadConversationSummaries(
    Map<String, DateTime> lastReadByGroup,
  ) async {
    final actor = currentUserId;
    if (actor == null) return const {};
    final blocked = await loadBlockedUserIds();
    final result = <String, ChatConversationSummary>{};
    for (final entry in lastReadByGroup.entries) {
      // Both queries are subject to the existing group/message RLS. No service key.
      final latest = await _latestConversationMessage(entry.key, blocked);
      var count = 0;
      for (var offset = 0; ; offset += 1000) {
        final rows = await _client
            .from('chat_messages')
            .select('id,sender_user_id,sent_at,origin')
            .eq('communication_group_id', entry.key)
            .gt('sent_at', entry.value.toUtc().toIso8601String())
            .order('sent_at')
            .order('id')
            .range(offset, offset + 999);
        final allowed = await lineReleaseAvailable();
        count +=
            filterLineReleaseMessages(
              List<Map<String, dynamic>>.from(rows),
              allowed,
            ).where((row) {
              final sender = row['sender_user_id']?.toString();
              return sender != actor && !blocked.contains(sender);
            }).length;
        if (rows.length < 1000) break;
      }
      if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
      result[entry.key] = ChatConversationSummary(
        unread: count,
        body: latest?['body']?.toString(),
        sentAt: latest?['sent_at']?.toString(),
      );
    }
    return result;
  }

  Future<Map<String, dynamic>> loadFriendWorkspace() async {
    final actor = currentUserId;
    var invalidated = actor == null;
    final subscription = watchActorChanges().listen((next) {
      if (next != actor) invalidated = true;
    });
    bool valid() => !invalidated && actor == currentUserId;
    Map<String, dynamic> asWorkspace(dynamic raw) =>
        raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    try {
      var workspace = asWorkspace(await _client.rpc('sko_friend_workspace'));
      if (!valid()) {
        return <String, dynamic>{};
      }
      try {
        final profiles = await _client.rpc('sko_friend_public_profiles');
        if (!valid()) {
          return <String, dynamic>{};
        }
        final byUser = <String, Map<String, dynamic>>{
          if (profiles is List)
            for (final row in profiles.whereType<Map>())
              row['user_id'].toString(): Map<String, dynamic>.from(row),
        };
        final enriched = <String, Map<String, dynamic>>{};
        for (final entry in byUser.entries) {
          if (!valid()) {
            return <String, dynamic>{};
          }
          final profile = entry.value;
          // Never spread unknown fields from this additive API into the UI.
          final result = <String, dynamic>{
            'public_profile_loaded': true,
            'display_name': profile['display_name'],
            'company_name': profile['company_name'],
          };
          final path = profile['avatar_storage_path']?.toString();
          if (path != null && path.startsWith('${entry.key}/')) {
            try {
              result['avatar_url'] = await _client.storage
                  .from('profile-photos')
                  .createSignedUrl(path, 60);
            } catch (_) {
              // No employee/private-profile fallback when photo access changes.
            }
          }
          enriched[entry.key] = result;
        }
        if (!valid()) {
          return <String, dynamic>{};
        }
        // Reconcile after signing: a removed friend must not return from a slow
        // earlier request. Recheck public access restrictions at the same point.
        workspace = asWorkspace(await _client.rpc('sko_friend_workspace'));
        final currentProfiles = await _client.rpc('sko_friend_public_profiles');
        if (!valid()) {
          return <String, dynamic>{};
        }
        final allowed = <String, Map<String, dynamic>>{
          if (currentProfiles is List)
            for (final row in currentProfiles.whereType<Map>())
              row['user_id'].toString(): Map<String, dynamic>.from(row),
        };
        final freshPublic = <String, Map<String, dynamic>>{};
        for (final entry in allowed.entries) {
          final profile = entry.value;
          freshPublic[entry.key] = {
            'public_profile_loaded': true,
            'display_name': profile['display_name'],
            'company_name': profile['company_name'],
            if (profile['avatar_storage_path'] ==
                byUser[entry.key]?['avatar_storage_path'])
              'avatar_url': enriched[entry.key]?['avatar_url'],
          };
        }
        final friends = workspace['friends'];
        if (friends is List) {
          workspace['friends'] = [
            for (final row in friends.whereType<Map>())
              <String, dynamic>{
                ...Map<String, dynamic>.from(row),
                'public_profile_loaded': false,
                ...?(freshPublic[row['user_id']?.toString()]),
              },
          ];
        }
      } catch (_) {
        // API unavailable/restricted: retain only the base authorized workspace.
        // Never fetch private employee data as a fallback.
      }
      return valid() ? workspace : <String, dynamic>{};
    } finally {
      await subscription.cancel();
    }
  }

  Future<Map<String, dynamic>?> searchFriendBySkoId(String skoId) async {
    final raw = await _client.rpc(
      'search_personal_sko_id',
      params: {'p_sko_id': skoId.trim()},
    );
    if (raw is! Map) return null;
    return Map<String, dynamic>.from(raw);
  }

  Future<void> sendFriendRequest(String skoId) async {
    await _client.rpc(
      'send_sko_friend_request',
      params: {'p_sko_id': skoId.trim()},
    );
  }

  Future<void> respondFriendRequest({
    required String requestId,
    required bool accept,
  }) async {
    await _client.rpc(
      'respond_sko_friend_request',
      params: {'p_request_id': requestId, 'p_accept': accept},
    );
  }

  Future<void> removeFriend(String userId) async {
    await _client.rpc('remove_sko_friend', params: {'p_user': userId});
  }

  Future<List<Map<String, dynamic>>> loadPendingGroupInvites() async {
    final raw = await _client.rpc('my_chat_group_invites');
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  Future<String> createCustomGroup(String name) async {
    final raw = await _client.rpc(
      'create_custom_chat_group',
      params: {'p_name': name.trim()},
    );
    final id = raw?.toString();
    if (id == null || id.isEmpty) {
      throw StateError('グループを作成できませんでした。');
    }
    return id;
  }

  Future<void> saveCustomGroupPhoto(String groupId, Uint8List bytes) async {
    final actor = currentUserId;
    if (actor == null) throw StateError('ログインが必要です。');
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw StateError('写真は5MB以下で選択してください。');
    }
    final png =
        bytes.length >= 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71;
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    if (!png && !jpeg) throw StateError('JPEGまたはPNGの写真を選択してください。');
    final path =
        '$groupId/$actor/${DateTime.now().microsecondsSinceEpoch}.${png ? 'png' : 'jpg'}';
    await _client.storage
        .from('custom-chat-photos')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: png ? 'image/png' : 'image/jpeg',
            upsert: false,
          ),
        );
    if (currentUserId != actor) throw StateError('ログイン状態が変わりました。');
    await _client.rpc(
      'set_custom_chat_group_photo',
      params: {'p_group_id': groupId, 'p_storage_path': path},
    );
    // Never replace/delete the currently committed photo before metadata succeeds.
  }

  Future<void> inviteFriendToGroup({
    required String groupId,
    required String friendUserId,
  }) async {
    await _client.rpc(
      'invite_friend_to_chat_group',
      params: {'p_group_id': groupId, 'p_friend_user_id': friendUserId},
    );
  }

  Future<String> respondGroupInvite({
    required String inviteId,
    required bool accept,
  }) async {
    final raw = await _client.rpc(
      'respond_chat_group_invite',
      params: {'p_invite_id': inviteId, 'p_accept': accept},
    );
    return raw?.toString() ?? '';
  }

  Future<void> leaveCustomGroup(String groupId) async {
    await _client.rpc(
      'leave_custom_chat_group',
      params: {'p_group_id': groupId},
    );
  }

  Future<void> removeCustomGroupMember({
    required String groupId,
    required String userId,
  }) async {
    await _client.rpc(
      'remove_custom_chat_group_member',
      params: {'p_group_id': groupId, 'p_user_id': userId},
    );
  }

  Future<void> deleteCustomGroup(String groupId) async {
    await _client.rpc(
      'delete_custom_chat_group',
      params: {'p_group_id': groupId},
    );
  }
}

class ChatConversationSummary {
  const ChatConversationSummary({required this.unread, this.body, this.sentAt});
  final int unread;
  final String? body, sentAt;
}

/// Normalize snapshots and incremental events to chronological order.
/// Stream.order supports one column; ID makes equal timestamps deterministic.
List<Map<String, dynamic>> normalizeChatMessageOrder(
  List<Map<String, dynamic>> rows,
) {
  final result = List<Map<String, dynamic>>.of(rows);
  result.sort((a, b) {
    final left = DateTime.tryParse(a['sent_at']?.toString() ?? '');
    final right = DateTime.tryParse(b['sent_at']?.toString() ?? '');
    final byTime = left == null
        ? (right == null ? 0 : -1)
        : (right == null ? 1 : left.compareTo(right));
    return byTime != 0
        ? byTime
        : (a['id']?.toString() ?? '').compareTo(b['id']?.toString() ?? '');
  });
  return result;
}

/// Fail closed for LINE while retaining ordinary SKO rows.
List<Map<String, dynamic>> filterLineReleaseMessages(
  List<Map<String, dynamic>> rows,
  bool available,
) => rows
    .where((row) => available || row['origin'] != 'line')
    .toList(growable: false);

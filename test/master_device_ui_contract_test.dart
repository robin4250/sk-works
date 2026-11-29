import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();
String compact(String source) => source.replaceAll(RegExp(r'\s+'), '').replaceAll(RegExp(r',(?=[)\]}])'), '');

void main() {
  test('master device repository uses protected RPCs', () {
    final repository =
        read('lib/features/settings/master_device_repository.dart');

    final owner = read('lib/features/settings/master_owner_access.dart');
    final guard = read('lib/features/auth/secondary_reset_session_guard.dart');
    expect(compact(repository), contains(compact('''await session?.check();
    accessToken = session?.accessToken ?? accessToken;
    final allowed = await MasterOwnerAccess.check(_client, accessToken: accessToken);
    await session?.check();
    return allowed;''')));
    expect(owner, source_match.code("rpc('current_master_admin_status')"));
    expect(compact(owner), source_match.code('ownerId.isNotEmpty&&session!=null&&!session.isExpired&&session.user.id==ownerId&&SecondaryResetSessionGuard.identityOf(session)!=null'));
    expect(compact(owner), contains(compact('''final captured = client.auth.currentSession;
    if (!allows(captured) || (accessToken != null && accessToken != captured!.accessToken)) { return false; }
    final token = captured!.accessToken;''')));
    expect(owner, source_match.code(".setHeader('Authorization', 'Bearer \$token')"));
    expect(compact(owner), source_match.code("returnallows(now)&&identical(now,captured)&&now!.accessToken==token&&rawisMap&&raw['is_master_admin']==true;"));
    expect(compact(owner), source_match.code("SecondaryResetSessionGuard.identityOf(session)=='\$actor/\$sid'"));
    expect(compact(guard), source_match.code("claims['sub']!=session.user.id"));
    expect(guard, source_match.code("claims['session_id']"));
    expect(compact(guard), source_match.code("claims['role']!='authenticated'"));
    expect(owner, isNot(source_match.code('String.fromEnvironment')));
    expect(owner, isNot(source_match.code('userMetadata')));
    expect(owner, isNot(source_match.code('appMetadata')));
    expect(repository, source_match.literal('master_device_rows'));
    expect(repository, source_match.literal('set_master_device_locked'));
    expect(repository, source_match.literal('revoke_master_device'));
  });

  test('master device page shows status and protected actions', () {
    final page =
        read('lib/features/settings/master_device_management_page.dart');

    expect(page, source_match.code('マスターデバイス管理'));
    expect(page, source_match.code('登録日時'));
    expect(page, source_match.code('最終利用'));
    expect(page, source_match.code('ロック解除'));
    expect(page, source_match.code('登録解除'));
    expect(page, source_match.code('新端末の登録フローは次の実装で追加します。'));
  });

  test('settings entry is shown only after master admin check', () {
    final settings = read('lib/features/settings/settings_page.dart');

    expect(settings, source_match.code('_isMasterAdmin'));
    expect(settings, source_match.code('isMasterAdmin()'));
    expect(compact(settings), source_match.code('if(_isMasterAdmin&&MasterOwnerAccess.currentFor(_client))'));
    expect(compact(settings), contains(compact('''final master = await masterRepository.isMasterAdmin();
        check();
        _isMasterAdmin = master;''')));
    expect(compact(settings), source_match.code('!identical(session,_client!.auth.currentSession)'));
    expect(compact(settings), source_match.code('generation!=_loadGeneration'));
    expect(settings, source_match.code('MasterProtectedPage'));
    expect(settings, source_match.code('MasterDeviceManagementPage'));
  });
}

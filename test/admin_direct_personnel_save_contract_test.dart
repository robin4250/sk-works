import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('owners and admins can save employee personnel directly', () {
    final migration = read(
      'supabase/migrations/'
      '20261006230434_allow_admin_direct_worker_personnel_save.sql',
    );

    expect(migration, source_match.code("v_actor_role in ('owner','admin')"));
    expect(migration, source_match.code("'saved_directly',true"));
    expect(migration, source_match.code("'requires_approval',false"));
    expect(migration, source_match.code('private.apply_worker_personnel_payload'));
  });

  test('manager path still keeps one-to-three approver workflow', () {
    final migration = read(
      'supabase/migrations/'
      '20261006230434_allow_admin_direct_worker_personnel_save.sql',
    );

    expect(migration, source_match.code('worker_personnel_approvers'));
    expect(migration, source_match.code('v_required:=least(v_required,3)'));
    expect(migration, source_match.code('申請者本人は承認できません'));
    expect(migration, source_match.code("'requires_approval',true"));
  });

  test('admin edit UI says save instead of approval request', () {
    final page = read(
      'lib/features/people/employee_personnel_edit_page.dart',
    );

    expect(page, source_match.code("member.role == 'owner' || member.role == 'admin'"));
    expect(page, source_match.literal('管理者は社員個人情報を直接登録・保存できます。承認者の設定は不要です。'));
    expect(page, source_match.code("_directAdminSave ? SkoLanguageController.tr('保存する') : SkoLanguageController.tr('変更申請を送る')"));
    expect(page, source_match.code('Icons.save_outlined'));
  });
}

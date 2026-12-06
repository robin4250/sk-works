import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('personnel change approvals are reachable from hub and notifications', () {
    final hub = read('lib/features/approvals/approvals_hub_page.dart');
    final notifications =
        read('lib/features/notifications/notifications_page.dart');
    final approvals =
        read('lib/features/people/worker_personnel_change_approvals_page.dart');
    final migration = read(
      'supabase/migrations/20261006192517_worker_personnel_approvers_one_to_three.sql',
    );

    expect(hub, source_match.code('WorkerPersonnelChangeApprovalsPage'));
    expect(hub, source_match.literal('社員個人情報の変更承認'));
    expect(hub, source_match.code('snapshot?.counts[kind]'));

    expect(notifications, source_match.code("'worker_personnel_change' =>"));
    expect(
      notifications,
      source_match.code("'worker_personnel_change_completed' =>"),
    );
    expect(notifications, source_match.code('initialRequestId: item.actionId'));
    expect(notifications, source_match.code('PeopleCloudPage'));

    expect(approvals, source_match.code('this.initialRequestId'));
    // Exact selection replaces the old target-first sort; widget regression
    // tests verify that unrelated requests cannot remain visible.
    expect(approvals, source_match.code('selectNotificationRequestRows<Map<String, dynamic>>'));
    expect(approvals, source_match.code('requestId: widget.initialRequestId'));
    expect(approvals, source_match.code("'承認 {value0}/{value1} 名'"));
    expect(approvals, source_match.code('{"value0": approvalCount, "value1": required}'));

    expect(migration, source_match.literal('worker_personnel_change'));
    expect(migration, source_match.literal('worker_personnel_change_completed'));
    expect(migration, source_match.code('required_approvals'));
  });
}

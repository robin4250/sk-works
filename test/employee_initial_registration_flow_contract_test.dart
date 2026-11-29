import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('home exposes one registration entry and retains the old route alias', () {
    final app = read('lib/app_v2.dart');

    expect(app, source_match.code("key: 'employee_register'"));
    expect(app, source_match.code("SkoLanguageController.tr('従業員登録')"));
    expect(app, source_match.code('EmployeeInitialRegistrationPage(companyId: _identity.companyId)'));
    expect(read('lib/features/people/employee_initial_registration_page.dart'), source_match.code('EmployeeRegistrationPage()'));
    expect(app, isNot(source_match.code("key: 'initial_registration'")));
    expect(app, source_match.code("case 'initial_registration':"));

    expect(app, source_match.code('EmployeeInitialRegistrationPage'));
    expect(app, source_match.code("accessLabel: SkoLanguageController.tr('管理者・サブ管理者・閲覧権限')"));
  });

  test('employee preregistration stores only name and phone before invite', () {
    final page = read(
      'lib/features/people/employee_registration_page.dart',
    );
    final repository = read(
      'lib/features/people/employee_invite_repository.dart',
    );

    expect(page, source_match.code('名前と携帯電話番号だけを先に登録'));
    expect(repository, source_match.code('registerEmployee'));
    expect(repository, source_match.literal('preregister_employee61'));
    final foundation = read(
      'supabase/migrations/20261005062000_secure_employee_preregistration_rpcs.sql',
    );
    final latest = read(
      'supabase/migrations/20261006193110_activate_preregistered_employees.sql',
    );
    expect(foundation, source_match.code("w.affiliation = 'employee'"));
    expect(latest, source_match.literal('active'));
    expect(latest, source_match.code("status='inactive'"));
    expect(latest, source_match.code('user_id is null'));
  });

  test('initial registration uses preregistered worker and delivery status', () {
    final page = read(
      'lib/features/people/employee_initial_registration_page.dart',
    );
    final repository = read(
      'lib/features/people/employee_invite_repository.dart',
    );
    final edge = read(
      'supabase/functions/create-employee-invite/index.ts',
    );

    expect(page, source_match.code('TestFlight'));
    expect(page, source_match.code('QrImageView(data: result.qrPayload'));
    expect(page, source_match.code('EmployeeRegistrationProgress.notInvited'));
    expect(page, source_match.code('EmployeeRegistrationListCard(employee: employee'));
    expect(read('lib/features/people/employee_registration_list_card.dart'), source_match.code('employee.progress.label(english)'));
    expect(page, source_match.code('result.smsSent'));
    expect(repository, source_match.code('createInviteForWorker'));
    expect(repository, source_match.code("rpc('initial_registration_employee_rows')"));
    expect(repository, source_match.literal('preregister_employee61'));
    expect(repository, isNot(source_match.code("from('workers').select")));
    expect(repository, source_match.code("'workerId': workerId"));
    expect(repository, source_match.code("'deliverSms': deliverSms"));
    expect(edge, source_match.code('existingWorker'));
    expect(edge, source_match.code('persistedWorkerId'));
    expect(edge, source_match.code('status: "active"'));
    expect(edge, isNot(source_match.code('status: "inactive"')));
    expect(edge, source_match.code('SKO_TESTFLIGHT_URL'));
    expect(edge, source_match.code('SKO_EMPLOYEE_INVITE_SMS_WEBHOOK'));
  });

  test('employee invite production deletion guards stay mirrored', () {
    final edge = read(
      'supabase/functions/create-employee-invite/index.ts',
    );

    expect(edge, source_match.code('createDeletionInspection'));
    expect(edge, source_match.code('serverAccountAccess'));
    expect(edge, source_match.code('serverAccountActivity'));
    expect(edge, source_match.code('inspectDeletion(req)'));
    expect(edge, source_match.code('accountActivity.finish'));
    for (final path in [
      'supabase/functions/_shared/account_activity.mjs',
      'supabase/functions/_shared/account_access.mjs',
      'supabase/functions/_shared/account_deletion_inspection.mjs',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('fixed home header reserves status bar plus toolbar height', () {
    final app = read('lib/app_v2.dart');

    expect(app, source_match.code('extendBodyBehindAppBar: true'));
    expect(app, source_match.code('MediaQuery.paddingOf(context).top + 72'));
  });
}

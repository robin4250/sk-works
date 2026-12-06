import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'employee_registration_progress57_test.dart' as old;
import 'registration_progress_support76_test.dart' as fixture;

void main() {
  test('one authenticated scoped response preserves fine status and guide readiness', () async {
    final c = await old.client(
      (r) async => old.response(
        r,
        old.envelope([
          {
            ...old.row('registered'),
            'registration_details': fixture.facts(
              initialSetup: fixture.guide(),
            ),
          },
        ]),
      ),
    );
    final rows = await EmployeeInviteRepository.forTesting(c)
        .loadRegisteredEmployees();
    expect(rows.single.invitationStatus, EmployeeInvitationStatus.approved);
    expect(rows.single.workerActive, isTrue);
    expect(rows.single.hasActiveMembership, isTrue);
    expect(rows.single.supportComplete, isTrue);
    await c.dispose();
  });
  test('missing new wrapper uses old verified progress but does not invent account/guide readiness', () async {
    final paths = <String>[];
    final c = await old.client((r) async {
      final path = r.url.path.split('/').last;
      paths.add(path);
      if (path == 'employee_registration_progress76') {
        return old.response(r, {
          'code': 'PGRST202',
          'message': 'missing wrapper',
        }, 404);
      }
      final row = old.row('registered')..remove('registration_details');
      return old.response(r, old.envelope([row]));
    });
    final rows = await EmployeeInviteRepository.forTesting(c)
        .loadRegisteredEmployees();
    expect(rows.single.progress, EmployeeRegistrationProgress.registered);
    expect(rows.single.supportComplete, isFalse);
    expect(paths, [
      'employee_registration_context61',
      'employee_registration_progress76',
      'employee_registration_progress61',
    ]);
    await c.dispose();
  });
  test('an internal undefined helper and permission denial never silently fall back', () async {
    for (final error in [
      {
        'code': '42883',
        'message':
            'function private.initial_setup_employee_evidence76 does not exist',
      },
      {'code': '42501', 'message': 'denied'},
    ]) {
      final paths = <String>[];
      final c = await old.client((r) async {
        final path = r.url.path.split('/').last;
        paths.add(path);
        return path == 'employee_registration_context61'
            ? old.response(r, old.envelope([]))
            : old.response(r, error, 403);
      });
      final repo = EmployeeInviteRepository.forTesting(c);
      await expectLater(
        repo.loadRegisteredEmployees(),
        throwsA(isA<PostgrestException>()),
      );
      expect(paths, [
        'employee_registration_context61',
        'employee_registration_progress76',
      ]);
      expect(repo.registrationCanEdit, isFalse);
      await c.dispose();
    }
  });
}

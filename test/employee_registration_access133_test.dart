import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'employee_registration_progress57_test.dart' as fixture;

Map<String, Object?> context() => {
  'contract_version': 1,
  'actor_id': fixture.actor,
  'company_id': fixture.company,
  'employee_register_access': 'edit',
  'employee_register_admin': true,
};

void main() {
  test(
    'edit checks use only the scoped permission RPC, without document reads',
    () async {
      final paths = <String>[];
      final client = await fixture.client((request) async {
        paths.add(request.url.path);
        expect(request.headers['authorization'], 'Bearer fixture-token');
        return fixture.response(request, context());
      });
      addTearDown(client.dispose);
      final repo = EmployeeInviteRepository.forTesting(client);
      await repo.requireRegistrationEdit();
      expect(repo.registrationCanEdit, isTrue);
      expect(repo.registrationIsAdministrator, isTrue);
      expect(paths, ['/rest/v1/rpc/employee_registration_context61']);
    },
  );

  test(
    'revoked, malformed, and cross-company access clears cached editing',
    () async {
      for (final replacement in [
        {
          ...context(),
          'employee_register_access': 'read',
          'employee_register_admin': false,
        },
        {...context(), 'employee_register_access': 'none'},
        {...context(), 'employee_register_admin': null},
        {...context(), 'actor_id': fixture.wid(9)},
        {...context(), 'company_id': fixture.wid(9)},
        {...context(), 'contract_version': 2},
      ]) {
        Object reply = context();
        final client = await fixture.client(
          (request) async => fixture.response(request, reply),
        );
        final repo = EmployeeInviteRepository.forTesting(client);
        await repo.requireRegistrationEdit();
        reply = replacement;
        await expectLater(repo.requireRegistrationEdit(), throwsA(anything));
        expect(repo.registrationCanEdit, isFalse);
        expect(repo.registrationIsAdministrator, isFalse);
        expect(repo.registrationCompanyId, isNull);
        await client.dispose();
      }
    },
  );

  test(
    'a logout while checking permission cannot authorize the old session',
    () async {
      final started = Completer<void>();
      final release = Completer<void>();
      final client = await fixture.client((request) async {
        if (request.url.path.contains('/auth/')) {
          return fixture.response(request, {});
        }
        started.complete();
        await release.future;
        return fixture.response(request, context());
      });
      addTearDown(client.dispose);
      final repo = EmployeeInviteRepository.forTesting(client);
      final check = repo.requireRegistrationEdit();
      final assertion = expectLater(check, throwsStateError);
      await started.future;
      await client.auth.signOut(scope: SignOutScope.local);
      release.complete();
      await assertion;
      expect(repo.registrationCanEdit, isFalse);
    },
  );
}

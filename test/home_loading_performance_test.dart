import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/settings/company_module_settings_repository.dart';
import 'home_individual_payroll_card_access_test.dart' as cards;
import 'scoped_required_document_attention_test.dart' as base;

class ParallelFixture extends cards.CardFixture {
  final enteredPaths = <String>{};
  final allEntered = Completer<void>(), identityRelease = Completer<void>();
  int expected = 6;
  @override
  Future<http.Response> respond(http.Request request) async {
    final path = request.url.path;
    if (path.startsWith('/rest/v1/') && path != '/rest/v1/company_members') {
      enteredPaths.add(path);
      if (enteredPaths.length == expected && !allEntered.isCompleted) {
        allEntered.complete();
      }
      await identityRelease.future;
    }
    return super.respond(request);
  }
}

class ModuleFixture extends base.Fixture {
  int membershipReads = 0, moduleReads = 0;
  Completer<void>? modulesEntered, modulesRelease;
  List<Map<String, Object>> settings = [
    {'module_key': 'notes', 'is_enabled': false},
    {'module_key': 'subadmin_home:people', 'is_enabled': true},
    {'module_key': 'subadmin_home:unknown', 'is_enabled': true},
  ];
  @override
  Future<http.Response> respond(http.Request request) async {
    if (request.url.path == '/rest/v1/company_members') membershipReads++;
    if (request.url.path == '/rest/v1/company_module_settings') {
      moduleReads++;
      modulesEntered?.complete();
      if (modulesRelease != null) await modulesRelease!.future;
      return http.Response(
        jsonEncode(settings),
        200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }
    return super.respond(request);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final role in ['owner', 'manager', 'viewer']) {
    test(
      '$role independent identity reads all start before any completes',
      () async {
        final f = ParallelFixture()
          ..expected = role == 'owner'
              ? 6
              : role == 'manager'
              ? 7
              : 6
          ..members = [
            {'company_id': base.company, 'role': role},
          ];
        addTearDown(f.client.dispose);
        addTearDown(() {
          if (!f.identityRelease.isCompleted) f.identityRelease.complete();
        });
        await f.login(base.sidA);
        final pending = HomeMembershipRepository.forClient(
          f.client,
        ).loadIdentity();
        await f.allEntered.future.timeout(const Duration(seconds: 3));
        expect(f.enteredPaths.length, f.expected);
        f.identityRelease.complete();
        final identity = await pending;
        expect(identity.role, role);
        expect(identity.companyName, 'synthetic company');
        expect(identity.companyId, base.company);
        if (role != 'owner') {
          expect(identity.can('can_manage_individual_payroll_settings'), false);
        }
      },
    );
  }
  test(
    'one home settings snapshot uses two reads and next refresh is fresh',
    () async {
      final f = ModuleFixture();
      addTearDown(f.client.dispose);
      await f.login(base.sidA);
      final repo = CompanyModuleSettingsRepository.forClient(f.client);
      var result = await repo.loadHomeStates();
      expect(f.membershipReads, 1);
      expect(f.moduleReads, 1);
      expect(result.optional['notes'], false);
      expect(result.subAdmin['people'], true);
      expect(result.subAdmin.containsKey('unknown'), false);
      f.settings = [];
      result = await repo.loadHomeStates();
      expect(f.membershipReads, 2);
      expect(f.moduleReads, 2);
      expect(result.optional['notes'], true);
      expect(result.subAdmin['people'], false);
    },
  );
  test('settings response from replaced session is rejected', () async {
    final f = ModuleFixture();
    addTearDown(f.client.dispose);
    await f.login(base.sidA);
    f.modulesEntered = Completer<void>();
    f.modulesRelease = Completer<void>();
    final rejection = expectLater(
      CompanyModuleSettingsRepository.forClient(f.client).loadHomeStates(),
      throwsStateError,
    );
    await f.modulesEntered!.future;
    await f.login(base.sidB);
    f.modulesRelease!.complete();
    await rejection;
  });
}

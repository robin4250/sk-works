import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'scoped_required_document_attention_test.dart' as fixture;

class DelayedMembership extends fixture.Fixture {
  bool hold = false;
  bool unavailable = false;
  int membershipReads = 0;
  final membershipEntered = Completer<void>();
  final membershipRelease = Completer<void>();
  @override
  Future<http.Response> respond(http.Request request) async {
    if (request.url.path == '/rest/v1/company_members') {
      membershipReads++;
      if (unavailable) {
        return http.Response(
          '{"code":"503","message":"synthetic unavailable"}',
          503,
          headers: {'content-type': 'application/json'},
        );
      }
    }
    if (hold && request.url.path == '/rest/v1/company_members') {
      if (!membershipEntered.isCompleted) membershipEntered.complete();
      await membershipRelease.future;
    }
    return super.respond(request);
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'same UID/SID refresh retries one readonly lease and preserves company',
    () async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final f = DelayedMembership();
      addTearDown(f.client.dispose);
      await f.login(fixture.sidA);
      final repo = HomeMembershipRepository.forClient(f.client);
      expect((await repo.loadIdentity()).companyName, 'synthetic company');
      f.hold = true;
      final pending = repo.loadIdentity();
      final checked = expectLater(
        pending,
        completion(
          isA<HomeIdentity>().having(
            (v) => v.companyName,
            'company',
            'synthetic company',
          ),
        ),
      );
      await f.membershipEntered.future;
      final before = f.client.auth.currentSession;
      await f.client.auth.refreshSession();
      expect(f.client.auth.currentUser!.id, fixture.actor);
      expect(identical(before, f.client.auth.currentSession), isFalse);
      f.membershipRelease.complete();
      await checked;
      expect((await repo.loadIdentity()).isAdmin, isTrue);
    },
  );
  test(
    'background read retries after resume without losing membership',
    () async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final f = DelayedMembership();
      addTearDown(f.client.dispose);
      await f.login(fixture.sidA);
      final repo = HomeMembershipRepository.forClient(f.client);
      expect((await repo.loadIdentity()).isAdmin, isTrue);
      f.hold = true;
      final checked = expectLater(
        repo.loadIdentity(),
        completion(
          isA<HomeIdentity>().having((v) => v.isAdmin, 'admin', isTrue),
        ),
      );
      await f.membershipEntered.future;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      f.membershipRelease.complete();
      await checked;
      expect(f.client.auth.currentUser!.id, fixture.actor);
      expect((await repo.loadIdentity()).isAdmin, isTrue);
    },
  );
  for (final aba in [false, true]) {
    test('changed server session cannot be retried (ABA=$aba)', () async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final f = DelayedMembership();
      addTearDown(f.client.dispose);
      await f.login(fixture.sidA);
      final repo = HomeMembershipRepository.forClient(f.client);
      f.hold = true;
      final rejected = expectLater(repo.loadIdentity(), throwsStateError);
      await f.membershipEntered.future;
      await f.login(fixture.sidB);
      if (aba) await f.login(fixture.sidA);
      f.membershipRelease.complete();
      await rejected;
    });
  }
  test(
    'ambiguous membership stays rejected and is not silently selected',
    () async {
      final f = DelayedMembership();
      addTearDown(f.client.dispose);
      await f.login(fixture.sidA);
      f.members = [
        {'company_id': fixture.company, 'role': 'owner'},
        {'company_id': fixture.other, 'role': 'owner'},
      ];
      await expectLater(
        HomeMembershipRepository.forClient(f.client).loadIdentity(),
        throwsStateError,
      );
      expect(
        f.requests
            .where((r) => r.url.path == '/rest/v1/company_members')
            .length,
        1,
      );
    },
  );
  test(
    'network failure is not retried or converted to a successful grant',
    () async {
      final f = DelayedMembership();
      addTearDown(f.client.dispose);
      await f.login(fixture.sidA);
      final repo = HomeMembershipRepository.forClient(f.client);
      expect((await repo.loadIdentity()).isAdmin, isTrue);
      f.unavailable = true;
      final before = f.membershipReads;
      await expectLater(repo.loadIdentity(), throwsA(anything));
      expect(f.membershipReads - before, 4, reason: 'SDK retries the GET four times; identity must not restart the whole load');
    },
  );
  test(
    'fresh revoked membership replaces prior management permission',
    () async {
      final f = DelayedMembership();
      addTearDown(f.client.dispose);
      await f.login(fixture.sidA);
      final repo = HomeMembershipRepository.forClient(f.client);
      expect((await repo.loadIdentity()).isAdmin, isTrue);
      f.members = [
        {'company_id': fixture.company, 'role': 'worker'},
      ];
      final revoked = await repo.loadIdentity();
      expect(revoked.isManagement, isFalse);
      expect(revoked.can('can_manage_attendance'), isFalse);
    },
  );
}

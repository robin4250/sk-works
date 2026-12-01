import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/auth/invitation_registration_state131.dart';
import 'app_auth_mutation_gateway_test.dart' as fixture;

Map<String, dynamic> prepared(String kind, {String phone = '819012345678'}) {
  final value = fixture.session();
  (value['user'] as Map)['phone'] = phone;
  value['registration'] = {
    'id': fixture.other,
    'kind': kind,
    'state': 'pending_approval',
    'phone': '+819012345678',
  };
  return value;
}

void main() {
  late fixture.Wire wire;
  setUp(() => wire = fixture.Wire());
  tearDown(() async => wire.client.dispose());
  for (final kind in ['employee', 'viewer', 'sko', 'trade']) {
    test(
      '$kind preparation sends only code/phone/password and adopts only the verified recipient session',
      () async {
        final waiting = Completer<http.Response>();
        wire.respond = (_) => waiting.future;
        final operation = wire.onboarding.prepareInvitationRegistration131(
          code: 'a' * 48,
          phone: '09012345678',
          password: 'new-password',
        );
        await wire.sent(1);
        expect(wire.client.auth.currentSession, isNull);
        expect(
          wire.calls.single.url.path,
          endsWith('/prepare-invitation-registration131'),
        );
        expect(jsonDecode(wire.calls.single.body), {
          'code': 'a' * 48,
          'phone': '+819012345678',
          'password': 'new-password',
        });
        waiting.complete(fixture.Wire.json(prepared(kind)));
        await operation;
        expect(wire.client.auth.currentUser?.id, fixture.actor);
        expect(wire.calls, hasLength(1));
      },
    );
  }
  test('a different recipient phone cannot be adopted', () async {
    wire.respond = (_) async =>
        fixture.Wire.json(prepared('sko', phone: '819099999999'));
    await expectLater(
      wire.onboarding.prepareInvitationRegistration131(
        code: 'a' * 48,
        phone: '09012345678',
        password: 'new-password',
      ),
      throwsStateError,
    );
    expect(wire.client.auth.currentSession, isNull);
  });
  test(
    'legacy hidden-email bootstrap keeps its identity without requiring a phone mutation',
    () async {
      final result = prepared('employee');
      (result['user'] as Map).remove('phone');
      wire.respond = (_) async => fixture.Wire.json(result);
      await wire.onboarding.prepareInvitationRegistration131(
        code: 'SKO-B-Abcdefghijkm23',
        phone: '09012345678',
        password: 'new-password',
      );
      expect(wire.client.auth.currentUser?.id, fixture.actor);
      expect(wire.calls, hasLength(1));
    },
  );
  test(
    'server-verified invitation phone must match even when Auth user phone is empty',
    () async {
      final result = prepared('employee');
      (result['user'] as Map).remove('phone');
      (result['registration'] as Map)['phone'] = '+819099999999';
      wire.respond = (_) async => fixture.Wire.json(result);
      await expectLater(
        wire.onboarding.prepareInvitationRegistration131(
          code: 'a' * 48,
          phone: '09012345678',
          password: 'new-password',
        ),
        throwsStateError,
      );
      expect(wire.client.auth.currentSession, isNull);
    },
  );
  test(
    'malformed or privilege-granting preparation result is not adopted',
    () async {
      final result = prepared('sko');
      (result['registration'] as Map)['state'] = 'approved';
      wire.respond = (_) async => fixture.Wire.json(result);
      await expectLater(
        wire.onboarding.prepareInvitationRegistration131(
          code: 'a' * 48,
          phone: '09012345678',
          password: 'new-password',
        ),
        throwsStateError,
      );
      expect(wire.client.auth.currentSession, isNull);
    },
  );
  test(
    'server gate is pinned to the current session and parses approval pending without access',
    () async {
      await wire.seed();
      wire.respond = (_) async => fixture.Wire.json({
        'status': 'approval_pending',
        'kind': 'employee',
        'request_id': fixture.other,
        'has_existing_access': false,
      });
      final state = await wire.onboarding.invitationRegistrationState131();
      expect(state.mustWait, isTrue);
      expect(
        wire.calls.single.headers['authorization'],
        'Bearer ${wire.client.auth.currentSession!.accessToken}',
      );
    },
  );
  test(
    'missing status, truthy strings, and missing pending request IDs fail closed',
    () {
      for (final value in [
        null,
        {},
        {'status': 'approval_pending', 'has_existing_access': 'true'},
        {'status': 'approval_pending', 'has_existing_access': false},
      ]) {
        expect(
          () => InvitationRegistrationState131.fromJson(value),
          throwsFormatException,
        );
      }
      expect(
        InvitationRegistrationState131.fromJson({
          'status': 'none',
          'has_existing_access': true,
        }).mustWait,
        isFalse,
      );
    },
  );
}

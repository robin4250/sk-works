import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_auth_mutation_gateway_test.dart' as fixture;

void main() {
  late fixture.Wire wire;
  setUp(() {
    wire = fixture.Wire();
  });
  tearDown(() async {
    await wire.client.dispose();
  });
  Session successor() => Session.fromJson(
    fixture.session(uid: fixture.other, sessionId: fixture.nextSid),
  )!;
  Future<void> switchTo(
    Future<Session> Function() request, {
    bool Function()? current,
  }) => wire.auth.switchVerifiedSupportSession146(
    request,
    mainActorId: fixture.actor,
    supportActorId: fixture.other,
    isCurrent: current ?? () => true,
  );

  test(
    'verified support session replaces main without reusing main credentials',
    () async {
      await wire.seed();
      wire.respond = (_) async =>
          fixture.Wire.json(fixture.user(fixture.other));
      await switchTo(() async => successor());
      expect(wire.client.auth.currentUser?.id, fixture.other);
      expect(wire.calls.where((r) => r.url.path.endsWith('/token')), isEmpty);
    },
  );
  test('signed-out caller cannot switch', () async {
    var requested = false;
    await expectLater(
      switchTo(() async {
        requested = true;
        return successor();
      }),
      throwsStateError,
    );
    expect(requested, false);
  });
  test('wrong successor is never adopted', () async {
    await wire.seed();
    await expectLater(
      switchTo(() async => Session.fromJson(fixture.session())!),
      throwsStateError,
    );
    expect(wire.client.auth.currentUser?.id, fixture.actor);
    expect(wire.calls, isEmpty);
  });
  test('stale page cannot adopt even a verified successor', () async {
    await wire.seed();
    var current = true;
    await expectLater(
      switchTo(() async {
        current = false;
        return successor();
      }, current: () => current),
      throwsStateError,
    );
    expect(wire.client.auth.currentUser?.id, fixture.actor);
  });
  test(
    'main refresh during isolated verification retires the switch',
    () async {
      await wire.seed();
      await expectLater(
        switchTo(() async {
          await wire.client.auth.setInitialSession(
            jsonEncode(fixture.session(generation: 2)),
          );
          return successor();
        }),
        throwsA(anything),
      );
      expect(wire.client.auth.currentUser?.id, fixture.actor);
    },
  );
  test('logout intent wins while isolated verification is pending', () async {
    await wire.seed();
    final requested = Completer<void>();
    final pending = Completer<Session>();
    final attempt = switchTo(() {
      requested.complete();
      return pending.future;
    });
    final rejected = expectLater(attempt, throwsStateError);
    await requested.future;
    final logout = wire.auth.signOut();
    pending.complete(successor());
    await rejected;
    await logout;
    expect(wire.client.auth.currentSession, isNull);
  });
}

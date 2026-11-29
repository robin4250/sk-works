import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/people_cloud_repository.dart';

PersonnelPrivacySnapshot sample({
  String actor = 'actor',
  String company = 'company',
  bool manage = true,
}) => PersonnelPrivacySnapshot(
  actor: actor,
  company: company,
  role: manage ? 'owner' : 'viewer',
  canManage: manage,
  records: [
    {'id': 'one'},
    {'id': 'two'},
  ],
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'poll route and portrait share active proof but each filters its own worker',
    () async {
      var calls = 0;
      final c = Completer<PersonnelPrivacySnapshot>();
      final s = PersonnelPrivacySession(
        actor: 'actor',
        company: 'company',
        currentActor: () => 'actor',
        load: () {
          calls++;
          return c.future;
        },
      );
      addTearDown(s.dispose);
      final one = s.read(workerIds: {'one'});
      final two = s.read(workerIds: {'two'}, forExport: true);
      final all = s.read();
      expect(calls, 1);
      c.complete(sample());
      expect((await one).single['id'], 'one');
      expect((await two).single['id'], 'two');
      expect(await all, hasLength(2));
    },
  );
  test('completed proof is never a cache for the next action', () async {
    var calls = 0;
    final s = PersonnelPrivacySession(
      actor: 'actor',
      company: 'company',
      currentActor: () => 'actor',
      load: () async {
        calls++;
        return sample();
      },
    );
    addTearDown(s.dispose);
    await s.read();
    await s.read();
    expect(calls, 2);
  });
  test(
    'shared failed proof clears data and next request can retry normally',
    () async {
      var calls = 0;
      final c = Completer<PersonnelPrivacySnapshot>();
      final failure = StateError('permission denied');
      final s = PersonnelPrivacySession(
        actor: 'actor',
        company: 'company',
        currentActor: () => 'actor',
        load: () {
          calls++;
          return calls == 1 ? c.future : Future.value(sample());
        },
      );
      addTearDown(s.dispose);
      final one = expectLater(s.read(), throwsA(same(failure)));
      final two = expectLater(s.read(), throwsA(same(failure)));
      c.completeError(failure);
      await Future.wait([one, two]);
      expect(s.snapshot, isNull);
      await s.read();
      expect(calls, 2);
      expect(s.snapshot, isNotNull);
    },
  );
  test(
    'revocation invalidates every caller of a shared pending proof',
    () async {
      final c = Completer<PersonnelPrivacySnapshot>();
      final s = PersonnelPrivacySession(
        actor: 'actor',
        company: 'company',
        currentActor: () => 'actor',
        load: () => c.future,
      );
      addTearDown(s.dispose);
      final one = expectLater(s.read(), throwsA(isA<PersonnelScopeChanged>()));
      final two = expectLater(s.read(), throwsA(isA<PersonnelScopeChanged>()));
      s.revoke();
      c.complete(sample());
      await Future.wait([one, two]);
      expect(s.snapshot, isNull);
      expect(s.revoked, isTrue);
    },
  );
  test(
    'actor changes while waiting never publish prior private records',
    () async {
      var actor = 'actor';
      final c = Completer<PersonnelPrivacySnapshot>();
      final s = PersonnelPrivacySession(
        actor: actor,
        company: 'company',
        currentActor: () => actor,
        load: () => c.future,
      );
      addTearDown(s.dispose);
      final read = expectLater(s.read(), throwsA(isA<PersonnelScopeChanged>()));
      actor = 'other';
      c.complete(sample());
      await read;
      expect(s.snapshot, isNull);
    },
  );
  test('foreign company response stays denied', () async {
    final s = PersonnelPrivacySession(
      actor: 'actor',
      company: 'company',
      currentActor: () => 'actor',
      load: () async => sample(company: 'foreign'),
    );
    addTearDown(s.dispose);
    await expectLater(s.read(), throwsA(isA<PersonnelScopeChanged>()));
    expect(s.snapshot, isNull);
  });
  test(
    'viewer read and forbidden export do not share the export decision',
    () async {
      var calls = 0;
      final c = Completer<PersonnelPrivacySnapshot>();
      final s = PersonnelPrivacySession(
        actor: 'actor',
        company: 'company',
        currentActor: () => 'actor',
        load: () {
          calls++;
          return c.future;
        },
      );
      addTearDown(s.dispose);
      final read = s.read();
      final export = expectLater(s.read(forExport: true), throwsStateError);
      c.complete(sample(manage: false));
      expect(await read, hasLength(2));
      await export;
      expect(calls, 1);
    },
  );
  test('missing worker filter rejects only that caller', () async {
    final c = Completer<PersonnelPrivacySnapshot>();
    final s = PersonnelPrivacySession(
      actor: 'actor',
      company: 'company',
      currentActor: () => 'actor',
      load: () => c.future,
    );
    addTearDown(s.dispose);
    final wrong = expectLater(s.read(workerIds: {'foreign'}), throwsStateError);
    final valid = s.read(workerIds: {'one'});
    c.complete(sample());
    await wrong;
    expect((await valid).single['id'], 'one');
  });
  test('permission downgrade invalidates previously captured lease', () async {
    var manage = true;
    final s = PersonnelPrivacySession(
      actor: 'actor',
      company: 'company',
      currentActor: () => 'actor',
      load: () async => sample(manage: manage),
    );
    addTearDown(s.dispose);
    await s.read();
    final lease = s.epoch;
    manage = false;
    await s.read();
    expect(() => s.verify(lease), throwsA(isA<PersonnelScopeChanged>()));
    await expectLater(s.read(forExport: true), throwsStateError);
  });
  test('background late failure cannot clear a newer resumed proof', () async {
    final old = Completer<PersonnelPrivacySnapshot>();
    var calls = 0;
    final s = PersonnelPrivacySession(
      actor: 'actor',
      company: 'company',
      currentActor: () => 'actor',
      load: () {
        calls++;
        return calls == 1 ? old.future : Future.value(sample());
      },
    );
    addTearDown(s.dispose);
    final pending = expectLater(s.read(), throwsA(anything));
    s.didChangeAppLifecycleState(AppLifecycleState.paused);
    expect(s.snapshot, isNull);
    s.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await s.read();
    old.completeError(StateError('old read failed'));
    await pending;
    expect(s.snapshot, isNotNull);
    expect(s.snapshot!.company, 'company');
    expect(calls, 2);
  });
  for (final change in [
    'same SID new token',
    'same UID new SID',
    'expired session',
  ]) {
    test('$change never joins or accepts the prior pending proof', () async {
      String? token = 'sid-one-token-one';
      var calls = 0;
      final c = Completer<PersonnelPrivacySnapshot>();
      final s = PersonnelPrivacySession(
        actor: 'actor',
        company: 'company',
        currentActor: () => 'actor',
        currentSessionToken: () => token,
        load: () {
          calls++;
          return c.future;
        },
      );
      addTearDown(s.dispose);
      final old = expectLater(s.read(), throwsA(isA<PersonnelScopeChanged>()));
      token = change == 'expired session'
          ? null
          : change == 'same UID new SID'
          ? 'sid-two-token-two'
          : 'sid-one-token-two';
      await expectLater(s.read(), throwsA(isA<PersonnelScopeChanged>()));
      c.complete(sample());
      await old;
      expect(calls, 1);
      expect(s.snapshot, isNull);
      expect(s.revoked, isTrue);
    });
  }
  test(
    'verify rejects cached proof after same UID token replacement without another read',
    () async {
      String? token = 'first-token';
      final s = PersonnelPrivacySession(
        actor: 'actor',
        company: 'company',
        currentActor: () => 'actor',
        currentSessionToken: () => token,
        load: () async => sample(),
      );
      addTearDown(s.dispose);
      await s.read();
      final lease = s.epoch;
      token = 'new-token';
      expect(() => s.verify(lease), throwsA(isA<PersonnelScopeChanged>()));
    },
  );

  test(
    'same UID auth event with changed token immediately clears the old snapshot',
    () async {
      String? token = 'first-token';
      final events = StreamController<String?>.broadcast(sync: true);
      final s = PersonnelPrivacySession(
        actor: 'actor',
        company: 'company',
        currentActor: () => 'actor',
        currentSessionToken: () => token,
        actorChanges: events.stream,
        load: () async => sample(),
      );
      addTearDown(() async {
        s.dispose();
        await events.close();
      });
      s.start();
      await s.read();
      expect(s.snapshot, isNotNull);
      token = 'new-sid-token';
      events.add('actor');
      expect(s.snapshot, isNull);
      expect(s.revoked, isTrue);
    },
  );
}

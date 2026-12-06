import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/auth/main_secondary_entry_access165.dart';
import 'package:sk_works/features/auth/secondary_entry_access.dart';
import 'app_auth_mutation_gateway_test.dart' as f;

class ScopeFixture165 extends SecondaryEntryAccess {
  int preparations = 0, opens = 0;
  bool open = false;
  @override
  bool get requiredByServer => true;
  @override
  bool get isOpen => open;
  @override
  Future<void> prepare() async {
    preparations++;
    open = false;
  }

  @override
  Future<bool> unlock(String password) async =>
      throw StateError('must not forward password');
  @override
  Future<bool> unlockWithVerifiedMain165() async {
    opens++;
    return open = true;
  }

  @override
  void invalidate() {
    open = false;
    notifyListeners();
  }

  @override
  Future<void> close() async => invalidate();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late f.Wire w;
  late MainSecondaryEntryAccess165 access;
  late Map<String, dynamic> context;
  setUp(() async {
    w = f.Wire();
    await w.seed();
    context = {
      'protocol': 'sko-main-secondary-v1',
      'actor_id': f.actor,
      'session_id': f.sid,
      'uses_linked_main': false,
      'binding_required': false,
      'configured': true,
      'verified': true,
      'company_id': null,
      'sub_id': null,
      'expires_at': DateTime.now()
          .add(const Duration(minutes: 9))
          .toUtc()
          .toIso8601String(),
    };
    w.respond = (_) async => f.Wire.json(context);
    access = MainSecondaryEntryAccess165(w.client);
  });
  tearDown(() async {
    await access.close();
    await w.client.dispose();
  });
  test(
    'server verification opens main entry without another password request',
    () async {
      await access.prepare();
      expect(access.isOpen, true);
      expect(
        w.calls.where((r) => r.url.path.endsWith('/verify_secondary_password')),
        isEmpty,
      );
    },
  );
  test('another session context cannot open entry', () async {
    context['session_id'] = f.nextSid;
    await expectLater(access.prepare(), throwsStateError);
    expect(access.isOpen, false);
  });
  test('expired server verification cannot be cached', () async {
    context['expires_at'] = DateTime.now()
        .subtract(const Duration(seconds: 1))
        .toIso8601String();
    await expectLater(access.prepare(), throwsStateError);
    expect(access.isOpen, false);
  });
  test(
    'invalidation while server reply is pending cannot reopen entry',
    () async {
      final pending = Completer<void>();
      w.respond = (_) async {
        await pending.future;
        return f.Wire.json(context);
      };
      final operation = access.prepare();
      await w.sent(1);
      access.invalidate();
      pending.complete();
      await expectLater(operation, throwsStateError);
      expect(access.isOpen, false);
    },
  );
  test('server expiry hides an already open entry', () async {
    context['expires_at'] = DateTime.now()
        .add(const Duration(milliseconds: 150))
        .toIso8601String();
    await access.prepare();
    expect(access.isOpen, true);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(access.isOpen, false);
  });
  test(
    'background resume checks server again and refuses revoked verification',
    () async {
      await access.prepare();
      access.suspendForBackground();
      expect(access.isOpen, false);
      context['verified'] = false;
      context['expires_at'] = null;
      expect(await access.resumeAfterBackground(), false);
      expect(access.isOpen, false);
      expect(
        w.calls.where(
          (r) => r.url.path.endsWith('/secondary_session_context165'),
        ),
        hasLength(2),
      );
    },
  );
  test(
    'scope stays closed until central verification and uses no password forwarding',
    () async {
      await access.close();
      final scope = ScopeFixture165();
      access = MainSecondaryEntryAccess165(w.client, delegate: scope);
      context['verified'] = false;
      context['expires_at'] = null;
      await access.prepare();
      expect(scope.preparations, 0);
      expect(access.isOpen, false);
      w.respond = (r) async {
        if (r.url.path.endsWith('/verify_secondary_password')) {
          return f.Wire.json(true);
        }
        return f.Wire.json({
          ...context,
          'verified': true,
          'expires_at': DateTime.now()
              .add(const Duration(minutes: 9))
              .toUtc()
              .toIso8601String(),
        });
      };
      expect(await access.unlock('synthetic-main-secondary'), true);
      expect(scope.preparations, 1);
      expect(scope.opens, 1);
      scope.invalidate();
      expect(access.isOpen, false);
    },
  );
  test(
    'unbound support session requests main sign-in instead of secondary setup',
    () async {
      w.client.auth.currentUser!.appMetadata['sko_support_sub_id'] = f.other;
      context.addAll({
        'uses_linked_main': true,
        'binding_required': true,
        'configured': false,
        'verified': false,
      });
      await expectLater(access.prepare(), throwsStateError);
      expect(access.isOpen, false);
      expect(
        w.calls.where((r) => r.url.path.contains('set_secondary_password')),
        isEmpty,
      );
    },
  );
  test(
    'linked support labels the existing main password and opens cached scope',
    () async {
      w.client.auth.currentUser!.appMetadata['sko_support_sub_id'] = f.other;
      context.addAll({
        'uses_linked_main': true,
        'company_id': f.nextSid,
        'sub_id': f.other,
      });
      await access.prepare();
      expect(access.passwordLabel, '本IDの第2パスワード');
      expect(access.isOpen, true);
      expect(access.supportsDeviceBiometric, false);
    },
  );
}

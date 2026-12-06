import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_invite_sms.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';

void main() {
  const worker = InitialRegistrationEmployee(
    id: 'worker-only',
    name: 'Test Worker',
    phone: '09000000000',
    invited: false,
  );
  const result = EmployeeInviteResult(
    inviteId: '00000000-0000-4000-8000-000000000055',
    name: 'Test Worker',
    phone: '+819000000000',
    temporaryPassword: 'first-secret',
    qrPayload: 'qr',
  );
  test(
    'one worker generation and composer, cancel can reopen same secret',
    () async {
      final draft = EmployeeInviteSmsDraft(actor: 'actor', employee: worker);
      final generated = Completer<EmployeeInviteResult>();
      final composer = Completer<void>();
      var creates = 0, opens = 0;
      Future<EmployeeInviteResult> create(String id) {
        expect(id, worker.id);
        creates++;
        return generated.future;
      }

      Future<void> compose(String phone, String text) {
        opens++;
        expect(phone, result.phone);
        expect(text, contains(result.temporaryPassword));
        return composer.future;
      }

      final first = draft.open(
        actorMatches: () => true,
        create: create,
        compose: compose,
      );
      await draft.open(
        actorMatches: () => true,
        create: create,
        compose: compose,
      );
      expect(creates, 1);
      generated.complete(result);
      await Future<void>.delayed(Duration.zero);
      expect(opens, 1);
      await draft.open(
        actorMatches: () => true,
        create: create,
        compose: compose,
      );
      expect(opens, 1);
      composer.complete();
      await first;
      await draft.open(
        actorMatches: () => true,
        create: create,
        compose: compose,
      );
      expect(creates, 1);
      expect(opens, 2);
      expect(identical(draft.result, result), true);
    },
  );
  test(
    'actor change during generation prevents disclosure and composer',
    () async {
      final draft = EmployeeInviteSmsDraft(actor: 'actor', employee: worker);
      final pending = Completer<EmployeeInviteResult>();
      var actor = true;
      var opened = false;
      final run = draft.open(
        actorMatches: () => actor,
        create: (_) => pending.future,
        compose: (_, __) async {
          opened = true;
        },
      );
      actor = false;
      pending.complete(result);
      await run;
      expect(draft.result, isNull);
      expect(opened, false);
      expect(draft.opening, false);
    },
  );
  test('mismatched recipient fails closed and never opens composer', () async {
    final draft = EmployeeInviteSmsDraft(actor: 'actor', employee: worker);
    var opened = false;
    await expectLater(
      draft.open(
        actorMatches: () => true,
        create: (_) async => const EmployeeInviteResult(
          inviteId: 'x',
          name: 'Different worker',
          phone: '08000000000',
          temporaryPassword: 'secret',
          qrPayload: 'qr',
        ),
        compose: (_, __) async {
          opened = true;
        },
      ),
      throwsStateError,
    );
    expect(opened, false);
    expect(draft.result, isNull);
    expect(draft.opening, false);
  });
  test(
    'failed OS launch retains generated result for retry without reissuing',
    () async {
      final draft = EmployeeInviteSmsDraft(actor: 'actor', employee: worker);
      var creates = 0;
      Future<EmployeeInviteResult> create(String id) async {
        creates++;
        return result;
      }

      await expectLater(
        draft.open(
          actorMatches: () => true,
          create: create,
          compose: (_, __) async {
            throw StateError('cancel');
          },
        ),
        throwsStateError,
      );
      await draft.open(
        actorMatches: () => true,
        create: create,
        compose: (_, __) async {},
      );
      expect(creates, 1);
      expect(draft.result, same(result));
    },
  );
  test('wrong actor cannot generate or open a draft', () async {
    final draft = EmployeeInviteSmsDraft(actor: 'actor', employee: worker);
    var creates = 0, opens = 0;
    await draft.open(
      actorMatches: () => false,
      create: (_) async {
        creates++;
        return result;
      },
      compose: (_, __) async {
        opens++;
      },
    );
    expect(creates, 0);
    expect(opens, 0);
    expect(draft.result, isNull);
  });

  test(
    'SMS isolates password with blank lines and links directly to verified form',
    () {
      final text = employeeInviteSms(result);
      expect(text, isNot(contains(result.name)));
      expect(text, isNot(contains(result.phone)));
      expect(text, startsWith('first-secret\n\n\n'));
      expect(
        text.split('\n').where((line) => line.trim().isNotEmpty),
        hasLength(6),
      );
      expect(
        text,
        isNot(contains('初回ログインパスワード / First sign-in password\n\nfirst-secret')),
      );
      final links = RegExp(
        r'https://[^\s]+',
      ).allMatches(text).map((m) => Uri.parse(m.group(0)!)).toList();
      expect(links, hasLength(2));
      for (final uri in links) {
        expect(uri.host, 'skojapan.com');
        expect(uri.fragment, 'invite=${result.inviteId}');
        expect(uri.toString(), isNot(contains(result.temporaryPassword)));
        expect(uri.toString(), isNot(contains(result.phone)));
      }
      expect(links.map((u) => u.queryParameters['lang']), ['ja', 'en']);
    },
  );
  test(
    'invalid employee ID cannot create a generic or other invitation link',
    () {
      for (final code in [
        '',
        'not-an-id',
        'a' * 48,
        '00000000-0000-4000-8000-000000000055&code=evil',
      ]) {
        expect(
          () => employeeInvitationDeviceSelectionLink(code),
          throwsArgumentError,
        );
      }
    },
  );
}

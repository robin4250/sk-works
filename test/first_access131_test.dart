import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/auth/first_access_policy131.dart';
import 'package:sk_works/features/auth/invited_first_access_page131.dart';
import 'package:sk_works/features/auth/initial_or_returning_auth131.dart';
import 'package:sk_works/features/auth/secure_onboarding_pages.dart';
import 'package:sk_works/features/auth/secure_onboarding_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

const approval = 'abcdef0123456789abcdef0123456789abcdef0123456789';
const employee = 'SKO-B-Abcdefghijkm23';

class Repository extends Fake implements SecureOnboardingRepository {
  final calls = <String>[];
  bool fail = false;
  @override
  Future<void> prepareInvitationRegistration131({
    required String phone,
    required String password,
    required String code,
  }) async {
    calls.add('prepare:$code:$phone:$password');
    if (fail) throw StateError('server rejected');
  }
}

Widget host(Widget child) => MaterialApp(home: child);
Future<void> fill(WidgetTester tester, String code) async {
  await tester.enterText(find.byKey(const ValueKey('first-access-code')), code);
  await tester.enterText(
    find.byKey(const ValueKey('first-access-phone')),
    '09012345678',
  );
  await tester.enterText(
    find.byKey(const ValueKey('first-access-password')),
    'new-password',
  );
  await tester.ensureVisible(find.byKey(const ValueKey('first-access-submit')));
  await tester.tap(find.byKey(const ValueKey('first-access-submit')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  test(
    'credential extraction preserves bootstrap case and rejects referral UUID / ambiguous SMS',
    () {
      expect(
        classifyFirstAccess131(employee),
        FirstAccessCredential131.employee,
      );
      expect(extractFirstAccessCode131('コード\n\n$approval\n\nURL'), approval);
      expect(extractFirstAccessCode131('コード $employee'), employee);
      expect(
        classifyFirstAccess131('12345678-1234-4234-8234-123456789abc'),
        FirstAccessCredential131.unavailable,
      );
      expect(
        classifyFirstAccess131(
          extractFirstAccessCode131('$employee $approval'),
        ),
        FirstAccessCredential131.unavailable,
      );
    },
  );
  testWidgets(
    'registration prepares through the unified endpoint; remembers only success',
    (tester) async {
      final repo = Repository();
      var done = false;
      await tester.pumpWidget(
        host(
          InvitedFirstAccessPage131(
            repository: repo,
            onAuthenticated: () => done = true,
            onExistingUser: () {},
          ),
        ),
      );
      await fill(tester, approval);
      expect(repo.calls, ['prepare:$approval:09012345678:new-password']);
      expect(done, isTrue);
      expect(await FirstAccessPresentation131.completed(), isTrue);
    },
  );
  testWidgets('legacy employee code uses the same preparation endpoint', (
    tester,
  ) async {
    final repo = Repository();
    await tester.pumpWidget(
      host(
        InvitedFirstAccessPage131(
          repository: repo,
          onAuthenticated: () {},
          onExistingUser: () {},
        ),
      ),
    );
    await fill(tester, employee);
    expect(repo.calls, ['prepare:$employee:09012345678:new-password']);
  });
  testWidgets(
    'all 48-character invitation kinds share preparation without client-side permission grants',
    (tester) async {
      final repo = Repository();
      await tester.pumpWidget(
        host(
          InvitedFirstAccessPage131(
            repository: repo,
            onAuthenticated: () {},
            onExistingUser: () {},
          ),
        ),
      );
      await fill(tester, approval);
      expect(repo.calls, ['prepare:$approval:09012345678:new-password']);
    },
  );
  testWidgets('a guide UUID cannot dispatch registration preparation', (
    tester,
  ) async {
    final repo = Repository();
    await tester.pumpWidget(
      host(
        InvitedFirstAccessPage131(
          repository: repo,
          onAuthenticated: () => fail('must not authenticate'),
          onExistingUser: () {},
        ),
      ),
    );
    await fill(tester, '12345678-1234-4234-8234-123456789abc');
    expect(repo.calls, isEmpty);
    expect(await FirstAccessPresentation131.completed(), isFalse);
  });
  testWidgets('failed signup keeps first-access presentation', (tester) async {
    final repo = Repository()..fail = true;
    await tester.pumpWidget(
      host(
        InvitedFirstAccessPage131(
          repository: repo,
          onAuthenticated: () => fail('no'),
          onExistingUser: () {},
        ),
      ),
    );
    await fill(tester, approval);
    expect(await FirstAccessPresentation131.completed(), isFalse);
  });
  testWidgets(
    'returning and reinstall users can choose ordinary login; email remains available under other methods',
    (tester) async {
      await tester.pumpWidget(
        host(InitialOrReturningAuth131(onAuthenticated: () {})),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('first-access-code')), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('first-access-existing')),
      );
      await tester.tap(find.byKey(const ValueKey('first-access-existing')));
      await tester.pumpAndSettle();
      expect(find.byType(SecureAuthPage), findsOneWidget);
      expect(find.byKey(const ValueKey('login-method-email')), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('other-login-methods131')),
      );
      await tester.tap(find.byKey(const ValueKey('other-login-methods131')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('login-method-email')), findsOneWidget);
    },
  );
  testWidgets(
    'initial access fits narrow screens in English and preserves entered values',
    (tester) async {
      tester.view.physicalSize = const Size(320, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        host(
          InvitedFirstAccessPage131(
            onAuthenticated: () {},
            onExistingUser: () {},
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('first-access-phone')),
        '09012345678',
      );
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pumpWidget(
        host(
          InvitedFirstAccessPage131(
            onAuthenticated: () {},
            onExistingUser: () {},
          ),
        ),
      );
      expect(find.text('Paste code'), findsOneWidget);
      expect(find.text('09012345678'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

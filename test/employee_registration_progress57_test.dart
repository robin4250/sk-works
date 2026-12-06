import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/employee_initial_registration_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

const actor = '94000000-0000-0000-0000-000000000001';
const company = '93000000-0000-0000-0000-000000000001';
String wid(int n) => '95000000-0000-0000-0000-${n.toString().padLeft(12, '0')}';
Map<String, Object?> row(String state, {int id = 101}) => {
  'id': wid(id),
  'name': 'Fixture employee $id',
  'phone': '09000000000',
  'account_linked': state != 'not_invited',
  'worker_active': true,
  'has_active_membership': state == 'registered',
  'invitation_status': switch (state) {
    'registered' => 'approved',
    'awaiting_approval' => 'approval_pending',
    'in_progress' => 'profile_pending',
    _ => null,
  },
  'registration_state': state,
  'registration_basis': switch (state) {
    'registered' => 'approved_invitation',
    'awaiting_approval' => 'approval_pending',
    'in_progress' => 'invitation_in_progress',
    _ => 'not_invited',
  },
  'initial_registration_completed': state == 'registered',
  'initial_password_expired': false,
  'registration_details': {
    'contract_version': 1,
    'account_active': state == 'registered',
    'last_invitation_cancelled': false,
    'auth_activity_visible': false,
    'auth_last_sign_in_at': null,
  },
};
Map<String, Object?> envelope(List<Object?> values) => {
  'contract_version': 1,
  'company_id': company,
  'actor_id': actor,
  'progress_details_version': 1,
  'employee_register_access': 'edit',
  'employee_register_admin': true,
  'employees': values,
  'observed_at': '2026-11-21T00:00:00Z',
};
Map<String, Object?> session({
  String token = 'fixture-token',
  String user = actor,
}) => {
  'access_token': token,
  'refresh_token': 'fixture-refresh',
  'expires_at': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600,
  'expires_in': 3600,
  'token_type': 'bearer',
  'user': {
    'id': user,
    'aud': 'authenticated',
    'role': 'authenticated',
    'email': 'fixture@example.invalid',
    'app_metadata': {},
    'user_metadata': {},
    'created_at': '2026-01-01T00:00:00Z',
  },
};
http.Response response(http.Request r, Object data, [int status = 200]) =>
    http.Response(
      jsonEncode(data),
      status,
      headers: {'content-type': 'application/json'},
      request: r,
    );
Future<SupabaseClient> client(
  Future<http.Response> Function(http.Request) call,
) async {
  final c = SupabaseClient(
    'https://fixture.invalid',
    'synthetic-public',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient(call),
  );
  await c.auth.setInitialSession(jsonEncode(session()));
  return c;
}

void main() {
  test(
    'card envelope enforces read and clears edit after revoked response',
    () async {
      var access = 'edit';
      var denied = false;
      final c = await client(
        (r) async => denied
            ? response(r, {'code': '42501', 'message': 'denied'}, 403)
            : response(r, {
                ...envelope([row('not_invited')]),
                'employee_register_access': access,
                'employee_register_admin': false,
              }),
      );
      final repo = EmployeeInviteRepository.forTesting(c);
      await repo.loadRegisteredEmployees();
      expect(repo.registrationCanEdit, isTrue);
      expect(repo.registrationIsAdministrator, isFalse);
      access = 'read';
      await expectLater(repo.requireRegistrationEdit(), throwsStateError);
      expect(repo.registrationCanEdit, isFalse);
      denied = true;
      await expectLater(
        repo.loadRegisteredEmployees(),
        throwsA(isA<PostgrestException>()),
      );
      expect(repo.registrationCanEdit, isFalse);
      await c.dispose();
    },
  );
  test('partial or contradictory capability envelope fails closed', () async {
    for (final fields in [
      {'employee_register_access': 'read'},
      {'employee_register_access': 'read', 'employee_register_admin': true},
      {'employee_register_access': 'none', 'employee_register_admin': false},
    ]) {
      final c = await client(
        (r) async => response(r, {...envelope([]), ...fields}),
      );
      final repo = EmployeeInviteRepository.forTesting(c);
      await expectLater(repo.loadRegisteredEmployees(), throwsFormatException);
      expect(repo.registrationCanEdit, isFalse);
      await c.dispose();
    }
  });
  testWidgets('read-only registration omits add and URL configuration', (
    tester,
  ) async {
    final repo = WidgetRegistrationRepository(
      () => const [],
      editable: false,
      administrator: false,
    );
    await tester.pumpWidget(
      MaterialApp(home: EmployeeInitialRegistrationPage(repository: repo)),
    );
    await tester.pumpAndSettle();
    expect(find.text('従業員を追加'), findsNothing);
    expect(find.text('TestFlight誘導URL'), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });
  testWidgets(
    'selected company mismatch does not expose registration actions',
    (tester) async {
      final repo = WidgetRegistrationRepository(() => const []);
      await tester.pumpWidget(
        MaterialApp(
          home: EmployeeInitialRegistrationPage(
            repository: repo,
            companyId: wid(1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('従業員を追加'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    },
  );
  test(
    'company mismatch after context read clears registration capability',
    () async {
      final c = await client(
        (r) async => response(
          r,
          r.url.path.endsWith('/employee_registration_context61')
              ? envelope([])
              : {
                  ...envelope([row('registered')]),
                  'company_id': wid(999),
                },
        ),
      );
      final repository = EmployeeInviteRepository.forTesting(c);
      await expectLater(
        repository.loadRegisteredEmployees(),
        throwsFormatException,
      );
      expect(repository.registrationCanEdit, false);
      expect(repository.registrationIsAdministrator, false);
      expect(repository.registrationCompanyId, isNull);
      await c.dispose();
    },
  );

  test('one batch serves many employees and overlapping readers', () async {
    var calls = 0;
    final gate = Completer<void>();
    final c = await client((r) async {
      if (r.url.path.endsWith('/employee_registration_context61')) {
        return response(r, envelope([]));
      }
      calls++;
      expect(r.url.path, endsWith('/employee_registration_progress76'));
      expect(jsonDecode(r.body)['p_company_id'], company);
      expect(r.headers['Authorization'], 'Bearer fixture-token');
      await gate.future;
      return response(
        r,
        envelope([for (var n = 1; n <= 80; n++) row('in_progress', id: n)]),
      );
    });
    final repo = EmployeeInviteRepository.forTesting(c);
    final first = repo.loadRegisteredEmployees(),
        second = repo.loadRegisteredEmployees();
    gate.complete();
    final values = await Future.wait([first, second]);
    expect(calls, 1);
    expect(values.first.length, 80);
    expect(
      values.first.every(
        (e) => e.progress == EmployeeRegistrationProgress.inProgress,
      ),
      isTrue,
    );
    await c.dispose();
  });
  test('Auth linked does not imply formal registration', () {
    final linked = EmployeeRegistrationProgressRow.fromJson(row('in_progress'));
    expect(linked.accountLinked, isTrue);
    expect(linked.progress, EmployeeRegistrationProgress.inProgress);
    expect(
      () => EmployeeRegistrationProgressRow.fromJson({
        ...row('registered'),
        'has_active_membership': false,
      }),
      throwsFormatException,
    );
  });
  test('legacy endpoint alone leaves completion unverified', () async {
    var calls = 0;
    final c = await client((r) async {
      calls++;
      if (r.url.path.endsWith('/employee_registration_context61')) {
        return response(r, {'code': 'PGRST202', 'message': 'missing'}, 404);
      }
      return response(r, [
        {
          'id': wid(101),
          'name': 'Existing linked',
          'phone': '09000000000',
          'user_id': actor,
        },
      ]);
    });
    final values = await EmployeeInviteRepository.forTesting(c)
        .loadRegisteredEmployees();
    expect(calls, 2);
    expect(values.single.invited, isTrue);
    expect(values.single.progress, EmployeeRegistrationProgress.unverified);
    await c.dispose();
  });
  test('permission revocation never falls back', () async {
    var calls = 0;
    final c = await client((r) async {
      calls++;
      return response(r, {'code': '42501', 'message': 'denied'}, 403);
    });
    await expectLater(
      EmployeeInviteRepository.forTesting(c).loadRegisteredEmployees(),
      throwsA(isA<PostgrestException>()),
    );
    expect(calls, 1);
    await c.dispose();
  });
  test(
    'duplicate rows wrong actor and inconsistent completion fail closed',
    () async {
      for (final raw in [
        envelope([row('registered'), row('registered')]),
        {
          ...envelope([row('registered')]),
          'actor_id': 'foreign',
        },
        envelope([
          {...row('registered'), 'initial_registration_completed': false},
        ]),
      ]) {
        final c = await client((r) async => response(r, raw));
        await expectLater(
          EmployeeInviteRepository.forTesting(c).loadRegisteredEmployees(),
          throwsFormatException,
        );
        await c.dispose();
      }
    },
  );
  test('late old-session response is discarded', () async {
    final gate = Completer<void>();
    final c = await client((r) async {
      await gate.future;
      return response(r, envelope([row('registered')]));
    });
    final pending = EmployeeInviteRepository.forTesting(c)
        .loadRegisteredEmployees();
    await c.auth.setInitialSession(
      jsonEncode(
        session(
          token: 'other-token',
          user: '94000000-0000-0000-0000-000000000002',
        ),
      ),
    );
    gate.complete();
    await expectLater(pending, throwsStateError);
    await c.dispose();
  });
  for (final state in [
    'not_invited',
    'in_progress',
    'awaiting_approval',
    'registered',
  ]) {
    testWidgets('list shows $state independently of Auth-link icon', (
      tester,
    ) async {
      final repo = WidgetRegistrationRepository(() => [employee(state)]);
      await tester.pumpWidget(
        MaterialApp(home: EmployeeInitialRegistrationPage(repository: repo)),
      );
      await tester.pumpAndSettle();
      final target = find.byKey(ValueKey('employee-registration-${wid(101)}'));
      await tester.scrollUntilVisible(
        target,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final tile = tester.widget<ListTile>(target);
      final label = switch (state) {
        'not_invited' => '未招待',
        'in_progress' => '登録途中',
        'awaiting_approval' => '承認待ち',
        _ => '本登録済み',
      };
      expect((tile.subtitle as Text).data, contains(label));
      expect(
        ((tile.leading as CircleAvatar).child as Icon).icon ==
            Icons.verified_user_outlined,
        state == 'registered',
      );
    });
  }
  testWidgets(
    'refresh replaces progress with latest approval state and correct count',
    (tester) async {
      var state = 'in_progress';
      var lists = 0;
      final repo = WidgetRegistrationRepository(() {
        lists++;
        return [employee(state)];
      });
      await tester.pumpWidget(
        MaterialApp(home: EmployeeInitialRegistrationPage(repository: repo)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('本登録済み 0人'), findsOneWidget);
      state = 'registered';
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(lists, 2);
      expect(find.textContaining('本登録済み 1人'), findsOneWidget);
    },
  );
  testWidgets('English registration states are translated', (tester) async {
    final before = SkoLanguageController.pack.value;
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    addTearDown(() => SkoLanguageController.pack.value = before);
    await tester.pumpWidget(
      MaterialApp(
        home: EmployeeInitialRegistrationPage(
          repository: WidgetRegistrationRepository(
            () => [employee('awaiting_approval')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final target = find.byKey(ValueKey('employee-registration-${wid(101)}'));
    await tester.scrollUntilVisible(
      target,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      (tester.widget<ListTile>(target).subtitle as Text).data,
      contains('Awaiting approval'),
    );
  });
  testWidgets('resume refreshes one shared list without polling', (
    tester,
  ) async {
    var calls = 0;
    var state = 'in_progress';
    final repo = WidgetRegistrationRepository(() {
      calls++;
      return [employee(state)];
    });
    await tester.pumpWidget(
      MaterialApp(home: EmployeeInitialRegistrationPage(repository: repo)),
    );
    await tester.pumpAndSettle();
    state = 'awaiting_approval';
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.textContaining('承認待ち 1人'), findsOneWidget);
  });
  testWidgets(
    'sign-out clears displayed completion and does not fetch another list',
    (tester) async {
      var calls = 0;
      final repo = SwitchingWidgetRegistrationRepository(() {
        calls++;
        return [employee('registered')];
      });
      await tester.pumpWidget(
        MaterialApp(home: EmployeeInitialRegistrationPage(repository: repo)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('本登録済み 1人'), findsOneWidget);
      repo.activeActor = null;
      repo.activeSession = 'signed-out';
      repo.events.add(const AuthState(AuthChangeEvent.signedOut, null));
      await tester.pumpAndSettle();
      expect(find.textContaining('本登録済み 1人'), findsNothing);
      expect(calls, 1);
      await tester.pumpWidget(const SizedBox());
      await repo.events.close();
    },
  );
  testWidgets('large phone text keeps registration state accessible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = WidgetRegistrationRepository(() => [employee('not_invited')]);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.6),
          ),
          child: child!,
        ),
        home: EmployeeInitialRegistrationPage(repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    final target = find.byKey(ValueKey('employee-registration-${wid(101)}'));
    await tester.scrollUntilVisible(
      target,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      (tester.widget<ListTile>(target).subtitle as Text).data,
      contains('未招待'),
    );
    expect(tester.takeException(), isNull);
  });
}

InitialRegistrationEmployee employee(String state) {
  final value = EmployeeRegistrationProgressRow.fromJson(row(state));
  return InitialRegistrationEmployee(
    id: value.id,
    name: value.name,
    phone: value.phone,
    invited: value.accountLinked,
    progress: value.progress,
    registrationBasis: value.basis,
  );
}

class WidgetRegistrationRepository implements EmployeeInviteRepository {
  WidgetRegistrationRepository(
    this.read, {
    this.editable = true,
    this.administrator = true,
  });
  final bool editable, administrator;
  final FutureOr<List<InitialRegistrationEmployee>> Function() read;
  @override
  bool get registrationCanEdit => editable;
  @override
  bool get registrationIsAdministrator => administrator;
  @override
  String? get registrationCompanyId => company;
  @override
  String? get actorId => actor;
  @override
  String get sessionKey => 'widget-actor-session';
  @override
  Stream<AuthState> get authChanges => const Stream.empty();
  @override
  Future<List<InitialRegistrationEmployee>> loadRegisteredEmployees() async =>
      await read();
  @override
  Future<String> loadTestFlightUrl() async => '';
  @override
  void clearRegistrationSecrets() {}
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    'Unexpected widget test operation: ${invocation.memberName}',
  );
}

class SwitchingWidgetRegistrationRepository
    extends WidgetRegistrationRepository {
  SwitchingWidgetRegistrationRepository(super.read);
  String? activeActor = actor;
  String activeSession = 'widget-actor-session';
  final events = StreamController<AuthState>.broadcast();
  @override
  String? get actorId => activeActor;
  @override
  String get sessionKey => activeSession;
  @override
  Stream<AuthState> get authChanges => events.stream;
}

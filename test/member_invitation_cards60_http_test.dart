import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/employee_invite_page.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/member_card_permission.dart';

const actor = '82000000-0000-0000-0000-000000000001';
const company = '82000000-0000-0000-0000-000000000003';
const invite = '82000000-0000-0000-0000-000000000004';
const keys = ['company_tax_rates', 'payroll_settings', 'payroll_adjustments'];
Map<String, dynamic> options() => {
  'contract_version': 2,
  'company_id': company,
  'cards': keys,
};
Map<String, dynamic> session(String sid) {
  String p(Object v) =>
      base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
  return {
    'access_token':
        '${p({'alg': 'HS256'})}.${p({'sub': actor, 'session_id': sid, 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.synthetic',
    'refresh_token': 'synthetic-$sid',
    'expires_in': 3600,
    'token_type': 'bearer',
    'user': {
      'id': actor,
      'aud': 'authenticated',
      'created_at': '2026-11-20T00:00:00Z',
      'app_metadata': {},
      'user_metadata': {},
    },
  };
}

class UnconfirmedInvitationRepository extends EmployeeInviteRepository {
  UnconfirmedInvitationRepository(super.client)
    : super.forTesting();
  int creationCalls = 0;
  @override
  Future<EmployeeInviteResult> createInvite({
    required String name,
    required String phone,
    String requestedRole = 'viewer',
    MemberInvitationCardOptions? memberCardOptions,
    Map<String, MemberCardAccess>? memberCards,
    bool requestedApprovalAssignee = false,
    String? replaceApprovalAssigneeUserId,
  }) async {
    creationCalls++;
    throw const MemberInvitationOutcomeUnconfirmed();
  }
}

void main() {
  late SupabaseClient client;
  late EmployeeInviteRepository repo;
  late List<http.Request> requests;
  Object? optionReply;
  int optionStatus = 200, edgeStatus = 200;
  bool includeReceipt = true;
  Map<String, dynamic>? receiptChanges;
  Completer<void>? optionWait, edgeWait;
  Map<String, dynamic>? posted;
  setUp(() async {
    requests = [];
    optionReply = options();
    optionStatus = 200;
    edgeStatus = 200;
    includeReceipt = true;
    receiptChanges = null;
    optionWait = null;
    edgeWait = null;
    posted = null;
    client = SupabaseClient(
      'https://invitation.synthetic.invalid',
      'synthetic-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        if (r.url.path.startsWith('/auth/')) {
          return http.Response(
            '{}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        requests.add(r);
        Object? reply;
        int status;
        if (r.url.path == '/rest/v1/rpc/member_invitation_card_options') {
          if (optionWait != null) await optionWait!.future;
          reply = optionReply;
          status = optionStatus;
        } else if (r.url.path == '/rest/v1/rpc/employee_registration_context61') {
          reply = {'contract_version': 1, 'company_id': company, 'actor_id': actor, 'employee_register_access': 'edit', 'employee_register_admin': false};
          status = 200;
        } else if (r.url.path == '/rest/v1/rpc/employee_registration_progress61' || r.url.path == '/rest/v1/rpc/initial_registration_progress_rows') {
          reply = {
            'contract_version': 1,
            'company_id': company,
            'actor_id': actor,
            'employees': [],
            'observed_at': '2026-11-21T00:00:00Z',
            'employee_register_access': 'edit',
            'employee_register_admin': false,
          };
          status = 200;
        } else if (r.url.path == '/rest/v1/rpc/employee_invitation_code131') {
          expect(jsonDecode(r.body), {'p_invitation_id': invite});
          reply = {'id': invite, 'code': 'a' * 48};
          status = 200;
        } else {
          expect(r.url.path, '/functions/v1/create-employee-invite');
          posted = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
          if (edgeWait != null) await edgeWait!.future;
          reply = {
            'inviteId': invite,
            'name': 'Fixture',
            'phone': '09000000000',
            'temporaryPassword': 'initial-test-only',
            'qrPayload': 'synthetic-invitation',
            if (includeReceipt && !posted!.containsKey('memberCards'))
              'ordinaryReceipt': {
                'contract_version': 1,
                'company_id': company,
                'worker_id': '40000000-0000-0000-0000-000000000001',
                'invitation_id': invite,
                'requested_role': 'viewer',
              },
            if (includeReceipt && posted!.containsKey('memberCards'))
              'memberCardReceipt': {
                'contract_version': 2,
                'company_id': company,
                'requested_role': posted!['requestedRole'],
                'cards': posted!['memberCards'],
                'invitation_id': invite,
                ...?receiptChanges,
              },
          };
          status = edgeStatus;
        }
        return http.Response(
          jsonEncode(reply),
          status,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.setInitialSession(jsonEncode(session('sid-a')));
    repo = EmployeeInviteRepository.forTesting(client);
  });
  tearDown(() async => client.dispose());
  Future<EmployeeInviteResult> create(
    MemberInvitationCardOptions? snapshot, {
    String role = 'reader',
    Map<String, MemberCardAccess>? cards,
  }) => repo.createInvite(
    name: 'Fixture',
    phone: '09000000000',
    requestedRole: role,
    memberCardOptions: snapshot,
    memberCards:
        cards ??
        (snapshot == null
            ? null
            : {for (final k in snapshot.cardKeys) k: MemberCardAccess.none}),
  );
  test(
    'malformed or unknown option contracts reject before invitation',
    () async {
      for (final bad in [
        null,
        {},
        {...options(), 'contract_version': 1},
        {...options(), 'company_id': 'other'},
        {...options(), 'cards': []},
        {
          ...options(),
          'cards': ['company_tax_rates', 'company_tax_rates'],
        },
        {
          ...options(),
          'cards': ['unsupported'],
        },
        {
          ...options(),
          'cards': [true],
        },
      ]) {
        optionReply = bad;
        await expectLater(
          repo.loadMemberInvitationCardOptions(),
          throwsStateError,
        );
      }
      expect(requests.every((r) => r.url.path.startsWith('/rest/')), isTrue);
    },
  );
  test('options are immutable and bound to captured authorization', () async {
    final bearer = client.auth.currentSession!.accessToken;
    final snapshot = await repo.loadMemberInvitationCardOptions();
    expect(snapshot.companyId, company);
    expect(snapshot.cardKeys.toList(), keys);
    expect(() => snapshot.cardKeys.add('other'), throwsUnsupportedError);
    expect(requests.single.headers['Authorization'], 'Bearer $bearer');
  });
  for (final role in ['reader', 'manager']) {
    test(
      '$role sends exact company/cards and validates atomic receipt',
      () async {
        final snapshot = await repo.loadMemberInvitationCardOptions();
        final result = await create(
          snapshot,
          role: role,
          cards: {
            keys[0]: MemberCardAccess.read,
            keys[1]: MemberCardAccess.edit,
            keys[2]: MemberCardAccess.none,
          },
        );
        expect(result.inviteId, invite);
        expect(posted!['requestedRole'], role);
        expect(posted!['memberCardsCompanyId'], company);
        expect(posted!['memberCards'], {
          keys[0]: 'read',
          keys[1]: 'edit',
          keys[2]: 'none',
        });
        expect(posted!['requestedApprovalAssignee'], false);
        expect(requests.length, 3);
      },
    );
  }
  test(
    'ordinary employee remains legacy viewer role without card payload',
    () async {
      final result = await create(null, role: 'viewer');
      expect(result.inviteId, invite);
      expect(posted!.containsKey('memberCards'), false);
      expect(posted!.containsKey('memberCardsCompanyId'), false);
    },
  );
  test('ordinary missing atomic receipt is uncertain without retry', () async {
    includeReceipt = false;
    await expectLater(
      create(null, role: 'viewer'),
      throwsA(isA<MemberInvitationOutcomeUnconfirmed>()),
    );
    expect(
      requests
          .where((r) => r.url.path.endsWith('/create-employee-invite'))
          .length,
      1,
    );
  });
  test(
    'missing, partial, unknown or misplaced card grants never invoke Edge',
    () async {
      final snapshot = await repo.loadMemberInvitationCardOptions();
      await expectLater(create(null), throwsStateError);
      await expectLater(
        create(snapshot, cards: {keys[0]: MemberCardAccess.edit}),
        throwsStateError,
      );
      await expectLater(
        create(
          snapshot,
          cards: {
            for (final k in keys) k: MemberCardAccess.none,
            'permissions': MemberCardAccess.edit,
          },
        ),
        throwsStateError,
      );
      await expectLater(create(snapshot, role: 'viewer'), throwsStateError);
      await expectLater(create(snapshot, role: 'owner'), throwsStateError);
      expect(requests.length, 1);
    },
  );
  test('changed session rejects old card options before invitation', () async {
    final snapshot = await repo.loadMemberInvitationCardOptions();
    await client.auth.setInitialSession(jsonEncode(session('sid-b')));
    await expectLater(create(snapshot), throwsStateError);
    expect(requests.length, 1);
  });
  test('late options from a previous session are discarded', () async {
    optionWait = Completer<void>();
    final pending = repo.loadMemberInvitationCardOptions();
    await Future<void>.delayed(Duration.zero);
    await client.auth.setInitialSession(jsonEncode(session('sid-b')));
    final assertion = expectLater(pending, throwsStateError);
    optionWait!.complete();
    await assertion;
  });
  test(
    'missing or wrong receipt stops success without automatic retry',
    () async {
      final snapshot = await repo.loadMemberInvitationCardOptions();
      for (final change in [
        null,
        {'company_id': actor},
        {'requested_role': 'manager'},
        {'invitation_id': actor},
        {
          'cards': {keys[0]: 'edit'},
        },
      ]) {
        includeReceipt = change != null;
        receiptChanges = change;
        await expectLater(
          create(snapshot),
          throwsA(isA<MemberInvitationOutcomeUnconfirmed>()),
        );
      }
      expect(requests.length, 6);
    },
  );
  test('server error yields uncertain outcome and no hidden retries', () async {
    final snapshot = await repo.loadMemberInvitationCardOptions();
    edgeStatus = 500;
    await expectLater(
      create(snapshot),
      throwsA(isA<MemberInvitationOutcomeUnconfirmed>()),
    );
    expect(requests.length, 2);
  });
  test(
    'session change while creating never exposes returned initial password',
    () async {
      final snapshot = await repo.loadMemberInvitationCardOptions();
      edgeWait = Completer<void>();
      final pending = create(snapshot);
      await Future<void>.delayed(Duration.zero);
      await client.auth.setInitialSession(jsonEncode(session('sid-b')));
      final assertion = expectLater(pending, throwsStateError);
      edgeWait!.complete();
      await assertion;
      expect(requests.length, 2);
    },
  );
  testWidgets(
    'viewer selects only advertised cards without approver controls',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(home: EmployeeInvitePage.viewer(repository: repo)),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(DropdownButtonFormField<MemberCardAccess>),
        findsNWidgets(3),
      );
      expect(find.text('承認担当者にする'), findsNothing);
      expect(find.text('会社データ'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'sub-admin checkbox reveals card choices and unsupported approval stays hidden',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EmployeeInvitePage(
            canAssignManagementRole: true,
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(DropdownButtonFormField<MemberCardAccess>),
        findsNothing,
      );
      await tester.tap(find.text('サブ管理者にする'));
      await tester.pumpAndSettle();
      expect(
        find.byType(DropdownButtonFormField<MemberCardAccess>),
        findsAtLeastNWidgets(1),
      );
      await tester.scrollUntilVisible(
        find.text('給与調整'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('給与調整'), findsOneWidget);
      expect(find.text('承認担当者にする'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('uncertain invitation result blocks a second creation', (
    tester,
  ) async {
    final unconfirmed = UnconfirmedInvitationRepository(client);
    await tester.pumpWidget(
      MaterialApp(home: EmployeeInvitePage.viewer(repository: unconfirmed)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Fixture');
    await tester.enterText(find.byType(TextField).at(1), '09000000000');
    await tester.scrollUntilVisible(
      find.text('閲覧者を登録'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('閲覧者を登録'));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('招待の作成結果を確認できません。従業員一覧で招待状態を確認してください。'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '閲覧者を登録'),
    );
    expect(button.onPressed, isNull);
    expect(unconfirmed.creationCalls, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'switching session clears invitation choices and disables creation',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: EmployeeInvitePage.viewer(repository: repo)),
      );
      await tester.pumpAndSettle();
      await client.auth.setInitialSession(jsonEncode(session('sid-b')));
      await tester.pumpAndSettle();
      expect(
        find.byType(DropdownButtonFormField<MemberCardAccess>),
        findsNothing,
      );
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, '閲覧者を登録'),
      );
      expect(button.onPressed, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

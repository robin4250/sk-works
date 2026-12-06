import 'package:sk_works/features/expenses/expense_management_page.dart';
import 'package:sk_works/features/expenses/expense_management_repository.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/member_card_permission.dart';
import 'package:sk_works/features/support/issued_support_repository147.dart';
import 'package:sk_works/features/support/support_extra_permissions170.dart';
import 'package:sk_works/features/expenses/support_expense_read_repository170.dart';
import 'package:sk_works/features/expenses/expense_claim.dart';
import 'package:sk_works/features/expenses/expense_claims_page.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/home/home_viewer_policy71.dart';
import 'app_auth_mutation_gateway_test.dart' as fixture;

const cid = '60000000-0000-0000-0000-000000000006';
Map<String, dynamic> context170() => {
  'protocol': 'sko-support-extras-v170',
  'actor_id': fixture.actor,
  'session_id': fixture.sid,
  'company_id': cid,
  'company_name': 'Synthetic company',
  'sub_id': fixture.other,
  'addons': {'expense_claims': true, 'document_warehouse': true},
};
Future<void> seed170(fixture.Wire wire) async {
  final data = fixture.session();
  (data['user'] as Map)['app_metadata'] = {'sko_support_sub_id': fixture.other};
  final parts = (data['access_token'] as String).split('.');
  final claims =
      jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
          as Map;
  claims['role'] = 'authenticated';
  parts[1] = base64Url
      .encode(utf8.encode(jsonEncode(claims)))
      .replaceAll('=', '');
  data['access_token'] = parts.join('.');
  await wire.client.auth.setInitialSession(jsonEncode(data));
  await Future<void>.delayed(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('support add-on context binds account, session, company and sub ID', () {
    expect(
      supportExtraContext170(
        context170(),
        actor: fixture.actor,
        company: cid,
        sub: fixture.other,
        session: fixture.sid,
      )['expense_claims'],
      isTrue,
    );
    for (final changed in ['actor_id', 'session_id', 'company_id', 'sub_id']) {
      expect(
        () => supportExtraContext170(
          {...context170(), changed: 'wrong'},
          actor: fixture.actor,
          company: cid,
          sub: fixture.other,
          session: fixture.sid,
        ),
        throwsFormatException,
      );
    }
    expect(
      () => supportExtraContext170(
        {
          ...context170(),
          'addons': {'expense_claims': 'read', 'document_warehouse': true},
        },
        actor: fixture.actor,
        company: cid,
        sub: fixture.other,
        session: fixture.sid,
      ),
      throwsFormatException,
    );
  });
  test('support expense menu requires its explicit read flag', () {
    const hidden = HomeIdentity(
      role: 'viewer',
      companyName: 'Synthetic',
      displayName: 'Reader',
      supportSubAccount: true,
    );
    const shown = HomeIdentity(
      role: 'viewer',
      companyName: 'Synthetic',
      displayName: 'Reader',
      supportSubAccount: true,
      permissions: {'can_view_card_expense_claims': true},
    );
    expect(viewerHomeActionVisible(hidden, 'expense_claims'), isFalse);
    expect(viewerHomeActionVisible(shown, 'expense_claims'), isTrue);
    expect(viewerHomeActionVisible(shown, 'daily_report'), isFalse);
    expect(
      viewerHomeActionVisible(
        const HomeIdentity(
          role: 'worker',
          companyName: 'Synthetic',
          displayName: 'Worker',
        ),
        'expense_claims',
      ),
      isTrue,
    );
  });
  test(
    'expense and warehouse cannot request editing or replace the core card contract',
    () async {
      final wire = fixture.Wire();
      addTearDown(wire.client.dispose);
      await seed170(wire);
      final repo = SupportIssuerRepository147(wire.client, cid);
      for (final addon in supportReadAddonKeys170) {
        expect(
          () => repo.createSelected('Synthetic adviser', {
            'trade_documents': MemberCardAccess.read,
            addon: MemberCardAccess.edit,
          }),
          throwsFormatException,
        );
      }
      expect(
        () => repo.createSelected('Synthetic adviser', {
          'expense_claims': MemberCardAccess.read,
        }),
        throwsFormatException,
      );
      expect(wire.calls, isEmpty);
      wire.respond = (_) async => fixture.Wire.json({
        'protocol': 'sko-support-issued-v1',
        'actor_id': fixture.actor,
        'company_id': cid,
        'sub_id': fixture.other,
        'issued_name': 'Synthetic adviser',
        'invite_url':
            'https://app.skojapan.com/#/support-invite?token=${'a' * 64}',
        'expires_at': DateTime.now()
            .add(const Duration(days: 1))
            .toUtc()
            .toIso8601String(),
        'access_effective': false,
      });
      await repo.createSelected('Synthetic adviser', {
        'trade_documents': MemberCardAccess.read,
        'employee_resources': MemberCardAccess.read,
        'expense_claims': MemberCardAccess.read,
        'document_warehouse': MemberCardAccess.read,
      });
      final call = wire.calls.singleWhere(
        (r) => r.url.path.endsWith('/issue_support_sub170'),
      );
      final body = jsonDecode(call.body) as Map;
      expect(body['p_cards'], {
        'trade_documents': 'read',
        'employee_resources': 'read',
      });
      expect(body['p_addons'], {
        'expense_claims': 'read',
        'document_warehouse': 'read',
      });
      expect(body.containsKey('p_profile'), isFalse);
    },
  );
  test(
    'expense repository only sends bound read RPCs and rejects write responses',
    () async {
      final wire = fixture.Wire();
      addTearDown(wire.client.dispose);
      await seed170(wire);
      final repo = SupportExpenseReadRepository170(wire.client, companyId: cid);
      var writable = false;
      wire.respond = (_) async => fixture.Wire.json({
        ...context170(),
        'can_review': writable,
        'can_configure': false,
        'can_settle': false,
        'settings_revision': 0,
        'claims': [],
        'approver_ids': [],
        'candidates': [],
        'destinations': [],
      });
      expect((await repo.companies()).single['company_id'], cid);
      final value = await repo.load(cid, DateTime(2026, 12));
      expect(value.canReview, isFalse);
      expect(value.claims.entries, isEmpty);
      await expectLater(repo.configure(cid, [], 0), throwsStateError);
      await expectLater(
        repo.execute(
          ExpenseReviewCommand.create(
            fixture.actor,
            cid,
            'synthetic',
            1,
            'approve',
            null,
          ),
        ),
        throwsStateError,
      );
      await expectLater(
        repo.load(fixture.other, DateTime(2026, 12)),
        throwsStateError,
      );
      expect(
        wire.calls.every(
          (r) =>
              r.url.path.endsWith('/support_extra_context170') ||
              r.url.path.endsWith('/support_expense_workspace170'),
        ),
        isTrue,
      );
      writable = true;
      await expectLater(repo.load(cid, DateTime(2026, 12)), throwsStateError);
    },
  );
  testWidgets(
    'management read-only host loads claims without exposing mutation actions',
    (tester) async {
      final access = ReadFixture170();
      await tester.pumpWidget(
        MaterialApp(
          home: ExpenseManagementPage(access: access, readOnly: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('経費申請一覧（閲覧のみ）'), findsOneWidget);
      expect(find.widgetWithText(TextButton, '承認'), findsNothing);
      await tester.ensureVisible(find.widgetWithText(OutlinedButton, '詳細'));
      await tester.tap(find.widgetWithText(OutlinedButton, '詳細'));
      await tester.pumpAndSettle();
      expect(find.text('経費申請の詳細'), findsOneWidget);
      expect(find.text('編集'), findsNothing);
      expect(access.writes, 0);
    },
  );
  testWidgets(
    'read-only expense list hides approval actions and retains applicant reading',
    (tester) async {
      final claim = ExpenseClaim(
        id: 'synthetic-claim',
        companyId: cid,
        applicantId: fixture.actor,
        applicantName: 'Synthetic worker',
        incurredOn: DateTime(2026, 12, 1),
        submittedAt: DateTime(2026, 12, 2),
        description: 'Synthetic expense',
        amountYen: 100,
        approval: ExpenseApproval.pending,
        allocation: ExpenseAllocation(ExpenseCategory.unallocated),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ExpenseClaimsPage(
            claims: ExpenseClaims(companyId: cid, claims: [claim]),
            readOnly: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('経費申請一覧（閲覧のみ）'), findsOneWidget);
      expect(find.widgetWithText(TextButton, '承認'), findsNothing);
      expect(find.widgetWithText(TextButton, '却下'), findsNothing);
      expect(find.widgetWithText(OutlinedButton, '振り分け'), findsNothing);
      await tester.ensureVisible(find.text('Synthetic worker'));
      await tester.tap(find.text('Synthetic worker'));
      await tester.pumpAndSettle();
      expect(find.text('経費申請一覧（閲覧のみ）'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class ReadFixture170 implements ExpenseManagementAccess {
  int writes = 0;
  @override
  String? get actor => fixture.actor;
  @override
  Future<List<Map<String, dynamic>>> companies() async => [
    {'company_id': cid, 'company_name': 'Synthetic'},
  ];
  @override
  Future<ExpenseReviewCommand?> pending(String company) async => null;
  @override
  Future<void> execute(ExpenseReviewCommand command) async {
    writes++;
    throw StateError('No mutation');
  }

  @override
  Future<void> configure(
    String company,
    List<String> users,
    int revision,
  ) async {
    writes++;
    throw StateError('No mutation');
  }

  @override
  Future<ExpenseReviewWorkspace> load(String company, DateTime month) async =>
      ExpenseReviewWorkspace(
        {
          'company_id': cid,
          'can_review': false,
          'can_configure': false,
          'can_settle': false,
          'review_flow_enabled': true,
          'settings_revision': 0,
          'approver_ids': [],
          'candidates': [],
          'destinations': [],
          'claims': [
            {
              'id': 'synthetic',
              'company_id': cid,
              'incurred_on':
                  '${month.year}-${month.month.toString().padLeft(2, '0')}-01',
              'submitted_at': '2026-01-01T00:00:00Z',
              'created_by': fixture.actor,
              'applicant_id': fixture.actor,
              'applicant_name': 'Synthetic worker',
              'description': 'Synthetic expense',
              'amount_yen': 100,
              'approval': 'pending',
              'revision': 1,
              'allocation': 'unallocated',
            },
          ],
        },
        company,
        month,
      );
}

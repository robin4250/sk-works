import 'dart:async';
import 'package:sk_works/features/people/member_card_permission.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/support/issued_support_repository147.dart';
import 'package:sk_works/features/support/issued_support_page147.dart';

const actor = '11111111-1111-4111-8111-111111111111',
    company = '22222222-2222-4222-8222-222222222222';
Map<String, dynamic> workspace() => {
  'protocol': 'sko-support-issuer-v1',
  'actor_id': actor,
  'company_id': company,
  'company_name': '仮名建設',
  'enabled': true,
  'contracted_seats': null,
  'card_keys': ['employee_resources'],
  'items': [],
};

class Gateway extends SupportIssuerGateway147 {
  final changes = StreamController<void>.broadcast(sync: true);
  bool? full;
  int fullRequests = 0;
  List<Map<String, dynamic>> rows = [];
  @override
  Future<void> requestFull(IssuedSupport147 row) async {
    fullRequests++;
  }

  Set<String>? reads;
  Map<String, MemberCardAccess>? selected;
  List<String> cardKeys = ['employee_resources'];
  @override
  Future<SupportIssuedInvite147> createSelected(
    String name,
    Map<String, MemberCardAccess> cards,
  ) async {
    selected = Map.of(cards);
    throw StateError('fixture stops before issuing');
  }

  @override
  Stream<void> get identityChanges => changes.stream;
  @override
  Future<IssuedSupportWorkspace147> load() async =>
      IssuedSupportWorkspace147.parse(
        {...workspace(), 'items': rows, 'card_keys': cardKeys},
        actor,
        company,
      );
  @override
  Future<SupportIssuedInvite147> create(
    String name,
    bool full,
    Set<String> reads,
  ) async {
    this.full = full;
    this.reads = Set.of(reads);
    throw StateError('fixture stops before issuing');
  }

  @override
  Future<void> enable(bool enabled) async {}
  @override
  Future<void> approve(IssuedSupport147 row) async {}
  @override
  Future<void> rename(IssuedSupport147 row, String name) async {}
  @override
  Future<void> manage(IssuedSupport147 row, String action) async {}
  @override
  Future<SupportIssuedInvite147> rotate(IssuedSupport147 row) async =>
      throw UnimplementedError();
}

void main() {
  test(
    'support card choices exclude agreed common cards and preserve business choices',
    () {
      final parsed = IssuedSupportWorkspace147.parse(
        {
          ...workspace(),
          'card_keys': [
            'company_documents',
            'admin_sites',
            'vehicle_routes',
            'employee_resources',
            'attendance_list',
            'payroll_review',
          ],
        },
        actor,
        company,
      );
      expect(parsed.cards, [
        'employee_resources',
        'attendance_list',
        'payroll_review',
      ]);
    },
  );

  testWidgets(
    'full upgrade requires explicit confirmation for the active read-only ID',
    (tester) async {
      final g = Gateway();
      addTearDown(g.changes.close);
      g.rows = [
        {
          'sub_id': '33333333-3333-4333-8333-333333333333',
          'issued_name': '仮名テストID',
          'revision': 4,
          'state': 'active',
          'company_state': 'enabled',
          'recipient_name': '仮名担当者',
          'recipient_contact': null,
          'can_approve': false,
          'can_rotate': false,
          'requested_access_profile': 'company_read_only',
        },
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: IssuedSupportPage147(repository: g)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('フルアクセスへ変更'));
      await tester.pumpAndSettle();
      expect(g.fullRequests, 0);
      expect(find.textContaining('再承認まで利用は一時停止'), findsOneWidget);
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();
      expect(g.fullRequests, 0);
      await tester.tap(find.text('フルアクセスへ変更'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('確認して実行'));
      await tester.pumpAndSettle();
      expect(g.fullRequests, 1);
    },
  );

  test(
    'issuer workspace rejects another actor or company and unknown cards',
    () {
      for (final changes in [
        {'actor_id': company},
        {'company_id': actor},
        {
          'card_keys': ['global_master'],
        },
      ]) {
        expect(
          () => IssuedSupportWorkspace147.parse(
            {...workspace(), ...changes},
            actor,
            company,
          ),
          throwsFormatException,
        );
      }
    },
  );
  test('SMS invitation accepts only token in exact first-party fragment', () {
    final token = List.filled(64, 'a').join();
    final base = {
      'protocol': 'sko-support-issued-v1',
      'actor_id': actor,
      'company_id': company,
      'sub_id': '33333333-3333-4333-8333-333333333333',
      'issued_name': '仮名先生',
      'invite_url': 'https://app.skojapan.com/#/support-invite?token=$token',
      'expires_at': '2026-12-12T00:00:00Z',
      'access_effective': false,
    };
    expect(SupportIssuedInvite147.parse(base, actor, company).name, '仮名先生');
    for (final url in [
      'https://example.com/#/support-invite?token=$token',
      'https://app.skojapan.com/?token=$token',
      'https://app.skojapan.com/#/support-invite?token=$token&other=1',
    ]) {
      expect(
        () => SupportIssuedInvite147.parse(
          {...base, 'invite_url': url},
          actor,
          company,
        ),
        throwsFormatException,
      );
    }
  });
  testWidgets(
    'selected support starts hidden and requires at least one chosen card',
    (tester) async {
      final gateway = Gateway();
      addTearDown(gateway.changes.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: IssuedSupportPage147(repository: gateway)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('自社のサブIDを作成'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile).last).value,
        false,
      );
      expect(
        tester
            .widget<DropdownButtonFormField<MemberCardAccess>>(
              find.byType(DropdownButtonFormField<MemberCardAccess>),
            )
            .initialValue,
        MemberCardAccess.none,
      );
      await tester.enterText(find.byType(TextField), 'サポートID（仮名先生）');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '招待を作成'))
            .onPressed,
        isNull,
      );
      await tester.tap(
        find.byKey(const ValueKey('support-card-employee_resources')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('閲覧のみ').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('招待を作成'));
      await tester.pumpAndSettle();
      expect(gateway.selected, {'employee_resources': MemberCardAccess.read});
      expect(gateway.full, isNull);
    },
  );
  testWidgets('read-only cards never offer editing while editable cards do', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CreateSupportDialog168(
            cards: ['attendance_list', 'employee_resources'],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('support-card-attendance_list')),
    );
    await tester.pumpAndSettle();
    expect(find.text('閲覧・編集'), findsNothing);
    await tester.tap(find.text('閲覧のみ').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('support-card-employee_resources')),
    );
    await tester.pumpAndSettle();
    expect(find.text('閲覧・編集'), findsOneWidget);
  });
  testWidgets(
    'editable choice survives toggling full access without leaking a full grant',
    (tester) async {
      final gateway = Gateway();
      addTearDown(gateway.changes.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: IssuedSupportPage147(repository: gateway)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('自社のサブIDを作成'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '仮名サポート');
      await tester.tap(
        find.byKey(const ValueKey('support-card-employee_resources')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('閲覧・編集').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('招待を作成'));
      await tester.pumpAndSettle();
      expect(gateway.selected, {'employee_resources': MemberCardAccess.edit});
      expect(gateway.full, isNull);
    },
  );
  test(
    'issued selected profile preserves modes and rejects mismatched role or unsupported edits',
    () {
      final row = <String, dynamic>{
        'sub_id': '33333333-3333-4333-8333-333333333333',
        'issued_name': '仮名先生',
        'revision': 0,
        'state': 'awaiting_recipient',
        'company_state': 'enabled',
        'can_approve': false,
        'can_rotate': true,
        'requested_access_profile': 'company_selected',
        'role': 'manager',
        'requested_cards': {
          'employee_resources': 'edit',
          'payroll_review': 'read',
        },
      };
      final parsed = IssuedSupport147.parse(row);
      expect(parsed.cardAccess, {
        'employee_resources': MemberCardAccess.edit,
        'payroll_review': MemberCardAccess.read,
      });
      expect(
        () => IssuedSupport147.parse({...row, 'role': 'viewer'}),
        throwsFormatException,
      );
      expect(
        () => IssuedSupport147.parse({
          ...row,
          'requested_cards': {'shift_schedule': 'edit'},
        }),
        throwsFormatException,
      );
      expect(
        () => IssuedSupport147.parse({
          ...row,
          'requested_cards': {'company_documents': 'edit'},
        }),
        throwsFormatException,
      );
    },
  );
}

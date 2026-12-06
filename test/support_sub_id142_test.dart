import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/support/support_sub_id_repository142.dart';
import 'package:sk_works/features/support/support_sub_id_page142.dart';

const actor = '11111111-1111-4111-8111-111111111111';
Map<String, dynamic> item(int index) => {
  'sub_id': '22222222-2222-4222-8222-${index.toString().padLeft(12, '0')}',
  'company_id': '33333333-3333-4333-8333-${index.toString().padLeft(12, '0')}',
  'company_name': '仮名会社$index',
  'display_name': 'サポートID（仮名）',
  'issued_name': 'サポートID（仮名）',
  'recipient_display_name': null,
  'name_revision': 0,
  'preparer_approved': false,
  'credential_ready': false,
  'role': 'manager',
  'requested_access_profile': 'company_full_support',
  'state': 'preparation_pending',
  'link_state': 'pending',
  'company_state': 'enabled',
  'credential_state': 'unset',
  'company_approval_pending': true,
  'can_login': false,
  'access_effective': false,
};
Map<String, dynamic> response(List<Object?> items) => {
  'contract_version': 144,
  'actor_id': actor,
  'main_id': actor,
  'items': items,
};

class FakeSupport extends SupportSubGateway142 {
  final changes = StreamController<void>.broadcast(sync: true);
  Future<SupportSubPage142>? next;
  @override
  Stream<void> get identityChanges => changes.stream;
  @override
  Future<SupportSubPage142> load({String? after}) =>
      next ??
      Future.value(
        SupportSubPage142.parse(response([item(1), item(2), item(3)]), actor),
      );
}

void main() {
  test('requires exact authenticated main identity', () {
    expect(
      () => SupportSubPage142.parse({
        ...response([]),
        'actor_id': 'other',
      }, actor),
      throwsFormatException,
    );
  });
  test('preparation cannot advertise a login or effective access', () {
    for (final field in ['can_login', 'access_effective']) {
      expect(
        () => SupportSubId142.parse({...item(1), field: true}),
        throwsFormatException,
      );
    }
  });
  test('full support is a request, not owner role', () {
    expect(SupportSubId142.parse(item(1)).fullAccessRequested, true);
    expect(
      () => SupportSubId142.parse({...item(1), 'role': 'owner'}),
      throwsFormatException,
    );
    expect(
      () => SupportSubId142.parse({...item(1), 'role': 'viewer'}),
      throwsFormatException,
    );
  });
  test('rejects duplicate company preparations', () {
    expect(
      () => SupportSubPage142.parse(
        response([
          item(1),
          {...item(2), 'company_id': item(1)['company_id']},
        ]),
        actor,
      ),
      throwsFormatException,
    );
  });
  test('nonempty list requires registered main identity', () {
    expect(
      () => SupportSubPage142.parse({
        ...response([item(1)]),
        'main_id': null,
      }, actor),
      throwsFormatException,
    );
  });
  testWidgets(
    'three companies are preparing full support with no login action',
    (tester) async {
      final fake = FakeSupport();
      addTearDown(fake.changes.close);
      await tester.pumpWidget(
        MaterialApp(home: SupportSubIdPage142(repository: fake)),
      );
      await tester.pumpAndSettle();
      for (var i = 1; i <= 3; i++) {
        expect(find.text('仮名会社$i'), findsOneWidget);
      }
      expect(find.text('連携準備中'), findsNWidgets(3));
      expect(find.text('希望権限：フルアクセス'), findsNWidgets(3));
      expect(find.text('ログイン'), findsNothing);
    },
  );
  testWidgets(
    'approved preparation offers credential setup without business login',
    (tester) async {
      final fake = FakeSupport();
      addTearDown(fake.changes.close);
      fake.next = Future.value(
        SupportSubPage142.parse(
          response([
            {...item(1), 'preparer_approved': true},
          ]),
          actor,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: SupportSubIdPage142(repository: fake)),
      );
      await tester.pumpAndSettle();
      expect(find.text('認証を設定'), findsOneWidget);
      await tester.tap(find.text('認証を設定'));
      await tester.pumpAndSettle();
      expect(find.text('サブIDの認証設定'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(4));
      for (final field in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(field.obscureText, isTrue);
        expect(field.enableSuggestions, isFalse);
      }
      expect(find.text('紐付けを承認して認証を設定'), findsOneWidget);
    },
  );
  testWidgets('account changes clear cached company names before reload', (
    tester,
  ) async {
    final fake = FakeSupport();
    addTearDown(fake.changes.close);
    await tester.pumpWidget(
      MaterialApp(home: SupportSubIdPage142(repository: fake)),
    );
    await tester.pumpAndSettle();
    final waiting = Completer<SupportSubPage142>();
    fake.next = waiting.future;
    fake.changes.add(null);
    await tester.pump();
    expect(find.text('仮名会社1'), findsNothing);
    waiting.complete(SupportSubPage142.parse(response([]), actor));
    await tester.pumpAndSettle();
    expect(find.text('登録されたサブIDはありません。'), findsOneWidget);
  });
  test(
    'selected manager and viewer are not advertised as full company support',
    () {
      for (final role in ['manager', 'viewer']) {
        final parsed = SupportSubId142.parse({
          ...item(1),
          'requested_access_profile': 'company_selected',
          'role': role,
        });
        expect(parsed.fullAccessRequested, false);
      }
      expect(
        () => SupportSubId142.parse({
          ...item(1),
          'requested_access_profile': 'company_selected',
          'role': 'owner',
        }),
        throwsFormatException,
      );
    },
  );
}

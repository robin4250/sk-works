import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_initial_password_rotation_card.dart';
import 'package:sk_works/features/people/employee_initial_password_rotation_repository.dart';

const worker = '11111111-1111-4111-8111-111111111111',
    invite = '22222222-2222-4222-8222-222222222222';

class FakeRotation implements EmployeeInitialPasswordRotationGateway {
  bool allowed = true, unknown = false;
  int calls = 0, reads = 0;
  String? lastId;
  EmployeeInitialPasswordRotationResult value(
    String op, {
    bool secret = false,
  }) => EmployeeInitialPasswordRotationResult.fromJson(
    {
      'contract_version': 1,
      'worker_id': worker,
      'invitation_id': invite,
      'operation_id': op,
      'state': secret ? 'applied' : 'processing',
      'sms_sent': false,
      if (secret) 'temporary_password': 'Synthetic-LOCAL-57',
      if (secret) 'phone': '+817099990001',
    },
    workerId: worker,
    invitationId: invite,
    operationId: op,
  );
  @override
  Future<bool> eligible(String w, String i) async => allowed;
  @override
  Future<EmployeeInitialPasswordRotationResult> reissue(
    String w,
    String i,
    String op,
  ) async {
    calls++;
    lastId = op;
    if (unknown) throw StateError('timeout');
    return value(op, secret: true);
  }

  @override
  Future<EmployeeInitialPasswordRotationResult> inspect(
    String w,
    String i,
    String op,
  ) async {
    reads++;
    return value(op);
  }
}

void main() {
  Future<void> show(WidgetTester t, FakeRotation g) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EmployeeInitialPasswordRotationCard(
              workerId: worker,
              invitationId: invite,
              gateway: g,
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('ineligible or disabled invitation cannot replace any password', (
    t,
  ) async {
    final g = FakeRotation()..allowed = false;
    await show(t, g);
    final button = t.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(g.calls, 0);
  });
  testWidgets(
    'opening and cancelling explicit confirmation generates no secret',
    (t) async {
      final g = FakeRotation();
      await show(t, g);
      await t.tap(find.text('新しい初回PWで再発行'));
      await t.pumpAndSettle();
      expect(g.calls, 0);
      await t.tap(find.text('キャンセル'));
      await t.pumpAndSettle();
      expect(g.calls, 0);
    },
  );
  testWidgets('confirmed reissue occurs once and SMS remains separate', (
    t,
  ) async {
    final g = FakeRotation();
    await show(t, g);
    await t.tap(find.text('新しい初回PWで再発行'));
    await t.pumpAndSettle();
    await t.tap(find.text('再発行する'));
    await t.pumpAndSettle();
    expect(g.calls, 1);
    expect(find.text('Synthetic-LOCAL-57'), findsOneWidget);
    expect(find.text('新しい初回PWのSMSを作成'), findsOneWidget);
    expect(find.textContaining('SMSは未送信'), findsOneWidget);
    expect(g.reads, 0);
  });
  testWidgets(
    'unknown response only inspects and does not retry Auth mutation',
    (t) async {
      final g = FakeRotation()..unknown = true;
      await show(t, g);
      await t.tap(find.text('新しい初回PWで再発行'));
      await t.pumpAndSettle();
      await t.tap(find.text('再発行する'));
      await t.pumpAndSettle();
      expect(g.calls, 1);
      expect(
        t.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await t.tap(find.text('再発行の状態を確認'));
      await t.pumpAndSettle();
      expect(g.calls, 1);
      expect(g.reads, 1);
      expect(find.textContaining('初回パスワードは保存されていません'), findsOneWidget);
    },
  );
  test(
    'result binds secret to exact worker invite and operation; status has no SMS',
    () {
      final g = FakeRotation();
      const op = '33333333-3333-4333-8333-333333333333';
      final v = g.value(op, secret: true);
      expect(v.sms, contains('lang=ja'));
      expect(v.sms, contains('lang=en'));
      expect(v.sms, contains(invite));
      expect(v.sms, startsWith('Synthetic-LOCAL-57\n\n'));
      expect(v.sms, isNot(contains('+817099990001')));
      expect(() => g.value(op).sms, throwsStateError);
      expect(
        () => EmployeeInitialPasswordRotationResult.fromJson(
          {'contract_version': 1, 'worker_id': 'other'},
          workerId: worker,
          invitationId: invite,
          operationId: op,
        ),
        throwsStateError,
      );
    },
  );
}

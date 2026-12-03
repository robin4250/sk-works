import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/checkout_report_gate_repository.dart';
import 'package:sk_works/features/attendance/checkout_report_resume_repository.dart';
import 'package:sk_works/features/attendance/checkout_report_new_action.dart';

PendingCheckoutRegistration pending(String source) =>
    PendingCheckoutRegistration(
      companyId: 'company',
      workerId: 'worker',
      workDate: DateTime(2026, 10, 26),
      sourceClockInId: source,
      clockOutId: 'out-$source',
      siteId: 'site-$source',
      state: 'checkout_deferred',
      blocking: false,
      scopeFingerprint: 'scope-$source',
      choiceAvailable: true,
      memberCount: 2,
    );
CheckoutReportResumeTarget target(
  String source, {
  CheckoutReportState state = CheckoutReportState.missing,
}) => CheckoutReportResumeTarget(
  companyId: 'company',
  workerId: 'worker',
  workDate: DateTime(2026, 10, 26),
  sourceClockInId: source,
  clockOutId: 'out-$source',
  siteId: 'site-$source',
  sourceClockInIds: [source],
  clockOutIds: ['out-$source'],
  destinationName: '現場$source',
  state: state,
);

class Gate implements CheckoutReportGateRepository {
  @override
  String? actorId = 'actor';
  @override
  bool? choiceEnforcementEnabled = true;
  List<PendingCheckoutRegistration> rows = [pending('A'), pending('B')];
  final List<String> chosen = [];
  @override
  Future<List<PendingCheckoutRegistration>> readPending() async => rows;
  @override
  Future<List<PendingCheckoutRegistration>> readCreationSources(
    DateTime month,
  ) async => rows;
  @override
  Future<bool> isOwnWorker(String workerId) async => workerId == 'worker';
  @override
  Future<void> choose(
    PendingCheckoutRegistration value, {
    required bool createReport,
  }) async {
    if (!createReport) throw StateError('unexpected checkout-only');
    chosen.add(value.sourceClockInId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Resume implements CheckoutReportResumeRepository {
  List<CheckoutReportResumeTarget> rows = [target('A'), target('B')];
  CheckoutReportResumeTarget? latest;
  VoidCallback? afterLoad;
  int rechecks = 0;
  @override
  Future<List<CheckoutReportResumeTarget>> loadDay({
    required String workerId,
    required DateTime workDate,
  }) async {
    afterLoad?.call();
    return rows;
  }

  @override
  Future<CheckoutReportResumeTarget> revalidate(
    CheckoutReportResumeTarget value,
  ) async {
    rechecks++;
    return latest ?? value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Gate gate;
  late Resume resume;
  bool? handled;
  Object? failure;
  final opened = <String>[];
  Future<void> mount(WidgetTester tester, {String? workerId}) async {
    gate = Gate();
    resume = Resume();
    handled = null;
    failure = null;
    opened.clear();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                try {
                  handled = await offerNewCheckoutReport(
                    context,
                    month: DateTime(2026, 10),
                    workerId: workerId,
                    gateRepository: gate,
                    resumeRepository: resume,
                    opener: (_, value) async =>
                        opened.add(value.sourceClockInId),
                  );
                } catch (error) {
                  failure = error;
                }
              },
              child: const Text('＋新規日報'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'single actionable source starts only after explicit create and revalidates twice',
    (tester) async {
      await mount(tester);
      gate.rows = [pending('A')];
      resume.rows = [target('A')];
      await tester.pumpAndSettle();
      expect(gate.chosen, isEmpty);
      expect(resume.rechecks, 0);
      await tester.tap(find.text('＋新規日報'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(gate.chosen, ['A']);
      expect(opened, ['A']);
      expect(resume.rechecks, 2);
      expect(failure, isNull);
    },
  );
  testWidgets(
    'actor switch during single-source read prevents automatic assignment',
    (tester) async {
      await mount(tester);
      gate.rows = [pending('A')];
      resume.rows = [target('A')];
      resume.afterLoad = () {
        gate.actorId = 'other-actor';
      };
      await tester.tap(find.text('＋新規日報'));
      await tester.pumpAndSettle();
      expect(failure, isStateError);
      expect(gate.chosen, isEmpty);
      expect(opened, isEmpty);
      expect(resume.rechecks, 0);
    },
  );
  testWidgets(
    'single source becoming protected at revalidation never chooses or opens',
    (tester) async {
      await mount(tester);
      gate.rows = [pending('A')];
      resume.rows = [target('A')];
      resume.latest = target('A', state: CheckoutReportState.protectedPeriod);
      await tester.tap(find.text('＋新規日報'));
      await tester.pumpAndSettle();
      expect(failure, isStateError);
      expect(gate.chosen, isEmpty);
      expect(opened, isEmpty);
      expect(resume.rechecks, 1);
    },
  );
  testWidgets(
    'another protected source keeps explicit selection for remaining actionable source',
    (tester) async {
      await mount(tester);
      resume.rows = [
        target('A'),
        target('B', state: CheckoutReportState.conflict),
      ];
      await tester.tap(find.text('＋新規日報'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(gate.chosen, isEmpty);
      expect(opened, isEmpty);
      await tester.tap(find.text('戻る'));
      await tester.pumpAndSettle();
    },
  );
  testWidgets('single complete source is not automatically selected', (
    tester,
  ) async {
    await mount(tester);
    gate.rows = [pending('A')];
    resume.rows = [target('A', state: CheckoutReportState.complete)];
    await tester.tap(find.text('＋新規日報'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(gate.chosen, isEmpty);
    expect(opened, isEmpty);
    expect(resume.rechecks, 0);
    await tester.tap(find.text('戻る'));
    await tester.pumpAndSettle();
  });
  testWidgets(
    'viewing list and cancelling explicit new never records reporting responsibility',
    (tester) async {
      await mount(tester);
      await tester.pumpAndSettle();
      expect(gate.chosen, isEmpty);
      await tester.tap(find.text('＋新規日報'));
      await tester.pumpAndSettle();
      expect(gate.chosen, isEmpty);
      expect(opened, isEmpty);
      await tester.tap(find.text('戻る'));
      await tester.pumpAndSettle();
      expect(handled, true);
      expect(gate.chosen, isEmpty);
    },
  );
  testWidgets(
    'multiple actual sources require selection and record exactly selected source',
    (tester) async {
      await mount(tester);
      await tester.tap(find.text('＋新規日報'));
      await tester.pumpAndSettle();
      expect(gate.chosen, isEmpty);
      await tester.tap(find.byKey(const ValueKey('new-report-source-B')));
      await tester.pumpAndSettle();
      expect(gate.chosen, ['B']);
      expect(opened, ['B']);
      expect(handled, true);
    },
  );
  testWidgets(
    'enforced flow without actual source cannot fall through to legacy new editor',
    (tester) async {
      await mount(tester);
      gate.rows = [];
      await tester.tap(find.text('＋新規日報'));
      await tester.pumpAndSettle();
      expect(handled, true);
      expect(opened, isEmpty);
      expect(gate.chosen, isEmpty);
      expect(find.textContaining('本人の退勤記録がありません'), findsOneWidget);
    },
  );
  testWidgets(
    'OFF flow and another-worker administrative path remain separate',
    (tester) async {
      await mount(tester);
      gate.choiceEnforcementEnabled = false;
      await tester.tap(find.text('＋新規日報'));
      await tester.pumpAndSettle();
      expect(handled, false);
      expect(gate.chosen, isEmpty);
      await mount(tester, workerId: 'other-worker');
      await tester.tap(find.text('＋新規日報'));
      await tester.pumpAndSettle();
      expect(handled, false);
      expect(gate.chosen, isEmpty);
    },
  );
}

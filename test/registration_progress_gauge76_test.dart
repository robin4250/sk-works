import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/registration_progress_gauge.dart';

import 'registration_progress_support76_test.dart' as fixture;

import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/employee_registration_list_card.dart';

void main() {
  for (final language in ['ja', 'en'])
    { for (final scale in [1.0, 1.6, 2.0]) {
      for (final complete in [false, true]) {
        testWidgets(
          '$language 320 gauge scale $scale complete $complete has no clipping',
          (tester) async {
            tester.view.physicalSize = const Size(320, 1000);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final english = language == 'en';
            await tester.pumpWidget(
              MaterialApp(
                builder: (_, child) => MediaQuery(
                  data: MediaQueryData(
                    size: const Size(320, 1000),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: child!,
                ),
                home: Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      RegistrationProgressGauge(
                        english: english,
                        steps: [
                          for (var i = 0; i < 8; i++)
                            RegistrationGaugeStep(
                              label: english
                                  ? 'Step $i · Initial preparation and registration'
                                  : '工程$i・登録と初期準備',
                              complete: complete || i < 4,
                              current: !complete && i == 4,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              find
                  .byType(Icon)
                  .evaluate()
                  .where((e) => (e.widget as Icon).key is ValueKey)
                  .length,
              8,
            );
            expect(tester.takeException(), isNull);
            if (complete) {
              expect(
                find.textContaining('All Green'),
                english ? findsNothing : findsOneWidget,
              );
            }
            final details = find.text(english ? 'View each step' : '工程を詳しく見る');
            await tester.tap(details);
            await tester.pumpAndSettle();
            expect(
              find.text(
                english
                    ? 'Step 0 · Initial preparation and registration'
                    : '工程0・登録と初期準備',
              ),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    } }
  testWidgets(
    'two groups derive from canonical all-green and update without moving records',
    (tester) async {
      final waiting = fixture.employee(
        'registered',
        detail: fixture.facts(initialSetup: fixture.guide(state: 'unknown')),
      );
      final ready = fixture.employee(
        'registered',
        detail: fixture.facts(initialSetup: fixture.guide()),
      );
      final items = [waiting, ready];
      Widget view() => MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              RegistrationProgressGroups<InitialRegistrationEmployee>(
                items: items,
                isComplete: (e) => e.supportComplete,
                itemBuilder: (e) =>
                    Text(e.supportComplete ? 'ready person' : 'pending person'),
                english: false,
              ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(view());
      expect(find.text('進行中 1人'), findsOneWidget);
      expect(find.text('完了済み 1人'), findsOneWidget);
      expect(items.length, 2);
      items[0] = ready;
      await tester.pumpWidget(view());
      expect(find.text('進行中 1人'), findsNothing);
      expect(find.text('完了済み 2人'), findsOneWidget);
      expect(items.length, 2);
    },
  );
  testWidgets('inactive employee cannot be re-invited through card actions', (
    tester,
  ) async {
    int calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              EmployeeRegistrationListCard(
                employee: const InitialRegistrationEmployee(
                  id: 'inactive',
                  name: 'Inactive fixture',
                  phone: '09000000000',
                  invited: false,
                  workerActive: false,
                  progress: EmployeeRegistrationProgress.needsReview,
                ),
                onSendSms: () => calls++,
                onOpenGuide: () => calls++,
              ),
            ],
          ),
        ),
      ),
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('employee-registration-sms-inactive')),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('employee-registration-guide-inactive')),
          )
          .onPressed,
      isNull,
    );
    expect(calls, 0);
  });
}

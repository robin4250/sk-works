import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/tutorial/tutorial_evidence_repository.dart';
import 'package:sk_works/features/tutorial/tutorial_home_card.dart';
import 'package:sk_works/features/tutorial/tutorial_home_progress_gauge.dart';
import 'package:sk_works/features/tutorial/tutorial_page.dart';
import 'package:sk_works/features/tutorial/tutorial_workspace.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

TutorialWorkspace workspace(
  int saved,
  int missing, {
  int unknown = 0,
  int recommended = 0,
  int notApplicable = 0,
  bool roleKnown = true,
}) => TutorialWorkspace.fromSnapshot(
  TutorialEvidenceSnapshot(
    role: roleKnown ? 'worker' : null,
    tasks: [
      TutorialEvidenceTask(
        key: 'personal_profile',
        actionKey: 'profile',
        checkpoints: [
          for (var i = 0; i < saved; i++)
            TutorialEvidenceCheckpoint(
              'saved-$i',
              TutorialEvidenceState.saved,
              evidenceKey: 'stored-$i',
            ),
          for (var i = 0; i < missing; i++)
            TutorialEvidenceCheckpoint(
              'missing-$i',
              TutorialEvidenceState.missing,
            ),
          for (var i = 0; i < unknown; i++)
            TutorialEvidenceCheckpoint(
              'unknown-$i',
              TutorialEvidenceState.unknown,
            ),
          for (var i = 0; i < notApplicable; i++)
            TutorialEvidenceCheckpoint(
              'na-$i',
              TutorialEvidenceState.notApplicable,
            ),
        ],
      ),
      if (recommended > 0)
        TutorialEvidenceTask(
          key: 'recommended',
          actionKey: 'profile',
          requiredForCompletion: false,
          checkpoints: [
            for (var i = 0; i < recommended; i++)
              TutorialEvidenceCheckpoint(
                'recommended-$i',
                TutorialEvidenceState.saved,
                evidenceKey: 'recommended-$i',
              ),
          ],
        ),
    ],
  ),
);
Finder segments(String state) => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key as ValueKey<String>).value.startsWith('tutorial-home-segment-') &&
      (w.key as ValueKey<String>).value.endsWith('-$state'),
);
Future<void> show(WidgetTester t, TutorialWorkspace w) async {
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TutorialHomeProgressGauge(counts: w.progress.required),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  testWidgets(
    'ten normalized bins and percentage use real required counts only',
    (t) async {
      final w = workspace(2, 1, recommended: 20, notApplicable: 2);
      await show(t, w);
      expect(w.progress.required.total, 3);
      expect(segments('saved'), findsNWidgets(6));
      expect(segments('pending'), findsNWidgets(4));
      for (var i = 1; i < 10; i++) {
        expect(
          find.byKey(ValueKey('tutorial-home-connector-$i')),
          findsOneWidget,
        );
      }
      expect(find.text('準備 66% / 残り 34%（あと1項目）'), findsOneWidget);
      expect(find.text('登録済み 2/3 項目'), findsOneWidget);
    },
  );
  testWidgets('almost complete never rounds to 100 percent or ten green bins', (
    t,
  ) async {
    await show(t, workspace(999, 1));
    expect(segments('saved'), findsNWidgets(9));
    expect(segments('pending'), findsOneWidget);
    expect(find.text('準備 99% / 残り 1%（あと1項目）'), findsOneWidget);
  });
  testWidgets('unconfirmed required evidence never claims a known percentage', (
    t,
  ) async {
    await show(t, workspace(1, 0, unknown: 1));
    expect(segments('saved'), findsNothing);
    expect(segments('unknown'), findsNWidgets(10));
    expect(find.text('準備状況：未確定'), findsOneWidget);
    expect(find.textContaining('未確認 1 項目'), findsOneWidget);
    expect(find.textContaining('100%'), findsNothing);
  });
  testWidgets('unknown role and empty registry never produce initial green', (
    t,
  ) async {
    await show(t, workspace(2, 0, roleKnown: false));
    expect(segments('saved'), findsNothing);
    expect(segments('unknown'), findsNWidgets(10));
    final empty = TutorialWorkspace.fromSnapshot(
      TutorialEvidenceSnapshot(role: 'worker', tasks: []),
    );
    await show(t, empty);
    expect(segments('saved'), findsNothing);
    expect(find.text('準備状況：未確定'), findsOneWidget);
  });
  testWidgets(
    'accessibility exposes percentage and remaining count beyond color',
    (t) async {
      final handle = t.ensureSemantics();
      await show(t, workspace(2, 1));
      final node = t.getSemantics(find.byType(TutorialHomeProgressGauge));
      expect(node.getSemanticsData().label, contains('あと1項目'));
      expect(node.getSemanticsData().value, '66%');
      handle.dispose();
    },
  );
  for (final language in ['ja', 'en']) {
    testWidgets('$language narrow screen and large text fit all ten bins', (
      t,
    ) async {
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve(language);
      t.view.physicalSize = const Size(320, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: TutorialHomeProgressGauge(
                counts: workspace(33, 2).progress.required,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(segments('saved'), findsNWidgets(9));
      expect(segments('pending'), findsOneWidget);
      final a = t.getRect(segments('saved').first),
          b = t.getRect(segments('pending').last);
      expect(a.left, 14);
      expect(b.right, 306);
      expect(a.width, closeTo(b.width, .01));
      expect(a.height, closeTo(a.width, .01));
      if (language == 'en') {
        expect(find.textContaining('94%'), findsOneWidget);
        expect(find.textContaining('Unverified'), findsNothing);
      }
    });
  }
  testWidgets(
    'home reuses one evidence read and its existing guide navigation',
    (t) async {
      var reads = 0;
      final w = workspace(1, 2);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TutorialHomeCard(
                userId: 'u',
                companyId: 'c',
                availableActionKeys: const {'profile'},
                onOpenAction: (_) async {},
                loadSnapshot: (_) async {
                  reads++;
                  return w.snapshot;
                },
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(reads, 1);
      expect(segments('saved'), findsNWidgets(3));
      await t.tap(find.text('準備ガイドを開く'));
      await t.pumpAndSettle();
      expect(find.byType(TutorialPage), findsOneWidget);
    },
  );
  testWidgets(
    'known completed home remains hidden even with recommended missing',
    (t) async {
      final s = TutorialEvidenceSnapshot(
        role: 'worker',
        tasks: [
          TutorialEvidenceTask(
            key: 'personal_profile',
            actionKey: 'profile',
            checkpoints: const [
              TutorialEvidenceCheckpoint(
                'name',
                TutorialEvidenceState.saved,
                evidenceKey: 'profile:name',
              ),
            ],
          ),
          TutorialEvidenceTask(
            key: 'extra',
            actionKey: 'profile',
            requiredForCompletion: false,
            checkpoints: const [
              TutorialEvidenceCheckpoint(
                'extra',
                TutorialEvidenceState.missing,
              ),
            ],
          ),
        ],
      );
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TutorialHomeCard(
              userId: 'u',
              companyId: 'c',
              availableActionKeys: const {'profile'},
              onOpenAction: (_) async {},
              loadSnapshot: (_) async => s,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(TutorialHomeProgressGauge), findsNothing);
    },
  );
}

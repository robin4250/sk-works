import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/tutorial/tutorial_evidence_repository.dart';
import 'package:sk_works/features/tutorial/tutorial_home_card.dart';
import 'package:sk_works/features/tutorial/tutorial_page.dart';
import 'package:sk_works/features/tutorial/tutorial_preferences.dart';

TutorialEvidenceTask pending(String key, String action) => TutorialEvidenceTask(
  key: key,
  actionKey: action,
  checkpoints: const [
    TutorialEvidenceCheckpoint(
      'pending',
      TutorialEvidenceState.missing,
      label: '確認待ち',
    ),
  ],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'administrator company setup is separate from own employee paperwork',
    (t) async {
      await t.binding.setSurfaceSize(const Size(1024, 1366));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final opened = <String>[];
      await t.pumpWidget(
        MaterialApp(
          home: TutorialPage(
            userId: 'admin',
            companyId: 'company',
            availableActionKeys: const {
              'document_settings',
              'document_register',
            },
            onOpenAction: (key) async => opened.add(key),
            loadSnapshot: (_) async => TutorialEvidenceSnapshot(
              role: 'admin',
              tasks: [
                pending('company_document_selection', 'document_settings'),
                pending('required_documents', 'document_register'),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('管理者の初期ガイド'), findsOneWidget);
      expect(find.text('従業員の初期ガイド'), findsOneWidget);
      expect(find.textContaining('倉庫の書式を選ぶか'), findsOneWidget);
      expect(find.textContaining('個人で進める署名は仮サインです。'), findsOneWidget);
      final companyCard = find.ancestor(
        of: find.text('会社の必要書類指定'),
        matching: find.byType(Card),
      );
      final companyOpen = find.descendant(
        of: companyCard,
        matching: find.byType(FilledButton),
      );
      await t.ensureVisible(companyOpen);
      await t.tap(companyOpen);
      await t.pumpAndSettle();
      expect(opened, ['document_settings']);
      final employeeCard = find.ancestor(
        of: find.text('必要書類'),
        matching: find.byType(Card),
      );
      final employeeOpen = find.descendant(
        of: employeeCard,
        matching: find.byType(FilledButton),
      );
      await t.ensureVisible(employeeOpen);
      await t.tap(employeeOpen);
      await t.pumpAndSettle();
      expect(opened, ['document_settings', 'document_register']);
    },
  );

  testWidgets('employee guide exposes own flow and no company selector', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: TutorialPage(
          userId: 'employee',
          companyId: 'company',
          availableActionKeys: const {'document_register'},
          onOpenAction: (_) async {},
          loadSnapshot: (_) async => TutorialEvidenceSnapshot(
            role: 'employee',
            tasks: [pending('required_documents', 'document_register')],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('従業員の初期ガイド'), findsOneWidget);
    expect(find.text('管理者の初期ガイド'), findsNothing);
    expect(find.textContaining('保証人本人が登録します。'), findsOneWidget);
  });

  testWidgets('old completion never skips the new company-selection check', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({
      'sko.tutorial.initial_completed.v1.${jsonEncode(['user', 'company'])}':
          true,
    });
    var reads = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TutorialHomeCard(
            userId: 'user',
            companyId: 'company',
            availableActionKeys: const {'document_settings'},
            onOpenAction: (_) async {},
            loadSnapshot: (_) async {
              reads++;
              return TutorialEvidenceSnapshot(
                role: 'admin',
                tasks: [
                  pending('company_document_selection', 'document_settings'),
                ],
              );
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(reads, 1);
    expect(find.text('SKOの初期準備'), findsOneWidget);
    expect(
      await TutorialPreferences().initialCompleted(
        userId: 'user',
        companyId: 'company',
      ),
      isFalse,
    );
  });
  test(
    'authoritative provisional receipt remains pending in employee guide',
    () {
      const requirement = '11111111-1111-4111-8111-111111111111';
      final receipt = <String, Object?>{
        'capability_version': 1,
        'evidence_contract_version': 1,
        'company_id': '22222222-2222-4222-8222-222222222222',
        'worker_id': '33333333-3333-4333-8333-333333333333',
        'actor_id': '44444444-4444-4444-8444-444444444444',
        'session_id': '55555555-5555-4555-8555-555555555555',
        'items': [
          {
            'requirement_id': requirement,
            'name': '雇用契約書',
            'scope': 'internal',
            'state': 'missing',
            'evidence_key': null,
            'status_label': '仮登録済み・会社で本サイン待ち',
          },
        ],
        'required_count': 1,
        'saved_count': 0,
        'missing_count': 1,
        'unknown_count': 0,
        'exempt_count': 0,
        'missing_names': ['雇用契約書'],
        'unknown_names': <String>[],
      };
      final rows = TutorialEvidenceRepository.documentCheckpoints({
        'canonical_evidence': receipt,
      }, today: DateTime(2026, 11, 29));
      expect(rows.single.state, TutorialEvidenceState.missing);
      expect(rows.single.evidenceKey, isNull);
      expect(rows.single.statusLabel, '仮登録済み・会社で本サイン待ち');
    },
  );
}

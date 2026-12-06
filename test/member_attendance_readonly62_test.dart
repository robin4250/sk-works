import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/member_permission_page.dart';
import 'package:sk_works/features/people/member_permission_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

class Permissions implements MemberPermissionRepository {
  Permissions({this.legacy = false});
  final bool legacy;
  final saved = <MemberPermissionRecord>[];
  late final snapshot = MemberCardGrantSnapshot(
    companyId: '10000000-0000-4000-8000-000000000001',
    userId: '10000000-0000-4000-8000-000000000002',
    role: 'viewer',
    revision: 7,
    cards: {
      for (final card in memberPermissionCards)
        if (!legacy || card.supported) card.key: MemberCardAccess.edit,
    },
  );
  @override
  Future<List<MemberPermissionRecord>> loadAll() async => [
    MemberPermissionRecord(
      userId: snapshot.userId,
      displayName: 'Fixture viewer',
      role: 'viewer',
      permissions: const {},
      cardGrantSnapshot: snapshot,
      cardGrants: snapshot.cards,
    ),
  ];
  @override
  Future<List<ApprovalAssigneeRecord>> loadApprovalAssignees() async => [];
  @override
  Future<MemberCardGrantSnapshot> readCardGrants(String userId) async {
    expect(userId, snapshot.userId);
    return snapshot;
  }

  @override
  Future<void> save(MemberPermissionRecord record) async => saved.add(record);
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected permission operation');
}

void main() {
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );

  testWidgets(
    'actual attendance dropdown has two options while other13 retain three, without automatic callbacks',
    (tester) async {
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      for (final card in memberPermissionCards) {
        final callbacks = <MemberCardAccess>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MemberCardAccessSelector(
                card: card,
                available: true,
                access: MemberCardAccess.edit,
                onChanged: callbacks.add,
              ),
            ),
          ),
        );
        final dropdown = tester.widget<DropdownButton<MemberCardAccess>>(
          find.byType(DropdownButton<MemberCardAccess>),
        );
        expect(
          dropdown.items!.map((v) => v.value).toList(),
          !card.supportsEditing
              ? [MemberCardAccess.none, MemberCardAccess.read]
              : MemberCardAccess.values,
        );
        expect(
          dropdown.value,
          !card.supportsEditing
              ? MemberCardAccess.read
              : MemberCardAccess.edit,
        );
        expect(callbacks, isEmpty);
        if (!card.supportsEditing) {
          await tester.tap(
            find.byType(DropdownButtonFormField<MemberCardAccess>),
          );
          await tester.pumpAndSettle();
          expect(find.text('Can edit'), findsNothing);
          await tester.tap(find.text('No access').last);
          await tester.pumpAndSettle();
          expect(callbacks, [MemberCardAccess.none]);
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'original edit receipt remains untouched until explicit Save and confirmation',
    (tester) async {
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
      final repository = Permissions();
      await tester.pumpWidget(
        MaterialApp(home: MemberPermissionPage(repository: repository)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fixture viewer'));
      await tester.pumpAndSettle();
      final selector = find.ancestor(
        of: find.text('出勤表一覧'),
        matching: find.byType(MemberCardAccessSelector),
      );
      final dropdown = tester.widget<DropdownButton<MemberCardAccess>>(
        find.descendant(
          of: selector,
          matching: find.byType(DropdownButton<MemberCardAccess>),
        ),
      );
      expect(dropdown.value, MemberCardAccess.read);
      expect(
        repository.snapshot.cards['attendance_list'],
        MemberCardAccess.edit,
      );
      expect(repository.saved, isEmpty);
      await tester.tap(find.widgetWithText(TextButton, 'キャンセル'));
      await tester.pumpAndSettle();
      expect(repository.saved, isEmpty);
      await tester.tap(find.text('Fixture viewer'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '保存'));
      await tester.pumpAndSettle();
      expect(repository.saved, isEmpty);
      expect(find.text('編集OK → 閲覧のみ'), findsNWidgets(memberPermissionCards.where((card) => !card.supportsEditing).length));
      await tester.tap(find.widgetWithText(FilledButton, '変更を確定'));
      await tester.pumpAndSettle();
      expect(repository.saved, hasLength(1));
      final record = repository.saved.single;
      expect(record.cardGrants['attendance_list'], MemberCardAccess.read);
      expect(
        record.cardGrantSnapshot!.cards['attendance_list'],
        MemberCardAccess.edit,
      );
      for (final card in memberPermissionCards.where(
        (v) => v.supportsEditing,
      )) {
        expect(record.cardGrants[card.key], MemberCardAccess.edit);
      }
      expect(
        repository.snapshot.cards['attendance_list'],
        MemberCardAccess.edit,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'old advertised3-card mode never adds attendance grant or asserts on hidden edit',
    (tester) async {
      final repository = Permissions(legacy: true);
      await tester.pumpWidget(
        MaterialApp(home: MemberPermissionPage(repository: repository)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fixture viewer'));
      await tester.pumpAndSettle();
      expect(
        find.byType(DropdownButtonFormField<MemberCardAccess>),
        findsNWidgets(3),
      );
      expect(
        memberCardGrantsForSave(repository.snapshot.cards),
        repository.snapshot.cards,
      );
      expect(
        memberCardGrantsForSave(
          repository.snapshot.cards,
        ).containsKey('attendance_list'),
        isFalse,
      );
      expect(repository.saved, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}

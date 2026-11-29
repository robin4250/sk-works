import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_contract88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_gateway88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_page88.dart';

Map<String, dynamic> wire() =>
    jsonDecode(File('test/fixtures/basis_company88.json').readAsStringSync())
        as Map<String, dynamic>;
BasisCompanyWorkspace88 parse(Map<String, dynamic> m) =>
    BasisCompanyWorkspace88.fromJson(
      m,
      companyId: '11111111-1111-1111-1111-111111111111',
      actorId: '22222222-2222-2222-2222-222222222222',
      sessionId: '33333333-3333-3333-3333-333333333333',
      month: '2026-10-01',
    );
Map<String, dynamic> receiptWire(Map<String, dynamic> w, String op) => {
  'contract_version': 1,
  'company_id': w['company_id'],
  'actor_id': w['actor_id'],
  'session_id': w['session_id'],
  'month': w['month'],
  'operation_id': op,
  'workspace': w,
  'recalculation': {
    for (final k in BasisCompanySaveReceipt88.countKeys) k: 0,
    'months': [],
    'generated_payroll_count': 0,
    'generated_attendance_count': 0,
  },
};

class Gateway implements BasisCompanyGateway88 {
  Map<String, dynamic> data = wire()..['can_edit_company'] = true;
  final calls = <Map<String, dynamic>>[];
  bool fail = false, current = true;
  @override
  String get companyId => data['company_id'] as String;
  @override
  bool currentFor(BasisCompanyWorkspace88 value) => current;
  @override
  Future<BasisCompanyWorkspace88> load(String month) async => parse(data);
  @override
  Future<BasisCompanySaveReceipt88> save(
    BasisCompanyWorkspace88 before,
    Map<String, dynamic> operation,
  ) async {
    calls.add(operation);
    if (fail) throw Exception('synthetic lost save result');
    if (operation['operation'] == 'catalog_upsert') {
      data['catalog'] = [
        {
          'id': '55555555-5555-5555-5555-555555555555',
          'name': operation['item']['name'],
          'unit': operation['item']['unit'],
          'starts_on': '2026-10-01',
          'revision': 1,
          'active': true,
        },
      ];
    }
    return BasisCompanySaveReceipt88.fromJson(
      receiptWire(data, '66666666-6666-6666-6666-666666666666'),
      before: before,
      operationId: '66666666-6666-6666-6666-666666666666',
    );
  }
}

void main() {
  test('exact empty company workspace supports zero employees without inventing conversion', () {
    final v = parse(wire());
    expect(v.catalog, isEmpty);
    expect(v.missing, isEmpty);
    expect(v.canEdit, false);
    expect(v.conversion.configured, false);
    expect(v.conversion.values.values.every((v) => v == null), true);
  });
  test('identity, version, unknown keys and unconfigured numeric defaults fail closed', () {
    for (final m in [
      wire()..['company_id'] = '77777777-7777-7777-7777-777777777777',
      wire()..['session_id'] = '77777777-7777-7777-7777-777777777777',
      wire()..['contract_version'] = 2,
      wire()..['bank_details'] = 'must-not-return',
      wire()..['conversion_policy']['day_hours'] = 8,
      wire()..['can_edit_company'] = 'true',
    ]) {
      expect(() => parse(m), throwsFormatException);
    }
  });
  test('duplicate catalog and unsupported capabilities rejected', () {
    final item = {
      'id': '55555555-5555-5555-5555-555555555555',
      'name': 'Skill',
      'unit': 'day',
      'starts_on': '2026-10-01',
      'revision': 1,
      'active': true,
    };
    expect(
      () => parse(wire()..['catalog'] = [item, item]),
      throwsFormatException,
    );
    expect(
      () => parse(wire()..['supported_units'] = ['day']),
      throwsFormatException,
    );
  });
  test(
    'save receipt operation/identity/counts and no future generation enforced',
    () {
      final w = wire(), before = parse(w);
      const op = '66666666-6666-6666-6666-666666666666';
      final r = BasisCompanySaveReceipt88.fromJson(
        receiptWire(w, op),
        before: before,
        operationId: op,
      );
      expect(r.counts['blocked'], 0);
      for (final m in [
        receiptWire(w, op)
          ..['operation_id'] = '77777777-7777-7777-7777-777777777777',
        receiptWire(w, op)..['recalculation']['recalculated'] = 1,
        receiptWire(w, op)..['recalculation']['generated_payroll_count'] = 1,
      ]) {
        expect(
          () => BasisCompanySaveReceipt88.fromJson(
            m,
            before: before,
            operationId: op,
          ),
          throwsFormatException,
        );
      }
    },
  );
  testWidgets(
    'company item entry is full page and explicit save creates only a catalog definition',
    (t) async {
      final g = Gateway();
      await t.pumpWidget(
        MaterialApp(
          home: CompanyBasisPage88(
            gateway: g,
            settingsOnly: true,
            initialMonth: DateTime(2026, 10),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('会社の項目名・換算条件'), findsWidgets);
      await t.tap(find.text('項目名を追加').hitTestable());
      await t.pumpAndSettle();
      expect(find.text('会社の項目名'), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      await t.enterText(find.byType(TextFormField), 'Skill');
      await t.tap(find.text('登録'));
      await t.pumpAndSettle();
      expect(g.calls, isEmpty);
      expect(find.text('会社の設定を登録しますか？'), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, '登録').last);
      await t.pumpAndSettle();
      expect(g.calls.single['operation'], 'catalog_upsert');
      expect(g.calls.single['item']['id'], null);
      expect(g.calls.single['item'].keys.toSet(), {
        'id',
        'name',
        'unit',
        'active',
      });
      expect(g.calls.single['item']['unit'], 'day');
      await t.ensureVisible(find.text('日').first);
      await t.tap(find.text('日').first);
      await t.pumpAndSettle();
      expect(find.text('Skill'), findsOneWidget);
    },
  );
  testWidgets('read-only company has no catalog add/save controls', (t) async {
    final g = Gateway()..data['can_edit_company'] = false;
    await t.pumpWidget(
      MaterialApp(
        home: CompanyBasisPage88(
          gateway: g,
          settingsOnly: true,
          initialMonth: DateTime(2026, 10),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('項目名を追加'), findsNothing);
    expect(g.calls, isEmpty);
  });
}

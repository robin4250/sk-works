import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_gateway88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/worker_basis_contract88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/worker_basis_page88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_adoption_contract88.dart';

import 'basis_worker88_test.dart' as fixture;

class WorkerGateway implements BasisWorkerGateway88, BasisAdoptionGateway88 {
  int previewCalls = 0;
  @override
  bool currentForAdoption(BasisAdoptionPreview88 value) => true;
  @override
  Future<BasisAdoptionPreview88> previewAdoption(
    List<String> months,
    List<BasisAdoptionOrigin88> origins,
  ) async {
    previewCalls++;
    throw StateError('Not requested in this fixture');
  }

  @override
  Future<void> adopt(BasisAdoptionPreview88 value) async =>
      throw StateError('Not requested in this fixture');
  final data = fixture.workerWire88()
    ..['items'] = [
      fixture.itemWire88('55555555-5555-5555-5555-555555555555', 'basic_pay'),
      fixture.itemWire88(
        '66666666-6666-6666-6666-666666666666',
        'separate_allowance',
        rate: 200,
      ),
      fixture.itemWire88(
        '77777777-7777-7777-7777-777777777777',
        null,
        rate: 50,
      ),
    ];
  List<Map<String, dynamic>>? saved;
  @override
  String get companyId => fixture.cid88;
  @override
  bool currentForWorker(BasisWorkerWorkspace88 v) => true;
  @override
  Future<BasisWorkerWorkspace88> loadWorker(
    String worker,
    String month,
  ) async => fixture.workerParse88(data);
  @override
  Future<BasisWorkerSaveReceipt88> saveWorker(
    BasisWorkerWorkspace88 before,
    List<Map<String, dynamic>> items,
  ) async {
    saved = items;
    for (final row in data['items'] as List) {
      final match = items.singleWhere(
        (i) => i['origin']['item_id'] == row['origin']['item_id'],
      );
      row['rate_yen'] = match['rate_yen'];
      row['amount_yen'] = match['rate_yen'] * 12;
    }
    data['unit_version'] = 2;
    data['source_token'] = 'b' * 32;
    const op = '88888888-8888-4888-8888-888888888888';
    return BasisWorkerSaveReceipt88.fromJson(
      {
        'contract_version': 1,
        'company_id': fixture.cid88,
        'worker_id': fixture.wid88,
        'actor_id': fixture.aid88,
        'session_id': fixture.sid88,
        'month': '2026-10-01',
        'operation_id': op,
        'workspace': data,
        'recalculation': {
          for (final k in [
            'recalculated',
            'protected',
            'manual',
            'blocked',
            'future_not_generated',
          ])
            k: 0,
          'months': [],
          'generated_payroll_count': 0,
          'generated_attendance_count': 0,
        },
      },
      before: before,
      operationId: op,
    );
  }
}

void main() {
  testWidgets(
    'category switch preserves unsaved values and save retains hidden deductions/classification',
    (t) async {
      final g = WorkerGateway();
      await t.pumpWidget(
        MaterialApp(
          home: WorkerBasisPage88(
            gateway: g,
            workerId: fixture.wid88,
            month: '2026-10-01',
          ),
        ),
      );
      await t.pumpAndSettle();
      const basic = '55555555-5555-5555-5555-555555555555',
          other = '66666666-6666-6666-6666-666666666666';
      expect(
        t.widget<TextField>(find.byKey(const ValueKey('$basic-name'))).enabled,
        false,
      );
      await t.enterText(find.byKey(const ValueKey('$basic-rate')), '1500');
      await t.ensureVisible(find.text('別手当'));
      await t.tap(find.text('別手当'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('$basic-rate')), findsNothing);
      await t.enterText(find.byKey(const ValueKey('$other-rate')), '250');
      await t.ensureVisible(find.text('基本給に含める支給'));
      await t.tap(find.text('基本給に含める支給'));
      await t.pumpAndSettle();
      expect(
        t
            .widget<TextField>(find.byKey(const ValueKey('$basic-rate')))
            .controller!
            .text,
        '1500',
      );
      final register = find.widgetWithText(FilledButton, '登録');
      await t.ensureVisible(register);
      await t.pumpAndSettle();
      await t.tap(register);
      await t.pumpAndSettle();
      expect(g.saved, isNull);
      expect(find.text('対象月の支給を登録しますか？'), findsOneWidget);
      await t.ensureVisible(find.widgetWithText(FilledButton, '登録').last);
      await t.tap(find.widgetWithText(FilledButton, '登録').last);
      await t.pumpAndSettle();
      expect(g.saved!.length, 3);
      expect(
        g.saved!.singleWhere(
          (r) => r['origin']['item_id'] == basic,
        )['rate_yen'],
        1500,
      );
      expect(
        g.saved!.singleWhere(
          (r) => r['origin']['item_id'] == other,
        )['rate_yen'],
        250,
      );
      final basicValue = g.saved!.singleWhere(
        (r) => r['origin']['item_id'] == basic,
      );
      expect(basicValue['group'], 'basic_pay');
      expect(basicValue['catalog_id'], '99999999-9999-9999-9999-999999999999');
      expect(
        g.saved!.singleWhere((r) => r['section'] == 'deduction')['rate_yen'],
        50,
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'unknown conditions give actionable translated instructions without opaque codes',
    (t) async {
      final g = WorkerGateway()
        ..data['missing_configuration'] = [
          'basis_month_average_hours_missing',
          'basis_manual_hours_missing',
        ];
      await t.pumpWidget(
        MaterialApp(
          home: WorkerBasisPage88(
            gateway: g,
            workerId: fixture.wid88,
            month: '2026-10-01',
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('年平均の月所定労働時間'), findsOneWidget);
      expect(find.text('対象月の通常支給時間を確認・入力してください。'), findsOneWidget);
      expect(find.text('basis_month_average_hours_missing'), findsNothing);
    },
  );
  testWidgets(
    'unsaved personal amount is never silently omitted from an adoption preview',
    (t) async {
      final g = WorkerGateway();
      await t.pumpWidget(
        MaterialApp(
          home: WorkerBasisPage88(
            gateway: g,
            workerId: fixture.wid88,
            month: '2026-10-01',
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('55555555-5555-5555-5555-555555555555-rate')),
        '1500',
      );
      final action = find.text('日手当の移行・分類変更');
      await t.ensureVisible(action);
      await t.pumpAndSettle();
      await t.tap(action);
      await t.pumpAndSettle();
      expect(g.previewCalls, 0);
      expect(find.textContaining('未登録の入力があります'), findsWidgets);
      expect(find.byType(SnackBar), findsOneWidget);
    },
  );
  testWidgets(
    'personal category and unit selectors fit narrow Japanese and English layouts',
    (t) async {
      final old = SkoLanguageController.pack.value;
      addTearDown(() => SkoLanguageController.pack.value = old);
      t.view.physicalSize = const Size(320, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      for (final lang in ['ja', 'en']) {
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(lang);
        final narrowGateway = WorkerGateway();
        final row = (narrowGateway.data['items'] as List).first as Map;
        row['unit'] = 'hour';
        row['quantity_source'] = 'manual_hours';
        row['manual_quantity'] = 3;
        row['quantity'] = 3;
        row['amount_yen'] = 3000;
        await t.pumpWidget(
          MaterialApp(
            home: WorkerBasisPage88(
              key: ValueKey(lang),
              gateway: narrowGateway,
              workerId: fixture.wid88,
              month: '2026-10-01',
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final hour = find.text(lang == 'ja' ? '時間' : 'Hour');
        await t.scrollUntilVisible(
          hour,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await t.ensureVisible(hour);
        await t.pumpAndSettle();
        await t.tap(hour);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        if (lang == 'en') {
          expect(
            find.text('Enter ordinary paid hours for this month'),
            findsWidgets,
          );
        }
      }
    },
  );
  testWidgets(
    'saved zero basic-pay items fold initially and remain editable without automatic writes',
    (t) async {
      final g = WorkerGateway();
      final row = (g.data['items'] as List).first as Map;
      row['rate_yen'] = 0;
      row['amount_yen'] = 0;
      row['basis_projection'] = {
        'hourly_yen': '0',
        'day_yen': '0',
        'night_additional_yen': '0',
        'known': true,
      };
      await t.pumpWidget(
        MaterialApp(
          home: WorkerBasisPage88(
            gateway: g,
            workerId: fixture.wid88,
            month: '2026-10-01',
          ),
        ),
      );
      await t.pumpAndSettle();
      final rate = find.byKey(
        const ValueKey('55555555-5555-5555-5555-555555555555-rate'),
      );
      expect(rate, findsNothing);
      final toggle = find.byKey(const ValueKey('basis-zero-items-toggle89'));
      await t.ensureVisible(toggle);
      await t.pumpAndSettle();
      await t.tap(toggle);
      await t.pumpAndSettle();
      final field = t.widget<TextField>(rate);
      expect(field.controller!.text, '0');
      expect(field.enabled, true);
      await t.enterText(rate, '100');
      await t.pumpAndSettle();
      expect(t.widget<TextField>(rate).controller!.text, '100');
      expect(g.saved, isNull);
      expect(g.previewCalls, 0);
      await t.ensureVisible(toggle);
      await t.pumpAndSettle();
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(rate, findsNothing);
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(t.widget<TextField>(rate).controller!.text, '100');
    },
  );
  testWidgets(
    'editing a nonzero amount to zero does not hide the unsaved row',
    (t) async {
      final g = WorkerGateway();
      await t.pumpWidget(
        MaterialApp(
          home: WorkerBasisPage88(
            gateway: g,
            workerId: fixture.wid88,
            month: '2026-10-01',
          ),
        ),
      );
      await t.pumpAndSettle();
      final rate = find.byKey(
        const ValueKey('55555555-5555-5555-5555-555555555555-rate'),
      );
      await t.enterText(rate, '0');
      await t.pumpAndSettle();
      expect(rate, findsOneWidget);
      expect(t.widget<TextField>(rate).controller!.text, '0');
      expect(
        find.byKey(const ValueKey('basis-zero-items-toggle89')),
        findsNothing,
      );
      expect(g.saved, isNull);
    },
  );
  testWidgets('unknown quantity and amount are not folded as zero-yen items', (
    t,
  ) async {
    final g = WorkerGateway();
    final row = (g.data['items'] as List).first as Map;
    row['rate_yen'] = 0;
    row['amount_yen'] = null;
    row['quantity'] = null;
    await t.pumpWidget(
      MaterialApp(
        home: WorkerBasisPage88(
          gateway: g,
          workerId: fixture.wid88,
          month: '2026-10-01',
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('55555555-5555-5555-5555-555555555555-rate')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('basis-zero-items-toggle89')),
      findsNothing,
    );
    expect(g.saved, isNull);
  });
  testWidgets(
    'saving another allowance retains every folded zero item in the canonical payload',
    (t) async {
      final g = WorkerGateway();
      final zero = (g.data['items'] as List).first as Map;
      zero['rate_yen'] = 0;
      zero['amount_yen'] = 0;
      zero['basis_projection'] = {
        'hourly_yen': '0',
        'day_yen': '0',
        'night_additional_yen': '0',
        'known': true,
      };
      await t.pumpWidget(
        MaterialApp(
          home: WorkerBasisPage88(
            gateway: g,
            workerId: fixture.wid88,
            month: '2026-10-01',
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('55555555-5555-5555-5555-555555555555-rate')),
        findsNothing,
      );
      final other = find.text('別手当');
      await t.ensureVisible(other);
      await t.pumpAndSettle();
      await t.tap(other);
      await t.pumpAndSettle();
      final field = find.byKey(
        const ValueKey('66666666-6666-6666-6666-666666666666-rate'),
      );
      await t.ensureVisible(field);
      await t.pumpAndSettle();
      await t.enterText(field, '250');
      var register = find.widgetWithText(FilledButton, '登録');
      await t.ensureVisible(register);
      await t.pumpAndSettle();
      await t.tap(register);
      await t.pumpAndSettle();
      register = find.widgetWithText(FilledButton, '登録').last;
      await t.ensureVisible(register);
      await t.pumpAndSettle();
      await t.tap(register);
      await t.pumpAndSettle();
      expect(g.saved!.length, 3);
      final savedZero = g.saved!.singleWhere(
        (v) => v['origin']['item_id'] == '55555555-5555-5555-5555-555555555555',
      );
      expect(savedZero['rate_yen'], 0);
      expect(savedZero['group'], 'basic_pay');
      expect(
        g.saved!.singleWhere(
          (v) =>
              v['origin']['item_id'] == '66666666-6666-6666-6666-666666666666',
        )['rate_yen'],
        250,
      );
    },
  );
}

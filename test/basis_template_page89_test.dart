// UI-only synthetic gateway: no server authorization or tax-engine claim.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_template_contract89.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_template_gateway89.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_template_page89.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'basis_template_contract89_test.dart' as f;
import 'basis_company88_test.dart' as company;
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_contract88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_gateway88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_page88.dart';
import 'basis_navigation89_test.dart' show tapKey;

class TemplateFake89 implements BasisTemplateGateway89 {
  final data = f.clone89(f.workspace89());
  bool current = true, failSave = false, failApply = false;
  int saves = 0, previews = 0, applies = 0;
  List<String>? selectedMonths, selectedWorkers;
  @override
  String get companyId => f.cid89;
  @override
  bool currentForTemplate(TemplateWorkspace89 value) => current;
  @override
  bool currentForTemplatePreview(TemplatePreview89 value) => current;
  void configure() {
    data['policy'] = {
      'configured': true,
      'starts_on': '2026-10-01',
      'revision': 1,
      'enabled': true,
      'catalog_ids': [f.catalog89],
      'excluded_worker_ids': [],
    };
  }

  @override
  Future<TemplateWorkspace89> loadTemplate(String month) async =>
      f.readWorkspace89(data);
  @override
  Future<TemplateSaveReceipt89> saveTemplate(
    TemplateWorkspace89 before, {
    required bool enabled,
    required List<String> catalogIds,
    required List<String> excludedWorkerIds,
  }) async {
    saves++;
    if (failSave) throw TimeoutException('Synthetic lost response');
    data['policy'] = {
      'configured': true,
      'starts_on': before.month,
      'revision': 1,
      'enabled': enabled,
      'catalog_ids': catalogIds,
      'excluded_worker_ids': excludedWorkerIds,
    };
    data['source_token'] = '3' * 32;
    return TemplateSaveReceipt89.fromJson(
      {
        ...f.identity89(),
        'month': before.month,
        'operation_id': f.op89,
        'workspace': data,
        'existing_workers_changed': 0,
        'payroll_created': 0,
      },
      before: before,
      operationId: f.op89,
    );
  }

  @override
  Future<TemplatePreview89> previewTemplate(
    List<String> months,
    List<String> workerIds,
  ) async {
    previews++;
    selectedMonths = List.of(months);
    selectedWorkers = List.of(workerIds);
    final wire = f.clone89(f.preview89());
    final sample = f.clone89((wire['rows'] as List).first);
    wire['months'] = months;
    wire['worker_ids'] = workerIds;
    wire['rows'] = [
      for (final month in months) {...sample, 'month': month},
    ];
    wire['summary']['missing_origin_months'] = months.length;
    return TemplatePreview89.fromJson(
      wire,
      companyId: f.cid89,
      actorId: f.uid89,
      sessionId: f.sid89,
      expectedMonths: months,
      expectedWorkerIds: workerIds,
    );
  }

  @override
  Future<TemplateApplyReceipt89> applyTemplate(TemplatePreview89 before) async {
    applies++;
    if (failApply) throw TimeoutException('Synthetic lost response');
    final wire = f.clone89(f.apply89());
    wire['months'] = before.months;
    wire['worker_ids'] = before.workerIds;
    wire['added_item_rows'] = before.summary['missing_origin_months'];
    wire['conditions_updated'] = before.rows.length;
    return TemplateApplyReceipt89.fromJson(
      wire,
      before: before,
      operationId: f.op89,
    );
  }
}

class TemplateCompanyFake89 extends TemplateFake89
    implements BasisCompanyGateway88 {
  @override
  bool currentFor(BasisCompanyWorkspace88 value) => current;
  @override
  Future<BasisCompanyWorkspace88> load(String month) async {
    final value = company.wire()
      ..['company_id'] = f.cid89
      ..['actor_id'] = f.uid89
      ..['session_id'] = f.sid89
      ..['company_name'] = '合成会社'
      ..['can_edit_company'] = true
      ..['month'] = month;
    return BasisCompanyWorkspace88.fromJson(
      value,
      companyId: f.cid89,
      actorId: f.uid89,
      sessionId: f.sid89,
      month: month,
    );
  }

  @override
  Future<BasisCompanySaveReceipt88> save(
    BasisCompanyWorkspace88 current,
    Map<String, dynamic> operation,
  ) async => throw StateError('No catalog save expected in this route test');
}

Future<void> open(WidgetTester t, TemplateFake89 g) async {
  await t.pumpWidget(
    MaterialApp(
      home: BasisTemplatePage89(gateway: g, month: '2026-10-01'),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> savePolicy(WidgetTester t) async {
  await tapKey(t, 'template-policy-save89');
  expect(find.text('会社の項目セットを保存しますか？'), findsOneWidget);
  await t.tap(find.widgetWithText(FilledButton, '設定を保存'));
  await t.pumpAndSettle();
}

Future<void> previewAndConfirm(WidgetTester t) async {
  await tapKey(t, 'template-existing-review89');
  await tapKey(t, 'template-preview89');
  await tapKey(t, 'template-apply89');
  expect(find.text('不足項目だけ0円で追加しますか？'), findsOneWidget);
  await t.tap(find.widgetWithText(FilledButton, '0円で追加'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'policy save is explicit and does not apply existing employees or create payroll',
    (t) async {
      final g = TemplateFake89();
      await open(t, g);
      await t.tap(find.byKey(const ValueKey('template-enabled89')));
      await t.pumpAndSettle();
      await t.tap(find.text('有効な項目をすべて選択'));
      await t.pumpAndSettle();
      expect(g.saves, 0);
      expect(g.applies, 0);
      await savePolicy(t);
      expect(g.saves, 1);
      expect(g.applies, 0);
      expect(g.data['policy']['catalog_ids'], [f.catalog89]);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.textContaining('既存の従業員は下の確認'),
        ),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'existing additions require separate month/employee preview and explicit confirmation',
    (t) async {
      final g = TemplateFake89()..configure();
      await open(t, g);
      await previewAndConfirm(t);
      expect(g.saves, 0);
      expect(g.previews, 1);
      expect(g.applies, 1);
      expect(g.selectedMonths, ['2026-10-01']);
      expect(g.selectedWorkers, [f.worker89]);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.textContaining('足りない項目を0円で追加しました'),
        ),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'unsaved company policy cannot be used as if it were the saved template',
    (t) async {
      final g = TemplateFake89()..configure();
      await open(t, g);
      await t.tap(find.byKey(const ValueKey('template-enabled89')));
      await t.pumpAndSettle();
      final button = find.byKey(const ValueKey('template-existing-review89'));
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      expect(t.widget<FilledButton>(button).onPressed, isNull);
      expect(g.previews, 0);
      expect(g.saves, 0);
    },
  );
  testWidgets(
    'unknown apply result disables repeat operations until a new workspace read',
    (t) async {
      final g = TemplateFake89()
        ..configure()
        ..failApply = true;
      await open(t, g);
      await previewAndConfirm(t);
      expect(g.applies, 1);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.textContaining('追加結果を確認できません'),
        ),
        findsOneWidget,
      );
      expect(
        t
            .widget<FilledButton>(
              find.byKey(const ValueKey('template-apply89')),
            )
            .onPressed,
        isNull,
      );
      expect(
        t
            .widget<FilledButton>(
              find.byKey(const ValueKey('template-preview89')),
            )
            .onPressed,
        isNull,
      );
    },
  );
  testWidgets('read-only context and stale scope cannot save or apply', (
    t,
  ) async {
    final g = TemplateFake89()..configure();
    g.data['can_edit'] = false;
    await open(t, g);
    expect(
      t
          .widget<SwitchListTile>(
            find.byKey(const ValueKey('template-enabled89')),
          )
          .onChanged,
      isNull,
    );
    await tapKey(t, 'template-existing-review89');
    expect(g.previews, 0);
    expect(g.saves, 0);
  });
  testWidgets(
    'template setting remains usable at 320px in Japanese and English',
    (t) async {
      t.view.physicalSize = const Size(320, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(
        () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          'ja',
        ),
      );
      for (final lang in ['ja', 'en']) {
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(lang);
        final g = TemplateFake89()..configure();
        await t.pumpWidget(
          MaterialApp(
            key: ValueKey(lang),
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(
                c,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: BasisTemplatePage89(gateway: g, month: '2026-10-01'),
          ),
        );
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.byKey(const ValueKey('template-existing-review89')),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(t.takeException(), isNull);
      }
    },
  );
  testWidgets(
    'company-excluded employees can be restored without enabling structural viewer exclusions',
    (t) async {
      final g = TemplateFake89()..configure();
      g.data['policy']['excluded_worker_ids'] = [f.worker89];
      final row = (g.data['workers'] as List).first as Map;
      row['eligible'] = false;
      row['exclusion_reason'] = 'company_excluded';
      row['excluded_by_policy'] = true;
      (g.data['workers'] as List).add({
        ...row,
        'id': '77777777-7777-4777-8777-777777777777',
        'name': '合成閲覧者',
        'exclusion_reason': 'viewer',
      });
      await open(t, g);
      final header = find.text('対象・除外する従業員');
      await t.ensureVisible(header);
      await t.pumpAndSettle();
      await t.tap(header);
      await t.pumpAndSettle();
      final employee = find.widgetWithText(CheckboxListTile, '合成社員');
      await t.ensureVisible(employee);
      await t.pumpAndSettle();
      expect(t.widget<CheckboxListTile>(employee).onChanged, isNotNull);
      await t.tap(employee);
      await t.pumpAndSettle();
      expect(t.widget<CheckboxListTile>(employee).value, true);
      final viewer = find.widgetWithText(CheckboxListTile, '合成閲覧者');
      expect(t.widget<CheckboxListTile>(viewer).onChanged, isNull);
      await savePolicy(t);
      expect(g.data['policy']['excluded_worker_ids'], isEmpty);
      expect(g.applies, 0);
    },
  );
  testWidgets(
    'company settings card opens the item-set page with the same gateway and work month',
    (t) async {
      final g = TemplateCompanyFake89();
      await t.pumpWidget(
        MaterialApp(
          home: CompanyBasisPage88(
            gateway: g,
            initialMonth: DateTime(2026, 10),
          ),
        ),
      );
      await t.pumpAndSettle();
      await tapKey(t, 'basis-company-settings-entry89');
      await tapKey(t, 'basis-template-settings-entry89');
      final page = t.widget<BasisTemplatePage89>(
        find.byType(BasisTemplatePage89),
      );
      expect(page.gateway, same(g));
      expect(page.month, '2026-10-01');
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.byType(BasisTemplatePage89), findsNothing);
      expect(g.saves, 0);
      expect(g.applies, 0);
    },
  );
}

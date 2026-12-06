import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/companies/trade_company_page.dart';
import 'package:sk_works/features/companies/trade_company_repository.dart';
import 'package:sk_works/features/companies/trade_company_action_menu.dart';
import 'support/source_contract_matchers.dart' as source_match;

String read(String path) => File(path).readAsStringSync();

class _ReadableDirectory86 implements TradeCompanyRepository {
  _ReadableDirectory86(this.mode, this.editable);
  final TradeCompanyPageMode mode;
  final bool editable;
  int writes = 0;
  TradeCompanyRecord get row => TradeCompanyRecord.fromJson({
    'id': 'record',
    'name': 'Readable company',
    'trade_role': mode == TradeCompanyPageMode.customer
        ? 'customer'
        : 'subcontractor',
    'link_status': 'local',
    'address': 'Test address 1-2',
    'phone': '03-0000-0000',
    'corporate_number': '1234567890123',
  });
  @override
  String? get companyId => 'fixture-company';
  @override
  bool get cardCanEdit => editable;
  @override
  bool get cardCanAdminister => false;
  @override
  Future<List<TradeCompanyRecord>> loadAll() async => [row];
  @override
  Future<Map<String, dynamic>> linkWorkspace() async => {'enabled': false};
  @override
  Future<bool> deleteCompany(String id) async {
    writes++;
    throw StateError('Unexpected deletion');
  }

  @override
  Future<String> saveCompany({
    String? id,
    required String name,
    required String tradeRole,
    String? postalCode,
    String? address,
    String? phone,
    String? email,
    String? corporateNumber,
    String? notes,
    String? representativeName,
    String? representativePhone,
  }) async {
    writes++;
    throw StateError('Unexpected contact write');
  }

  @override
  Future<void> saveContract({
    required String tradeCompanyId,
    required String contractMethod,
    required int dailyRateYen,
    required int monthlyRateYen,
    required int squareMeterUnitPriceYen,
    required double squareMeterQuantity,
    required int contractAmountYen,
  }) async {
    writes++;
    throw StateError('Unexpected contract write');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final mode in TradeCompanyPageMode.values) {
    for (final editable in [false, true]) {
      testWidgets(
        'trade and subcontractor company rows open readable detail actions: $mode edit=$editable',
        (t) async {
          final repo = _ReadableDirectory86(mode, editable);
          await t.pumpWidget(
            MaterialApp(
              home: TradeCompanyPage(
                mode: mode,
                companyId: 'fixture-company',
                repository: repo,
              ),
            ),
          );
          await t.pumpAndSettle();
          await t.tap(find.text('Readable company'));
          await t.pumpAndSettle();
          expect(
            find.byWidgetPredicate((w) => w is TradeCompanyActionMenu),
            findsOneWidget,
          );
          expect(find.byType(Dialog), findsNothing);
          expect(find.text('会社情報'), findsOneWidget);
          expect(
            find.widgetWithText(ListTile, '契約設定'),
            editable ? findsOneWidget : findsNothing,
          );
          if (editable) {
            final other = find.text('その他の操作');
            await t.ensureVisible(other);
            await t.pumpAndSettle();
            await t.tap(other);
            await t.pumpAndSettle();
            expect(find.text('会社情報を編集'), findsOneWidget);
            expect(find.text('削除'), findsOneWidget);
            for (final denied in [
              '計算元を確認・変更',
              'SKO招待',
              '注文請書生成',
              '注文書生成',
              '共有設定',
            ]) {
              expect(find.text(denied), findsNothing);
            }
            await t.ensureVisible(find.text('削除'));
            await t.pumpAndSettle();
            await t.tap(find.text('削除'));
            await t.pumpAndSettle();
            expect(find.text('会社を削除しますか？'), findsOneWidget);
            await t.tap(find.text('キャンセル'));
            await t.pumpAndSettle();
            expect(repo.writes, 0);
            await t.tap(find.text('Readable company'));
            await t.pumpAndSettle();
          } else {
            expect(find.text('その他の操作'), findsNothing);
            expect(find.text('削除'), findsNothing);
          }
          await t.tap(find.text('会社情報'));
          await t.pumpAndSettle();
          for (final text in [
            '住所',
            '電話番号',
            '法人番号',
            'Test address 1-2',
            '03-0000-0000',
            '1234567890123',
          ]) {
            expect(find.text(text), findsOneWidget);
          }
          expect(
            find.text('会社情報を編集'),
            editable ? findsOneWidget : findsNothing,
          );
          expect(
            find.widgetWithText(FilledButton, '契約設定'),
            editable ? findsOneWidget : findsNothing,
          );
          if (editable) {
            await t.tap(find.widgetWithText(FilledButton, '契約設定'));
            await t.pumpAndSettle();
            expect(find.byType(Dialog), findsNothing);
            Navigator.of(t.element(find.byType(Scaffold).last)).pop();
            await t.pumpAndSettle();
          }
          expect(repo.writes, 0);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }

  test('company edit preserves role and saves all registered fields', () {
    final page = read('lib/features/companies/trade_company_page.dart');

    expect(page, source_match.code('tradeRole: item.tradeRole'));
    expect(page, source_match.code('initial: item'));
    expect(page, source_match.code('notes: draft.notes'));
    expect(
      page,
      source_match.code(
        "widget.initial == null ? SkoLanguageController.tr('登録') : SkoLanguageController.tr('保存')",
      ),
    );
  });

  test('company delete uses authenticated guarded rpc', () {
    final repository = read(
      'lib/features/companies/trade_company_repository.dart',
    );
    final migration = read(
      'supabase/migrations/'
      '20261006133909_site_fields_and_trade_company_delete_integrity.sql',
    );

    expect(repository, source_match.code("'delete_trade_company_checked'"));
    expect(repository, source_match.code("raw['deleted'] == true"));
    expect(migration, source_match.code('private.current_company_admin_id()'));
    expect(migration, source_match.code('delete from public.trade_companies'));
    expect(migration, source_match.code('この取引会社は現場で使用されているため削除できません'));
    expect(migration, source_match.code('この取引会社は請求書で使用されているため削除できません'));
  });
}

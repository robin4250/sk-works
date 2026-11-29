import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/document_warehouse/document_permissions87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_page87.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_repository87.dart';
import 'package:sk_works/features/people/own_document_registration_page.dart';
import 'document_warehouse_page87_test.dart' show Repo;
import 'document_employee_entry87_test.dart' show OwnGateway87;

class ReadSnapshot88 extends Repo {
  final bool administer;
  ReadSnapshot88({this.administer = false});
  @override
  Future<WarehouseSnapshot87> load() async => WarehouseSnapshot87(
    templates: const [
      WarehouseEntry87(
        id: 'template',
        name: 'Visible template',
        version: 1,
        assetId: 'original',
      ),
    ],
    drafts: const [
      WarehouseEntry87(
        id: 'draft',
        name: 'Explicitly permitted draft',
        version: 1,
        assetId: 'flattened',
        templateId: 'template',
        templateVersion: 1,
        canEdit: false,
      ),
    ],
    workers: const [],
    permissions: administer ? {'manage_permissions'} : {'read'},
    managers: const [
      WarehouseManager87('reviewer', 'Reviewer', 1, {'read'}, 'viewer'),
    ],
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );
  testWidgets(
    'global read checkbox is distinct from per-document ACL and grants no editing by default',
    (t) async {
      final r = ReadSnapshot88(administer: true);
      await t.pumpWidget(
        MaterialApp(home: DocumentPermissions87(repository: r)),
      );
      await t.pumpAndSettle();
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('Reviewer').last);
      await t.pumpAndSettle();
      final read = t.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'ひな型・許可された書類を閲覧'),
      );
      expect(read.value, isTrue);
      for (final label in [
        'ひな型の追加',
        'ひな型の編集',
        'ひな型の削除・復元',
        '本人書類の作成',
        '許可された下書きの編集',
        '許可された下書きの削除',
        '本人への共有',
        '許可された印鑑の使用',
      ]) {
        await t.scrollUntilVisible(
          find.widgetWithText(CheckboxListTile, label),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          t
              .widget<CheckboxListTile>(
                find.widgetWithText(CheckboxListTile, label),
              )
              .value,
          isFalse,
        );
      }
      expect(find.text('この書類の閲覧'), findsNothing);
      expect(r.writes, 0);
    },
  );
  testWidgets(
    'read-only workspace lists authorized templates and drafts but exposes no create edit trash share or stamp actions',
    (t) async {
      final r = ReadSnapshot88();
      await t.pumpWidget(
        MaterialApp(home: DocumentWarehousePage87(repository: r)),
      );
      await t.pumpAndSettle();
      expect(find.text('Visible template'), findsOneWidget);
      expect(find.text('PDFを追加'), findsNothing);
      expect(find.text('標準書式から追加'), findsNothing);
      expect(find.byIcon(Icons.approval_outlined), findsNothing);
      expect(find.byIcon(Icons.manage_accounts_outlined), findsNothing);
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      await t.tap(find.text('従業員別書類'));
      await t.pumpAndSettle();
      expect(find.text('Explicitly permitted draft'), findsOneWidget);
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(r.writes, 0);
    },
  );
  testWidgets(
    'read capability reaches the independent own-document entry without any finance grant',
    (t) async {
      final g = OwnGateway87(), r = ReadSnapshot88();
      await t.pumpWidget(
        MaterialApp(
          home: OwnDocumentRegistrationPage(
            companyId: 'own-company',
            gateway: g,
            warehouseCapabilitiesLoader: (c, w) async => {'read'},
            warehouseManagementBuilder: (c, w) =>
                DocumentWarehousePage87(repository: r),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('own-company-warehouse-manage87')));
      await t.pumpAndSettle();
      expect(find.text('Visible template'), findsOneWidget);
      expect(find.text('PDFを追加'), findsNothing);
      expect(g.saves, 0);
      expect(r.writes, 0);
    },
  );
  testWidgets(
    'read-only permission label and private-document boundary are available in English',
    (t) async {
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      final r = ReadSnapshot88(administer: true);
      await t.pumpWidget(
        MaterialApp(home: DocumentPermissions87(repository: r)),
      );
      await t.pumpAndSettle();
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('Reviewer').last);
      await t.pumpAndSettle();
      expect(
        find.text('View templates and authorized documents'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Other people’s drafts also require permission for that specific document.',
        ),
        findsOneWidget,
      );
      expect(find.text('ひな型・許可された書類を閲覧'), findsNothing);
      expect(r.writes, 0);
    },
  );
}

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/people/own_document_registration_page.dart';
import 'package:sk_works/features/document_warehouse/document_warehouse_page87.dart';
import 'document_warehouse_page87_test.dart' show Repo;

class OwnGateway87 implements OwnDocumentRegistrationGateway {
  int saves = 0;
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll() async => {
    'workers': [
      {'id': 'own-worker', 'company_id': 'own-company', 'name': '本人'},
    ],
    'requirements': [],
    'statuses': [],
    'exemptions': [],
  };
  @override
  Future<void> saveOwnDocument({
    required String requirementId,
    DateTime? expiresAt,
    required String notes,
    Uint8List? attachmentBytes,
    String? originalFilename,
    bool requireEmptyAttachment = false,
  }) async {
    saves++;
  }
}

class WorkerUnavailable87 extends OwnGateway87 {
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll() async =>
      throw StateError('本人の従業員リンクがありません');
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets(
    'existing own documents page reaches company-shared documents with own company and worker, no writes',
    (t) async {
      final g = OwnGateway87();
      String? received;
      await t.pumpWidget(
        MaterialApp(
          home: OwnDocumentRegistrationPage(
            gateway: g,
            sharedDocumentBuilder: (company, worker) {
              received = '$company/$worker';
              return Scaffold(
                appBar: AppBar(title: const Text('共有書類')),
                body: const Text('shared-private-pdfs'),
              );
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('own-document-guide113')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('own-company-shared-documents87')));
      await t.pumpAndSettle();
      expect(received, 'own-company/own-worker');
      expect(find.text('shared-private-pdfs'), findsOneWidget);
      expect(g.saves, 0);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('書類登録'), findsOneWidget);
      expect(g.saves, 0);
    },
  );
  testWidgets(
    'employee shared route does not expose templates, trash, upload or permissions',
    (t) async {
      final r = Repo();
      await t.pumpWidget(
        MaterialApp(
          home: DocumentWarehousePage87(repository: r, employeeOnly: true),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('会社から共有された書類'), findsOneWidget);
      expect(find.text('ひな型'), findsNothing);
      expect(find.text('PDFを追加'), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.byIcon(Icons.manage_accounts_outlined), findsNothing);
      expect(r.writes, 0);
    },
  );
  testWidgets(
    'explicit warehouse permission creates reachable management entry without finance card',
    (t) async {
      final g = OwnGateway87();
      String? target;
      await t.pumpWidget(
        MaterialApp(
          home: OwnDocumentRegistrationPage(
            gateway: g,
            companyId: 'own-company',
            warehouseCapabilitiesLoader: (c, w) async => {'template_edit'},
            warehouseManagementBuilder: (c, w) {
              target = '$c/$w';
              return Scaffold(
                appBar: AppBar(),
                body: const Text('independent-warehouse'),
              );
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('own-company-warehouse-manage87')),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('own-company-warehouse-manage87')));
      await t.pumpAndSettle();
      expect(target, 'own-company/own-worker');
      expect(find.text('independent-warehouse'), findsOneWidget);
      expect(g.saves, 0);
    },
  );
  testWidgets('no explicit warehouse capabilities hides management entry', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: OwnDocumentRegistrationPage(
          gateway: OwnGateway87(),
          warehouseCapabilitiesLoader: (c, w) async => {},
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.byKey(const Key('own-company-warehouse-manage87')),
      findsNothing,
    );
  });
  testWidgets(
    'unlinked member with authorized company caps can manage despite worker load error',
    (t) async {
      String? target;
      await t.pumpWidget(
        MaterialApp(
          home: OwnDocumentRegistrationPage(
            companyId: 'company-A',
            gateway: WorkerUnavailable87(),
            warehouseCapabilitiesLoader: (c, w) async => {'template_edit'},
            warehouseManagementBuilder: (c, w) {
              target = '$c/$w';
              return Scaffold(
                appBar: AppBar(),
                body: const Text('unlinked-warehouse'),
              );
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('own-company-warehouse-manage87')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('own-company-shared-documents87')),
        findsNothing,
      );
      await t.tap(find.byKey(const Key('own-company-warehouse-manage87')));
      await t.pumpAndSettle();
      expect(target, 'company-A/');
      expect(find.text('unlinked-warehouse'), findsOneWidget);
    },
  );
  testWidgets(
    'company switch and null CID discard delayed previous-company capability responses',
    (t) async {
      final a = Completer<Set<String>>(), b = Completer<Set<String>>();
      final calls = <String>[];
      Widget app(String? company) => MaterialApp(
        home: OwnDocumentRegistrationPage(
          key: const ValueKey('same-page'),
          companyId: company,
          gateway: WorkerUnavailable87(),
          warehouseCapabilitiesLoader: (c, w) {
            calls.add(c);
            return c == 'company-A' ? a.future : b.future;
          },
        ),
      );
      await t.pumpWidget(app('company-A'));
      await t.pumpAndSettle();
      await t.pumpWidget(app('company-B'));
      await t.pumpAndSettle();
      a.complete({'manage_permissions'});
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('own-company-warehouse-manage87')),
        findsNothing,
      );
      await t.pumpWidget(app(null));
      await t.pumpAndSettle();
      b.complete({'manage_permissions'});
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('own-company-warehouse-manage87')),
        findsNothing,
      );
      expect(calls, ['company-A', 'company-B']);
    },
  );
  testWidgets(
    'null CID never resolves management from an unrelated worker company',
    (t) async {
      var calls = 0;
      await t.pumpWidget(
        MaterialApp(
          home: OwnDocumentRegistrationPage(
            gateway: OwnGateway87(),
            warehouseCapabilitiesLoader: (c, w) async {
              calls++;
              return {'manage_permissions'};
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(calls, 0);
      expect(
        find.byKey(const Key('own-company-warehouse-manage87')),
        findsNothing,
      );
    },
  );
}

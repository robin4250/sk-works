import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/expenses/expense_claim.dart';
import 'package:sk_works/features/expenses/expense_review_flow_dialog.dart';
import 'package:sk_works/features/expenses/expense_settlement_choice.dart';
import 'package:sk_works/features/invoices/invoice_approval_repository.dart';
import 'package:sk_works/features/invoices/invoice_pdf_service.dart';
import 'package:sk_works/features/operations/vehicle_editor_page.dart';
import 'package:sk_works/features/operations/vehicle_route_repository.dart';

Widget host(Widget child) => ValueListenableBuilder(
  valueListenable: SkoLanguageController.pack,
  builder: (_, pack, _) => MaterialApp(
    locale: Locale(pack.languageCode),
    supportedLocales: const [Locale('ja'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: child,
  ),
);

void main() {
  vehicleTests();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
  });
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );

  testWidgets(
    'English expense steps retain input and submitted identities across language changes',
    (tester) async {
      tester.view.physicalSize = const Size(360, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      ExpenseReviewDecision? result;
      final claim = ExpenseClaim(
        id: 'claim-id',
        companyId: 'company-id',
        applicantId: 'worker-id',
        applicantName: '検証太郎',
        incurredOn: DateTime(2026, 11, 19),
        submittedAt: DateTime.utc(2026, 11, 19),
        description: '日本語の領収書',
        amountYen: 1234,
        approval: ExpenseApproval.pending,
        allocation: ExpenseAllocation(ExpenseCategory.unallocated),
      );
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDialog<ExpenseReviewDecision>(
                    context: context,
                    builder: (_) => ExpenseReviewFlowDialog(
                      claim: claim,
                      destinations: const [],
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(String key) async {
        final finder = find.text(SkoLanguageController.tr(key)).last;
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap('Open');
      expect(find.text('1. Approve or reject'), findsOneWidget);
      expect(find.textContaining('検証太郎'), findsOneWidget);
      await tap('次へ');
      expect(find.text('2. Charged to'), findsOneWidget);
      await tap('その他（承認のみ）');
      await tap('次へ');
      expect(find.text('3. Settlement method'), findsOneWidget);
      await tap('支払済み（対象外）');
      await tap('次へ');
      expect(find.text('4. Memo'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '入力済みメモ');
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
      await tester.pumpAndSettle();
      expect(find.text('④ メモ'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '入力済みメモ',
      );
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pumpAndSettle();
      expect(find.text('4. Memo'), findsOneWidget);
      await tap('次へ');
      expect(find.text('5. Final review'), findsOneWidget);
      await tap('確定');
      expect(result!.approve, isTrue);
      expect(result!.destination!.category, ExpenseCategory.other);
      expect(result!.settlement!.method, ExpenseSettlementMethod.paid);
      expect(result!.memo, '入力済みメモ');
      expect(claim.id, 'claim-id');
      expect(claim.amountYen, 1234);
      expect(claim.description, '日本語の領収書');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'approval statuses translate live while personal names remain exact',
    (tester) async {
      await tester.pumpWidget(
        host(
          const Scaffold(
            body: InvoicePreviewApprovalStatus(
              approvals: [
                InvoiceApprovalRecord(
                  userId: 'approved-user',
                  name: '承認者の氏名',
                  position: 0,
                  status: 'approved',
                  canCurrentUserApprove: false,
                ),
                InvoiceApprovalRecord(
                  userId: 'pending-user',
                  name: '確認者の氏名',
                  position: 1,
                  status: 'pending',
                  canCurrentUserApprove: false,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('承認者の氏名：Approved'), findsOneWidget);
      expect(find.textContaining('確認者の氏名：Pending approval'), findsOneWidget);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
      await tester.pumpAndSettle();
      expect(find.textContaining('承認者の氏名：承認済み'), findsOneWidget);
      expect(find.textContaining('確認者の氏名：承認待ち'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _VehicleRepository implements VehicleRouteRepository {
  bool failNotice = true;
  final ids = <String?>[];
  final names = <String>[];
  final odometers = <double>[];
  @override
  Future<String> saveVehicle({
    String? id,
    required String name,
    required String registrationNumber,
    required double odometerKm,
    required String storageAddress,
  }) async {
    ids.add(id);
    names.add(name);
    odometers.add(odometerKm);
    return id ?? 'saved-vehicle-id';
  }

  @override
  Future<List<String>> notifyMissingVehicleDocuments(String id) async {
    if (failNotice) throw StateError('synthetic notification failure');
    return ['車検証'];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void vehicleTests() {
  testWidgets(
    'English vehicle retry retains the saved ID and exact user input',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _VehicleRepository();
      await tester.pumpWidget(host(VehicleEditorPage(repository: repository)));
      await tester.enterText(find.byType(TextField).at(0), '作業車の名前');
      await tester.enterText(find.byType(TextField).at(1), '品川123');
      await tester.enterText(find.byType(TextField).at(2), '1234');
      Future<void> save() async {
        final label = SkoLanguageController.tr('確定して保存');
        await tester.ensureVisible(find.text(label).last);
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining('Vehicle registration certificate'),
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(label),
          ),
        );
        await tester.pumpAndSettle();
      }

      await save();
      expect(repository.ids, [null]);
      expect(
        find.textContaining('The vehicle details have been saved, but'),
        findsWidgets,
      );
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
      await tester.pumpAndSettle();
      expect(find.textContaining('車両本体は保存済みです。未登録書類の通知'), findsWidgets);
      expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        '作業車の名前',
      );
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      await tester.pumpAndSettle();
      repository.failNotice = false;
      await save();
      expect(repository.ids, [null, 'saved-vehicle-id']);
      expect(repository.names, ['作業車の名前', '作業車の名前']);
      expect(repository.odometers, [1234, 1234]);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('Vehicle registration certificate'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

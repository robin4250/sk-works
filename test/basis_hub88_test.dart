import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_gateway88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_page88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/worker_basis_contract88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_adoption_contract88.dart';

import 'basis_company88_test.dart' as company;
import 'basis_worker_page88_test.dart' as worker;
import 'basis_worker88_test.dart' as fixture;

class Hub extends company.Gateway
    implements BasisPeopleGateway88, BasisAdoptionGateway88 {
  List<String>? comparedMonths;
  @override
  bool currentForAdoption(BasisAdoptionPreview88 value) => current;
  @override
  Future<BasisAdoptionPreview88> previewAdoption(
    List<String> months,
    List<BasisAdoptionOrigin88> origins,
  ) async {
    comparedMonths = months;
    return workerGateway.previewAdoption(months, origins);
  }

  @override
  Future<void> adopt(BasisAdoptionPreview88 value) =>
      workerGateway.adopt(value);
  final workerGateway = worker.WorkerGateway();
  bool empty = false;
  @override
  bool currentForPeople(BasisPeopleWorkspace88 v) => current;
  @override
  Future<BasisPeopleWorkspace88> loadPeople(String month) async =>
      BasisPeopleWorkspace88(
        companyId,
        month,
        List.unmodifiable(
          empty
              ? const <BasisPermittedEmployee88>[]
              : const [BasisPermittedEmployee88(fixture.wid88, '検証社員')],
        ),
      );
  @override
  bool currentForWorker(BasisWorkerWorkspace88 v) => current;
  @override
  Future<BasisWorkerWorkspace88> loadWorker(String workerId, String month) =>
      workerGateway.loadWorker(workerId, month);
  @override
  Future<BasisWorkerSaveReceipt88> saveWorker(
    BasisWorkerWorkspace88 current,
    List<Map<String, dynamic>> items,
  ) => workerGateway.saveWorker(current, items);
}

void main() {
  testWidgets(
    'standalone hub opens permitted employee picker then the same personal amount editor',
    (t) async {
      final g = Hub();
      await t.pumpWidget(
        MaterialApp(
          home: CompanyBasisPage88(
            gateway: g,
            initialMonth: DateTime(2026, 10),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('会社の項目名・換算条件'), findsOneWidget);
      final people = find.byKey(
        const ValueKey('basis-personal-amounts-entry88'),
      );
      await t.tap(people);
      await t.pumpAndSettle();
      expect(find.text('個人ごとの金額'), findsOneWidget);
      await t.tap(find.text('検証社員'));
      await t.pumpAndSettle();
      expect(find.text('基本給に含める支給・別手当'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('55555555-5555-5555-5555-555555555555-rate')),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'zero employees does not block company catalog and has an explicit empty picker',
    (t) async {
      final g = Hub()..empty = true;
      await t.pumpWidget(
        MaterialApp(
          home: CompanyBasisPage88(
            gateway: g,
            initialMonth: DateTime(2026, 10),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('会社の項目名・換算条件'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('basis-personal-amounts-entry88')));
      await t.pumpAndSettle();
      expect(find.textContaining('登録された社員がいません'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('会社の項目名・換算条件'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}

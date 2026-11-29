import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/municipal_nhi_calculator.dart';

MunicipalNhiMember member(
  String id,
  DateTime dob,
  int? income, {
  bool declared = true,
  DateTime? joined,
  DateTime? left,
}) => MunicipalNhiMember(
  id: id,
  birthDate: dob,
  previousYearIncomeYen: income,
  declared: declared,
  joinedOn: joined,
  leftOn: left,
);
MunicipalNhiHousehold household(
  List<MunicipalNhiMember> members, {
  int? judgment = 1320000,
  int recipients = 1,
  int former = 0,
  bool declared = true,
  List<String> special = const [],
  String city = '131075',
  int year = 2026,
}) => MunicipalNhiHousehold(
  municipalityCode: city,
  fiscalYear: year,
  members: members,
  reductionJudgmentIncomeYen: judgment,
  salaryPensionRecipientCount: recipients,
  allHouseholdIncomeDeclared: declared,
  formerInsuredCount: former,
  specialCases: special,
);

void main() {
  test(
    'official Sumida FAQ model1 annual161235 from income1320000, not salary receipts',
    () {
      final quote = quoteMunicipalNhi(
        household([member('a', DateTime(1996, 2, 1), 1320000)]),
      );
      expect(quote.status, MunicipalNhiStatus.estimate);
      expect(quote.components, {
        'medical': 114439,
        'elderSupport': 42520,
        'care': 0,
        'childSupport': 4276,
      });
      expect(quote.annualEstimateYen, 161235);
      expect(quote.payrollDeductionYen, isNull);
    },
  );
  test(
    'official Sumida FAQ model2 annual461286 with2percent-tens reduction',
    () {
      final quote = quoteMunicipalNhi(
        household(
          [
            member('a', DateTime(1981, 1, 1), 2130000),
            member('b', DateTime(1986, 1, 1), 0),
            member('c', DateTime(2016, 1, 1), 0),
            member('d', DateTime(2018, 1, 1), 0),
          ],
          judgment: 2130000,
          recipients: 0,
        ),
      );
      expect(quote.status, MunicipalNhiStatus.estimate);
      expect(quote.equalLevyReductionPercent, 20);
      expect(quote.components, {
        'medical': 279990,
        'elderSupport': 103920,
        'care': 69790,
        'childSupport': 7586,
      });
      expect(quote.annualEstimateYen, 461286);
    },
  );
  test(
    'deduct430000 per insured person; unused allowance is not transferable',
    () {
      final q = quoteMunicipalNhi(
        household([
          member('a', DateTime(1996, 2, 1), 860000),
          member('b', DateTime(1995, 2, 1), 0),
        ], judgment: 2000000),
      );
      expect(q.status, MunicipalNhiStatus.estimate);
      expect(q.components['medical'], 127493); // 2*47600 + 430000*.0751
    },
  );
  test(
    'medical support care and child-support caps are separate household caps',
    () {
      final q = quoteMunicipalNhi(
        household([
          member('a', DateTime(1980, 1, 1), 20000000),
        ], judgment: 20000000),
      );
      expect(q.components, {
        'medical': 670000,
        'elderSupport': 260000,
        'care': 170000,
        'childSupport': 30000,
      });
      expect(q.annualEstimateYen, 1130000);
    },
  );
  for (final c in [
    (430000, 70),
    (430001, 50),
    (740000, 50),
    (740001, 20),
    (1000000, 20),
    (1000001, 0),
  ]) {
    test('inclusive low-income threshold ${c.$1}', () {
      final q = quoteMunicipalNhi(
        household([member('a', DateTime(1996, 1, 1), 0)], judgment: c.$1),
      );
      expect(q.equalLevyReductionPercent, c.$2);
      expect(q.status, MunicipalNhiStatus.estimate);
    });
  }
  test(
    'multiple salary/pension recipient adjustment uses judgment household count',
    () {
      final q = quoteMunicipalNhi(
        household(
          [
            member('a', DateTime(1996, 1, 1), 0),
            member('b', DateTime(1995, 1, 1), 0),
          ],
          judgment: 530000,
          recipients: 2,
        ),
      );
      expect(q.equalLevyReductionPercent, 70);
    },
  );
  test(
    'preschool reduction follows low-income reduction and child-support levy exemption',
    () {
      final q = quoteMunicipalNhi(
        household([
          member('a', DateTime(1981, 1, 1), 0),
          member('b', DateTime(2023, 1, 1), 0),
        ], judgment: 0),
      );
      expect(q.components, {
        'medical': 21420,
        'elderSupport': 7920,
        'care': 5340,
        'childSupport': 561,
      });
      expect(q.annualEstimateYen, 35241);
    },
  );
  test(
    'April1 and April2 birthdays preserve school-year child-support boundary',
    () {
      final adult = quoteMunicipalNhi(
        household([member('a', DateTime(2008, 4, 1), 0)], judgment: 2000000),
      );
      final child = quoteMunicipalNhi(
        household([member('a', DateTime(2008, 4, 2), 0)], judgment: 2000000),
      );
      expect(adult.components['childSupport'], 1873);
      expect(child.components['childSupport'], 0);
    },
  );
  test('care begins in prior month for first-day birthday', () {
    expect(
      municipalNhiCareMonths(member('a', DateTime(1986, 12, 1), 0), 2026),
      5,
    );
    expect(
      municipalNhiCareMonths(member('a', DateTime(1986, 12, 2), 0), 2026),
      4,
    );
  });
  test('enrollment month count is not payment-installment count', () {
    final a = member(
      'a',
      DateTime(1996, 1, 1),
      1320000,
      joined: DateTime(2026, 7, 15),
      left: DateTime(2026, 10, 1),
    );
    expect(municipalNhiEnrollmentMonths(a, 2026), 3);
    final q = quoteMunicipalNhi(household([a]));
    expect(q.enrollmentMonths['a'], 3);
    expect(q.status, MunicipalNhiStatus.requiresNotice);
    expect(q.annualEstimateYen, isNull);
    expect(q.payrollDeductionYen, isNull);
  });
  for (final age in [40, 65, 75]) {
    test(
      'age$age during year requires notice rather than a wrong full-year quote',
      () {
        final q = quoteMunicipalNhi(
          household([member('a', DateTime(2026 - age, 9, 2), 1320000)]),
        );
        expect(q.status, MunicipalNhiStatus.requiresNotice);
        expect(q.annualEstimateYen, isNull);
      },
    );
  }
  test('unknown/undeclared income is never an invented0 premium', () {
    final q = quoteMunicipalNhi(
      household(
        [member('a', DateTime(1996, 1, 1), null, declared: false)],
        judgment: null,
        declared: false,
      ),
    );
    expect(q.status, MunicipalNhiStatus.requiresNotice);
    expect(q.annualEstimateYen, isNull);
  });
  test(
    'unregistered municipality or fiscal-year never reuses Sumida rates',
    () {
      for (final h in [
        household([], city: '131083'),
        household([], year: 2027),
      ]) {
        expect(quoteMunicipalNhi(h).status, MunicipalNhiStatus.unsupported);
        expect(quoteMunicipalNhi(h).annualEstimateYen, isNull);
      }
    },
  );
  test(
    'special cases, high-income deduction and unresolved yen fraction fail closed',
    () {
      for (final h in [
        household(
          [member('a', DateTime(1996, 1, 1), 1320000)],
          special: ['nonvoluntary_unemployment'],
        ),
        household([
          member('a', DateTime(1996, 1, 1), 25000000),
        ], judgment: 25000000),
        household([member('a', DateTime(1996, 1, 1), 1320001)]),
        household([member('a', DateTime(1996, 1, 1), 1320000)], former: 1),
      ]) {
        final q = quoteMunicipalNhi(h);
        expect(q.status, MunicipalNhiStatus.requiresNotice);
        expect(q.annualEstimateYen, isNull);
        expect(q.payrollDeductionYen, isNull);
      }
    },
  );
  test(
    '75th birthday on next fiscal April1 does not block this whole fiscal year',
    () {
      final quote = quoteMunicipalNhi(
        household([member('a', DateTime(1952, 4, 1), 1320000)]),
      );
      expect(quote.status, MunicipalNhiStatus.estimate);
      expect(quote.annualEstimateYen, 161235);
      expect(quote.components['care'], 0);
      final withinYear = quoteMunicipalNhi(
        household([member('a', DateTime(1952, 3, 31), 1320000)]),
      );
      expect(withinYear.status, MunicipalNhiStatus.requiresNotice);
      expect(withinYear.annualEstimateYen, isNull);
    },
  );
}

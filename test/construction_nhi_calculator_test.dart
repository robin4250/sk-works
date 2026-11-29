import 'package:flutter_test/flutter_test.dart';

import 'package:sk_works/features/payroll/domain/construction_nhi_calculator.dart';

void main() {
  final calculator = ConstructionNhiCalculator();
  ConstructionNhiPerson person(String id, String birth) =>
      ConstructionNhiPerson(id: id, birthDate: DateTime.parse(birth));
  ConstructionNhiQuote quote({
    String birth = '1980-07-10',
    String month = '2026-11-01',
    ConstructionNhiMemberType type =
        ConstructionNhiMemberType.corporateEmployee,
    List<ConstructionNhiPerson> family = const [],
    bool reduction = false,
  }) => calculator.calculate(
    insuranceMonth: DateTime.parse(month),
    memberType: type,
    member: person('member', birth),
    family: family,
    specialReduction: reduction,
  );

  test('published FY2026 totals for all five member types and fiscal bands', () {
    // Independently transcribed total column, not a sum of implementation rates.
    const expected = [
      [11800, 12200, 18400, 25400, 30500, 31400, 27900],
      [11700, 12100, 18300, 25300, 30400, 31300, 27800],
      [11300, 11700, 17500, 22800, 28200, 29000, 25500],
      [10700, 11100, 16500, 22400, 27700, 28500, 25000],
      [11300, 11700, 17500, 22800, 28200, 29000, 25500],
    ];
    const births = [
      '2009-03-10',
      '2007-03-10',
      '2001-03-10',
      '1991-03-10',
      '1981-03-10',
      '1966-03-10',
      '1956-03-10',
    ];
    for (var t = 0; t < ConstructionNhiMemberType.values.length; t++) {
      for (var b = 0; b < births.length; b++) {
        expect(
          quote(
            type: ConstructionNhiMemberType.values[t],
            birth: births[b],
          ).totalYen,
          expected[t][b],
          reason: 'member type $t age band $b',
        );
      }
    }
  });

  test('care starts the month before a first-day 40th birthday', () {
    expect(quote(birth: '1986-12-01', month: '2026-10-01').nursingYen, 0);
    expect(quote(birth: '1986-12-01', month: '2026-11-01').nursingYen, 3900);
    expect(quote(birth: '1986-12-02', month: '2026-11-01').nursingYen, 0);
    expect(quote(birth: '1986-12-02', month: '2026-12-01').nursingYen, 3900);
  });

  test(
    'care ends before the attainment month, fiscal base stays unchanged',
    () {
      final before = quote(birth: '1961-12-01', month: '2026-10-01');
      final after = quote(birth: '1961-12-01', month: '2026-11-01');
      expect(before.nursingYen, 3900);
      expect(after.nursingYen, 0);
      expect(after.healthYen, before.healthYen);
    },
  );

  test(
    'leap-day birth is valid and an unverified later fiscal year is rejected',
    () {
      expect(quote(birth: '1988-02-29', month: '2027-02-01').nursingYen, 0);
      // FY2027 is deliberately unavailable; it must not reuse the FY2026 table.
      expect(
        () => quote(birth: '1988-02-29', month: '2028-02-01'),
        throwsUnsupportedError,
      );
    },
  );

  test('age 18 is fixed at fiscal-year start even after birthday', () {
    expect(quote(birth: '2008-05-01', month: '2026-11-01').childSupportYen, 0);
    expect(
      quote(birth: '2008-04-01', month: '2026-11-01').childSupportYen,
      400,
    );
  });

  test('family official categories total correctly and stay itemized', () {
    final q = quote(
      family: [
        person('baby', '2023-03-10'),
        person('child', '2016-03-10'),
        person('student', '2006-03-10'),
        person('adult', '1996-03-10'),
      ],
    );
    expect(q.people.skip(1).map((p) => p.totalYen), [7500, 8500, 8900, 9200]);
    expect(q.totalYen, 30400 + 7500 + 8500 + 8900 + 9200);
    expect(q.employeePremiums.values.reduce((a, b) => a + b), q.totalYen);
  });

  test(
    'youngest beyond four exempt, older four charged; care never exempt',
    () {
      final q = quote(
        family: [
          person('oldest', '1970-03-10'),
          person('fourth', '1974-03-10'),
          person('third', '1978-03-10'),
          person('second', '1980-03-10'),
          person('youngest', '1982-03-10'),
        ],
      );
      final youngest = q.people.singleWhere((p) => p.personId == 'youngest');
      expect(youngest.familyBaseExempt, isTrue);
      expect(youngest.healthYen, 0);
      expect(youngest.childSupportYen, 0);
      expect(youngest.nursingYen, 3900);
      expect(q.people.where((p) => p.familyBaseExempt).length, 1);
    },
  );

  test('exemption is invariant to family input order', () {
    final members = [
      for (var year = 2010; year < 2016; year++) person('$year', '$year-03-10'),
    ];
    final first = quote(family: members);
    final second = quote(family: members.reversed.toList());
    expect(first.totalYen, second.totalYen);
    expect(
      first.people
          .where((p) => p.familyBaseExempt)
          .map((p) => p.personId)
          .toSet(),
      {'2014', '2015'},
    );
  });

  test(
    'newborn after fiscal start is included in their insured birth month',
    () {
      expect(
        quote(family: [person('newborn', '2026-11-20')]).people.last.totalYen,
        7500,
      );
    },
  );

  test(
    'unknown fiscal years, reductions and age75 cannot silently produce zero',
    () {
      expect(() => quote(month: '2026-03-01'), throwsUnsupportedError);
      expect(() => quote(month: '2027-04-01'), throwsUnsupportedError);
      expect(() => quote(reduction: true), throwsUnsupportedError);
      expect(() => quote(birth: '1951-11-02'), throwsUnsupportedError);
    },
  );

  test('age75 uses birthday, unlike the care attainment-day boundary', () {
    expect(quote(birth: '1951-12-01', month: '2026-11-01').totalYen, 27800);
    expect(
      () => quote(birth: '1951-12-01', month: '2026-12-01'),
      throwsUnsupportedError,
    );
  });

  test('invalid month, duplicate person and future birth are rejected', () {
    expect(() => quote(month: '2026-11-02'), throwsArgumentError);
    expect(
      () => quote(family: [person('member', '2000-01-01')]),
      throwsArgumentError,
    );
    expect(
      () => quote(family: [person('future', '2026-12-01')]),
      throwsArgumentError,
    );
  });

  test(
    'quotes are immutable and explicitly identify provider and fiscal version',
    () {
      final q = quote();
      expect(() => q.people.clear(), throwsUnsupportedError);
      expect(ConstructionNhiQuote.providerId, 'jp-national-construction-nhi');
      expect(ConstructionNhiQuote.calculationVersion, contains('fy2026'));
    },
  );
}

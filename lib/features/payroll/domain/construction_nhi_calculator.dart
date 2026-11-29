/// Nationwide Construction Industry National Health Insurance Society only.
/// Other construction NHI societies have different tables and are not aliases.
/// Official FY2026 table and rules, checked 2026-11-28:
/// https://www.kensetsukokuho.or.jp/member/hoken/07.html
/// https://www.kensetsukokuho.or.jp/member/hoken/07_simulation.html
enum ConstructionNhiMemberType {
  corporateOwner,
  corporateEmployee,
  soleProprietor,
  soleProprietorEmployee,
  independentContractor,
}

class ConstructionNhiPerson {
  ConstructionNhiPerson({required this.id, required DateTime birthDate})
    : birthDate = DateTime.utc(birthDate.year, birthDate.month, birthDate.day) {
    if (id.trim().isEmpty) throw ArgumentError('Person identifier is required');
  }
  final String id;
  final DateTime birthDate;
}

class ConstructionNhiPremium {
  const ConstructionNhiPremium({
    required this.personId,
    required this.medicalYen,
    required this.elderlySupportYen,
    required this.childSupportYen,
    required this.nursingYen,
    this.familyBaseExempt = false,
  });
  final String personId;
  final int medicalYen, elderlySupportYen, childSupportYen, nursingYen;
  final bool familyBaseExempt;
  int get healthYen => medicalYen + elderlySupportYen;
  int get totalYen => healthYen + childSupportYen + nursingYen;
}

class ConstructionNhiQuote {
  ConstructionNhiQuote({
    required this.insuranceMonth,
    required this.memberType,
    required List<ConstructionNhiPremium> people,
  }) : people = List.unmodifiable(people);

  static const providerId = 'jp-national-construction-nhi';
  static const calculationVersion = 'national-construction-nhi-fy2026-v1';
  static const sourceUrl =
      'https://www.kensetsukokuho.or.jp/member/hoken/07.html';
  final DateTime insuranceMonth;
  final ConstructionNhiMemberType memberType;
  final List<ConstructionNhiPremium> people;
  int get healthYen => people.fold(0, (sum, p) => sum + p.healthYen);
  int get nursingYen => people.fold(0, (sum, p) => sum + p.nursingYen);
  int get childSupportYen =>
      people.fold(0, (sum, p) => sum + p.childSupportYen);
  int get totalYen => healthYen + nursingYen + childSupportYen;

  /// No employer share is inferred. The quote is the whole insured household.
  Map<String, int> get employeePremiums => {
    'health_insurance': healthYen,
    'nursing_insurance': nursingYen,
    'child_support': childSupportYen,
  };
}

class ConstructionNhiCalculator {
  static const _medical = <ConstructionNhiMemberType, List<int>>{
    ConstructionNhiMemberType.corporateOwner: [
      9300,
      14800,
      20500,
      21200,
      21900,
      22100,
    ],
    ConstructionNhiMemberType.corporateEmployee: [
      9200,
      14700,
      20400,
      21100,
      21800,
      22000,
    ],
    ConstructionNhiMemberType.soleProprietor: [
      8800,
      13900,
      17900,
      18900,
      19500,
      19700,
    ],
    ConstructionNhiMemberType.soleProprietorEmployee: [
      8200,
      12900,
      17500,
      18400,
      19000,
      19200,
    ],
    ConstructionNhiMemberType.independentContractor: [
      8800,
      13900,
      17900,
      18900,
      19500,
      19700,
    ],
  };
  static const _elderly = [2500, 3200, 4500, 5000, 5200, 5400];

  /// A full insured month; mid-year enrolment must use its own month.
  /// Maternity/disaster reductions require the society's confirmed notice.
  ConstructionNhiQuote calculate({
    required DateTime insuranceMonth,
    required ConstructionNhiMemberType memberType,
    required ConstructionNhiPerson member,
    List<ConstructionNhiPerson> family = const [],
    bool specialReduction = false,
  }) {
    if (insuranceMonth.day != 1) {
      throw ArgumentError('An insurance month must start on the first day');
    }
    final month = DateTime.utc(insuranceMonth.year, insuranceMonth.month);
    final fiscalYear = month.month >= 4 ? month.year : month.year - 1;
    if (fiscalYear != 2026) {
      throw UnsupportedError(
        'No verified table for this insurance fiscal year',
      );
    }
    if (specialReduction) {
      throw UnsupportedError('Use the confirmed reduction notice');
    }
    final everyone = [member, ...family];
    if (everyone.map((p) => p.id).toSet().length != everyone.length) {
      throw ArgumentError('Duplicate insured person');
    }
    if (family.length > 30) {
      throw ArgumentError('Too many insured family members');
    }
    for (final p in everyone) {
      if (_monthIndex(p.birthDate) > _monthIndex(month)) {
        throw ArgumentError(
          'An insured person cannot be born after this month',
        );
      }
      if (_monthIndex(
            DateTime.utc(
              p.birthDate.year + 75,
              p.birthDate.month,
              p.birthDate.day,
            ),
          ) <=
          _monthIndex(month)) {
        throw UnsupportedError(
          'Age 75 transition requires the confirmed notice',
        );
      }
    }
    final fiscalDate = DateTime.utc(fiscalYear, 4, 1);
    final age = _ageOn(member.birthDate, fiscalDate);
    final band = _memberBand(age);
    final output = <ConstructionNhiPremium>[
      ConstructionNhiPremium(
        personId: member.id,
        medicalYen: _medical[memberType]![band],
        elderlySupportYen: _elderly[band],
        childSupportYen: age >= 18 ? 400 : 0,
        nursingYen: _nursing(member.birthDate, month) ? 3900 : 0,
      ),
    ];

    // The society exempts the youngest family members first beyond four.
    // Nursing premiums remain payable even for an exempt family member.
    final youngest = [...family]
      ..sort((a, b) {
        final date = b.birthDate.compareTo(a.birthDate);
        return date != 0 ? date : a.id.compareTo(b.id);
      });
    final exempt = youngest
        .take(family.length > 4 ? family.length - 4 : 0)
        .map((p) => p.id)
        .toSet();
    for (final p in family) {
      final familyAge = _ageOn(p.birthDate, fiscalDate);
      final noBase = exempt.contains(p.id);
      output.add(
        ConstructionNhiPremium(
          personId: p.id,
          medicalYen: noBase
              ? 0
              : familyAge < 6
              ? 5000
              : familyAge < 23
              ? 6000
              : familyAge < 65
              ? 6300
              : 6500,
          elderlySupportYen: noBase ? 0 : 2500,
          childSupportYen: noBase || familyAge < 18 ? 0 : 400,
          nursingYen: _nursing(p.birthDate, month) ? 3900 : 0,
          familyBaseExempt: noBase,
        ),
      );
    }
    return ConstructionNhiQuote(
      insuranceMonth: month,
      memberType: memberType,
      people: output,
    );
  }

  static int _memberBand(int age) => age < 20
      ? 0
      : age < 30
      ? 1
      : age < 40
      ? 2
      : age < 55
      ? 3
      : age < 65
      ? 4
      : 5;
  static int _ageOn(DateTime birth, DateTime date) {
    var age = date.year - birth.year;
    if (date.month < birth.month ||
        (date.month == birth.month && date.day < birth.day)) {
      age--;
    }
    return age < 0 ? 0 : age;
  }

  static DateTime _attainmentDay(DateTime birth, int age) => DateTime.utc(
    birth.year + age,
    birth.month,
    birth.day,
  ).subtract(const Duration(days: 1));
  static int _monthIndex(DateTime date) => date.year * 12 + date.month;
  static bool _nursing(DateTime birth, DateTime month) =>
      _monthIndex(month) >= _monthIndex(_attainmentDay(birth, 40)) &&
      _monthIndex(month) < _monthIndex(_attainmentDay(birth, 65));
}

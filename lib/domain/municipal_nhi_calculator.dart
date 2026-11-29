/// Deliberately restricted municipal NHI quote. Never a payroll deduction.
/// Income is the previous year's total income AFTER income-specific expenses,
/// NOT salary receipts or monthly gross pay. Only Sumida FY2026 is verified.
enum MunicipalNhiStatus { estimate, requiresNotice, unsupported }

class MunicipalNhiMember {
  const MunicipalNhiMember({
    required this.id,
    required this.birthDate,
    required this.previousYearIncomeYen,
    required this.declared,
    this.joinedOn,
    this.leftOn,
  });
  final String id;
  final DateTime birthDate;
  final int? previousYearIncomeYen;
  final bool declared;
  final DateTime? joinedOn;

  /// Qualification loss date; this is not the last covered date.
  final DateTime? leftOn;
}

class MunicipalNhiHousehold {
  const MunicipalNhiHousehold({
    required this.municipalityCode,
    required this.fiscalYear,
    required this.members,
    required this.reductionJudgmentIncomeYen,
    required this.salaryPensionRecipientCount,
    required this.allHouseholdIncomeDeclared,
    this.formerInsuredCount = 0,
    this.specialCases = const [],
  });
  final String municipalityCode;
  final int fiscalYear;
  final List<MunicipalNhiMember> members;

  /// Official reduction-judgment income includes noninsured household head and
  /// former insured persons as applicable. Do not infer it from member incomes.
  final int? reductionJudgmentIncomeYen;
  final int salaryPensionRecipientCount;
  final bool allHouseholdIncomeDeclared;
  final int formerInsuredCount;

  /// Nonvoluntary unemployment, maternity, disasters, dedicated-family-worker
  /// income, pension adjustments, special assessments etc require a notice.
  final List<String> specialCases;
}

class MunicipalNhiQuote {
  const MunicipalNhiQuote({
    required this.status,
    required this.notices,
    this.annualEstimateYen,
    this.components = const {},
    this.equalLevyReductionPercent,
    this.enrollmentMonths = const {},
  });
  final MunicipalNhiStatus status;
  final int? annualEstimateYen;
  final Map<String, int> components;
  final int? equalLevyReductionPercent;
  final Map<String, int> enrollmentMonths;
  final List<String> notices;
  int? get payrollDeductionYen => null;
  List<String> get sourceUrls => const [
    'https://www.city.sumida.lg.jp/kurashi/kenkouhoken/kokuminkenkouhoken/kokuhoryoukeisan.html',
    'https://www.city.sumida.lg.jp/faq/kurashi/kenkouhoken/kokuminkenkouhoken/512.html',
    'https://www.city.sumida.lg.jp/wkg/reiki_int/reiki_honbun/g108RG00000434.html',
  ];
}

/// Qualification starts in the acquisition month and ends before the loss
/// month (Sumida ordinance19). No installment schedule is inferred from this.
int municipalNhiEnrollmentMonths(MunicipalNhiMember member, int fiscalYear) {
  final start = DateTime(fiscalYear, 4);
  final finish = DateTime(fiscalYear + 1, 4);
  final joined = member.joinedOn;
  final left = member.leftOn;
  return List.generate(12, (i) => DateTime(fiscalYear, 4 + i))
      .where(
        (month) =>
            !month.isBefore(start) &&
            month.isBefore(finish) &&
            (joined == null ||
                !month.isBefore(DateTime(joined.year, joined.month))) &&
            (left == null || month.isBefore(DateTime(left.year, left.month))),
      )
      .length;
}

DateTime _attains(MunicipalNhiMember member, int years) => DateTime(
  member.birthDate.year + years,
  member.birthDate.month,
  member.birthDate.day,
).subtract(const Duration(days: 1));

int municipalNhiCareMonths(MunicipalNhiMember member, int fiscalYear) {
  final forty = _attains(member, 40), sixtyFive = _attains(member, 65);
  final first = DateTime(forty.year, forty.month);
  final end = DateTime(sixtyFive.year, sixtyFive.month);
  return List.generate(
    12,
    (i) => DateTime(fiscalYear, 4 + i),
  ).where((m) => !m.isBefore(first) && m.isBefore(end)).length;
}

MunicipalNhiQuote quoteMunicipalNhi(MunicipalNhiHousehold input) {
  if (input.municipalityCode != '131075' || input.fiscalYear != 2026) {
    return const MunicipalNhiQuote(
      status: MunicipalNhiStatus.unsupported,
      notices: ['この自治体・年度の公式料率は未登録です。納入通知書を確認してください。'],
    );
  }
  final notices = <String>[];
  final months = <String, int>{};
  final ids = <String>{};
  final nextYear = DateTime(2027, 4);
  if (input.members.isEmpty || input.members.length > 100) {
    notices.add('加入世帯の人数を確認してください。');
  }
  if (!input.allHouseholdIncomeDeclared ||
      input.reductionJudgmentIncomeYen == null ||
      (input.reductionJudgmentIncomeYen ?? -1) < 0) {
    notices.add('世帯主等を含む軽減判定所得・申告状況の確認が必要です。');
  }
  if (input.salaryPensionRecipientCount < 0 ||
      input.formerInsuredCount < 0 ||
      input.salaryPensionRecipientCount >
          input.members.length + input.formerInsuredCount + 1) {
    notices.add('給与所得者等・旧国保被保険者の人数を確認してください。');
  }
  if (input.specialCases.isNotEmpty || input.formerInsuredCount > 0) {
    notices.add('特別な軽減・所得調整・旧被保険者の取扱いは納入通知書で確認してください。');
  }
  var incomeBase = 0, adultIncomeBase = 0, careIncomeBase = 0;
  var adults = 0, preschool = 0, careMembers = 0;
  for (final member in input.members) {
    if (member.id.trim().isEmpty || !ids.add(member.id)) {
      notices.add('加入者の識別情報が重複または未入力です。');
    }
    final enrolled = municipalNhiEnrollmentMonths(member, 2026);
    months[member.id] = enrolled;
    if (enrolled != 12 ||
        (member.joinedOn != null &&
            member.leftOn != null &&
            !member.leftOn!.isAfter(member.joinedOn!))) {
      notices.add('年度途中の加入・脱退は月割と更正通知の確認が必要です。');
    }
    // Late-elderly eligibility begins on the75th birthday itself. The legal
    // birthday-minus-one-day nursing rule applies only to40/65, not to75.
    final seventyFifthBirthday = DateTime(
      member.birthDate.year + 75,
      member.birthDate.month,
      member.birthDate.day,
    );
    if (!member.birthDate.isBefore(nextYear) ||
        seventyFifthBirthday.isBefore(nextYear)) {
      notices.add('生年月日・75歳到達と後期高齢者医療への切替を確認してください。');
    }
    if (!member.declared ||
        member.previousYearIncomeYen == null ||
        (member.previousYearIncomeYen ?? -1) < 0) {
      notices.add('前年の総所得金額等は未申告・不明のまま0円にできません。');
      continue;
    }
    final income = member.previousYearIncomeYen!;
    if (income > 24000000) {
      notices.add('高所得の基礎控除額は個別確認が必要です。43万円を固定適用しません。');
    }
    final base = income > 430000 ? income - 430000 : 0;
    incomeBase += base;
    // School-year reductions last through the March31 after attainment.
    final adult = !_attains(member, 18).isAfter(DateTime(2026, 3, 31));
    final isPreschool = _attains(member, 6).isAfter(DateTime(2026, 3, 31));
    if (adult) {
      adults++;
      adultIncomeBase += base;
    } else if (base > 0) {
      notices.add('18歳未満の所得割の取扱いは通知確認が必要です。');
    }
    if (isPreschool) preschool++;
    final careMonths = municipalNhiCareMonths(member, 2026);
    if (careMonths != 0 && careMonths != 12) {
      notices.add('40歳・65歳到達による介護分の月割を通知書で確認してください。');
    }
    if (careMonths == 12) {
      careMembers++;
      careIncomeBase += base;
    }
  }
  if (notices.isNotEmpty) {
    return MunicipalNhiQuote(
      status: MunicipalNhiStatus.requiresNotice,
      enrollmentMonths: Map.unmodifiable(months),
      notices: List.unmodifiable(notices.toSet()),
    );
  }
  final extra =
      (input.salaryPensionRecipientCount > 1
          ? input.salaryPensionRecipientCount - 1
          : 0) *
      100000;
  final count = input.members.length;
  final judgment = input.reductionJudgmentIncomeYen!;
  final reduction = judgment <= 430000 + extra
      ? 70
      : judgment <= 430000 + count * 310000 + extra
      ? 50
      : judgment <= 430000 + count * 570000 + extra
      ? 20
      : 0;
  final remaining = 100 - reduction;
  final medicalFlat = 47600 * remaining ~/ 100;
  final supportFlat = 17600 * remaining ~/ 100;
  final careFlat = 17800 * remaining ~/ 100;
  // Ordinance19-2 fixed adult child-support levy after reduction, not float.
  final childFlat = const {0: 1873, 20: 1498, 50: 936, 70: 561}[reduction]!;
  final numerators = <String, int>{
    'medical':
        (count * medicalFlat - preschool * (medicalFlat ~/ 2)) * 10000 +
        incomeBase * 751,
    'elderSupport':
        (count * supportFlat - preschool * (supportFlat ~/ 2)) * 10000 +
        incomeBase * 280,
    'care': careMembers * careFlat * 10000 + careIncomeBase * 243,
    'childSupport': adults * childFlat * 10000 + adultIncomeBase * 27,
  };
  final caps = {
    'medical': 670000,
    'elderSupport': 260000,
    'care': 170000,
    'childSupport': 30000,
  };
  final components = <String, int>{};
  for (final entry in numerators.entries) {
    final capped = entry.value > caps[entry.key]! * 10000
        ? caps[entry.key]! * 10000
        : entry.value;
    if (capped % 10000 != 0) {
      return MunicipalNhiQuote(
        status: MunicipalNhiStatus.requiresNotice,
        equalLevyReductionPercent: reduction,
        enrollmentMonths: Map.unmodifiable(months),
        notices: const ['1円未満の年額端数処理を当年度通知書で確認してください。納付期の10円端数処理を流用しません。'],
      );
    }
    components[entry.key] = capped ~/ 10000;
  }
  return MunicipalNhiQuote(
    status: MunicipalNhiStatus.estimate,
    annualEstimateYen: components.values.fold<int>(0, (a, b) => a + b),
    components: Map.unmodifiable(components),
    equalLevyReductionPercent: reduction,
    enrollmentMonths: Map.unmodifiable(months),
    notices: const [
      '墨田区・令和8年度の通年試算です。正式額は納入通知書を確認してください。',
      '年額は納付期別額・給与月額ではありません。給与控除額は自動設定しません。',
    ],
  );
}

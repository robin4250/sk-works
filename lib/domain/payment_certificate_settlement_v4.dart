/// Saved, verified settlement amounts. Missing historical envelopes remain legacy.
/// Malformed envelopes must never be rendered as a zero deduction.
class PaymentCertificateSettlementV4 {
  const PaymentCertificateSettlementV4._(
    this.partnerCompanyId,
    this.month,
    this.grossYen,
    this.personalSocialYen,
    this.employerSocialYen,
    this.membershipYen,
    this.netYen,
    this.specialSalaryGrossYen,
  );
  final String partnerCompanyId;
  final String month;
  final int grossYen;
  final int personalSocialYen;
  final int employerSocialYen;
  final int membershipYen;
  final int netYen;
  final int specialSalaryGrossYen;
  int get deductionsYen =>
      personalSocialYen + employerSocialYen + membershipYen;

  static PaymentCertificateSettlementV4? parse(
    Map<String, dynamic> snapshot, {
    required String partnerId,
    required String month,
    required int grossYen,
    required int deductionsYen,
    required int netYen,
  }) {
    if (!snapshot.containsKey('settlement_v4')) return null;
    final value = snapshot['settlement_v4'];
    if (value is! Map ||
        value['policy_version'] != 4 ||
        value['verified'] != true ||
        value['partner_company_id'] != partnerId ||
        value['month'] != month ||
        value['source_reference'] is! String ||
        (value['source_reference'] as String).isEmpty) {
      throw StateError('支払証明の精算根拠を確認できません。');
    }
    int amount(String key, {bool signed = false}) {
      final n = value[key];
      if (n is! int || n < (signed ? -2147483648 : 0) || n > 2147483647) {
        throw StateError('支払証明の精算金額が不正です。');
      }
      return n;
    }

    final result = PaymentCertificateSettlementV4._(
      partnerId,
      month,
      amount('gross_yen'),
      amount('personal_social_yen'),
      amount('employer_social_yen'),
      amount('membership_yen'),
      amount('net_yen', signed: true),
      amount('special_salary_gross_yen'),
    );
    if (result.membershipYen > 10000 ||
        result.grossYen != grossYen ||
        result.deductionsYen != deductionsYen ||
        result.netYen != netYen ||
        result.grossYen - result.deductionsYen != result.netYen ||
        value['special_salary_principal_deducted_yen'] != 0 ||
        value['income_tax_recovered_yen'] != 0) {
      throw StateError('支払証明と精算内訳が一致しません。');
    }
    return result;
  }
}

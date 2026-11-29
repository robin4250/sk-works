/// A saved financial snapshot, independent of the issuer's contract wording.
class ContractSettlement {
  const ContractSettlement._(
    this.partnerId,
    this.month,
    this.lines,
    this.totalYen,
  );
  final String partnerId, month;
  final List<ContractSettlementLine> lines;
  final int totalYen;

  static ContractSettlement? parse(
    Map<String, dynamic> snapshot, {
    required String companyId,
    required String partnerId,
    required String month,
    required int deductionsYen,
  }) {
    if (!snapshot.containsKey('contract_settlement_v1')) return null;
    final raw = snapshot['contract_settlement_v1'];
    if (raw is! Map ||
        raw['version'] != 1 ||
        raw['blocked'] != false ||
        raw['company_id'] != companyId ||
        raw['partner_id'] != partnerId ||
        raw['month'] != '$month-01' ||
        raw['settings_revision'] is! int ||
        (raw['settings_revision'] as int) < 1 ||
        raw['lines'] is! List ||
        raw['total_yen'] is! int ||
        (raw['total_yen'] as int) < 0 ||
        (raw['total_yen'] as int) > deductionsYen) {
      throw const FormatException('契約精算の対象月・会社・計算根拠が一致しません。');
    }
    final lines = <ContractSettlementLine>[];
    final sources = <String>{};
    for (final item in raw['lines'] as List) {
      if (item is! Map ||
          item['name'] is! String ||
          (item['name'] as String).trim().isEmpty ||
          item['reason'] is! String ||
          (item['reason'] as String).trim().isEmpty ||
          item['amount_yen'] is! int ||
          (item['amount_yen'] as int) < 0 ||
          (item['amount_yen'] as int) > 2147483647 ||
          !const [
            'fixed',
            'payroll_social',
            'payroll_employer_social',
            'payroll_custom_deduction',
          ].contains(item['source'])) {
        throw const FormatException('契約精算の内訳を確認できません。');
      }
      final source = item['source'] as String;
      final key =
          '$source:${source == 'fixed' ? item['name'] : item['source_key'] ?? ''}';
      if (!sources.add(key)) throw const FormatException('契約精算の参照元が重複しています。');
      if (source != 'fixed') {
        final reference = item['source_reference'];
        if (reference is! Map ||
            reference['statement_id'] is! String ||
            (reference['statement_id'] as String).isEmpty ||
            reference['revision'] is! int ||
            (reference['revision'] as int) < 1 ||
            reference['detail_md5'] is! String ||
            !RegExp(r'^[0-9a-f]{32}$')
                .hasMatch(reference['detail_md5'] as String)) {
          throw const FormatException('精算元の明細と版を確認できません。');
        }
      }
      lines.add(
        ContractSettlementLine(
          item['name'] as String,
          item['reason'] as String,
          item['amount_yen'] as int,
          sourceKey:
              source == 'payroll_employer_social' &&
                  (item['source_key'] == null || item['source_key'] == '')
              ? source
              : '',
        ),
      );
    }
    final total = lines.fold<int>(0, (sum, item) => sum + item.amountYen);
    if (total != raw['total_yen']) {
      throw const FormatException('契約精算の合計が一致しません。');
    }
    return ContractSettlement._(
      partnerId,
      month,
      List.unmodifiable(lines),
      total,
    );
  }
}

class ContractSettlementLine {
  const ContractSettlementLine(
    this.name,
    this.reason,
    this.amountYen, {
    this.sourceKey = '',
  });
  final String name, reason, sourceKey;
  final int amountYen;
}

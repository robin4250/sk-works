import '../../domain/company_seal_snapshot.dart';
import '../../domain/invoice_engine.dart';
import '../../domain/rate_formula_settings.dart';
import 'line_historical_amount_preview.dart';

bool historicalInvoiceEditableMonth(DateTime month) {
  final index = month.year * 12 + month.month;
  return index >= 2025 * 12 + 1 && index <= 2026 * 12 + 9;
}

String historicalInvoiceNumber(DateTime month) {
  if (!historicalInvoiceEditableMonth(month)) {
    throw const FormatException('対象期間は2025年1月〜2026年9月です。');
  }
  return (1120 + (month.year - 2025) * 12 + month.month - 1).toString().padLeft(
    6,
    '0',
  );
}

class HistoricalInvoiceEditLine {
  const HistoricalInvoiceEditLine({
    required this.id,
    required this.label,
    required this.quantity,
    required this.unitPriceYen,
    this.category = '',
  });
  final String id, label, category;
  final double quantity;
  final int unitPriceYen;
  HistoricalInvoiceEditLine copyWith({double? quantity, int? unitPriceYen}) =>
      HistoricalInvoiceEditLine(
        id: id,
        label: label,
        category: category,
        quantity: quantity ?? this.quantity,
        unitPriceYen: unitPriceYen ?? this.unitPriceYen,
      );
  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'quantity': quantity,
    'unit_price_yen': unitPriceYen,
    'category': category,
  };
  factory HistoricalInvoiceEditLine.fromJson(Map<String, dynamic> row) {
    final q = row['quantity'], price = row['unit_price_yen'];
    if (row['id'] is! String ||
        row['label'] is! String ||
        q is! num ||
        !q.isFinite ||
        q < 0 ||
        q > 1000000 ||
        price is! int ||
        price < 0 ||
        price > 100000000) {
      throw const FormatException('数量・単価を確認してください。');
    }
    return HistoricalInvoiceEditLine(
      id: row['id'] as String,
      label: row['label'] as String,
      quantity: q.toDouble(),
      unitPriceYen: price,
      category: row['category']?.toString() ?? '',
    );
  }
}

class HistoricalInvoiceEditSite {
  const HistoricalInvoiceEditSite({
    required this.id,
    required this.name,
    required this.lines,
  });
  final String id, name;
  final List<HistoricalInvoiceEditLine> lines;
  HistoricalInvoiceEditSite copyWith({
    String? name,
    List<HistoricalInvoiceEditLine>? lines,
  }) => HistoricalInvoiceEditSite(
    id: id,
    name: name ?? this.name,
    lines: lines ?? this.lines,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'lines': lines.map((line) => line.toJson()).toList(),
  };
  factory HistoricalInvoiceEditSite.fromJson(Map<String, dynamic> row) {
    if (row['id'] is! String ||
        row['name'] is! String ||
        (row['name'] as String).trim().isEmpty ||
        (row['name'] as String).length > 500 ||
        row['lines'] is! List) {
      throw const FormatException('現場名を確認してください。');
    }
    final lines = [
      for (final line in row['lines'] as List)
        HistoricalInvoiceEditLine.fromJson(
          Map<String, dynamic>.from(line as Map),
        ),
    ];
    if (lines.length > 1000 ||
        lines.map((line) => line.id).toSet().length != lines.length) {
      throw const FormatException('明細を確認してください。');
    }
    return HistoricalInvoiceEditSite(
      id: row['id'] as String,
      name: row['name'] as String,
      lines: List.unmodifiable(lines),
    );
  }
}

/// An editable document, separate from the original LINE attendance candidates.
class LineHistoricalInvoiceEdit {
  const LineHistoricalInvoiceEdit({required this.month, required this.sites});
  static const customerName = '株式会社秀中';
  final DateTime month;
  final List<HistoricalInvoiceEditSite> sites;

  static List<HistoricalInvoiceEditLine> _initialLines(
    SiteInvoiceCalculation site,
  ) {
    final result = [
      for (var i = 0; i < site.lines.length; i++)
        HistoricalInvoiceEditLine(
          id: '$i',
          label: const ['作業（day）', '作業（デイ）'].contains(site.lines[i].label)
              ? '通常作業'
              : site.lines[i].label,
          quantity: site.lines[i].quantity,
          unitPriceYen: site.lines[i].unitPriceYen,
          category: site.lines[i].category,
        ),
    ];
    final base = site.lines.isEmpty ? 32800 : site.lines.first.unitPriceYen;
    final defaults = {
      '残業': const RateFormulaSettings().overtime(base),
      '早出': const RateFormulaSettings().early(base),
      '鉄骨手当': 3000,
      'PC手当': 3000,
    };
    for (final entry in defaults.entries) {
      if (!result.any((line) => line.label == entry.key)) {
        result.add(
          HistoricalInvoiceEditLine(
            id: 'extra:${entry.key}',
            label: entry.key,
            quantity: 0,
            unitPriceYen: entry.value,
          ),
        );
      }
    }
    return result;
  }

  factory LineHistoricalInvoiceEdit.fromPreview(
    DateTime month,
    LineHistoricalAmountPreview preview,
  ) {
    historicalInvoiceNumber(month);
    return LineHistoricalInvoiceEdit(
      month: DateTime(month.year, month.month),
      sites: [
        for (final site in preview.calculations)
          HistoricalInvoiceEditSite(
            id: site.siteId,
            name: site.siteName,
            lines: _initialLines(site),
          ),
      ],
    );
  }

  LineHistoricalInvoiceEdit withSite(
    int index,
    HistoricalInvoiceEditSite site,
  ) => LineHistoricalInvoiceEdit(
    month: month,
    sites: [
      for (var i = 0; i < sites.length; i++) i == index ? site : sites[i],
    ],
  );

  Map<String, dynamic> toJson() => {
    'version': 1,
    'month': '${month.year}-${month.month.toString().padLeft(2, '0')}-01',
    'customer_name': customerName,
    'invoice_number': historicalInvoiceNumber(month),
    'sites': sites.map((site) => site.toJson()).toList(),
  };

  factory LineHistoricalInvoiceEdit.fromJson(Map<String, dynamic> row) {
    final month = DateTime.tryParse(row['month']?.toString() ?? '');
    if (row['version'] != 1 ||
        month == null ||
        month.day != 1 ||
        !historicalInvoiceEditableMonth(month) ||
        row['customer_name'] != customerName ||
        row['invoice_number'] != historicalInvoiceNumber(month) ||
        row['sites'] is! List) {
      throw const FormatException('保存した請求書の対象月・請求先を確認してください。');
    }
    final sites = [
      for (final site in row['sites'] as List)
        HistoricalInvoiceEditSite.fromJson(
          Map<String, dynamic>.from(site as Map),
        ),
    ];
    if (sites.isEmpty ||
        sites.length > 1000 ||
        sites.map((site) => site.id).toSet().length != sites.length) {
      throw const FormatException('現場の明細を確認してください。');
    }
    return LineHistoricalInvoiceEdit(
      month: month,
      sites: List.unmodifiable(sites),
    );
  }

  InvoiceCalculationResult invoice({
    CompanySealSnapshot seal = CompanySealSnapshot.legacy,
    String? readinessError,
  }) {
    final calculated = [
      for (final site in sites)
        SiteInvoiceCalculation(
          siteId: site.id,
          siteName: site.name,
          lines: [
            for (final line in site.lines.where((line) => line.quantity != 0))
              InvoiceLine(
                label: line.label,
                quantity: line.quantity,
                unitPriceYen: line.unitPriceYen,
                category: line.category,
              ),
          ],
          welfareRateBps: 1500,
        ),
    ];
    // Preserve the existing monthly preview's per-site tax rounding.
    final tax = calculated.fold<int>(
      0,
      (sum, site) => sum + (site.subtotalYen * .10).round(),
    );
    return InvoiceEngine.calculate(
      customerId: customerName,
      billingPeriod: '${month.year}年${month.month}月',
      detailMode: InvoiceDetailMode.siteBreakdownOnInvoice,
      sites: calculated,
      taxRateBps: 1000,
      invoiceNumber: historicalInvoiceNumber(month),
      taxYenOverride: tax,
      companySealSnapshot: seal,
      outputReadinessError: readinessError,
    );
  }
}

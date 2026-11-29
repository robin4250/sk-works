import 'company_document_contact.dart';
import 'company_seal_snapshot.dart';
import 'expense_cost_snapshot.dart';
import 'trade_document_adjustment_snapshot.dart';

enum InvoiceDetailMode {
  consolidatedOnly,
  siteBreakdownOnInvoice,
  siteDetailAttachment,
}

class InvoiceLine {
  const InvoiceLine({
    required this.label,
    required this.quantity,
    required this.unitPriceYen,
    this.siteLabel = '',
    this.workContent,
    this.unitPriceText,
    this.amountYenOverride,
    this.category = '',
  });

  final String label;
  final double quantity;
  final int unitPriceYen;
  final String siteLabel;
  final String? workContent;
  final String? unitPriceText;
  final int? amountYenOverride;
  final String category;

  String get displayWorkContent =>
      (workContent ?? '').trim().isEmpty ? label : workContent!;

  int get amountYen => amountYenOverride ?? (quantity * unitPriceYen).round();
}

class SiteInvoiceCalculation {
  factory SiteInvoiceCalculation.fromSavedDetails({
    required String siteId,
    required String siteName,
    required List<InvoiceLine> lines,
    int manualAdjustmentYen = 0,
    int welfareRateBps = 0,
    int? subtotalYen,
  }) {
    bool welfare(InvoiceLine line) =>
        line.category == 'welfare' ||
        const ['法定福利費', '福利厚生費'].contains(
          line.displayWorkContent.replaceAll(RegExp(r'[（）()]'), '').trim(),
        );
    bool tax(InvoiceLine line) =>
        line.category == 'tax' ||
        line.displayWorkContent.replaceAll(RegExp(r'[（）()]'), '').trim() ==
            '消費税';
    final welfareLines = lines.where(welfare).toList();
    final hasSavedCharges = welfareLines.isNotEmpty || lines.any(tax);
    return SiteInvoiceCalculation(
      siteId: siteId,
      siteName: siteName,
      lines: lines,
      manualAdjustmentYen: manualAdjustmentYen,
      welfareRateBps: welfareRateBps,
      baseAmountYenOverride: hasSavedCharges
          ? lines
                    .where((line) => !welfare(line) && !tax(line))
                    .fold<int>(0, (sum, line) => sum + line.amountYen) +
                manualAdjustmentYen
          : null,
      welfareAmountYenOverride: welfareLines.isEmpty
          ? null
          : welfareLines.fold<int>(0, (sum, line) => sum + line.amountYen),
      subtotalYenOverride: subtotalYen,
    );
  }
  const SiteInvoiceCalculation({
    required this.siteId,
    required this.siteName,
    required this.lines,
    this.manualAdjustmentYen = 0,
    this.welfareRateBps = 0,
    this.baseAmountYenOverride,
    this.welfareAmountYenOverride,
    this.subtotalYenOverride,
  });

  final String siteId;
  final String siteName;
  final List<InvoiceLine> lines;
  final int manualAdjustmentYen;

  /// Basis points. Example: 150 = 1.5%.
  final int welfareRateBps;
  // Saved automatic details can already contain welfare and tax rows.
  // Preserve their recorded amounts instead of applying the rate twice.
  final int? baseAmountYenOverride;
  final int? welfareAmountYenOverride;
  final int? subtotalYenOverride;

  int get baseAmountYen =>
      baseAmountYenOverride ??
      lines.fold<int>(0, (sum, line) => sum + line.amountYen) +
          manualAdjustmentYen;

  int get welfareAmountYen =>
      welfareAmountYenOverride ??
      (baseAmountYen * welfareRateBps / 10000).round();

  int get subtotalYen =>
      subtotalYenOverride ?? baseAmountYen + welfareAmountYen;
}

class InvoiceCalculationResult {
  const InvoiceCalculationResult({
    required this.customerId,
    required this.billingPeriod,
    required this.detailMode,
    required this.siteCalculations,
    required this.taxRateBps,
    this.customerPostalCode = '',
    this.customerAddress = '',
    this.customerPhone = '',
    this.invoiceId = '',
    this.documentUpdatedAt,
    this.outputReadinessError,
    this.routeQuantityPending = false,
    this.routeSourcePending = false,
    this.emptyAfterAttendanceMove = false,
    this.companySealSnapshot = CompanySealSnapshot.legacy,
    this.invoiceNumber = '',
    this.issueDate,
    this.periodStart,
    this.periodEnd,
    this.subtotalYenOverride,
    this.taxYenOverride,
    this.grandTotalYenOverride,
    this.expenseCost = const ExpenseCostSnapshot.none(),
    this.documentAdjustments = const [],
    this.documentContacts = const [],
    this.documentContactsFrozen = false,
  });

  final String customerId;
  final String billingPeriod;
  final String customerPostalCode;
  final String customerAddress;
  final String customerPhone;
  final InvoiceDetailMode detailMode;
  final List<SiteInvoiceCalculation> siteCalculations;

  /// Basis points. Example: 1000 = 10%.
  final int taxRateBps;
  final String invoiceId;
  final String? documentUpdatedAt;

  /// A readable saved invoice can still require current settings before output.
  final String? outputReadinessError;

  /// Read-only saved status; pending quantities are not a finalized zero amount.
  final bool routeQuantityPending;
  final bool routeSourcePending;
  final bool emptyAfterAttendanceMove;
  bool get amountPending => routeQuantityPending || routeSourcePending;
  final CompanySealSnapshot companySealSnapshot;
  final List<CompanyDocumentContact> documentContacts;
  final bool documentContactsFrozen;
  final String invoiceNumber;
  final DateTime? issueDate;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final int? subtotalYenOverride;
  final int? taxYenOverride;
  final int? grandTotalYenOverride;
  final ExpenseCostSnapshot expenseCost;
  final List<SavedTradeDocumentAdjustment> documentAdjustments;
  int get expenseExtraAmountYen => expenseCost.amountYen;

  int get subtotalYen =>
      subtotalYenOverride ??
      siteCalculations.fold<int>(0, (sum, site) => sum + site.subtotalYen);

  int get taxYen =>
      taxYenOverride ?? (subtotalYen * taxRateBps / 10000).round();

  int get grandTotalYen =>
      grandTotalYenOverride ?? subtotalYen + taxYen + expenseExtraAmountYen;
}

class InvoiceEngine {
  const InvoiceEngine._();

  static InvoiceCalculationResult calculate({
    required String customerId,
    required String billingPeriod,
    required InvoiceDetailMode detailMode,
    required List<SiteInvoiceCalculation> sites,
    int taxRateBps = 1000,
    String customerPostalCode = '',
    String customerAddress = '',
    String customerPhone = '',
    String invoiceId = '',
    String? documentUpdatedAt,
    String? outputReadinessError,
    bool routeQuantityPending = false,
    bool routeSourcePending = false,
    bool emptyAfterAttendanceMove = false,
    CompanySealSnapshot companySealSnapshot = CompanySealSnapshot.legacy,
    List<CompanyDocumentContact> documentContacts = const [],
    bool documentContactsFrozen = false,
    String invoiceNumber = '',
    DateTime? issueDate,
    DateTime? periodStart,
    DateTime? periodEnd,
    int? subtotalYenOverride,
    int? taxYenOverride,
    int? grandTotalYenOverride,
    ExpenseCostSnapshot expenseCost = const ExpenseCostSnapshot.none(),
    List<SavedTradeDocumentAdjustment> documentAdjustments = const [],
  }) {
    if (customerId.trim().isEmpty) {
      throw ArgumentError.value(customerId, 'customerId', 'must not be empty');
    }
    if (billingPeriod.trim().isEmpty) {
      throw ArgumentError.value(
        billingPeriod,
        'billingPeriod',
        'must not be empty',
      );
    }
    // Zero-value automatic drafts may legitimately have no site calculations yet
    // when billing/customer settings are incomplete. Keep them loadable so the
    // UI can show the draft and guide the user to complete settings.
    if (taxRateBps < 0) {
      throw ArgumentError.value(taxRateBps, 'taxRateBps', 'must be >= 0');
    }

    for (final site in sites) {
      if (site.siteId.trim().isEmpty) {
        throw ArgumentError('siteId must not be empty');
      }
      if (site.siteName.trim().isEmpty) {
        throw ArgumentError('siteName must not be empty');
      }
      if (site.welfareRateBps < 0) {
        throw ArgumentError('welfareRateBps must be >= 0');
      }
      for (final line in site.lines) {
        final hasDisplayLabel =
            line.label.trim().isNotEmpty ||
            line.siteLabel.trim().isNotEmpty ||
            (line.workContent ?? '').trim().isNotEmpty;
        if (!hasDisplayLabel) {
          throw ArgumentError('invoice line must have display content');
        }
        if (line.quantity < 0) {
          throw ArgumentError('line quantity must be >= 0');
        }
      }
    }

    return InvoiceCalculationResult(
      customerId: customerId,
      customerPostalCode: customerPostalCode,
      customerAddress: customerAddress,
      customerPhone: customerPhone,
      billingPeriod: billingPeriod,
      detailMode: detailMode,
      siteCalculations: List.unmodifiable(sites),
      taxRateBps: taxRateBps,
      invoiceId: invoiceId,
      documentUpdatedAt: documentUpdatedAt,
      outputReadinessError: outputReadinessError,
      routeQuantityPending: routeQuantityPending,
      routeSourcePending: routeSourcePending,
      emptyAfterAttendanceMove: emptyAfterAttendanceMove,
      companySealSnapshot: companySealSnapshot,
      documentContacts: documentContacts,
      documentContactsFrozen: documentContactsFrozen,
      invoiceNumber: invoiceNumber,
      issueDate: issueDate,
      periodStart: periodStart,
      periodEnd: periodEnd,
      subtotalYenOverride: subtotalYenOverride,
      taxYenOverride: taxYenOverride,
      grandTotalYenOverride: grandTotalYenOverride,
      expenseCost: expenseCost,
      documentAdjustments: List.unmodifiable(documentAdjustments),
    );
  }
}

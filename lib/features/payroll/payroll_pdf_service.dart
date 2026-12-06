import '../../branding/company_logo113.dart';
import '../../branding/company_logo_pdf113.dart';
import '../shared/company_document_contacts_pdf.dart';
import '../../domain/company_document_contact.dart';
import 'employment_contract_layout.dart';
import 'dart:convert';
import '../expenses/expense_document_repository.dart';
import 'payroll_recorded_income_tax_evidence.dart';
import '../expenses/expense_detail_pdf.dart';
import '../../domain/company_seal_snapshot.dart';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'payroll_statement_repository.dart';
import 'own_draft_bank_admission.dart';
import 'payroll_recorded_tax_amounts.dart';
import 'payroll_insurance_calculation_evidence.dart';
import 'payroll_recorded_unit_evidence.dart';
import 'payroll_position_transfer.dart';
import '../shared/company_seal_pdf.dart';

class PayrollPdfService {
  const PayrollPdfService._();

  static Future<Uint8List> buildPdf(
    PayrollStatementRecord statement, {
    ExpenseDocumentDetails? expenseDetails,
    PdfPageFormat format = PdfPageFormat.a4,
    pw.Font? regularFont,
    pw.Font? boldFont,
    PayrollEmploymentContractPage? employmentContract,
  }) async {
    await CompanyLogo113.ensureLoaded();
    if (employmentContract != null && !employmentContract.matches(statement)) {
      throw StateError('確定済みの給与明細に対応する雇用契約書を確認できません。');
    }
    void checkOwnBank() {
      if (statement.isDraft &&
          statement.ownDraftBankPurpose &&
          statement.ownDraftBankAdmission?.permits(
                statement.id,
                statement.revision,
              ) !=
              true) {
        throw StateError('個人口座を確認できません。給与金額は保持しています。');
      }
    }

    checkOwnBank();
    if (statement.detail['tax_calculation'] is Map &&
        (statement.detail['tax_calculation'] as Map)['blocked'] == true) {
      throw StateError('税計算の条件を確認してください。未計算の明細は出力できません。');
    }
    final expenses =
        expenseDetails ??
        await ExpenseDocumentRepository.load(
          ExpenseDocument.payroll,
          statement.id,
          statement.periodEnd,
          revision: statement.revision,
        );
    final regular = regularFont ?? await PdfGoogleFonts.notoSansJPRegular();
    final bold = boldFont ?? await PdfGoogleFonts.notoSansJPBold();
    final seal = CompanySealSnapshot.fromJson(
      statement.detail['company_seal_snapshot'],
    );
    final sealFont = statement.detail['company_seal_enabled'] == false
        ? regular
        : await CompanySealPdf.loadStyleFont(seal.style);
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final sourceDetail = statement.managementBankHidden
        ? {
            ...sanitizeOwnDraftBank(statement.detail),
            'bank_account': <String, dynamic>{},
          }
        : statement.isDraft && statement.ownDraftBankPurpose
        ? {
            ...sanitizeOwnDraftBank(statement.detail),
            'bank_account': statement.ownDraftBankAdmission!.bankFor(
              statement.id,
              statement.revision,
            ),
          }
        : statement.detail;
    final detail = detailWithRecordedPayrollInsurance(
      sourceDetail,
      month:
          '${statement.periodStart.year.toString().padLeft(4, '0')}-'
          '${statement.periodStart.month.toString().padLeft(2, '0')}-01',
    );
    final earnings = _pick(detail, const ['基本給', '残業手当', '交通費', '出勤に基づく支給額']);
    final deductions = _pick(detail, const [
      '健康保険料',
      '介護保険料',
      '厚生年金保険',
      '雇用保険料',
      '子ども・子育て支援金',
      '所得税',
      '住民税',
      '道具代',
      '社会保険',
    ]);

    final configuredEarnings = _configuredMoneyEntries(
      detail,
      key: 'custom_earnings',
    );
    final configuredDeductions = _configuredMoneyEntries(
      detail,
      key: 'custom_deductions',
    );
    final adjustmentEarnings = _customMoneyEntries(detail, direction: 1);
    final adjustmentDeductions = _customMoneyEntries(detail, direction: -1);
    // Legacy aggregate placeholders are intentionally not rendered. Every visible
    // earning/deduction must have an explicit item name.

    final legacyEarnings = <MapEntry<String, Object?>>[
      MapEntry<String, Object?>(
        '基本給',
        earnings['基本給'] ?? earnings['出勤に基づく支給額'],
      ),
      MapEntry<String, Object?>('残業手当', earnings['残業手当']),
      MapEntry<String, Object?>('交通費', earnings['交通費']),
      ...adjustmentEarnings.entries,
    ];
    final originalEarningEntries = _mergeMoneyEntries([
      ..._withoutConfiguredAliases(
        legacyEarnings,
        configuredEarnings,
        independentUnits: _unitBaseMoney(detail, section: 'earning'),
      ),
      ...configuredEarnings.entries,
    ]);

    final transfer = payrollPositionTransfer(detail, originalEarningEntries);
    final earningEntries = transfer?.entries ?? originalEarningEntries;
    final transferRequested =
        detail['position_transfer_snapshot'] is Map &&
        (detail['position_transfer_snapshot'] as Map)['enabled'] == true;
    final displayDetail = transfer == null
        ? <String, dynamic>{
            ...detail,
            if (transferRequested &&
                !validNonDailyPayrollPositionTransferSnapshot(detail))
              '_position_transfer_invalid': true,
          }
        : <String, dynamic>{
            ...detail,
            '_position_transfer_reallocated': transfer.rate == null,
            '_position_transfer_targets': transfer.reallocatedNames,
            '_position_transfer_rate': transfer.rate,
            '_position_transfer_days': transfer.days,
            '_position_transfer_average': transfer.isAverage,
          };

    final legacyDeductions = <MapEntry<String, Object?>>[
      MapEntry<String, Object?>(
        deductions['健康保険料'] == null ? '社会保険' : '健康保険料',
        deductions['健康保険料'] ?? deductions['社会保険'],
      ),
      // Named saved deductions stay deductions even without tax metadata.
      for (final name in const ['介護保険料', '厚生年金保険', '雇用保険料', '子ども・子育て支援金'])
        MapEntry<String, Object?>(name, deductions[name]),
      MapEntry<String, Object?>('所得税', deductions['所得税']),
      MapEntry<String, Object?>('住民税', deductions['住民税']),
      MapEntry<String, Object?>('道具代', deductions['道具代']),
      ...adjustmentDeductions.entries.map(
        (entry) => MapEntry(entry.key, _asNumber(entry.value)?.abs() ?? 0),
      ),
    ];
    final deductionEntries = _mergeMoneyEntries([
      ..._withoutConfiguredAliases(
        legacyDeductions,
        configuredDeductions,
        independentUnits: _unitBaseMoney(detail, section: 'deduction'),
      ),
      ...configuredDeductions.entries,
    ]);

    final largestCount = earningEntries.length > deductionEntries.length
        ? earningEntries.length
        : deductionEntries.length;
    final pageCount = largestCount == 0 ? 1 : (largestCount + 14) ~/ 15;
    for (var pageIndex = 0; pageIndex < pageCount; pageIndex++) {
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(18, 18, 18, 18),
          build: (_) => _sheet(
            statement,
            sealFont: sealFont,
            fallbackFont: regular,
            detail: displayDetail,
            earningEntries: Map.fromEntries(
              earningEntries.entries.skip(pageIndex * 15).take(15),
            ),
            deductionEntries: Map.fromEntries(
              deductionEntries.entries.skip(pageIndex * 15).take(15),
            ),
            pageIndex: pageIndex,
            pageCount: pageCount,
          ),
        ),
      );
      if (pageIndex == 0 && employmentContract != null) {
        employmentContract.appendTo(document);
      }
      if (pageIndex == 0 && expenses != null) {
        ExpenseDetailPdf.append(
          document,
          claims: expenses.claims.forMonth(statement.periodEnd),
          kind: ExpenseDocument.payroll,
          subjectId: expenses.subjectId,
          regularFont: regular,
          boldFont: bold,
        );
      }
    }

    final bytes = await document.save();
    checkOwnBank();
    return bytes;
  }

  static Future<bool> printStatement(PayrollStatementRecord statement) {
    return Printing.layoutPdf(
      name:
          '${statement.monthLabel}_${statement.workerName}_${statement.documentLabel}.pdf',
      format: PdfPageFormat.a4,
      onLayout: (_) => buildPdf(statement),
    );
  }

  static String buildTextSnapshot(PayrollStatementRecord statement) =>
      '${statement.documentTitle}\n${statement.companyName}\n${statement.workerName}\n'
      '${statement.monthLabel}\n給与形態 ${_payTypeLabel(statement.detail)}\n${statement.reviewConfirmed ? '確認済み' : '未確認'}\n'
      '総支給額 ${statement.grossPay == 0 ? '' : _yen(statement.grossPay)}\n'
      '総控除額 ${statement.deductions == 0 ? '' : _yen(statement.deductions)}\n'
      '差引支給額 ${statement.netPay == 0 ? '' : _yen(statement.netPay)}';

  static pw.Widget _sheet(
    PayrollStatementRecord statement, {
    required pw.Font sealFont,
    required pw.Font fallbackFont,
    required Map<String, dynamic> detail,
    required Map<String, Object?> earningEntries,
    required Map<String, Object?> deductionEntries,
    required int pageIndex,
    required int pageCount,
  }) {
    final seal = CompanySealSnapshot.fromJson(detail['company_seal_snapshot']);
    final blue = PdfColor.fromHex('#178DE3');
    final paleBlue = PdfColor.fromHex('#EFF8FD');
    final red = PdfColor.fromHex('#EC4F79');
    final paleRed = PdfColor.fromHex('#FFF3F6');
    final green = PdfColor.fromHex('#318B61');
    final paleGreen = PdfColor.fromHex('#F0FAF4');

    const width = 519.275590551;
    final panelWidth = (width - 10) / 2;
    pw.Widget text(
      String value, {
      double size = 8,
      PdfColor? color,
      bool bold = false,
    }) => CompanyLogoPdf113.text(
      value,
      style: pw.TextStyle(
        fontSize: size,
        color: color,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    );
    pw.Widget at(double x, double y, double w, double h, pw.Widget child) =>
        pw.Positioned(
          left: x,
          top: y,
          child: pw.SizedBox(width: w, height: h, child: child),
        );
    pw.BoxDecoration box(
      PdfColor stroke, {
      PdfColor? fill,
      double radius = 5,
    }) => pw.BoxDecoration(
      color: fill,
      border: pw.Border.all(color: stroke, width: .5),
      borderRadius: pw.BorderRadius.circular(radius),
    );
    final light = PdfColor.fromHex('#83CBEA');
    final companyText = text(
      seal.registeredName(statement.companyName),
      size: 10,
      bold: true,
    );
    final savedBankBasis = detail['personal_bank_basis'];
    final companyBankCaption =
        statement.isDraft ||
            statement.managementBankHidden ||
            savedBankBasis is! Map
        ? null
        : switch (savedBankBasis['source_kind']) {
            'company_worker_unlinked_v1' => '会社登録の口座',
            'company_worker_inactive_v1' => '会社保管の\n精算口座',
            _ => null,
          };
    final bank = detail['bank_account'] is Map
        ? Map<String, dynamic>.from(detail['bank_account'] as Map)
        : detail;
    final bankFields = [
      [
        '銀行名',
        _first(bank, const ['bank_name', '銀行名']),
      ],
      [
        '支店名',
        _first(bank, const ['bank_branch', 'branch_name', '支店名']),
      ],
      [
        '口座種別',
        _first(bank, const ['bank_account_type', 'account_type', '口座種別']),
      ],
      [
        '口座番号',
        _first(bank, const ['bank_account_number', 'account_number', '口座番号']),
      ],
      [
        '口座名義',
        _first(bank, const ['bank_account_holder', 'account_holder', '口座名義']),
      ],
    ];
    final remarks = _first(detail, const ['備考', 'remarks', 'notes']);
    final leaveAllocation = _monthlyPaidLeaveAllocationNote(detail);
    final evidenceMonth =
        '${statement.periodStart.year.toString().padLeft(4, '0')}-${statement.periodStart.month.toString().padLeft(2, '0')}-01';
    final insuranceEvidence = PayrollInsuranceCalculationEvidence.fromDetail(
      detail,
      month: evidenceMonth,
    );
    final incomeEvidence = recordedPayrollIncomeTaxEvidence(
      detail,
      month: evidenceMonth,
      displayedAmount: (_asNumber(detail['所得税']) ?? 0).abs(),
    );
    final payType = _payTypeLabel(detail);
    return pw.Container(
      width: 559.275590551,
      height: 805.88976378,
      decoration: box(PdfColor.fromHex('#A8B8C8')),
      child: pw.Stack(
        children: [
          if (CompanyDocumentContact.parse(
            detail['company_document_contacts'],
          ).isNotEmpty)
            at(
              20,
              789.9,
              400,
              15,
              CompanyDocumentContactsPdf.build(
                CompanyDocumentContact.parse(
                  detail['company_document_contacts'],
                ),
                fontSize: 5.5,
                rowHeight: 7.5,
              ),
            ),
          if (pageCount > 1)
            at(
              450,
              790,
              89,
              10,
              text('${pageIndex + 1} / $pageCount', size: 6),
            ),
          at(
            20,
            29,
            180,
            34,
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Flexible(
                  child: pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 7),
                    child: companyText,
                  ),
                ),
                pw.Transform.translate(
                  offset: const PdfPoint(-4, 0),
                  child: detail['company_seal_enabled'] == false
                      ? pw.SizedBox(width: 32, height: 32)
                      : CompanySealPdf.build(
                          seal.registeredName(statement.companyName),
                          style: seal.style,
                          companyId: seal.companyId,
                          uploadedPng: seal.uploadedPng,
                          size: 32,
                          font: sealFont,
                          fallbackFont: fallbackFont,
                        ),
                ),
              ],
            ),
          ),
          at(
            20,
            50,
            170,
            12,
            pw.LayoutBuilder(
              builder: (context, constraints) {
                final nameWidth =
                    fallbackFont
                        .getFont(context)
                        .stringMetrics(
                          seal.registeredName(statement.companyName),
                        )
                        .width *
                    10;
                final availableWidth = (nameWidth - 4)
                    .clamp(1.0, 144.0)
                    .toDouble();
                final registeredTagline = _first(detail, const [
                  'company_tagline',
                  '会社スローガン',
                ]);
                final tagline = registeredTagline.isEmpty
                    ? '人と現場をつなぐ　未来をつくる'
                    : registeredTagline;
                final taglineWidth =
                    fallbackFont.getFont(context).stringMetrics(tagline).width *
                    5.5;
                final belowSeal = taglineWidth > availableWidth;
                return pw.Transform.translate(
                  offset: PdfPoint(0, belowSeal ? -14 : 0),
                  child: pw.Align(
                    alignment: pw.Alignment.topLeft,
                    child: pw.SizedBox(
                      width: belowSeal ? 144 : availableWidth,
                      height: 12,
                      child: pw.FittedBox(
                        fit: pw.BoxFit.scaleDown,
                        alignment: pw.Alignment.topLeft,
                        child: text(
                          tagline,
                          size: 5.5,
                          color: PdfColor.fromHex('#073A76'),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          at(
            200,
            29,
            159,
            30,
            pw.Center(
              child: text(
                statement.isPartnerAllowance ? '手 当 明 細 書' : '給 与 明 細 書',
                size: 19,
                color: PdfColor.fromHex('#073A76'),
              ),
            ),
          ),
          at(200, 54, 159, .7, pw.Container(color: blue)),
          at(
            200,
            58,
            159,
            13,
            pw.Center(
              child: text(
                statement.isPartnerAllowance
                    ? 'A L L O W A N C E   S T A T E M E N T'
                    : 'S A L A R Y   S T A T E M E N T',
                size: 5.6,
                color: blue,
              ),
            ),
          ),
          at(
            390,
            29,
            149.275590551,
            25,
            pw.Align(
              alignment: pw.Alignment.topRight,
              child: text(
                '${statement.periodEnd.year}年${statement.periodEnd.month}月分',
                size: 12.5,
                color: PdfColor.fromHex('#073A76'),
              ),
            ),
          ),
          at(
            390,
            50,
            149.275590551,
            14,
            pw.Align(
              alignment: pw.Alignment.topRight,
              child: text(
                '支給日　${_paymentDate(statement, detail)}',
                size: 6.4,
                color: PdfColor.fromHex('#073A76'),
              ),
            ),
          ),
          at(
            350,
            64,
            189.275590551,
            10,
            pw.Align(
              alignment: pw.Alignment.topRight,
              child: text(
                _first(detail, const ['statement_message', '帳票メッセージ']).isEmpty
                    ? '毎日の現場が、明日の街をつくる。'
                    : _first(detail, const ['statement_message', '帳票メッセージ']),
                size: 7.5,
                color: PdfColor.fromHex('#073A76'),
              ),
            ),
          ),
          at(284, 76, 255.275590551, 32, _confirmationFrames(detail, blue)),
          at(
            20,
            79,
            230,
            28,
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 12),
              decoration: box(blue, fill: blue),
              child: pw.Stack(
                children: [
                  pw.Positioned(
                    left: 0,
                    top: 2.8,
                    child: CompanyLogoPdf113.text(
                      payType.split('').join(' '),
                      style: const pw.TextStyle(
                        fontSize: 16,
                        color: PdfColors.white,
                      ),
                    ),
                  ),
                  // A legacy statement may not have a registered pay type.
                  // Keep its label empty without fitting zero-width text.
                  if (payType != '未登録')
                    pw.Positioned(
                      left: 88,
                      right: 0,
                      top: 8,
                      child: pw.FittedBox(
                        fit: pw.BoxFit.scaleDown,
                        alignment: pw.Alignment.centerLeft,
                        child: text(
                          payType == '月給'
                              ? '（月固定給 ＋ 各種手当）'
                              : payType == '時給'
                              ? '（勤務時間 × 登録単価 ＋ 各種手当）'
                              : payType == '日給'
                              ? '（勤務日数 × 登録単価 ＋ 各種手当）'
                              : '',
                          size: 8.5,
                          color: PdfColors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          at(
            20,
            114,
            width,
            42,
            pw.Row(
              children: [
                for (final field in [
                  [
                    '社員番号',
                    _first(detail, const ['社員番号', '社員No', '社員No.']),
                  ],
                  ['氏名', '${statement.workerName}　様'],
                  [
                    '所属',
                    _first(detail, const ['所属', '部署']),
                  ],
                  [
                    '職種',
                    _first(detail, const ['職種']),
                  ],
                  ['給与形態', payType],
                  [
                    '入社日',
                    _first(detail, const ['入社日']),
                  ],
                ])
                  pw.SizedBox(
                    width: const <String, double>{
                      '社員番号': 62,
                      '氏名': 108,
                      '所属': 85,
                      '職種': 94,
                      '給与形態': 78,
                      '入社日': 92.275590551,
                    }[field[0]],
                    child: pw.Container(
                      height: 42,
                      padding: const pw.EdgeInsets.all(8),
                      decoration: box(light, fill: paleBlue, radius: 3),
                      child: _identityText(field[0], field[1]),
                    ),
                  ),
              ],
            ),
          ),
          at(
            20,
            163,
            width,
            79,
            pw.Container(
              decoration: box(light),
              child: pw.Column(
                children: [
                  _sectionHeader('1', '勤務実績', blue, paleBlue),
                  pw.Expanded(child: _attendanceCards(detail, blue, paleBlue)),
                ],
              ),
            ),
          ),
          at(
            20,
            252,
            panelWidth,
            305,
            _moneyPanel(
              '2　●　支給（＋）',
              earningEntries,
              detail,
              blue,
              paleBlue,
              total: statement.grossPay,
              totalLabel: '支給合計（A）',
              month: evidenceMonth,
              earnings: true,
            ),
          ),
          at(
            30 + panelWidth,
            252,
            panelWidth,
            305,
            _moneyPanel(
              '3　　控除（－）',
              deductionEntries,
              detail,
              red,
              paleRed,
              total: statement.deductions,
              totalLabel: '控除合計（B）',
              month: evidenceMonth,
            ),
          ),
          at(
            20,
            566,
            width,
            79,
            pw.Container(
              decoration: box(light, fill: paleGreen),
              child: pw.Column(
                children: [
                  _sectionHeader('4', '差引支給額', blue, paleBlue),
                  pw.Expanded(
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(10, 6, 10, 7),
                      child: pw.Row(
                        children: [
                          pw.Expanded(
                            child: _summaryAmount(
                              '支給合計（A）',
                              statement.grossPay,
                              blue,
                              paleBlue,
                            ),
                          ),
                          pw.SizedBox(
                            width: 24,
                            child: pw.Center(child: text('－', size: 12)),
                          ),
                          pw.Expanded(
                            child: _summaryAmount(
                              '控除合計（B）',
                              statement.deductions,
                              red,
                              paleRed,
                            ),
                          ),
                          pw.SizedBox(
                            width: 24,
                            child: pw.Center(child: text('＝', size: 12)),
                          ),
                          pw.Expanded(
                            child: _summaryAmount(
                              '差引支給額（振込額）',
                              statement.netPay,
                              green,
                              paleGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (leaveAllocation.isNotEmpty)
            at(
              20,
              655,
              width,
              14,
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10),
                child: text(leaveAllocation, size: 7),
              ),
            ),
          if (pageIndex == 0 &&
              (!insuranceEvidence.isEmpty ||
                  incomeEvidence.calculationLines.isNotEmpty))
            at(
              20,
              leaveAllocation.isEmpty ? 655 : 672,
              width,
              leaveAllocation.isEmpty ? 68 : 55,
              _insuranceEvidenceBox(
                insuranceEvidence,
                blue,
                paleBlue,
                incomeEvidence.calculationLines,
              ),
            ),
          at(
            20,
            731.88976378,
            300,
            57,
            pw.Container(
              decoration: box(light),
              padding: const pw.EdgeInsets.all(10),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  text('備考', size: 8.5),
                  pw.SizedBox(width: 25),
                  pw.Expanded(child: text(remarks, size: 6)),
                ],
              ),
            ),
          ),
          at(
            330,
            731.88976378,
            width - 310,
            57,
            pw.Container(
              decoration: box(light),
              padding: const pw.EdgeInsets.all(10),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  companyBankCaption == null
                      ? text('振込先', size: 8.5)
                      : pw.SizedBox(
                          width: 36,
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              text('振込先', size: 8.5),
                              pw.SizedBox(height: 2),
                              text(companyBankCaption, size: 4.5),
                            ],
                          ),
                        ),
                  pw.SizedBox(width: 20),
                  pw.Expanded(
                    child: bankFields.every((field) => field[1].isEmpty)
                        ? text(
                            statement.managementBankHidden
                                ? '管理者向けでは口座を表示しません'
                                : companyBankCaption != null
                                ? '会社の口座情報は未登録'
                                : '未登録',
                            size: 9,
                            color: statement.managementBankHidden
                                ? PdfColors.black
                                : PdfColors.red,
                          )
                        : pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              for (final field in bankFields)
                                text('${field[0]}　${field[1]}', size: 5),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _sectionHeader(
    String number,
    String label,
    PdfColor accent,
    PdfColor pale,
  ) => pw.Container(
    height: 27,
    decoration: pw.BoxDecoration(
      color: pale,
      borderRadius: pw.BorderRadius.circular(5),
    ),
    child: pw.Row(
      children: [
        pw.Container(
          width: 28,
          height: 27,
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(
            color: accent,
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: CompanyLogoPdf113.text(
            number,
            style: const pw.TextStyle(fontSize: 14, color: PdfColors.white),
          ),
        ),
        pw.SizedBox(width: 12),
        CompanyLogoPdf113.text(
          label,
          style: pw.TextStyle(fontSize: 10.5, color: accent),
        ),
      ],
    ),
  );

  static pw.Widget _identityText(String label, String value) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      CompanyLogoPdf113.text(label, style: const pw.TextStyle(fontSize: 6)),
      pw.SizedBox(height: 2),
      if (value.isNotEmpty)
        pw.Expanded(
          child: pw.LayoutBuilder(
            builder: (context, constraints) => pw.FittedBox(
              fit: pw.BoxFit.scaleDown,
              alignment: pw.Alignment.topLeft,
              child: pw.SizedBox(
                width:
                    constraints!.maxWidth *
                    (label == '氏名' && value.runes.length > 20 ? 2 : 1),
                child: CompanyLogoPdf113.text(
                  value,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  static String _payTypeLabel(Map<String, dynamic> detail) {
    final nested = detail['payroll_settings'] is Map
        ? Map<String, dynamic>.from(detail['payroll_settings'] as Map)
        : const <String, dynamic>{};
    final raw = _first(detail, const [
      'pay_type',
      '給与形態',
      '給与方式',
      'salary_type',
      'payment_type',
    ]);
    final normalized =
        (raw.isEmpty ? _first(nested, const ['pay_type', '給与形態', '給与方式']) : raw)
            .trim()
            .toLowerCase();
    if (normalized == 'monthly' || normalized.contains('月給')) return '月給';
    if (normalized == 'hourly' || normalized.contains('時給')) return '時給';
    if (normalized == 'daily' || normalized.contains('日給')) return '日給';
    return '未登録';
  }

  // The server supplies current-revision confirmation records in slot order.
  // A pending reviewer never produces an impression or a fabricated date.
  static pw.Widget _confirmationFrames(
    Map<String, dynamic> detail,
    PdfColor blue,
  ) {
    final raw = detail['payroll_confirmations'];
    final entries = raw is List
        ? raw
              .whereType<Map>()
              .map((value) => Map<String, dynamic>.from(value))
              .toList()
        : <Map<String, dynamic>>[];
    final ink = PdfColor.fromHex('#D71920');
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        CompanyLogoPdf113.text(
          '確認印',
          style: pw.TextStyle(fontSize: 7, color: blue),
        ),
        pw.SizedBox(width: 8),
        for (var index = 0; index < 3; index++) ...[
          pw.Container(
            width: 38,
            height: 28,
            alignment: pw.Alignment.center,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: blue, width: .5),
              borderRadius: pw.BorderRadius.circular(3),
            ),
            child: index < entries.length
                ? _confirmationImpression(entries[index], ink)
                : pw.SizedBox(),
          ),
          if (index < 2) pw.SizedBox(width: 6),
        ],
      ],
    );
  }

  static pw.Widget _confirmationImpression(
    Map<String, dynamic> entry,
    PdfColor ink,
  ) {
    final name = (entry['name'] ?? '').toString().trim();
    final confirmed = DateTime.tryParse(
      (entry['confirmed_at'] ?? '').toString(),
    );
    if (name.isEmpty || confirmed == null) return pw.SizedBox();
    final japan = confirmed.isUtc
        ? confirmed.add(const Duration(hours: 9))
        : confirmed;
    final configuredSurname = (entry['stamp_surname'] ?? '').toString().trim();
    final surname = configuredSurname.isNotEmpty
        ? configuredSurname
        : RegExp(r'[\s　]').hasMatch(name)
        ? name.split(RegExp(r'[\s　]+')).first
        : '';
    return pw.Container(
      width: 25,
      height: 25,
      decoration: pw.BoxDecoration(
        shape: pw.BoxShape.circle,
        border: pw.Border.all(color: ink, width: .8),
      ),
      padding: const pw.EdgeInsets.symmetric(horizontal: 1.5, vertical: 2),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Expanded(
            child: pw.Center(
              child: CompanyLogoPdf113.text(
                '確認',
                style: pw.TextStyle(fontSize: 4.5, color: ink),
              ),
            ),
          ),
          pw.Container(
            height: .35,
            margin: const pw.EdgeInsets.symmetric(vertical: .5),
            color: ink,
          ),
          pw.Expanded(
            child: pw.Center(
              child: pw.FittedBox(
                child: CompanyLogoPdf113.text(
                  '${japan.year}.${japan.month.toString().padLeft(2, '0')}.${japan.day.toString().padLeft(2, '0')}',
                  style: pw.TextStyle(fontSize: 3.2, color: ink),
                ),
              ),
            ),
          ),
          pw.Container(
            height: .35,
            margin: const pw.EdgeInsets.symmetric(vertical: .5),
            color: ink,
          ),
          pw.Expanded(
            child: pw.Center(
              child: surname.isEmpty
                  ? pw.SizedBox()
                  : pw.FittedBox(
                      child: CompanyLogoPdf113.text(
                        surname,
                        style: pw.TextStyle(fontSize: 5, color: ink),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _attendanceCards(
    Map<String, dynamic> detail,
    PdfColor blue,
    PdfColor pale,
  ) {
    final items = <MapEntry<String, String>>[
      MapEntry('出勤日数', _dayCount(detail, const ['出勤日数'])),
      MapEntry('欠勤日数', _dayCount(detail, const ['欠勤日数'])),
      MapEntry('有給取得', _dayCount(detail, const ['有給日数'])),
      MapEntry('休日出勤', _dayCount(detail, const ['休出日数', '休日出勤', '休日出勤日数'])),
      MapEntry('残業時間', _hours(detail, const ['残業時間'])),
      MapEntry('早出時間', _hours(detail, const ['早出時間'])),
      MapEntry('深夜時間', _hours(detail, const ['深夜時間', '夜間時間'])),
      MapEntry('休日残業時間', _hours(detail, const ['休日残業時間', '法定休出時間'])),
      MapEntry('休日深夜時間', _hours(detail, const ['休日深夜時間'])),
      MapEntry('休日深夜残業', _hours(detail, const ['休日深夜残業時間'])),
    ];
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        children: [
          for (var index = 0; index < 9; index++)
            pw.Expanded(
              child: pw.Container(
                decoration: pw.BoxDecoration(
                  border: index == 0
                      ? null
                      : pw.Border(
                          left: pw.BorderSide(
                            color: PdfColor.fromHex('#DCEFF8'),
                            width: .5,
                          ),
                        ),
                ),
                padding: const pw.EdgeInsets.only(top: 7),
                child: pw.Column(
                  children: [
                    CompanyLogoPdf113.text(
                      items[index].key,
                      style: pw.TextStyle(
                        fontSize: 5.7,
                        color: PdfColor.fromHex('#073A76'),
                      ),
                    ),
                    pw.SizedBox(height: 11),
                    CompanyLogoPdf113.text(
                      _isZeroDisplay(items[index].value)
                          ? ''
                          : items[index].value,
                      style: pw.TextStyle(
                        fontSize: 8.2,
                        color: _isZeroDisplay(items[index].value)
                            ? PdfColor.fromHex('#BCCADD')
                            : PdfColor.fromHex('#073A76'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _moneyPanel(
    String title,
    Map<String, Object?> entries,
    Map<String, dynamic> detail,
    PdfColor accent,
    PdfColor pale, {
    required int total,
    required String totalLabel,
    required String month,
    bool earnings = false,
  }) {
    final visible = entries.entries.toList();
    final rowCount = visible.length < 15 ? 15 : visible.length;
    final rowHeight = 220.0 / rowCount;
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: accent, width: .6),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        children: [
          pw.Container(
            height: 30,
            alignment: pw.Alignment.centerLeft,
            padding: const pw.EdgeInsets.fromLTRB(12, 2, 12, 0),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: const pw.BorderRadius.only(
                topLeft: pw.Radius.circular(5),
                topRight: pw.Radius.circular(5),
              ),
            ),
            child: CompanyLogoPdf113.text(
              title,
              style: const pw.TextStyle(fontSize: 11.5, color: PdfColors.white),
            ),
          ),
          pw.Container(
            height: 21,
            color: pale,
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: earnings ? 25 : 31,
                  child: pw.Center(
                    child: CompanyLogoPdf113.text(
                      '項目',
                      style: const pw.TextStyle(fontSize: 5.4),
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: earnings ? 39 : 43,
                  child: pw.Center(
                    child: CompanyLogoPdf113.text(
                      earnings ? '計算内容・単価' : '計算内容・備考',
                      style: const pw.TextStyle(fontSize: 5.4),
                    ),
                  ),
                ),
                if (earnings)
                  pw.Expanded(
                    flex: 17,
                    child: pw.Center(
                      child: CompanyLogoPdf113.text(
                        '日数・時間',
                        style: const pw.TextStyle(fontSize: 5.4),
                      ),
                    ),
                  ),
                pw.Expanded(
                  flex: earnings ? 19 : 26,
                  child: pw.Center(
                    child: CompanyLogoPdf113.text(
                      '金額（円）',
                      style: const pw.TextStyle(fontSize: 5.4),
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < rowCount; i++)
            pw.Container(
              height: rowHeight,
              padding: const pw.EdgeInsets.fromLTRB(4, 3.5, 4, 0),
              decoration: pw.BoxDecoration(
                border: pw.Border(top: pw.BorderSide(color: pale, width: .3)),
              ),
              child: i >= visible.length
                  ? null
                  : pw.Row(
                      children: [
                        pw.Expanded(
                          flex: earnings ? 25 : 31,
                          child: CompanyLogoPdf113.text(
                            visible[i].key,
                            style: const pw.TextStyle(fontSize: 5.4),
                          ),
                        ),
                        pw.Expanded(
                          flex: earnings ? 39 : 43,
                          child: CompanyLogoPdf113.text(
                            earnings &&
                                    (detail['_position_transfer_targets']
                                            is Set &&
                                        (detail['_position_transfer_targets']
                                                as Set)
                                            .contains(visible[i].key))
                                ? '基本給から振替'
                                : earnings &&
                                      visible[i].key == '基本給' &&
                                      detail['_position_transfer_invalid'] ==
                                          true
                                ? '振替の設定・支給額を確認してください'
                                : earnings &&
                                      visible[i].key == '基本給' &&
                                      detail['_position_transfer_reallocated'] ==
                                          true
                                ? '振替後の基本給'
                                : earnings &&
                                      visible[i].key == '基本給' &&
                                      detail['_position_transfer_rate'] != null
                                ? '${detail['_position_transfer_average'] == true ? '平均 ' : ''}${_number(detail['_position_transfer_rate'] as int)}円 × ${detail['_position_transfer_days']}日'
                                : recordedPayrollUnitEvidence(
                                        detail,
                                        name: visible[i].key,
                                        section: earnings
                                            ? 'earning'
                                            : 'deduction',
                                        displayedAmount:
                                            (_asNumber(visible[i].value) ?? 0)
                                                .abs(),
                                      )?.calculation ??
                                      _moneyExplanation(
                                        visible[i].key,
                                        detail,
                                        month,
                                      ),
                            textAlign: pw.TextAlign.center,
                            style: const pw.TextStyle(fontSize: 5),
                          ),
                        ),
                        if (earnings)
                          pw.Expanded(
                            flex: 17,
                            child: CompanyLogoPdf113.text(
                              (detail['_position_transfer_targets'] is Set &&
                                      (detail['_position_transfer_targets']
                                              as Set)
                                          .contains(visible[i].key))
                                  ? ''
                                  : visible[i].key == '基本給' &&
                                        detail['_position_transfer_reallocated'] ==
                                            true
                                  ? ''
                                  : visible[i].key == '基本給' &&
                                        detail['_position_transfer_days'] !=
                                            null
                                  ? '${detail['_position_transfer_days']}日'
                                  : recordedPayrollUnitEvidence(
                                          detail,
                                          name: visible[i].key,
                                          section: 'earning',
                                          displayedAmount:
                                              (_asNumber(visible[i].value) ?? 0)
                                                  .abs(),
                                        )?.quantityLabel ??
                                        _quantity(visible[i].key, detail),
                              textAlign: pw.TextAlign.center,
                              style: const pw.TextStyle(fontSize: 5),
                            ),
                          ),
                        pw.Expanded(
                          flex: earnings ? 19 : 26,
                          child: CompanyLogoPdf113.text(
                            _number(
                              visible[i].key == '基本給の調整額' && earnings
                                  ? (_asNumber(visible[i].value) ?? 0).toInt()
                                  : (_asNumber(visible[i].value) ?? 0)
                                        .abs()
                                        .toInt(),
                            ),
                            textAlign: pw.TextAlign.right,
                            style: const pw.TextStyle(fontSize: 6),
                          ),
                        ),
                      ],
                    ),
            ),
          pw.Container(
            height: 34,
            padding: const pw.EdgeInsets.fromLTRB(10, 3.7, 10, 0),
            decoration: pw.BoxDecoration(
              color: pale,
              border: pw.Border.all(color: accent, width: .5),
              borderRadius: pw.BorderRadius.circular(5),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: CompanyLogoPdf113.text(
                    totalLabel,
                    style: pw.TextStyle(fontSize: 9.5, color: accent),
                  ),
                ),
                CompanyLogoPdf113.text(
                  total == 0 ? '' : _number(total),
                  style: pw.TextStyle(fontSize: 14.5, color: accent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _insuranceEvidenceBox(
    PayrollInsuranceCalculationEvidence evidence,
    PdfColor accent,
    PdfColor pale,
    List<String> incomeCalculationLines,
  ) => pw.Container(
    padding: const pw.EdgeInsets.all(2),
    decoration: pw.BoxDecoration(
      color: pale,
      border: pw.Border.all(color: accent, width: .4),
      borderRadius: pw.BorderRadius.circular(3),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        CompanyLogoPdf113.text(
          evidence.isEmpty
              ? '所得税の計算根拠（この明細の保存値）'
              : '保険料の計算根拠（保存値・端数処理後／平均との採用関係は未記録）'
                    '${incomeCalculationLines.isNotEmpty ? '／${evidence.referenceText}' : ''}',
          style: pw.TextStyle(
            fontSize: incomeCalculationLines.isEmpty ? 5.4 : 5.2,
            fontWeight: pw.FontWeight.bold,
            color: accent,
          ),
        ),
        pw.SizedBox(height: .5),
        if (!evidence.isEmpty && incomeCalculationLines.isEmpty)
          CompanyLogoPdf113.text(
            evidence.referenceText,
            style: const pw.TextStyle(fontSize: 5),
          ),
        for (var i = 0; i < evidence.rows.length; i += 2)
          pw.SizedBox(
            height: incomeCalculationLines.isEmpty ? 10 : 8,
            child: pw.Row(
              children: [
                for (var j = i; j < i + 2 && j < evidence.rows.length; j++)
                  pw.Expanded(
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.only(top: .6, right: 4),
                      child: pw.FittedBox(
                        fit: pw.BoxFit.scaleDown,
                        alignment: pw.Alignment.centerLeft,
                        child: CompanyLogoPdf113.text(
                          '${evidence.rows[j].name}：${evidence.rows[j].formula}',
                          style: const pw.TextStyle(fontSize: 5.2),
                        ),
                      ),
                    ),
                  ),
                if (i + 1 == evidence.rows.length)
                  pw.Expanded(child: pw.SizedBox()),
              ],
            ),
          ),
        for (final line in incomeCalculationLines)
          CompanyLogoPdf113.text(
            line,
            style: const pw.TextStyle(fontSize: 5.2),
          ),
      ],
    ),
  );

  static String _monthlyPaidLeaveAllocationNote(Map<String, dynamic> detail) {
    if (_payTypeLabel(detail) != '月給') return '';
    final unit = _asNumber(detail['有給単価']);
    final days = _asNumber(detail['有給日数']);
    final allocation = _asNumber(detail['有給内訳額']);
    if (unit == null || days == null || allocation == null || days <= 0) {
      return '';
    }
    return '有給内訳：${_number(unit.round())}円 × ${_number(days.round())}日 ＝ ${_number(allocation.round())}円（月給に含む・加算なし）';
  }

  static String _quantity(String label, Map<String, dynamic> detail) {
    final key = label == '有給支給額'
        ? '有給日数'
        : label.contains('休日残業')
        ? '休日残業時間'
        : label.contains('残業')
        ? '残業時間'
        : label.contains('早出')
        ? '早出時間'
        : label.contains('休日出勤')
        ? '休出日数'
        : '';
    if (key.isEmpty || detail[key] == null) return '－';
    if ((_asNumber(detail[key]) ?? 0) == 0) return '';
    return '${detail[key]}${key.endsWith('日数') ? '日' : '時間'}';
  }

  static String _moneyExplanation(
    String label,
    Map<String, dynamic> detail,
    String month,
  ) {
    if (label == '所得税') {
      return recordedPayrollIncomeTaxExplanation(
        detail,
        month: month,
        displayedAmount: (_asNumber(detail['所得税']) ?? 0).abs(),
      );
    }
    final direct = detail['$label計算内容'] ?? detail['$label備考'];
    if (direct != null && direct.toString().trim().isNotEmpty) {
      return direct.toString().trim();
    }
    if (recordedPayrollInsuranceNames.contains(label)) {
      final evidence = PayrollInsuranceCalculationEvidence.fromDetail(
        detail,
        month: month,
      );
      for (final row in evidence.rows) {
        if (row.name == label) return row.formula;
      }
      return '計算根拠の保存記録なし';
    }
    final tax = detail['tax_calculation'];
    if (tax is Map) {
      final kind = const {
        '健康保険料': 'health_insurance',
        '介護保険料': 'nursing_insurance',
        '厚生年金保険': 'pension_insurance',
        '雇用保険料': 'employment_insurance',
        '子ども・子育て支援金': 'child_support',
      }[label];
      if (kind != null && tax['rates'] is List) {
        for (final entry in tax['rates'] as List) {
          if (entry is! Map || entry['value'] is! Map) continue;
          final value = entry['value'] as Map;
          if (value['kind'] != kind || value['employee'] is! num) continue;
          final rate = ((value['employee'] as num) / 1000000)
              .toStringAsFixed(6)
              .replaceFirst(RegExp(r'0+$'), '')
              .replaceFirst(RegExp(r'\.$'), '');
          return '${_number((_asNumber(entry['base_yen']) ?? 0).round())}円 × $rate%';
        }
      }
    }
    if (label == '有給支給額' && detail['有給単価'] != null) {
      return '${_number((_asNumber(detail['有給単価']) ?? 0).round())}円 × ${detail['有給日数'] ?? 0}日';
    }
    if (label == '基本給') {
      return _payTypeLabel(detail) == '月給' ? '月固定給' : '勤務実績 × 基本単価';
    }
    if (label.contains('残業')) return '登録単価 × 残業時間';
    if (label.contains('早出')) return '登録単価 × 早出時間';
    if (label.contains('休日')) return '登録単価 × 休日実績';
    return '';
  }

  static pw.Widget _summaryAmount(
    String label,
    int amount,
    PdfColor color,
    PdfColor pale,
  ) => pw.Container(
    height: 39,
    decoration: pw.BoxDecoration(
      color: pale,
      border: pw.Border.all(color: color, width: .5),
      borderRadius: pw.BorderRadius.circular(5),
    ),
    child: pw.Stack(
      children: [
        pw.Positioned(
          left: 0,
          right: 0,
          top: 8.692,
          child: CompanyLogoPdf113.text(
            label,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: 6.3, color: color),
          ),
        ),
        pw.Positioned(
          left: 0,
          right: 0,
          top: 20.08,
          child: CompanyLogoPdf113.text(
            amount == 0 ? '' : '${_number(amount)} 円',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: 12, color: color),
          ),
        ),
      ],
    ),
  );

  static Map<String, Object?> _pick(
    Map<String, dynamic> detail,
    List<String> keys,
  ) {
    final result = <String, Object?>{};
    for (final key in keys) {
      if (detail.containsKey(key)) {
        result[key] = detail[key];
      }
    }
    return result;
  }

  static const _nonMoneyDetailKeys = <String>{
    // Snapshot metadata keys are reserved at detail's top level. A named
    // allowance belongs in custom_earnings/custom_deductions, even if its label
    // matches one of these keys; metadata is never a legacy money entry.
    'company_name',
    'worker_name',
    'workflow_state',
    'review_confirmed',
    'reviewed_at',
    'finalized_by',
    'finalized_at',
    'schema_version',
    'snapshot_version',
    'calculation_warnings',
    'tax_calculation',
    '出勤日数',
    '休出日数',
    '休日出勤',
    '休日出勤日数',
    '有給日数',
    '有給単価',
    '有給内訳額',
    'paid_leave_wage_contract',
    '残業時間',
    '法定休出時間',
    '法定休日出勤時間',
    '法定外出時間',
    '早出時間',
    '夜間時間',
    '日給単価',
    '月次減税額',
    '減税前未済額',
    '減税前所得税',
    '定額減税額',
    '定額減税未済',
    'required_count',
    'confirmed_count',
    'confirmation_count',
    'revision',
    'confirmed_revision',
    'payment_month_offset',
    'payment_day',
    'closing_day',
    'payroll_payment_month_offset',
    'payroll_payment_day',
    'payroll_closing_day',
    'payment_date',
    'payroll_confirmations',
    'employee_number',
    'department',
    'role',
    'hire_date',
    '所属',
    '職種',
    '入社日',
    '社員番号',
    '社員No',
    '社員No.',
    'pay_type',
    '給与形態',
    '給与方式',
    'salary_type',
    'payment_type',
    'payroll_settings',
    'monthly_salary_yen',
    '月固定給',
    '計算用1日基本ベース',
    'calculation_daily_base_yen',
    'base_rate_yen',
    'hourly_rate_yen',
    'custom_earnings',
    'custom_earnings_total',
    'custom_deductions',
    '支払日',
    '欠勤日数',
    '深夜時間',
    '休日残業時間',
    '休日深夜時間',
    '休日深夜残業時間',
    'bank_account',
    'bank_name',
    'bank_branch',
    'branch_name',
    'bank_account_type',
    'account_type',
    'bank_account_number',
    'account_number',
    'bank_account_holder',
    'account_holder',
    '口座番号',
    '備考',
    'remarks',
    'notes',
  };

  static const _fixedMoneyKeys = <String>{
    '基本給',
    '残業手当',
    '交通費',
    '出勤に基づく支給額',
    '健康保険料',
    '介護保険料',
    '厚生年金保険',
    '雇用保険料',
    '子ども・子育て支援金',
    '所得税',
    '住民税',
    '道具代',
    '社会保険',
  };

  static const _aggregatePlaceholderLabels = <String>{
    'その他支給',
    'その他の支給',
    'その他控除',
    'その他の控除',
  };

  static bool _isAggregatePlaceholder(String label) =>
      _aggregatePlaceholderLabels.contains(label.trim());

  static Map<String, Object?> _configuredMoneyEntries(
    Map<String, dynamic> detail, {
    required String key,
  }) {
    final raw = detail[key];
    if (raw is! List) return const {};
    final result = <String, Object?>{};
    for (final value in raw) {
      if (value is! Map) continue;
      final name = value['name']?.toString().trim() ?? '';
      final amount = (value['amount_yen'] as num?)?.toInt() ?? 0;
      if (name.isEmpty) continue;
      if (_isAggregatePlaceholder(name)) continue;
      result[name] = (result[name] as num? ?? 0) + amount;
    }
    return result;
  }

  // The SQL attendance hook mirrors configured items as signed legacy keys.
  // Remove only an exact label-and-amount mirror; separate amounts still add.
  static Iterable<MapEntry<String, Object?>> _withoutConfiguredAliases(
    Iterable<MapEntry<String, Object?>> legacy,
    Map<String, Object?> configured, {
    Map<String, num> independentUnits = const {},
  }) => legacy.where((entry) {
    if ((independentUnits[entry.key.trim()] ?? 0) > 0) return true;
    final amount = _asNumber(entry.value)?.abs();
    final registered = _asNumber(configured[entry.key.trim()])?.abs();
    return amount == null || registered == null || amount != registered;
  });

  // Formal base fields are independent of explicitly resolved unit items.
  // Arbitrary signed legacy keys still mirror the full configured item amount.
  static Map<String, num> _unitBaseMoney(
    Map<String, dynamic> detail, {
    required String section,
  }) {
    final resolution = detail['unit_resolution'];
    if (resolution is! Map || resolution['contract_version'] != 1) {
      return const {};
    }
    final items = resolution['items'];
    if (items is! List) return const {};
    final baseLabels = section == 'earning'
        ? const {'基本給', '残業手当', '交通費'}
        : const {
            '健康保険料',
            '社会保険',
            '所得税',
            '住民税',
            '介護保険料',
            '厚生年金保険',
            '雇用保険料',
            '子ども・子育て支援金',
          };
    final result = <String, num>{};
    for (final item in items) {
      if (item is! Map || item['section'] != section) continue;
      final name = item['name']?.toString().trim() ?? '';
      final amount = _asNumber(item['amount_yen']);
      if (!baseLabels.contains(name) || amount == null || amount <= 0) continue;
      result[name] = (result[name] ?? 0) + amount;
    }
    return result;
  }

  static Map<String, Object?> _mergeMoneyEntries(
    Iterable<MapEntry<String, Object?>> entries,
  ) {
    final result = <String, Object?>{};
    for (final entry in entries) {
      final label = entry.key.trim();
      final amount = _asNumber(entry.value);
      if (label.isEmpty || amount == null || amount.abs() < 1) {
        continue;
      }
      result[label] = (result[label] as num? ?? 0) + amount.abs();
    }
    return result;
  }

  static Map<String, Object?> _customMoneyEntries(
    Map<String, dynamic> detail, {
    required int direction,
  }) {
    final result = <String, Object?>{};
    final tax = detail['tax_calculation'];
    final premiums = tax is Map ? tax['premiums'] : null;
    for (final entry in detail.entries) {
      if (premiums is Map && premiums.containsKey(entry.key)) continue;
      // Reserved producer metadata describes the allowance calculation; its
      // numeric values are not extra earnings or deductions. Explicitly named
      // custom items are handled separately above and remain visible.
      if (entry.key.startsWith('special_salary_') ||
          _nonMoneyDetailKeys.contains(entry.key) ||
          _fixedMoneyKeys.contains(entry.key) ||
          _isAggregatePlaceholder(entry.key)) {
        continue;
      }
      final value = _asNumber(entry.value);
      if (value == null || value == 0) continue;
      if ((direction > 0 && value > 0) || (direction < 0 && value < 0)) {
        result[entry.key] = value;
      }
    }
    return result;
  }

  static String _first(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = source[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  static bool _isZeroDisplay(String value) {
    final normalized = value.trim().replaceAll('時間', '').replaceAll('日', '');
    if (normalized.isEmpty || normalized == '00:00') return true;
    final number = double.tryParse(normalized);
    return number != null && number == 0;
  }

  static num? _asNumber(Object? value) {
    if (value is num) return value;
    if (value == null) return null;
    final text = value.toString().replaceAll(',', '').trim();
    return num.tryParse(text);
  }

  static String _dayCount(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = source[key];
      if (value == null) continue;
      final parsed = _asNumber(value.toString().replaceAll('日', ''));
      if (parsed == null) return value.toString();
      return '${parsed == parsed.round() ? parsed.toInt() : parsed.toStringAsFixed(1)}日';
    }
    return '0日';
  }

  static String _hours(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = source[key];
      if (value == null) continue;
      final raw = value.toString().replaceAll('時間', '');
      final parts = raw.split(':');
      final hours = parts.length == 2
          ? (double.tryParse(parts[0]) ?? 0) +
                (double.tryParse(parts[1]) ?? 0) / 60
          : double.tryParse(raw);
      if (hours != null) return '${hours.toStringAsFixed(1)}時間';
      return value.toString();
    }
    return '0.0時間';
  }

  static String _paymentDate(
    PayrollStatementRecord statement,
    Map<String, dynamic> detail,
  ) {
    final day = (_asNumber(detail['支払日']) ?? 0).toInt();
    if (day >= 1 && day <= 31) {
      final nextMonth = DateTime(
        statement.periodEnd.year,
        statement.periodEnd.month + 1,
        1,
      );
      final lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
      final actualDay = day > lastDay ? lastDay : day;
      return _date(DateTime(nextMonth.year, nextMonth.month, actualDay));
    }
    return statement.issuedAt == null ? '' : _date(statement.issuedAt!);
  }

  static String _date(DateTime value) =>
      '${value.year}年${value.month}月${value.day}日';

  static String _number(int value) {
    final negative = value < 0;
    final digits = value.abs().toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        out.write(',');
      }
      out.write(digits[i]);
    }
    return '${negative ? '-' : ''}$out';
  }

  static String _yen(int value) => '¥${_number(value)}';
}

/// A render-ready image of the contract frozen for a finalized statement.
/// Callers must obtain it separately from an authorized source.
class PayrollEmploymentContractPage {
  PayrollEmploymentContractPage({
    required this.statementId,
    required this.statementRevision,
    required Uint8List imageBytes,
  }) : _imageBytes = Uint8List.fromList(imageBytes),
       _fields = const [],
       _retirementTerms = null,
       _transportTerms = null,
       _issuer = null,
       _workTerms = const {};

  PayrollEmploymentContractPage._({
    required this.statementId,
    required this.statementRevision,
    required Uint8List? background,
    required List<({String key, String value, double x, double y})> fields,
    required String? retirementTerms,
    required String? transportTerms,
    required Map<String, String> workTerms,
    required Map? issuer,
  }) : _imageBytes = background,
       _fields = fields,
       _retirementTerms = retirementTerms,
       _transportTerms = transportTerms,
       _issuer = issuer,
       _workTerms = workTerms;

  static const templateAsset = 'assets/payroll/employment_contract.png';
  static const defaultTransportTerms = '1日1,000円以上超えた分';
  static const defaultRetirementTerms = '''
1　定年60歳（65歳迄継続あり）
2　自己都合退職の手続（退職する30日以上前に届け出ること）
3　解雇の事由
　① 精神または身体の故障により、従事する業務に耐えられないと認められるとき
　② 勤務成績不良で、従事する業務に適さないと認められるとき
　③ 欠勤・遅刻が頻発し、従事する業務を十分に遂行しないとき
　④ 業務命令違反その他本契約の本旨に反する事実が認められるとき
　⑤ 事業縮小その他のやむを得ない業務上の都合により、人員整理を必要とするとき
　⑥ 試用期間中に適正を欠くと判断したとき
　⑦ その他上記に準ずるやむを得ない事由があるとき
［雇い止めの判断基準（有期社員の契約を更新しない判断基準）］
　① 契約期間満了時の業務量により判断する
　② 労働者の勤務成績、態度により判断する
　③ 労働者の能力により判断する
　④ 会社の経営状況により判断する
　⑤ 従事している業務の進捗状況により判断する''';

  static Future<PayrollEmploymentContractPage> fromDocument(
    Map<String, dynamic> document, {
    required String statementId,
    required int statementRevision,
  }) async {
    final values = document['values'] as Map;
    final positions = document['positions'] as Map;
    final issuer = document['issuer'];
    final image = document['background'] as String?;
    final registeredIssuer =
        issuer is Map &&
            issuer['name'] is String &&
            (issuer['name'] as String).trim().isNotEmpty
        ? issuer
        : null;
    if (registeredIssuer == null && image == null) {
      throw StateError('雇用契約書の会社登録名を確認できません。会社情報を確認してください。');
    }
    // New field-based documents use registered snapshot values on a clean
    // typeset form. Never fall back to the Sumida-labelled reference scan.
    // An explicitly supplied historical background remains an opaque original.
    final background = image == null ? null : base64Decode(image);
    return PayrollEmploymentContractPage._(
      statementId: statementId,
      statementRevision: statementRevision,
      background: background,
      issuer: registeredIssuer == null
          ? null
          : Map<String, String>.unmodifiable({
              for (final key in [
                'name',
                'postal_code',
                'address',
                'phone',
                'fax',
                'representative_name',
              ])
                if (registeredIssuer[key] is String)
                  key: registeredIssuer[key] as String,
            }),
      transportTerms: document['transportTerms'] as String?,
      retirementTerms: document['retirementTerms'] as String?,
      workTerms: {
        for (final row in contractWorkRows)
          if (document[row.key] case final String value) row.key: value,
      },
      fields: [
        for (final key in ['name', 'signedOn', 'period', 'dailyPay'])
          if (values[key] is String && (values[key] as String).isNotEmpty)
            (
              key: key,
              value: values[key] as String,
              x: (positions[key][0] as num).toDouble(),
              y: (positions[key][1] as num).toDouble(),
            ),
      ],
    );
  }

  final String statementId;
  final int statementRevision;
  final Uint8List? _imageBytes;
  final String? _retirementTerms;
  final String? _transportTerms;
  final Map<String, String> _workTerms;
  final Map? _issuer;
  final List<({String key, String value, double x, double y})> _fields;

  bool matches(PayrollStatementRecord statement) =>
      statement.workflowState == 'finalized' &&
      statement.id == statementId &&
      statement.revision == statementRevision;

  static List<({double x, double y, double width, String value})> issuerFields(
    Map issuer, {
    bool typeset = true,
  }) {
    String value(String key) => issuer[key]?.toString() ?? '';
    final address = [
      value('postal_code'),
      value('address'),
    ].where((part) => part.isNotEmpty).join(' ／ ');
    if (typeset) {
      return [
        (x: 282.0, y: 114.0, width: 281.0, value: value('name')),
        (x: 282.0, y: 132.0, width: 281.0, value: address),
        (x: 282.0, y: 150.0, width: 281.0, value: value('phone')),
        (x: 282.0, y: 168.0, width: 281.0, value: value('representative_name')),
        (x: 327.0, y: 763.0, width: 243.0, value: value('name')),
        (
          x: 382.0,
          y: contractWorkerSignature.y,
          width: 188.0,
          value: value('representative_name'),
        ),
      ];
    }
    // Coordinates for explicitly supplied historical image backgrounds only.
    return [
      (x: 318.0, y: 128.0, width: 99.0, value: value('name')),
      (x: 446.0, y: 128.0, width: 81.0, value: value('phone')),
      (x: 318.0, y: 146.0, width: 205.0, value: address),
      (x: 421.0, y: 164.0, width: 112.0, value: value('representative_name')),
      (x: 337.0, y: 749.0, width: 145.0, value: value('name')),
      (x: 335.0, y: 765.0, width: 184.0, value: value('representative_name')),
    ];
  }

  void appendTypesetTo(pw.Document document) {
    final format = PdfPageFormat.a4;
    final sx = format.width / 637;
    final sy = format.height / 900;
    pw.Widget text(
      double x,
      double y,
      double size,
      String value, {
      double? width,
      double? height,
      pw.Alignment alignment = pw.Alignment.topLeft,
    }) => pw.Positioned(
      left: x * sx,
      top: y * sy,
      child: pw.SizedBox(
        width: width == null ? null : width * sx,
        height: height == null ? null : height * sy,
        child: pw.FittedBox(
          alignment: alignment,
          fit: pw.BoxFit.scaleDown,
          child: CompanyLogoPdf113.text(
            value,
            style: pw.TextStyle(fontSize: size * sx),
          ),
        ),
      ),
    );
    // Earlier typeset drafts used a narrow default just before the honorific.
    pw.Widget finalNameField(double x, double y, String value) {
      if ((x - .21 * 637).abs() < .01) x = contractWorkerNameX;
      final end = contractHonorificX - 6;
      final width = x < end ? end - x : 140.0;
      return text(x, y, 10, value, width: width, height: 13);
    }

    final datePattern = RegExp(contractDatePattern);
    final dates = <String, List<RegExpMatch>>{};
    for (final field in _fields) {
      final matches = datePattern.allMatches(field.value).toList();
      final remainder = field.value.replaceAll(datePattern, '').trim();
      final isFixed = (field.y * 900 - 202).abs() < 10;
      if ((field.key == 'signedOn' &&
              matches.length == 1 &&
              remainder.isEmpty) ||
          (field.key == 'period' &&
              ((matches.length == 1 &&
                      (remainder.isEmpty ||
                          remainder == '～' ||
                          remainder == '〜')) ||
                  (isFixed &&
                      matches.length == 2 &&
                      const ['～', '〜', '-', '–'].contains(remainder))))) {
        dates[field.key] = matches;
      }
    }

    Iterable<pw.Widget> dateDigits(
      RegExpMatch date,
      (double, double, double) units,
      double y,
      double size,
    ) sync* {
      final positions = [units.$1, units.$2, units.$3];
      for (var index = 0; index < positions.length; index++) {
        yield pw.Positioned(
          left: (positions[index] - 26) * sx,
          top: y * sy,
          child: pw.SizedBox(
            width: 24 * sx,
            child: CompanyLogoPdf113.text(
              date.group(index + 1)!,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(fontSize: size * sx),
            ),
          ),
        );
      }
    }

    document.addPage(
      pw.Page(
        pageFormat: format,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Stack(
          children: [
            for (final (x1, y1, x2, y2) in contractRules)
              pw.Positioned(
                left: x1 * sx,
                top: y1 * sy,
                child: pw.Container(
                  width: x1 == x2 ? .7 : (x2 - x1) * sx,
                  height: y1 == y2 ? .7 : (y2 - y1) * sy,
                  color: PdfColors.black,
                ),
              ),
            for (final (x, y, size, value) in contractLabels)
              if (!((y == 96 &&
                      _fields.any(
                        (field) =>
                            field.key == 'signedOn' &&
                            !dates.containsKey(field.key),
                      )) ||
                  ((y == 185 || y == 202) &&
                      x > 135 &&
                      _fields.any(
                        (field) =>
                            field.key == 'period' &&
                            !dates.containsKey(field.key) &&
                            (field.y * 900 - y).abs() < 10,
                      ))))
                pw.Positioned(
                  left: x * sx,
                  top: y * sy,
                  child: CompanyLogoPdf113.text(
                    value,
                    style: pw.TextStyle(fontSize: size * sx),
                  ),
                ),
            for (final field in issuerFields(_issuer ?? const {}))
              text(
                field.x,
                field.y,
                10,
                field.value,
                width: field.width,
                height: 15,
                alignment: pw.Alignment.topLeft,
              ),
            for (final row in contractWorkRows)
              text(
                135,
                row.y,
                10,
                _workTerms[row.key] ?? row.initial,
                width: 428,
                height: 13,
              ),
            text(
              413,
              442,
              10,
              _transportTerms ?? defaultTransportTerms,
              width: 134,
              height: 13,
            ),
            text(
              142,
              505,
              10,
              _retirementTerms ?? defaultRetirementTerms,
              width: 420,
              height: 221,
            ),
            for (final field in _fields)
              if (field.key == 'name') ...[
                finalNameField(field.x * 637, field.y * 900, field.value),
              ] else if (dates[field.key] case final matches?) ...[
                if (field.key == 'signedOn')
                  ...dateDigits(matches.single, contractSigningDate, 96, 9)
                else ...[
                  ...dateDigits(
                    matches.first,
                    contractStartDate,
                    (field.y * 900 - 202).abs() < 10 ? 202 : 185,
                    10,
                  ),
                  if (matches.length == 2)
                    ...dateDigits(matches.last, contractEndDate, 202, 10),
                ],
              ] else
                pw.Positioned(
                  left: field.x * format.width,
                  top: field.y * format.height,
                  child: CompanyLogoPdf113.text(
                    field.value,
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  void appendTo(pw.Document document) {
    final bytes = _imageBytes;
    if (bytes == null) {
      appendTypesetTo(document);
      return;
    }
    final image = pw.MemoryImage(bytes);
    final format = PdfPageFormat.a4;
    pw.Widget issuerField(double x, double y, double width, String value) =>
        pw.Positioned(
          left: x / 637 * format.width,
          top: y / 900 * format.height,
          child: pw.Container(
            width: width / 637 * format.width,
            height: 15 / 900 * format.height,
            decoration: pw.BoxDecoration(
              gradient: pw.LinearGradient(
                colors: y >= 749
                    ? const [PdfColor(.658, .646, .61), PdfColor(.72, .71, .68)]
                    : const [
                        PdfColor(.87, .865, .856),
                        PdfColor(.89, .887, .882),
                      ],
              ),
            ),
            alignment: pw.Alignment.centerLeft,
            child: pw.FittedBox(
              fit: pw.BoxFit.scaleDown,
              child: CompanyLogoPdf113.text(
                value,
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
          ),
        );
    final issuer = _issuer;
    document.addPage(
      pw.Page(
        pageFormat: format,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Stack(
          children: [
            pw.Positioned.fill(child: pw.Image(image, fit: pw.BoxFit.fill)),
            if (issuer != null)
              for (final field in issuerFields(issuer, typeset: false))
                issuerField(field.x, field.y, field.width, field.value),
            if (_transportTerms != null &&
                _transportTerms != defaultTransportTerms)
              pw.Positioned(
                left: .598 * format.width,
                top: .487 * format.height,
                child: pw.Container(
                  width: .258 * format.width,
                  height: .023 * format.height,
                  color: PdfColors.white,
                  alignment: pw.Alignment.centerLeft,
                  child: pw.FittedBox(
                    fit: pw.BoxFit.scaleDown,
                    child: CompanyLogoPdf113.text(
                      _transportTerms,
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ),
                ),
              ),
            if (_retirementTerms != null &&
                _retirementTerms != defaultRetirementTerms)
              pw.Positioned(
                left: .20 * format.width,
                top: .560 * format.height,
                child: pw.Container(
                  width: .681 * format.width,
                  height: .250 * format.height,
                  color: PdfColors.white,
                  padding: const pw.EdgeInsets.all(2),
                  child: pw.FittedBox(
                    fit: pw.BoxFit.scaleDown,
                    alignment: pw.Alignment.topLeft,
                    child: CompanyLogoPdf113.text(
                      _retirementTerms,
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ),
                ),
              ),
            for (final field in _fields)
              pw.Positioned(
                left: field.x * format.width,
                top: field.y * format.height,
                child: CompanyLogoPdf113.text(
                  field.value,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

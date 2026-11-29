import '../../branding/company_logo113.dart';
import '../../branding/company_logo_pdf113.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'document_layout87.dart';
import 'document_pdf87.dart';
import 'original_employee_templates108.dart';

/// Blank input forms; no legal clauses, tax choices, prices or acceptance are
/// invented. Registration is explicit and never seeds an empty warehouse.
enum StandardDocument87 {
  contract,
  receipt,
  order,
  acknowledgement,
  sumidaEmploymentStandard,
  sumidaEmployment35,
  sumidaRulesConsent,
  sumidaDependents,
  sumidaCommute,
  sumidaGuarantor,
  sumidaBankConsent,
  sumidaEmployeeRegistration,
  sumidaAgeConsent,
  sumidaHiringNotice,
}

class StandardDocumentDefinition87 {
  const StandardDocumentDefinition87(this.kind, this.name, this.description);
  final StandardDocument87 kind;
  final String name, description;
}

const registeredCompanyPreviewFields87 = <String>{
  'company.name',
  'company.address',
  'company.phone',
  'company.postal_code',
  'company.fax',
  'company.representative_name',
};

class StandardDocumentResult87 {
  StandardDocumentResult87(
    this.pdf,
    this.elements, {
    this.metadata = const {},
    Map<String, String> companyValues = const {},
  }) : _companyValues = Map.unmodifiable({
         for (final e in companyValues.entries)
           if (registeredCompanyPreviewFields87.contains(e.key)) e.key: e.value,
       });

  /// Blank original and markers only. Saving must never flatten preview values.
  final Uint8List pdf;
  final List<DocumentElement87> elements;
  final Map<String, dynamic> metadata;
  final Map<String, String> _companyValues;

  List<DocumentElement87> get previewElements => List.unmodifiable([
    for (final e in elements)
      e.kind == 'text' && registeredCompanyPreviewFields87.contains(e.field)
          ? e.copy(text: _companyValues[e.field] ?? '')
          : e,
  ]);

  Future<Uint8List> renderPreview() async {
    await CompanyLogo113.ensureLoaded();
    final filled = previewElements;
    if (filled.every((e) => e.kind == 'text' && e.text.isEmpty)) return pdf;
    final pages = await DocumentPdf87.pages(pdf).toList();
    return DocumentPdf87.flatten(pages, filled, {});
  }
}

class DocumentStandardTemplates87 {
  static const definitions = [
    StandardDocumentDefinition87(
      StandardDocument87.contract,
      '汎用契約書',
      '当事者・業務・期間・実額・確認事項を自分で入力',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.receipt,
      '領収書',
      '宛名・受領日・実額・但書・発行者を入力',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.order,
      '注文書（業種共通・2ページ）',
      '基本事項と業務仕様の新規2ページ書式',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.acknowledgement,
      '請書（業種共通・2ページ）',
      '基本事項と確認内容の新規2ページ書式',
    ),
  ];
  static const sumidaEmploymentStandard = StandardDocumentDefinition87(
    StandardDocument87.sumidaEmploymentStandard,
    '雇用契約書（通常）',
    '通常用。日勤・夜勤の時刻と休憩120分は元書式の内容。日給は個別に設定。',
  );
  static const sumidaEmployment35 = StandardDocumentDefinition87(
    StandardDocument87.sumidaEmployment35,
    '雇用契約3.5',
    'すみだ建設・個別指定用。1日3時間30分・日給4,500円。通常契約とは別書式。',
  );
  static const sumidaOriginals108 = [
    StandardDocumentDefinition87(
      StandardDocument87.sumidaRulesConsent,
      '就業規則同意書',
      '原本の同意書。正式な就業規則本文の連携待ち。現在はプレビューのみ。',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.sumidaDependents,
      '扶養親族承認申請書',
      '原本の6行。扶養情報と承認欄を分離。',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.sumidaCommute,
      '通勤届（通勤手当認定申請書）',
      '原本の経路10行と記入例。本人の経路は空欄。',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.sumidaGuarantor,
      '身元保証書',
      '原本条項を転記。保証人本人の署名と身分証は別手続き。',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.sumidaBankConsent,
      '賃金の口座振込同意書',
      '本人の確認済み口座を入力。原本の印刷口座例は初期入力しません。',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.sumidaEmployeeRegistration,
      '社員登録票',
      '原本の家族6行・職歴6行。添付書類と入力を分離。',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.sumidaAgeConsent,
      '未成年就業同意書',
      '会社指定18〜19歳対象。親権者等の署名は本人署名と別手続き。',
    ),
    StandardDocumentDefinition87(
      StandardDocument87.sumidaHiringNotice,
      '採用通知書',
      '氏名と日付は登録情報から自動入力。採用条件は元書式の初期値を会社側で変更できます。',
    ),
  ];
  static int? originalSequence108(StandardDocument87 kind) => switch (kind) {
    StandardDocument87.sumidaRulesConsent => 2,
    StandardDocument87.sumidaDependents => 3,
    StandardDocument87.sumidaCommute => 4,
    StandardDocument87.sumidaGuarantor => 5,
    StandardDocument87.sumidaBankConsent => 6,
    StandardDocument87.sumidaEmployeeRegistration => 7,
    StandardDocument87.sumidaAgeConsent => 8,
    StandardDocument87.sumidaHiringNotice => 9,
    _ => null,
  };
  static Future<StandardDocumentResult87> build(
    StandardDocument87 kind, {
    bool english = false,
    Map<String, String> companyValues = const {},
  }) async {
    final sequence = originalSequence108(kind);
    if (sequence != null) {
      final original = await OriginalEmployeeTemplate108.load(sequence);
      return StandardDocumentResult87(
        original.pdf,
        original.elements,
        metadata: original.metadata,
        companyValues: companyValues,
      );
    }
    if (kind == StandardDocument87.sumidaEmployment35 ||
        kind == StandardDocument87.sumidaEmploymentStandard) {
      final stem = kind == StandardDocument87.sumidaEmployment35
          ? 'assets/employee-forms/sumida-employment-3.5-v2'
          : 'assets/employee-forms/sumida-employment-standard-v2';
      final pdf = await rootBundle.load('$stem.pdf');
      final metadata = Map<String, dynamic>.from(
        jsonDecode(await rootBundle.loadString('$stem.json')) as Map,
      );
      if (metadata['fields'] is! List || metadata['reviewed'] != false) {
        throw const FormatException('Unexpected employment form metadata');
      }
      final elements = [
        for (final row in metadata['fields'] as List)
          DocumentElement87.parse(Map<String, dynamic>.from(row as Map)),
      ];
      if (elements.map((e) => e.id).toSet().length != elements.length) {
        throw const FormatException('Duplicate employment input field');
      }
      return StandardDocumentResult87(
        pdf.buffer.asUint8List(pdf.offsetInBytes, pdf.lengthInBytes),
        List.unmodifiable(elements),
        metadata: Map.unmodifiable(metadata),
        companyValues: companyValues,
      );
    }
    const translations = {
      '契約書': 'Contract',
      '領収書': 'Receipt',
      '注文書': 'Order',
      '請書': 'Acknowledgement',
      '業務内容・条件（追加ページ）': 'Scope and conditions (additional page)',
      '契約名': 'Contract title',
      '当事者（甲）': 'Party A',
      '甲の住所': 'Party A address',
      '当事者（乙）': 'Party B',
      '乙の住所': 'Party B address',
      '対象業務': 'Scope of work',
      '契約期間': 'Contract period',
      '契約金額（実額）': 'Actual contract amount',
      '支払条件': 'Payment terms',
      '当事者の合意事項': 'Terms entered by the parties',
      '確認・署名欄': 'Confirmation and signatures',
      '電話': 'Phone',
      '領収番号': 'Receipt number',
      '宛名': 'Recipient',
      '領収金額（実額）': 'Actual amount received',
      '受領日': 'Date received',
      '但書': 'Purpose',
      '支払方法': 'Payment method',
      '内訳・税額（入力）': 'Breakdown and tax (manual)',
      '発行者': 'Issuer',
      '住所': 'Address',
      '登録番号': 'Registration number',
      '押印欄': 'Stamp',
      '書類番号': 'Document number',
      '発行日': 'Issue date',
      '宛先': 'Recipient',
      '業務名': 'Work or service',
      '数量': 'Quantity',
      '単価（入力）': 'Unit price (manual)',
      '合計額': 'Actual total amount',
      '対象の書類番号': 'Related document number',
      '業務の仕様・範囲': 'Specifications and scope',
      '実施場所': 'Location',
      '実施期間': 'Period',
      '提供物・必要事項': 'Deliverables and requirements',
      '完了・確認方法': 'Completion and review',
      '当事者が入力する追加条件': 'Additional terms entered by the parties',
      '連絡先': 'Contact',
    };
    String labelText(String value) =>
        english ? (translations[value] ?? value) : value;
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'),
    );
    final doc = pw.Document();
    final elements = <DocumentElement87>[];
    var serial = 0;
    void page(
      String title,
      List<(String, String?, bool, double)> fields, {
      int pageIndex = 0,
    }) {
      var y = 100.0;
      final labels = <pw.Widget>[];
      for (final field in fields) {
        final label = field.$1;
        final height = field.$4;
        final id =
            '${field.$3 ? 'required' : 'optional'}-${kind.name}-${label.contains('金額') || label == '合計額' ? 'amount' : 'field${serial++}'}';
        labels.add(
          pw.Positioned(
            left: 32,
            top: y + 8,
            child: pw.SizedBox(
              width: 125,
              child: CompanyLogoPdf113.text(
                labelText(label),
                style: pw.TextStyle(font: font, fontSize: 10),
              ),
            ),
          ),
        );
        // Only manual-entry fields receive a frame; profile/company values
        // are displayed as document text without an input box.
        if (field.$2 == null) {
          labels.add(
            pw.Positioned(
              left: 160,
              top: y + 2,
              child: pw.Container(
                width: 397,
                height: height - 4,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey500, width: .5),
                ),
              ),
            ),
          );
        }
        elements.add(
          DocumentElement87(
            id: id,
            page: pageIndex,
            kind: 'text',
            x: 162,
            y: y + 3,
            width: 390,
            height: height - 6,
            fontSize: 12,
            field: field.$2,
          ),
        );
        y += height + 10;
      }
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Stack(
            children: [
              pw.Positioned(
                left: 32,
                top: 35,
                child: CompanyLogoPdf113.text(
                  labelText(title),
                  style: pw.TextStyle(font: font, fontSize: 22),
                ),
              ),
              ...labels,
              pw.Positioned(
                left: 32,
                bottom: 25,
                child: CompanyLogoPdf113.text(
                  '（株）SKOJAPAN.com',
                  style: pw.TextStyle(font: font, fontSize: 9),
                ),
              ),
              pw.Positioned(
                right: 34,
                bottom: 25,
                child: CompanyLogoPdf113.text(
                  '${pageIndex + 1}',
                  style: pw.TextStyle(font: font, fontSize: 10),
                ),
              ),
            ],
          ),
        ),
      );
    }

    switch (kind) {
      case StandardDocument87.sumidaRulesConsent:
      case StandardDocument87.sumidaDependents:
      case StandardDocument87.sumidaCommute:
      case StandardDocument87.sumidaGuarantor:
      case StandardDocument87.sumidaBankConsent:
      case StandardDocument87.sumidaEmployeeRegistration:
      case StandardDocument87.sumidaAgeConsent:
      case StandardDocument87.sumidaHiringNotice:
      case StandardDocument87.sumidaEmploymentStandard:
      case StandardDocument87.sumidaEmployment35:
        throw StateError('Employment form handled above');
      case StandardDocument87.contract:
        page('契約書', [
          ('契約名', null, true, 40),
          ('当事者（甲）', 'company.name', true, 40),
          ('甲の住所', 'company.address', false, 40),
          ('当事者（乙）', 'worker.name', true, 40),
          ('乙の住所', null, false, 40),
          ('対象業務', null, true, 60),
          ('契約期間', null, true, 40),
          ('契約金額（実額）', null, true, 40),
          ('支払条件', null, true, 40),
          ('当事者の合意事項', null, true, 80),
          ('確認・署名欄', null, false, 50),
          ('電話', 'company.phone', false, 35),
        ]);
      case StandardDocument87.receipt:
        page('領収書', [
          ('領収番号', null, false, 40),
          ('宛名', 'worker.name', true, 45),
          ('領収金額（実額）', null, true, 45),
          ('受領日', null, true, 40),
          ('但書', null, true, 60),
          ('支払方法', null, false, 40),
          ('内訳・税額（入力）', null, false, 50),
          ('発行者', 'company.name', true, 40),
          ('住所', 'company.address', false, 45),
          ('電話', 'company.phone', false, 35),
          ('登録番号', null, false, 35),
          ('押印欄', null, false, 45),
        ]);
      case StandardDocument87.order:
      case StandardDocument87.acknowledgement:
        page(kind == StandardDocument87.order ? '注文書' : '請書', [
          ('書類番号', null, true, 40),
          ('発行日', null, true, 40),
          ('宛先', 'worker.name', true, 40),
          ('業務名', null, true, 50),
          ('数量', null, true, 35),
          ('単価（入力）', null, true, 35),
          ('合計額', null, true, 40),
          ('支払条件', null, true, 50),
          ('発行者', 'company.name', true, 40),
          ('住所', 'company.address', false, 45),
          ('電話', 'company.phone', false, 35),
        ]);
        page('業務内容・条件（追加ページ）', [
          ('対象の書類番号', null, true, 40),
          ('業務の仕様・範囲', null, true, 100),
          ('実施場所', null, true, 50),
          ('実施期間', null, true, 45),
          ('提供物・必要事項', null, false, 70),
          ('完了・確認方法', null, true, 65),
          ('当事者が入力する追加条件', null, false, 100),
          ('連絡先', null, false, 40),
        ], pageIndex: 1);
    }
    return StandardDocumentResult87(
      await doc.save(),
      List.unmodifiable(elements),
      companyValues: companyValues,
    );
  }
}

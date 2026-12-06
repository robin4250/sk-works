import '../../branding/company_logo113.dart';
import '../../branding/company_logo_pdf113.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../shared/pdf_pinch_pages.dart';

import '../../international/language_controller.dart';
import '../../international/language_switcher.dart';
import '../shared/pdf_bytes_cache.dart';
import 'manual_content.dart';
import 'manual_version.dart';

class ManualPdfService {
  const ManualPdfService._();

  static Future<Uint8List> buildRoleManual(
    ManualRole role, {
    PdfPageFormat format = PdfPageFormat.a4,
    pw.Font? regularFont,
    pw.Font? boldFont,
  }) {
    return _build(
      title: SkoLanguageController.trParams('SKO {role}用説明書', {
        'role': SkoLanguageController.tr(ManualContent.roleLabel(role)),
      }),
      sections: ManualContent.forRole(role),
      format: format,
      regularFont: regularFont,
      boldFont: boldFont,
    );
  }

  static Future<Uint8List> buildPamphlet({
    PdfPageFormat format = PdfPageFormat.a4,
    pw.Font? regularFont,
    pw.Font? boldFont,
  }) {
    return _build(
      title: 'SKO ベータ版パンフレット',
      sections: ManualContent.pamphlet,
      format: format,
      regularFont: regularFont,
      boldFont: boldFont,
    );
  }

  static Future<Uint8List> buildChapter(
    ManualSection section, {
    PdfPageFormat format = PdfPageFormat.a4,
    pw.Font? regularFont,
    pw.Font? boldFont,
  }) => _build(
    title: 'SKO ベータ版 / ${section.title}',
    sections: [section],
    format: format,
    regularFont: regularFont,
    boldFont: boldFont,
  );

  static Future<Uint8List> _build({
    required String title,
    required List<ManualSection> sections,
    required PdfPageFormat format,
    pw.Font? regularFont,
    pw.Font? boldFont,
  }) async {
    await CompanyLogo113.ensureLoaded();
    // Keep one language for the entire document, including asynchronous font loading.
    final language = SkoLanguageController.pack.value;
    title = language.translate(title);
    sections = sections
        .map(
          (section) => ManualSection(
            title: language.translate(section.title),
            summary: language.translate(section.summary),
            buttonLabel: language.translate(section.buttonLabel),
            steps: section.steps
                .map(language.translate)
                .toList(growable: false),
            support: language.translate(section.support),
          ),
        )
        .toList(growable: false);
    final versionLabel = language.format('SKO v{version} / ベータ版 / {date}', {
      'version': ManualVersion.appVersion,
      'date': ManualVersion.revisionDate,
    });
    final regular = regularFont ?? await PdfGoogleFonts.notoSansJPRegular();
    final bold = boldFont ?? await PdfGoogleFonts.notoSansJPBold();
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    // Each feature is independently paginated. The safeguard scales with
    // actual text rather than imposing a total brochure/manual page cap.
    int pageBudget(Iterable<String> text) =>
        20 + text.fold<int>(0, (length, value) => length + value.length) ~/ 100;
    pw.Widget footer(pw.Context context) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 10),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: CompanyLogoPdf113.text(
              versionLabel,
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
          ),
          CompanyLogoPdf113.text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8),
          ),
        ],
      ),
    );
    document.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.fromLTRB(
          14 * PdfPageFormat.mm,
          14 * PdfPageFormat.mm,
          16 * PdfPageFormat.mm,
          14 * PdfPageFormat.mm,
        ),
        maxPages: pageBudget(sections.map((section) => section.title)),
        footer: footer,
        build: (_) => [
          pw.Anchor(
            name: 'contents',
            child: CompanyLogoPdf113.text(
              title,
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 12),
          CompanyLogoPdf113.text(
            language.translate('機能別目次'),
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          CompanyLogoPdf113.text(
            language.translate('項目を押すと該当する機能の説明へ移動します。必要な説明は機能ごとに追加します。'),
          ),
          pw.SizedBox(height: 12),
          for (var i = 0; i < sections.length; i++)
            pw.Link(
              destination: 'feature-$i',
              child: pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: CompanyLogoPdf113.text(
                  '${i + 1}. ${sections[i].title}',
                  style: const pw.TextStyle(color: PdfColors.blue700),
                ),
              ),
            ),
        ],
      ),
    );
    for (var i = 0; i < sections.length; i++) {
      final section = sections[i];
      document.addPage(
        pw.MultiPage(
          pageFormat: format,
          margin: const pw.EdgeInsets.fromLTRB(
            14 * PdfPageFormat.mm,
            14 * PdfPageFormat.mm,
            16 * PdfPageFormat.mm,
            14 * PdfPageFormat.mm,
          ),
          maxPages: pageBudget([
            section.title,
            section.summary,
            section.support,
            section.buttonLabel,
            ...section.steps,
          ]),
          header: (_) => pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 10),
            child: CompanyLogoPdf113.text(
              title,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.blue700),
            ),
          ),
          footer: footer,
          build: (_) => [
            pw.Anchor(
              name: 'feature-$i',
              child: CompanyLogoPdf113.text(
                section.title,
                style: pw.TextStyle(
                  fontSize: 23,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            CompanyLogoPdf113.text(
              section.summary,
              overflow: pw.TextOverflow.span,
            ),
            pw.SizedBox(height: 12),
            CompanyLogoPdf113.text(
              language.translate('操作手順'),
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
            ),
            for (var step = 0; step < section.steps.length; step++) ...[
              CompanyLogoPdf113.text(
                '${step + 1}.${language.languageCode == 'en' ? ' ' : ''}${section.steps[step]}',
                overflow: pw.TextOverflow.span,
              ),
              pw.SizedBox(height: 10),
            ],
            pw.SizedBox(height: 12),
            _screenMock(section, language.translate),
            pw.SizedBox(height: 12),
            CompanyLogoPdf113.text(
              language.translate('サポート・補足'),
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            CompanyLogoPdf113.text(
              section.support,
              overflow: pw.TextOverflow.span,
            ),
            pw.SizedBox(height: 12),
            pw.Link(
              destination: 'contents',
              child: CompanyLogoPdf113.text(
                language.translate('機能別目次へ戻る'),
                style: const pw.TextStyle(color: PdfColors.blue700),
              ),
            ),
          ],
        ),
      );
    }
    return document.save();
  }

  static pw.Widget _screenMock(
    ManualSection section,
    String Function(String) translate,
  ) => pw.Container(
    padding: const pw.EdgeInsets.all(12),
    decoration: pw.BoxDecoration(
      color: PdfColors.blue50,
      border: pw.Border.all(color: PdfColors.blue700),
      borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        CompanyLogoPdf113.text(
          translate('操作の目印（画面イメージ）'),
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        CompanyLogoPdf113.text(
          '${translate('ここを押す：')}${section.buttonLabel}',
          style: pw.TextStyle(
            color: PdfColors.blue900,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    ),
  );

  static String fileNameForRole(ManualRole role) =>
      SkoLanguageController.isEnglish
      ? 'SKO_Beta_${SkoLanguageController.tr(ManualContent.roleLabel(role)).replaceAll(' ', '_')}_Manual.pdf'
      : 'SKO_ベータ版_${ManualContent.roleLabel(role)}用説明書.pdf';

  static String get pamphletFileName => SkoLanguageController.isEnglish
      ? 'SKO_Beta_Brochure.pdf'
      : 'SKO_ベータ版パンフレット.pdf';

  static String fileNameForChapter(ManualSection section) {
    final title = SkoLanguageController.tr(
      section.title,
    ).replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final prefix = SkoLanguageController.isEnglish ? 'SKO_Beta' : 'SKO_ベータ版';
    return '${prefix}_$title.pdf';
  }
}

class ManualPdfPreviewPage extends StatefulWidget {
  const ManualPdfPreviewPage.chapter({
    super.key,
    required ManualSection section,
  }) : _section = section,
       _role = null,
       _pamphlet = false;

  const ManualPdfPreviewPage.role({super.key, required ManualRole role})
    : _section = null,
      _role = role,
      _pamphlet = false;

  const ManualPdfPreviewPage.pamphlet({super.key})
    : _section = null,
      _role = null,
      _pamphlet = true;

  final ManualSection? _section;
  final ManualRole? _role;
  final bool _pamphlet;

  @override
  State<ManualPdfPreviewPage> createState() => _ManualPdfPreviewPageState();
}

class _ManualPdfPreviewPageState extends State<ManualPdfPreviewPage> {
  final _pdfBytes = PdfBytesCache();
  String? _pdfLanguageCode;

  Future<Uint8List> _buildPreviewPdf(PdfPageFormat format) => _pdfBytes.get(
    () => widget._section != null
        ? ManualPdfService.buildChapter(widget._section!, format: format)
        : widget._pamphlet
        ? ManualPdfService.buildPamphlet(format: format)
        : ManualPdfService.buildRoleManual(widget._role!, format: format),
  );

  @override
  void didUpdateWidget(covariant ManualPdfPreviewPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget._role != widget._role ||
        oldWidget._pamphlet != widget._pamphlet ||
        oldWidget._section != widget._section) {
      _pdfBytes.invalidate();
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final languageCode = SkoLanguageController.languageCode;
    if (_pdfLanguageCode != languageCode) {
      _pdfLanguageCode = languageCode;
      _pdfBytes.invalidate();
    }
    final section = widget._section;
    final role = widget._role;
    final pamphlet = widget._pamphlet;
    final title =
        section?.title ??
        (pamphlet
            ? 'SKOパンフレット'
            : SkoLanguageController.trParams('{role}用説明書', {
                'role': SkoLanguageController.tr(
                  ManualContent.roleLabel(role!),
                ),
              }));

    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr(title)),
        bottom: skoLanguageAppBarBottom(context),
      ),
      body: PdfPreview.builder(
        key: ValueKey(languageCode),
        pagesBuilder: (_, pages) => PdfPinchPages(pages: pages),
        initialPageFormat: PdfPageFormat.a4,
        canChangePageFormat: false,
        canChangeOrientation: false,
        allowPrinting: true,
        allowSharing: true,
        pdfFileName: section != null
            ? ManualPdfService.fileNameForChapter(section)
            : pamphlet
            ? ManualPdfService.pamphletFileName
            : ManualPdfService.fileNameForRole(role!),
        build: _buildPreviewPdf,
      ),
    );
  }
}

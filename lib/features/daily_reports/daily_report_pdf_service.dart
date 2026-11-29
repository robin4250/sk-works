import '../../branding/company_logo113.dart';
import '../../branding/company_logo_pdf113.dart';
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:typed_data';
import 'dart:convert';
import 'dart:ui' show Offset, Size, Rect;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../international/language_controller.dart';
import 'package:printing/printing.dart';

import 'daily_report_repository.dart';
import 'daily_report_pdf_evidence.dart';
import 'daily_report_photo_pages.dart';
import 'daily_report_cover_layout.dart';
import 'daily_report_photo_hit_target.dart';
import 'signature_capture_page.dart';

class DailyReportPdfService {
  const DailyReportPdfService._();

  static String _meterSummary(DailyReportWorkerDraft worker) {
    if (worker.meterEventId == null) {
      return SkoLanguageController.tr('運転手のメーター登録待ち');
    }
    return [
      if (worker.previousOdometerKm != null)
        '${SkoLanguageController.tr('前回距離')} ${_number(worker.previousOdometerKm!)}km',
      if (worker.odometerKm != null)
        '${SkoLanguageController.tr('今回距離')} ${_number(worker.odometerKm!)}km',
      if (worker.tripDistanceKm != null)
        '${SkoLanguageController.tr('当日の走行距離')} ${_number(worker.tripDistanceKm!)}km',
    ].join(' / ');
  }

  static Future<Uint8List> buildPdf({
    required DateTime date,
    required String siteName,
    required List<DailyReportWorkerDraft> workers,
    required String workDescription,
    required DailyReportRecord? report,
    PdfPageFormat format = PdfPageFormat.a4,
    List<DailyReportPdfEvidence> evidence = const [],
    bool photoPagesOnly = false,
    void Function(DailyReportPhotoHitTarget)? onPhotoLayout,
    pw.Font? regularFont,
    pw.Font? boldFont,
  }) async {
    await CompanyLogo113.ensureLoaded();
    final photos = dailyReportPhotoRecords(evidence);
    if (photoPagesOnly && photos.isEmpty) {
      throw StateError('写真の記録がありません');
    }
    final layout = DailyReportCoverLayout(
      photoCount: photos.length,
      memberCount: workers.length,
    );
    final coverWorkers = workers.take(layout.coverMembers).toList();
    final descriptionParts = dailyReportDescriptionParts(workDescription);
    final regular = regularFont ?? await PdfGoogleFonts.notoSansJPRegular();
    final bold = boldFont ?? await PdfGoogleFonts.notoSansJPBold();
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final totalOvertime = workers.fold<double>(
      0,
      (sum, worker) => sum + worker.overtimeHours,
    );
    final totalEarly = workers.fold<double>(
      0,
      (sum, worker) => sum + worker.earlyHours,
    );
    final totalNight = workers.fold<double>(
      0,
      (sum, worker) => sum + worker.nightHours,
    );
    final allowanceCounts = <String, int>{};
    for (final worker in workers) {
      final label = worker.allowanceLabel.trim();
      if (label.isEmpty) continue;
      allowanceCounts[label] = (allowanceCounts[label] ?? 0) + 1;
    }
    final summaryItems = <MapEntry<String, String>>[
      MapEntry(
        SkoLanguageController.tr('計'),
        SkoLanguageController.isEnglish
            ? '${workers.length} workers'
            : '${workers.length}人工',
      ),
      if (totalEarly > 0)
        MapEntry(SkoLanguageController.tr('早出'), '${_number(totalEarly)}H'),
      if (totalOvertime > 0)
        MapEntry(SkoLanguageController.tr('残業'), '${_number(totalOvertime)}H'),
      if (totalNight > 0)
        MapEntry(SkoLanguageController.tr('夜間'), '${_number(totalNight)}H'),
      for (final entry in allowanceCounts.entries)
        MapEntry(entry.key, entry.value.toString()),
    ];

    if (!photoPagesOnly) {
      document.addPage(
        pw.Page(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(14 * PdfPageFormat.mm),
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Expanded(
                    child: CompanyLogoPdf113.text(
                      SkoLanguageController.isEnglish
                          ? 'DAILY WORK REPORT'
                          : '作業日報',
                      style: pw.TextStyle(
                        fontSize: 25,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  CompanyLogoPdf113.text(
                    '${date.year}年 ${date.month}月 ${date.day}日',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              // A Column lays out non-flex children with unbounded height. Give
              // this stretched row a finite height before its signature flexes.
              pw.SizedBox(
                height: 78,
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    pw.Expanded(
                      flex: 5,
                      child: _boxed(
                        SkoLanguageController.tr('現場名'),
                        CompanyLogoPdf113.text(
                          siteName.isEmpty
                              ? SkoLanguageController.tr('未登録')
                              : siteName,
                          style: pw.TextStyle(
                            fontSize: 15,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        height: 78,
                      ),
                    ),
                    pw.SizedBox(width: 5),
                    pw.Expanded(
                      flex: 3,
                      child: _signatureBox(
                        SkoLanguageController.tr('報告者サイン'),
                        report?.reporterSignerName ?? '',
                        report?.reporterSignatureJson,
                      ),
                    ),
                    pw.SizedBox(width: 5),
                    pw.Expanded(
                      flex: 3,
                      child: _signatureBox(
                        SkoLanguageController.tr('責任者サイン'),
                        report?.responsibleSignerName ??
                            report?.signerName ??
                            '',
                        report?.responsibleSignatureJson ??
                            report?.signatureJson,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 7),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: _summaryBox(
                      SkoLanguageController.tr('日付'),
                      '${date.year}年${date.month}月${date.day}日',
                    ),
                  ),
                  pw.SizedBox(width: 4),
                  pw.Expanded(
                    child: _summaryBox(
                      SkoLanguageController.tr('現場'),
                      siteName.isEmpty
                          ? SkoLanguageController.tr('未登録')
                          : siteName,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 7),
              _boxed(
                SkoLanguageController.tr('作業内容'),
                CompanyLogoPdf113.text(
                  workDescription.trim().isEmpty
                      ? SkoLanguageController.tr('（記載なし）')
                      : descriptionParts.first,
                  style: const pw.TextStyle(fontSize: 11),
                ),
                height: photos.isEmpty ? 150 : 80,
              ),
              pw.SizedBox(height: 8),
              CompanyLogoPdf113.text(
                SkoLanguageController.isEnglish ? 'MEMBERS' : 'メンバー',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.TableHelper.fromTextArray(
                headers: [
                  for (final label in ['氏名', '早出', '残業', '夜間', '手当・車両等'])
                    SkoLanguageController.tr(label),
                ],
                data: [
                  for (final worker in coverWorkers)
                    [
                      worker.workerName,
                      worker.earlyHours > 0 ? _number(worker.earlyHours) : '',
                      worker.overtimeHours > 0
                          ? _number(worker.overtimeHours)
                          : '',
                      worker.nightHours > 0 ? _number(worker.nightHours) : '',
                      [
                        if (worker.allowanceLabel.trim().isNotEmpty)
                          worker.allowanceLabel,
                        if (worker.vehicleName?.trim().isNotEmpty == true)
                          worker.vehicleName!,
                        if (worker.routeName?.trim().isNotEmpty == true)
                          worker.routeName!,
                        if (worker.meterManaged) _meterSummary(worker),
                      ].join(' / '),
                    ],
                  for (
                    var i = coverWorkers.length;
                    i < (photos.isEmpty ? 6 : 4);
                    i++
                  )
                    const ['', '', '', '', ''],
                ],
                headerStyle: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: const pw.TextStyle(fontSize: 8.5),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.blueGrey100,
                ),
                border: pw.TableBorder.all(width: 0.7),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 5,
                ),
                columnWidths: const {
                  0: pw.FlexColumnWidth(2.2),
                  1: pw.FlexColumnWidth(0.9),
                  2: pw.FlexColumnWidth(0.9),
                  3: pw.FlexColumnWidth(0.9),
                  4: pw.FlexColumnWidth(2.2),
                },
              ),
              pw.SizedBox(height: 8),
              pw.Row(
                children: [
                  for (var index = 0; index < summaryItems.length; index++) ...[
                    if (index > 0) pw.SizedBox(width: 4),
                    pw.Expanded(
                      child: _summaryBox(
                        summaryItems[index].key,
                        summaryItems[index].value,
                      ),
                    ),
                  ],
                ],
              ),
              pw.SizedBox(height: 8),
              if (photos.isNotEmpty) ...[
                CompanyLogoPdf113.text(
                  SkoLanguageController.tr('写真'),
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 3),
                ..._photoGrid(
                  photos.take(layout.coverPhotos).toList(),
                  format: format,
                  onPhotoLayout: onPhotoLayout,
                ),
              ],
              pw.Spacer(),
              pw.Divider(thickness: 0.8),
              CompanyLogoPdf113.text(
                SkoLanguageController.tr(
                  photos.isEmpty
                      ? '出勤時の写真・位置情報はSKOアプリ内の日報から確認できます。'
                      : '保存済みの写真・位置情報です。アプリでは写真を押して拡大できます。',
                ),
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!photoPagesOnly && descriptionParts.length > 1) {
      document.addPage(
        pw.MultiPage(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(14 * PdfPageFormat.mm),
          header: (_) => CompanyLogoPdf113.text(
            '作業内容（続き）',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          build: (_) => [
            for (final part in descriptionParts.skip(1))
              CompanyLogoPdf113.text(part, style: const pw.TextStyle(fontSize: 11)),
          ],
        ),
      );
    }
    if (!photoPagesOnly && layout.remainingMembers > 0) {
      document.addPage(
        pw.MultiPage(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(14 * PdfPageFormat.mm),
          build: (_) => [
            CompanyLogoPdf113.text(
              'メンバー（続き）',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['氏名', '早出', '残業', '夜間', '手当・車両等'],
              data: [
                for (final worker in workers.skip(layout.coverMembers))
                  [
                    worker.workerName,
                    _number(worker.earlyHours),
                    _number(worker.overtimeHours),
                    _number(worker.nightHours),
                    [
                      worker.allowanceLabel,
                      worker.vehicleName ?? '',
                      worker.routeName ?? '',
                      if (worker.meterManaged) _meterSummary(worker),
                    ].where((v) => v.isNotEmpty).join(' / '),
                  ],
              ],
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellPadding: const pw.EdgeInsets.all(5),
            ),
          ],
        ),
      );
    }
    if (photoPagesOnly) {
      _appendPhotoPages(document, photos, date: date, format: format);
    } else if (layout.remainingPhotos > 0) {
      document.addPage(
        pw.MultiPage(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(14 * PdfPageFormat.mm),
          header: (_) => CompanyLogoPdf113.text(
            '写真（続き）',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          build: (_) => _photoGrid(
            photos.skip(layout.coverPhotos).toList(),
            format: format,
            startIndex: layout.coverPhotos,
            onPhotoLayout: onPhotoLayout,
          ),
        ),
      );
    }
    return document.save();
  }

  static List<pw.Widget> _photoGrid(
    List<DailyReportPdfEvidence> photos, {
    required PdfPageFormat format,
    int startIndex = 0,
    void Function(DailyReportPhotoHitTarget)? onPhotoLayout,
  }) => [
    for (
      var start = 0;
      start < photos.length;
      start += DailyReportCoverLayout.photoColumns
    )
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 4),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            for (
              var column = 0;
              column < DailyReportCoverLayout.photoColumns;
              column++
            )
              pw.Expanded(
                child: start + column < photos.length
                    ? pw.Annotation(
                        builder: _PhotoAnnotation(
                          index: startIndex + start + column,
                          format: format,
                          onPhotoLayout: onPhotoLayout,
                        ),
                        child: _coverPhoto(photos[start + column]),
                      )
                    : pw.SizedBox(),
              ),
          ],
        ),
      ),
  ];

  static pw.Widget _coverPhoto(DailyReportPdfEvidence photo) {
    final image = _photoImage(photo);
    final location = dailyReportPhotoLocation(photo);
    return pw.Padding(
      padding: const pw.EdgeInsets.all(2),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.SizedBox(
            height: 43,
            child: image != null
                ? pw.Image(image, fit: pw.BoxFit.contain)
                : pw.Container(
                    color: PdfColors.grey100,
                    alignment: pw.Alignment.center,
                    child: CompanyLogoPdf113.text(
                      photo.record.storagePath.isEmpty
                          ? photo.record.missingPhotoLabel
                          : '保存済み写真を読み込めませんでした',
                      style: const pw.TextStyle(fontSize: 5.5),
                    ),
                  ),
          ),
          CompanyLogoPdf113.text(
            photo.record.workerName,
            style: pw.TextStyle(fontSize: 6, fontWeight: pw.FontWeight.bold),
          ),
          CompanyLogoPdf113.text(
            location.isEmpty ? '撮影住所未取得' : location,
            style: const pw.TextStyle(fontSize: 5.5),
          ),
          CompanyLogoPdf113.text(
            dailyReportPhotoTime(photo),
            style: const pw.TextStyle(fontSize: 5.5),
          ),
        ],
      ),
    );
  }

  static pw.MemoryImage? _photoImage(DailyReportPdfEvidence item) {
    if (item.photoBytes == null) return null;
    try {
      return pw.MemoryImage(item.photoBytes!);
    } catch (_) {
      return null;
    }
  }

  static void _appendPhotoPages(
    pw.Document document,
    List<DailyReportPdfEvidence> photos, {
    required DateTime date,
    required PdfPageFormat format,
  }) {
    if (photos.isEmpty) return;
    document.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(14 * PdfPageFormat.mm),
        header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: CompanyLogoPdf113.text(
            '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        ),
        build: (_) => [
          for (var i = 0; i < photos.length; i += 2)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(child: _photoTile(photos[i])),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: i + 1 < photos.length
                        ? _photoTile(photos[i + 1])
                        : pw.SizedBox(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _photoTile(DailyReportPdfEvidence item) {
    final image = _photoImage(item);
    final location = dailyReportPhotoLocation(item);
    return pw.SizedBox(
      height: 88 * PdfPageFormat.mm,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          CompanyLogoPdf113.text(
            item.record.workerName,
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.SizedBox(
            height: 65 * PdfPageFormat.mm,
            child: image != null
                ? pw.Image(image, fit: pw.BoxFit.contain)
                : pw.Container(
                    alignment: pw.Alignment.center,
                    color: PdfColors.grey100,
                    padding: const pw.EdgeInsets.all(8),
                    child: CompanyLogoPdf113.text(
                      SkoLanguageController.tr(
                        item.record.storagePath.isEmpty
                            ? item.record.missingPhotoLabel
                            : '保存済み写真を読み込めませんでした',
                      ),
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ),
          ),
          pw.SizedBox(height: 4),
          CompanyLogoPdf113.text(
            location.isEmpty ? SkoLanguageController.tr('撮影住所未取得') : location,
            maxLines: 2,
            style: const pw.TextStyle(fontSize: 9),
          ),
          CompanyLogoPdf113.text(
            dailyReportPhotoTime(item),
            style: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );
  }

  static String fingerprint({
    required DateTime date,
    required String siteName,
    required List<DailyReportWorkerDraft> workers,
    required String workDescription,
    required DailyReportRecord? report,
    List<DailyReportPdfEvidence> evidence = const [],
  }) => jsonEncode([
    SkoLanguageController.isEnglish,
    date.toIso8601String(),
    siteName,
    workDescription,
    buildTextSnapshot(
      date: date,
      siteName: siteName,
      workers: workers,
      workDescription: workDescription,
      report: report,
    ),
    for (final worker in workers)
      [
        worker.workerId,
        worker.overtimeHours,
        worker.earlyHours,
        worker.nightHours,
        worker.allowanceAmount,
        worker.allowanceLabel,
        worker.vehicleId,
        worker.routeId,
        worker.odometerKm,
        worker.previousOdometerKm,
        worker.tripDistanceKm,
        worker.meterEventId,
        worker.meterSourceClockInId,
        worker.sourceClockInId,
        worker.sourceClockOutAt?.toIso8601String(),
        worker.meterManaged,
      ],
    report?.id,
    report?.status,
    report?.signerName,
    report?.signatureJson,
    report?.reporterSignerName,
    report?.reporterSignatureJson,
    report?.responsibleSignerName,
    report?.responsibleSignatureJson,
    for (final attachment in evidence) attachment.fingerprintData,
  ]);

  static Future<bool> printReport({
    required DateTime date,
    required String siteName,
    required List<DailyReportWorkerDraft> workers,
    required String workDescription,
    required DailyReportRecord? report,
  }) {
    return Printing.layoutPdf(
      name:
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}_${siteName}_日報.pdf',
      format: PdfPageFormat.a4,
      onLayout: (format) => buildPdf(
        date: date,
        siteName: siteName,
        workers: workers,
        workDescription: workDescription,
        report: report,
        format: format,
      ),
    );
  }

  static pw.Widget _boxed(String label, pw.Widget child, {double? height}) {
    return pw.Container(
      height: height,
      padding: const pw.EdgeInsets.all(7),
      decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          CompanyLogoPdf113.text(
            label,
            style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 3),
          pw.Expanded(child: child),
        ],
      ),
    );
  }

  static pw.Widget _signatureBox(
    String label,
    String name,
    Object? signatureJson,
  ) {
    final svg = signatureSvg(signatureJson, fitInk: true);
    return pw.Container(
      height: 78,
      padding: const pw.EdgeInsets.all(5),
      decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          CompanyLogoPdf113.text(
            label,
            style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
          ),
          if (name.trim().isNotEmpty)
            CompanyLogoPdf113.text(
              name.trim(),
              maxLines: 1,
              style: const pw.TextStyle(fontSize: 7.5),
            ),
          pw.SizedBox(height: 2),
          if (svg != null)
            pw.Expanded(
              child: pw.SvgImage(svg: svg, fit: pw.BoxFit.contain),
            )
          else
            pw.Spacer(),
        ],
      ),
    );
  }

  static pw.Widget _summaryBox(String label, String value) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)),
    child: pw.Row(
      children: [
        CompanyLogoPdf113.text(
          label,
          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
        ),
        pw.Spacer(),
        CompanyLogoPdf113.text(
          value,
          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
        ),
      ],
    ),
  );

  static String? signatureSvg(Object? value, {bool fitInk = false}) {
    // Saved signatures use {strokes: [...]}; older records contain the list.
    final strokes = value is Map ? value['strokes'] : value;
    if (strokes is! List) return null;
    final captureSize = SignatureResult.sizeFromJson(value);
    final width = captureSize?.width ?? 400.0;
    final height = captureSize?.height ?? 120.0;
    final elements = <String>[];
    final inkStrokes = <List<Offset>>[];

    for (final rawStroke in strokes) {
      if (rawStroke is! List || rawStroke.isEmpty) continue;
      final points = <String>[];
      final inkPoints = <Offset>[];
      for (final rawPoint in rawStroke) {
        if (rawPoint is! Map) continue;
        final rawX = rawPoint['x'];
        final rawY = rawPoint['y'];
        if (rawX is! num || rawY is! num) continue;
        final x = rawX.toDouble();
        final y = rawY.toDouble();
        if (!x.isFinite || !y.isFinite) continue;
        inkPoints.add(Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0)));
        final px = (x.clamp(0, 1) * width).toStringAsFixed(1);
        final py = (y.clamp(0, 1) * height).toStringAsFixed(1);
        points.add('$px,$py');
      }
      inkStrokes.add(inkPoints);
      if (points.length >= 2) {
        elements.add(
          '<polyline points="${points.join(' ')}" '
          'fill="none" stroke="black" stroke-width="2.4" '
          'stroke-linecap="round" stroke-linejoin="round"/>',
        );
      } else if (points.length == 1) {
        final pair = points.single.split(',');
        elements.add(
          '<circle cx="${pair[0]}" cy="${pair[1]}" r="1.8" fill="black"/>',
        );
      }
    }

    if (elements.isEmpty) return null;
    final svgWidth = width == width.truncateToDouble()
        ? '${width.toInt()}'
        : '$width';
    final svgHeight = height == height.truncateToDouble()
        ? '${height.toInt()}'
        : '$height';
    final bounds = signatureInkBounds(inkStrokes, Size(width, height));
    final viewBox = fitInk
        ? '${bounds.left} ${bounds.top} ${bounds.width} ${bounds.height}'
        : '0 0 $svgWidth $svgHeight';
    return '<svg xmlns="http://www.w3.org/2000/svg" '
        'viewBox="$viewBox">'
        '${elements.join()}'
        '</svg>';
  }

  static String buildTextSnapshot({
    required DateTime date,
    required String siteName,
    required List<DailyReportWorkerDraft> workers,
    required String workDescription,
    required DailyReportRecord? report,
  }) {
    final b = StringBuffer()
      ..writeln(SkoLanguageController.tr('作業日報'))
      ..writeln('${date.year}/${date.month}/${date.day}')
      ..writeln(siteName)
      ..writeln(workDescription);
    for (final worker in workers) {
      b.writeln(
        [
          worker.workerName,
          if (worker.vehicleName?.trim().isNotEmpty == true)
            SkoLanguageController.tr('車両') + ' ' + worker.vehicleName!,
          if (worker.routeName?.trim().isNotEmpty == true)
            SkoLanguageController.tr('ルート') + ' ' + worker.routeName!,
          if (worker.meterManaged) _meterSummary(worker),
          if (!worker.meterManaged && worker.odometerKm != null)
            SkoLanguageController.tr('走行') +
                ' ' +
                _number(worker.odometerKm!) +
                'km',
        ].join(' / '),
      );
    }
    if (report?.reporterSignatureJson != null) {
      b.writeln(
        '${SkoLanguageController.tr('報告者サイン済み')} ${report?.reporterSignerName ?? ''}',
      );
    }
    if (report?.signed == true) {
      b.writeln(
        '${SkoLanguageController.tr('責任者サイン済み')} ${report?.signerName ?? ''}',
      );
    }
    return b.toString();
  }

  static String _number(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

class _PhotoAnnotation extends pw.AnnotationUrl {
  _PhotoAnnotation({
    required this.index,
    required this.format,
    required this.onPhotoLayout,
  }) : super('sko-photo:$index');
  final int index;
  final PdfPageFormat format;
  final void Function(DailyReportPhotoHitTarget)? onPhotoLayout;
  @override
  PdfAnnot build(pw.Context context, PdfRect? box) {
    final rect = context.localToGlobal(box!);
    onPhotoLayout?.call(
      DailyReportPhotoHitTarget(
        pageIndex: context.pageNumber - 1,
        photoIndex: index,
        bounds: Rect.fromLTWH(
          rect.left / format.width,
          (format.height - rect.top) / format.height,
          rect.width / format.width,
          rect.height / format.height,
        ),
      ),
    );
    return super.build(context, box);
  }
}

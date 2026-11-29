import '../../branding/company_logo_pdf113.dart';
import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../domain/company_data_transfer.dart';
import '../../domain/personnel_export_selection.dart';
import '../shared/pdf_pinch_pages.dart';

enum PersonnelExportOperation { send, print }

class PersonnelExportWorker {
  const PersonnelExportWorker({
    required this.id,
    required this.name,
    this.originCompanyName,
  });
  final String id;
  final String name;
  final String? originCompanyName;
}

class PersonnelExportResult {
  const PersonnelExportResult({
    required this.selection,
    required this.operation,
    this.targetCompany,
  });
  final PersonnelExportSelection selection;
  final PersonnelExportOperation operation;
  final String? targetCompany;
}

class PersonnelExportPage extends StatefulWidget {
  const PersonnelExportPage({
    super.key,
    required this.title,
    required this.workers,
    required this.operation,
    this.fixedKind,
    this.initialWorkerIds = const <String>[],
  });

  final String title;
  final List<PersonnelExportWorker> workers;
  final PersonnelExportOperation operation;
  final TransferPayloadKind? fixedKind;
  final List<String> initialWorkerIds;

  @override
  State<PersonnelExportPage> createState() => _PersonnelExportPageState();
}

class _PersonnelExportPageState extends State<PersonnelExportPage> {
  late final Set<String> _selectedWorkerIds;
  late TransferPayloadKind _kind;
  final _targetCompanyController = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedWorkerIds = widget.initialWorkerIds
        .where((id) => widget.workers.any((worker) => worker.id == id))
        .toSet();
    _kind = widget.fixedKind ?? TransferPayloadKind.personnelBundle;
  }

  @override
  void dispose() {
    _targetCompanyController.dispose();
    super.dispose();
  }

  bool get _isSend => widget.operation == PersonnelExportOperation.send;

  PersonnelExportSelection get _selection => PersonnelExportSelection(
    workerIds: _selectedWorkerIds.toList(growable: false),
    kind: _kind,
  );

  String get _operationLabel => _isSend ? '親会社に送る' : '印刷';

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final selection = _selection;
    final canContinue =
        !selection.isEmpty &&
        (!_isSend || _targetCompanyController.text.trim().isNotEmpty);

    return Scaffold(
      appBar: AppBar(title: CompanyLogoText113(SkoLanguageController.tr(widget.title))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            CompanyLogoText113(
              _operationLabel,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            CompanyLogoText113(SkoLanguageController.tr("対象と内容を確認してから確定します。一発で送信・印刷はしません。")),
            const SizedBox(height: 18),
            if (widget.fixedKind == null) ...[
              CompanyLogoText113(
                SkoLanguageController.tr("内容"),
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              SegmentedButton<TransferPayloadKind>(
                segments: [
                  ButtonSegment(
                    value: TransferPayloadKind.personnelBundle,
                    label: CompanyLogoText113(SkoLanguageController.tr("一式")),
                  ),
                  ButtonSegment(
                    value: TransferPayloadKind.qualificationsOnly,
                    label: CompanyLogoText113(SkoLanguageController.tr("資格のみ")),
                  ),
                  ButtonSegment(
                    value: TransferPayloadKind.documentsOnly,
                    label: CompanyLogoText113(SkoLanguageController.tr("書類のみ")),
                  ),
                ],
                selected: {_kind},
                onSelectionChanged: (value) =>
                    setState(() => _kind = value.first),
              ),
              const SizedBox(height: 18),
            ],
            if (_isSend) ...[
              TextField(
                controller: _targetCompanyController,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr("送信先の親会社"),
                  hintText: SkoLanguageController.tr("会社名 または SKO会社ID"),
                  prefixIcon: Icon(Icons.business_outlined),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 18),
            ],
            Row(
              children: [
                CompanyLogoText113(
                  SkoLanguageController.tr("対象者"),
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                const Spacer(),
                TextButton(
                  onPressed: widget.workers.isEmpty
                      ? null
                      : () => setState(() {
                          if (_selectedWorkerIds.length ==
                              widget.workers.length) {
                            _selectedWorkerIds.clear();
                          } else {
                            _selectedWorkerIds
                              ..clear()
                              ..addAll(
                                widget.workers.map((worker) => worker.id),
                              );
                          }
                        }),
                  child: CompanyLogoText113(
                    _selectedWorkerIds.length == widget.workers.length &&
                            widget.workers.isNotEmpty
                        ? SkoLanguageController.tr("全解除")
                        : SkoLanguageController.tr("すべて選択"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (widget.workers.isEmpty)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: CompanyLogoText113(SkoLanguageController.tr("対象者がありません")),
                ),
              )
            else
              for (final worker in widget.workers)
                Card(
                  child: CheckboxListTile(
                    value: _selectedWorkerIds.contains(worker.id),
                    onChanged: (value) => setState(() {
                      if (value == true) {
                        _selectedWorkerIds.add(worker.id);
                      } else {
                        _selectedWorkerIds.remove(worker.id);
                      }
                    }),
                    title: CompanyLogoText113(
                      worker.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: (worker.originCompanyName ?? '').isEmpty
                        ? null
                        : CompanyLogoText113(
                            SkoLanguageController.trParams("出所: {value0}", {
                              "value0": worker.originCompanyName,
                            }),
                          ),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CompanyLogoText113(
                      SkoLanguageController.tr("確認内容"),
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    if (_isSend &&
                        _targetCompanyController.text.trim().isNotEmpty)
                      CompanyLogoText113(
                        SkoLanguageController.trParams("送信先: {value0}", {
                          "value0": _targetCompanyController.text.trim(),
                        }),
                      ),
                    CompanyLogoText113(
                      SkoLanguageController.trParams("内容: {value0}", {
                        "value0": SkoLanguageController.tr(
                          selection.summaryLabel,
                        ),
                      }),
                    ),
                    CompanyLogoText113(
                      SkoLanguageController.trParams("対象者: {value0}名", {
                        "value0": _selectedWorkerIds.length,
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: !canContinue || _submitting ? null : _confirmAndRun,
              icon: Icon(_isSend ? Icons.send_outlined : Icons.print_outlined),
              label: CompanyLogoText113(
                SkoLanguageController.trParams("内容を確認して{value0}", {
                  "value0": _operationLabel,
                }),
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndRun() async {
    final selection = _selection;
    final selectedNames = widget.workers
        .where((worker) => _selectedWorkerIds.contains(worker.id))
        .map((worker) => worker.name)
        .toList(growable: false);
    final targetCompany = _isSend ? _targetCompanyController.text.trim() : null;

    final confirmed = await showTaskPage<bool>(
      context: context,
      builder: (dialogContext) => TaskPage(
        title: CompanyLogoText113(
          SkoLanguageController.trParams("最終確認 — {value0}", {
            "value0": _operationLabel,
          }),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (targetCompany != null)
                CompanyLogoText113(
                  SkoLanguageController.trParams("送信先: {value0}", {
                    "value0": targetCompany,
                  }),
                ),
              CompanyLogoText113(
                SkoLanguageController.trParams("内容: {value0}", {
                  "value0": SkoLanguageController.tr(selection.summaryLabel),
                }),
              ),
              CompanyLogoText113(
                SkoLanguageController.trParams("対象: {value0}名", {
                  "value0": selectedNames.length,
                }),
              ),
              const SizedBox(height: 10),
              for (final name in selectedNames)
                CompanyLogoText113(
                  SkoLanguageController.trParams("・{value0}", {"value0": name}),
                ),
              if (_isSend) ...[
                const SizedBox(height: 12),
                CompanyLogoText113(
                  SkoLanguageController.tr("受け渡し後も出所情報を保持し、上位会社へ転送できる前提で扱います。"),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: CompanyLogoText113(
              _isSend
                  ? SkoLanguageController.tr("送信内容を確定")
                  : SkoLanguageController.tr("印刷する"),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      if (widget.operation == PersonnelExportOperation.print) {
        final printed = await _printSelection(selection, selectedNames);
        if (!printed) return;
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        PersonnelExportResult(
          selection: selection,
          operation: widget.operation,
          targetCompany: targetCompany,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<bool> _printSelection(
    PersonnelExportSelection selection,
    List<String> selectedNames,
  ) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (_) => [
          CompanyLogoPdf113.text(
            'SKO Personnel Export',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          CompanyLogoPdf113.text('Scope: ${selection.kind.name}'),
          CompanyLogoPdf113.text('People: ${selectedNames.length}'),
          pw.SizedBox(height: 12),
          for (final name in selectedNames) CompanyLogoPdf113.text('- $name'),
        ],
      ),
    );
    final bytes = await document.save();
    if (!mounted) return false;
    final printed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PersonnelExportPdfPreviewPage(bytes: bytes),
      ),
    );
    return printed == true;
  }
}

class PersonnelExportPdfPreviewPage extends StatefulWidget {
  const PersonnelExportPdfPreviewPage({super.key, required this.bytes});
  final Uint8List bytes;

  @override
  State<PersonnelExportPdfPreviewPage> createState() =>
      _PersonnelExportPdfPreviewPageState();
}

class _PersonnelExportPdfPreviewPageState
    extends State<PersonnelExportPdfPreviewPage> {
  late final Uint8List _bytes;
  late final Future<Uint8List> Function(PdfPageFormat) _buildPdf;
  late final PdfPreview _preview;

  @override
  void initState() {
    super.initState();
    // This route owns one immutable generated document and one stable callback.
    _bytes = Uint8List.fromList(widget.bytes).asUnmodifiableView();
    _buildPdf = (_) async => _bytes;
    _preview = PdfPreview.builder(
      build: _buildPdf,
      initialPageFormat: PdfPageFormat.a4,
      canChangeOrientation: false,
      canChangePageFormat: false,
      canDebug: false,
      dynamicLayout: false,
      useActions: true,
      allowPrinting: true,
      allowSharing: false,
      pagesBuilder: (context, pages) => PdfPinchPages(pages: pages),
      onPrinted: (_) {
        if (mounted) Navigator.of(context).pop(true);
      },
      onPrintError: (_, __) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(SkoLanguageController.tr("印刷できませんでした。もう一度お試しください。")),
          ),
        );
      },
      onError: (_, __) => Center(
        child: CompanyLogoText113(SkoLanguageController.tr("PDFを表示できませんでした。戻って再度お試しください。")),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: CompanyLogoText113(SkoLanguageController.tr("出力内容のPDFプレビュー"))),
    body: _preview,
  );
}

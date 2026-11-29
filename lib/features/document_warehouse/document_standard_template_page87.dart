import '../../international/language_controller.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:printing/printing.dart';
import 'document_standard_templates87.dart';
import 'document_scope_page87.dart';
import 'document_warehouse_help87.dart';
import 'document_warehouse_repository87.dart';

class DocumentStandardTemplatePage87 extends StatefulWidget {
  const DocumentStandardTemplatePage87({
    super.key,
    required this.repository,
    this.includeSumidaEmployment35 = false,
    this.replacement,
  });
  final DocumentWarehouseRepository87 repository;
  final bool includeSumidaEmployment35;
  final WarehouseEntry87? replacement;
  @override
  State<DocumentStandardTemplatePage87> createState() =>
      _DocumentStandardTemplatePage87State();
}

class _DocumentStandardTemplatePage87State
    extends State<DocumentStandardTemplatePage87> {
  StandardDocumentDefinition87? _definition;
  StandardDocumentResult87? _value;
  Future<Uint8List>? _preview;
  bool _busy = false, _uncertain = false;
  String? _error;
  Future<void> _pick(StandardDocumentDefinition87 d) async {
    setState(() {
      _busy = true;
      _error = null;
      _value = null;
      _definition = null;
      _preview = null;
    });
    try {
      widget.repository.requireCurrent();
      final companyValues = await widget.repository.autofill(null);
      widget.repository.requireCurrent();
      final v = await DocumentStandardTemplates87.build(
        d.kind,
        english: SkoLanguageController.isEnglish,
        companyValues: companyValues,
      );
      widget.repository.requireCurrent();
      final preview = v.renderPreview();
      await preview;
      widget.repository.requireCurrent();
      if (mounted) {
        setState(() {
          _definition = d;
          _value = v;
          _preview = preview;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = warehouseText87(
            '書式を表示できません。',
            'Unable to show this form.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final v = _value, d = _definition;
    if (v == null || d == null || _busy || _uncertain) {
      return;
    }
    setState(() => _busy = true);
    try {
      widget.repository.requireCurrent();
      final saved = await widget.repository.saveTemplate(
        prior: widget.replacement,
        name: _name(d.kind),
        pdf: v.pdf,
      );
      await widget.repository.saveTemplateLayout(saved, v.elements);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _uncertain = true;
          _error = warehouseText87(
            '登録結果を確認できません。再送せず一覧を確認してください。',
            'Registration is uncertain. Check the list before retrying.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DocumentScopePage87(
    repository: widget.repository,
    child: Scaffold(
      appBar: AppBar(
        title: Text(warehouseText87('標準書式から追加', 'Add a standard form')),
      ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Text(_error!),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              warehouseText87(
                '会社情報はSKOに登録した現在の会社の内容を表示します。未登録の欄は空欄です。倉庫には会社情報を固定せず、空欄のひな型として保存します。金額・契約内容・税額等は入力・確認してください。',
                'The preview uses the current company information registered in SKO. Missing values stay blank. The warehouse stores a blank template without fixed company values. Enter and check prices, terms and tax amounts.',
              ),
            ),
          ),
          if (_value != null)
            for (final warning
                in (_value!.metadata['warnings'] as List? ?? const []))
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Text(warning.toString()),
              ),
          if (_value == null)
            Expanded(
              child: ListView(
                children: [
                  for (final d in [
                    ...DocumentStandardTemplates87.definitions,
                    if (widget.includeSumidaEmployment35) ...[
                      DocumentStandardTemplates87.sumidaEmploymentStandard,
                      DocumentStandardTemplates87.sumidaEmployment35,
                      ...DocumentStandardTemplates87.sumidaOriginals108,
                    ],
                  ])
                    ListTile(
                      title: Text(_name(d.kind)),
                      subtitle: Text(_description(d.kind)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _busy ? null : () => _pick(d),
                    ),
                ],
              ),
            )
          else
            Expanded(
              child: PdfPreview(
                build: (_) async {
                  widget.repository.requireCurrent();
                  final value = _value!;
                  final pdf = await (_preview ??= value.renderPreview());
                  widget.repository.requireCurrent();
                  if (!identical(value, _value)) {
                    throw StateError('Preview changed');
                  }
                  return pdf;
                },
                allowPrinting: false,
                allowSharing: false,
                canChangePageFormat: false,
                canChangeOrientation: false,
                canDebug: false,
              ),
            ),
          if (_value != null)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  onPressed: _busy || _uncertain ? null : _save,
                  child: Text(
                    warehouseText87(
                      _value!.metadata['signing_blocked'] == true
                          ? '参考ひな型として倉庫に保存（署名は不可）'
                          : 'この書式をひな型へ追加',
                      _value!.metadata['signing_blocked'] == true
                          ? 'Save reference template (signing unavailable)'
                          : 'Add this form as a template',
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
  String _name(StandardDocument87 k) => switch (k) {
    StandardDocument87.sumidaRulesConsent => '就業規則同意書（参考・本文待ち）',
    StandardDocument87.sumidaEmploymentStandard => '雇用契約書（通常）',
    StandardDocument87.sumidaEmployment35 => '雇用契約3.5',
    StandardDocument87.contract => warehouseText87('汎用契約書', 'Generic contract'),
    StandardDocument87.receipt => warehouseText87('領収書', 'Receipt'),
    StandardDocument87.order => warehouseText87(
      '注文書（業種共通・2ページ）',
      'Order (general, two pages)',
    ),
    StandardDocument87.acknowledgement => warehouseText87(
      '請書（業種共通・2ページ）',
      'Acknowledgement (general, two pages)',
    ),
    _ =>
      DocumentStandardTemplates87.sumidaOriginals108
          .firstWhere((d) => d.kind == k)
          .name,
  };
  String _description(StandardDocument87 k) {
    if (DocumentStandardTemplates87.originalSequence108(k) != null) {
      return DocumentStandardTemplates87.sumidaOriginals108
          .firstWhere((d) => d.kind == k)
          .description;
    }
    return switch (k) {
      StandardDocument87.sumidaEmploymentStandard =>
        DocumentStandardTemplates87.sumidaEmploymentStandard.description,
      StandardDocument87.sumidaEmployment35 => warehouseText87(
        'すみだ建設・個別指定用。1日3時間30分・日給4,500円。下部の署名・印は空欄。',
        'Sumida individual-use form: 3.5 hours, JPY 4,500 per day; signatures and seals left blank.',
      ),
      StandardDocument87.contract => warehouseText87(
        '条項を自分で入力する汎用フォーム',
        'A blank form for terms entered by the parties',
      ),
      StandardDocument87.receipt => warehouseText87(
        '宛名・受領日・実額・但書を入力',
        'Enter recipient, date, actual amount and purpose',
      ),
      _ => warehouseText87(
        '基本事項と業務仕様の新規2ページ書式',
        'New two-page form for basic details and specifications',
      ),
    };
  }
}

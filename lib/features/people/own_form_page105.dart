import '../../branding/company_logo_text113.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../daily_reports/signature_capture_page.dart';
import '../document_warehouse/document_layout87.dart';
import '../document_warehouse/document_pdf87.dart';
import 'form_signature_pad105.dart';
import 'own_form105.dart';
import 'provisional_daily_signature116.dart';

class OwnFormPage105 extends StatefulWidget {
  const OwnFormPage105({
    super.key,
    required this.gateway,
    required this.companyId,
    required this.workerId,
    required this.requirementId,
  });
  final OwnFormGateway105 gateway;
  final String companyId, workerId, requirementId;
  @override
  State<OwnFormPage105> createState() => _OwnFormPage105State();
}

class _OwnFormPage105State extends State<OwnFormPage105> {
  OwnForm105? _form;
  Uint8List? _original;
  List<DocumentPage87> _pages = [];
  final _controllers = <String, TextEditingController>{};
  StreamSubscription<Object?>? _auth;
  bool Function()? _lease;
  bool _busy = true, _reviewed = false;
  String? _error;
  Map<String, dynamic>? _pending;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _auth?.cancel();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _current => mounted && (_lease?.call() ?? false);
  void _check() {
    if (!_current) throw StateError('ログイン状態が変更されました。画面を開き直してください。');
  }

  void _invalidate() {
    if (!mounted) return;
    _generation++;
    final ownRoute = ModalRoute.of(context);
    if (ownRoute != null) {
      Navigator.of(context).popUntil((route) => identical(route, ownRoute));
    }
    setState(() {
      _form = null;
      _original = null;
      _pages = [];
      _pending = null;
      for (final c in _controllers.values) {
        c.clear();
      }
      _reviewed = false;
      _busy = false;
      _error = 'ログイン状態が変更されました。画面を閉じて本人でログインし直してください。';
    });
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _lease = await widget.gateway.captureFormScope105();
      _check();
      await _auth?.cancel();
      _auth = widget.gateway.formAuthChanges105.listen((_) {
        if (!_current) _invalidate();
      });
      final raw = await widget.gateway.formRequest105('form_begin', {
        'requirement_id': widget.requirementId,
      });
      _check();
      final form = OwnForm105.parse(
        raw,
        companyId: widget.companyId,
        workerId: widget.workerId,
        requirementId: widget.requirementId,
      );
      final original = await widget.gateway.formSource105(
        raw['source_asset_id'] as String,
        widget.companyId,
      );
      _check();
      form.verifyOriginal(original);
      final pages = <DocumentPage87>[];
      final geometry = raw['page_geometry'] as List;
      await for (final page in DocumentPdf87.pages(original)) {
        _check();
        if (pages.length >= geometry.length) {
          throw const FormatException('原本のページ数が一致しません。');
        }
        final g = geometry[pages.length] as Map;
        if ((page.width - (g['width'] as num)).abs() > 1 ||
            (page.height - (g['height'] as num)).abs() > 1) {
          throw const FormatException('原本の用紙サイズが一致しません。');
        }
        pages.add(page);
      }
      if (pages.length != geometry.length || pages.isEmpty) {
        throw const FormatException('原本のページ数が一致しません。');
      }
      if (!mounted || generation != _generation) return;
      for (final c in _controllers.values) {
        c.dispose();
      }
      _controllers.clear();
      for (final e in form.initialValues.entries) {
        _controllers[e.key] = TextEditingController(text: e.value);
      }
      setState(() {
        _form = form;
        _original = original;
        _pages = pages;
        _busy = false;
        _reviewed = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _error = '書類を開けませんでした。会社の必要書類設定、原本、ログイン状態を確認して再読み込みしてください。';
        });
      }
    }
  }

  Map<String, String> _values() => {
    for (final e in _controllers.entries) e.key: e.value.text,
  };
  Future<Uint8List> _render({FormInk105? ink}) async {
    _check();
    final form = _form!;
    final values = form.validated(_values());
    final pages = [..._pages];
    final elements = form.filled(values);
    final stamps = <String, Uint8List>{};
    if (ink != null) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(Colors.white, BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(1190, 1684);
      picture.dispose();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      _check();
      if (bytes == null) throw StateError('署名用紙を作成できません。');
      final page = pages.length;
      pages.add(DocumentPage87(595, 842, bytes.buffer.asUint8List()));
      elements.addAll([
        DocumentElement87(
          id: 'receipt-heading',
          page: page,
          kind: 'text',
          x: 36,
          y: 40,
          width: 520,
          height: 30,
          text: '仮登録用署名　本登録ではありません',
          fontSize: 16,
        ),
        DocumentElement87(
          id: 'receipt-name',
          page: page,
          kind: 'text',
          x: 36,
          y: 88,
          width: 520,
          height: 60,
          text: '${form.name}\n本人：${form.person}',
          fontSize: 12,
        ),
        DocumentElement87(
          id: 'receipt-version',
          page: page,
          kind: 'text',
          x: 36,
          y: 160,
          width: 520,
          height: 54,
          text: '書式 第${form.receipt['template_version']}版\n本人が内容を確認して行った仮サイン',
          fontSize: 11,
        ),
        DocumentElement87(
          id: 'receipt-signature',
          page: page,
          kind: 'stamp',
          x: 36,
          y: 240,
          width: 520,
          height: 174,
          assetId: 'provisional-ink',
        ),
        DocumentElement87(
          id: 'receipt-note',
          page: page,
          kind: 'text',
          x: 36,
          y: 450,
          width: 520,
          height: 70,
          text: '会社のiPadで同じ内容を再確認し、本人が新しく本サインを行います。\nこの仮サインだけでは本登録になりません。',
          fontSize: 11,
        ),
      ]);
      stamps['provisional-ink'] = ink.png;
    }
    final pdf = await DocumentPdf87.flatten(pages, elements, stamps);
    _check();
    return pdf;
  }

  Future<bool> _preview(Uint8List pdf, String title) async {
    _check();
    final accepted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: CompanyLogoText113(title)),
          body: PdfPreview(
            build: (_) => pdf,
            canChangePageFormat: false,
            canChangeOrientation: false,
            allowPrinting: false,
            allowSharing: false,
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const CompanyLogoText113('書類と入力内容を確認しました'),
              ),
            ),
          ),
        ),
      ),
    );
    _check();
    return accepted == true;
  }

  Future<void> _review() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final pdf = await _render();
      final accepted = await _preview(pdf, '入力内容を確認');
      if (_current) setState(() => _reviewed = accepted);
    } catch (error) {
      if (_current) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : '確認用PDFを作れませんでした。入力欄の長さと接続を確認してください。',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sign() async {
    if (!_reviewed || _pending != null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      final values = _form!.validated(_values());
      if (_form!.person.trim().isEmpty) {
        throw const FormatException('先にプロフィールの氏名を保存してください。');
      }
      final signature = await Navigator.of(context).push<SignatureResult>(
        MaterialPageRoute(
          builder: (_) => provisionalDailySignatureScreen116(_form!.person),
        ),
      );
      _check();
      if (signature == null) return;
      final ink = await dailyProvisionalInk116(
        signature,
        expectedSigner: _form!.person,
      );
      _check();
      final pdf = await _render(ink: ink);
      if (!await _preview(pdf, '仮サインを含む保存内容の確認')) return;
      final f = _form!;
      _pending = {
        'operation_id': widget.gateway.formOperation105(),
        'requirement_id': widget.requirementId,
        'expected_revision': f.receipt['revision'],
        'expected_binding_revision': f.receipt['binding_revision'],
        'expected_source_sha256': f.receipt['source_sha256'],
        'explicit_confirmation': true,
        'values': values,
        'source_pdf_base64': base64Encode(_original!),
        'rendered_pdf_base64': base64Encode(pdf),
        'provisional_png_base64': base64Encode(ink.png),
        'provisional_strokes': ink.json,
      };
      await _send();
    } catch (error) {
      if (_current) {
        setState(
          () => _error = _pending == null
              ? error is FormatException
                    ? error.message
                    : '仮サインを保存できませんでした。内容とログイン状態を確認してください。'
              : '送信結果が未確定です。入力を変えずに保存結果を確認してください。',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _accept(Map receipt) {
    _check();
    if (receipt['company_id'] != widget.companyId ||
        receipt['worker_id'] != widget.workerId ||
        receipt['requirement_id'] != widget.requirementId ||
        receipt['stage'] != 'provisionally_signed' ||
        receipt['finally_registered'] != false ||
        receipt['version_id'] is! String) {
      throw const FormatException('仮登録の保存結果を確認できません。');
    }
    _pending = null;
    Navigator.pop(context, true);
  }

  Future<void> _send() async {
    _check();
    final result = await widget.gateway.formRequest105(
      'form_save_provisional',
      _pending!,
    );
    _accept(result);
  }

  Future<void> _recover() async {
    if (_pending == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.gateway.formRequest105(
        'form_operation_result',
        {'operation_id': _pending!['operation_id']},
      );
      _check();
      if (result['found'] == true && result['receipt'] is Map) {
        _accept(result['receipt'] as Map);
      } else if (result['found'] == false) {
        await _send();
      } else {
        throw const FormatException('保存結果を確認できません。');
      }
    } catch (_) {
      if (_current) {
        setState(() => _error = '保存結果を確認できません。画面を閉じずにもう一度確認してください。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = _form;
    return PopScope(
      canPop: _pending == null && !_busy,
      child: Scaffold(
        appBar: AppBar(title: CompanyLogoText113(form?.name ?? '指定書類の確認・入力')),
        body: SafeArea(
          child: form == null
              ? Center(
                  child: _busy
                      ? const CircularProgressIndicator()
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CompanyLogoText113(_error ?? '書類を確認できません。'),
                            TextButton(
                              onPressed: _load,
                              child: const CompanyLogoText113('再読み込み'),
                            ),
                          ],
                        ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    CompanyLogoText113(
                      '本人：${form.person}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const CompanyLogoText113(
                      '保存済みの本人情報を自動入力しています。会社の設定内容とご自身の情報を確認し、枠をタップして不足項目を入力してください。',
                    ),
                    const CompanyLogoText113('個人で行う署名は仮サインです。会社のiPadで本サイン後に本登録となります。'),
                    if ((form.receipt['applicability'] as Map?)?['marked'] ==
                        true)
                      const CompanyLogoText113('この書式は登録日（日本時間）時点の18〜19歳が対象です。'),
                    const SizedBox(height: 12),
                    for (var p = 0; p < _pages.length; p++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final paper = _pages[p];
                            final scale = box.maxWidth / paper.width;
                            return SizedBox(
                              width: box.maxWidth,
                              height: paper.height * scale,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: Image.memory(
                                      paper.png,
                                      fit: BoxFit.fill,
                                    ),
                                  ),
                                  for (final e in form.elements.where(
                                    (e) => e.page == p,
                                  ))
                                    Positioned(
                                      left: e.x * scale,
                                      top: e.y * scale,
                                      width: e.width * scale,
                                      height: e.height * scale,
                                      child:
                                          form.initialValues.containsKey(e.id)
                                          ? _input(
                                              form.fields.firstWhere(
                                                (f) => f.key == e.id,
                                              ),
                                              e,
                                              scale,
                                            )
                                          : Transform.rotate(
                                              angle: e.rotation,
                                              alignment: Alignment.topLeft,
                                              child: CompanyLogoText113(
                                                e.text,
                                                style: TextStyle(
                                                  fontSize: e.fontSize * scale,
                                                  color: Colors.black,
                                                ),
                                              ),
                                            ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    if (_error != null)
                      CompanyLogoText113(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    if (_pending != null)
                      FilledButton(
                        onPressed: _busy ? null : _recover,
                        child: const CompanyLogoText113('保存結果を確認'),
                      )
                    else ...[
                      OutlinedButton(
                        onPressed: _busy ? null : _review,
                        child: const CompanyLogoText113('入力内容をPDFで確認'),
                      ),
                      FilledButton(
                        onPressed: _busy || !_reviewed ? null : _sign,
                        child: const CompanyLogoText113('確認後に仮サインする'),
                      ),
                    ],
                    if (_busy) const Center(child: CircularProgressIndicator()),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _editField(OwnFormField105 field) async {
    if (!field.editable || _busy || _pending != null) return;
    _check();
    final draft = TextEditingController(text: _controllers[field.key]!.text);
    try {
      final result = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) {
            String? error = field.validate(draft.text);
            return AlertDialog(
              title: CompanyLogoText113(field.label),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (field.kind == 'choice')
                      DropdownButtonFormField<String>(
                        initialValue: field.options.contains(draft.text)
                            ? draft.text
                            : null,
                        items: [
                          for (final option in field.options)
                            DropdownMenuItem(
                              value: option,
                              child: CompanyLogoText113(option),
                            ),
                        ],
                        onChanged: (v) => update(() => draft.text = v ?? ''),
                        decoration: InputDecoration(labelText: field.label),
                      )
                    else
                      TextField(
                        controller: draft,
                        autofocus: true,
                        maxLines: field.kind == 'text' ? 3 : 1,
                        keyboardType: field.kind == 'money'
                            ? TextInputType.number
                            : field.kind == 'date'
                            ? TextInputType.datetime
                            : TextInputType.text,
                        onChanged: (_) => update(() {}),
                        decoration: InputDecoration(
                          labelText: field.label,
                          hintText: field.kind == 'date' ? 'YYYY-MM-DD' : null,
                          errorText: error,
                        ),
                      ),
                    if (field.required) const CompanyLogoText113('必須項目です。'),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const CompanyLogoText113('キャンセル'),
                ),
                FilledButton(
                  onPressed: error != null
                      ? null
                      : () => Navigator.pop(dialogContext, draft.text),
                  child: const CompanyLogoText113('入力を反映'),
                ),
              ],
            );
          },
        ),
      );
      if (_current && result != null) {
        setState(() {
          _controllers[field.key]!.text = result;
          _reviewed = false;
        });
      }
    } finally {
      draft.dispose();
    }
  }

  Widget _input(OwnFormField105 field, DocumentElement87 e, double scale) {
    final editable = field.editable && !_busy && _pending == null;
    final value = _controllers[field.key]!.text;
    return Transform.rotate(
      angle: e.rotation,
      alignment: Alignment.topLeft,
      child: Tooltip(
        message: field.editable ? field.label : '${field.label}（会社設定）',
        child: InkWell(
          onTap: editable ? () => _editField(field) : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border:
                  field.key != 'original07-sex' &&
                      field.editable &&
                      (field.source == null || value.trim().isEmpty)
                  ? Border.all(color: Colors.blue)
                  : null,
            ),
            child: CompanyLogoText113(
              value.isEmpty ? field.label : e.copy(text: value).displayText,
              style: TextStyle(
                fontSize: e.fontSize * scale,
                color: value.isEmpty ? Colors.blueGrey : Colors.black,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

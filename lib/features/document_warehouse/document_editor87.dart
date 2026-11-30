import 'document_company_name_dialog125.dart';
import 'warehouse_stamp_library117.dart';
import 'document_stamp_handles128.dart';

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../international/language_controller.dart';
import 'document_layout87.dart';
import 'document_input_validation123.dart';
import 'document_warehouse_help87.dart';
import 'document_pdf87.dart';
import 'document_image_cache88.dart';
import 'document_warehouse_repository87.dart';

class DocumentEditor87 extends StatefulWidget {
  const DocumentEditor87({
    super.key,
    required this.repository,
    required this.template,
    this.workerId,
    this.templateMode = false,
    this.pageLoader = DocumentPdf87.pages,
    this.draft,
  });
  final DocumentWarehouseRepository87 repository;
  final WarehouseEntry87 template;
  final String? workerId;
  final bool templateMode;
  final Stream<DocumentPage87> Function(Uint8List) pageLoader;
  final WarehouseEntry87? draft;
  @override
  State<DocumentEditor87> createState() => _DocumentEditor87State();
}

class _DocumentEditor87State extends State<DocumentEditor87> {
  final _pages = <DocumentPage87>[];
  VoidCallback? _releaseSourceWatch, _releaseDraftWatch;
  void _retainDraftWatch() {
    _releaseDraftWatch?.call();
    _releaseDraftWatch = null;
    final current = _saved;
    if (current != null && !widget.templateMode) {
      _releaseDraftWatch = widget.repository.retainDocument(
        kind: 'draft',
        id: current.id,
        version: current.version,
      );
    }
  }

  final _cache = <int, DocumentPage87>{};
  Uint8List? _source;
  int get _pageCount => widget.template.pageGeometry.isEmpty
      ? _pages.length
      : widget.template.pageGeometry.length;
  Future<void> _goPage(int index) async {
    if (_busy || _revoked) return;
    setState(() {
      _page = index;
      _loading = true;
    });
    try {
      if (!_cache.containsKey(index) &&
          _source != null &&
          widget.template.pageGeometry.isNotEmpty) {
        final p = await DocumentPdf87.page(
          _source!,
          index,
          width: widget.template.pageGeometry[index].width,
          height: widget.template.pageGeometry[index].height,
        );
        widget.repository.requireCurrent();
        if (!mounted || _revoked) return;
        _cache[index] = p;
        _cache.removeWhere((key, p) {
          final remove = (key - index).abs() > 1;
          if (remove) evictDocumentImage88(p.png);
          return remove;
        });
      }
    } catch (_) {
      _fail();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  final _stamps = <String, Uint8List>{};
  void _clearImages88() {
    for (final p in _pages) {
      evictDocumentImage88(p.png);
    }
    for (final p in _cache.values) {
      evictDocumentImage88(p.png);
    }
    for (final b in _stamps.values) {
      evictDocumentImage88(b);
    }
    _pages.clear();
    _cache.clear();
    _stamps.clear();
  }

  final _elements = <DocumentElement87>[];
  final _name = TextEditingController();
  Map<String, String> _fields = {};
  WarehouseEntry87? _saved;
  bool _loading = true,
      _busy = false,
      _revoked = false,
      _dirty = false,
      _saveUncertain = false;
  String? _error, _selected;
  int _page = 0, _serial = 0;
  @override
  void initState() {
    super.initState();
    _saved = widget.draft;
    _name.text = widget.draft?.name ?? widget.template.name;
    _elements.addAll(widget.draft?.elements ?? widget.template.elements);
    widget.repository.addListener(_scope);
    _releaseSourceWatch = widget.repository.retainDocument(
      kind: 'template',
      id: widget.template.id,
      version: widget.template.version,
    );
    _retainDraftWatch();
    _load();
  }

  void _scope() {
    try {
      widget.repository.requireCurrent();
    } catch (_) {
      if (mounted) {
        setState(() {
          _revoked = true;
          _clearImages88();
          _source = null;
          _elements.clear();
          _fields.clear();
          _name.clear();
        });
      }
    }
  }

  Future<void> _load() async {
    try {
      final b = await widget.repository.asset(widget.template.assetId);
      final f = widget.draft == null
          ? await widget.repository.autofill(widget.workerId)
          : <String, String>{};
      if (widget.draft == null && !widget.templateMode) {
        for (var i = 0; i < _elements.length; i++) {
          final e = _elements[i];
          if (e.kind == 'text' && e.field != null && f.containsKey(e.field)) {
            _elements[i] = e.copy(text: f[e.field]);
          }
        }
      }
      for (final e in _elements.where((e) => e.kind == 'stamp')) {
        if (e.assetId != null) {
          _stamps[e.assetId!] = await widget.repository.asset(e.assetId!);
        }
      }
      _source = b;
      if (widget.template.pageGeometry.isNotEmpty) {
        final p = await DocumentPdf87.page(
          b,
          0,
          width: widget.template.pageGeometry[0].width,
          height: widget.template.pageGeometry[0].height,
        );
        widget.repository.requireCurrent();
        if (!mounted || _revoked) return;
        setState(() => _cache[0] = p);
      } else {
        await for (final p in widget.pageLoader(b)) {
          widget.repository.requireCurrent();
          if (!mounted || _revoked) return;
          setState(() => _pages.add(p));
        }
      }
      if (mounted) {
        setState(() {
          _fields = f;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = warehouseText87(
            '書類の権限またはPDFを確認できません。開き直してください。',
            'Unable to verify document access or PDF. Reopen this page.',
          );
        });
      }
    }
  }

  @override
  void dispose() {
    widget.repository.removeListener(_scope);
    _releaseSourceWatch?.call();
    _releaseSourceWatch = null;
    _releaseDraftWatch?.call();
    _releaseDraftWatch = null;
    _clearImages88();
    _source = null;
    _elements.clear();
    _fields.clear();
    _name.dispose();
    super.dispose();
  }

  Future<void> _changeCompanyName125() async {
    if (_busy || _loading || _revoked || widget.templateMode) return;
    final names = _elements
        .where(
          (e) =>
              e.kind == 'text' &&
              const {
                'company.name',
                'company.address',
                'company.postal_code',
                'company.representative_name',
                'company.phone',
                'company.fax',
              }.contains(e.field),
        )
        .toList();
    if (names.isEmpty) return;
    try {
      final value = await editDocumentCompanyName125(
        context,
        initial: {for (final e in names) e.field!: e.text},
        requireScope: widget.repository.requireCurrent,
      );
      if (value == null || !mounted || _revoked) return;
      widget.repository.requireCurrent();
      setState(() {
        for (var i = 0; i < _elements.length; i++) {
          if (_elements[i].kind == 'text' &&
              value.containsKey(_elements[i].field)) {
            _elements[i] = _elements[i].copy(text: value[_elements[i].field]!);
          }
        }
        _dirty = true;
      });
    } catch (error) {
      _outputError(error);
    }
  }

  Future<void> _edit(DocumentElement87? original) async {
    final edited = await Navigator.of(context).push<DocumentElement87>(
      MaterialPageRoute(
        builder: (_) => _TextFieldPage87(
          element:
              original ??
              DocumentElement87(
                id: 'local-${DateTime.now().microsecondsSinceEpoch}-${_serial++}',
                page: _page,
                kind: 'text',
                x: 24,
                y: 24,
                width: 220,
                height: 48,
              ),
          fields: _fields,
          repository: widget.repository,
        ),
      ),
    );
    if (edited == null || !mounted || _revoked) return;
    widget.repository.requireCurrent();
    setState(() {
      _elements.removeWhere((e) => e.id == edited.id);
      _elements.add(edited);
      _selected = edited.id;
      _dirty = true;
    });
  }

  Future<void> _stamp() async {
    if (_busy || _revoked) return;
    setState(() => _busy = true);
    try {
      final snapshot = widget.repository.snapshot;
      if (snapshot?.permits('stamp_use') != true) return;
      final choice = await Navigator.of(context)
          .push<WarehouseStampSelection117>(
            MaterialPageRoute(
              builder: (_) => WarehouseStampLibrary117(
                repository: widget.repository,
                choose: true,
              ),
            ),
          );
      if (choice == null || !mounted || _revoked) return;
      final bytes = choice.png, id = choice.id;
      widget.repository.requireCurrent();
      if (!mounted || _revoked) return;
      setState(() {
        _stamps[id] = bytes;
        final e = DocumentElement87(
          id: 'stamp-${_serial++}',
          page: _page,
          kind: 'stamp',
          x: 24,
          y: 24,
          width: 64,
          height: 64,
          assetId: id,
        );
        _elements.add(e);
        _selected = e.id;
        _dirty = true;
      });
    } catch (_) {
      _fail();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fail() {
    if (mounted) {
      setState(
        () => _error = warehouseText87(
          '処理を確認できません。再送せず保存状態を確認してください。',
          'Unable to confirm the operation. Check the saved state before retrying.',
        ),
      );
    }
  }

  Future<void> _save() async {
    if (_busy || _revoked || _saveUncertain || _pageCount == 0) return;
    setState(() => _busy = true);
    final submitted = List<DocumentElement87>.of(_elements);
    final submittedName = _name.text.trim();
    var writeStarted = false;
    try {
      widget.repository.requireCurrent();
      if (submittedName.runes.length > 160) {
        throw FormatException(
          warehouseText87(
            '書類名：160文字以内にしてください。',
            'Document name: Use no more than 160 characters.',
          ),
        );
      }
      Uint8List? pdf, thumb;
      if (!widget.templateMode) {
        final rendered = <DocumentPage87>[];
        if (widget.template.pageGeometry.isNotEmpty && _source != null) {
          for (var i = 0; i < _pageCount; i++) {
            widget.repository.requireCurrent();
            rendered.add(
              _cache[i] ??
                  await DocumentPdf87.page(
                    _source!,
                    i,
                    width: widget.template.pageGeometry[i].width,
                    height: widget.template.pageGeometry[i].height,
                  ),
            );
          }
        } else {
          rendered.addAll(_pages);
        }
        pdf = await DocumentPdf87.flatten(rendered, submitted, _stamps);
        thumb = await Printing.raster(
          pdf,
          pages: [0],
          dpi: 36,
        ).first.then((p) => p.toPng());
      }
      writeStarted = true;
      final saved = widget.templateMode
          ? await widget.repository.saveTemplateLayout(
              _saved ?? widget.template,
              submitted,
            )
          : await widget.repository.saveDraft(
              prior: _saved,
              template: widget.template,
              workerId: widget.workerId,
              name: submittedName,
              elements: submitted,
              flattened: pdf,
              thumbnail: thumb,
            );
      widget.repository.requireCurrent();
      if (mounted && !_revoked) {
        setState(() {
          _saved = saved;
          if (widget.templateMode) {
            _releaseSourceWatch?.call();
            _releaseSourceWatch = widget.repository.retainDocument(
              kind: 'template',
              id: saved.id,
              version: saved.version,
            );
          }
          _retainDraftWatch();
          _dirty = false;
          _error = null;
        });
      }
    } catch (error) {
      if (writeStarted && mounted) {
        setState(() => _saveUncertain = true);
        _fail();
      } else {
        _outputError(error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List> _currentPdf() async {
    widget.repository.requireCurrent();
    final rendered = <DocumentPage87>[];
    if (widget.template.pageGeometry.isNotEmpty && _source != null) {
      for (var i = 0; i < _pageCount; i++) {
        rendered.add(
          _cache[i] ??
              await DocumentPdf87.page(
                _source!,
                i,
                width: widget.template.pageGeometry[i].width,
                height: widget.template.pageGeometry[i].height,
              ),
        );
        widget.repository.requireCurrent();
      }
    } else {
      rendered.addAll(_pages);
    }
    final bytes = await DocumentPdf87.flatten(
      rendered,
      List.of(_elements),
      _stamps,
    );
    widget.repository.requireCurrent();
    return bytes;
  }

  Future<void> _preview() async {
    if (_busy || _revoked || _saveUncertain || _pageCount == 0) return;
    setState(() => _busy = true);
    try {
      final bytes = await _currentPdf();
      if (!mounted || _revoked) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(warehouseText87('PDF確認', 'Review PDF'))),
            body: ListenableBuilder(
              listenable: widget.repository,
              builder: (_, _) {
                try {
                  widget.repository.requireCurrent();
                } catch (_) {
                  return const SizedBox.shrink();
                }
                return PdfPreview(
                  build: (_) async {
                    widget.repository.requireCurrent();
                    return bytes;
                  },
                  allowPrinting: false,
                  allowSharing: false,
                  canChangePageFormat: false,
                  canChangeOrientation: false,
                  canDebug: false,
                );
              },
            ),
          ),
        ),
      );
    } catch (error) {
      _outputError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _outputError(Object error) {
    if (mounted) {
      setState(
        () => _error = error is FormatException
            ? error.message
            : error is StateError && error.message.toString().startsWith('入力欄')
            ? error.message.toString()
            : warehouseText87(
                'PDFを作成できません。書類の権限・配置を確認してください。',
                'Unable to create PDF. Check document access and field placement.',
              ),
      );
    }
  }

  Future<void> _print() async {
    if (_busy || _revoked || _saveUncertain || _pageCount == 0) return;
    setState(() => _busy = true);
    try {
      final bytes = await _currentPdf();
      await Printing.layoutPdf(
        onLayout: (_) async {
          widget.repository.requireCurrent();
          return bytes;
        },
      );
    } catch (error) {
      _outputError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    if (_revoked) {
      return Scaffold(
        appBar: AppBar(
          title: Text(warehouseText87('書類を開き直してください', 'Reopen document')),
        ),
        body: const SizedBox.shrink(),
      );
    }
    final p = widget.template.pageGeometry.isEmpty
        ? (_pages.isEmpty ? null : _pages[_page])
        : _cache[_page];
    final selected = _elements.where((e) => e.id == _selected).firstOrNull;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        final discard = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(
              warehouseText87('未保存の変更を破棄しますか？', 'Discard unsaved changes?'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(warehouseText87('編集を続ける', 'Keep editing')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(warehouseText87('破棄して戻る', 'Discard and go back')),
              ),
            ],
          ),
        );
        if (discard == true && context.mounted) {
          setState(() => _dirty = false);
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(warehouseText87('書類の入力・確認', 'Edit document')),
          actions: [
            if (!widget.templateMode &&
                _elements.any(
                  (e) =>
                      e.kind == 'text' &&
                      const {
                        'company.name',
                        'company.address',
                        'company.postal_code',
                        'company.representative_name',
                        'company.phone',
                        'company.fax',
                      }.contains(e.field),
                ))
              TextButton.icon(
                key: const Key('warehouse-company-name125'),
                onPressed: _busy || _loading || _revoked
                    ? null
                    : _changeCompanyName125,
                icon: const Icon(Icons.business),
                label: Text(
                  warehouseText87('会社情報を変更', 'Change company information'),
                ),
              ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: _busy,
          child: Column(
            children: [
              if (_loading) const LinearProgressIndicator(),
              if (_error != null)
                Padding(padding: const EdgeInsets.all(8), child: Text(_error!)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _name,
                  onChanged: (_) => setState(() => _dirty = true),
                  decoration: InputDecoration(
                    labelText: warehouseText87(
                      '書類名（非公開下書き）',
                      'Name (private draft)',
                    ),
                  ),
                ),
              ),
              if (p != null)
                Expanded(
                  child: LayoutBuilder(
                    builder: (c, box) {
                      final scale = math
                          .min(
                            (box.maxWidth - 16) / p.width,
                            (box.maxHeight - 16) / p.height,
                          )
                          .clamp(0.01, 10.0);
                      return InteractiveViewer(
                        minScale: 0.5,
                        maxScale: 5,
                        child: Center(
                          child: SizedBox(
                            width: p.width * scale,
                            height: p.height * scale,
                            child: Stack(
                              clipBehavior: Clip.hardEdge,
                              children: [
                                Positioned.fill(
                                  child: Image.memory(p.png, fit: BoxFit.fill),
                                ),
                                for (final e in _elements.where(
                                  (e) => e.page == _page,
                                ))
                                  Positioned(
                                    left: e.x * scale,
                                    top: e.y * scale,
                                    width: e.width * scale,
                                    height: e.height * scale,
                                    child: GestureDetector(
                                      key: ValueKey('document-element-${e.id}'),
                                      onTap: () =>
                                          setState(() => _selected = e.id),
                                      onDoubleTap: e.kind == 'text'
                                          ? () => _edit(e)
                                          : null,
                                      onPanUpdate: (d) => setState(() {
                                        final index = _elements.indexOf(e);
                                        _elements[index] = e.move(
                                          d.delta / scale,
                                          Size(p.width, p.height),
                                        );
                                        _selected = e.id;
                                        _dirty = true;
                                      }),
                                      child: Transform.rotate(
                                        angle: e.rotation,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: e.id == _selected
                                                  ? Colors.blue
                                                  : Colors.transparent,
                                            ),
                                          ),
                                          child: e.kind == 'text'
                                              ? Text(
                                                  e.text,
                                                  textAlign: e.uiTextAlign,
                                                  style: TextStyle(
                                                    fontSize:
                                                        e.fontSize * scale,
                                                    color: Colors.black,
                                                  ),
                                                )
                                              : e.id == _selected
                                              ? DocumentStampHandles128(
                                                  label: warehouseText87(
                                                    '角をドラッグして印鑑サイズを変更',
                                                    'Drag corner to resize stamp',
                                                  ),
                                                  onResize: (delta, left, top) {
                                                    if (_busy || _revoked) {
                                                      return;
                                                    }
                                                    setState(() {
                                                      final index = _elements
                                                          .indexWhere(
                                                            (v) => v.id == e.id,
                                                          );
                                                      if (index < 0) return;
                                                      _elements[index] =
                                                          _elements[index]
                                                              .resizeStamp(
                                                                delta / scale,
                                                                Size(
                                                                  p.width,
                                                                  p.height,
                                                                ),
                                                                left: left,
                                                                top: top,
                                                              );
                                                      _dirty = true;
                                                    });
                                                  },
                                                  child: Image.memory(
                                                    _stamps[e.assetId]!,
                                                    fit: BoxFit.contain,
                                                  ),
                                                )
                                              : Image.memory(
                                                  _stamps[e.assetId]!,
                                                  fit: BoxFit.contain,
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (p != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _page > 0 ? () => _goPage(_page - 1) : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text('${_page + 1}/$_pageCount'),
                    IconButton(
                      onPressed: _page + 1 < _pageCount
                          ? () => _goPage(_page + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                    if (selected != null) ...[
                      IconButton(
                        tooltip: warehouseText87('編集', 'Edit'),
                        onPressed: () => _edit(selected),
                        icon: const Icon(Icons.edit),
                      ),
                      IconButton(
                        tooltip: warehouseText87('削除', 'Remove'),
                        onPressed:
                            !widget.templateMode &&
                                selected.id.startsWith('required-')
                            ? null
                            : () => setState(() {
                                _elements.remove(selected);
                                _selected = null;
                                _dirty = true;
                              }),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ],
                ),
              SafeArea(
                top: false,
                child: Wrap(
                  spacing: 8,
                  children: [
                    TextButton.icon(
                      onPressed: p == null || _busy ? null : () => _edit(null),
                      icon: const Icon(Icons.text_fields),
                      label: Text(warehouseText87('文字', 'Text')),
                    ),
                    TextButton.icon(
                      onPressed: p == null || _busy ? null : _stamp,
                      icon: const Icon(Icons.approval_outlined),
                      label: Text(warehouseText87('印鑑', 'Stamp')),
                    ),
                    FilledButton(
                      onPressed: p == null || _busy || _saveUncertain
                          ? null
                          : _save,
                      child: Text(
                        warehouseText87(
                          widget.templateMode ? 'ひな型の版を保存' : '非公開で保存',
                          widget.templateMode
                              ? 'Save template version'
                              : 'Save privately',
                        ),
                      ),
                    ),
                    if (!widget.templateMode)
                      TextButton(
                        key: const Key('warehouse-pdf-preview123'),
                        onPressed: p == null || _busy || _saveUncertain
                            ? null
                            : _preview,
                        child: Text(warehouseText87('PDF確認', 'Review PDF')),
                      ),
                    TextButton(
                      onPressed:
                          widget.templateMode ||
                              p == null ||
                              _busy ||
                              _saveUncertain
                          ? null
                          : _print,
                      child: Text(warehouseText87('印刷', 'Print')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TextFieldPage87 extends StatefulWidget {
  const _TextFieldPage87({
    required this.element,
    required this.fields,
    required this.repository,
  });
  final DocumentElement87 element;
  final Map<String, String> fields;
  final DocumentWarehouseRepository87 repository;
  @override
  State<_TextFieldPage87> createState() => _TextFieldPage87State();
}

class _TextFieldPage87State extends State<_TextFieldPage87> {
  bool _revoked = false;
  @override
  void initState() {
    super.initState();
    widget.repository.addListener(_scope);
  }

  void _scope() {
    try {
      widget.repository.requireCurrent();
    } catch (_) {
      for (final c in [_text, _width, _height, _font, _rotation]) {
        c.clear();
      }
      if (mounted) setState(() => _revoked = true);
    }
  }

  late final _text = TextEditingController(text: widget.element.text);
  late final _width = TextEditingController(
    text: widget.element.width.toString(),
  );
  late final _height = TextEditingController(
    text: widget.element.height.toString(),
  );
  late final _font = TextEditingController(
    text: widget.element.fontSize.toString(),
  );
  late final _rotation = TextEditingController(
    text: (widget.element.rotation * 180 / math.pi).round().toString(),
  );
  String? _field;
  String? _inputError;
  @override
  void dispose() {
    widget.repository.removeListener(_scope);
    for (final c in [_text, _width, _height, _font, _rotation]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _revoked
      ? Scaffold(
          appBar: AppBar(
            title: Text(warehouseText87('開き直してください', 'Reopen this page')),
          ),
        )
      : Scaffold(
          appBar: AppBar(
            title: Text(warehouseText87('文字・配置の編集', 'Edit text and placement')),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_inputError != null)
                Text(_inputError!, style: const TextStyle(color: Colors.red)),
              if (widget.element.kind == 'text')
                TextField(
                  controller: _text,
                  maxLines: null,
                  decoration: InputDecoration(
                    labelText: warehouseText87('入力内容', 'Text'),
                  ),
                ),
              if (widget.element.kind == 'text' && widget.fields.isNotEmpty)
                DropdownButtonFormField<String>(
                  items: [
                    for (final k in widget.fields.keys)
                      DropdownMenuItem(value: k, child: Text(k)),
                  ],
                  onChanged: (k) {
                    _field = k;
                    _text.text = widget.fields[k] ?? '';
                  },
                  decoration: InputDecoration(
                    labelText: warehouseText87(
                      '登録情報から入力（書類だけ変更）',
                      'Insert authorized data (document only)',
                    ),
                  ),
                ),
              for (final f in [
                (warehouseText87('幅（pt）', 'Width (pt)'), _width),
                (warehouseText87('高さ（pt）', 'Height (pt)'), _height),
                (warehouseText87('文字サイズ', 'Font size'), _font),
                (
                  warehouseText87(
                    '回転（0・90・180・270度）',
                    'Rotation (0, 90, 180 or 270 degrees)',
                  ),
                  _rotation,
                ),
              ])
                TextField(
                  controller: f.$2,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(labelText: f.$1),
                ),
              FilledButton(
                onPressed: () {
                  final w = double.tryParse(_width.text),
                      h = double.tryParse(_height.text),
                      f = double.tryParse(_font.text),
                      r = double.tryParse(_rotation.text);
                  if (w == null ||
                      h == null ||
                      f == null ||
                      r == null ||
                      [w, h, f, r].any((x) => !x.isFinite) ||
                      w <= 0 ||
                      h <= 0 ||
                      f < 4 ||
                      f > 144 ||
                      !{0.0, 90.0, 180.0, 270.0}.contains(r)) {
                    return;
                  }
                  final candidate = widget.element.copy(
                    text: _text.text,
                    width: w,
                    height: h,
                    fontSize: f,
                    rotation: r * math.pi / 180,
                    field: _field,
                  );
                  try {
                    validateDocumentInput123(candidate);
                  } on FormatException catch (error) {
                    setState(() => _inputError = error.message);
                    return;
                  }
                  Navigator.pop(
                    context,
                    widget.element.copy(
                      text: _text.text,
                      width: w,
                      height: h,
                      fontSize: f,
                      rotation: r * math.pi / 180,
                      field: _field,
                    ),
                  );
                },
                child: Text(warehouseText87('配置に反映', 'Apply to document')),
              ),
            ],
          ),
        );
}

import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import '../document_warehouse/document_pdf87.dart';
import '../document_warehouse/document_layout87.dart';
import '../document_warehouse/document_warehouse_help87.dart';
import '../document_warehouse/document_warehouse_repository87.dart';
import '../document_warehouse/warehouse_stamp_library117.dart';
import 'trade_document_stamp117.dart';

class TradeDocumentStampPage117 extends StatefulWidget {
  const TradeDocumentStampPage117({
    super.key,
    required this.repository,
    required this.canonicalBytes,
    required this.requireSource,
    required this.refreshSource,
    required this.sourceChanges,
    this.initial = const [],
    this.pageLoader = DocumentPdf87.page,
  });
  final DocumentWarehouseRepository87 repository;
  final Uint8List canonicalBytes;
  final VoidCallback requireSource;
  final Future<void> Function() refreshSource;
  final Listenable sourceChanges;
  final List<TradeDocumentStamp117> initial;
  final Future<DocumentPage87> Function(Uint8List, int) pageLoader;
  @override
  State<TradeDocumentStampPage117> createState() => _StampPageState117();
}

class _StampPageState117 extends State<TradeDocumentStampPage117> {
  late final List<TradeDocumentStamp117> _stamps = List.of(widget.initial);
  Uint8List? _paper;
  bool _busy = true, _revoked = false;
  int? _selected;
  String? _error;
  String t(String ja, String en) => warehouseText87(ja, en);
  @override
  void initState() {
    super.initState();
    widget.sourceChanges.addListener(_scope);
    widget.repository.addListener(_scope);
    _load();
  }

  void _require() {
    widget.requireSource();
    widget.repository.requireCurrent();
    if (_revoked || widget.repository.snapshot?.permits('stamp_use') != true) {
      throw StateError('印鑑の利用権限が変わりました。');
    }
  }

  void _scope() {
    try {
      widget.requireSource();
      widget.repository.requireCurrent();
      if (widget.repository.snapshot != null &&
          widget.repository.snapshot?.permits('stamp_use') != true) {
        throw StateError('Stamp access changed');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _revoked = true;
          _paper = null;
          _stamps.clear();
        });
      }
    }
  }

  Future<void> _load() async {
    try {
      await widget.refreshSource();
      await widget.repository.load();
      _require();
      final page = await widget.pageLoader(widget.canonicalBytes, 0);
      _require();
      if (mounted && !_revoked) setState(() => _paper = page.png);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            '書類・倉庫の印鑑権限を確認できません。戻って開き直してください。',
            'Unable to verify document and stamp access. Go back and reopen.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    if (_busy || _revoked || _stamps.length >= 8) return;
    setState(() => _busy = true);
    try {
      await widget.refreshSource();
      _require();
      if (!mounted) return;
      final choice = await Navigator.of(context)
          .push<WarehouseStampSelection117>(
            MaterialPageRoute(
              builder: (_) => WarehouseStampLibrary117(
                repository: widget.repository,
                choose: true,
              ),
            ),
          );
      await widget.refreshSource();
      _require();
      if (choice != null && mounted) {
        setState(() {
          _stamps.add(
            TradeDocumentStamp117(assetId: choice.id, png: choice.png),
          );
          _selected = _stamps.length - 1;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            '印鑑を選択できません。開き直してください。',
            'Unable to select stamp. Reopen this page.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _move(double dx, double dy) {
    if (_busy || _revoked || _selected == null) return;
    try {
      _require();
      final s = _stamps[_selected!];
      setState(() => _stamps[_selected!] = s.moved(s.x + dx, s.y + dy, s.side));
    } catch (_) {
      _scope();
    }
  }

  void _changeSelection117({double? side, bool remove = false}) {
    if (_busy ||
        _revoked ||
        _selected == null ||
        _selected! >= _stamps.length) {
      return;
    }
    try {
      _require();
      final stamp = _stamps[_selected!];
      setState(() {
        if (remove) {
          _stamps.removeAt(_selected!);
          _selected = null;
        } else if (side != null) {
          _stamps[_selected!] = stamp.moved(stamp.x, stamp.y, side);
        }
      });
    } catch (_) {
      _scope();
    }
  }

  Future<void> _apply() async {
    if (_busy || _revoked) return;
    setState(() => _busy = true);
    try {
      await widget.refreshSource();
      await widget.repository.load();
      _require();
      for (final stamp in _stamps) {
        await widget.repository.asset(stamp.assetId);
        _require();
      }
      if (mounted) {
        Navigator.of(
          context,
        ).pop(List<TradeDocumentStamp117>.unmodifiable(_stamps));
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            '配置を反映できません。権限と印鑑を確認してください。',
            'Unable to apply. Check access and stamps.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    widget.sourceChanges.removeListener(_scope);
    widget.repository.removeListener(_scope);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected != null && _selected! < _stamps.length
        ? _stamps[_selected!]
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('印鑑の添付・大きさ調整', 'Attach and resize stamps')),
        actions: [
          TextButton(
            onPressed: _busy || _revoked || _paper == null ? null : _apply,
            child: Text(t('配置を反映', 'Apply')),
          ),
        ],
      ),
      body: _revoked
          ? Center(
              child: Text(
                t(
                  '権限が変わりました。戻って開き直してください。',
                  'Access changed. Go back and reopen.',
                ),
              ),
            )
          : Column(
              children: [
                if (_busy) const LinearProgressIndicator(),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed:
                            _busy || _paper == null || _stamps.length >= 8
                            ? null
                            : _add,
                        icon: const Icon(Icons.approval_outlined),
                        label: Text(
                          t('倉庫から印鑑PNGを選択', 'Choose stamp from warehouse'),
                        ),
                      ),
                      if (selected != null)
                        TextButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _changeSelection117(remove: true),
                          icon: const Icon(Icons.delete_outline),
                          label: Text(t('選択した印鑑を外す', 'Remove selected stamp')),
                        ),
                    ],
                  ),
                ),
                if (selected != null)
                  Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          t(
                            '大きさ ${(selected.side * 25.4 / 72).toStringAsFixed(1)} mm',
                            'Size ${(selected.side * 25.4 / 72).toStringAsFixed(1)} mm',
                          ),
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: selected.side,
                          min: 12,
                          max: 200,
                          onChanged: _busy
                              ? null
                              : (v) => _changeSelection117(side: v),
                        ),
                      ),
                    ],
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    t(
                      '印鑑をドラッグして1ページ目に配置します。元の書類・会社設定は変更しません。',
                      'Drag stamps onto the first page. The original document and company settings stay unchanged.',
                    ),
                  ),
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                Expanded(
                  child: _paper == null
                      ? const SizedBox()
                      : LayoutBuilder(
                          builder: (context, box) {
                            final scale = math.max(
                              .01,
                              math.min(
                                (box.maxWidth - 16) / PdfPageFormat.a4.width,
                                (box.maxHeight - 16) / PdfPageFormat.a4.height,
                              ),
                            );
                            return Center(
                              child: SizedBox(
                                width: PdfPageFormat.a4.width * scale,
                                height: PdfPageFormat.a4.height * scale,
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: Image.memory(
                                        _paper!,
                                        fit: BoxFit.fill,
                                      ),
                                    ),
                                    for (var i = 0; i < _stamps.length; i++)
                                      Positioned(
                                        left: _stamps[i].x * scale,
                                        top: _stamps[i].y * scale,
                                        width: _stamps[i].side * scale,
                                        height: _stamps[i].side * scale,
                                        child: GestureDetector(
                                          onTap: () =>
                                              setState(() => _selected = i),
                                          onPanStart: (_) =>
                                              setState(() => _selected = i),
                                          onPanUpdate: (d) => _move(
                                            d.delta.dx / scale,
                                            d.delta.dy / scale,
                                          ),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                color: _selected == i
                                                    ? Colors.blue
                                                    : Colors.transparent,
                                              ),
                                            ),
                                            child: Image.memory(
                                              _stamps[i].png,
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

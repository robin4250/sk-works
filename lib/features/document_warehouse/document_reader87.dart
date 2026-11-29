import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'document_warehouse_help87.dart';
import 'document_pdf87.dart';
import 'document_image_cache88.dart';
import 'document_layout87.dart';
import 'document_warehouse_repository87.dart';

Future<DocumentPage87> _renderReaderPage88(
  Uint8List bytes,
  int index,
  Size paper,
) => DocumentPdf87.page(bytes, index, width: paper.width, height: paper.height);

/// Only the authorized PDF is fetched. Shared employees never fetch source PDF,
/// editable values, templates or stamp originals. Raster cache is page-bounded.
class DocumentReader87 extends StatefulWidget {
  const DocumentReader87({
    super.key,
    required this.repository,
    required this.entry,
    this.chooseEmployee = false,
    this.kind = 'draft',
    this.pageRenderer = _renderReaderPage88,
  });
  final DocumentWarehouseRepository87 repository;
  final WarehouseEntry87 entry;
  final bool chooseEmployee;
  final String kind;
  final Future<DocumentPage87> Function(Uint8List, int, Size) pageRenderer;
  @override
  State<DocumentReader87> createState() => _DocumentReader87State();
}

class _DocumentReader87State extends State<DocumentReader87> {
  final _pages = <int, DocumentPage87>{};
  VoidCallback? _releaseWatch;
  Uint8List? _bytes;
  bool _failed = false, _loading = true;
  int _page = 0;
  int get _count => widget.entry.pageGeometry.length;
  void _clearPages88() {
    for (final p in _pages.values) {
      evictDocumentImage88(p.png);
    }
    _pages.clear();
  }

  @override
  void initState() {
    super.initState();
    widget.repository.addListener(_check);
    _releaseWatch = widget.repository.retainDocument(
      kind: widget.kind,
      id: widget.entry.id,
      version: widget.entry.version,
    );
    _load();
  }

  void _check() {
    try {
      widget.repository.requireCurrent();
    } catch (_) {
      if (mounted) {
        setState(() {
          _bytes = null;
          _clearPages88();
          _failed = true;
        });
      }
    }
  }

  Future<void> _load() async {
    try {
      final b = await widget.repository.asset(widget.entry.assetId);
      widget.repository.requireCurrent();
      if (!mounted) return;
      _bytes = b;
      if (_count == 0) throw StateError('Page geometry unavailable');
      await _go(0);
    } catch (_) {
      if (mounted) {
        setState(() {
          _bytes = null;
          _clearPages88();
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  Future<void> _go(int index) async {
    if (_bytes == null || _failed) return;
    setState(() {
      _page = index;
      _loading = true;
    });
    try {
      if (!_pages.containsKey(index)) {
        final p = await widget.pageRenderer(
          _bytes!,
          index,
          widget.entry.pageGeometry[index],
        );
        widget.repository.requireCurrent();
        if (!mounted) return;
        _pages[index] = p;
        _pages.removeWhere((k, p) {
          final remove = (k - index).abs() > 1;
          if (remove) evictDocumentImage88(p.png);
          return remove;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    widget.repository.removeListener(_check);
    _releaseWatch?.call();
    _releaseWatch = null;
    _bytes = null;
    _clearPages88();
    super.dispose();
  }

  Future<void> _print() async {
    try {
      final b = await widget.repository.asset(widget.entry.assetId);
      widget.repository.requireCurrent();
      await Printing.layoutPdf(
        onLayout: (_) async {
          widget.repository.requireCurrent();
          return b;
        },
      );
    } catch (_) {
      _check();
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _pages[_page];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry.name),
        actions: [
          IconButton(
            tooltip: warehouseText87('印刷', 'Print'),
            onPressed: _bytes == null || _failed || _loading ? null : _print,
            icon: const Icon(Icons.print),
          ),
        ],
      ),
      bottomNavigationBar: widget.chooseEmployee
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  onPressed: _bytes == null || _failed || _loading
                      ? null
                      : () => Navigator.pop(context, true),
                  child: Text(
                    warehouseText87('従業員を選んで入力', 'Select employee and fill in'),
                  ),
                ),
              ),
            )
          : null,
      body: _failed
          ? Center(
              child: Text(
                warehouseText87(
                  '現在の共有・権限を確認できません。開き直してください。',
                  'Current sharing or access could not be verified. Reopen this page.',
                ),
              ),
            )
          : Column(
              children: [
                if (_loading) const LinearProgressIndicator(),
                Expanded(
                  child: p == null
                      ? const SizedBox.shrink()
                      : InteractiveViewer(
                          maxScale: 5,
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: p.width / p.height,
                              child: Image.memory(p.png, fit: BoxFit.contain),
                            ),
                          ),
                        ),
                ),
                SafeArea(
                  top: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: _loading || _page == 0
                            ? null
                            : () => _go(_page - 1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text('${_page + 1}/$_count'),
                      IconButton(
                        onPressed: _loading || _page + 1 >= _count
                            ? null
                            : () => _go(_page + 1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

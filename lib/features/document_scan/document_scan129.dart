import 'document_rectify129.dart';
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../document_warehouse/document_warehouse_help87.dart';

class DocumentScan129 {
  const DocumentScan129(this.pages, this.pdf);
  final List<Uint8List> pages;
  final Uint8List pdf;

  static Future<Uint8List> createPdf(List<Uint8List> pages) async {
    if (pages.isEmpty ||
        pages.length > 8 ||
        pages.fold<int>(0, (n, p) => n + p.length) > 18 * 1024 * 1024) {
      throw const FormatException('Invalid scan size');
    }
    final document = pw.Document();
    for (final bytes in pages) {
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(8),
          build: (_) => pw.Center(
            child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.contain),
          ),
        ),
      );
    }
    return document.save();
  }

  /// Nothing is uploaded until the caller explicitly saves the reviewed PDF.
  static Future<DocumentScan129?> capture(
    BuildContext context, {
    bool imageOnly = false,
    bool Function()? isCurrent,
    Widget Function(Widget)? scope,
  }) async {
    bool current() {
      try {
        return context.mounted && (isCurrent?.call() ?? true);
      } catch (_) {
        return false;
      }
    }

    Widget guarded(Widget child) =>
        scope?.call(_ScanGuard129(current: current, child: child)) ??
        _ScanGuard129(current: current, child: child);
    if (!current()) return null;
    List<Uint8List>? pages;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      final values = await const MethodChannel(
        'sko.document_scan129',
      ).invokeListMethod<Uint8List>('scan', {'maxPages': imageOnly ? 1 : 8});
      pages = values;
    } else {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 2200,
        maxHeight: 2200,
        imageQuality: 88,
      );
      if (photo == null || !current()) return null;
      final bytes = await photo.readAsBytes();
      if (bytes.length > 10 * 1024 * 1024) {
        throw const FormatException('Scan too large');
      }
      if (!context.mounted || !current()) return null;
      final corrected = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
          builder: (_) => guarded(DocumentCorners129(bytes: bytes)),
        ),
      );
      if (corrected == null) return null;
      pages = [corrected];
    }
    if (pages == null || pages.isEmpty || !current()) return null;
    if (imageOnly && pages.length != 1) {
      throw const FormatException('One receipt per expense');
    }
    final pdf = imageOnly ? Uint8List(0) : await createPdf(pages);
    if (!context.mounted || !current()) return null;
    final accepted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => guarded(
          Scaffold(
            appBar: AppBar(
              title: Text(
                warehouseText87(
                  imageOnly ? '領収書を確認' : 'スキャンPDFを確認',
                  imageOnly ? 'Review receipt' : 'Review scanned PDF',
                ),
              ),
            ),
            body: Column(
              children: [
                Expanded(
                  child: imageOnly
                      ? Image.memory(
                          pages!.single,
                          cacheWidth: 800,
                          fit: BoxFit.contain,
                        )
                      : PdfPreview(
                          build: (_) async => pdf,
                          allowPrinting: false,
                          allowSharing: false,
                          canChangeOrientation: false,
                          canChangePageFormat: false,
                          canDebug: false,
                        ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(
                        warehouseText87(
                          imageOnly ? '金額・内訳の確認へ' : 'このPDFを使う',
                          imageOnly
                              ? 'Review amount and items'
                              : 'Use this PDF',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return accepted == true
        ? DocumentScan129(List.unmodifiable(pages), pdf)
        : null;
  }
}

class DocumentCorners129 extends StatefulWidget {
  const DocumentCorners129({super.key, required this.bytes});
  final Uint8List bytes;
  @override
  State<DocumentCorners129> createState() => _DocumentCorners129State();
}

class _DocumentCorners129State extends State<DocumentCorners129> {
  final _corners = <Offset>[
    const Offset(.03, .03),
    const Offset(.97, .03),
    const Offset(.97, .97),
    const Offset(.03, .97),
  ];
  double _aspect = .75;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _dimensions();
  }

  Future<void> _dimensions() async {
    final codec = await ui.instantiateImageCodec(
      widget.bytes,
      targetWidth: 1000,
    );
    final frame = await codec.getNextFrame();
    final aspect = frame.image.width / frame.image.height;
    frame.image.dispose();
    codec.dispose();
    if (mounted) setState(() => _aspect = aspect);
  }

  String? _error;
  Future<void> _apply() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await compute(rectifyScan129, <String, dynamic>{
        'bytes': widget.bytes,
        'corners': _corners.map((p) => [p.dx, p.dy]).toList(),
      });
      if (mounted) Navigator.pop(context, bytes);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = warehouseText87(
            '紙の四隅を順番どおりに合わせてください。',
            'Align the four corners in order.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(warehouseText87('紙の四隅を合わせる', 'Align paper corners')),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            warehouseText87(
              '丸を紙の四隅に動かすと、正面の形に補正します。',
              'Move the circles to the paper corners to correct perspective.',
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: LayoutBuilder(
              builder: (context, bounds) => AspectRatio(
                aspectRatio: _aspect,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(
                      widget.bytes,
                      cacheWidth: 1000,
                      fit: BoxFit.fill,
                    ),
                    CustomPaint(painter: _CornersPainter129(_corners)),
                    for (var i = 0; i < 4; i++)
                      Positioned(
                        left:
                            _corners[i].dx *
                                (bounds.maxWidth < bounds.maxHeight * _aspect
                                    ? bounds.maxWidth
                                    : bounds.maxHeight * _aspect) -
                            24,
                        top:
                            _corners[i].dy *
                                (bounds.maxWidth < bounds.maxHeight * _aspect
                                    ? bounds.maxWidth / _aspect
                                    : bounds.maxHeight) -
                            24,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanUpdate: _busy
                              ? null
                              : (details) {
                                  final w =
                                      bounds.maxWidth <
                                          bounds.maxHeight * _aspect
                                      ? bounds.maxWidth
                                      : bounds.maxHeight * _aspect;
                                  setState(
                                    () => _corners[i] = Offset(
                                      (_corners[i].dx + details.delta.dx / w)
                                          .clamp(0, 1),
                                      (_corners[i].dy +
                                              details.delta.dy / (w / _aspect))
                                          .clamp(0, 1),
                                    ),
                                  );
                                },
                          child: Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_error != null) Text(_error!),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: _busy ? null : _apply,
              child: Text(
                warehouseText87(
                  _busy ? '補正中…' : '補正してPDF確認',
                  _busy ? 'Correcting…' : 'Correct and review PDF',
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _CornersPainter129 extends CustomPainter {
  _CornersPainter129(this.corners);
  final List<Offset> corners;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(corners.first.dx * size.width, corners.first.dy * size.height);
    for (final p in corners.skip(1)) {
      path.lineTo(p.dx * size.width, p.dy * size.height);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _ScanGuard129 extends StatefulWidget {
  const _ScanGuard129({required this.current, required this.child});
  final bool Function() current;
  final Widget child;
  @override
  State<_ScanGuard129> createState() => _ScanGuard129State();
}

class _ScanGuard129State extends State<_ScanGuard129> {
  Timer? _timer;
  bool _revoked = false;
  bool _check() {
    try {
      return widget.current();
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_revoked && !_check() && mounted) setState(() => _revoked = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _revoked || !_check()
      ? Scaffold(
          appBar: AppBar(),
          body: Center(
            child: Text(
              warehouseText87(
                '会社・本人確認が変わりました。開き直してください。',
                'Access changed. Reopen this page.',
              ),
            ),
          ),
        )
      : widget.child;
}

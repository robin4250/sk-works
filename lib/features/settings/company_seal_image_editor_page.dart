import '../../international/language_controller.dart';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../domain/company_seal_image_processing.dart';
import '../../domain/company_uploaded_seal_png.dart';
import 'company_seal_image_import.dart';

/// Returns a local candidate only. Registration and selection remain explicit
/// actions in the parent settings page after the common document preview.
class CompanySealImageEditorPage extends StatefulWidget {
  const CompanySealImageEditorPage({
    super.key,
    required this.input,
    required this.canEdit,
    this.title,
    this.confirmLabel,
    this.previewHint,
    this.initialRemoveWhite,
    this.initialWhiteFloor = 245,
    this.initialPreserveRed = true,
    this.normalizePaper = false,
  });
  final SealImportInput input;
  final String? title, confirmLabel, previewHint;
  final bool? initialRemoveWhite;
  final double initialWhiteFloor;
  final bool initialPreserveRed, normalizePaper;
  final Future<bool> Function() canEdit;
  @override
  State<CompanySealImageEditorPage> createState() =>
      _CompanySealImageEditorPageState();
}

class _CompanySealImageEditorPageState
    extends State<CompanySealImageEditorPage> {
  SealImportFrame? _original;
  SealImportFrame? _frame;
  CompanyUploadedSealPng? _candidate;
  // Web's image Blob must receive a native typed buffer, not the immutable
  // views exposed by the domain models. Cache copies until the image changes.
  Uint8List? _framePreview, _candidatePreview;
  Rect _crop = const Rect.fromLTRB(0, 0, 1, 1);
  Offset? _start;
  int _page = 0, _generation = 0;
  bool _busy = false, _removeWhite = true, _preserveRed = true;
  double _whiteFloor = 245, _fineRotation = 0;
  String? _error;
  String _photoInk = 'auto';

  @override
  void initState() {
    super.initState();
    _removeWhite =
        widget.initialRemoveWhite ??
        !widget.input.name.toLowerCase().endsWith('.png');
    _whiteFloor = widget.initialWhiteFloor;
    _preserveRed = widget.initialPreserveRed;
    _load(0);
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  Future<bool> _allowed() async {
    final allowed = await widget.canEdit();
    if (!mounted) {
      return false;
    }
    if (!allowed) {
      setState(() => _error = '角印の画像編集は現在利用できません。');
    }
    return allowed;
  }

  Future<void> _load(int page) async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await _allowed()) {
        return;
      }
      final frame = await CompanySealImageImport.decode(
        widget.input,
        pdfPage: page,
      );
      final allowed = await _allowed();
      if (!mounted || generation != _generation || !allowed) {
        return;
      }
      setState(() {
        _original = frame;
        _frame = frame;
        _framePreview = Uint8List.fromList(frame.previewPng);
        _page = page;
        _crop = const Rect.fromLTRB(0, 0, 1, 1);
        _candidate = null;
      });
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _error = '$error');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _rotate() async {
    final frame = _frame;
    if (frame == null || !await _allowed()) {
      return;
    }
    final generation = ++_generation;
    setState(() => _busy = true);
    try {
      final rotated = rotateCompanySealImage(frame.image, 1);
      final png = await CompanySealImageImport.encode(rotated);
      final allowed = await _allowed();
      if (!mounted || generation != _generation || !allowed) {
        return;
      }
      setState(() {
        _frame = SealImportFrame(image: rotated, previewPng: png);
        _framePreview = Uint8List.fromList(png);
        _crop = const Rect.fromLTRB(0, 0, 1, 1);
        _candidate = null;
      });
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _error = '$error');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _prepare() async {
    final frame = _frame;
    if (frame == null || !await _allowed()) {
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final image = frame.image;
      final crop = SealPixelCrop(
        (_crop.left * image.width).floor(),
        (_crop.top * image.height).floor(),
        (_crop.right * image.width).ceil(),
        (_crop.bottom * image.height).ceil(),
      );
      final png = await CompanySealImageImport.prepare(
        image,
        crop,
        photoInk: widget.normalizePaper ? _photoInk : null,
        fineRotationDegrees: widget.normalizePaper ? _fineRotation : 0,
        options: SealImageOptions(
          removeWhite: _removeWhite,
          whiteFloor: _whiteFloor.round(),
          preservePaleRed: _preserveRed,
        ),
      );
      final allowed = await _allowed();
      if (!mounted || generation != _generation || !allowed) {
        return;
      }
      setState(() {
        _candidate = png;
        _candidatePreview = Uint8List.fromList(png.bytes);
      });
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _error = '$error');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _busy = false);
      }
    }
  }

  void _invalidate(VoidCallback change) {
    setState(() {
      change();
      _candidate = null;
      _error = null;
    });
  }

  Offset _point(Offset position, Size size) => Offset(
    (position.dx / size.width).clamp(0.0, 1.0),
    (position.dy / size.height).clamp(0.0, 1.0),
  );

  Widget _comparison(SealImportFrame frame) => LayoutBuilder(
    builder: (context, constraints) {
      final sideBySide = constraints.maxWidth >= 600;
      final width = math.min(
        sideBySide ? 280.0 : 240.0,
        sideBySide ? (constraints.maxWidth - 16) / 2 : constraints.maxWidth,
      );
      Widget panel(String title, Widget image) => SizedBox(
        width: width,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(title),
            ),
            image,
          ],
        ),
      );
      final before = panel(
        SkoLanguageController.isEnglish ? 'Before / crop area' : '元画像・切り抜き範囲',
        SizedBox(
          height: width,
          child: Center(
            child: SizedBox(
              width: math.min(
                width,
                width * frame.image.width / frame.image.height,
              ),
              child: AspectRatio(
                aspectRatio: frame.image.width / frame.image.height,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final size = Size(box.maxWidth, box.maxHeight);
                    return GestureDetector(
                      onPanStart: _busy
                          ? null
                          : (details) {
                              _start = _point(details.localPosition, size);
                              _invalidate(
                                () => _crop = Rect.fromPoints(_start!, _start!),
                              );
                            },
                      onPanUpdate: _busy
                          ? null
                          : (details) {
                              final start = _start;
                              if (start != null) {
                                _invalidate(
                                  () => _crop = Rect.fromPoints(
                                    start,
                                    _point(details.localPosition, size),
                                  ),
                                );
                              }
                            },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(
                            _framePreview!,
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                          ),
                          const IgnorePointer(
                            child: Center(
                              child: Divider(color: Colors.blue, thickness: .5),
                            ),
                          ),
                          Positioned(
                            left: _crop.left * size.width,
                            top: _crop.top * size.height,
                            width: math.max(1.0, _crop.width * size.width),
                            height: math.max(1.0, _crop.height * size.height),
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.blue,
                                    width: 2,
                                  ),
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
            ),
          ),
        ),
      );
      final after = panel(
        SkoLanguageController.isEnglish ? 'After adjustment' : '調整後',
        AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(
            painter: _CheckerPainter(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(
                  _candidate != null ? _candidatePreview! : _framePreview!,
                  fit: BoxFit.contain,
                ),
                const IgnorePointer(
                  child: Center(
                    child: Divider(color: Colors.blue, thickness: .5),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: sideBySide
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [before, const SizedBox(width: 16), after],
              )
            : Column(children: [before, const SizedBox(height: 16), after]),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final frame = _frame;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? SkoLanguageController.tr("角印を切り抜いてPNG化")),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            SkoLanguageController.tr(
              "印影だけをドラッグして囲んでください。元の写真は変更されません。この画面では保存しません。",
            ),
          ),
          if (widget.input.isPdf)
            Row(
              children: [
                IconButton(
                  onPressed: _busy || _page == 0
                      ? null
                      : () => _load(_page - 1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  SkoLanguageController.trParams("{value0}ページ目", {
                    "value0": _page + 1,
                  }),
                ),
                IconButton(
                  onPressed:
                      _busy || _page + 1 >= CompanySealImageImport.maxPdfPages
                      ? null
                      : () => _load(_page + 1),
                  icon: const Icon(Icons.chevron_right),
                ),
                Expanded(
                  child: Text(
                    SkoLanguageController.tr("表示したページだけを画像化します。最大20ページ目まで。"),
                  ),
                ),
              ],
            ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Text(
              SkoLanguageController.tr(_error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (frame != null) _comparison(frame),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: _busy || frame == null ? null : _rotate,
                child: Text(SkoLanguageController.tr("90度回転")),
              ),
              TextButton(
                onPressed: _busy || _original == null
                    ? null
                    : () => _invalidate(() {
                        _frame = _original;
                        _framePreview = Uint8List.fromList(
                          _original!.previewPng,
                        );
                        _crop = const Rect.fromLTRB(0, 0, 1, 1);
                        _whiteFloor = 245;
                        _preserveRed = true;
                        _removeWhite = !widget.input.name
                            .toLowerCase()
                            .endsWith('.png');
                      }),
                child: Text(SkoLanguageController.tr("このページの元画像に戻す")),
              ),
            ],
          ),
          SwitchListTile(
            title: Text(SkoLanguageController.tr("白い背景を透明にする")),
            value: _removeWhite,
            onChanged: _busy
                ? null
                : (value) => _invalidate(() => _removeWhite = value),
          ),
          if (_removeWhite) ...[
            Text(SkoLanguageController.tr("白背景の調整（薄い印影を確認しながら調整してください）")),
            Slider(
              min: 180,
              max: 255,
              divisions: 75,
              value: _whiteFloor,
              label: '${_whiteFloor.round()}',
              onChanged: _busy
                  ? null
                  : (value) => _invalidate(() => _whiteFloor = value),
            ),
            SwitchListTile(
              title: Text(SkoLanguageController.tr("薄い赤の線を残す")),
              value: _preserveRed,
              onChanged: _busy
                  ? null
                  : (value) => _invalidate(() => _preserveRed = value),
            ),
          ],
          if (widget.normalizePaper)
            DropdownButtonFormField<String>(
              initialValue: _photoInk,
              decoration: InputDecoration(
                labelText: SkoLanguageController.isEnglish
                    ? 'Stamp ink'
                    : '印影の色',
              ),
              items: [
                for (final entry in [
                  ('auto', '自動（赤・黒）', 'Auto (red / black)'),
                  ('red', '赤い印影', 'Red ink'),
                  ('black', '黒い印影', 'Black ink'),
                ])
                  DropdownMenuItem(
                    value: entry.$1,
                    child: Text(
                      SkoLanguageController.isEnglish ? entry.$3 : entry.$2,
                    ),
                  ),
              ],
              onChanged: _busy
                  ? null
                  : (value) {
                      if (value != null) _invalidate(() => _photoInk = value);
                    },
            ),
          if (widget.normalizePaper) ...[
            Text(
              SkoLanguageController.isEnglish
                  ? 'Level adjustment: ${_fineRotation.toStringAsFixed(1)}°'
                  : '水平調整：${_fineRotation.toStringAsFixed(1)}°',
            ),
            Slider(
              min: -15,
              max: 15,
              divisions: 300,
              value: _fineRotation,
              onChanged: _busy
                  ? null
                  : (v) => _invalidate(() => _fineRotation = v),
              onChangeEnd: _busy ? null : (_) => _prepare(),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () {
                      _invalidate(() => _fineRotation = 0);
                      _prepare();
                    },
              child: Text(
                SkoLanguageController.isEnglish
                    ? 'Reset level adjustment'
                    : '水平調整をリセット',
              ),
            ),
          ],
          FilledButton(
            onPressed: _busy || frame == null ? null : _prepare,
            child: Text(SkoLanguageController.tr("選んだ範囲をPNG化")),
          ),
          if (_candidate case final candidate?) ...[
            const SizedBox(height: 12),
            Text(
              widget.previewHint ??
                  SkoLanguageController.tr(
                    "1024×1024 PNG・帳票上の角印サイズは共通設定のままです。線や余白を確認してください。",
                  ),
            ),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () async {
                      final allowed = await _allowed();
                      if (!context.mounted ||
                          !allowed ||
                          _candidate != candidate) {
                        return;
                      }
                      Navigator.of(context).pop(candidate);
                    },
              child: Text(
                widget.confirmLabel ??
                    SkoLanguageController.tr("このPNGを追加候補にする（まだ保存しない）"),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 12.0;
    for (var y = 0; y < (size.height / cell).ceil(); y++) {
      for (var x = 0; x < (size.width / cell).ceil(); x++) {
        canvas.drawRect(
          Rect.fromLTWH(x * cell, y * cell, cell, cell),
          Paint()
            ..color = (x + y).isEven ? Colors.white : const Color(0xffdddddd),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerPainter oldDelegate) => false;
}

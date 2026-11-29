import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class FormInk105 {
  const FormInk105(this.strokes, this.png);
  final List<List<Offset>> strokes;
  final Uint8List png;
  List<Object> get json => [
    for (final s in strokes)
      [
        for (final p in s) {'x': p.dx, 'y': p.dy},
      ],
  ];
}

class FormSignaturePad105 extends StatefulWidget {
  const FormSignaturePad105({
    super.key,
    required this.name,
    this.penOnly = false,
  });
  final String name;
  final bool penOnly;
  @override
  State<FormSignaturePad105> createState() => _FormSignaturePad105State();
}

class _FormSignaturePad105State extends State<FormSignaturePad105> {
  final _strokes = <List<Offset>>[];
  List<Offset>? _active;
  int? _pointer;
  bool _confirmed = false, _busy = false;
  String? _error;
  Size? _canvasSize;

  void _observeCanvasSize(Size size) {
    final previous = _canvasSize;
    _canvasSize = size;
    if (previous == null ||
        previous == size ||
        (_pointer == null && !_confirmed)) {
      return;
    }
    final pointer = _pointer;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _canvasSize != size || _pointer != pointer) return;
      setState(() {
        final hadActiveStroke = _pointer != null;
        _active = null;
        _pointer = null;
        _confirmed = false;
        if (hadActiveStroke) {
          _error = '画面サイズが変わったため、書きかけの線を取り消しました。続けて署名してください。';
        }
      });
    });
  }

  Offset _point(Offset p, Size size) =>
      Offset((p.dx / size.width).clamp(0, 1), (p.dy / size.height).clamp(0, 1));
  Future<void> _save() async {
    if (_busy || _pointer != null) return;
    final points = _strokes.expand((s) => s).toList();
    if (!_confirmed ||
        points.length < 12 ||
        points.map((p) => p.dx).reduce((a, b) => a > b ? a : b) -
                points.map((p) => p.dx).reduce((a, b) => a < b ? a : b) <
            .035 ||
        points.map((p) => p.dy).reduce((a, b) => a > b ? a : b) -
                points.map((p) => p.dy).reduce((a, b) => a < b ? a : b) <
            .025) {
      setState(() => _error = '内容の確認にチェックし、氏名を大きめに署名してください。');
      return;
    }
    setState(() => _busy = true);
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(Colors.white, BlendMode.src);
      _InkPainter(_strokes).paint(canvas, const Size(3600, 1200));
      final picture = recorder.endRecording();
      final image = await picture.toImage(3600, 1200);
      picture.dispose();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) throw StateError('PNG unavailable');
      if (mounted) {
        Navigator.pop(
          context,
          FormInk105([
            for (final s in _strokes) List.unmodifiable(s),
          ], data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes)),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = '署名画像を作れませんでした。もう一度確認してください。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _buildStandard(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.penOnly ? '会社のiPadで本サイン' : '内容確認・仮サイン')),
    body: SafeArea(
      child: ListView(
        physics: _pointer != null ? const NeverScrollableScrollPhysics() : null,
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.name, style: Theme.of(context).textTheme.headlineSmall),
          Text(
            widget.penOnly
                ? '本人がApple Pencilなどのペンで、氏名を鮮明に書いてください。'
                : '氏名を仮サインしてください。このサインだけでは本登録になりません。',
          ),
          const SizedBox(height: 16),
          _signatureCanvas(),
          Row(
            children: [
              TextButton(
                onPressed: (_busy || _pointer != null)
                    ? null
                    : () => setState(() {
                        if (_strokes.isNotEmpty) _strokes.removeLast();
                        _confirmed = false;
                      }),
                child: const Text('一つ戻す'),
              ),
              TextButton(
                onPressed: (_busy || _pointer != null)
                    ? null
                    : () => setState(() {
                        _strokes.clear();
                        _confirmed = false;
                      }),
                child: const Text('書き直す'),
              ),
            ],
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _confirmed,
            onChanged: (_busy || _pointer != null)
                ? null
                : (v) => setState(() => _confirmed = v == true),
            title: const Text('対象書類と入力内容を確認し、自分の意思で署名しました。'),
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: (_busy || _pointer != null) ? null : _save,
            child: Text(widget.penOnly ? '本サインの保存内容を確認' : '仮サインを保存内容に使う'),
          ),
        ],
      ),
    ),
  );
  Widget _signatureCanvas() => AspectRatio(
    aspectRatio: 3,
    child: LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        _observeCanvasSize(size);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: Theme.of(context).colorScheme.primary,
              width: 2,
            ),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            supportedDevices: widget.penOnly
                ? {PointerDeviceKind.stylus, PointerDeviceKind.invertedStylus}
                : null,
            onPanStart: (_) {},
            onPanUpdate: (_) {},
            child: Listener(
              onPointerDown: (e) {
                if (_busy ||
                    _pointer != null ||
                    (widget.penOnly &&
                        e.kind != PointerDeviceKind.stylus &&
                        e.kind != PointerDeviceKind.invertedStylus)) {
                  return;
                }
                setState(() {
                  _pointer = e.pointer;
                  _active = [_point(e.localPosition, size)];
                  _confirmed = false;
                  _error = null;
                });
              },
              onPointerMove: (e) {
                if (e.pointer != _pointer || _active == null) return;
                setState(() => _active!.add(_point(e.localPosition, size)));
              },
              onPointerUp: (e) {
                if (e.pointer != _pointer) return;
                setState(() {
                  if (_active != null && _active!.length > 1) {
                    _strokes.add(_active!);
                  }
                  _active = null;
                  _pointer = null;
                });
              },
              onPointerCancel: (e) {
                if (e.pointer == _pointer) {
                  setState(() {
                    _active = null;
                    _pointer = null;
                  });
                }
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    key: const ValueKey('form-signature-canvas105'),
                    painter: _InkPainter([
                      ..._strokes,
                      if (_active != null) _active!,
                    ]),
                    child: const SizedBox.expand(),
                  ),
                  if (widget.penOnly && _strokes.isEmpty && _active == null)
                    IgnorePointer(
                      child: Center(
                        child: Text(
                          '記入例：山田 太郎',
                          key: const ValueKey('signature-example115'),
                          style: TextStyle(
                            fontSize: (size.width * .055).clamp(20.0, 56.0),
                            fontWeight: FontWeight.w300,
                            color: const Color(0xffcbd5e1),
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
  );

  Widget _topControls(BuildContext context, bool portrait) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Tooltip(
        message: widget.name,
        child: Text(
          widget.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      Text(
        portrait
            ? '画面上半分の横長枠に、本人がPencilで氏名を鮮明に書いてください。'
            : 'iPadを縦向きにしてください。署名済みの線は保持されます。',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      CheckboxListTile(
        key: const ValueKey('signature-intent105'),
        contentPadding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        value: _confirmed,
        onChanged: (_busy || _pointer != null)
            ? null
            : (value) => setState(() => _confirmed = value == true),
        title: const Text('対象書類と入力内容を確認し、自分の意思で署名しました。', maxLines: 2),
      ),
      Row(
        children: [
          TextButton(
            onPressed: (_busy || _pointer != null)
                ? null
                : () => setState(() {
                    if (_strokes.isNotEmpty) _strokes.removeLast();
                    _confirmed = false;
                  }),
            child: const Text('一つ戻す'),
          ),
          TextButton(
            onPressed: (_busy || _pointer != null)
                ? null
                : () => setState(() {
                    _strokes.clear();
                    _confirmed = false;
                  }),
            child: const Text('書き直す'),
          ),
        ],
      ),
      SizedBox(
        height: 36,
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            _error ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ),
    ],
  );

  Widget _buildPortraitTablet(BuildContext context) {
    final media = MediaQuery.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('本サイン'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              key: const ValueKey('signature-register-top115'),
              onPressed: (_busy || _pointer != null) ? null : _save,
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: const Text('登録'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) {
            // The palm rest starts at the physical screen midpoint, below all
            // controls and the 3:1 ink box. It contains no actions or scrolling.
            final upperHeight =
                (media.size.height / 2 - media.padding.top - kToolbarHeight)
                    .clamp(0.0, box.maxHeight);
            final portrait = media.size.height >= media.size.width;
            return Column(
              children: [
                SizedBox(
                  height: upperHeight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: upperHeight * .48,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topLeft,
                            child: SizedBox(
                              width: (box.maxWidth - 32).clamp(
                                0.0,
                                box.maxWidth,
                              ),
                              child: _topControls(context, portrait),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 3,
                              child: _signatureCanvas(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Expanded(
                  child: AbsorbPointer(
                    key: ValueKey('signature-palm-rest115'),
                    child: ColoredBox(
                      color: Color(0xfff8fafc),
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      widget.penOnly ? _buildPortraitTablet(context) : _buildStandard(context);
}

class _InkPainter extends CustomPainter {
  _InkPainter(this.strokes);
  final List<List<Offset>> strokes;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = const Color(0xff102b42)
      ..strokeWidth = size.width * .0022
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.length < 2) continue;
      final path = Path()
        ..moveTo(s.first.dx * size.width, s.first.dy * size.height);
      for (final p in s.skip(1)) {
        path.lineTo(p.dx * size.width, p.dy * size.height);
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(covariant _InkPainter oldDelegate) => true;
}

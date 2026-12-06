import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import 'profile_photo_crop_image141.dart';

/// A fixed crop frame: drag the photo or pinch / use the zoom slider.
class ProfilePhotoCropPage141 extends StatefulWidget {
  const ProfilePhotoCropPage141({
    super.key,
    required this.image,
    required this.aspectRatio,
    required this.avatar,
  });
  final ProfileCropImage141 image;
  final double aspectRatio;
  final bool avatar;
  @override
  State<ProfilePhotoCropPage141> createState() =>
      _ProfilePhotoCropPage141State();
}

class _ProfilePhotoCropPage141State extends State<ProfilePhotoCropPage141> {
  double _zoom = 1, _gestureZoom = 1;
  Offset _center = const Offset(.5, .5);
  Size _frame = Size.zero;
  bool _saving = false;
  String? _error;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  double get _base => math.max(
    _frame.width / widget.image.width,
    _frame.height / widget.image.height,
  );
  Size get _shown => Size(
    widget.image.width * _base * _zoom,
    widget.image.height * _base * _zoom,
  );
  Offset clampCenter(Offset value) {
    final shown = _shown;
    final x = math.min(.5, _frame.width / shown.width / 2),
        y = math.min(.5, _frame.height / shown.height / 2);
    return Offset(value.dx.clamp(x, 1 - x), value.dy.clamp(y, 1 - y));
  }

  void zoom(double value) {
    setState(() {
      _zoom = value.clamp(1, 4);
      _center = clampCenter(_center);
    });
  }

  Future<void> save() async {
    if (_saving || _frame.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final shown = _shown;
      final w = _frame.width / shown.width, h = _frame.height / shown.height;
      final bytes = await compute(
        encodeProfileCrop141,
        ProfileCropSelection141(
          image: widget.image,
          left: (_center.dx - w / 2).clamp(0, 1),
          top: (_center.dy - h / 2).clamp(0, 1),
          width: w,
          height: h,
          avatar: widget.avatar,
        ),
      );
      if (mounted) Navigator.pop<Uint8List>(context, bytes);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = tr(
            '写真を切り取れませんでした。選び直してください。',
            'Could not crop this photo. Choose another image.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('切り取り', 'Crop photo'))),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr(
                    '写真を動かす・拡大して、枠の中に合わせます。',
                    'Drag or zoom the photo to fit the frame.',
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, b) {
                    final ratio = widget.aspectRatio;
                    final width = math.min(
                      b.maxWidth,
                      math.max(100, box.maxHeight * .55) * ratio,
                    );
                    _frame = Size(width, width / ratio);
                    final shown = _shown;
                    return Center(
                      child: SizedBox(
                        width: _frame.width,
                        height: _frame.height,
                        child: GestureDetector(
                          key: const ValueKey('profile-crop-frame141'),
                          onScaleStart: _saving
                              ? null
                              : (_) {
                                  _gestureZoom = _zoom;
                                },
                          onScaleUpdate: _saving
                              ? null
                              : (d) {
                                  setState(() {
                                    _zoom = (_gestureZoom * d.scale).clamp(
                                      1,
                                      4,
                                    );
                                    final size = _shown;
                                    _center = clampCenter(
                                      _center -
                                          Offset(
                                            d.focalPointDelta.dx / size.width,
                                            d.focalPointDelta.dy / size.height,
                                          ),
                                    );
                                  });
                                },
                          child: ClipRect(
                            child: Stack(
                              children: [
                                Positioned(
                                  left:
                                      _frame.width / 2 -
                                      _center.dx * shown.width,
                                  top:
                                      _frame.height / 2 -
                                      _center.dy * shown.height,
                                  width: shown.width,
                                  height: shown.height,
                                  child: Image.memory(
                                    widget.image.bytes,
                                    fit: BoxFit.fill,
                                    gaplessPlayback: true,
                                    filterQuality: FilterQuality.low,
                                  ),
                                ),
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 3,
                                        ),
                                        shape: widget.avatar
                                            ? BoxShape.circle
                                            : BoxShape.rectangle,
                                      ),
                                    ),
                                  ),
                                ),
                                if (widget.avatar)
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: CustomPaint(
                                        painter: _CircleMask141(),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.zoom_out),
                    Expanded(
                      child: Slider(
                        key: const ValueKey('profile-crop-zoom141'),
                        value: _zoom,
                        min: 1,
                        max: 4,
                        label: '${_zoom.toStringAsFixed(1)}x',
                        onChanged: _saving ? null : zoom,
                      ),
                    ),
                    const Icon(Icons.zoom_in),
                  ],
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      key: const ValueKey('profile-crop-cancel141'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: Text(tr('キャンセル', 'Cancel')),
                    ),
                    FilledButton(
                      key: const ValueKey('profile-crop-save141'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _saving ? null : save,
                      child: Text(
                        _saving
                            ? tr('処理中…', 'Processing…')
                            : tr('この範囲を使う', 'Use this area'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _CircleMask141 extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..addRect(Offset.zero & size)
      ..addOval(Offset.zero & size);
    p.fillType = PathFillType.evenOdd;
    canvas.drawPath(p, Paint()..color = const Color(0x77000000));
  }

  @override
  bool shouldRepaint(_CircleMask141 oldDelegate) => false;
}

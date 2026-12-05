import '../../international/language_controller.dart';
import 'signature_ink_optimizer139.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import '../../widgets/sko_orientation_policy.dart';

class SignatureResult {
  const SignatureResult({
    required this.signerName,
    required this.strokes,
    this.canvasSize,
    this.rememberOwnSignature = false,
  });

  final bool rememberOwnSignature;
  final String signerName;
  final List<List<Offset>> strokes;
  final Size? canvasSize;

  bool get hasDrawableInk =>
      signatureHasDrawableInk(strokes, canvasSize: canvasSize);

  Object toJson() => [
    for (final stroke in strokes)
      [
        for (final point in stroke)
          {
            'x': point.dx,
            'y': point.dy,
            if (canvasSize != null) 'canvas_width': canvasSize!.width,
            if (canvasSize != null) 'canvas_height': canvasSize!.height,
          },
      ],
  ];

  static List<List<Offset>> fromJson(Object? value) {
    final rawValue = value is Map ? value['strokes'] : value;
    if (rawValue is! List) {
      return const [];
    }
    final strokes = <List<Offset>>[];
    for (final rawStroke in rawValue) {
      if (rawStroke is! List) {
        continue;
      }
      final points = <Offset>[];
      for (final rawPoint in rawStroke) {
        if (rawPoint is! Map) {
          continue;
        }
        final x = (rawPoint['x'] as num?)?.toDouble();
        final y = (rawPoint['y'] as num?)?.toDouble();
        if (x == null || y == null) {
          continue;
        }
        points.add(Offset(x, y));
      }
      if (points.isNotEmpty) {
        strokes.add(points);
      }
    }
    return strokes;
  }

  // Point metadata survives existing RPCs which wrap the stroke list unchanged.
  // Legacy normalized strokes have no recoverable capture dimensions.
  static Size? sizeFromJson(Object? value) {
    final strokes = value is Map ? value['strokes'] : value;
    if (strokes is! List) {
      return null;
    }
    for (final stroke in strokes) {
      if (stroke is! List) {
        continue;
      }
      for (final point in stroke) {
        if (point is! Map) {
          continue;
        }
        final width = point['canvas_width'];
        final height = point['canvas_height'];
        if (width is num &&
            height is num &&
            width.isFinite &&
            height.isFinite &&
            width > 0 &&
            height > 0) {
          return Size(width.toDouble(), height.toDouble());
        }
      }
    }
    return null;
  }
}

/// A visible signature requires a finite, in-frame segment within one stroke.
/// Two isolated pen-down points must not be joined into a synthetic signature.
bool signatureHasDrawableInk(List<List<Offset>> strokes, {Size? canvasSize}) {
  final source = canvasSize ?? const Size(400, 120);
  if (!source.width.isFinite ||
      !source.height.isFinite ||
      source.width <= 0 ||
      source.height <= 0)
    return false;
  var hasSegment = false;
  for (final stroke in strokes) {
    Offset? previous;
    var length = 0.0;
    for (final point in stroke) {
      if (!point.dx.isFinite ||
          !point.dy.isFinite ||
          point.dx < 0 ||
          point.dx > 1 ||
          point.dy < 0 ||
          point.dy > 1) {
        return false;
      }
      if (previous != null) {
        final delta = Offset(
          (point.dx - previous.dx) * source.width,
          (point.dy - previous.dy) * source.height,
        );
        length += delta.distance;
        if (length >= 1) hasSegment = true;
      }
      previous = point;
    }
  }
  return hasSegment;
}

class SignatureCapturePage extends StatefulWidget {
  const SignatureCapturePage({
    super.key,
    this.title = '責任者サイン',
    this.signerLabel = '現場責任者名',
    this.submitLabel = 'サインを確定',
    this.initialSignerName = '',
    this.signerNameOptions = const [],
    this.reviewText,
    this.exampleSignerName,
    this.allowRememberOwnSignature = false,
    this.fullscreenOwnSignature140 = false,
  });

  /// Profile registration keeps the verified name fixed and maximizes ink area.
  final bool fullscreenOwnSignature140;
  final bool allowRememberOwnSignature;
  final String title;
  final String signerLabel;
  final String submitLabel;
  final String initialSignerName;
  final List<String> signerNameOptions;
  final String? reviewText;

  /// Visual guide only. Never added to captured strokes or SignatureResult.
  final String? exampleSignerName;

  @override
  State<SignatureCapturePage> createState() => _SignatureCapturePageState();
}

class _SignatureCapturePageState extends State<SignatureCapturePage> {
  final _signer = TextEditingController();
  final _nameFocus = FocusNode();
  final _strokes = <List<Offset>>[];
  final _inkRevision = ValueNotifier<int>(0);
  Size _canvasSize = Size.zero;
  Size? _captureSize;
  bool _landscape = false;
  bool _strokeActive = false;
  bool _rememberOwnSignature = true;
  bool _profileInkReady140 = false;
  DialogRoute<void>? _reviewRoute135;

  Future<void> _showReview135() async {
    if (_reviewRoute135?.isActive == true || widget.reviewText == null) return;
    final route = DialogRoute<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(SkoLanguageController.tr('サインする日報')),
        content: SingleChildScrollView(child: Text(widget.reviewText!)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(SkoLanguageController.tr('閉じる')),
          ),
        ],
      ),
    );
    _reviewRoute135 = route;
    await Navigator.of(context, rootNavigator: true).push<void>(route);
    if (identical(_reviewRoute135, route)) _reviewRoute135 = null;
  }

  @override
  void initState() {
    super.initState();
    _signer.text = widget.initialSignerName;
    _nameFocus.addListener(_nameFocusChanged);
    SkoOrientationPolicy.enterSignature();
  }

  @override
  void dispose() {
    final review = _reviewRoute135;
    if (review != null) {
      // The signing page owns only this review. Removing its parent (for
      // example on logout) must not leave private report details on screen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navigator = review.navigator;
        if (navigator != null && navigator.mounted && review.isActive) {
          navigator.removeRoute(review);
        }
      });
    }
    _nameFocus.removeListener(_nameFocusChanged);
    _nameFocus.dispose();
    _signer.dispose();
    _inkRevision.dispose();
    SkoOrientationPolicy.leaveSignature();
    super.dispose();
  }

  bool get _editingName =>
      _nameFocus.hasFocus || MediaQuery.viewInsetsOf(context).bottom > 0;

  void _nameFocusChanged() {
    if (!mounted) return;
    setState(() {
      if (_nameFocus.hasFocus) _strokeActive = false;
    });
  }

  void _finishNameInput() {
    _strokeActive = false;
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _startStroke(DragStartDetails details) {
    if (_editingName) {
      _finishNameInput();
      return;
    }
    if (!_landscape || _canvasSize.width <= 0 || _canvasSize.height <= 0) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    _strokeActive = true;
    setState(() {
      _captureSize ??= _canvasSize;
      _strokes.add([
        Offset(
          (details.localPosition.dx / _canvasSize.width).clamp(0, 1),
          (details.localPosition.dy / _canvasSize.height).clamp(0, 1),
        ),
      ]);
    });
  }

  void _addPoint(DragUpdateDetails details) {
    if (_editingName ||
        !_landscape ||
        !_strokeActive ||
        _strokes.isEmpty ||
        _canvasSize.width <= 0 ||
        _canvasSize.height <= 0) {
      return;
    }
    final point = Offset(
      (details.localPosition.dx / _canvasSize.width).clamp(0, 1),
      (details.localPosition.dy / _canvasSize.height).clamp(0, 1),
    );
    final previous = _strokes.last.last;
    final distance = Offset(
      (point.dx - previous.dx) * _canvasSize.width,
      (point.dy - previous.dy) * _canvasSize.height,
    ).distanceSquared;
    if (distance < .75 * .75) return;
    _strokes.last.add(point);
    // Drawing repaints the ink only, rather than rebuilding the whole form.
    _inkRevision.value++;
  }

  void _submit() {
    if (!_landscape) {
      return;
    }
    // A tap used to dismiss the name keyboard is never a signature approval.
    if (_editingName) {
      _finishNameInput();
      return;
    }
    if (_signer.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("{value0}を入力してください", {
              "value0": widget.signerLabel,
            }),
          ),
        ),
      );
      return;
    }
    if (!signatureHasDrawableInk(_strokes, canvasSize: _captureSize)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("サインを入力してください"))),
      );
      return;
    }

    final compact = compactNewSignatureInk139(
      _strokes,
      _captureSize ?? const Size(400, 120),
    );
    final savedInk = signatureHasDrawableInk(compact, canvasSize: _captureSize)
        ? compact
        : [for (final stroke in _strokes) List<Offset>.of(stroke)];
    Navigator.of(context).pop(
      SignatureResult(
        signerName: _signer.text.trim(),
        canvasSize: _captureSize,
        rememberOwnSignature:
            widget.allowRememberOwnSignature && _rememberOwnSignature,
        strokes: savedInk,
      ),
    );
  }

  void _endStroke139() {
    if (!_strokeActive) return;
    _strokeActive = false;
    final size = _captureSize;
    if (_strokes.isEmpty || size == null) return;
    final compact = compactNewSignatureInk139([_strokes.last], size).single;
    if (compact.length < _strokes.last.length &&
        signatureHasDrawableInk([compact], canvasSize: size)) {
      _strokes[_strokes.length - 1] = compact;
      _inkRevision.value++;
    }
  }

  Widget _canvas140(BoxConstraints constraints, {required bool editingName}) {
    final available = Size(constraints.maxWidth, constraints.maxHeight);
    final fitted = _captureSize == null
        ? available
        : applyBoxFit(BoxFit.contain, _captureSize!, available).destination;
    _canvasSize = fitted;
    return Center(
      child: SizedBox(
        width: fitted.width,
        height: fitted.height,
        child: GestureDetector(
          key: const ValueKey('signature-drawing-surface'),
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTap: editingName ? _finishNameInput : null,
          onPanStart: _landscape ? _startStroke : null,
          onPanUpdate: _landscape ? _addPoint : null,
          onPanEnd: _landscape ? (_) => _endStroke139() : null,
          onPanCancel: _landscape
              ? () {
                  _strokeActive = false;
                }
              : null,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            foregroundDecoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: SignaturePainter(
                      strokes: _strokes,
                      canvasSize: _captureSize ?? _canvasSize,
                      repaint: _inkRevision,
                    ),
                  ),
                ),
                if (_strokes.isEmpty && widget.exampleSignerName != null)
                  IgnorePointer(
                    child: Center(
                      child: Text(
                        '記入例：${widget.exampleSignerName}',
                        key: const ValueKey('signature-example-guide'),
                        style: const TextStyle(
                          color: Color(0x44777777),
                          fontSize: 30,
                          fontWeight: FontWeight.w300,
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
  }

  // Captured points only append until clear; validate once for button readiness.
  // The final submit still runs the full original signature validation.
  bool _profileHasInk140() {
    if (_strokes.isEmpty) return _profileInkReady140 = false;
    if (!_profileInkReady140) {
      _profileInkReady140 = signatureHasDrawableInk(
        _strokes,
        canvasSize: _captureSize,
      );
    }
    return _profileInkReady140;
  }

  Widget _fullscreenOwn140() => Scaffold(
    resizeToAvoidBottomInset: false,
    body: SafeArea(
      maintainBottomViewPadding: true,
      child: Semantics(
        namesRoute: true,
        label: SkoLanguageController.tr(widget.title),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) =>
                    _canvas140(constraints, editingName: false),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 112,
              child: SingleChildScrollView(
                key: const ValueKey('signature-profile-actions140'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: CloseButton(
                        key: const ValueKey('signature-back140'),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () {
                          Navigator.of(context).maybePop();
                        },
                      ),
                    ),
                    Align(
                      key: const ValueKey('signature-name-slot140'),
                      alignment: Alignment.centerRight,
                      child: Tooltip(
                        message: _signer.text,
                        child: Text(
                          _signer.text,
                          key: const ValueKey('signature-fixed-name140'),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: const ValueKey('signature-clear140'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _strokes.isEmpty
                          ? null
                          : () => setState(() {
                              _strokes.clear();
                              _captureSize = null;
                              _strokeActive = false;
                              _profileInkReady140 = false;
                            }),
                      child: Text(SkoLanguageController.tr('消去')),
                    ),
                    const SizedBox(height: 8),
                    ValueListenableBuilder<int>(
                      valueListenable: _inkRevision,
                      builder: (context, revision, _) => FilledButton(
                        key: const ValueKey('signature-confirm-corner'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _profileHasInk140() ? _submit : null,
                        child: Text(
                          SkoLanguageController.tr(widget.submitLabel),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    // Request landscape on entry. A platform that has not rotated must not
    // expose a portrait form; viewport orientation is not a physical sensor.
    _landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    if (!_landscape) {
      _strokeActive = false;
    }
    if (!_landscape) {
      return Scaffold(
        appBar: AppBar(title: Text(SkoLanguageController.tr(widget.title))),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SignatureOrientationGuide(
              submitLabel: widget.submitLabel,
              exampleSignerName: widget.exampleSignerName,
            ),
          ),
        ),
      );
    }
    if (widget.fullscreenOwnSignature140 && _signer.text.trim().isNotEmpty) {
      return _fullscreenOwn140();
    }
    final hasOptions = widget.signerNameOptions.any(
      (name) => name.trim().isNotEmpty,
    );
    final picker = DropdownButtonFormField<String>(
      key: const ValueKey('signature-member-picker'),
      decoration: InputDecoration(
        labelText: SkoLanguageController.tr("出勤メンバーから選択"),
        isDense: true,
      ),
      items: [
        for (final name
            in widget.signerNameOptions
                .map((name) => name.trim())
                .where((name) => name.isNotEmpty)
                .toSet())
          DropdownMenuItem(value: name, child: Text(name)),
      ],
      onChanged: (name) {
        if (name != null) {
          _signer.text = name;
        }
      },
    );
    final editingName = _editingName;
    final nameField = TextField(
      controller: _signer,
      focusNode: _nameFocus,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _finishNameInput(),
      decoration: InputDecoration(
        labelText: widget.signerLabel,
        prefixIcon: const Icon(Icons.person_outline),
        isDense: true,
      ),
    );
    return Scaffold(
      // Keep the writing surface fixed while the name keyboard opens.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          if (editingName)
            TextButton(
              key: const ValueKey('signature-name-done'),
              onPressed: _finishNameInput,
              child: Text(SkoLanguageController.tr("名前入力を完了")),
            ),
          if (widget.reviewText != null)
            IconButton(
              tooltip: SkoLanguageController.tr("サインする日報を確認"),
              icon: const Icon(Icons.description_outlined),
              onPressed: _showReview135,
            ),
          TextButton(
            onPressed: _strokes.isEmpty
                ? null
                : () => setState(() {
                    _strokes.clear();
                    _captureSize = null;
                    _strokeActive = false;
                  }),
            child: Text(SkoLanguageController.tr("消去")),
          ),
        ],
      ),
      body: SafeArea(
        maintainBottomViewPadding: true,
        child: LayoutBuilder(
          builder: (context, bodyConstraints) => Column(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: bodyConstraints.maxHeight * .35,
                ),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: _landscape && hasOptions
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: picker),
                              const SizedBox(width: 16),
                              Expanded(child: nameField),
                            ],
                          )
                        : Column(
                            children: [
                              if (hasOptions) ...[
                                picker,
                                const SizedBox(height: 12),
                              ],
                              nameField,
                            ],
                          ),
                  ),
                ),
              ),
              if (widget.allowRememberOwnSignature)
                CheckboxListTile(
                  key: const ValueKey('remember-own-report-signature'),
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: Text(
                    SkoLanguageController.tr('自分のサインをこの端末に登録し、次回から使う'),
                  ),
                  value: _rememberOwnSignature,
                  onChanged: (value) =>
                      setState(() => _rememberOwnSignature = value == true),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              _canvas140(constraints, editingName: editingName),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Reserve a visible action area beside the canvas. Fitting saved
                      // ink or showing the keyboard must never move it off the frame.
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.viewInsetsOf(
                            context,
                          ).bottom.clamp(0.0, bodyConstraints.maxHeight * .75),
                        ),
                        child: SizedBox(
                          width: 104,
                          key: const ValueKey('signature-confirm-rail'),
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: FilledButton(
                              key: const ValueKey('signature-confirm-corner'),
                              onPressed: _submit,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(104, 64),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                foregroundColor: Theme.of(
                                  context,
                                ).colorScheme.onPrimary,
                                elevation: 8,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SizedBox(
                                  width: 88,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.check_circle_outline,
                                        size: 24,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        editingName
                                            ? SkoLanguageController.tr(
                                                "名前入力を完了",
                                              )
                                            : widget.submitLabel,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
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
            ],
          ),
        ),
      ),
    );
  }
}

/// Holding screen while the platform has not supplied a landscape viewport.
class SignatureOrientationGuide extends StatelessWidget {
  const SignatureOrientationGuide({
    super.key,
    this.submitLabel = 'サインを確定',
    this.exampleSignerName,
  });
  final String submitLabel;
  final String? exampleSignerName;
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('signature-orientation-guide'),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .94),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: Theme.of(context).colorScheme.primary,
        width: 2,
      ),
    ),
    child: RotatedBox(
      key: const ValueKey('signature-orientation-turn-guide'),
      quarterTurns: 1,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                SkoLanguageController.tr("↑ 上"),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                SkoLanguageController.tr("下 ↓"),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                SkoLanguageController.tr("← 左"),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                SkoLanguageController.tr("右 →"),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 40),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 260,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          SkoLanguageController.tr("横向きにしてサインしてください"),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        if (exampleSignerName != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            '記入例：$exampleSignerName',
                            style: const TextStyle(
                              color: Color(0x66777777),
                              fontSize: 24,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'ご本人のフルネームで署名してください',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton.icon(
                key: const ValueKey('signature-orientation-register'),
                onPressed: null,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(SkoLanguageController.tr(submitLabel)),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class SignaturePreview extends StatelessWidget {
  const SignaturePreview({
    super.key,
    required this.strokes,
    this.height = 120,
    this.canvasSize,
    this.preserveCanvasAspect = false,
  });

  final List<List<Offset>> strokes;
  final double height;
  final Size? canvasSize;
  final bool preserveCanvasAspect;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    Widget preview(double fittedHeight) => Container(
      height: fittedHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: CustomPaint(
        painter: SignaturePainter(
          strokes: strokes,
          canvasSize: canvasSize,
          fitInk: !preserveCanvasAspect,
        ),
        size: Size.infinite,
      ),
    );
    if (!preserveCanvasAspect) return preview(height);
    final source = canvasSize ?? const Size(400, 120);
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final fittedHeight =
            availableWidth.isFinite &&
                source.width.isFinite &&
                source.width > 0 &&
                source.height.isFinite &&
                source.height > 0
            ? (availableWidth * source.height / source.width).clamp(0.0, height)
            : height;
        return preview(fittedHeight);
      },
    );
  }
}

class SignaturePainter extends CustomPainter {
  const SignaturePainter({
    required this.strokes,
    this.canvasSize,
    this.fitInk = false,
    Listenable? repaint,
  }) : super(repaint: repaint);

  final List<List<Offset>> strokes;
  final Size? canvasSize;
  final bool fitInk;

  @override
  void paint(Canvas canvas, Size size) {
    final source = canvasSize ?? const Size(400, 120);
    final bounds = fitInk
        ? signatureInkBounds(strokes, source)
        : Offset.zero & source;
    final fitted = applyBoxFit(BoxFit.contain, bounds.size, size).destination;
    final scale = fitted.width / bounds.width;
    final origin =
        Offset(
          (size.width - fitted.width) / 2,
          (size.height - fitted.height) / 2,
        ) -
        bounds.topLeft * scale;
    Offset project(Offset point) =>
        origin +
        Offset(point.dx * source.width, point.dy * source.height) * scale;
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) {
        continue;
      }
      final path = Path();
      final first = project(stroke.first);
      if (stroke.length == 1) {
        // Retain visibility of legacy point-only evidence without accepting it
        // as a new signature. The PDF renderer already displays these dots.
        canvas.drawCircle(
          first,
          paint.strokeWidth / 2,
          Paint()
            ..color = Colors.black
            ..style = PaintingStyle.fill,
        );
        continue;
      }
      path.moveTo(first.dx, first.dy);
      for (final point in stroke.skip(1)) {
        final projected = project(point);
        path.lineTo(projected.dx, projected.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant SignaturePainter oldDelegate) => true; // Capture appends points to the same stroke list while drawing.
}

/// Trim blank canvas space, retaining original pixel geometry and stroke edges.
Rect signatureInkBounds(List<List<Offset>> strokes, Size source) {
  final points = strokes
      .expand((stroke) => stroke)
      .where((point) => point.dx.isFinite && point.dy.isFinite)
      .toList();
  if (points.isEmpty) {
    return Offset.zero & source;
  }
  var left = points.first.dx.clamp(0.0, 1.0) * source.width;
  var right = left;
  var top = points.first.dy.clamp(0.0, 1.0) * source.height;
  var bottom = top;
  for (final point in points.skip(1)) {
    final x = point.dx.clamp(0.0, 1.0) * source.width;
    final y = point.dy.clamp(0.0, 1.0) * source.height;
    if (x < left) {
      left = x;
    }
    if (x > right) {
      right = x;
    }
    if (y < top) {
      top = y;
    }
    if (y > bottom) {
      bottom = y;
    }
  }
  return Rect.fromLTRB(left - 2.4, top - 2.4, right + 2.4, bottom + 2.4);
}

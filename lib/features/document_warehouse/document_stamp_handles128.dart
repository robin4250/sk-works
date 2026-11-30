import 'package:flutter/material.dart';

/// Finger-sized drag targets inside the selected stamp's four corners.
class DocumentStampHandles128 extends StatelessWidget {
  const DocumentStampHandles128({
    super.key,
    required this.child,
    required this.onResize,
    required this.label,
  });

  final Widget child;
  final String label;
  final void Function(Offset delta, bool left, bool top) onResize;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Keep the center available for moving even when a small stamp is selected.
      final target = (box.maxWidth / 3)
          .clamp(0.0, 40.0)
          .clamp(0.0, box.maxHeight / 3);
      final dot = (target * .75).clamp(0.0, 16.0);
      return Stack(
        fit: StackFit.expand,
        children: [
          child,
          for (final left in [true, false])
            for (final top in [true, false])
              Align(
                alignment: Alignment(left ? -1 : 1, top ? -1 : 1),
                child: Semantics(
                  label: label,
                  child: GestureDetector(
                    key: ValueKey('stamp-resize-$left-$top'),
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (details) =>
                        onResize(details.delta, left, top),
                    child: SizedBox(
                      width: target,
                      height: target,
                      child: Center(
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.fromBorderSide(
                              BorderSide(color: Colors.blue, width: 2),
                            ),
                          ),
                          child: SizedBox(width: dot, height: dot),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
        ],
      );
    },
  );
}

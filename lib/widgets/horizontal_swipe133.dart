import 'package:flutter/material.dart';

/// Adjacent-page navigation; vertical scrolling and child gestures keep priority.
class HorizontalSwipe133 extends StatefulWidget {
  const HorizontalSwipe133({super.key, required this.child, this.onPrevious, this.onNext});
  final Widget child;
  final VoidCallback? onPrevious, onNext;
  @override
  State<HorizontalSwipe133> createState() => _HorizontalSwipe133State();
}
class _HorizontalSwipe133State extends State<HorizontalSwipe133> {
  double _distance = 0;
  @override
  Widget build(BuildContext context) {
    if (widget.onPrevious == null && widget.onNext == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _distance = 0,
      onHorizontalDragUpdate: (event) => _distance += event.delta.dx,
      onHorizontalDragCancel: () => _distance = 0,
      onHorizontalDragEnd: (_) {
        final distance = _distance;
        _distance = 0;
        if (distance <= -48) widget.onNext?.call();
        if (distance >= 48) widget.onPrevious?.call();
      },
      child: widget.child,
    );
  }
}

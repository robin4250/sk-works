import 'package:flutter/material.dart';

/// Mount only visited tabs. Keep their state for normal navigation, but dispose
/// every retained page when the signed-in company/permission scope changes.
class LazyHomeTabs108 extends StatefulWidget {
  const LazyHomeTabs108({
    super.key,
    required this.index,
    required this.scopeKey,
    required this.children,
  });
  final int index;
  final String scopeKey;
  final List<Widget> children;

  @override
  State<LazyHomeTabs108> createState() => _LazyHomeTabs108State();
}

class _LazyHomeTabs108State extends State<LazyHomeTabs108> {
  final _visited = <int>{};
  int _scopeGeneration = 0;

  @override
  void didUpdateWidget(covariant LazyHomeTabs108 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scopeKey != widget.scopeKey) {
      _visited.clear();
      _scopeGeneration++;
    }
  }

  @override
  Widget build(BuildContext context) {
    _visited.add(widget.index);
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          KeyedSubtree(
            key: ValueKey('$_scopeGeneration:$i'),
            child: _visited.contains(i)
                ? widget.children[i]
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../international/language_controller.dart';

/// Presentation only: keep existing controls mounted when the panel is closed.
class CollapsibleControls133 extends StatelessWidget {
  const CollapsibleControls133({
    super.key,
    required this.child,
    this.initiallyExpanded = true,
    this.explanation = false,
  });

  final Widget child;
  final bool initiallyExpanded;
  final bool explanation;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return ExpansionTile(
      initiallyExpanded: initiallyExpanded,
      maintainState: true,
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(
        SkoLanguageController.isEnglish
            ? (explanation ? 'Details' : 'Display and search')
            : (explanation ? '説明' : '表示・検索'),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      children: [child],
    );
  }
}

import 'package:flutter/material.dart';

/// Builds optional explanatory content only while expanded. Do not place
/// validation errors, required actions or unsaved form state inside this widget.
/// Network work belongs to a scoped repository, never directly in [builder].
class DeferredDetails extends StatefulWidget {
  const DeferredDetails({
    super.key,
    required this.title,
    required this.builder,
    this.subtitle,
    this.leading,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final WidgetBuilder builder;

  @override
  State<DeferredDetails> createState() => _DeferredDetailsState();
}

class _DeferredDetailsState extends State<DeferredDetails> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: widget.title,
    subtitle: widget.subtitle,
    leading: widget.leading,
    initiallyExpanded: false,
    // Transient explanations must not restore another account's expansion.
    maintainState: false,
    onExpansionChanged: (value) => setState(() => _expanded = value),
    children: [
      if (_expanded)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Builder(builder: widget.builder),
        ),
    ],
  );
}

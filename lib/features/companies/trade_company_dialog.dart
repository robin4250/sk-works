import 'package:flutter/material.dart';

/// Company details and every subsequent decision use the same action geometry.
/// Each action retains its existing button type, callback and enabled state.
class TradeCompanyDialog extends StatelessWidget {
  const TradeCompanyDialog({
    super.key,
    required this.title,
    this.content,
    required this.actions,
  });
  final Widget title;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: title,
    content: content,
    scrollable: true,
    actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
    actions: [
      SizedBox(
        width: 500,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .48,
          ),
          child: SingleChildScrollView(
            child: TradeCompanyActionButtons(actions: actions),
          ),
        ),
      ),
    ],
  );
}

class TradeCompanyActionButtons extends StatelessWidget {
  const TradeCompanyActionButtons({super.key, required this.actions});
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      alignment: Alignment.center,
    );
    return Theme(
      data: theme.copyWith(
        textButtonTheme: TextButtonThemeData(
          style: theme.textButtonTheme.style?.merge(style) ?? style,
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: theme.outlinedButtonTheme.style?.merge(style) ?? style,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: theme.filledButtonTheme.style?.merge(style) ?? style,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            actions[i],
          ],
        ],
      ),
    );
  }
}

/// Detailed forms occupy the screen; short confirmation dialogs keep using
/// TradeCompanyDialog above. The same buttons retain their write safeguards.
class TradeCompanyFormPage extends StatelessWidget {
  const TradeCompanyFormPage({
    super.key,
    required this.title,
    this.content,
    required this.actions,
  });
  final Widget title;
  final Widget? content;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: title),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: content,
              ),
            ),
            if (actions.isNotEmpty)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .35,
                    ),
                    child: SingleChildScrollView(
                      child: TradeCompanyActionButtons(actions: actions),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

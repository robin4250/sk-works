import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The same readable form width on phones, tablets and desktop browsers.
class ProfileContentLayout137 extends StatelessWidget {
  const ProfileContentLayout137({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        cardTheme: theme.cardTheme.copyWith(margin: EdgeInsets.zero),
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          helperMaxLines: 4,
          errorMaxLines: 4,
        ),
        listTileTheme: theme.listTileTheme.copyWith(
          minVerticalPadding: 10,
          subtitleTextStyle: theme.textTheme.bodyMedium?.copyWith(
            height: 1.5,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        textTheme: theme.textTheme.copyWith(
          bodyLarge: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          bodyMedium: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          bodySmall: theme.textTheme.bodySmall?.copyWith(height: 1.5),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => ListView(
          key: const ValueKey('profile-content137'),
          padding: EdgeInsets.symmetric(
            horizontal: math.max(16, (constraints.maxWidth - 720) / 2),
            vertical: 20,
          ),
          children: children,
        ),
      ),
    );
  }
}

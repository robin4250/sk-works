import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_installation_invitation.dart';

/// Displays an already issued invitation; copying never issues a new one.
class InvitationCode107 extends StatelessWidget {
  const InvitationCode107({
    super.key,
    required this.code,
    required this.isCurrent,
    this.english = false,
  });
  final String code;
  final bool Function() isCurrent;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final link = skoInvitationGuideLink(code);
    if (link == null) return const SizedBox.shrink();
    Future<void> copy(String text) async {
      if (!isCurrent()) return;
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted && isCurrent()) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(english ? 'Copied' : 'コピーしました')));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(english ? 'Issued invitation number' : '発行済みの招待番号'),
        SelectableText(code),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: () => copy(code),
              icon: const Icon(Icons.copy),
              label: Text(english ? 'Copy number' : '番号をコピー'),
            ),
            TextButton.icon(
              onPressed: () => copy(link.toString()),
              icon: const Icon(Icons.link),
              label: Text(english ? 'Copy invitation link' : '招待リンクをコピー'),
            ),
          ],
        ),
      ],
    );
  }
}

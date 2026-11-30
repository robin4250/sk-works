import 'package:flutter/material.dart';
import '../../international/language_controller.dart';

/// Only presents a code already issued by the protected registration review.
class RegistrationApprovalActions123 extends StatefulWidget {
  const RegistrationApprovalActions123({
    super.key,
    required this.code,
    required this.canUse,
    required this.copyCode,
    required this.composeSms,
    required this.shareMessage,
    this.initialAction = 'display',
  });
  final String code;
  final String initialAction;
  final bool Function() canUse;
  final Future<void> Function() copyCode, composeSms, shareMessage;
  @override
  State<RegistrationApprovalActions123> createState() => _ActionsState();
}

class _ActionsState extends State<RegistrationApprovalActions123> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !RegExp(r'^[a-f0-9]{48}$').hasMatch(widget.code) ||
          !widget.canUse()) {
        return;
      }
      final action = switch (widget.initialAction) {
        'copy' => widget.copyCode,
        'sms' => widget.composeSms,
        'share' => widget.shareMessage,
        _ => null,
      };
      if (action != null) run(action);
    });
  }

  bool busy = false;
  String? error;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  Future<void> run(Future<void> Function() action) async {
    if (busy || !widget.canUse()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted && widget.canUse()) {
        setState(
          () => error = tr(
            '作成・共有画面を開けませんでした。もう一度お試しください。',
            'Could not open the message or share screen. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!RegExp(r'^[a-f0-9]{48}$').hasMatch(widget.code) || !widget.canUse()) {
      return const SizedBox.shrink();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('承認コード表示', 'Approval code')),
        const SizedBox(height: 12),
        SelectableText(
          widget.code,
          key: const ValueKey('registration-approval-value123'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TextButton.icon(
              key: const ValueKey('registration-approval-copy123'),
              onPressed: busy ? null : () => run(widget.copyCode),
              icon: const Icon(Icons.copy),
              label: Text(tr('承認コードコピー', 'Copy approval code')),
            ),
            OutlinedButton.icon(
              key: const ValueKey('registration-approval-sms123'),
              onPressed: busy ? null : () => run(widget.composeSms),
              icon: const Icon(Icons.sms_outlined),
              label: Text(tr('招待SMS送信', 'Send invitation SMS')),
            ),
            OutlinedButton.icon(
              key: const ValueKey('registration-approval-share123'),
              onPressed: busy ? null : () => run(widget.shareMessage),
              icon: const Icon(Icons.share_outlined),
              label: Text(tr('SMS招待文を共有', 'Share SMS invitation')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'SMS作成画面を開きます。内容を確認して端末側で送信してください。',
            'Opens an SMS draft. Review and send it on your device.',
          ),
        ),
        if (error != null)
          Text(error!, style: const TextStyle(color: Colors.red)),
      ],
    );
  }
}

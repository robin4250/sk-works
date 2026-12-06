import 'dart:async';
import 'package:flutter/material.dart';
import '../international/language_controller.dart';

String invitationDeadlineText107(
  DateTime? expiresAt,
  DateTime now, {
  bool english = false,
  bool consumed = false,
  bool issued = true,
}) {
  if (consumed) return english ? 'Invitation already used' : '招待の利用は完了しています';
  if (!issued) return english ? 'Invitation not issued yet' : '招待はまだ発行されていません';
  if (expiresAt == null) {
    return english ? 'Invitation expiry not verified' : '招待の有効期限は未確認です';
  }
  final date = expiresAt.toUtc().add(const Duration(hours: 9));
  String two(int n) => n.toString().padLeft(2, '0');
  final stamp =
      '${date.year}/${two(date.month)}/${two(date.day)} ${two(date.hour)}:${two(date.minute)} JST';
  final difference = expiresAt.difference(now);
  if (difference <= Duration.zero) {
    return english
        ? 'Invitation expired: $stamp. Ask the inviter to reissue it.'
        : '招待の有効期限：$stamp\n期限切れです。招待元に再発行を依頼してください。';
  }
  final minutes = (difference.inMilliseconds / Duration.millisecondsPerMinute)
      .ceil();
  final days = minutes ~/ (24 * 60),
      hours = (minutes ~/ 60) % 24,
      mins = minutes % 60;
  final remaining = english
      ? '${days > 0 ? '$days days ' : ''}$hours hours $mins minutes remaining'
      : '残り${days > 0 ? '$days日 ' : ''}$hours時間$mins分';
  return english
      ? 'Invitation expires: $stamp\n$remaining'
      : '招待の有効期限：$stamp\n$remaining';
}

/// Display only. Server-side expiry and recipient checks remain authoritative.
class InvitationDeadline107 extends StatefulWidget {
  const InvitationDeadline107({
    super.key,
    this.expiresAt,
    this.consumed = false,
    this.issued = true,
  });
  final DateTime? expiresAt;
  final bool consumed, issued;
  @override
  State<InvitationDeadline107> createState() => _InvitationDeadline107State();
}

class _InvitationDeadline107State extends State<InvitationDeadline107> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        invitationDeadlineText107(
          widget.expiresAt,
          DateTime.now(),
          english: SkoLanguageController.isEnglish,
          consumed: widget.consumed,
          issued: widget.issued,
        ),
      ),
    );
  }
}

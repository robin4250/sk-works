import 'package:flutter/material.dart';
import '../../international/language_controller.dart';

/// Describes existing access only. Never grants membership or chat access.
class ChatAudienceNotice extends StatelessWidget {
  const ChatAudienceNotice({
    super.key,
    required this.group,
    this.onTap,
    this.members,
    this.currentUserId,
    this.lineLinked = false,
  });
  final Map<String, dynamic> group;
  final VoidCallback? onTap;

  /// Only pass a complete, authoritative participant roster (custom group RPC).
  final List<Map<String, dynamic>>? members;
  final String? currentUserId;
  final bool lineLinked;

  static bool participantOnly(Map<String, dynamic> group) =>
      group['group_type'] == 'direct' ||
      (group['group_type'] == 'company' && group['participants_only'] == true);

  @override
  Widget build(BuildContext context) {
    String tr(String value) => SkoLanguageController.tr(value);
    final restricted = participantOnly(group);
    final roster = members;
    final users = roster
        ?.map((m) => m['user_id']?.toString())
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
    final complete = roster != null && users?.length == roster.length;
    final meOnly =
        complete &&
        users!.length == 1 &&
        currentUserId != null &&
        users.single == currentUserId;
    final title = restricted
        ? (meOnly ? 'SKOの閲覧範囲：現在はあなたのみ' : 'SKOの閲覧範囲：参加者限定')
        : 'SKOの閲覧範囲：トークの権限に応じて公開';
    final details = <String>[
      if (restricted && complete)
        SkoLanguageController.trParams('参加者 {count}人', {
          'count': users!.length.toString(),
        }),
      if (onTap != null) tr('閲覧範囲・参加者を見る'),
      if (onTap == null && restricted) tr('管理者も、参加していなければ閲覧できません。'),
      if (onTap == null && !restricted)
        tr('参加者一覧に含まれない会社の管理者なども、権限に応じて閲覧できます。この一覧は閲覧できる全員の一覧ではありません。'),
      if (lineLinked) tr('元のLINEの参加者とは別です。元のLINEトークはLINE側の参加者が閲覧できます。'),
    ];
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                restricted ? Icons.lock_outline : Icons.visibility_outlined,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(title),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        details.join('\n'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              if (onTap != null) const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

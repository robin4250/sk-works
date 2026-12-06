import 'package:flutter/material.dart';
import '../../international/language_controller.dart';

class ChatGroupHeader extends StatefulWidget {
  const ChatGroupHeader({
    super.key,
    required this.name,
    required this.loadMembers,
    required this.currentActor,
    required this.onInvite,
    required this.onOpenMembers,
  });
  final String name;
  final Future<List<Map<String, dynamic>>> Function() loadMembers;
  final String? Function() currentActor;
  final Future<void> Function() onInvite, onOpenMembers;
  @override
  State<ChatGroupHeader> createState() => _ChatGroupHeaderState();
}

class _ChatGroupHeaderState extends State<ChatGroupHeader> {
  List<Map<String, dynamic>>? _members;
  bool _expanded = false, _loading = true, _failed = false, _inviting = false;
  int _generation = 0;
  String? _actor;
  String tr(String s) => SkoLanguageController.tr(s);
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final actor = widget.currentActor();
    setState(() {
      _loading = true;
      _failed = false;
      _members = null;
      _actor = actor;
    });
    try {
      if (actor == null) throw StateError('Login required');
      final members = await widget.loadMembers();
      final ids = members
          .map((m) => m['user_id'])
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .toSet();
      if (members.isEmpty || ids.length != members.length) {
        throw StateError('Incomplete roster');
      }
      if (!mounted ||
          generation != _generation ||
          widget.currentActor() != actor) {
        return;
      }
      setState(() {
        _members = members;
        _loading = false;
      });
    } catch (_) {
      if (!mounted ||
          generation != _generation ||
          widget.currentActor() != actor) {
        return;
      }
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _toggle() async {
    setState(() => _expanded = !_expanded);
    if (_expanded) await _load();
  }

  Future<void> _invite() async {
    setState(() => _inviting = true);
    try {
      await widget.onInvite();
    } finally {
      if (mounted) {
        setState(() => _inviting = false);
        await _load();
      }
    }
  }

  Future<void> _open() async {
    if (_actor == null || widget.currentActor() != _actor) {
      await _load();
      return;
    }
    await widget.onOpenMembers();
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final actorMatches = _actor != null && widget.currentActor() == _actor;
    final members = actorMatches ? _members : null;
    final count = members == null
        ? (_failed ? '?' : '…')
        : members.length.toString();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _toggle,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 4,
                    ),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '($count)',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Icon(
                          _expanded ? Icons.expand_less : Icons.expand_more,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: _inviting ? null : _invite,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(0, 44),
                ),
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: Text(tr('友達を招待')),
              ),
            ],
          ),
          if (_expanded) ...[
            const SizedBox(height: 6),
            if (_loading)
              const LinearProgressIndicator()
            else if (_failed || members == null)
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: Text(tr('参加者を取得できません。再読み込み')),
              )
            else ...[
              SizedBox(
                height: 72,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: members.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final member = members[index];
                    final name =
                        member['display_name']?.toString() ?? tr('メンバー');
                    final url = member['avatar_url']?.toString();
                    return Semantics(
                      button: true,
                      label: '$name ${tr('参加者一覧を開く')}',
                      child: InkWell(
                        onTap: _open,
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 62,
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                foregroundImage: url == null || url.isEmpty
                                    ? null
                                    : NetworkImage(url),
                                onForegroundImageError:
                                    url == null || url.isEmpty
                                    ? null
                                    : (_, __) {},
                                child: const Icon(Icons.person_outline),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              TextButton(onPressed: _open, child: Text(tr('参加者一覧を見る'))),
            ],
          ],
        ],
      ),
    );
  }
}

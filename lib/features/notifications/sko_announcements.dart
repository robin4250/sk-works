import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import '../home/session_card_cache108.dart';

const _operationsLabel = 'SKOJAPAN.com運営チーム';

enum SkoAnnouncementSlot {
  operations(_operationsLabel),
  custom('告知用枠');

  const SkoAnnouncementSlot(this._label);
  final String _label;
  String get label => SkoLanguageController.tr(_label);

  static SkoAnnouncementSlot? fromMetadata(Object? value) => switch (value) {
    'operations' => operations,
    'custom' => custom,
    _ => null,
  };
}

final _changes = ValueNotifier(0);

class _Announcement {
  _Announcement(Map<String, dynamic> row)
    : id = row['id'] as String,
      _label = row['kind'] == 'operations'
          ? _operationsLabel
          : row['custom_label'] as String,
      custom = row['kind'] == 'custom',
      body = row['body'] as String,
      published = DateTime.parse(row['published_at'] as String).toLocal(),
      confirmed = (row['sko_announcement_confirmations'] as List).isNotEmpty;

  final String id;
  final String _label;
  String get label => custom ? _label : SkoLanguageController.tr(_label);
  final String body;
  final bool custom;
  final DateTime published;
  final bool confirmed;
}

class SkoAnnouncementCards extends StatefulWidget {
  const SkoAnnouncementCards({
    super.key,
    this.pendingOnly = true,
    this.home = false,
    this.emptyState,
    this.companyId,
    this.refreshToken,
    @visibleForTesting this.client,
  });

  final String? companyId;
  final Object? refreshToken;
  final SupabaseClient? client;
  final bool pendingOnly;
  final bool home;
  final Widget? emptyState;

  @override
  State<SkoAnnouncementCards> createState() => _SkoAnnouncementCardsState();
}

class _SkoAnnouncementCardsState extends State<SkoAnnouncementCards>
    with WidgetsBindingObserver {
  // Retain source data, never translated labels/widgets: a locale switch must
  // redraw the same snapshot without fetching it again or altering custom text.
  static final _cache = SessionCardCache108<List<_Announcement>>();
  late final _client =
      widget.client ??
      (SupabaseBackend.isInitialized ? SupabaseBackend.client : null);
  StreamSubscription<AuthState>? _session;
  Timer? _timer;
  String? _actor;
  int _request = 0;
  List<_Announcement> _notices = const [];
  bool _error = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _changes.addListener(_forceLoad);
    _session = _client?.auth.onAuthStateChange.listen((_) {
      if (_actor != _client.auth.currentUser?.id) _load();
    });
    if (widget.home && _client != null) {
      _timer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          _load();
        }
      });
    }
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _session?.cancel();
    _changes.removeListener(_forceLoad);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _forceLoad() {
    final session = _client?.auth.currentSession;
    final company = widget.companyId;
    if (session != null && company != null) _cache.invalidate(session, company);
    _load(force: true);
  }

  @override
  void didUpdateWidget(covariant SkoAnnouncementCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId) {
      _notices = const [];
      _loaded = false;
      _load();
    } else if (oldWidget.refreshToken != widget.refreshToken) {
      _forceLoad();
    }
  }

  Future<void> _load({bool force = false}) async {
    final client = _client;
    final actor = client?.auth.currentUser?.id;
    final request = ++_request;
    final session = client?.auth.currentSession;
    final company = widget.companyId;
    if (_actor != actor) {
      setState(() {
        _actor = actor;
        _notices = const [];
        _error = false;
        _loaded = false;
      });
    }
    if (client == null || actor == null) return;
    if (widget.home && company == null) return;
    if (widget.home && session != null && company != null && !force) {
      final cached = _cache.peek(session, company);
      if (cached != null) {
        setState(() {
          _notices = cached.value;
          _loaded = true;
          _error = false;
        });
        if (_cache.fresh(session, company, DateTime.now())) return;
      }
    }
    try {
      final rows = await client
          .from('sko_announcements')
          .select(
            'id,kind,custom_label,body,published_at,sko_announcement_confirmations(announcement_id)',
          )
          .order('published_at', ascending: false);
      if (!mounted ||
          request != _request ||
          client.auth.currentUser?.id != actor ||
          !identical(client.auth.currentSession, session) ||
          widget.companyId != company) {
        return;
      }
      final notices = rows.map(_Announcement.new).toList();
      if (session != null && company != null) {
        _cache.save(session, company, notices, DateTime.now());
      }
      setState(() {
        _notices = notices;
        _loaded = true;
        _error = false;
      });
    } catch (_) {
      if (!mounted ||
          request != _request ||
          client.auth.currentUser?.id != actor ||
          !identical(client.auth.currentSession, session) ||
          widget.companyId != company) {
        return;
      }
      setState(() => _error = true);
    }
  }

  Future<void> _open(_Announcement notice) async {
    final client = _client;
    final actor = _actor;
    if (client == null ||
        actor == null ||
        client.auth.currentUser?.id != actor) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          notice.custom
              ? SkoLanguageController.trParams('{label}（告知用枠）', {
                  'label': notice.label,
                })
              : notice.label,
        ),
        content: SingleChildScrollView(child: SelectableText(notice.body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(SkoLanguageController.tr('閉じる')),
          ),
          if (!notice.confirmed)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(SkoLanguageController.tr('確認しました')),
            ),
        ],
      ),
    );
    if (!mounted || confirmed != true || client.auth.currentUser?.id != actor) {
      return;
    }
    try {
      await client.from('sko_announcement_confirmations').insert({
        'announcement_id': notice.id,
      });
    } on PostgrestException catch (error) {
      if (error.code != '23505') {
        _showSaveError(actor);
        return;
      }
    } catch (_) {
      _showSaveError(actor);
      return;
    }
    _changes.value++;
  }

  void _showSaveError(String actor) {
    if (mounted && _client?.auth.currentUser?.id == actor) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.tr('確認状態を保存できませんでした。もう一度お試しください。'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    if (_actor == null || _actor != _client?.auth.currentUser?.id) {
      return widget.emptyState ?? const SizedBox.shrink();
    }
    final visible = _notices.where(
      (notice) => !widget.pendingOnly || !notice.confirmed,
    );
    if (visible.isEmpty && (widget.home || !_error)) {
      return (_loaded ? widget.emptyState : null) ?? const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Text(
            SkoLanguageController.tr('SKO通知案内'),
            style: theme.textTheme.titleMedium,
          ),
        ),
        if (!widget.home && _error)
          TextButton(
            onPressed: _forceLoad,
            child: Text(SkoLanguageController.tr('SKO通知案内を再読み込み')),
          ),
        for (final notice in visible)
          _announcementTile(
            context,
            notice,
            home: widget.home,
            onTap: () => _open(notice),
          ),
      ],
    );
  }
}

Widget _announcementTile(
  BuildContext context,
  _Announcement notice, {
  required bool home,
  VoidCallback? onTap,
}) {
  final date = notice.published;
  final status = SkoLanguageController.tr(notice.confirmed ? '確認済み' : '要確認');
  return Card(
    color: notice.confirmed
        ? null
        : Theme.of(context).colorScheme.tertiaryContainer,
    child: ListTile(
      leading: Icon(
        notice.confirmed
            ? Icons.campaign_outlined
            : Icons.priority_high_rounded,
      ),
      title: Text(
        notice.custom
            ? SkoLanguageController.trParams('{label}（告知用枠）', {
                'label': notice.label,
              })
            : notice.label,
      ),
      subtitle: Text(
        home
            ? '$status\n${notice.body}'
            : '$status · ${date.year}/${date.month}/${date.day}\n${notice.body}',
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

class SkoAnnouncementPublishPage extends StatefulWidget {
  const SkoAnnouncementPublishPage({
    super.key,
    required this.client,
    this.dedicatedSlot,
    this.onSignOut,
  });

  final SupabaseClient client;
  final SkoAnnouncementSlot? dedicatedSlot;
  final VoidCallback? onSignOut;

  @override
  State<SkoAnnouncementPublishPage> createState() =>
      _SkoAnnouncementPublishPageState();
}

class _SkoAnnouncementPublishPageState
    extends State<SkoAnnouncementPublishPage> {
  final _form = GlobalKey<FormState>();
  final _label = TextEditingController();
  final _message = TextEditingController();
  bool _custom = false;
  bool _preview = false;
  bool _busy = false;
  Map<String, dynamic>? _draft;
  String? _error;
  late final _actor = widget.client.auth.currentUser?.id;

  bool get _sameActor =>
      _actor != null && _actor == widget.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    final slot = widget.dedicatedSlot;
    if (slot != null) {
      _custom = slot == SkoAnnouncementSlot.custom;
      _restoreDraft();
    }
  }

  Future<void> _restoreDraft() async {
    if (!_sameActor) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final draft = await widget.client
          .from('sko_announcement_drafts')
          .select('id,kind,custom_label,body')
          .eq('user_id', _actor!)
          .maybeSingle();
      if (!mounted || !_sameActor) return;
      if (draft != null) {
        _label.text = draft['custom_label'] as String? ?? '';
        _message.text = draft['body'] as String;
      }
      setState(() {
        _draft = draft;
        _busy = false;
      });
    } catch (_) {
      if (mounted && _sameActor) {
        setState(() {
          _busy = false;
          _error = '仮登録を読み込めませんでした。再読み込みしてください。';
        });
      }
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _message.dispose();
    super.dispose();
  }

  String _newId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _publish() async {
    if (_busy ||
        _actor == null ||
        _actor != widget.client.auth.currentUser?.id) {
      return;
    }
    final draft = _draft!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      try {
        await widget.client.from('sko_announcements').insert(draft);
      } on PostgrestException catch (error) {
        if (error.code != '23505') rethrow;
        final existing = await widget.client
            .from('sko_announcements')
            .select('id,kind,custom_label,body')
            .eq('id', draft['id'] as String)
            .maybeSingle();
        if (existing == null ||
            !draft.entries.every((item) => existing[item.key] == item.value)) {
          rethrow;
        }
      }
      _changes.value++;
      if (!mounted || widget.client.auth.currentUser?.id != _actor) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr('SKO通知案内を配信しました。'))),
      );
      if (widget.dedicatedSlot == null) {
        Navigator.of(context).pop();
        return;
      }
      try {
        await widget.client
            .from('sko_announcement_drafts')
            .delete()
            .eq('user_id', _actor!)
            .eq('id', draft['id'] as String);
      } catch (_) {
        // The notice is already published. Retrying this draft reuses its ID.
      }
      if (!mounted || !_sameActor) return;
      _label.clear();
      _message.clear();
      setState(() {
        _draft = null;
        _preview = false;
        _busy = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '配信結果を確認できませんでした。この画面から再試行できます。';
        });
      }
    }
  }

  Future<void> _showPreview() async {
    if (_busy || !_form.currentState!.validate()) return;
    final kind = _custom ? 'custom' : 'operations';
    final label = _custom ? _label.text.trim() : null;
    final body = _message.text.trim();
    final previous = _draft;
    final draft =
        previous != null &&
            previous['kind'] == kind &&
            previous['custom_label'] == label &&
            previous['body'] == body
        ? previous
        : {'id': _newId(), 'kind': kind, 'custom_label': label, 'body': body};
    if (widget.dedicatedSlot != null) {
      if (!_sameActor) return;
      setState(() {
        _busy = true;
        _error = null;
      });
      try {
        await widget.client.from('sko_announcement_drafts').upsert({
          ...draft,
          'user_id': _actor!,
        }, onConflict: 'user_id');
      } catch (_) {
        if (mounted && _sameActor) {
          setState(() {
            _busy = false;
            _error = '仮登録を保存できませんでした。もう一度お試しください。';
          });
        }
        return;
      }
      if (!mounted || !_sameActor) return;
    }
    setState(() {
      _draft = draft;
      _preview = true;
      _busy = false;
    });
  }

  List<Widget> _dedicatedPreview(BuildContext context) {
    final notice = _Announcement({
      ..._draft!,
      'published_at': DateTime.now().toUtc().toIso8601String(),
      'sko_announcement_confirmations': [],
    });
    return [
      Text(SkoLanguageController.tr('ホームでの表示（初期準備の上）')),
      _announcementTile(context, notice, home: true),
      const SizedBox(height: 12),
      Text(SkoLanguageController.tr('🔔 通知での表示')),
      _announcementTile(context, notice, home: false),
      const SizedBox(height: 12),
      Text(notice.label, style: Theme.of(context).textTheme.titleLarge),
      SelectableText(notice.body),
    ];
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.dedicatedSlot?.label ?? SkoLanguageController.tr('SKO通知案内の配信'),
        ),
        actions: [
          if (widget.onSignOut != null)
            TextButton(
              onPressed: _busy ? null : widget.onSignOut,
              child: Text(SkoLanguageController.tr('ログアウト')),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_preview) ...[
              if (widget.dedicatedSlot != null) ...[
                Text(SkoLanguageController.tr('仮登録済み・未配信')),
                ..._dedicatedPreview(context),
              ] else ...[
                Text(
                  _custom
                      ? _label.text.trim()
                      : SkoLanguageController.tr(_operationsLabel),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SelectableText(_message.text.trim()),
              ],
              const SizedBox(height: 16),
              Text(SkoLanguageController.tr('すべてのSKO利用者のホームと通知に表示されます。')),
              if (_error != null) Text(SkoLanguageController.tr(_error!)),
              FilledButton(
                onPressed: _busy ? null : _publish,
                child: Text(SkoLanguageController.tr('全利用者に配信')),
              ),
              TextButton(
                onPressed: _busy || _error != null
                    ? null
                    : () => setState(() => _preview = false),
                child: Text(SkoLanguageController.tr('内容を修正')),
              ),
            ] else
              Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.dedicatedSlot == null)
                      DropdownButtonFormField<bool>(
                        initialValue: _custom,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('配信枠'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: false,
                            child: Text(
                              SkoLanguageController.tr(_operationsLabel),
                            ),
                          ),
                          DropdownMenuItem(
                            value: true,
                            child: Text(SkoLanguageController.tr('告知用枠')),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => _custom = value ?? false),
                      ),
                    if (_custom)
                      TextFormField(
                        controller: _label,
                        enabled: !_busy,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('枠名'),
                        ),
                        maxLength: 100,
                        validator: (value) => value!.trim().isEmpty
                            ? SkoLanguageController.tr('枠名を入力してください。')
                            : null,
                      ),
                    TextFormField(
                      controller: _message,
                      enabled: !_busy,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr('メッセージ'),
                      ),
                      minLines: 4,
                      maxLines: 10,
                      maxLength: 4000,
                      validator: (value) => value!.trim().isEmpty
                          ? SkoLanguageController.tr('メッセージを入力してください。')
                          : null,
                    ),
                    if (_error != null) ...[
                      Text(SkoLanguageController.tr(_error!)),
                      if (_draft == null && _message.text.isEmpty)
                        TextButton(
                          onPressed: _busy ? null : _restoreDraft,
                          child: Text(SkoLanguageController.tr('再読み込み')),
                        ),
                    ],
                    FilledButton(
                      onPressed: _busy ? null : _showPreview,
                      child: Text(
                        SkoLanguageController.tr(
                          widget.dedicatedSlot == null
                              ? '配信内容を確認'
                              : '仮登録して表示を確認',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

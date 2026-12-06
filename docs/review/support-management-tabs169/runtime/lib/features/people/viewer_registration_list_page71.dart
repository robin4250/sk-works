import 'registration_progress_gauge.dart';
import 'viewer_registration_support77.dart';
import 'viewer_registration_support_card77.dart';
import 'dart:async';
import '../../data/supabase_backend.dart';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import 'employee_invite_page.dart';
import 'employee_invitation_resume_card.dart';
import 'employee_registration_progress.dart';
import 'member_permission_repository.dart';
import 'viewer_registration_repository71.dart';

class ViewerRegistrationListPage71 extends StatefulWidget {
  const ViewerRegistrationListPage71({
    super.key,
    this.companyId,
    this.showAppBar = true,
    this.onInvite,
    this.gateway,
    this.onEditRegistered,
    this.openAdviceSmsComposer,
  });
  final String? companyId;
  final bool showAppBar;
  final VoidCallback? onInvite;
  final Future<bool> Function(Uri)? openAdviceSmsComposer;
  final ViewerRegistrationGateway71? gateway;
  final Future<void> Function(String userId)? onEditRegistered;
  @override
  State<ViewerRegistrationListPage71> createState() =>
      _ViewerRegistrationListPage71State();
}

class _ViewerRegistrationListPage71State
    extends State<ViewerRegistrationListPage71>
    with WidgetsBindingObserver {
  late final gateway =
      widget.gateway ??
      ViewerRegistrationRepository71.maybeCreate(companyId: widget.companyId);
  List<ViewerRegistrationRow71> rows = const [];
  bool loading = true;
  String? error;
  int generation = 0;
  StreamSubscription? _auth;
  TabController? _tabs;
  int? _lastTab;
  String? _token;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (SupabaseBackend.isInitialized && widget.gateway == null) {
      _token = SupabaseBackend.client.auth.currentSession?.accessToken;
      _auth = SupabaseBackend.client.auth.onAuthStateChange.listen((event) {
        if (!mounted || event.session?.accessToken == _token) return;
        _token = event.session?.accessToken;
        generation++;
        setState(() {
          rows = const [];
          loading = false;
          error = 'ログイン情報が変わりました。画面を開き直してください。';
        });
      });
    }
    load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabs = widget.showAppBar
        ? null
        : DefaultTabController.maybeOf(context);
    if (tabs == _tabs) return;
    _tabs?.removeListener(_tabChanged);
    _tabs = tabs;
    _lastTab = tabs?.index;
    _tabs?.addListener(_tabChanged);
  }

  void _tabChanged() {
    final tabs = _tabs;
    if (tabs == null || tabs.indexIsChanging || tabs.index == _lastTab) return;
    _lastTab = tabs.index;
    if (tabs.index == 0 && mounted) unawaited(load());
  }

  @override
  void dispose() {
    generation++;
    _auth?.cancel();
    _tabs?.removeListener(_tabChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      load();
    }
  }

  Future<void> load() async {
    final epoch = ++generation;
    setState(() {
      loading = true;
      error = null;
      rows = const [];
    });
    try {
      if (gateway == null) throw StateError('クラウド接続を確認できません。');
      final value = await gateway!.load();
      if (!mounted || epoch != generation) return;
      setState(() {
        rows = value;
        loading = false;
      });
    } catch (e) {
      if (mounted && epoch == generation) {
        setState(() {
          error = '$e';
          loading = false;
        });
      }
    }
  }

  Future<void> open(ViewerRegistrationRow71 row) async {
    Map<String, MemberCardAccess>? cards = row.pendingCards;
    try {
      if (row.registered) {
        final repo = MemberPermissionRepository.maybeCreate();
        if (repo == null || row.userId == null) {
          throw StateError('管理者権限を確認してください。');
        }
        final snapshot = await repo.readCardGrants(row.userId!);
        if (snapshot.role != 'viewer' ||
            snapshot.companyId != gateway?.companyId) {
          throw StateError('閲覧者の登録状態が変わりました。');
        }
        cards = snapshot.cards;
      }
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _ViewerDetail71(
            row: row,
            cards: cards,
            gateway: gateway!,
            onEditRegistered: widget.onEditRegistered,
            openAdviceSmsComposer: widget.openAdviceSmsComposer,
          ),
        ),
      );
      if (mounted) await load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(title: Text(tr('閲覧者一覧', 'Viewers')), actions: _actions())
          : null,
      body: Column(
        children: [
          if (!widget.showAppBar)
            Row(mainAxisAlignment: MainAxisAlignment.end, children: _actions()),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr(
                              '閲覧者一覧を確認できません。招待を作り直さず、再読み込みしてください。',
                              'Could not verify viewers. Reload without creating another invitation.',
                            ),
                          ),
                          Text(SkoLanguageController.trError(error!)),
                          FilledButton(
                            onPressed: load,
                            child: Text(tr('再読み込み', 'Reload')),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        tr(
                          '招待中と登録済みの閲覧者を確認できます。カードの許可は登録関係の承認担当とは別です。',
                          'Review invited and registered viewers. Card access is separate from registration approval duties.',
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (rows.isEmpty)
                        Text(tr('閲覧者は登録されていません。', 'No viewers found.')),
                      RegistrationProgressGroups<ViewerRegistrationRow71>(
                        items: rows,
                        english: SkoLanguageController.isEnglish,
                        isComplete: (row) => ViewerRegistrationSupport77.from(
                          row,
                          english: SkoLanguageController.isEnglish,
                        ).isComplete,
                        itemBuilder: (row) => Card(
                          key: ValueKey('viewer-progress-${row.workerId}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ListTile(
                                leading: const Icon(Icons.visibility_outlined),
                                title: Text(row.name),
                                subtitle: Text(
                                  '${row.statusLabel(SkoLanguageController.isEnglish)}\n${row.phone}',
                                ),
                                isThreeLine: true,
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => open(row),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  12,
                                ),
                                child: ViewerRegistrationSupportCard77(
                                  row: row,
                                  english: SkoLanguageController.isEnglish,
                                  gateway: gateway!,
                                  openSmsComposer: widget.openAdviceSmsComposer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  List<Widget> _actions() => [
    IconButton(
      tooltip: tr('再読み込み', 'Reload'),
      onPressed: loading ? null : load,
      icon: const Icon(Icons.refresh),
    ),
    IconButton(
      tooltip: tr('閲覧者招待', 'Invite viewer'),
      onPressed: loading || error != null
          ? null
          : () async {
              if (widget.onInvite != null) {
                widget.onInvite!();
              } else {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const EmployeeInvitePage.viewer(),
                  ),
                );
                if (mounted) load();
              }
            },
      icon: const Icon(Icons.person_add_outlined),
    ),
  ];
}

class _ViewerDetail71 extends StatefulWidget {
  const _ViewerDetail71({
    required this.row,
    required this.cards,
    required this.gateway,
    this.onEditRegistered,
    this.openAdviceSmsComposer,
  });
  final Future<bool> Function(Uri)? openAdviceSmsComposer;
  final ViewerRegistrationRow71 row;
  final Map<String, MemberCardAccess>? cards;
  final ViewerRegistrationGateway71 gateway;
  final Future<void> Function(String userId)? onEditRegistered;
  @override
  State<_ViewerDetail71> createState() => _ViewerDetail71State();
}

class _ViewerDetail71State extends State<_ViewerDetail71> {
  late final cards = Map<String, MemberCardAccess>.from(
    widget.cards ?? const {},
  );
  bool busy = false;
  String? error;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  Future<void> save() async {
    if (busy) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('閲覧者の許可を変更', 'Change viewer access')),
        content: SingleChildScrollView(
          child: MemberCardChangeSummary(
            before: widget.cards!,
            after: memberCardGrantsForSave(cards),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(tr('戻る', 'Back')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(tr('確認して保存', 'Confirm and save')),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.gateway.savePending(widget.row, cards);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final editable =
        !row.registered &&
        row.pendingCards != null &&
        row.progress != EmployeeRegistrationProgress.needsReview;
    return Scaffold(
      appBar: AppBar(title: Text(row.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(row.statusLabel(SkoLanguageController.isEnglish)),
          Text(row.phone),
          if (row.expiresAt != null)
            Text(
              '${tr('招待期限', 'Invitation expires')}: ${row.expiresAt!.toLocal()}',
            ),
          const SizedBox(height: 12),
          Text(
            tr('許可したカード', 'Permitted cards'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (widget.cards == null)
            Text(
              tr(
                '保存済みの許可を確認できません。既存の招待を作り直さず、管理者に確認してください。',
                'Saved permissions are unavailable. Check with the administrator without recreating this invitation.',
              ),
            ),
          for (final card in memberPermissionCards)
            if (cards.containsKey(card.key))
              if (editable)
                MemberCardAccessSelector(
                  card: card,
                  available: card.supported,
                  access: cards[card.key]!,
                  onChanged: busy
                      ? null
                      : (v) => setState(() => cards[card.key] = v),
                )
              else
                ListTile(
                  title: Text(SkoLanguageController.tr(card.label)),
                  trailing: Text(cards[card.key]!.label),
                ),
          if (error != null) Text(SkoLanguageController.trError(error!)),
          if (editable)
            FilledButton(
              onPressed: busy ? null : save,
              child: Text(tr('許可を確認して保存', 'Review and save access')),
            ),
          if (row.registered &&
              widget.onEditRegistered != null &&
              row.userId != null)
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      await widget.onEditRegistered!(row.userId!);
                      if (context.mounted) Navigator.pop(context);
                    },
              child: Text(tr('登録済みの権限を変更', 'Change registered access')),
            ),
          const SizedBox(height: 12),
          ViewerRegistrationSupportCard77(
            row: row,
            english: SkoLanguageController.isEnglish,
            gateway: widget.gateway,
            openSmsComposer: widget.openAdviceSmsComposer,
          ),
          const SizedBox(height: 12),
          if (!row.registered && row.invitationId != null)
            EmployeeInvitationResumeCard(workerId: row.workerId),
        ],
      ),
    );
  }
}

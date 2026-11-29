import '../../branding/company_logo_text113.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import 'shared_company_repository75.dart';

String _tr75(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
String _error75(Object error) {
  if (error is StateError) {
    return SkoLanguageController.isEnglish
        ? 'Sharing could not be verified. Reload and review the sharing settings.'
        : error.message;
  }
  if (error is PostgrestException && {'PT409', '40001'}.contains(error.code)) {
    return _tr75(
      '共有設定が変わりました。再読み込みして確認してください。',
      'Sharing settings changed. Reload and review them.',
    );
  }
  if (error is PostgrestException && error.code == '42501') {
    return _tr75(
      '現在の権限または共有設定では利用できません。再読み込みしてください。',
      'Your current permission or sharing settings do not allow this. Reload.',
    );
  }
  return _tr75(
    '共有内容を確認できません。再読み込みしてください。',
    'Sharing could not be verified. Reload this page.',
  );
}

String sharedCompanyStatusLabel75(String s) => switch (s) {
  'pending' => _tr75('承認待ち', 'Pending'),
  'accepted' => _tr75('連携済み', 'Connected'),
  'rejected' => _tr75('却下', 'Rejected'),
  'cancelled' => _tr75('取消済み', 'Cancelled'),
  'disconnected' => _tr75('解除済み', 'Disconnected'),
  _ => s,
};

/// Lives inside the existing directory's third category, never in financial DTOs.
class SharedCompanyDirectory75 extends StatefulWidget {
  const SharedCompanyDirectory75({
    super.key,
    required this.repository,
    this.onChanged,
    this.initialTargetCompanyId,
    this.initialQuery,
    this.initialLocalTradeCompanyId,
  });
  final SharedCompanyRepository75 repository;
  final ValueChanged<SharedCompanyWorkspace75>? onChanged;
  final String? initialTargetCompanyId,
      initialQuery,
      initialLocalTradeCompanyId;
  @override
  State<SharedCompanyDirectory75> createState() => _SharedDirectoryState75();
}

class _SharedDirectoryState75 extends State<SharedCompanyDirectory75> {
  SharedCompanyWorkspace75? _value;
  String? _error;
  bool _busy = false;
  final _query = TextEditingController();
  List<SharedCompanyJson> _results = [];
  @override
  void initState() {
    super.initState();
    _query.text = widget.initialQuery ?? '';
    _run(() async {
      await _reload();
      final target = widget.initialTargetCompanyId;
      if (target != null && _value != null) {
        final existing = _value!.links
            .where(
              (x) =>
                  x.otherCompanyId == target &&
                  (x.status == 'accepted' || x.status == 'pending'),
            )
            .toList();
        if (existing.length == 1 && mounted) {
          await _openLink(existing.single);
        } else if (_value!.directoryEnabled && _query.text.trim().length >= 2) {
          final rows = await widget.repository.search(_query.text);
          if (mounted) {
            setState(
              () => _results = rows
                  .where((x) => x['company_id'] == target)
                  .toList(),
            );
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final v = await widget.repository.workspace();
    if (mounted) setState(() => _value = v);
    widget.onChanged?.call(v);
  }

  Future<void> _run(Future<void> Function() fn) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) {
        final message = _error75(e);
        setState(() => _error = message);
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: CompanyLogoText113(message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openLink(SharedCompanyLink75 link) async {
    if (mounted) setState(() => _busy = false);
    final contact = widget.initialLocalTradeCompanyId;
    if (contact != null && link.localTradeId != contact) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: CompanyLogoText113(_tr75('この登録会社に対応させる', 'Match this directory entry')),
          content: CompanyLogoText113(
            '${_tr75('登録会社', 'Directory entry')}: ${widget.initialQuery}\n${_tr75('共有相手', 'Sharing partner')}: ${link.name}\n\n${_tr75('同じ会社であることを確認してください。登録会社のIDを共有関係へ対応させます。金融の契約・区分・SKO連携状態は変更しません。', 'Confirm these are the same business. Only the directory ID is matched to this sharing relationship. Financial contracts, categories and SKO link status stay unchanged.')}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: CompanyLogoText113(_tr75('戻る', 'Back')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: CompanyLogoText113(_tr75('対応させる', 'Match')),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await widget.repository.bindContact(link, contact);
      await _reload();
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SharedCompanyDetail75(
          repository: widget.repository,
          linkId: link.id,
        ),
      ),
    );
    if (mounted) await _reload();
  }

  Future<void> _chooseCandidate(SharedCompanyJson company) async {
    final matches =
        _value?.links
            .where(
              (l) =>
                  l.otherCompanyId == company['company_id'] &&
                  {'pending', 'accepted'}.contains(l.status),
            )
            .toList() ??
        [];
    if (matches.length == 1) {
      await _run(() => _openLink(matches.single));
    } else {
      await _request(company);
    }
  }

  Future<void> _request(SharedCompanyJson c) async {
    final now = DateTime.now().toUtc().add(const Duration(hours: 9));
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: _tr75('共有開始日', 'Sharing start date'),
    );
    if (date == null || !mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: CompanyLogoText113(_tr75('共有会社へ申請', 'Request shared-company link')),
        content: CompanyLogoText113(
          '${widget.initialLocalTradeCompanyId == null ? '' : '${_tr75('登録会社', 'Your directory entry')}: ${widget.initialQuery}\n'}${c['company_name']}\n${date.year}/${date.month}/${date.day}\n\n${_tr75('相手の承認だけでは共有は始まりません。双方が各社の共有設定をONにし、送受信と対象を選びます。', 'Approval alone starts no data sharing. Both companies must enable their link and explicitly select directions and allowed people/sites.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: CompanyLogoText113(_tr75('戻る', 'Back')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: CompanyLogoText113(_tr75('申請', 'Request')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _run(() async {
        await widget.repository.request(
          c['company_id'] as String,
          date,
          localTradeCompanyId: widget.initialLocalTradeCompanyId,
        );
        _results = [];
        await _reload();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = _value;
    return RefreshIndicator(
      onRefresh: () => _run(_reload),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
        children: [
          CompanyLogoText113(
            _tr75('共有会社', 'Shared companies'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          CompanyLogoText113(
            _tr75(
              '共有は開始後の情報だけ。過去の出勤は共有しません。氏名・勤務情報だけを、双方が許可した範囲で閲覧します。給与・契約金額・保険・口座・生年月日・住所は共有しません。',
              'Only records after sharing starts are shared, never past attendance. View only names and work records explicitly allowed by both companies. Pay, contract amounts, insurance, bank details, birth dates and addresses are excluded.',
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            CompanyLogoText113(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (v != null) ...[
            SwitchListTile(
              title: CompanyLogoText113(
                _tr75(
                  '会社検索・連携（取引・協力会社と共通）',
                  'Company search and linking (shared with customer/subcontractor links)',
                ),
              ),
              subtitle: CompanyLogoText113(
                _tr75(
                  '初期OFF。自社だけを切り替えます。各社のデータ共有ON/OFFは別に設定します。',
                  'Initially OFF. This changes your company only. Data sharing is controlled separately for each link.',
                ),
              ),
              value: v.directoryEnabled,
              onChanged: _busy || !v.canManage
                  ? null
                  : (x) => _run(() async {
                      await widget.repository.setDirectoryEnabled(x);
                      _results = [];
                      await _reload();
                    }),
            ),
            if (!v.directoryEnabled)
              CompanyLogoText113(
                _tr75(
                  '会社検索はOFFです。双方の会社がONにすると検索・申請できます。',
                  'Company search is OFF. Both companies must turn it ON to search and request.',
                ),
              ),
            TextField(
              controller: _query,
              enabled: v.directoryEnabled && !_busy,
              decoration: InputDecoration(
                labelText: _tr75(
                  '会社名・法人番号（2文字以上）',
                  'Business name or corporate number (2+ characters)',
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _busy || !v.canManage || !v.directoryEnabled
                  ? null
                  : () => _run(() async {
                      final rows = await widget.repository.search(_query.text);
                      if (mounted) {
                        setState(
                          () => _results = widget.initialTargetCompanyId == null
                              ? rows
                              : rows
                                    .where(
                                      (x) =>
                                          x['company_id'] ==
                                          widget.initialTargetCompanyId,
                                    )
                                    .toList(),
                        );
                      }
                    }),
              icon: const Icon(Icons.search),
              label: CompanyLogoText113(_tr75('共有先を検索', 'Search sharing partners')),
            ),
            for (final c in _results)
              ListTile(
                title: CompanyLogoText113(c['company_name'] as String),
                subtitle: CompanyLogoText113(
                  '${c['corporate_number'] ?? ''} / ${c['company_id']}',
                ),
                trailing: TextButton(
                  onPressed: _busy ? null : () => _chooseCandidate(c),
                  child: CompanyLogoText113(_tr75('申請', 'Request')),
                ),
              ),
            const Divider(),
            CompanyLogoText113(
              _tr75(
                '共有会社 ${v.connectedCount}社 / 承認待ち ${v.links.where((x) => x.status == 'pending').length}件',
                '${v.connectedCount} shared companies / ${v.links.where((x) => x.status == 'pending').length} pending',
              ),
            ),
            for (final link in v.links)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.share_outlined),
                  title: CompanyLogoText113(link.name),
                  subtitle: CompanyLogoText113(
                    '${sharedCompanyStatusLabel75(link.status)} / ${_tr75('自社の個別設定', 'Your link setting')} ${link.settings.enabled ? 'ON' : 'OFF'} / ${_tr75('相手の個別設定', 'Partner link setting')} ${link.remoteEnabled ? 'ON' : 'OFF'}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _busy ? null : () => _run(() => _openLink(link)),
                ),
              ),
            if (v.links.isEmpty)
              CompanyLogoText113(
                _tr75(
                  '共有会社はまだありません。取引・協力会社の金額集計とは別の区分です。',
                  'No shared companies yet. This category is separate from customer/subcontractor financial calculations.',
                ),
              ),
          ] else if (!_busy)
            TextButton(
              onPressed: () => _run(_reload),
              child: CompanyLogoText113(_tr75('再読み込み', 'Reload')),
            ),
        ],
      ),
    );
  }
}

class SharedCompanyDetail75 extends StatefulWidget {
  const SharedCompanyDetail75({
    super.key,
    required this.repository,
    required this.linkId,
  });
  final SharedCompanyRepository75 repository;
  final String linkId;
  @override
  State<SharedCompanyDetail75> createState() => _SharedDetailState75();
}

class _SharedDetailState75 extends State<SharedCompanyDetail75>
    with WidgetsBindingObserver {
  int _readEpoch = 0;
  int _attendanceVisible = 100;
  SharedCompanyWorkspace75? _workspace;
  SharedCompanyLink75? _link;
  SharedCompanyView75? _view;
  bool _busy = false,
      _enabled = false,
      _sendA = false,
      _receiveA = false,
      _sendW = false,
      _receiveW = false;
  final _workers = <String>{}, _sites = <String>{};
  String? _error;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _run(_reload);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _readEpoch++;
    if (mounted) setState(() => _view = null);
    if (state == AppLifecycleState.resumed && !_busy && mounted) _run(_reload);
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
      _view = null;
      _attendanceVisible = 100;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) {
        final message = _error75(e);
        setState(() => _error = message);
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: CompanyLogoText113(message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reload() async {
    final w = await widget.repository.workspace();
    final matches = w.links.where((x) => x.id == widget.linkId).toList();
    if (matches.length != 1) {
      throw StateError(_tr75('共有会社が見つかりません。', 'Shared company unavailable.'));
    }
    final l = matches.single;
    if (mounted) {
      setState(() {
        _workspace = w;
        _link = l;
        _enabled = l.settings.enabled;
        _sendA = l.settings.sendAttendance;
        _receiveA = l.settings.receiveAttendance;
        _sendW = l.settings.sendWorkers;
        _receiveW = l.settings.receiveWorkers;
        _workers
          ..clear()
          ..addAll(l.settings.workerIds);
        _sites
          ..clear()
          ..addAll(l.settings.siteIds);
      });
    }
  }

  Future<void> _respond(String action) async {
    final l = _link;
    if (l == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: CompanyLogoText113(
          _tr75(
            '共有会社の${sharedCompanyStatusLabel75(action == 'accept'
                ? 'accepted'
                : action == 'disconnect'
                ? 'disconnected'
                : action == 'reject'
                ? 'rejected'
                : 'cancelled')}を確認',
            'Confirm shared-company change',
          ),
        ),
        content: CompanyLogoText113(
          '${l.name}\n${_tr75('共有設定は自動でONになりません。解除後は共有閲覧を停止します。', 'Settings never turn ON automatically. Disconnecting stops shared access.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: CompanyLogoText113(_tr75('戻る', 'Back')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: CompanyLogoText113(_tr75('確認', 'Confirm')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _run(() async {
        await widget.repository.respond(l, action);
        await _reload();
      });
    }
  }

  Widget _toggle(String ja, String en, bool value, ValueChanged<bool> change) =>
      SwitchListTile(
        title: CompanyLogoText113(_tr75(ja, en)),
        value: value,
        onChanged:
            _busy ||
                _workspace?.canManage != true ||
                _link?.status != 'accepted'
            ? null
            : (v) => setState(() => change(v)),
      );
  @override
  Widget build(BuildContext context) {
    final l = _link, w = _workspace, view = _view;
    final start = l == null
        ? null
        : DateTime.tryParse(l.effectiveStartDate ?? l.startDate);
    final beforeStart =
        start != null &&
        !DateTime(_month.year, _month.month + 1).isAfter(start);

    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(l?.name ?? _tr75('共有会社', 'Shared company')),
        actions: [
          IconButton(
            onPressed: _busy ? null : () => _run(_reload),
            icon: const Icon(Icons.refresh),
            tooltip: _tr75('再読み込み', 'Reload'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            CompanyLogoText113(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (l != null && w != null) ...[
            CompanyLogoText113(
              '${sharedCompanyStatusLabel75(l.status)} / ${_tr75('開始', 'Since')} ${l.effectiveStartDate ?? l.startDate}',
            ),
            CompanyLogoText113(
              '${_tr75('自社の保存済み設定', 'Your saved settings')}: ${l.settings.enabled ? 'ON' : 'OFF'} / ${_tr75('相手の個別設定', 'Partner link setting')}: ${l.remoteEnabled ? 'ON' : 'OFF'}',
            ),
            if (l.status == 'pending') ...[
              CompanyLogoText113(
                _tr75(
                  '承認待ちのため共有データは読めません。',
                  'Pending approval: no shared data can be read.',
                ),
              ),
              if (w.canManage)
                Wrap(
                  spacing: 8,
                  children: [
                    if (l.incoming) ...[
                      FilledButton(
                        onPressed: _busy ? null : () => _respond('accept'),
                        child: CompanyLogoText113(_tr75('承認', 'Accept')),
                      ),
                      OutlinedButton(
                        onPressed: _busy ? null : () => _respond('reject'),
                        child: CompanyLogoText113(_tr75('却下', 'Reject')),
                      ),
                    ] else
                      OutlinedButton(
                        onPressed: _busy ? null : () => _respond('cancel'),
                        child: CompanyLogoText113(_tr75('申請を取消', 'Cancel request')),
                      ),
                  ],
                ),
            ],
            if (l.status == 'accepted') ...[
              CompanyLogoText113(
                _tr75(
                  '送信は自社の対象を選び、受信は相手の許可した情報だけを受け取ります。両社ONと種類別の送受信許可がそろった情報だけが見えます。',
                  'Sending uses your selected people/sites. Receiving uses only information allowed by the partner. Both companies must be ON and agree to each direction and data type.',
                ),
              ),
              _toggle(
                'この会社との共有',
                'Sharing with this company',
                _enabled,
                (v) => _enabled = v,
              ),
              _toggle('出勤情報を送る', 'Send attendance', _sendA, (v) => _sendA = v),
              _toggle(
                '出勤情報を受け取る',
                'Receive attendance',
                _receiveA,
                (v) => _receiveA = v,
              ),
              _toggle(
                '従業員の氏名を送る',
                'Send worker names',
                _sendW,
                (v) => _sendW = v,
              ),
              _toggle(
                '従業員の氏名を受け取る',
                'Receive worker names',
                _receiveW,
                (v) => _receiveW = v,
              ),
              CompanyLogoText113(
                _tr75(
                  '送信対象の従業員（未選択は0人）',
                  'People to send (none selected means zero)',
                ),
              ),
              CompanyLogoText113(
                _tr75(
                  '選択中 ${_workers.length}人。個別に共有対象を選べます。',
                  '${_workers.length} people selected. You can choose people individually.',
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _busy || !w.canManage
                        ? null
                        : () => setState(
                            () => _workers.addAll(
                              w.workers.map((x) => x['id'] as String),
                            ),
                          ),
                    child: CompanyLogoText113(
                      _tr75('現在の全従業員を選択', 'Select all current workers'),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _busy || !w.canManage
                        ? null
                        : () => setState(() => _workers.clear()),
                    child: CompanyLogoText113(_tr75('個別に選択', 'Select individually')),
                  ),
                  TextButton(
                    onPressed: _busy || !w.canManage
                        ? null
                        : () => setState(() => _workers.clear()),
                    child: CompanyLogoText113(_tr75('選択解除', 'Clear selection')),
                  ),
                ],
              ),
              CompanyLogoText113(
                _tr75(
                  '全従業員は現在の一覧だけを選択します。後で追加された従業員は自動共有しません。',
                  'Select all covers the current list only. Workers added later are not automatically shared.',
                ),
              ),
              for (final row in w.workers)
                CheckboxListTile(
                  title: CompanyLogoText113(row['name'] as String),
                  value: _workers.contains(row['id']),
                  onChanged: _busy || !w.canManage
                      ? null
                      : (v) => setState(
                          () => v == true
                              ? _workers.add(row['id'] as String)
                              : _workers.remove(row['id']),
                        ),
                ),
              CompanyLogoText113(
                _tr75(
                  '出勤情報の送信対象現場（未選択は0件）',
                  'Sites for sent attendance (none selected means zero)',
                ),
              ),
              for (final row in w.sites)
                CheckboxListTile(
                  title: CompanyLogoText113(row['name'] as String),
                  value: _sites.contains(row['id']),
                  onChanged: _busy || !w.canManage
                      ? null
                      : (v) => setState(
                          () => v == true
                              ? _sites.add(row['id'] as String)
                              : _sites.remove(row['id']),
                        ),
                ),
              FilledButton(
                onPressed: _busy || !w.canManage
                    ? null
                    : () => _run(() async {
                        await widget.repository.save(
                          l,
                          SharedCompanySettings75(
                            enabled: _enabled,
                            sendAttendance: _sendA,
                            receiveAttendance: _receiveA,
                            sendWorkers: _sendW,
                            receiveWorkers: _receiveW,
                            workerIds: _workers.toList()..sort(),
                            siteIds: _sites.toList()..sort(),
                          ),
                        );
                        await _reload();
                      }),
                child: CompanyLogoText113(_tr75('共有設定を保存', 'Save sharing settings')),
              ),
              const Divider(),
              CompanyLogoText113(
                _tr75('相手から共有された情報', 'Information shared by partner'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _month = DateTime(_month.year, _month.month - 1);
                            _view = null;
                          }),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  CompanyLogoText113(
                    '${_month.year}-${_month.month.toString().padLeft(2, '0')}',
                  ),
                  IconButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _month = DateTime(_month.year, _month.month + 1);
                            _view = null;
                          }),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              if (beforeStart)
                CompanyLogoText113(
                  _tr75(
                    '共有開始前の出勤は共有しません。',
                    'Attendance before sharing began is not shared.',
                  ),
                ),
              OutlinedButton(
                onPressed: _busy || beforeStart
                    ? null
                    : () => _run(() async {
                        final epoch = ++_readEpoch;
                        final start = DateTime.parse(
                          l.effectiveStartDate ?? l.startDate,
                        );
                        if (DateTime(
                              _month.year,
                              _month.month + 1,
                            ).isBefore(start) ||
                            DateTime(
                              _month.year,
                              _month.month + 1,
                            ).isAtSameMomentAs(start)) {
                          throw StateError(
                            _tr75(
                              '共有開始前の出勤は共有しません。',
                              'Attendance before sharing began is not shared.',
                            ),
                          );
                        }
                        final v = await widget.repository.read(l, _month);
                        if (mounted && epoch == _readEpoch) {
                          setState(() => _view = v);
                        }
                      }),
                child: CompanyLogoText113(_tr75('この月の共有情報を見る', 'View this month')),
              ),
              if (view != null) ...[
                CompanyLogoText113(
                  view.enabled
                      ? _tr75('双方ON', 'Both ON')
                      : _tr75(
                          '共有OFF：情報は表示しません',
                          'Sharing OFF: no information displayed',
                        ),
                ),
                if (view.enabled) ...[
                  if (view.truncated)
                    CompanyLogoText113(
                      _tr75(
                        '表示件数の上限に達しました。共有対象を絞ってください。',
                        'Result limit reached. Narrow the allowed sharing targets.',
                      ),
                    ),
                  CompanyLogoText113(view.sourceName),
                  if (!view.workersAllowed)
                    CompanyLogoText113(_tr75('従業員氏名の受信はOFF', 'Worker-name receiving is OFF')),
                  for (final row in view.workers)
                    ListTile(title: CompanyLogoText113(row['name'] as String)),
                  if (!view.attendanceAllowed)
                    CompanyLogoText113(_tr75('出勤情報の受信はOFF', 'Attendance receiving is OFF')),
                  for (final row in view.attendance.take(_attendanceVisible))
                    Card(
                      child: ListTile(
                        title: CompanyLogoText113(
                          '${row['work_date']}  ${row['worker_name']}',
                        ),
                        subtitle: CompanyLogoText113(
                          '${row['site_name']} / ${_category75(row['work_category'] as String)} / ${row['base_man_days']} ${_tr75('人工', 'person-days')}\n${_tr75('通常', 'Regular')} ${row['regular_hours']}h  ${_tr75('残業', 'OT')} ${row['overtime_hours']}h  ${_tr75('早出', 'Early')} ${row['early_hours']}h',
                        ),
                      ),
                    ),
                  if (view.attendance.length > _attendanceVisible)
                    OutlinedButton(
                      onPressed: () =>
                          setState(() => _attendanceVisible += 100),
                      child: CompanyLogoText113(
                        _tr75(
                          '次の100件を表示 ($_attendanceVisible/${view.attendance.length})',
                          'Show next100 ($_attendanceVisible/${view.attendance.length})',
                        ),
                      ),
                    ),
                  if (view.workers.isEmpty && view.attendance.isEmpty)
                    CompanyLogoText113(
                      _tr75(
                        'この月の許可された共有情報は0件です。',
                        'No allowed shared records for this month.',
                      ),
                    ),
                ],
              ],
              OutlinedButton(
                onPressed: _busy || !w.canManage
                    ? null
                    : () => _respond('disconnect'),
                child: CompanyLogoText113(_tr75('共有連携を解除', 'Disconnect sharing')),
              ),
            ],
          ] else if (!_busy)
            OutlinedButton(
              onPressed: () => _run(_reload),
              child: CompanyLogoText113(_tr75('再読み込み', 'Reload')),
            ),
        ],
      ),
    );
  }

  String _category75(String v) => switch (v) {
    'day' => _tr75('日勤', 'Day'),
    'night' => _tr75('夜勤', 'Night'),
    'holiday' => _tr75('休日', 'Holiday'),
    'holiday_night' => _tr75('休日夜勤', 'Holiday night'),
    _ => v,
  };
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/language_controller.dart';
import 'common_allowance_override_repository.dart';

String _text(String japanese, String english) =>
    SkoLanguageController.isEnglish ? english : japanese;

String _sourceOrigin91(CommonAllowanceSource source) =>
    source.origin == 'company_legacy'
    ? _text('従来の共通手当', 'Original company allowance')
    : _text('単位別に登録した共通手当', 'Company allowance registered by unit');

String _effectiveMonth91(String month) => _text(
  '${month.substring(0, 7)}以降の設定',
  'Settings from ${month.substring(0, 7)}',
);

bool _sameDisplay91(CommonAllowanceSource a, CommonAllowanceSource b) =>
    a.name.trim() == b.name.trim() &&
    a.section == b.section &&
    a.unit == b.unit;

String _storedYen(Object? value) =>
    value is num && value.isFinite && value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : '$value';

String _compactAmount90(CommonAllowanceSource source) {
  String yen(int amount) => _text('$amount円', '¥$amount');
  final active = source.active;
  final label = active?.mode == 'override'
      ? _text('個別', 'Individual')
      : _text('共通', 'Company');
  String amount;
  if (active?.mode == 'override') {
    amount = active?.rateYen == null
        ? _text('金額未確認', 'Amount unverified')
        : yen(active!.rateYen!);
  } else if (source.companyRates.isEmpty) {
    amount = _text('金額未確認', 'Amount unverified');
  } else {
    final rates = source.companyRates.toList()..sort();
    amount = rates.first == rates.last
        ? yen(rates.first)
        : '${yen(rates.first)}〜${yen(rates.last)}';
    if (rates.length > 1) amount += _text('（複数条件）', ' (multiple conditions)');
  }
  final unit = {
    'hour': _text('時間', 'hour'),
    'day': _text('日', 'day'),
    'month': _text('月', 'month'),
  }[source.unit];
  if (!source.available) {
    return _text('現在は未採用・設定を確認', 'Not currently adopted; review settings');
  }
  return '$label · $amount${unit == null ? '' : ' / $unit'}';
}

/// Embedded inside the existing secondary-password-protected payroll route.
/// This never edits company rates or creates a second payable allowance item.
class CommonAllowanceOverridePanel extends StatefulWidget {
  const CommonAllowanceOverridePanel({
    super.key,
    required this.gateway,
    required this.companyId,
    required this.workerId,
    required this.month,
    required this.parentCanEdit,
    this.section,
    this.unit,
    this.onChanged,
  });
  final CommonAllowanceOverrideGateway gateway;
  final String companyId, workerId, month;
  final bool parentCanEdit;
  final String? section, unit;
  final Future<void> Function()? onChanged;
  @override
  State<CommonAllowanceOverridePanel> createState() =>
      _CommonAllowanceOverridePanelState();
}

class _RouteChanges90 extends ChangeNotifier {
  void changed() => notifyListeners();
}

class _CommonAllowanceOverridePanelState
    extends State<CommonAllowanceOverridePanel>
    with WidgetsBindingObserver {
  CommonAllowanceOverrideWorkspace? _value;
  CommonAllowanceOverrideCommand? _pending;
  StreamSubscription<String?>? _auth;
  String? _identity, _error;
  bool _loading = true,
      _saving = false,
      _unsupported = false,
      _foreground = true,
      _revoked = false;
  int _generation = 0;
  final _RouteChanges90 _routeChanges90 = _RouteChanges90();
  int _scopeEpoch90 = 0, _routeCount90 = 0;
  bool _panelDisposed90 = false,
      _notifierDisposed90 = false,
      _notificationScheduled90 = false;

  void _set(VoidCallback update) {
    if (!mounted) return;
    setState(update);
    _notifyRoutes90();
  }

  void _notifyRoutes90() {
    if (_notifierDisposed90) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (_notificationScheduled90) return;
      _notificationScheduled90 = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _notificationScheduled90 = false;
        if (!_notifierDisposed90) _routeChanges90.changed();
        _disposeRouteNotifier90();
      });
    } else {
      _routeChanges90.changed();
    }
  }

  void _disposeRouteNotifier90() {
    if (_panelDisposed90 && _routeCount90 == 0 && !_notifierDisposed90) {
      _notifierDisposed90 = true;
      _routeChanges90.dispose();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _capture();
  }

  void _capture() {
    _identity = widget.gateway.sessionIdentity;
    _auth = widget.gateway.sessionChanges.listen((next) {
      if (next != _identity) _revoke();
    }, onError: (_) => _revoke());
    unawaited(_load());
  }

  bool _current(int generation) =>
      mounted &&
      !_revoked &&
      _foreground &&
      generation == _generation &&
      _identity != null &&
      _identity == widget.gateway.sessionIdentity;
  void _revoke() {
    if (!mounted) return;
    _generation++;
    _scopeEpoch90++;
    _set(() {
      _revoked = true;
      _value = null;
      _pending = null;
      _loading = false;
      _saving = false;
      _error = _text(
        'ログイン・会社の状態が変わりました。画面を開き直してください。',
        'Your account or company changed. Reopen this screen.',
      );
    });
  }

  @override
  void didUpdateWidget(covariant CommonAllowanceOverridePanel old) {
    super.didUpdateWidget(old);
    if (old.companyId != widget.companyId ||
        old.workerId != widget.workerId ||
        old.month != widget.month ||
        !identical(old.gateway, widget.gateway)) {
      _generation++;
      _scopeEpoch90++;
      unawaited(_auth?.cancel());
      _value = null;
      _pending = null;
      _revoked = false;
      _capture();
    }
    _notifyRoutes90();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _generation++;
      if (mounted) _set(() => _loading = true);
    } else if (_identity != widget.gateway.sessionIdentity) {
      _revoke();
    } else if (_pending == null) {
      unawaited(_load());
    } else if (mounted) {
      _set(() => _loading = false);
    }
  }

  Future<void> _load() async {
    if (_revoked || !_foreground) return;
    final generation = ++_generation;
    if (_identity == null || _identity != widget.gateway.sessionIdentity) {
      _revoke();
      return;
    }
    _set(() {
      _loading = true;
      _error = null;
      _value = null;
    });
    try {
      final value = await widget.gateway.load(
        widget.companyId,
        widget.workerId,
        widget.month,
      );
      if (!_current(generation)) return;
      _set(() {
        _value = value;
        _unsupported = false;
        _loading = false;
      });
    } catch (error) {
      if (!_current(generation)) return;
      _set(() {
        _loading = false;
        _unsupported =
            error is PostgrestException &&
            error.code == 'PGRST202' &&
            error.message.contains('individual_common_allowance_workspace');
        _error = _unsupported
            ? null
            : _text(
                '共通手当の個別設定を確認できません。再読み込みしてください。',
                'Unable to verify this employee’s common allowances. Reload to check.',
              );
      });
    }
  }

  Future<void> _save(
    CommonAllowanceSource source,
    String mode,
    int? rate,
    int? slot,
  ) async {
    final current = _value;
    if (current == null ||
        !current.canEdit ||
        current.frozen ||
        !widget.parentCanEdit ||
        _saving ||
        _pending != null ||
        _identity != widget.gateway.sessionIdentity ||
        !_foreground) {
      return;
    }
    if (!current.sources.any((s) => identical(s, source))) return;
    final scopeEpoch90 = _scopeEpoch90;
    final command = CommonAllowanceOverrideCommand(
      workspace: current,
      source: source,
      mode: mode,
      rateYen: rate,
      legacySlot: slot,
    );
    final selectedSlot = slot == null
        ? null
        : current.legacySlots.firstWhere((x) => x['slot'] == slot);
    final bindingNotice = selectedSlot != null
        ? _text(
            '\n既存個別欄「${selectedSlot['name']}」（${_storedYen(selectedSlot['rate_yen'])}円）をこの共通項目に関連付け、重ねて加算しません。元の設定値は保持します。',
            '\nLink the existing individual allowance “${selectedSlot['name']}” (¥${_storedYen(selectedSlot['rate_yen'])}) to this common item and do not add it again. Its original settings are retained.',
          )
        : source.active?.legacySlot != null
        ? _text(
            '\n既存個別欄との関連付けを解除します。元の個別手当が再び計算対象となり、金額の不一致があれば計算を停止します。',
            '\nRelease the existing allowance link. The original allowance becomes eligible again; an unresolved rate mismatch will block calculation.',
          )
        : '';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AnimatedBuilder(
        animation: _routeChanges90,
        builder: (context, _) {
          if (_panelDisposed90 ||
              _revoked ||
              !_foreground ||
              _scopeEpoch90 != scopeEpoch90 ||
              !widget.parentCanEdit ||
              _value != current ||
              _identity != widget.gateway.sessionIdentity) {
            return AlertDialog(
              title: Text(_text('状態が変わりました', 'The state has changed')),
              content: Text(_text('画面を開き直してください。', 'Reopen this screen.')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(_text('戻る', 'Back')),
                ),
              ],
            );
          }
          return AlertDialog(
            scrollable: true,
            title: Text(
              _text(
                'この社員だけの共通手当を変更',
                'Change this employee’s common allowance',
              ),
            ),
            content: Text(
              '${_text(
                    '指定月${current.month.substring(0, 7)}の給与全体から以降、${source.name}を${mode == 'override' ? '$rate円に置き換え' : '会社共通額に戻し'}ます。再変更するまで継続し、共通額と二重に加算しません。確定済み給与は変更しません。',
                    'For the whole payroll month ${current.month.substring(0, 7)} and subsequent months, ${source.name} will ${mode == 'override' ? 'use ¥$rate instead of the company rate' : 'use the company rate'}. This continues until changed again, without adding both amounts. Finalized payroll stays unchanged.',
                  )}\n${_sourceOrigin91(source)}$bindingNotice',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(_text('キャンセル', 'Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(_text('変更を保存', 'Save change')),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted ||
        accepted != true ||
        _scopeEpoch90 != scopeEpoch90 ||
        _revoked ||
        !widget.parentCanEdit ||
        _identity != widget.gateway.sessionIdentity ||
        _value != current ||
        _saving ||
        _pending != null ||
        !_foreground) {
      return;
    }
    final generation = _generation;
    _set(() {
      _saving = true;
      _pending = command;
      _error = null;
    });
    try {
      final saved = await widget.gateway.save(command);
      if (!_current(generation)) return;
      _set(() {
        _value = saved;
        _pending = null;
      });
      await widget.onChanged?.call();
    } catch (error) {
      if (!_current(generation)) return;
      _set(() {
        final rejected =
            error is PostgrestException &&
            const {'42501', '40001', '22023', '55000'}.contains(error.code);
        if (rejected) {
          _value = null;
          _pending = null;
        }
        _error = rejected
            ? _text(
                '状態が変わったため保存されませんでした。再読み込みしてください。',
                'This change was rejected because the state changed. Reload before trying again.',
              )
            : _text(
                '保存結果を確認できません。自動再送せず、保存状態を確認してください。',
                'The save result is unconfirmed. Check the saved state; this change will not be sent again automatically.',
              );
      });
    } finally {
      if (mounted && generation == _generation) _set(() => _saving = false);
    }
  }

  Future<void> _reconcile() async {
    final command = _pending;
    if (command == null ||
        _saving ||
        _identity != widget.gateway.sessionIdentity) {
      return;
    }
    final generation = _generation;
    _set(() => _saving = true);
    try {
      final applied = await widget.gateway.applied(command);
      if (!_current(generation)) return;
      if (!applied) {
        _set(
          () => _error = _text(
            'まだ保存を確認できません。時間をおいてもう一度確認してください。',
            'The change is not confirmed yet. Check again later.',
          ),
        );
        return;
      }
      _set(() => _pending = null);
      await _load();
      await widget.onChanged?.call();
    } catch (_) {
      if (_current(generation)) {
        _set(
          () => _error = _text(
            '保存状態を確認できません。再送せずに確認を続けてください。',
            'Unable to check the saved state. Continue checking without resending.',
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) _set(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _generation++;
    _scopeEpoch90++;
    _panelDisposed90 = true;
    _value = null;
    _pending = null;
    _notifyRoutes90();
    _disposeRouteNotifier90();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_auth?.cancel());
    super.dispose();
  }

  Future<void> _openSource90(String sourceKey) async {
    if (_routeCount90 != 0 || _value == null || _revoked || !_foreground) {
      return;
    }
    final company = widget.companyId,
        worker = widget.workerId,
        month = widget.month;
    final gateway = widget.gateway, identity = _identity, epoch = _scopeEpoch90;
    bool currentScope() =>
        !_panelDisposed90 &&
        mounted &&
        !_revoked &&
        _foreground &&
        epoch == _scopeEpoch90 &&
        widget.companyId == company &&
        widget.workerId == worker &&
        widget.month == month &&
        identical(widget.gateway, gateway) &&
        identity != null &&
        identity == _identity &&
        identity == gateway.sessionIdentity;
    _routeCount90++;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => AnimatedBuilder(
            animation: _routeChanges90,
            builder: (context, _) {
              SkoLanguageController.watch(context);
              final valid = currentScope();
              final value = valid ? _value : null;
              CommonAllowanceSource? source;
              for (final item in value?.sources ?? <CommonAllowanceSource>[]) {
                if (item.key == sourceKey) source = item;
              }
              final selected = source;
              final editable =
                  valid &&
                  value != null &&
                  value.canEdit &&
                  !value.frozen &&
                  widget.parentCanEdit &&
                  !_saving &&
                  _pending == null;
              return Scaffold(
                appBar: AppBar(
                  title: Text(
                    valid && selected != null
                        ? selected.name
                        : _text('共通手当の編集', 'Edit common allowance'),
                  ),
                ),
                body: SafeArea(
                  child: ListView(
                    key: const ValueKey('common-override-edit-page'),
                    children: [
                      if (!valid)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            _text(
                              'ログイン・会社の状態が変わりました。画面を開き直してください。',
                              'Your account or company changed. Reopen this screen.',
                            ),
                          ),
                        )
                      else ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                          child: Text(_effectiveMonth91(month)),
                        ),
                        if (_loading) const LinearProgressIndicator(),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(_error!),
                          ),
                        if (_pending != null)
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () {
                                    if (currentScope()) _reconcile();
                                  },
                            child: Text(_text('保存状態を確認', 'Check saved state')),
                          )
                        else if (_error != null)
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () {
                                    if (currentScope()) _load();
                                  },
                            child: Text(_text('再読み込み', 'Reload')),
                          ),
                        if (selected != null && value != null && !_loading) ...[
                          if (!value.canEdit ||
                              value.frozen ||
                              !widget.parentCanEdit)
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                value.frozen
                                    ? _text(
                                        '確定済み・手動給与の月は変更できません。将来の月を選んでください。',
                                        'Finalized or manual payroll cannot be changed. Select a later month.',
                                      )
                                    : _text(
                                        '閲覧のみ（変更できません）',
                                        'View only (changes are not allowed)',
                                      ),
                              ),
                            ),
                          _OverrideRow(
                            key: ValueKey(
                              '$company/$worker/$month/${value.revision}/$sourceKey',
                            ),
                            source: selected,
                            slots: value.legacySlots,
                            canEdit: editable,
                            onSave: (mode, rate, slot) async {
                              if (currentScope()) {
                                await _save(selected, mode, rate, slot);
                              }
                            },
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
    } finally {
      _routeCount90--;
      _disposeRouteNotifier90();
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final value = _value;
    return Card(
      key: const ValueKey('common-allowance-override-panel'),
      child: ExpansionTile(
        initiallyExpanded: true,
        title: Text(
          _text('共通手当の個別金額', 'Common allowance amount for this employee'),
        ),
        subtitle: Text(_effectiveMonth91(widget.month)),
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_unsupported)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _text(
                  '個別の共通手当設定はサーバー準備中です。現在の給与は変更しません。',
                  'Individual common allowances are not available on the server yet. Existing payroll remains unchanged.',
                ),
              ),
            ),
          if (_error != null)
            Padding(padding: const EdgeInsets.all(12), child: Text(_error!)),
          if (_pending != null)
            TextButton(
              onPressed: _saving || !_foreground ? null : _reconcile,
              child: Text(_text('保存状態を確認', 'Check saved state')),
            )
          else if (_error != null && !_revoked)
            TextButton(
              onPressed: _saving ? null : _load,
              child: Text(_text('再読み込み', 'Reload')),
            ),
          if (value != null && !_loading && _foreground) ...[
            if (value.frozen)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _text(
                    '確定済み・手動給与の月は変更できません。将来の月を選んでください。',
                    'Finalized or manual payroll cannot be changed. Select a later month.',
                  ),
                ),
              ),
            if (value.sources.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _text(
                    'この月の給与に採用された共通手当はありません。',
                    'There are no adopted common allowances for this payroll month.',
                  ),
                ),
              ),
            for (final source in value.sources)
              if ((widget.section == null ||
                      source.section == widget.section) &&
                  (widget.unit == null || source.unit == widget.unit))
                ListTile(
                  key: ValueKey('common-override-item-${source.key}'),
                  dense: true,
                  title: Text(source.name),
                  subtitle: Text(
                    value.sources
                                .where((other) => _sameDisplay91(source, other))
                                .length >
                            1
                        ? '${_compactAmount90(source)}\n${_sourceOrigin91(source)}'
                        : _compactAmount90(source),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _saving || _pending != null || _revoked
                      ? null
                      : () => _openSource90(source.key),
                ),
            if (value.history.isNotEmpty)
              ExpansionTile(
                title: Text(_text('変更履歴', 'Change history')),
                children: [
                  for (final entry in value.history)
                    ListTile(
                      dense: true,
                      title: Text(
                        '${entry['starts_on'].toString().substring(0, 7)}  ${entry['name'] ?? _text('登録変更前の共通手当', 'Previously registered allowance')}',
                      ),
                      subtitle: Text(
                        entry['mode'] == 'inherit'
                            ? _text('会社共通額へ戻す', 'Use the company rate')
                            : _text(
                                '個別額 ${entry['rate_yen']}円',
                                'Individual amount ¥${entry['rate_yen']}',
                              ),
                      ),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _OverrideRow extends StatefulWidget {
  const _OverrideRow({
    super.key,
    required this.source,
    required this.slots,
    required this.canEdit,
    required this.onSave,
  });
  final CommonAllowanceSource source;
  final List<Map<String, dynamic>> slots;
  final bool canEdit;
  final Future<void> Function(String, int?, int?) onSave;
  @override
  State<_OverrideRow> createState() => _OverrideRowState();
}

class _OverrideRowState extends State<_OverrideRow> {
  late final TextEditingController _amount;
  late int _slot;
  String? _error;
  @override
  void initState() {
    super.initState();
    _slot = widget.source.active?.legacySlot ?? 0;
    _amount = TextEditingController(
      text: widget.source.active?.mode == 'override'
          ? '${widget.source.active!.rateYen}'
          : widget.source.companyRates.length == 1
          ? '${widget.source.companyRates.single}'
          : '',
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save(String mode) async {
    if (!widget.canEdit) return;
    final text = _amount.text.trim();
    final rate = int.tryParse(text);
    if (mode == 'override' &&
        (!RegExp(r'^[0-9]+$').hasMatch(text) ||
            rate == null ||
            rate < 0 ||
            rate > 2147483647)) {
      setState(
        () => _error = _text(
          '0以上の円の金額を入力してください',
          'Enter a whole yen amount of zero or more',
        ),
      );
      return;
    }
    setState(() => _error = null);
    await widget.onSave(
      mode,
      mode == 'override' ? rate : null,
      !widget.source.available || _slot == 0 ? null : _slot,
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    final unit = switch (source.unit) {
      'hour' => _text('円 / 時間', 'yen / hour'),
      'month' => _text('円 / 月', 'yen / month'),
      _ => _text('円 / 日', 'yen / day'),
    };
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _sourceOrigin91(source),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Card(
            key: const ValueKey('override-amount-card92'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _compactAmount90(source),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    key: ValueKey('common-override-amount-${source.key}'),
                    controller: _amount,
                    enabled: widget.canEdit && source.available,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _text('この社員の金額', 'Amount for this employee'),
                      suffixText: unit,
                      helperText: _text('0円も設定できます', 'Zero is a valid amount'),
                      helperMaxLines: 2,
                      errorText: _error,
                      errorMaxLines: 3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!source.available)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _text(
                  '現在は会社で採用されていません。既存の関連付けの解除だけできます。',
                  'No longer adopted by the company. Only releasing the existing link is available.',
                ),
              ),
            ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: widget.canEdit && source.available
                ? () => _save('override')
                : null,
            child: Text(_text('個別額で置き換える', 'Use individual amount')),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: widget.canEdit ? () => _save('inherit') : null,
            child: Text(
              source.available
                  ? _text('共通額へ戻す', 'Use company rate')
                  : _text('関連付けを解除', 'Release link'),
            ),
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            key: ValueKey(
              'common-override-calculation-details92-${source.key}',
            ),
            title: Text(_text('金額・適用の説明', 'Rate and effective settings')),
            initiallyExpanded: false,
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _text(
                  '会社共通額 ${source.companyRates.map((x) => '$x円').join(' / ')}',
                  'Company rate ${source.companyRates.map((x) => '¥$x').join(' / ')}',
                ),
              ),
              if (source.active != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    source.active!.mode == 'override'
                        ? _text(
                            '継続中の個別額 ${source.active!.rateYen}円（${source.active!.startsOn.substring(0, 7)}から）',
                            'Individual amount ¥${source.active!.rateYen} from ${source.active!.startsOn.substring(0, 7)}',
                          )
                        : _text('会社共通額を使用中', 'Using the company rate'),
                  ),
                ),
            ],
          ),
          if (source.origin == 'company_legacy' &&
              source.section == 'earning' &&
              source.unit == 'day')
            ExpansionTile(
              key: ValueKey('common-override-link-details-${source.key}'),
              title: Text(
                _text('関連付けと重複加算の設定', 'Linking and duplicate-payment settings'),
              ),
              initiallyExpanded: false,
              children: [
                DropdownButtonFormField<int>(
                  key: ValueKey('common-override-slot-${source.key}'),
                  initialValue: _slot,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _text(
                      '重ねて加算しない既存の個別手当',
                      'Existing individual allowance to replace',
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 0,
                      child: Text(_text('関連付けしない', 'No existing allowance')),
                    ),
                    for (final slot in widget.slots)
                      DropdownMenuItem(
                        value: slot['slot'] as int,
                        child: Text(
                          '${slot['slot']}: ${slot['name'] ?? _text('未登録', 'Not registered')}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: widget.canEdit && source.available
                      ? (v) => setState(() => _slot = v ?? 0)
                      : null,
                ),
                if (_slot != 0)
                  Text(
                    _text(
                      '関連付けた個別手当は重ねて加算しません。元の設定値は削除しません。',
                      'The linked individual allowance will not be added again. Its original settings are retained.',
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

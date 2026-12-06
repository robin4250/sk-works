import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../international/language_controller.dart';

/// One-time preparation controls. Authorization and every transition are checked
/// again by the server; showing this page alone grants no access.
class PreparedPartnerAdminPage extends StatefulWidget {
  const PreparedPartnerAdminPage({super.key, required this.client});
  final SupabaseClient client;
  @override
  State<PreparedPartnerAdminPage> createState() =>
      _PreparedPartnerAdminPageState();
}

class _PreparedPartnerAdminPageState extends State<PreparedPartnerAdminPage> {
  List<Map<String, dynamic>> _rows = [];
  Set<String> _receiptTests = {};
  bool _busy = true;
  bool _loading = true;
  String? _error;
  String? _settlementResult;
  String tr(String value) => SkoLanguageController.tr(value);

  Future<dynamic> _testCall(String name, [Map<String, dynamic>? params]) async {
    final session = widget.client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログインし直してください。');
    }
    final raw = await widget.client
        .rpc(name, params: params)
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (widget.client.auth.currentSession?.accessToken != session.accessToken ||
        widget.client.auth.currentUser?.id != session.user.id) {
      throw StateError('ログインが切り替わりました。');
    }
    return raw;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<dynamic> _call(Map<String, dynamic> params) async {
    final session = widget.client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('ログインし直してください。');
    }
    final raw = await widget.client
        .rpc('special_partner_registration', params: params)
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (widget.client.auth.currentSession?.accessToken != session.accessToken ||
        widget.client.auth.currentUser?.id != session.user.id) {
      throw StateError('ログインが切り替わりました。');
    }
    return raw;
  }

  Future<void> _load() async {
    try {
      final raw = await _call({'p_action': 'workspace'});
      if (raw is! Map ||
          raw['contract_version'] != 1 ||
          raw['items'] is! List) {
        throw const FormatException();
      }
      final rows = (raw['items'] as List).map((r) {
        if (r is! Map ||
            r['partner_id'] is! String ||
            r['revision'] is! int ||
            r['company_name'] is! String ||
            r['state'] is! String) {
          throw const FormatException();
        }
        return Map<String, dynamic>.from(r);
      }).toList();
      final testStatus = await _testCall('handover_test_status141');
      if (testStatus is! List || testStatus.any((id) => id is! String)) {
        throw const FormatException();
      }
      if (mounted) {
        setState(() {
          _rows = rows;
          _receiptTests = testStatus.cast<String>().toSet();
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = tr('準備状況を確認できません。再読み込みしてください。'));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _loading = false;
        });
      }
    }
  }

  Future<void> _issueTest(Map<String, dynamic> row) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('検証用コードを発行')),
        content: Text(tr('末尾0001だけが使える検証用コードを発行します。本人用コードと会社の管理者は確定しません。')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('確認して進む')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _busy = true);
    try {
      final raw = await _testCall('issue_handover_test141', {
        'p_partner': row['partner_id'],
      });
      if (raw is! Map ||
          raw['code'] is! String ||
          !RegExp(r'^[a-f0-9]{48}$').hasMatch(raw['code'] as String)) {
        throw const FormatException();
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${row['company_name']} / ${tr('検証用コード')}'),
          content: SelectableText(raw['code'] as String),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('閉じる')),
            ),
            FilledButton(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: raw['code'] as String),
                );
              },
              child: Text(tr('コードコピー')),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr('操作を完了できません。検証番号の登録・会社連携・最新の準備状況を確認してください。'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _act(
    Map<String, dynamic> row,
    String action,
    String description,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(row['company_name'] as String),
        content: Text(tr(description)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('確認して進む')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _busy = false);
      return;
    }
    setState(() => _loading = true);
    try {
      if (action == 'finish_handover_test141') {
        await _testCall('finish_handover_test141', {
          'p_partner': row['partner_id'],
        });
      } else {
        await _call({
          'p_action': action,
          'p_partner': row['partner_id'],
          'p_revision': row['revision'],
          'p_values': action == 'offer_test'
              ? {'confirmed_contact': '+817027920001'}
              : <String, dynamic>{},
        });
      }
      await _load();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _loading = false;
          _error = tr('操作を完了できません。検証番号の登録・会社連携・最新の準備状況を確認してください。');
        });
      }
    }
  }

  Future<void> _refreshSettlement(int month) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('給与・支払の下書きを再計算')),
        content: Text(
          SkoLanguageController.trParams(
            '2026年{month}月の対象3社を、保存済みの出勤と登録単価・保険料率で再計算します。承認済み原本は変更せず、送金は行いません。',
            {'month': month},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('下書きを再計算')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _busy = true;
      _error = null;
      _settlementResult = null;
    });
    try {
      final session = widget.client.auth.currentSession;
      if (session == null || session.isExpired) {
        throw StateError('Sign in required');
      }
      final raw = await widget.client
          .rpc(
            'refresh_prepared_partner_settlements75',
            params: {
              'p_month': '2026-${month.toString().padLeft(2, '0')}-01',
              'p_confirmed': true,
            },
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
      if (widget.client.auth.currentSession?.accessToken !=
              session.accessToken ||
          raw is! Map ||
          raw['contract_version'] != 1 ||
          raw['actor_id'] != session.user.id ||
          raw['month'] != '2026-${month.toString().padLeft(2, '0')}' ||
          raw['items'] is! List ||
          (raw['items'] as List).length != 3 ||
          (raw['items'] as List)
                  .whereType<Map>()
                  .map((v) => v['partner_id'])
                  .toSet()
                  .length !=
              3 ||
          (raw['items'] as List)
              .whereType<Map>()
              .map((v) => v['partner_id'])
              .toSet()
              .difference(_rows.map((v) => v['partner_id']).toSet())
              .isNotEmpty) {
        throw const FormatException();
      }
      final lines = (raw['items'] as List)
          .map((row) {
            if (row is! Map ||
                row['company_name'] is! String ||
                row['special_gross_yen'] is! int ||
                row['transfer_yen'] is! int) {
              throw const FormatException();
            }
            return SkoLanguageController.trParams(
              '{company}：別給与 {salary}円／支払下書き {payment}円',
              {
                'company': row['company_name'],
                'salary': row['special_gross_yen'],
                'payment': row['transfer_yen'],
              },
            );
          })
          .join('\n');
      if (mounted) {
        setState(
          () => _settlementResult =
              '${SkoLanguageController.trParams('2026年{month}月の再計算を保存しました。', {'month': month})}\n$lines',
        );
      }
    } on PostgrestException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.code == '42501'
              ? tr('本人確認と給与・支払の管理権限を確認し、もう一度お試しください。')
              : tr('再計算できませんでした。給与・保険・契約設定を確認してください。'),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = tr('結果を確認できません。再読み込みして確認してください。'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    const states = {
      'prepared': '検証用ログインの割り当て待ち',
      'test_offered': 'iPhoneでの受領待ち',
      'testing': '検証中',
      'awaiting_owner': '社長ご本人の受領待ち',
      'claimed': '社長ご本人の受領済み',
      'cancelled': '準備を中止',
      'reserved': '会社の準備待ち',
    };
    return Scaffold(
      appBar: AppBar(title: Text(tr('協力会社の特例登録'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(tr('今回の対象3事業者を準備します。本人確認と会社の受領はご本人が行います。')),
              const SizedBox(height: 12),
              if (_loading) const LinearProgressIndicator(),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_settlementResult != null) Text(_settlementResult!),
              if (_rows.length == 3)
                for (final month in [10, 11])
                  OutlinedButton(
                    onPressed: _busy ? null : () => _refreshSettlement(month),
                    child: Text(
                      SkoLanguageController.trParams(
                        '2026年{month}月の給与・支払下書きを再計算',
                        {'month': month},
                      ),
                    ),
                  ),
              for (final row in _rows)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          row['company_name'] as String,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(tr(states[row['state']] ?? '状態を確認してください。')),
                        const SizedBox(height: 12),
                        if (row['state'] == 'awaiting_owner')
                          OutlinedButton(
                            onPressed: _busy ? null : () => _issueTest(row),
                            child: Text(tr('検証用コードを発行')),
                          ),
                        if (_receiptTests.contains(row['partner_id']))
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _act(
                                    row,
                                    'finish_handover_test141',
                                    '今回の検証用権限と、変更されていない検証用の添付を終了します。本人用コードと元の会社連携・出勤・書類は保持します。',
                                  ),
                            child: Text(tr('今回の検証を終了')),
                          ),
                        if (row['state'] == 'prepared')
                          FilledButton(
                            onPressed: _busy
                                ? null
                                : () => _act(
                                    row,
                                    'offer_test',
                                    '登録済みの検証番号（末尾0001）に、この会社を受け取る権限を割り当てます。社長本人の登録完了にはなりません。',
                                  ),
                            child: Text(tr('末尾0001に検証用の会社を割り当てる')),
                          ),
                        if (row['state'] == 'testing' &&
                            !_receiptTests.contains(row['partner_id']))
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _act(
                                    row,
                                    'disconnect_test',
                                    'すみだとの検証用連携を解除します。出勤や履歴は残します。',
                                  ),
                            child: Text(tr('検証用の連携を解除する')),
                          ),
                        if ((row['state'] == 'testing' ||
                                row['state'] == 'test_offered') &&
                            !_receiptTests.contains(row['partner_id']))
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _act(
                                    row,
                                    'finish_test',
                                    '検証用アカウントの管理権限とログインを終了し、社長ご本人の受領待ちにします。連携中は先に解除してください。',
                                  ),
                            child: Text(tr('検証を終了して本人の受領待ちにする')),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () {
                        setState(() => _busy = true);
                        _load();
                      },
                child: Text(tr('再読み込み')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

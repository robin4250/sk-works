import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';

abstract class LineAttendanceAutomationStore {
  Future<Map<String, dynamic>> load();
  Future<Map<String, dynamic>> setEnabled(String id, bool enabled);
  Future<Map<String, dynamic>> approve(String id, String fingerprint);
}

class LineAttendanceAutomationRepository
    implements LineAttendanceAutomationStore {
  LineAttendanceAutomationRepository(this.client)
    : session = client.auth.currentSession;
  final SupabaseClient client;
  final Session? session;
  static LineAttendanceAutomationRepository? maybeCreate() =>
      SupabaseBackend.isInitialized &&
          SupabaseBackend.client.auth.currentSession != null
      ? LineAttendanceAutomationRepository(SupabaseBackend.client)
      : null;
  Future<Map<String, dynamic>> _call(
    String name,
    Map<String, dynamic> params,
  ) async {
    void check() {
      if (session == null ||
          !identical(session, client.auth.currentSession) ||
          session!.isExpired) {
        throw StateError('Session changed');
      }
    }

    check();
    final raw = await client.rpc(name, params: params);
    check();
    if (raw is! Map || raw['version'] != 1 || raw['automations'] is! List) {
      throw const FormatException('Invalid automation status');
    }
    return Map<String, dynamic>.from(raw);
  }

  @override
  Future<Map<String, dynamic>> load() =>
      _call('line_attendance_automation_workspace141', {});
  @override
  Future<Map<String, dynamic>> setEnabled(String id, bool enabled) => _call(
    'set_line_attendance_automation_enabled141',
    {'p_id': id, 'p_enabled': enabled},
  );
  @override
  Future<Map<String, dynamic>> approve(String id, String fingerprint) => _call(
    'approve_line_attendance_correction141',
    {'p_result': id, 'p_expected_fingerprint': fingerprint},
  );
}

class LineAttendanceAutomationPanel extends StatefulWidget {
  const LineAttendanceAutomationPanel({super.key, this.store});
  final LineAttendanceAutomationStore? store;
  @override
  State<LineAttendanceAutomationPanel> createState() =>
      _LineAttendanceAutomationPanelState();
}

class _LineAttendanceAutomationPanelState
    extends State<LineAttendanceAutomationPanel> {
  late final _store =
      widget.store ?? LineAttendanceAutomationRepository.maybeCreate();
  Map<String, dynamic>? _data;
  bool _busy = true;
  String? _error;
  String tr(String s) => SkoLanguageController.tr(s);
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = _store;
    if (store == null) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    await _run(store.load);
  }

  Future<void> _run(Future<Map<String, dynamic>> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await action();
      if (mounted) {
        setState(() {
          _data = data;
          _busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _data = null;
          _busy = false;
          _error = '稼働状況を確認できません。再読み込みしてください。';
        });
      }
    }
  }

  Future<void> _approve(Map row) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('訂正を確認して反映しますか？')),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('訂正前')),
              Text(row['previous_body']?.toString() ?? ''),
              const Divider(),
              Text(tr('訂正後')),
              Text(row['body']?.toString() ?? ''),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('確認して反映')),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    await _run(
      () => _store!.approve(row['id'] as String, row['fingerprint'] as String),
    );
  }

  Widget _result(Map row) {
    final payload = row['payload'] is Map ? row['payload'] as Map : const {};
    final holds = payload['holds'] is List
        ? payload['holds'] as List
        : const [];
    final missing = payload['dates'] is List
        ? payload['dates'] as List
        : const [];
    final state = switch (row['state']) {
      'published' => '掲載済み',
      'review' => '訂正・内容の確認待ち',
      'ready' => '〆確認済み（投稿前・過去分）',
      _ => '報告・〆待ち',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${row['period']} ${tr(row['kind'] == 'month' ? '月次ノート' : '日次まとめ')}：${tr(state)}',
            ),
            if (missing.isNotEmpty)
              Text('${tr('未報告・未確定の日')}：${missing.join('、')}'),
            if (holds.isNotEmpty)
              Text(
                holds
                    .whereType<Map>()
                    .map((h) => h['reason'])
                    .toSet()
                    .join('\n'),
              ),
            if (row['state'] == 'review' && row['can_confirm'] != true)
              Text(tr('元の報告や掲載内容を確認してください。自動では上書きしません。')),
            if (row['can_confirm'] == true)
              TextButton(
                onPressed: _busy ? null : () => _approve(row),
                child: Text(tr('訂正を確認して反映')),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_store == null) return const SizedBox.shrink();
    if (_busy && _data == null) return const LinearProgressIndicator();
    if (_error != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text(tr(_error!)),
              TextButton(
                onPressed: _busy ? null : _load,
                child: Text(tr('再読み込み')),
              ),
            ],
          ),
        ),
      );
    }
    final automations = (_data?['automations'] as List?) ?? const [];
    if (automations.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(tr('稼働中の自動集計はありません。')),
        ),
      );
    }
    return Column(
      children: [
        for (final raw in automations)
          Builder(
            builder: (context) {
              final a = raw as Map;
              final rows = (a['results'] as List).whereType<Map>().toList();
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        tr(
                          a['enabled'] == true ? '自動集計・投稿：稼働中' : '自動集計・投稿：停止中',
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('${a['source_name']} → ${a['target_name']}'),
                      Text(tr('その1：全員の〆後に日次投稿\nその2：月末後、全日分がそろったら月次ノート')),
                      if (a['last_error'] != null)
                        Text(tr('設定・権限の確認が必要です。現在は投稿を保留しています。')),
                      if (rows.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(tr('LINEの出勤報告を待っています。')),
                        ),
                      for (final row in rows.where((r) => r['kind'] == 'month'))
                        _result(row),
                      for (final row
                          in rows.where((r) => r['kind'] == 'day').take(7))
                        _result(row),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: _busy ? null : _load,
                            child: Text(tr('状態を再読み込み')),
                          ),
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _run(
                                    () => _store.setEnabled(
                                      a['id'] as String,
                                      a['enabled'] != true,
                                    ),
                                  ),
                            child: Text(
                              tr(a['enabled'] == true ? '自動処理を停止' : '自動処理を開始'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

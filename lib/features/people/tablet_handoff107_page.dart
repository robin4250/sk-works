import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'own_form105.dart';
import 'tablet_receipt107_page.dart';

String tabletHandoffCode107() => base64UrlEncode(
  List<int>.generate(32, (_) => Random.secure().nextInt(256)),
).replaceAll('=', '');

String tabletOwnStage107(String? stage) => switch (stage) {
  'awaiting_company_ipad' => '会社のiPadで本サイン待ち',
  'awaiting_trusted_render' => '本サイン済み・保存結果の確認待ち',
  'employee_signed_waiting_other_signers' => '本人の本サイン済み・保証人等の手続き待ち',
  'finally_registered' => '本登録済み',
  'needs_reconfirmation' => '内容が変わりました。書類を再確認してください。',
  'revoked' => '引き継ぎを取り消しました',
  _ => '登録状況を確認してください',
};

class TabletHandoff107Page extends StatefulWidget {
  const TabletHandoff107Page({
    super.key,
    required this.gateway,
    required this.companyId,
    required this.workerId,
    required this.tasks,
    this.handoffId,
  });
  final OwnFormGateway105 gateway;
  final String companyId, workerId;
  final String? handoffId;
  final List<Map<String, dynamic>> tasks;
  @override
  State<TabletHandoff107Page> createState() => _TabletHandoff107PageState();
}

class _TabletHandoff107PageState extends State<TabletHandoff107Page> {
  String? _code, _handoff, _expiry, _error;
  String _stage = '';
  bool _confirmed = false,
      _busy = false,
      _uncertain = false,
      _hasReceipt = false;
  bool Function()? _lease;
  StreamSubscription<Object?>? _auth;
  Map<String, dynamic>? _request;
  @override
  void initState() {
    super.initState();
    _handoff = widget.handoffId;
    if (_handoff != null) _stage = 'awaiting_company_ipad';
    _admit();
  }

  Future<void> _admit() async {
    try {
      _lease = await widget.gateway.captureFormScope105();
      if (_handoff != null) await _action('tablet_own_status');
      _auth = widget.gateway.formAuthChanges105.listen((_) {
        if (_lease?.call() != true && mounted) {
          setState(() {
            _code = null;
            _request = null;
            _confirmed = false;
            _uncertain = false;
            _error = 'ログイン状態が変更されました。画面を閉じてください。';
          });
        }
      });
    } catch (_) {
      if (mounted) setState(() => _error = '本人のログイン状態を確認できません。画面を開き直してください。');
    }
  }

  @override
  void dispose() {
    _auth?.cancel();
    _code = null;
    _request = null;
    super.dispose();
  }

  void _check(Map? result) {
    if (!mounted || _lease?.call() != true) throw StateError('Session changed');
    if (result != null &&
        (result['company_id'] != widget.companyId ||
            result['worker_id'] != widget.workerId)) {
      throw const FormatException('引き継ぎ先を確認できません。');
    }
  }

  Future<void> _create() async {
    if (!_confirmed && !_uncertain) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check(null);
      if (_request == null) {
        final ids = widget.tasks.map((e) => e['version_id']).toList();
        if (ids.isEmpty ||
            ids.length > 20 ||
            ids.any((id) => id is! String) ||
            ids.toSet().length != ids.length ||
            widget.tasks.any((e) => e['stage'] != 'provisionally_signed')) {
          throw const FormatException('仮登録済みの書類を確認してください。');
        }
        _code = tabletHandoffCode107();
        _request = {
          'version_ids': ids,
          'explicit_confirmation': true,
          'code': _code,
        };
      }
      _uncertain = true;
      final reply = await widget.gateway.formRequest105(
        'tablet_create',
        _request!,
      );
      _check(reply);
      if (reply['handoff_id'] is! String ||
          reply['expires_at'] is! String ||
          reply['stage'] != 'awaiting_company_ipad') {
        throw const FormatException('引き継ぎ結果を確認できません。');
      }
      setState(() {
        _handoff = reply['handoff_id'] as String;
        _expiry = reply['expires_at'] as String;
        _stage = reply['stage'] as String;
        _uncertain = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = '引き継ぎ結果を確認できません。入力を変えずにもう一度確認してください。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _action(String action) async {
    if (_handoff == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check(null);
      final result = await widget.gateway.formRequest105(action, {
        'handoff_id': _handoff,
      });
      _check(result);
      if (action == 'tablet_revoke') {
        if (result['revoked'] != true) throw const FormatException();
        setState(() {
          _stage = 'revoked';
          _code = null;
          _request = null;
        });
      } else {
        if (result['stage'] is! String) throw const FormatException();
        setState(() {
          _stage = result['stage'] as String;
          _hasReceipt = result['receipt_id'] is String;
          if (_stage != 'awaiting_company_ipad') _code = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = '状況を確認できません。保存済みとは判断せず、もう一度確認してください。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _expires() {
    final date = DateTime.tryParse(
      _expiry ?? '',
    )?.toUtc().add(const Duration(hours: 9));
    if (date == null) return '';
    return '${date.month}月${date.day}日 ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}（日本時間）まで';
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy && !_uncertain,
    child: Scaffold(
      appBar: AppBar(title: const Text('会社のiPadへ本サインを引き継ぐ')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('仮登録した次の書類を会社のiPadで再確認し、本人がPencilで新しく本サインします。'),
            const Text(
              '会社のiPadで、この書類に必要な保証人などの手続きを準備します。各署名者は、それぞれ本人が個別に内容を確認して署名します。',
            ),
            for (final task in widget.tasks)
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(task['name'] as String? ?? '指定書類'),
              ),
            if (_handoff == null) ...[
              CheckboxListTile(
                value: _confirmed,
                onChanged: _busy || _uncertain
                    ? null
                    : (v) => setState(() => _confirmed = v == true),
                title: const Text('上の保存済み書類を会社のiPadへ引き継ぎ、本人が本サインすることを確認しました。'),
              ),
              FilledButton(
                onPressed: _busy || (!_confirmed && !_uncertain)
                    ? null
                    : _create,
                child: Text(_uncertain ? '引き継ぎの作成結果を確認' : '引き継ぎコードを作成'),
              ),
            ] else ...[
              Text(
                tabletOwnStage107(_stage),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (_code != null && _stage == 'awaiting_company_ipad') ...[
                const Text('会社のiPadでこのコードを受け取ってください。本人のログインを保ったまま進めます。'),
                Center(child: QrImageView(data: _code!, size: 256)),
                SelectableText(_code!, textAlign: TextAlign.center),
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () async {
                          _check(null);
                          await Clipboard.setData(ClipboardData(text: _code!));
                        },
                  icon: const Icon(Icons.copy),
                  label: const Text('コードをコピー'),
                ),
                Text('有効期限：${_expires()}'),
              ],
              if (_hasReceipt)
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => TabletReceipt107Page(
                              companyId: widget.companyId,
                              workerId: widget.workerId,
                              load: () => widget.gateway.formRequest105(
                                'tablet_own_read_receipt',
                                {'handoff_id': _handoff},
                              ),
                              captureScope: widget.gateway.captureFormScope105,
                              authChanges: widget.gateway.formAuthChanges105,
                            ),
                          ),
                        ),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('保存済みの本サイン書類を見る'),
                ),
              OutlinedButton(
                onPressed: _busy ? null : () => _action('tablet_own_status'),
                child: const Text('本登録の状況を確認'),
              ),
              if (_stage == 'awaiting_company_ipad')
                TextButton(
                  onPressed: _busy ? null : () => _action('tablet_revoke'),
                  child: const Text('この引き継ぎを取り消す'),
                ),
            ],
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_busy) const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    ),
  );
}

import 'dart:async';
import '../../widgets/invitation_deadline107.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/language_controller.dart';

String? appReferralReceiptCode76(String text) {
  final matches = RegExp(
    r'[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-4[a-fA-F0-9]{3}-[89abAB][a-fA-F0-9]{3}-[a-fA-F0-9]{12}',
  ).allMatches(text).map((m) => m.group(0)!.toLowerCase()).toSet();
  return matches.length == 1 ? matches.single : null;
}

/// No caller may supply a recipient UID, phone, registration status or points.
class AppReferralReceiptApi76 {
  const AppReferralReceiptApi76(this.client);
  final SupabaseClient client;
  Future<Map<String, dynamic>> call(
    String name, [
    Map<String, dynamic> params = const {},
  ]) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError('Sign in again.');
    }
    var changed = false;
    final subscription = client.auth.onAuthStateChange.listen((event) {
      if (event.session?.user.id != session.user.id ||
          event.session?.accessToken != session.accessToken) {
        changed = true;
      }
    });
    try {
      final raw = await client
          .rpc(name, params: params)
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
      await Future<void>.delayed(Duration.zero);
      if (changed ||
          client.auth.currentSession?.accessToken != session.accessToken ||
          client.auth.currentUser?.id != session.user.id) {
        throw StateError('Session changed.');
      }
      if (raw is! Map ||
          raw['contract_version'] != 1 ||
          raw['actor_id'] != session.user.id) {
        throw const FormatException('Invalid receipt response.');
      }
      return Map<String, dynamic>.from(raw);
    } finally {
      unawaited(subscription.cancel());
    }
  }

  Future<Map<String, dynamic>> load() => call('my_app_referral_receipt76');
  Future<Map<String, dynamic>> preview(String id) =>
      call('app_referral_receipt_context76', {'p_invitation_id': id});
  Future<Map<String, dynamic>> accept(String id, bool sharing) => call(
    'accept_app_referral76',
    {'p_invitation_id': id, 'p_share_progress': sharing},
  );
  Future<Map<String, dynamic>> share(String id, bool enabled) => call(
    'set_app_referral_progress_sharing76',
    {'p_invitation_id': id, 'p_enabled': enabled},
  );
}

/// Inline receiver panel for the existing SKO invitation page, not a new route.
class AppReferralReceiptSection76 extends StatefulWidget {
  const AppReferralReceiptSection76({super.key, required this.client});
  final SupabaseClient client;
  @override
  State<AppReferralReceiptSection76> createState() =>
      _AppReferralReceiptSection76State();
}

class _AppReferralReceiptSection76State
    extends State<AppReferralReceiptSection76> {
  final _code = TextEditingController();
  late final _api = AppReferralReceiptApi76(widget.client);
  StreamSubscription<AuthState>? _auth;
  Map<String, dynamic>? _receipt, _preview;
  bool _busy = false, _sharing = false;
  String? _error;
  int _generation = 0;
  String? _authKey;
  String? _key() {
    final s = widget.client.auth.currentSession;
    return s == null ? null : '${s.user.id}/${s.accessToken}';
  }

  bool get _english => SkoLanguageController.isEnglish;
  String tr(String ja, String en) => _english ? en : ja;
  @override
  void initState() {
    super.initState();
    _authKey = _key();
    _auth = widget.client.auth.onAuthStateChange.listen((_) {
      if (!mounted || _key() == _authKey) return;
      _authKey = _key();
      ++_generation;
      setState(() {
        _receipt = null;
        _preview = null;
        _sharing = false;
        _error = null;
        _busy = false;
        _code.clear();
      });
      _load();
    });
    _load();
  }

  @override
  void dispose() {
    _auth?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<Map<String, dynamic>> Function() action,
    void Function(Map<String, dynamic>) commit,
  ) async {
    if (_busy) return;
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = await action();
      if (mounted && generation == _generation) setState(() => commit(value));
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _receipt = null;
          _preview = null;
          _sharing = false;
          _error = tr(
            '招待を確認できません。招待番号と登録済みの電話番号を確認し、ログインし直してください。',
            'Cannot verify this invitation. Check the invitation number and your verified registration phone, then sign in again.',
          );
        });
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  void _snapshot(Map<String, dynamic> value) {
    final raw = value['receipt'];
    if (raw != null &&
        (raw is! Map ||
            raw['sharing_enabled'] is! bool ||
            raw['sender'] is! String ||
            appReferralReceiptCode76(raw['invitation_id']?.toString() ?? '') ==
                null)) {
      throw const FormatException('Invalid receipt.');
    }
    _receipt = raw == null ? null : Map<String, dynamic>.from(raw as Map);
    _sharing = _receipt?['sharing_enabled'] == true;
    _preview = null;
  }

  void _load() {
    _run(_api.load, _snapshot);
  }

  void _check() {
    final id = appReferralReceiptCode76(_code.text);
    if (id == null) {
      setState(
        () => _error = tr('招待番号を1件だけ入力してください。', 'Enter one invitation number.'),
      );
      return;
    }
    _run(() => _api.preview(id), (value) {
      if (value['invitation_id'] != id ||
          value['sender'] is! String ||
          value['already_received'] is! bool) {
        throw const FormatException('Invalid invitation.');
      }
      _preview = value;
      _sharing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final received = _receipt;
    final preview = _preview;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('受け取ったSKO招待', 'A SKO invitation you received'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                '送られてきた招待番号を確認し、本人の登録情報で受け取れます。進捗共有は初期OFFです。',
                'Verify the invitation number sent to you and receive it using your own verified registration. Progress sharing is off by default.',
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (received == null) ...[
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('referral-receipt-number'),
                controller: _code,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: tr(
                    '案内リンク・SMSを貼り付け',
                    'Paste the invitation link or SMS',
                  ),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {
                  _preview = null;
                  _sharing = false;
                  _error = null;
                }),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _busy ? null : _check,
                child: Text(tr('招待を確認', 'Verify invitation')),
              ),
              if (preview != null) ...[
                const SizedBox(height: 8),
                Text(
                  tr(
                    '招待元：${preview['sender']}',
                    'Invited by: ${preview['sender']}',
                  ),
                ),
                InvitationDeadline107(
                  expiresAt: DateTime.tryParse(
                    preview['expires_at']?.toString() ?? '',
                  ),
                  consumed: preview['already_received'] == true,
                ),
                _consent(),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => _api.accept(
                            preview['invitation_id'] as String,
                            _sharing,
                          ),
                          _snapshot,
                        ),
                  child: Text(tr('この招待を受け取る', 'Receive this invitation')),
                ),
              ],
            ] else ...[
              const SizedBox(height: 12),
              Text(
                tr(
                  '招待元：${received['sender']}',
                  'Invited by: ${received['sender']}',
                ),
              ),
              Text(
                received['sharing_enabled'] == true
                    ? tr('進捗を共有中', 'Progress sharing is on')
                    : tr('進捗は共有していません', 'Progress sharing is off'),
              ),
              _consent(),
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => _api.share(
                          received['invitation_id'] as String,
                          _sharing,
                        ),
                        _snapshot,
                      ),
                child: Text(tr('共有設定を保存', 'Save sharing preference')),
              ),
              if (received['sharing_enabled'] == true)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => _api.share(
                            received['invitation_id'] as String,
                            false,
                          ),
                          _snapshot,
                        ),
                  child: Text(tr('進捗共有を停止', 'Stop sharing progress')),
                ),
            ],
            const SizedBox(height: 8),
            Text(
              tr(
                '共有するのは登録・利用可能・必須初期設定の進み具合だけです。金額や個人情報・書類内容は共有しません。ポイントは発行しません。',
                'Only registration, account readiness and required preparation progress are shared. Amounts, personal data and document contents are excluded. No points are awarded.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _consent() => CheckboxListTile(
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    value: _sharing,
    onChanged: _busy
        ? null
        : (value) => setState(() => _sharing = value == true),
    title: Text(
      tr(
        '招待元に進み具合だけを共有する（いつでも停止可）',
        'Share only my progress with the inviter (you can stop at any time)',
      ),
    ),
  );
}

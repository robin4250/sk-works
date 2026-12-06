import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../international/language_controller.dart';
import 'employee_invitation_resume_repository.dart';
import 'employee_initial_password_rotation_card.dart';

class EmployeeInvitationResumeCard extends StatefulWidget {
  const EmployeeInvitationResumeCard({
    super.key,
    required this.workerId,
    this.gateway,
    this.onLegacyRetired,
    this.onReissued,
  });
  final String workerId;
  final EmployeeInvitationResumeGateway? gateway;
  final Future<void> Function()? onLegacyRetired;
  final VoidCallback? onReissued;
  @override
  State<EmployeeInvitationResumeCard> createState() =>
      _EmployeeInvitationResumeCardState();
}

class _EmployeeInvitationResumeCardState
    extends State<EmployeeInvitationResumeCard> {
  late final EmployeeInvitationResumeGateway? _gateway;
  EmployeeInvitationResume? _value;
  String? _error;
  bool _busy = false;
  String? _eventId;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void initState() {
    super.initState();
    _gateway =
        widget.gateway ?? EmployeeInvitationResumeRepository.maybeCreate();
    _load();
  }

  Future<void> _load() async {
    if (_gateway == null) return;
    setState(() => _busy = true);
    try {
      final value = await _gateway.load(widget.workerId);
      if (mounted) {
        setState(() {
          _value = value;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            '招待状況を取得できません。再作成せず再読み込みしてください。',
            'Invitation status is unavailable. Reload instead of creating another invitation.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _newEventId() {
    final b = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<void> _retireLegacy() async {
    final value = _value;
    if (_busy ||
        value == null ||
        !value.legacyWithoutAuth ||
        _gateway == null ||
        widget.onLegacyRetired == null) {
      return;
    }
    setState(() => _busy = true);
    _eventId ??= _newEventId();
    try {
      await _gateway.retireLegacy(value, _eventId!);
      if (!mounted) return;
      setState(() => _value = null);
      await widget.onLegacyRetired!();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            '旧案内の解除結果を確認できません。再作成せず状態を確認してください。',
            'The old invitation retirement is unconfirmed. Review its status before creating another invitation.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _compose() async {
    if (_busy || _gateway == null) return;
    setState(() => _busy = true);
    try {
      // Always re-read before output. A displayed invitation is not a lasting permit.
      final current = await _gateway.load(widget.workerId);
      if (current == null || !current.canContinue) {
        throw StateError('unavailable');
      }
      if (!mounted) return;
      final opened = await launchUrl(
        Uri(
          scheme: 'sms',
          path: current.phone,
          queryParameters: {'body': current.guideSms},
        ),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) throw StateError('composer');
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            'SMS作成画面を開けませんでした。招待の状態と期限を再確認してください。',
            'The SMS composer could not be opened. Recheck the invitation status and expiry.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy() async {
    if (_busy || _gateway == null) return;
    setState(() => _busy = true);
    try {
      final current = await _gateway.load(widget.workerId);
      if (current == null || !current.canContinue) {
        throw StateError('unavailable');
      }
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: current.guideSms));
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            '案内URLを確認できません。再読み込みしてください。',
            'Invitation links could not be verified. Reload the status.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    if (_gateway == null) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('作成済みの招待を確認・再案内', 'Review or resend an existing invitation'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              tr(
                'このカードは案内URLの再案内です。パスワードの再発行とは別です。SMS作成画面を開くだけでは送信・受信済みになりません。',
                'This card resends the guide URL and is separate from password reissue. Opening the composer does not confirm sending or receipt.',
              ),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null) Text(_error!),
            if (value != null) ...[
              if (value.pending && !value.legacyWithoutAuth)
                EmployeeInitialPasswordRotationCard(
                  key: ValueKey('rotate-${value.invitationId}'),
                  workerId: widget.workerId,
                  invitationId: value.invitationId,
                  onReissued: widget.onReissued,
                ),
              if (value.legacyWithoutAuth && widget.onLegacyRetired != null)
                FilledButton(
                  onPressed: _busy ? null : _retireLegacy,
                  child: Text(
                    tr(
                      '期限切れの旧案内を終了して招待を作成',
                      'Retire the expired old invitation and create a new one',
                    ),
                  ),
                ),
              if (value.pending && value.canContinue)
                Text(
                  tr(
                    '未開始の招待です。最後に発行された初回パスワードを使ってください。古いSMSのパスワードは再発行後には使えません。',
                    'This invitation has not been started. Use the latest first sign-in password; passwords in older SMS messages stop working after reissue.',
                  ),
                ),
              if (!value.pending && value.canContinue)
                Text(
                  tr(
                    '本パスワードは設定済みです。初回パスワードを作り直さず、設定したパスワードで登録を続けてください。',
                    'Your permanent password is already set. Continue registration with that password; do not issue another first password.',
                  ),
                ),
              Text(
                '${value.phone}\n${value.status}\n${value.expiresAt.toLocal()}',
              ),
              if (value.canContinue) ...[
                FilledButton(
                  onPressed: _busy ? null : _compose,
                  child: Text(
                    tr('案内URLのSMSを作成', 'Compose invitation-link SMS'),
                  ),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : _copy,
                  child: Text(tr('案内URLをコピー', 'Copy invitation links')),
                ),
              ],
              if (!value.pending && !value.canContinue)
                Text(
                  tr(
                    '使用済み・申請済み・取消済みの招待は、この画面で再発行しません。設定済みの本パスワードと登録状態を管理者に確認してください。',
                    'Used, submitted or cancelled invitations are not reissued here. Check the permanent password and registration status with your administrator.',
                  ),
                ),
            ],
            TextButton(
              onPressed: _busy ? null : _load,
              child: Text(tr('再読み込み', 'Reload')),
            ),
          ],
        ),
      ),
    );
  }
}

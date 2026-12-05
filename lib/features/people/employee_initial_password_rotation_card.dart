import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../international/language_controller.dart';
import 'employee_initial_password_rotation_repository.dart';

class EmployeeInitialPasswordRotationCard extends StatefulWidget {
  const EmployeeInitialPasswordRotationCard({
    super.key,
    required this.workerId,
    required this.invitationId,
    this.gateway,
    this.onReissued,
  });
  final String workerId, invitationId;
  final EmployeeInitialPasswordRotationGateway? gateway;
  final VoidCallback? onReissued;
  @override
  State<EmployeeInitialPasswordRotationCard> createState() =>
      _EmployeeInitialPasswordRotationCardState();
}

class _EmployeeInitialPasswordRotationCardState
    extends State<EmployeeInitialPasswordRotationCard> {
  late final EmployeeInitialPasswordRotationGateway? gateway;
  bool busy = false, eligible = false, needsInspection = false;
  String? operationId, message;
  EmployeeInitialPasswordRotationResult? result;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  String stateLabel(String state) => switch (state) {
    'applied' => tr('再発行済み', 'Reissued'),
    'reserved' => tr('再発行準備済み', 'Reserved'),
    'processing' => tr('結果確認待ち', 'Awaiting confirmation'),
    'superseded' => tr('新しい手続きに変更済み', 'Superseded'),
    'expired' => tr('再発行処理の期限切れ', 'Reissue operation expired'),
    _ => tr('未確認', 'Unconfirmed'),
  };
  @override
  void initState() {
    super.initState();
    gateway =
        widget.gateway ??
        EmployeeInitialPasswordRotationRepository.maybeCreate();
    load();
  }

  Future<void> load() async {
    if (gateway == null) return;
    setState(() => busy = true);
    try {
      final value = await gateway!.eligible(
        widget.workerId,
        widget.invitationId,
      );
      if (mounted) setState(() => eligible = value);
    } catch (_) {
      if (mounted) {
        setState(
          () => message = tr(
            '再発行の可否を確認できません。既存の案内はそのまま使えます。',
            'Reissue availability could not be verified. Existing invitations remain unchanged.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String newId() {
    final b = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<void> reissue() async {
    if (busy || !eligible || needsInspection || gateway == null) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          tr('新しい初回PWで再発行', 'Reissue with a new first sign-in password'),
        ),
        content: Text(
          tr(
            '未開始の招待だけが対象です。古い初回パスワードは使えなくなります。本パスワード設定後は変更しません。SMSはまだ送信しません。',
            'Only unstarted invitations are eligible. The old first sign-in password will stop working. An existing personal password will never be replaced. No SMS is sent yet.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('キャンセル', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('再発行する', 'Reissue')),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    setState(() {
      busy = true;
      operationId = newId();
      result = null;
      message = null;
      needsInspection = true;
    });
    try {
      final value = await gateway!.reissue(
        widget.workerId,
        widget.invitationId,
        operationId!,
      );
      if (mounted && value.canCompose) widget.onReissued?.call();
      if (mounted) {
        setState(() {
          result = value;
          needsInspection = !value.canCompose;
          message = value.canCompose
              ? tr(
                  '新しい初回パスワードを作成しました。SMSは未送信です。',
                  'A new first sign-in password was created. No SMS has been sent.',
                )
              : tr(
                  '結果は未確認です。再実行せず状態を確認してください。',
                  'The result is unconfirmed. Check its status before another explicit reissue.',
                );
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = tr(
            '結果は未確認です。自動で再発行せず、状態を確認してください。',
            'The result is unconfirmed. Check its status; it will not be reissued automatically.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> inspect() async {
    if (busy || operationId == null || gateway == null) return;
    setState(() => busy = true);
    try {
      final value = await gateway!.inspect(
        widget.workerId,
        widget.invitationId,
        operationId!,
      );
      final allowed = await gateway!.eligible(
        widget.workerId,
        widget.invitationId,
      );
      if (mounted) {
        setState(() {
          eligible = allowed;
          needsInspection = false;
          message = tr(
            '状態：${stateLabel(value.state)}。初回パスワードは保存されていません。必要な場合だけ新しく再発行してください。',
            'Status: ${stateLabel(value.state)}. First sign-in passwords are not stored. Explicitly reissue again only if needed.',
          );
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = tr(
            '状態を確認できません。管理者へ確認してください。',
            'Status could not be verified. Contact your administrator.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> compose() async {
    final current = result;
    if (busy || current == null || !current.canCompose || gateway == null) {
      return;
    }
    setState(() => busy = true);
    try {
      final state = await gateway!.inspect(
        widget.workerId,
        widget.invitationId,
        current.operationId,
      );
      if (state.state != 'applied' ||
          !await gateway!.eligible(widget.workerId, widget.invitationId)) {
        throw StateError('changed');
      }
      if (!await launchUrl(
        Uri(
          scheme: 'sms',
          path: current.phone,
          queryParameters: {'body': current.sms},
        ),
        mode: LaunchMode.externalApplication,
      )) {
        throw StateError('composer');
      }
      if (mounted) {
        setState(
          () => message = tr(
            'SMS作成画面を開きました。送信・受信は未確認です。',
            'The SMS composer was opened. Sending and receipt are not confirmed.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = tr(
            '招待状態かSMS作成画面を確認できませんでした。',
            'The invitation state or SMS composer could not be verified.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr('初回パスワードの再発行', 'Reissue a first sign-in password'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            tr(
              '案内URLの再送とは別です。本パスワード設定済み・申請済みの方は対象外です。',
              'This is separate from resending a guide URL. People who set a personal password or submitted their profile are ineligible.',
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          if (message != null) Text(message!),
          if (!eligible && !busy)
            Text(
              tr(
                'この招待は安全に再発行できる状態ではないか、再発行機能が未有効です。',
                'This invitation is ineligible, or reissue has not been enabled.',
              ),
            ),
          if (result?.canCompose == true) ...[
            SelectableText(result!.temporaryPassword!),
            TextButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      await Clipboard.setData(
                        ClipboardData(text: result!.temporaryPassword!),
                      );
                    },
              icon: const Icon(Icons.copy),
              label: Text(tr('初回パスワードをコピー', 'Copy first sign-in password')),
            ),
            OutlinedButton(
              onPressed: busy ? null : compose,
              child: Text(
                tr('新しい初回PWのSMSを作成', 'Compose SMS with the new first password'),
              ),
            ),
          ],
          if (needsInspection)
            OutlinedButton(
              onPressed: busy ? null : inspect,
              child: Text(tr('再発行の状態を確認', 'Check reissue status')),
            ),
          FilledButton(
            onPressed: busy || !eligible || needsInspection ? null : reissue,
            child: Text(
              tr('新しい初回PWで再発行', 'Reissue with a new first sign-in password'),
            ),
          ),
        ],
      ),
    ),
  );
}

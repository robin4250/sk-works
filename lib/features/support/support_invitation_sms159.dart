import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../international/language_controller.dart';
import '../../international/countries/jp/japan_phone_rules.dart';
import '../referrals/app_installation_invitation.dart';

/// Registration is an ordinary SKO company invitation; support access still
/// requires an independent claim, separate credentials and issuer approval.
class SupportNewMainInvitation159 {
  SupportNewMainInvitation159._(this.code, this.guide);
  final String code;
  final Uri guide;
  factory SupportNewMainInvitation159.parse(Object? raw, String expectedPhone) {
    if (raw is! Map ||
        raw['id'] is! String ||
        raw['code'] is! String ||
        !RegExp(r'^[a-f0-9]{48}$').hasMatch(raw['code']) ||
        raw['phone'] is! String ||
        JapanPhoneRules.normalize(raw['phone']) !=
            JapanPhoneRules.normalize(expectedPhone)) {
      throw const FormatException('Invalid main registration invitation');
    }
    final guide = skoInvitationGuideLink(raw['id']);
    if (guide == null) {
      throw const FormatException('Invalid registration guide');
    }
    return SupportNewMainInvitation159._(raw['code'], guide);
  }
  String message(String supportDraft, {bool english = false}) =>
      '${skoInitialCodeMessage131(code, guide.toString(), english: english)}\n\n'
      '${english ? "After registering your own company, reopen this support invitation:" : "ご自身の会社の登録後、以下のサポート招待を開き直してください。"}\n'
      '$supportDraft';
}

class SupportInvitationSmsDialog159 extends StatefulWidget {
  const SupportInvitationSmsDialog159({
    super.key,
    required this.draft,
    required this.isCurrent,
    required this.prepare,
  });
  final String draft;
  final bool Function() isCurrent;
  final Future<Object?> Function(String name, String phone) prepare;
  @override
  State<SupportInvitationSmsDialog159> createState() =>
      _SupportInvitationSmsDialog159State();
}

class _SupportInvitationSmsDialog159State
    extends State<SupportInvitationSmsDialog159> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _newMain = false, _busy = false;
  SupportNewMainInvitation159? _issued;
  String? _error;
  String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    if (_busy || !widget.isCurrent()) return;
    if (_name.text.trim().isEmpty ||
        !JapanPhoneRules.isSupportedMobile(_phone.text)) {
      setState(
        () => _error = t(
          '相手の氏名と携帯電話番号を入力してください。',
          'Enter the recipient name and mobile number.',
        ),
      );
      return;
    }
    final phone = _phone.text;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final raw = await widget.prepare(_name.text.trim(), phone);
      if (!mounted || !widget.isCurrent()) return;
      final issued = SupportNewMainInvitation159.parse(raw, phone);
      setState(() => _issued = issued);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            '会社登録の案内を作成できませんでした。再読み込みして確認してください。',
            'Could not prepare company registration. Reload and try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = !_newMain || _issued != null;
    final body = _newMain && _issued != null
        ? _issued!.message(
            widget.draft,
            english: SkoLanguageController.isEnglish,
          )
        : widget.draft;
    return AlertDialog(
      title: Text(t('SMSの案内文', 'SMS invitation draft')),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RadioGroup<bool>(
                groupValue: _newMain,
                onChanged: (value) {
                  if (!_busy && value != null) setState(() => _newMain = value);
                },
                child: Column(
                  children: [
                    RadioListTile<bool>(
                      value: false,
                      enabled: !_busy,
                      title: Text(
                        t('SKOに登録済みの方', 'Already registered with SKO'),
                      ),
                    ),
                    RadioListTile<bool>(
                      value: true,
                      enabled: !_busy,
                      title: Text(
                        t(
                          'SKO未登録の方（自分の会社を新規登録）',
                          'New to SKO (register their own company)',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_newMain) ...[
                Text(
                  t(
                    '従業員登録ではなく、相手ご自身の会社の登録案内を作成します。サブIDの利用には別途、会社の承認が必要です。',
                    'This registers the recipient’s own company, not an employee. Sub-ID access requires separate company approval.',
                  ),
                ),
                TextField(
                  controller: _name,
                  enabled: !_busy && _issued == null,
                  decoration: InputDecoration(
                    labelText: t('招待する相手の氏名', 'Recipient name'),
                  ),
                ),
                TextField(
                  controller: _phone,
                  enabled: !_busy && _issued == null,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: t('招待する相手の携帯電話番号', 'Recipient mobile number'),
                  ),
                ),
                if (_issued == null)
                  FilledButton(
                    onPressed: _busy ? null : _prepare,
                    child: Text(
                      t(
                        '会社登録コード付きの案内を作成',
                        'Prepare invitation with registration code',
                      ),
                    ),
                  ),
              ],
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (ready) ...[
                const SizedBox(height: 12),
                SelectableText(body),
                const SizedBox(height: 12),
                Text(
                  t(
                    '相手と電話番号を確認してください。ここでは送信されません。',
                    'Check the recipient and number. This screen does not send the SMS.',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(t('閉じる', 'Close')),
        ),
        FilledButton(
          onPressed: !ready || _busy
              ? null
              : () async {
                  if (!widget.isCurrent()) return;
                  await Clipboard.setData(ClipboardData(text: body));
                  if (context.mounted) Navigator.pop(context);
                },
          child: Text(t('案内文をコピー', 'Copy invitation')),
        ),
      ],
    );
  }
}

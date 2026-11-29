import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../international/countries/jp/japan_phone_rules.dart';
import '../../international/language_controller.dart';

Uri registrationAdviceSmsUri77(String phone, String message) {
  if (!JapanPhoneRules.isSupportedMobile(phone) || message.trim().isEmpty) {
    throw const FormatException('登録された携帯電話番号と案内文を確認してください。');
  }
  final recipient = JapanPhoneRules.normalize(phone);
  return Uri.parse(
    'sms:$recipient?body=${Uri.encodeComponent(message.trim())}',
  );
}

/// Preview only, then opens an OS draft. No server SMS or invitation mutation.
Future<bool> showRegistrationAdviceSms77(
  BuildContext context, {
  required String name,
  required String phone,
  required String message,
  required Future<void> Function() beforeCompose,
  Future<bool> Function(Uri)? compose,
}) async {
  final uri = registrationAdviceSmsUri77(phone, message);
  final english = SkoLanguageController.isEnglish;
  String tr(String ja, String en) => english ? en : ja;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('サポートSMSの内容確認', 'Review support SMS')),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$name\n$phone'),
            const SizedBox(height: 16),
            SelectableText(message),
            const SizedBox(height: 12),
            Text(
              tr(
                'この画面では送信しません。SMS作成画面で内容を編集・確認して送信してください。',
                'This screen does not send a message. Edit and review it in your SMS app before sending.',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(tr('戻る', 'Back')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(tr('SMS作成画面を開く', 'Open SMS draft')),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  await beforeCompose();
  if (!context.mounted) return false;
  final opened = await (compose ?? launchUrl)(uri);
  if (!opened) throw StateError('SMS作成画面を開けませんでした。携帯電話のSMSアプリをご確認ください。');
  return true;
}

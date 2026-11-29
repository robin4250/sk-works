import '../../international/language_switcher.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../international/language_controller.dart';

class EmployeeInviteCredentials {
  const EmployeeInviteCredentials({
    required this.phone,
    required this.password,
    this.inviteId,
  });

  final String phone;
  final String password;
  final String? inviteId;
}

class EmployeeInviteScannerPage extends StatefulWidget {
  const EmployeeInviteScannerPage({super.key});

  @override
  State<EmployeeInviteScannerPage> createState() =>
      _EmployeeInviteScannerPageState();
}

class _EmployeeInviteScannerPageState extends State<EmployeeInviteScannerPage> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _handled = false;
  String? _message;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;

      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map ||
            decoded['type']?.toString() != 'sko_employee_invite') {
          throw const FormatException('not SKO invite');
        }
        final phone = decoded['phone']?.toString() ?? '';
        final password = decoded['password']?.toString() ?? '';
        if (phone.isEmpty || password.isEmpty) {
          throw const FormatException('missing credential');
        }

        _handled = true;
        Navigator.of(context).pop(
          EmployeeInviteCredentials(
            phone: phone,
            password: password,
            inviteId: decoded['inviteId'] is String
                ? decoded['inviteId'] as String
                : null,
          ),
        );
        return;
      } catch (_) {
        setState(() {
          _message = SkoLanguageController.tr('SKO従業員登録用のQRコードではありません。');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),
        title: Text(SkoLanguageController.tr('従業員登録QRを読み取る')),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr('この画面の使い方'),
            icon: const Icon(Icons.help_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(SkoLanguageController.tr('従業員登録QRを読み取る')),
                content: Text(
                  SkoLanguageController.tr(
                    'SKO利用者が表示した従業員登録QRコードをカメラで読み取ると、初期ログイン情報が自動入力されます。',
                  ),
                ),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(SkoLanguageController.tr('閉じる')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    SkoLanguageController.tr(
                      'SKOを利用している人が表示した従業員登録QRコードを枠内に映してください。',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      SkoLanguageController.tr(_message!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

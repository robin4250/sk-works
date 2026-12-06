import 'package:flutter/material.dart';
import '../../international/language_controller.dart';

class SupportAliasDialog144 extends StatefulWidget {
  const SupportAliasDialog144({
    super.key,
    required this.issuedName,
    required this.alias,
    required this.onSave,
  });
  final String issuedName;
  final String? alias;
  final Future<void> Function(String) onSave;
  @override
  State<SupportAliasDialog144> createState() => _SupportAliasDialog144State();
}

class _SupportAliasDialog144State extends State<SupportAliasDialog144> {
  late final _controller = TextEditingController(text: widget.alias ?? '');
  bool _busy = false;
  String? _error;
  String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(_controller.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = t(
            '保存できませんでした。一覧を更新してからやり直してください。',
            'Could not save. Reload the list and try again.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      scrollable: true,
      title: Text(t('自分用の表示名', 'Your display name')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${t('発行元の名前', 'Issuer name')}: ${widget.issuedName}'),
          const SizedBox(height: 12),
          Text(
            t(
              'この表示名は自分にだけ表示されます。相手の名前・権限・パスワードは変わりません。空欄で発行元の名前に戻ります。',
              'This name is shown only to you. It does not change the issuer name, permissions or credentials. Leave blank to use the issuer name.',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            enabled: !_busy,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: t('表示名', 'Display name'),
              hintText: t('例：田中先生、税理士さん', 'e.g. Mr. Tanaka, Accountant'),
            ),
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: Text(t('キャンセル', 'Cancel')),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(t('保存', 'Save')),
        ),
      ],
    ),
  );
}

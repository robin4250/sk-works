import 'package:flutter/material.dart';

import '../../international/language_controller.dart';

/// Document-only contact. This flow has no company directory writer.
Future<Map<String, String>?> enterDocumentCompany115(
  BuildContext context, {
  required VoidCallback requireScope,
}) async {
  requireScope();
  return Navigator.of(context).push<Map<String, String>>(
    MaterialPageRoute(
      builder: (_) =>
          DocumentCreationNewCompanyPage115(requireScope: requireScope),
    ),
  );
}

class DocumentCreationNewCompanyPage115 extends StatefulWidget {
  const DocumentCreationNewCompanyPage115({
    super.key,
    required this.requireScope,
  });
  final VoidCallback requireScope;
  @override
  State<DocumentCreationNewCompanyPage115> createState() =>
      _NewCompanyState115();
}

class _NewCompanyState115 extends State<DocumentCreationNewCompanyPage115> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _address = TextEditingController(),
      _representative = TextEditingController();
  bool _busy = false;
  String? _error;
  String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _representative.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      widget.requireScope();
      Navigator.of(context).pop(<String, String>{
        'name': _name.text.trim(),
        'address': _address.text.trim(),
        'representative_name': _representative.text.trim(),
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = t(
            '権限・ログイン状態が変わりました。戻って開き直してください。',
            'Access or sign-in changed. Go back and reopen this page.',
          );
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: Text(t('新規会社を手入力', 'Enter a new company'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  t(
                    'この書類だけの相手先情報です。会社登録は行わず、印刷・PDF保存に使用します。',
                    'Use these details only for this document and its printed or saved PDF. No company is registered.',
                  ),
                ),
                const SizedBox(height: 16),
                for (final entry in [
                  (_name, t('会社名', 'Company name'), 200, true),
                  (_address, t('住所', 'Address'), 240, true),
                  (_representative, t('代表者名', 'Representative name'), 80, true),
                ]) ...[
                  TextFormField(
                    controller: entry.$1,
                    enabled: !_busy,
                    maxLength: entry.$3,
                    decoration: InputDecoration(
                      labelText: entry.$2,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => entry.$4 && (v?.trim().isEmpty ?? true)
                        ? t(
                            '${entry.$2}を入力してください。',
                            'Enter ${entry.$2.toLowerCase()}.',
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(t('書類作成へ', 'Continue to document')),
                ),
                if (_busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

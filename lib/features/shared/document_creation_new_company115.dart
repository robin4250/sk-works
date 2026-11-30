import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import '../companies/trade_company_repository.dart';

/// Uses the normal company directory writer; never sends an invitation or
/// changes another company's identity, contract, access, or financial records.
Future<String?> enterDocumentCompany115(
  BuildContext context, {
  required String companyId,
  required bool acceptance,
  required VoidCallback requireScope,
}) async {
  requireScope();
  final repository = TradeCompanyRepository.maybeCreate(companyId: companyId);
  if (repository == null) throw StateError('Sign in to SKO.');
  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => DocumentCreationNewCompanyPage115(
        requireScope: requireScope,
        save: (name, address, representative) async {
          requireScope();
          final records = await repository.loadAll();
          requireScope();
          final role = acceptance ? 'customer' : 'subcontractor';
          final existing = records.where((r) => r.name.trim() == name).toList();
          if (existing.isNotEmpty) {
            // Reuse an eligible contact; don't create duplicates or silently
            // change an existing contact's trade role.
            final eligible = existing.where(
              (r) => r.tradeRole == role || r.tradeRole == 'both',
            );
            if (eligible.length != 1) { throw StateError('Existing company role'); }
            return eligible.single.id;
          }
          if (!repository.cardCanEdit) throw StateError('Company edit access');
          final id = await repository.saveCompany(
            name: name,
            tradeRole: role,
            address: address,
            representativeName: representative,
          );
          requireScope();
          return id;
        },
      ),
    ),
  );
}

class DocumentCreationNewCompanyPage115 extends StatefulWidget {
  const DocumentCreationNewCompanyPage115({
    super.key,
    required this.save,
    required this.requireScope,
  });
  final Future<String> Function(
    String name,
    String address,
    String representative,
  )
  save;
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
  bool _busy = false, _attempted = false;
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
    if (_busy || _attempted || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _attempted = true;
    });
    try {
      widget.requireScope();
      final id = await widget.save(
        _name.text.trim(),
        _address.text.trim(),
        _representative.text.trim(),
      );
      widget.requireScope();
      if (id.isEmpty) throw StateError('Unverified company');
      if (mounted) Navigator.of(context).pop(id);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            '会社の保存・区分・権限を確認できません。戻って会社一覧を開き直し、登録結果を確認してください。',
            'The company save, role or access could not be verified. Go back and reopen the company list to check the result.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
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
                    '連携会社に保存して、書類の入力へ進みます。',
                    'Save to the company directory and continue to document details.',
                  ),
                ),
                const SizedBox(height: 16),
                for (final entry in [
                  (_name, t('会社名', 'Company name'), 200, true),
                  (_address, t('住所', 'Address'), 240, true),
                  (
                    _representative,
                    t('代表者名', 'Representative name'),
                    80,
                    true,
                  ),
                ]) ...[
                  TextFormField(
                    controller: entry.$1,
                    enabled: !_busy && !_attempted,
                    maxLength: entry.$3,
                    decoration: InputDecoration(
                      labelText: entry.$2,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => entry.$4 && (v?.trim().isEmpty ?? true)
                        ? t('${entry.$2}を入力してください。', 'Enter ${entry.$2.toLowerCase()}.')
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
                  onPressed: _busy || _attempted ? null : _save,
                  child: Text(t('保存して書類作成へ', 'Save and create document')),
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

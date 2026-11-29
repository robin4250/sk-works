import '../../branding/company_logo_text113.dart';
import 'dart:convert';

import 'package:flutter/material.dart';

/// An explicit allowlist of input slots. Text outside this policy remains the
/// immutable warehouse document, even if it is represented by a text element.
class RequiredFieldPolicy105 {
  RequiredFieldPolicy105(List<Map<String, dynamic>> layout, Map? current)
    : slots = [
        for (final e in layout)
          if (e['kind'] == 'text' &&
              !RegExp(
                r'^(guarantor|guardian|employee|system)\.|^company\.(signature|seal)$',
              ).hasMatch(e['field']?.toString() ?? ''))
            Map<String, dynamic>.from(e),
      ] {
    final ids = slots.map((e) => e['id']).toSet();
    if (ids.length != slots.length ||
        ids.any((id) => id is! String || id.isEmpty)) {
      throw const FormatException('入力欄の識別情報が不正です。');
    }
    final fields = current?['fields'];
    if (fields != null && (fields is! List || fields.any((f) => f is! Map))) {
      throw const FormatException('保存済みの入力欄を確認できません。');
    }
    if (fields is List) {
      for (final f in fields.cast<Map>()) {
        final key = f['key'];
        if (key is! String || !ids.contains(key) || selected.containsKey(key)) {
          throw const FormatException('保存済みの入力欄と書式が一致しません。');
        }
        selected[key] = Map<String, dynamic>.from(f);
      }
    }
    final roles = current?['signer_roles'];
    if (roles is List) {
      signerRoles
        ..clear()
        ..addAll(roles.whereType<String>());
    }
    signerRoles.add('employee');
    guardianIdRequired = current?['guardian_id_required'] == true;
    _guardianChoiceKnown = roles is List && roles.contains('guardian');
    reviewed = current?['reviewed'] == true;
  }

  final List<Map<String, dynamic>> slots;
  final Map<String, Map<String, dynamic>> selected = {};
  bool reviewed = false;
  bool guardianIdRequired = false;
  bool _guardianChoiceKnown = false;
  final Set<String> signerRoles = {'employee'};
  static const roleLabels = <String, String>{
    'employee': '従業員本人',
    'guarantor': '保証人',
    'guardian': '親権者等',
    'company': '会社の発行者',
  };

  void setSignerRole(String role, bool enabled) {
    if (role == 'employee') return;
    if (enabled) {
      signerRoles.add(role);
      if (role == 'guardian' && !_guardianChoiceKnown) {
        guardianIdRequired = true;
      }
    } else {
      signerRoles.remove(role);
    }
    reviewed = false;
  }

  void setGuardianIdRequired(bool value) {
    guardianIdRequired = value;
    _guardianChoiceKnown = true;
    reviewed = false;
  }

  static const sources = <String, String>{
    'worker.name': '本人の氏名',
    'worker.kana': '本人の氏名カナ',
    'worker.address': '本人の住所',
    'worker.phone': '本人の電話番号',
    'worker.email': '本人のメール',
    'worker.department': '本人の所属',
    'worker.hire_date': '本人の入社日',
    'worker.birth_date': '本人の生年月日',
    'worker.blood_type': '本人の血液型',
    'company.name': '会社名',
    'company.address': '会社住所',
    'company.phone': '会社電話番号',
    'company.postal_code': '会社郵便番号',
    'company.fax': '会社FAX番号',
    'company.representative_name': '会社代表者名',
  };

  bool isCompanySlot(Map<String, dynamic> slot) =>
      slot['field']?.toString().startsWith('company.') == true;

  Map<String, dynamic> initialField(Map<String, dynamic> slot) {
    final mapped = slot['field']?.toString();
    final id = slot['id']?.toString() ?? '';
    final hiring = id.startsWith('original09-');
    final sex = id == 'original07-sex';
    final companyOwned = isCompanySlot(slot) || hiring;
    return {
      'key': slot['id'],
      'label': sources[mapped] ?? '入力欄 ${slots.indexOf(slot) + 1}',
      'owner': companyOwned ? 'company' : 'employee',
      'kind': sex
          ? 'choice'
          : mapped == 'worker.hire_date'
          ? 'date'
          : 'text',
      if (sex) 'options': ['男', '女'],
      'required': false,
      if (sources.containsKey(mapped)) 'autofill_source': mapped,
      if (companyOwned && !sources.containsKey(mapped))
        'company_value': slot['text']?.toString() ?? '',
    };
  }

  void toggle(Map<String, dynamic> slot, bool enabled) {
    final key = slot['id'] as String;
    if (enabled) {
      selected[key] = initialField(slot);
    } else {
      selected.remove(key);
    }
    reviewed = false;
  }

  void change(Map<String, dynamic> field, String key, Object? value) {
    if (value == null) {
      field.remove(key);
    } else {
      field[key] = value;
    }
    if (key == 'owner' &&
        value == 'company' &&
        field['autofill_source'] == null) {
      field['company_value'] ??= '';
    }
    if (key == 'owner' && value == 'employee') {
      field.remove('company_value');
      if (field['autofill_source']?.toString().startsWith('company.') == true) {
        field.remove('autofill_source');
      }
    }
    if (key == 'kind' && value != 'choice') field.remove('options');
    if (key == 'autofill_source' && value != null) {
      field.remove('company_value');
      if (value.toString().startsWith('company.')) field['owner'] = 'company';
    }
    reviewed = false;
  }

  String? validate() {
    if (slots.any((slot) => slot['id'].toString().startsWith('original02-'))) {
      return '正式な就業規則本文が未連携のため、この参考書式は必要書類に指定できません。';
    }
    if (!signerRoles.contains('employee') ||
        signerRoles.any((role) => !roleLabels.containsKey(role))) {
      return '必要な署名者を確認してください。';
    }
    for (final slot in slots) {
      final f = selected[slot['id']];
      if (f == null) continue;
      if (f['label'] is! String || (f['label'] as String).trim().isEmpty) {
        return '選択した入力欄の項目名を入力してください。';
      }
      if (!{'company', 'employee'}.contains(f['owner']) ||
          !{'text', 'date', 'money', 'choice'}.contains(f['kind']) ||
          f['required'] is! bool) {
        return '入力欄の設定を確認してください。';
      }
      if ((isCompanySlot(slot) ||
              f['autofill_source']?.toString().startsWith('company.') ==
                  true) &&
          f['owner'] != 'company') {
        return '会社情報の欄は会社が設定する欄にしてください。';
      }
      final source = f['autofill_source'];
      if (source != null && !sources.containsKey(source)) {
        return '自動入力元を選び直してください。';
      }
      if (f['kind'] == 'choice') {
        final options = f['options'];
        if (options is! List ||
            options.isEmpty ||
            options.length > 100 ||
            options.any((e) => e is! String || e.trim().isEmpty) ||
            options.toSet().length != options.length) {
          return '選択肢を重複させず、1行に1つ入力してください。';
        }
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'reviewed': reviewed,
    'signer_roles': [
      for (final role in roleLabels.keys)
        if (signerRoles.contains(role)) role,
    ],
    'guarantor_id_required': signerRoles.contains('guarantor'),
    'guardian_id_required':
        signerRoles.contains('guardian') && guardianIdRequired,
    'fields': [
      for (final slot in slots)
        if (selected[slot['id']] case final value?)
          jsonDecode(jsonEncode(value)),
    ],
  };
}

class FieldPolicyEditor105 extends StatefulWidget {
  const FieldPolicyEditor105({
    super.key,
    required this.name,
    required this.version,
    required this.layout,
    this.currentPolicy,
  });
  final String name;
  final int version;
  final List<Map<String, dynamic>> layout;
  final Map? currentPolicy;

  @override
  State<FieldPolicyEditor105> createState() => _FieldPolicyEditor105State();
}

class _FieldPolicyEditor105State extends State<FieldPolicyEditor105> {
  late final RequiredFieldPolicy105 policy;
  String? error;

  @override
  void initState() {
    super.initState();
    policy = RequiredFieldPolicy105(widget.layout, widget.currentPolicy);
  }

  void update(Map<String, dynamic> field, String key, Object? value) =>
      setState(() {
        policy.change(field, key, value);
        error = null;
      });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const CompanyLogoText113('書式の入力欄を設定')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        CompanyLogoText113(
          '${widget.name} 第${widget.version}版',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const CompanyLogoText113(
          '入力に使う欄だけを選択してください。選択しない本文は書式のまま保持します。会社が決める契約条件は「会社が設定」を選びます。',
        ),
        if (policy.slots.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: CompanyLogoText113('この書式に入力欄はありません。必要な場合は倉庫で入力欄を追加した版を保存してください。'),
          ),
        for (final slot in policy.slots) _slot(slot),
        const SizedBox(height: 16),
        CompanyLogoText113('この書類に必要な署名者', style: Theme.of(context).textTheme.titleMedium),
        for (final role in RequiredFieldPolicy105.roleLabels.entries)
          CheckboxListTile(
            key: ValueKey('policy-signer105-${role.key}'),
            contentPadding: EdgeInsets.zero,
            title: CompanyLogoText113(role.value),
            value: policy.signerRoles.contains(role.key),
            onChanged: role.key == 'employee'
                ? null
                : (v) =>
                      setState(() => policy.setSignerRole(role.key, v == true)),
          ),
        if (policy.signerRoles.contains('guarantor'))
          const CompanyLogoText113('保証人は本人の署名と身分証の登録が必要です。従業員の署名とは別に確認します。'),
        if (policy.signerRoles.contains('guardian'))
          CheckboxListTile(
            key: const ValueKey('policy-guardian-id110'),
            contentPadding: EdgeInsets.zero,
            value: policy.guardianIdRequired,
            title: const CompanyLogoText113('親権者等の身分証を必須にする'),
            subtitle: const CompanyLogoText113('対象書類の原本で求める添付を確認して設定してください。'),
            onChanged: (value) =>
                setState(() => policy.setGuardianIdRequired(value == true)),
          ),
        CheckboxListTile(
          key: const ValueKey('policy-reviewed105'),
          contentPadding: EdgeInsets.zero,
          title: const CompanyLogoText113('入力欄・編集者・会社の設定値を確認しました'),
          subtitle: const CompanyLogoText113(
            '確認済みにすると会社の必要書類を確定できます。未確認のまま保存した書式は、従業員の署名対象になりません。',
          ),
          value: policy.reviewed,
          onChanged: (value) => setState(() {
            error = policy.validate();
            policy.reviewed = error == null && value == true;
          }),
        ),
        if (error != null)
          CompanyLogoText113(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        FilledButton(
          onPressed: () {
            setState(() => error = policy.validate());
            if (error == null) Navigator.pop(context, policy.toJson());
          },
          child: const CompanyLogoText113('この入力欄設定を使う'),
        ),
        const SizedBox(height: 12),
        const CompanyLogoText113('必要書類の編集画面に戻り、保存すると反映されます。'),
      ],
    ),
  );

  Widget _slot(Map<String, dynamic> slot) {
    final key = slot['id'] as String;
    final field = policy.selected[key];
    final companySlot = policy.isCompanySlot(slot);
    final source = field?['autofill_source'];
    final knownSource = RequiredFieldPolicy105.sources.containsKey(source);
    final text = slot['text']?.toString() ?? '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              key: ValueKey('policy-enable105-$key'),
              contentPadding: EdgeInsets.zero,
              title: CompanyLogoText113(
                '入力欄 ${policy.slots.indexOf(slot) + 1} ページ ${(slot['page'] as num).toInt()}',
              ),
              subtitle: CompanyLogoText113(
                text.isEmpty
                    ? '空欄${slot['field'] == null ? '' : ' / ${RequiredFieldPolicy105.sources[slot['field']] ?? slot['field']}'}'
                    : text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              value: field != null,
              onChanged: (value) =>
                  setState(() => policy.toggle(slot, value == true)),
            ),
            if (field != null) ...[
              TextFormField(
                key: ValueKey('policy-label105-$key'),
                initialValue: field['label']?.toString(),
                decoration: const InputDecoration(labelText: '項目名'),
                maxLength: 120,
                onChanged: (v) => update(field, 'label', v),
              ),
              DropdownButtonFormField<String>(
                key: ValueKey('policy-owner105-$key-${field['owner']}'),
                initialValue: field['owner'] as String?,
                decoration: const InputDecoration(labelText: '編集者'),
                items: [
                  const DropdownMenuItem(
                    value: 'company',
                    child: CompanyLogoText113('会社が設定'),
                  ),
                  if (!companySlot)
                    const DropdownMenuItem(
                      value: 'employee',
                      child: CompanyLogoText113('本人が確認・補足'),
                    ),
                ],
                onChanged: companySlot
                    ? null
                    : (v) => update(field, 'owner', v),
              ),
              DropdownButtonFormField<String>(
                key: ValueKey('policy-kind105-$key'),
                initialValue: field['kind'] as String?,
                decoration: const InputDecoration(labelText: '入力形式'),
                items: const [
                  DropdownMenuItem(value: 'text', child: CompanyLogoText113('文字')),
                  DropdownMenuItem(value: 'date', child: CompanyLogoText113('日付')),
                  DropdownMenuItem(value: 'money', child: CompanyLogoText113('金額')),
                  DropdownMenuItem(value: 'choice', child: CompanyLogoText113('選択肢')),
                ],
                onChanged: (v) => update(field, 'kind', v),
              ),
              DropdownButtonFormField<String>(
                key: ValueKey(
                  'policy-source105-$key-$source-${field['owner']}',
                ),
                initialValue: knownSource ? source as String : '',
                decoration: const InputDecoration(labelText: '自動入力元'),
                isExpanded: true,
                items: [
                  const DropdownMenuItem(value: '', child: CompanyLogoText113('自動入力しない')),
                  for (final e in RequiredFieldPolicy105.sources.entries)
                    if (field['owner'] == 'company' ||
                        !e.key.startsWith('company.'))
                      DropdownMenuItem(value: e.key, child: CompanyLogoText113(e.value)),
                ],
                onChanged: (v) =>
                    update(field, 'autofill_source', v == '' ? null : v),
              ),
              if (field['owner'] == 'company' && source == null)
                TextFormField(
                  key: ValueKey('policy-value105-$key'),
                  initialValue: field['company_value']?.toString() ?? '',
                  decoration: const InputDecoration(labelText: '会社が設定する値'),
                  maxLength: 4000,
                  onChanged: (v) => update(field, 'company_value', v),
                ),
              if (field['kind'] == 'choice')
                TextFormField(
                  key: ValueKey('policy-options105-$key'),
                  initialValue: (field['options'] as List?)?.join('\n') ?? '',
                  decoration: const InputDecoration(labelText: '選択肢 1行に1つ'),
                  minLines: 2,
                  maxLines: 8,
                  onChanged: (v) => update(
                    field,
                    'options',
                    v
                        .split('\n')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList(),
                  ),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const CompanyLogoText113('必須入力'),
                value: field['required'] == true,
                onChanged: (v) => update(field, 'required', v),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

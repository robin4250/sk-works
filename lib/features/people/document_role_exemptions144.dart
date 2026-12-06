import 'package:flutter/material.dart';
import '../../international/language_controller.dart';

/// Requirement authors choose role groups; this never changes a person's role.
const documentExemptionRoleGroups144 = <String, List<String>>{
  '管理者': ['owner', 'admin'],
  'サブ管理者': ['manager'],
  '一般': ['worker'],
  '閲覧者': ['viewer'],
};

List<String> documentExemptRoles144(Object? value) {
  if (value == null) return [];
  if (value is! List || value.any((v) => v is! String)) {
    throw const FormatException('書類の役割別免除設定を確認できません。');
  }
  const allowed = ['owner', 'admin', 'manager', 'worker', 'viewer'];
  if (value.any((v) => !allowed.contains(v)) ||
      value.toSet().length != value.length) {
    throw const FormatException('書類の役割別免除設定を確認できません。');
  }
  return allowed.where(value.contains).toList();
}

class DocumentRoleExemptions144 extends StatelessWidget {
  const DocumentRoleExemptions144({
    super.key,
    required this.roles,
    required this.onChanged,
  });
  final List<String> roles;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(SkoLanguageController.tr('提出を免除する役割'),
          style: Theme.of(context).textTheme.titleMedium),
      Text(SkoLanguageController.tr(
          '選択した役割はこの書類の提出が不要です。未選択の役割は提出対象です。保存済みの書類は残ります。')),
      for (final entry in documentExemptionRoleGroups144.entries)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(SkoLanguageController.tr(entry.key)),
          value: entry.value.every(roles.contains),
          onChanged: (selected) {
            final next = roles.toSet();
            selected == true
                ? next.addAll(entry.value)
                : next.removeAll(entry.value);
            onChanged(documentExemptRoles144(next.toList()));
          },
        ),
    ],
  );
}

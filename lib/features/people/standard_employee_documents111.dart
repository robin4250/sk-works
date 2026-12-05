import 'package:flutter/material.dart';
import '../../international/language_controller.dart';

class StandardEmployeeDocument111 {
  const StandardEmployeeDocument111(
    this.name,
    this.description, {
    this.expiry = false,
  });
  final String name;
  final String description;
  final bool expiry;
}

const identityDocumentName111 = 'マイナンバーカードまたは住民票';
const standardEmployeeDocuments111 = [
  StandardEmployeeDocument111(
    '運転免許証',
    '免許証をアップロードするか、「持っていない」を選ぶと、この項目は完了します。',
    expiry: true,
  ),
  StandardEmployeeDocument111(
    identityDocumentName111,
    'マイナンバーカードまたは住民票の、どちらか1点をアップロードします。',
  ),
  StandardEmployeeDocument111('銀行口座情報', '登録済みの口座情報を確認します。未登録の場合は口座を入力します。'),
];
const identityDocumentAliases111 = <String>{
  identityDocumentName111,
  'マイナンバー or 住民票',
  'マイナンバーor住民票',
  'マイナンバーカードor住民票',
};
bool matchesStandardEmployeeDocument111(String name, Map row) =>
    row['scope'] == 'internal' &&
    (name == identityDocumentName111
        ? identityDocumentAliases111.contains(row['name'])
        : row['name'] == name);
bool isStandardEmployeeDocument111(Map row) => standardEmployeeDocuments111.any(
  (item) => matchesStandardEmployeeDocument111(item.name, row),
);

class StandardEmployeeDocuments111 extends StatelessWidget {
  const StandardEmployeeDocuments111({
    super.key,
    required this.rows,
    required this.busy,
    required this.onChanged,
    this.onEditRoles,
  });
  final List<Map<String, dynamic>> rows;
  final Set<String> busy;
  final void Function(StandardEmployeeDocument111, bool) onChanged;
  final void Function(StandardEmployeeDocument111, Map<String, dynamic>?)? onEditRoles;

  Map<String, dynamic>? _saved(StandardEmployeeDocument111 item) {
    final matches = rows.where((r) => matchesStandardEmployeeDocument111(item.name, r) && r['archived_at'] == null).toList();
    return matches.length == 1 ? matches.single : null;
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            SkoLanguageController.isEnglish
                ? 'Standard employee documents'
                : '標準の従業員書類',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        for (final item in standardEmployeeDocuments111)
          Column(children: [
          CheckboxListTile(
            key: ValueKey('standard-document111:${item.name}'),
            title: Text(SkoLanguageController.tr(item.name)),
            subtitle: Text(SkoLanguageController.tr(item.description)),
            value: rows.any(
              (r) =>
                  matchesStandardEmployeeDocument111(item.name, r) &&
                  r['archived_at'] == null &&
                  r['is_active'] != false,
            ),
            onChanged: busy.contains(item.name)
                ? null
                : (value) {
                    if (value != null) onChanged(item, value);
                  },
          ),
          if (onEditRoles != null)
            Align(alignment: Alignment.centerRight, child: TextButton.icon(
              key: ValueKey('standard-roles145:${item.name}'),
              onPressed: busy.contains(item.name) ? null : () => onEditRoles!(item, _saved(item)),
              icon: const Icon(Icons.rule_outlined),
              label: Text(SkoLanguageController.tr('役割別免除を設定')),
            )),
          ]),
      ],
    ),
  );
}

import '../../international/language_controller.dart';
import 'attention_center_item.dart';

// Only product document names and the established aliases are translated.
// A company's own requirement title remains exactly as it was registered.
const _knownDocumentNames = <String>{
  '履歴書',
  '住民票',
  'マイナンバーカード',
  'マイナンバーカードまたは住民票',
  '身元保証書',
  '社員登録票',
  '通勤届',
  '賃金の口座振込同意書',
  '入社連絡票',
  '年金手帳',
  '雇用保険被保険者証',
  '就業規則同意書',
  '未成年就業同意書',
  '運転免許証',
  '資格証',
  '健康診断書',
  '雇用契約書',
  '誓約書',
  '銀行口座情報',
  '自由項目1',
  '自由項目2',
  'マイナンバー or 住民票',
  'マイナンバーor住民票',
  'マイナンバーカードor住民票',
  '就業規則 同意書',
  '就業規則  同意書',
  '扶養親族承認申請書',
  '身分証明用 写真',
  '身分証明 写真',
  '顔写真',
  '証明写真',
  'キャリアアップカード',
  '書類',
};

const _knownDocumentStatuses = <String>{
  '未登録',
  '添付待ち',
  '期限切れ',
  '状態を確認',
  '登録済み',
  '提出済み',
  '登録済み・期限を確認',
  '登録済み・期限未入力',
  '登録済み・期限切れ',
  '口座情報を確認',
  '提出免除',
  '添付情報を確認',
  '添付・登録情報を確認できません。再読み込みしてください。',
};

String requiredDocumentName(String name) =>
    _knownDocumentNames.contains(name) ? SkoLanguageController.tr(name) : name;

String requiredDocumentStatus(String status) =>
    _knownDocumentStatuses.contains(status)
    ? SkoLanguageController.tr(status)
    : status;

String requiredDocumentLabel({
  required String name,
  String? scope,
  bool qualifyScope = false,
}) {
  final label = requiredDocumentName(name);
  if (!qualifyScope) return label;
  final purpose = switch (scope) {
    'internal' => '社内',
    'upstream' => '取引会社',
    'both' => '社内・取引会社',
    _ => null,
  };
  if (purpose == null) return label;
  return SkoLanguageController.trParams('{scope}：{document}', {
    'scope': SkoLanguageController.tr(purpose),
    'document': label,
  });
}

String attentionItemTitle(AttentionCenterItem item) {
  if (item.source != 'required_document') return item.title;
  final name = item.metadata['document_name'];
  if (name is! String) return item.title;
  final scope = item.metadata['document_scope'];
  return requiredDocumentLabel(
    name: name,
    scope: scope is String ? scope : null,
    qualifyScope: item.metadata['document_qualify_scope'] == true,
  );
}

String attentionItemBody(AttentionCenterItem item) =>
    item.source == 'required_document'
    ? requiredDocumentStatus(item.body)
    : item.body;

String attentionItemPreview(AttentionCenterItem item) {
  if (item.source != 'required_document') {
    return item.body.trim().isEmpty ? item.title : '${item.title}：${item.body}';
  }
  final title = attentionItemTitle(item), body = attentionItemBody(item);
  if (body.trim().isEmpty) return title;
  return SkoLanguageController.trParams('{title}：{body}', {
    'title': title,
    'body': body,
  });
}

String requiredDocumentDateLabel(String label) {
  for (final prefix in ['登録日: ', '最終更新日: ']) {
    if (label.startsWith(prefix)) {
      return '${SkoLanguageController.tr(prefix.substring(0, prefix.length - 2))}: '
          '${label.substring(prefix.length)}';
    }
  }
  return label;
}

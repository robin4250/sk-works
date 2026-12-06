import 'document_layout87.dart';
import 'document_warehouse_help87.dart';

String documentFieldLabel123(DocumentElement87 e) {
  const labels = {
    'company.name': '会社名',
    'company.address': '会社住所',
    'company.phone': '電話番号',
    'company.postal_code': '郵便番号',
    'company.representative_name': '代表者名',
    'worker.name': '氏名',
    'worker.kana': 'フリガナ',
    'worker.hire_date': '入社日',
    'worker.birth_date': '生年月日',
  };
  if ((e.id.endsWith('-amount') || e.id.endsWith('-daily-wage'))) {
    return warehouseText87('金額', 'Amount');
  }
  if (e.field != null && labels.containsKey(e.field)) return labels[e.field]!;
  return warehouseText87(
    '${e.page + 1}ページ目の入力欄（上から${(e.y * 25.4 / 72).round()}mm）',
    'Page ${e.page + 1} field (${(e.y * 25.4 / 72).round()} mm from top)',
  );
}

/// Blank is a real value. No substitution, autofill or business finalization.
void validateDocumentInput123(DocumentElement87 e) {
  if (e.kind != 'text') return;
  final label = documentFieldLabel123(e), text = e.text;
  if (text.runes.length > 4000) {
    throw FormatException(
      warehouseText87(
        '$label：4000文字以内にしてください。',
        '$label: Use no more than 4000 characters.',
      ),
    );
  }
  if (text.trim().isEmpty) return;
  if ((e.id.endsWith('-amount') || e.id.endsWith('-daily-wage')) &&
      !RegExp(r'^\d+$').hasMatch(text.replaceAll(RegExp(r'[,，円￥¥\s]'), ''))) {
    throw FormatException(
      warehouseText87(
        '$label：0以上の整数で入力してください。空欄でも保存できます。',
        '$label: Enter a non-negative whole number, or leave it blank.',
      ),
    );
  }
  if (e.field == 'worker.hire_date' || e.field == 'worker.birth_date') {
    final d = DateTime.tryParse(text);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text) ||
        d == null ||
        d.toIso8601String().substring(0, 10) != text) {
      throw FormatException(
        warehouseText87(
          '$label：YYYY-MM-DD形式の実在する日付を入力してください。空欄でも保存できます。',
          '$label: Enter a valid date as YYYY-MM-DD, or leave it blank.',
        ),
      );
    }
  }
}

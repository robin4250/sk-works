import 'package:flutter/material.dart';

import 'document_warehouse_help87.dart';

Future<Map<String, String>?> editDocumentCompanyName125(
  BuildContext context, {
  required Map<String, String> initial,
  required VoidCallback requireScope,
}) {
  requireScope();
  return showDialog<Map<String, String>>(
    context: context,
    builder: (_) =>
        _DocumentCompanyName125(initial: initial, requireScope: requireScope),
  );
}

class _DocumentCompanyName125 extends StatefulWidget {
  const _DocumentCompanyName125({
    required this.initial,
    required this.requireScope,
  });
  final Map<String, String> initial;
  final VoidCallback requireScope;
  @override
  State<_DocumentCompanyName125> createState() => _NameState125();
}

class _NameState125 extends State<_DocumentCompanyName125> {
  late final controllers = {
    for (final e in widget.initial.entries)
      e.key: TextEditingController(text: e.value),
  };
  static const labels = <String, (String, String, int)>{
    'company.name': ('会社名', 'Company name', 200),
    'company.address': ('住所', 'Address', 400),
    'company.postal_code': ('郵便番号', 'Postal code', 32),
    'company.representative_name': ('氏名・代表者名', 'Name / representative', 200),
    'company.phone': ('電話番号', 'Phone', 40),
    'company.fax': ('FAX', 'Fax', 40),
  };
  String? error;
  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      warehouseText87(
        '会社情報を変更（この書類だけ）',
        'Change company information for this document',
      ),
    ),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              warehouseText87(
                '会社データは変更せず、この書類の会社情報に反映します。',
                'Applies to this document only; company data stays unchanged.',
              ),
            ),
            const SizedBox(height: 12),
            for (final e in controllers.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  key: Key(
                    e.key == 'company.name'
                        ? 'warehouse-company-name-input125'
                        : 'warehouse-company-input126-${e.key}',
                  ),
                  controller: e.value,
                  autofocus: e.key == 'company.name',
                  decoration: InputDecoration(
                    labelText: warehouseText87(
                      labels[e.key]!.$1,
                      labels[e.key]!.$2,
                    ),
                    errorText: error,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(warehouseText87('キャンセル', 'Cancel')),
      ),
      FilledButton(
        key: const Key('warehouse-company-name-confirm125'),
        onPressed: () {
          final value = {
            for (final e in controllers.entries) e.key: e.value.text,
          };
          for (final e in value.entries) {
            final label = labels[e.key]!;
            if (e.value.runes.length > label.$3 ||
                RegExp(r'[\x00-\x1f\x7f]').hasMatch(e.value)) {
              setState(
                () => error = warehouseText87(
                  '${label.$1}：${label.$3}文字以内の1行で入力してください。',
                  '${label.$2}: Use a single line, up to ${label.$3} characters.',
                ),
              );
              return;
            }
          }
          try {
            widget.requireScope();
            Navigator.pop(context, value);
          } catch (_) {
            setState(
              () => error = warehouseText87(
                '書類を開き直してください。',
                'Reopen the document.',
              ),
            );
          }
        },
        child: Text(warehouseText87('変更', 'Change')),
      ),
    ],
  );
}

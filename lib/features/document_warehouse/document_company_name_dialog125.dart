import 'package:flutter/material.dart';

import 'document_warehouse_help87.dart';

Future<String?> editDocumentCompanyName125(
  BuildContext context, {
  required String initial,
  required VoidCallback requireScope,
}) {
  requireScope();
  return showDialog<String>(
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
  final String initial;
  final VoidCallback requireScope;
  @override
  State<_DocumentCompanyName125> createState() => _NameState125();
}

class _NameState125 extends State<_DocumentCompanyName125> {
  late final controller = TextEditingController(text: widget.initial);
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      warehouseText87(
        '会社名を変更（この書類だけ）',
        'Change company name for this document',
      ),
    ),
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            warehouseText87(
              '会社データは変更せず、この書類の会社名に反映します。',
              'Applies to this document only; company data stays unchanged.',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('warehouse-company-name-input125'),
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: warehouseText87('会社名', 'Company name'),
              errorText: error,
            ),
          ),
        ],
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
          final value = controller.text;
          if (value.runes.length > 200 ||
              RegExp(r'[\x00-\x1f\x7f]').hasMatch(value)) {
            setState(
              () => error = warehouseText87(
                '会社名は200文字以内の1行で入力してください。',
                'Enter a single-line company name, up to 200 characters.',
              ),
            );
            return;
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

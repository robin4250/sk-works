import 'package:flutter/material.dart';
import '../../domain/company_seal_snapshot.dart';
import '../../domain/invoice_engine.dart';
import 'line_historical_invoice_edit.dart';

class HistoricalInvoiceEditController
    extends ValueNotifier<List<InvoiceCalculationResult>> {
  HistoricalInvoiceEditController(this.document, this.seal)
    : super([document.invoice(seal: seal)]);
  LineHistoricalInvoiceEdit document;
  final CompanySealSnapshot seal;
  bool dirty = false, valid = true, saving = false;
  void update(LineHistoricalInvoiceEdit next, {required bool isValid}) {
    document = next;
    dirty = true;
    valid = isValid;
    value = [
      document.invoice(
        seal: seal,
        readinessError: valid ? null : '現場名・数量・単価の入力を確認してください。',
      ),
    ];
  }
}

/// Embedded inside the existing PDF preview, with one shared calculation for
/// its totals and the unchanged print/share paths.
class LineHistoricalInvoiceEditor extends StatefulWidget {
  const LineHistoricalInvoiceEditor({
    super.key,
    required this.controller,
    required this.onSave,
  });
  final HistoricalInvoiceEditController controller;
  final Future<void> Function(LineHistoricalInvoiceEdit document) onSave;
  @override
  State<LineHistoricalInvoiceEditor> createState() =>
      _LineHistoricalInvoiceEditorState();
}

class _LineHistoricalInvoiceEditorState
    extends State<LineHistoricalInvoiceEditor> {
  final _form = GlobalKey<FormState>();
  final _invalid = <String>{};
  String? _message;
  bool _uncertain = false;
  void _changed(
    int siteIndex,
    HistoricalInvoiceEditSite site,
    String key,
    bool valid,
  ) {
    if (valid) {
      _invalid.remove(key);
    } else {
      _invalid.add(key);
    }
    widget.controller.update(
      widget.controller.document.withSite(siteIndex, site),
      isValid: _invalid.isEmpty,
    );
    setState(() => _message = null);
  }

  Future<void> _save() async {
    final c = widget.controller;
    if (c.saving || !_form.currentState!.validate() || !c.valid) return;
    final document = c.document;
    setState(() {
      c.saving = true;
      _message = null;
    });
    try {
      await widget.onSave(document);
      if (!mounted) return;
      setState(() {
        if (identical(document, c.document)) c.dirty = false;
        _uncertain = false;
        _message = '編集内容を保存しました。';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _uncertain = true;
          _message = '保存結果を確認できません。同じ内容で保存を再試行してください。\n$error';
        });
      }
    } finally {
      if (mounted) setState(() => c.saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller, document = widget.controller.document;
    final invoice = c.value.single;
    return Material(
      child: ExpansionTile(
        key: const ValueKey('historical-invoice-inline-editor'),
        maintainState: true,
        title: const Text('請求書の内容を編集'),
        subtitle: Text(
          '${LineHistoricalInvoiceEdit.customerName}　No.${historicalInvoiceNumber(document.month)}'
          '\n請求総額 ${invoice.grandTotalYen}円${c.dirty ? '（未保存）' : ''}',
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('福利厚生費15％・消費税10％を自動計算'),
                FilledButton.icon(
                  key: const ValueKey('historical-invoice-save'),
                  onPressed: c.saving || !c.valid ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(c.saving ? '保存中…' : '編集内容を保存'),
                ),
              ],
            ),
          ),
          if (_message != null)
            Padding(padding: const EdgeInsets.all(12), child: Text(_message!)),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .42,
            ),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(12),
                shrinkWrap: true,
                children: [
                  for (var s = 0; s < document.sites.length; s++) _site(s),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _site(int index) {
    final c = widget.controller, site = widget.controller.document.sites[index];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: ValueKey('historical-site-${site.id}'),
              initialValue: site.name,
              enabled: !c.saving && !_uncertain,
              minLines: 1,
              maxLines: null,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: '現場名',
                errorMaxLines: 3,
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? '現場名を入力してください' : null,
              onChanged: (v) => _changed(
                index,
                c.document.sites[index].copyWith(name: v),
                'site:$index',
                v.trim().isNotEmpty,
              ),
            ),
            for (
              var lineIndex = 0;
              lineIndex < site.lines.length;
              lineIndex++
            ) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Text(site.lines[lineIndex].label),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _number(index, lineIndex, false)),
                  const SizedBox(width: 12),
                  Expanded(child: _number(index, lineIndex, true)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _number(int siteIndex, int lineIndex, bool price) {
    final c = widget.controller,
        line = c.document.sites[siteIndex].lines[lineIndex];
    final key =
        '${c.document.sites[siteIndex].id}/${line.id}/${price ? 'price' : 'quantity'}';
    num? parse(String? text) {
      if (text == null ||
          !RegExp(price ? r'^\d+$' : r'^\d+(?:\.\d{1,4})?$').hasMatch(text)) {
        return null;
      }
      final n = num.tryParse(text);
      return n != null &&
              n.isFinite &&
              n >= 0 &&
              n <= (price ? 100000000 : 1000000)
          ? n
          : null;
    }

    return TextFormField(
      key: ValueKey('historical-line-$key'),
      initialValue: price ? '${line.unitPriceYen}' : '${line.quantity}',
      enabled: !c.saving && !_uncertain,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: price ? '単価（円）' : '数量',
        errorMaxLines: 3,
      ),
      validator: (v) =>
          parse(v) == null ? '0以上の${price ? '整数' : '数値'}を入力してください' : null,
      onChanged: (v) {
        final number = parse(v), site = c.document.sites[siteIndex];
        final current = site.lines[lineIndex];
        final next = number == null
            ? current
            : price
            ? current.copyWith(unitPriceYen: number.toInt())
            : current.copyWith(quantity: number.toDouble());
        _changed(
          siteIndex,
          site.copyWith(
            lines: [
              for (var i = 0; i < site.lines.length; i++)
                i == lineIndex ? next : site.lines[i],
            ],
          ),
          key,
          number != null,
        );
      },
    );
  }
}

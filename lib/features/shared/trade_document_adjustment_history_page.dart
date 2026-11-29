import '../../international/language_controller.dart';
import 'package:flutter/material.dart';
import 'trade_document_adjustment_model.dart';

class TradeDocumentAdjustmentHistoryPage extends StatefulWidget {
  const TradeDocumentAdjustmentHistoryPage({
    super.key,
    required this.companyId,
    required this.kind,
    required this.partyId,
    required this.month,
    required this.port,
  });
  final String companyId, partyId, month;
  final TradeDocumentAdjustmentKind kind;
  final TradeDocumentAdjustmentPort port;
  @override
  State<TradeDocumentAdjustmentHistoryPage> createState() =>
      _TradeDocumentAdjustmentHistoryPageState();
}

class _TradeDocumentAdjustmentHistoryPageState
    extends State<TradeDocumentAdjustmentHistoryPage> {
  final _entries = <TradeDocumentAdjustmentHistoryEntry>[];
  bool _busy = false, _hasMore = false, _loaded = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final cursor = _entries.isEmpty ? null : _entries.last.id;
    try {
      final page = await widget.port.history(
        companyId: widget.companyId,
        kind: widget.kind,
        partyId: widget.partyId,
        month: widget.month,
        beforeId: cursor,
      );
      page.verify(
        companyId: widget.companyId,
        kind: widget.kind,
        partyId: widget.partyId,
        month: widget.month,
        beforeId: cursor,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _entries.addAll(page.entries);
        _hasMore = page.hasMore;
        _loaded = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = '変更履歴を取得できませんでした。権限とログイン状態を確認してください。';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  String _action(TradeDocumentAdjustmentAction action) => switch (action) {
    TradeDocumentAdjustmentAction.add => '追加',
    TradeDocumentAdjustmentAction.edit => '編集',
    TradeDocumentAdjustmentAction.cancel => '削除',
    TradeDocumentAdjustmentAction.stop => '毎月登録の停止',
  };
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(SkoLanguageController.tr("変更履歴"))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          SkoLanguageController.trParams("対象月：{value0}", {
            "value0": widget.month.substring(0, 7),
          }),
        ),
        if (_busy) const LinearProgressIndicator(),
        if (_error != null) Text(SkoLanguageController.tr(_error!)),
        if (_loaded && _entries.isEmpty)
          Text(SkoLanguageController.tr("この対象月の変更履歴はありません。")),
        ..._entries.map(
          (entry) => Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_action(entry.action)}：${entry.title}'),
                  Text(
                    SkoLanguageController.trParams("記録日時（UTC）：{value0}", {
                      "value0": entry.createdAt.toUtc().toIso8601String(),
                    }),
                  ),
                  Text(
                    SkoLanguageController.trParams("操作者ID {value0}", {
                      "value0": entry.actorId,
                    }),
                  ),
                  if (entry.amountYen != null)
                    Text(
                      SkoLanguageController.trParams("{value0} {value1}円", {
                        "value0": SkoLanguageController.tr(
                          entry.sign?.label ?? '',
                        ),
                        "value1": entry.amountYen,
                      }),
                    ),
                  if (entry.recurrence != null)
                    Text(SkoLanguageController.tr(entry.recurrence!.label)),
                  if (entry.calculationMode != null)
                    Text(
                      SkoLanguageController.tr(entry.calculationMode!.label),
                    ),
                  Text(
                    SkoLanguageController.trParams("変更前の合計：{value0}円", {
                      "value0": entry.beforeTotalYen,
                    }),
                  ),
                  Text(
                    SkoLanguageController.trParams("変更後の合計：{value0}円", {
                      "value0": entry.afterTotalYen,
                    }),
                  ),
                  Text(
                    SkoLanguageController.trParams("変更対象月：{value0}", {
                      "value0": entry.changedMonths
                          .map((month) => month.substring(0, 7))
                          .join('、'),
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_error != null || _hasMore)
          OutlinedButton(
            onPressed: _busy ? null : _load,
            child: Text(
              _error != null
                  ? SkoLanguageController.tr("再読み込み")
                  : SkoLanguageController.tr("次の100件を読み込む"),
            ),
          ),
      ],
    ),
  );
}

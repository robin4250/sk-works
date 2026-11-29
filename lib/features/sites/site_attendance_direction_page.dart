import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import '../shared/standalone_trade_document_page.dart';
import 'site_cloud_repository.dart';

class SiteAttendanceDirectionPage extends StatefulWidget {
  const SiteAttendanceDirectionPage({
    super.key,
    required this.siteId,
    required this.siteName,
    required this.siteAddress,
    required this.repository,
  });

  final String siteId;
  final String siteName;
  final String siteAddress;
  final SiteCloudRepository repository;

  @override
  State<SiteAttendanceDirectionPage> createState() =>
      _SiteAttendanceDirectionPageState();
}

class _SiteAttendanceDirectionPageState
    extends State<SiteAttendanceDirectionPage> {
  late final String? _sessionToken;
  List<Map<String, dynamic>> _rows = const [];
  final _selectedDirections = <String, String>{};
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sessionToken = widget.repository.attendanceDirectionSession;
    _refresh();
  }

  String _role(Object? direction) => switch (direction) {
    'send' => SkoLanguageController.tr("取引会社（自社の出勤を送る）"),
    'receive' => SkoLanguageController.tr("協力会社（相手の出勤を受け取る）"),
    _ => SkoLanguageController.tr("未設定"),
  };

  Future<void> _refresh({String? action, Map<String, dynamic>? row}) async {
    try {
      final token = _sessionToken;
      if (token == null) throw StateError('SKOへのログインが必要です。');
      final rows = await widget.repository.attendanceDirectionWorkspace(
        siteId: widget.siteId,
        sessionToken: token,
        itemId: row?['item_id'] as String?,
        action: action,
        requestId: row?['request_id'] as String?,
      );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '出勤共有の設定を確認できませんでした。\n$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit(String action, Map<String, dynamic> row) async {
    if (_busy) return;
    setState(() => _busy = true);
    await _refresh(action: action, row: row);
  }

  Widget _companyCard(Map<String, dynamic> row) {
    final pending = row['request_id'] != null;
    final sitePending = row['site_share_status'] == 'pending';
    final outgoing = row['requested_by_us'] == true;
    final allowed = [
      if (row['can_send'] == true && row['direction'] != 'send') 'send',
      if (row['can_receive'] == true && row['direction'] != 'receive')
        'receive',
    ];
    final itemId = row['item_id'] as String;
    final defaultDirection = switch (row['default_role']) {
      'customer' => 'send',
      'subcontractor' => 'receive',
      _ => null,
    };
    final proposed =
        _selectedDirections[itemId] ??
        (row['direction'] == null ? defaultDirection : null);
    final selected = allowed.contains(proposed) ? proposed : null;
    final tradeCompanyId = row['trade_company_id'] as String?;
    final canOpenDocument =
        tradeCompanyId != null &&
        ((row['direction'] == 'send' && row['can_send'] == true) ||
            (row['direction'] == 'receive' && row['can_receive'] == true));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                row['company_name'],
                row['other_site'],
              ].whereType<String>().join(' · '),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              SkoLanguageController.trParams("承認済みの方向　{value0}", {
                "value0": _role(row['direction']),
              }),
            ),
            if (sitePending) Text(SkoLanguageController.tr("現場共有の承認待ち")),
            if (pending) ...[
              Text(
                '${outgoing ? SkoLanguageController.tr("相手の承認待ち") : SkoLanguageController.tr("相手からの申請")}　'
                '${_role(row['requested_direction'])}',
              ),
              Wrap(
                spacing: 8,
                children: [
                  if (outgoing)
                    TextButton(
                      onPressed: _busy ? null : () => _submit('cancel', row),
                      child: Text(SkoLanguageController.tr("申請を取り消す")),
                    )
                  else ...[
                    FilledButton(
                      onPressed: _busy ? null : () => _submit('approve', row),
                      child: Text(SkoLanguageController.tr("承認")),
                    ),
                    TextButton(
                      onPressed: _busy ? null : () => _submit('reject', row),
                      child: Text(SkoLanguageController.tr("却下")),
                    ),
                  ],
                ],
              ),
            ] else if (allowed.isNotEmpty) ...[
              DropdownButton<String>(
                value: selected,
                hint: Text(SkoLanguageController.tr("現場での役割を選ぶ")),
                isExpanded: true,
                items: [
                  for (final direction in allowed)
                    DropdownMenuItem(
                      value: direction,
                      child: Text(SkoLanguageController.tr(_role(direction))),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _selectedDirections[itemId] = value);
                        }
                      },
              ),
              OutlinedButton(
                onPressed: _busy || selected == null
                    ? null
                    : () => _submit(selected, row),
                child: Text(SkoLanguageController.tr("相手に申請する")),
              ),
            ],
            if (canOpenDocument)
              TextButton.icon(
                onPressed: _busy
                    ? null
                    : () {
                        if (widget.repository.attendanceDirectionSession !=
                            _sessionToken) {
                          return;
                        }
                        Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => StandaloneTradeDocumentPage(
                              tradeCompanyId: tradeCompanyId,
                              acceptance: row['direction'] == 'send',
                              site: (
                                id: widget.siteId,
                                name: widget.siteName,
                                address: widget.siteAddress,
                              ),
                              verifySite: () async {
                                final rows = await widget.repository
                                    .attendanceDirectionWorkspace(
                                      siteId: widget.siteId,
                                      sessionToken: _sessionToken!,
                                    );
                                final direction = row['direction'];
                                if (!rows.any(
                                  (current) =>
                                      current['item_id'] == itemId &&
                                      current['trade_company_id'] ==
                                          tradeCompanyId &&
                                      current['direction'] == direction &&
                                      current[direction == 'send'
                                              ? 'can_send'
                                              : 'can_receive'] ==
                                          true,
                                )) {
                                  throw StateError(
                                    '現場の役割が変わりました。現場詳細から開き直してください。',
                                  );
                                }
                              },
                            ),
                          ),
                        );
                      },
                icon: const Icon(Icons.description_outlined),
                label: Text(row['direction'] == 'send' ? SkoLanguageController.tr("注文請書生成") : SkoLanguageController.tr("注文書生成")),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr("現場の出勤共有方向")),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("再読み込み"),
            onPressed: _busy
                ? null
                : () {
                    setState(() => _busy = true);
                    _refresh();
                  },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Text(SkoLanguageController.trError(_error!)),
          if (!_busy && _error == null && _rows.isEmpty)
            Text(SkoLanguageController.tr("この現場の共有先がありません。")),
          for (final row in _rows) _companyCard(row),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import '../notifications/notification_request_selection.dart';
import 'people_cloud_repository.dart';
import 'personnel_resource_proposal.dart';
import 'worker_personnel_approver_settings_page.dart';

class WorkerPersonnelChangeApprovalsPage extends StatefulWidget {
  const WorkerPersonnelChangeApprovalsPage({
    super.key,
    this.initialRequestId,
    this.loadRequests,
  });

  final String? initialRequestId;

  @visibleForTesting
  final Future<List<Map<String, dynamic>>> Function()? loadRequests;

  @override
  State<WorkerPersonnelChangeApprovalsPage> createState() =>
      _WorkerPersonnelChangeApprovalsPageState();
}

class _WorkerPersonnelChangeApprovalsPageState
    extends State<WorkerPersonnelChangeApprovalsPage> {
  final _repository = PeopleCloudRepository.maybeCreate();
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String? _error;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant WorkerPersonnelChangeApprovalsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRequestId != widget.initialRequestId) {
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    final repository = _repository;
    final load = widget.loadRequests ?? repository?.loadPendingPersonnelChanges;
    setState(() {
      _rows = const [];
      _loading = true;
      _error = null;
    });
    if (load == null) {
      setState(() {
        _loading = false;
        _error = '社員個人情報の変更承認を利用できません。';
      });
      return;
    }
    try {
      final rows = await load();
      if (!mounted || generation != _loadGeneration) {
        return;
      }
      final selected = selectNotificationRequestRows<Map<String, dynamic>>(
        rows,
        requestId: widget.initialRequestId,
        id: (row) => row['id']?.toString() ?? '',
      );
      setState(() {
        _rows = List<Map<String, dynamic>>.unmodifiable(selected);
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _decide(Map<String, dynamic> row, bool approve) async {
    final repository = _repository;
    final generation = _loadGeneration;
    if (!_rows.contains(row)) return;
    final id = row['id']?.toString() ?? '';
    if (repository == null || id.isEmpty) return;

    final proposal = row['proposed'] is Map
        ? Map<String, dynamic>.from(row['proposed'] as Map)
        : <String, dynamic>{};
    final resourceBasic = PersonnelResourceProposal.marked(proposal);
    if (resourceBasic && !PersonnelResourceProposal.valid(proposal)) return;
    final count = (row['approval_count'] as num?)?.toInt() ?? 0;
    final required = (row['required_approvals'] as num?)?.toInt() ?? 1;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          approve
              ? SkoLanguageController.tr("この変更を承認しますか？")
              : SkoLanguageController.tr("この変更を拒否しますか？"),
        ),
        content: Text(
          approve
              ? SkoLanguageController.trParams(
                  "現在 {value0}/{value1} 名承認済みです。登録済み承認者が必要人数に達すると正式反映されます。",
                  {"value0": count, "value1": required},
                )
              : SkoLanguageController.tr("拒否するとこの変更申請は終了します。"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              approve
                  ? SkoLanguageController.tr("承認する")
                  : SkoLanguageController.tr("拒否する"),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        generation != _loadGeneration ||
        !_rows.contains(row)) {
      return;
    }

    try {
      final result = await repository.decidePersonnelChange(
        requestId: id,
        approve: approve,
        resourceBasic: resourceBasic,
      );
      if (!mounted || generation != _loadGeneration) return;
      final status = result['status']?.toString() ?? '';
      final approvalCount =
          (result['approval_count'] as num?)?.toInt() ?? count;
      final resultRequired =
          (result['required_approvals'] as num?)?.toInt() ?? required;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'approved'
                ? SkoLanguageController.trParams(
                    "{value0}名の承認が完了し、社員個人情報へ反映しました。",
                    {"value0": resultRequired},
                  )
                : status == 'rejected'
                ? SkoLanguageController.tr("変更申請を拒否しました。")
                : SkoLanguageController.trParams(
                    "承認しました。現在 {value0}/{value1} 名です。",
                    {"value0": approvalCount, "value1": resultRequired},
                  ),
          ),
        ),
      );
      await _load();
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("処理できませんでした: {value0}", {
              "value0": SkoLanguageController.tr(
                PeopleCloudRepository.personnelSaveError(error),
              ),
            }),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          SkoLanguageController.tr("社員個人情報の変更承認"),
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("承認者設定"),
            onPressed: () async {
              await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => const WorkerPersonnelApproverSettingsPage(),
                ),
              );
              if (!mounted) return;
              await _load();
            },
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr("再読み込み"),
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Text(
                  SkoLanguageController.trError(_error!),
                  textAlign: TextAlign.center,
                ),
              )
            : _rows.isEmpty
            ? Center(
                child: Text(
                  widget.initialRequestId == null
                      ? SkoLanguageController.tr("変更承認待ちはありません")
                      : SkoLanguageController.tr('対象の申請は完了済み、または閲覧できません。'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _rows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final row = _rows[index];
                  final proposed = row['proposed'] is Map
                      ? Map<String, dynamic>.from(row['proposed'] as Map)
                      : const <String, dynamic>{};
                  final resourceBasic = PersonnelResourceProposal.marked(
                    proposed,
                  );
                  final valid =
                      !resourceBasic ||
                      PersonnelResourceProposal.valid(proposed);
                  final approvalCount =
                      (row['approval_count'] as num?)?.toInt() ?? 0;
                  final required =
                      (row['required_approvals'] as num?)?.toInt() ?? 1;

                  return Card(
                    child: ExpansionTile(
                      title: Text(
                        row['worker_name']?.toString() ??
                            SkoLanguageController.tr("社員"),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(
                        SkoLanguageController.trParams(
                          "承認 {value0}/{value1} 名",
                          {"value0": approvalCount, "value1": required},
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        if (resourceBasic) ...[
                          if (valid) ...[
                            _line('名前', proposed['name']),
                            _line('フリガナ', proposed['kana']),
                            _line('社員番号', proposed['employee_number']),
                            _line('所属', proposed['department']),
                            _line('入社日', proposed['hire_date']),
                          ] else
                            Text(
                              SkoLanguageController.tr(
                                '申請の内容を確認できません。一覧を開き直してください。',
                              ),
                            ),
                        ] else ...[
                          _line('名前', proposed['name']),
                          if (proposed.containsKey('birth_date'))
                            _line('生年月日', proposed['birth_date']),
                          _line('血液型', proposed['blood_type']),
                          _line('社員番号', proposed['employee_number']),
                          _line('所属', proposed['department']),
                          if (proposed.containsKey('employee_category_id'))
                            _line(
                              '従業員区分',
                              proposed['employee_category_name'] ?? '未設定',
                            ),
                          _line('職種', proposed['role']),
                          _line('入社日', proposed['hire_date']),
                          _line('電話番号', proposed['phone']),
                          _line('住所', proposed['address']),
                          const Divider(),
                          _line('緊急連絡先氏名', proposed['emergency_name']),
                          _line('続柄', proposed['emergency_relation']),
                          _line('緊急電話番号', proposed['emergency_phone']),
                          _line('緊急住所', proposed['emergency_address']),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: valid
                                    ? () => _decide(row, false)
                                    : null,
                                child: Text(SkoLanguageController.tr("拒否")),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: valid
                                    ? () => _decide(row, true)
                                    : null,
                                child: Text(SkoLanguageController.tr("承認")),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _line(String label, Object? value) {
    final text = value?.toString().trim() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            child: Text(text.isEmpty ? SkoLanguageController.tr("未登録") : text),
          ),
        ],
      ),
    );
  }
}

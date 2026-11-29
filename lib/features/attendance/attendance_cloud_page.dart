import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import 'attendance_cloud_repository.dart';
import 'attendance_correction_approvals_page.dart';
import 'attendance_page.dart';
import 'bulk_attendance_correction_page.dart';
import 'bulk_attendance_page.dart';

class AttendanceCloudPage extends StatefulWidget {
  const AttendanceCloudPage({super.key});

  @override
  State<AttendanceCloudPage> createState() => _AttendanceCloudPageState();
}

class _AttendanceCloudPageState extends State<AttendanceCloudPage> {
  final _repository = AttendanceCloudRepository.maybeCreate();
  final _entries = <AttendanceEntry>[];
  bool _loading = true;
  bool _canManageAttendanceEntries = false;
  bool _canApproveAttendanceCorrections = false;
  String _query = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Supabase接続が利用できません。';
      });
      return;
    }
    try {
      final values = await Future.wait([
        repository.loadAll(),
        repository.canManageAttendanceEntries(),
        repository.canApproveAttendanceCorrections(),
      ]);
      final rows = values[0] as List<Map<String, dynamic>>;
      final loaded = rows.map(AttendanceEntry.fromJson).toList();
      if (!mounted) return;
      setState(() {
        _entries
          ..clear()
          ..addAll(loaded);
        _canManageAttendanceEntries = values[1] as bool;
        _canApproveAttendanceCorrections = values[2] as bool;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final needle = _query.trim().toLowerCase();
    final filtered = _entries.where((entry) {
      if (needle.isEmpty) return true;
      return [
        entry.date,
        entry.workerName,
        entry.siteName,
        entry.notes,
      ].join(' ').toLowerCase().contains(needle);
    }).toList();

    final totalManDays = filtered.fold<double>(
      0,
      (sum, entry) => sum + entry.manDays,
    );
    final totalOvertime = filtered.fold<double>(
      0,
      (sum, entry) => sum + entry.overtimeHours,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr("勤怠・人工")),
        actions: [
          if (_canApproveAttendanceCorrections)
            IconButton(
              tooltip: SkoLanguageController.tr("過去勤怠の修正承認"),
              onPressed: _loading ? null : _openCorrectionApprovals,
              icon: const Icon(Icons.approval_outlined),
            ),
          if (_canManageAttendanceEntries) ...[
            IconButton(
              tooltip: SkoLanguageController.tr("勤務修正"),
              onPressed: _loading ? null : _openBulkCorrection,
              icon: const Icon(Icons.edit_calendar_outlined),
            ),
            IconButton(
              tooltip: SkoLanguageController.tr("おまとめ出勤"),
              onPressed: _loading ? null : _openBulkAttendance,
              icon: const Icon(Icons.playlist_add_check_circle_outlined),
            ),
          ],
          IconButton(
            tooltip: SkoLanguageController.tr("再読み込み"),
            onPressed: _loading
                ? null
                : () {
                    setState(() => _loading = true);
                    _load();
                  },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading || !_canManageAttendanceEntries ? null : _add,
        icon: const Icon(Icons.add),
        label: Text(SkoLanguageController.tr("出面入力")),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_canManageAttendanceEntries)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : _openBulkAttendance,
                    icon: const Icon(Icons.done_all),
                    label: Text(SkoLanguageController.tr("おまとめ出勤")),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: SkoLanguageController.tr("日付・作業員・現場で検索"),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      label: '人工合計',
                      value: _formatNumber(totalManDays),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SummaryCard(
                      label: '残業合計',
                      value: '${_formatNumber(totalOvertime)}h',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _ErrorState(message: _error!, onRetry: _load)
                  : filtered.isEmpty
                  ? Center(
                      child: Text(SkoLanguageController.tr("勤怠データはまだありません")),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = filtered[index];
                        final extras = <String>[
                          '${_formatNumber(entry.manDays)}人工',
                          if (entry.overtimeHours > 0)
                            '残業${_formatNumber(entry.overtimeHours)}h',
                          if (entry.earlyHours > 0)
                            '早出${_formatNumber(entry.earlyHours)}h',
                          if (entry.nightHours > 0)
                            '夜間${_formatNumber(entry.nightHours)}h',
                        ];
                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.schedule_outlined),
                            ),
                            title: Text(
                              '${entry.date}  ${entry.workerName}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${entry.siteName} / ${extras.join(' / ')}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _showDetails(entry),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatNumber(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value
            .toStringAsFixed(2)
            .replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '');

  Future<void> _openCorrectionApprovals() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AttendanceCorrectionApprovalsPage(),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openBulkCorrection() async {
    final count = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => const BulkAttendanceCorrectionPage()),
    );
    if (count == null || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          SkoLanguageController.trParams("{value0}件の勤務修正を申請しました", {
            "value0": count,
          }),
        ),
      ),
    );
  }

  Future<void> _openBulkAttendance() async {
    final repository = _repository;
    if (repository == null) return;
    final count = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => BulkAttendancePage(repository: repository),
      ),
    );
    if (count == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          SkoLanguageController.trParams("{value0}件の勤怠をまとめて登録しました", {
            "value0": count,
          }),
        ),
      ),
    );
    setState(() => _loading = true);
    await _load();
  }

  Future<void> _add() async {
    final draft = await Navigator.of(context).push<AttendanceEntry>(
      MaterialPageRoute(builder: (_) => const AttendanceFormPage()),
    );
    final repository = _repository;
    if (draft == null || repository == null) return;
    try {
      final row = await repository.insert(draft.toJson());
      final saved = AttendanceEntry.fromJson(row);
      if (!mounted) return;
      setState(() => _entries.insert(0, saved));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("勤怠をクラウドに登録しました"))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("登録できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
  }

  void _showDetails(AttendanceEntry entry) {
    showTaskSheetPage<void>(
      pageTitle: SkoLanguageController.isEnglish ? "Work details" : "勤務詳細",
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.workerName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                SkoLanguageController.trParams("日付: {value0}", {
                  "value0": entry.date,
                }),
              ),
              Text(
                SkoLanguageController.trParams("現場: {value0}", {
                  "value0": entry.siteName,
                }),
              ),
              Text(
                SkoLanguageController.trParams("人工: {value0}", {
                  "value0": _formatNumber(entry.manDays),
                }),
              ),
              Text(
                SkoLanguageController.trParams("残業: {value0}h", {
                  "value0": _formatNumber(entry.overtimeHours),
                }),
              ),
              Text(
                SkoLanguageController.trParams("早出: {value0}h", {
                  "value0": _formatNumber(entry.earlyHours),
                }),
              ),
              Text(
                SkoLanguageController.trParams("夜間: {value0}h", {
                  "value0": _formatNumber(entry.nightHours),
                }),
              ),
              if (entry.allowanceYen != 0)
                Text(
                  SkoLanguageController.trParams("手当: ¥{value0}", {
                    "value0": entry.allowanceYen,
                  }),
                ),
              if (entry.notes.isNotEmpty)
                Text(
                  SkoLanguageController.trParams("備考: {value0}", {
                    "value0": entry.notes,
                  }),
                ),
              const SizedBox(height: 16),
              if (_canManageAttendanceEntries)
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await _delete(entry);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: Text(SkoLanguageController.tr("削除")),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(AttendanceEntry entry) async {
    final repository = _repository;
    if (repository == null) return;
    try {
      await repository.delete(entry.id);
      if (!mounted) return;
      setState(() => _entries.removeWhere((item) => item.id == entry.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("勤怠を削除しました"))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("削除できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(SkoLanguageController.tr(label)),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 42),
            const SizedBox(height: 12),
            Text(SkoLanguageController.tr("クラウドデータを読み込めませんでした")),
            const SizedBox(height: 8),
            Text(
              SkoLanguageController.tr(message),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(SkoLanguageController.tr("再試行")),
            ),
          ],
        ),
      ),
    );
  }
}

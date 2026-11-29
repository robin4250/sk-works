import '../../branding/company_logo_text113.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import 'tablet_receipt107_page.dart';

typedef EmployeeRecordsRequest113 =
    Future<Map<String, dynamic>> Function(
      String action,
      Map<String, dynamic> value,
    );

class EmployeeReceiptTask113 {
  EmployeeReceiptTask113._(
    this.requirementId,
    this.name,
    this.versionId,
    this.savedAt,
    this.stage,
    this.statusLabel,
    this.receiptAvailable,
    this.handoffId,
    this.continueAvailable,
  );
  final String requirementId, name, stage, statusLabel;
  final String? versionId, handoffId;
  final DateTime? savedAt;
  final bool receiptAvailable, continueAvailable;
  static const labels = {
    'not_started': '確認・仮登録待ち',
    'provisionally_signed': '仮登録済み・会社で本サイン待ち',
    'awaiting_company_ipad': '会社で本サイン待ち',
    'awaiting_trusted_render': '保存処理中・完了未確認',
    'employee_signed_waiting_other_signers': '本人の本サイン保存済み・ほかの署名待ち',
    'finally_registered': '本登録済み',
    'needs_reconfirmation': '書類が変更されました・再確認が必要',
    'needs_age_confirmation': '年齢の確認待ち',
    'outside_assigned_age_band': '対象年齢の確認が必要',
  };
  factory EmployeeReceiptTask113.parse(Map row) {
    final id = row['requirement_id'],
        name = row['name'],
        stage = row['stage'],
        version = row['version_id'],
        saved = row['saved_at'];
    if (id is! String ||
        id.isEmpty ||
        name is! String ||
        name.trim().isEmpty ||
        !labels.containsKey(stage) ||
        row['receipt_available'] is! bool ||
        (row['continue_available'] != null &&
            row['continue_available'] is! bool) ||
        (row['continue_available'] == true &&
            (row['handoff_id'] is! String ||
                (row['handoff_id'] as String).isEmpty ||
                version == null ||
                stage == 'finally_registered')) ||
        (version != null && (version is! String || version.isEmpty)) ||
        (row['receipt_available'] == true && version == null) ||
        (stage == 'finally_registered' && row['receipt_available'] != true) ||
        (row['status_label'] != null && row['status_label'] is! String)) {
      throw const FormatException('書類の保存状況を確認できません。');
    }
    final savedAt = saved is String ? DateTime.tryParse(saved) : null;
    if (saved != null && savedAt == null) {
      throw const FormatException('書類の保存日時を確認できません。');
    }
    return EmployeeReceiptTask113._(
      id,
      name,
      version as String?,
      savedAt,
      stage as String,
      (row['status_label'] as String?)?.trim().isNotEmpty == true
          ? row['status_label'] as String
          : labels[stage]!,
      row['receipt_available'] as bool,
      row['handoff_id'] as String?,
      row['continue_available'] == true,
    );
  }
  String? get savedAtLabel {
    final date = savedAt?.toUtc().add(const Duration(hours: 9));
    if (date == null) return null;
    String two(int v) => v.toString().padLeft(2, '0');
    return '保存：${date.year}/${two(date.month)}/${two(date.day)} ${two(date.hour)}:${two(date.minute)}（日本時間）';
  }
}

class EmployeeFormRecords113 {
  EmployeeFormRecords113._(this.workerName, this.tasks);
  final String workerName;
  final List<EmployeeReceiptTask113> tasks;
  factory EmployeeFormRecords113.parse(
    Map row, {
    required String companyId,
    required String workerId,
  }) {
    if (row['contract_version'] != 1 ||
        row['company_id'] != companyId ||
        row['worker_id'] != workerId ||
        row['worker_name'] is! String ||
        row['tasks'] is! List) {
      throw const FormatException('対象社員の書類を確認できません。');
    }
    final tasks = [
      for (final item in row['tasks'] as List)
        EmployeeReceiptTask113.parse(item as Map),
    ];
    if (tasks.map((e) => e.requirementId).toSet().length != tasks.length) {
      throw const FormatException('同じ書類の記録が重複しています。');
    }
    return EmployeeFormRecords113._(
      row['worker_name'] as String,
      List.unmodifiable(tasks),
    );
  }
}

Map<String, dynamic> validatedEmployeeReceipt113(
  Map<String, dynamic> row, {
  required String companyId,
  required String workerId,
  required String versionId,
}) {
  if (row['version_id'] != versionId) {
    throw const FormatException('指定した書類の版と一致しません。');
  }
  verifiedTabletReceipt107(row, companyId: companyId, workerId: workerId);
  return row;
}

class EmployeeFormReceipts113Page extends StatefulWidget {
  const EmployeeFormReceipts113Page({
    super.key,
    required this.companyId,
    required this.workerId,
    required this.request,
    required this.captureScope,
    required this.authChanges,
    this.isCurrentWorker,
    this.onContinue,
  });
  final String companyId, workerId;
  final EmployeeRecordsRequest113 request;
  final Future<bool Function()> Function() captureScope;
  final Stream<Object?> authChanges;
  final bool Function()? isCurrentWorker;
  final Future<void> Function(String handoffId)? onContinue;
  @override
  State<EmployeeFormReceipts113Page> createState() =>
      _EmployeeFormReceipts113PageState();
}

class _EmployeeFormReceipts113PageState
    extends State<EmployeeFormReceipts113Page> {
  EmployeeFormRecords113? _records;
  bool Function()? _lease;
  StreamSubscription<Object?>? _auth;
  bool _busy = true, _invalidated = false;
  String? _error;
  int _generation = 0;
  bool get _current =>
      mounted &&
      !_invalidated &&
      (_lease?.call() ?? false) &&
      (widget.isCurrentWorker?.call() ?? true);
  void _check() {
    if (!_current) throw StateError('対象社員・ログイン状態が変更されました。');
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _records = null;
    _auth?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant EmployeeFormReceipts113Page oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId ||
        oldWidget.workerId != widget.workerId) {
      _invalidate();
    }
  }

  void _invalidate() {
    if (!mounted) return;
    _generation++;
    final route = ModalRoute.of(context);
    if (route != null) {
      Navigator.of(context).popUntil((r) => identical(r, route));
    }
    setState(() {
      _records = null;
      _busy = false;
      _invalidated = true;
      _error = '対象社員・ログイン状態が変更されました。画面を閉じて開き直してください。';
    });
  }

  Future<void> _load() async {
    if (_invalidated) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _records = null;
    });
    try {
      _lease = await widget.captureScope();
      _check();
      _auth ??= widget.authChanges.listen((_) {
        if (!_current) _invalidate();
      });
      final row = await widget.request('records_workspace', {
        'worker_id': widget.workerId,
      });
      _check();
      final records = EmployeeFormRecords113.parse(
        row,
        companyId: widget.companyId,
        workerId: widget.workerId,
      );
      if (generation == _generation) setState(() => _records = records);
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '社員の署名記録を取得できません。会社・対象社員・書類の閲覧権限を確認してください。');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<Map<String, dynamic>> _read(EmployeeReceiptTask113 task) async {
    _check();
    final row = await widget.request('records_read', {
      'worker_id': widget.workerId,
      'version_id': task.versionId,
    });
    _check();
    return validatedEmployeeReceipt113(
      row,
      companyId: widget.companyId,
      workerId: widget.workerId,
      versionId: task.versionId!,
    );
  }

  Future<void> _open(EmployeeReceiptTask113 task) async {
    if (!_current || !task.receiptAvailable || task.versionId == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => TabletReceipt107Page(
          companyId: widget.companyId,
          workerId: widget.workerId,
          load: () => _read(task),
          captureScope: () async {
            _check();
            return () => _current;
          },
          authChanges: widget.authChanges,
        ),
      ),
    );
    if (_current) await _load();
  }

  Future<void> _continue(EmployeeReceiptTask113 task) async {
    final open = widget.onContinue;
    if (open == null ||
        !task.continueAvailable ||
        task.handoffId == null ||
        !_current) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      await open(task.handoffId!);
      _check();
      await _load();
    } catch (_) {
      if (mounted && !_invalidated) {
        setState(() {
          _busy = false;
          _error = '保存処理を再開できません。同じ署名担当者のログインと操作権限を確認してください。';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    return Scaffold(
      appBar: AppBar(
        title: const CompanyLogoText113('社員の署名記録'),
        actions: [
          IconButton(
            onPressed: _busy || _invalidated ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: '再読み込み',
          ),
        ],
      ),
      body: SafeArea(
        child: _busy
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (records != null) ...[
                    CompanyLogoText113(
                      records.workerName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const CompanyLogoText113(
                      '保存済みの署名PDFを確認できます。書類が変更された過去の記録は、現在の本登録完了として扱いません。',
                    ),
                    if (records.tasks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: CompanyLogoText113('この社員に割り当てられた入力・署名書類はありません。'),
                      ),
                    for (final task in records.tasks)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              CompanyLogoText113(
                                task.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              CompanyLogoText113(task.statusLabel),
                              if (task.savedAtLabel case final label?)
                                CompanyLogoText113(label),
                              if (task.continueAvailable &&
                                  widget.onContinue != null)
                                OutlinedButton(
                                  onPressed: _current
                                      ? () => _continue(task)
                                      : null,
                                  child: const CompanyLogoText113('この端末で保存処理を再開'),
                                ),
                              if (task.receiptAvailable)
                                OutlinedButton(
                                  onPressed: _current
                                      ? () => _open(task)
                                      : null,
                                  child: const CompanyLogoText113('保存済みの署名PDFを確認'),
                                )
                              else
                                const CompanyLogoText113('本サインPDFはまだ保存されていません。'),
                            ],
                          ),
                        ),
                      ),
                  ],
                  if (_error != null)
                    CompanyLogoText113(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

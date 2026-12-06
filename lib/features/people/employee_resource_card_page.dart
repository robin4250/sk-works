import '../../widgets/task_page.dart';

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import '../../international/language_switcher.dart';
import 'employee_resource_card_repository.dart';
import '../auth/sdk_session_replay_baseline.dart';
import '../auth/secondary_reset_session_guard.dart';

String _t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
String _newResourceId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// Delegated company resources use purpose-specific projections. The existing
/// complete management screens are available separately to administrators only.
class EmployeeResourceCardPage extends StatefulWidget {
  const EmployeeResourceCardPage({
    super.key,
    required this.companyId,
    this.repositoryOverride,
    this.onOpenAdministration,
  });
  final String companyId;
  final EmployeeResourceCardRepository? repositoryOverride;
  final VoidCallback? onOpenAdministration;
  @override
  State<EmployeeResourceCardPage> createState() => _ResourceState();
}

class _ResourceState extends State<EmployeeResourceCardPage>
    with WidgetsBindingObserver {
  EmployeeResourceCardRepository? _repo;
  EmployeeResourceCardSnapshot? _snapshot;
  StreamSubscription<AuthState>? _auth;
  String? _workerId, _error;
  bool _busy = true;
  _ResourceOperation? _picking, _saving;
  int _scopeEpoch = 0;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bind();
  }

  void _bind() {
    _repo =
        widget.repositoryOverride ??
        (SupabaseBackend.isInitialized
            ? EmployeeResourceCardRepository(
                SupabaseBackend.client,
                companyId: widget.companyId,
              )
            : null);
    if (_repo?.companyId != widget.companyId) {
      _repo = null;
    }
    _auth = _repo?.authChanges.listen((_) {
      if (!mounted) return;
      _scopeEpoch++;
      _picking = null;
      _saving = null;
      setState(() {
        _snapshot = null;
        _workerId = null;
      });
      _load();
    });
    _load();
  }

  @override
  void didUpdateWidget(EmployeeResourceCardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId ||
        oldWidget.repositoryOverride != widget.repositoryOverride) {
      unawaited(_repo?.closeQualificationAppend142());
      _auth?.cancel();
      _scopeEpoch++;
      _picking = null;
      _saving = null;
      _generation++;
      _snapshot = null;
      _workerId = null;
      _bind();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_repo?.closeQualificationAppend142());
    _auth?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _message(Object error) {
    if (error is EmployeeResourceOutcomeUnconfirmed) {
      if (_repo?.hasPendingQualificationPhoto142 == true) {
        return _t(
          '写真の保存結果が未確認です。「写真の保存結果を確認」を押してください。写真は再送しません。',
          'The photo result is unconfirmed. Use Check photo result; the photo will not be uploaded again.',
        );
      }
      return _t(
        '保存結果を確認できません。再送せず、再読み込みして保存済みの内容や申請状況を確認してください。',
        'The result could not be confirmed. Reload to check the saved data or request status before trying again.',
      );
    }
    if (error is StateError) {
      return SkoLanguageController.tr(error.message.toString());
    }
    return _t(
      '社員資格書類を確認できません。再読み込みしてください。',
      'Employee resources could not be verified. Reload to try again.',
    );
  }

  Future<void> _load() async {
    final generation = ++_generation;
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
      _snapshot = null;
    });
    try {
      if (_repo == null) {
        throw StateError(_t('ログイン状態を確認してください。', 'Check your login session.'));
      }
      final value = await _repo!.read();
      if (!mounted || generation != _generation) return;
      setState(() {
        _snapshot = value;
        if (!value.workers.any((w) => w['id'] == _workerId)) {
          _workerId = value.workers.isEmpty
              ? null
              : value.workers.first['id'] as String;
        }
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() {
          _snapshot = null;
          _workerId = null;
          _error = _message(e);
        });
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _busy = _saving != null);
      }
    }
  }

  _ResourceOperation _operation() => _ResourceOperation(
    _repo!,
    widget.companyId,
    _repo!.sessionKey,
    _scopeEpoch,
  );
  bool _current(_ResourceOperation operation) =>
      mounted &&
      identical(_repo, operation.repository) &&
      widget.companyId == operation.companyId &&
      _scopeEpoch == operation.epoch &&
      _repo!.sessionKey == operation.session;

  Future<void> _save(
    _ResourceOperation operation,
    Future<String?> Function() action,
  ) async {
    if (!_current(operation) || _saving != null) return;
    _saving = operation;
    _generation++; // A pre-save read must not overwrite the completed mutation.
    setState(() => _busy = true);
    try {
      final message = await action();
      if (!mounted || !_current(operation)) return;
      await _load();
      if (mounted && _current(operation) && message != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      if (_current(operation)) {
        setState(() {
          _snapshot = null;
          _error = _message(e);
        });
      }
    } finally {
      if (identical(_saving, operation)) _saving = null;
      if (_current(operation)) setState(() => _busy = false);
    }
  }

  Future<Map<String, dynamic>?> _form(
    String title,
    List<(String, String)> fields,
    Map<String, dynamic> initial,
  ) => showTaskPage<Map<String, dynamic>>(
    context: context,
    builder: (_) =>
        _ResourceEditDialog(title: title, fields: fields, initial: initial),
  );

  Future<void> _basic(Map<String, dynamic> row) async {
    final operation = _operation();
    final changes = await _form(_t('社員データの変更', 'Change employee details'), [
      ('name', _t('名前', 'Name')),
      ('employee_number', _t('社員番号', 'Employee number')),
      ('department', _t('部署', 'Department')),
      ('hire_date', _t('入社日（YYYY-MM-DD）', 'Hire date (YYYY-MM-DD)')),
    ], row);
    if (changes == null || !_current(operation)) return;
    await _save(operation, () async {
      final status = await operation.repository.saveBasic(row, changes);
      if (status == 'pending_existing') {
        return _t(
          '同内容の変更申請があります。承認状況を確認してください。',
          'An identical change request is already pending. Check its approval status.',
        );
      }
      return status == 'pending'
          ? _t(
              '変更を申請しました。人事担当者の承認をお待ちください。',
              'Your change request was sent. Please wait for personnel approval.',
            )
          : status == 'unchanged'
          ? _t('変更はありません。', 'No changes were made.')
          : _t('保存しました。', 'Saved.');
    });
  }

  Future<Map<String, dynamic>?> _choose(
    String title,
    List<Map<String, dynamic>> rows,
  ) => showDialog<Map<String, dynamic>>(
    context: context,
    builder: (c) => SimpleDialog(
      title: Text(title),
      children: [
        for (final r in rows)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, r),
            child: Text(r['name']?.toString() ?? ''),
          ),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_t('選択できる項目がありません。', 'No items are available.')),
          ),
      ],
    ),
  );
  bool _recordEditable(EmployeeResourceCardSnapshot snapshot, String? worker) =>
      snapshot.canEdit &&
      _repo?.hasPendingQualificationPhoto142 != true &&
      worker != null &&
      worker != snapshot.selfWorkerId &&
      snapshot.workers.any((w) => w['id'] == worker && w['status'] == 'active');

  Future<void> _qualification([Map<String, dynamic>? row]) async {
    final operation = _operation();
    final snap = _snapshot!, wid = _workerId;
    if (wid == null || !_recordEditable(snap, wid)) return;
    final master = row == null
        ? await _choose(
            _t('資格を選択', 'Choose a qualification'),
            snap.qualificationMasters
                .where((m) => m['is_active'] != false)
                .toList(),
          )
        : snap.qualificationMasters.singleWhere(
            (m) => m['id'] == row['qualification_master_id'],
          );
    if (master == null || !mounted || !_current(operation)) return;
    final changes = await _form(_t('資格情報', 'Qualification details'), [
      ('certificate_number', _t('資格番号', 'Certificate number')),
      ('issued_at', _t('交付日（YYYY-MM-DD）', 'Issue date (YYYY-MM-DD)')),
      ('expires_at', _t('有効期限（YYYY-MM-DD）', 'Expiry date (YYYY-MM-DD)')),
      ('issuer', _t('発行元', 'Issuer')),
    ], row ?? {});
    if (changes == null || !_current(operation)) return;
    await _save(operation, () async {
      await operation.repository.saveQualification(
        workerId: wid,
        id: row?['id'] ?? _newResourceId(),
        masterId: master['id'],
        expected: row,
        changes: changes,
      );
      return _t(
        '保存しました。写真は「写真を追加」から登録できます。',
        'Saved. Use the employee submission and review process to replace official photos.',
      );
    });
  }

  Future<void> _document([Map<String, dynamic>? row]) async {
    final operation = _operation();
    final snap = _snapshot!, wid = _workerId;
    if (wid == null || !_recordEditable(snap, wid)) return;
    final requirement = row == null
        ? await _choose(_t('書類を選択', 'Choose a document'), snap.requirements)
        : snap.requirements.singleWhere(
            (r) => r['id'] == row['requirement_id'],
          );
    if (requirement == null || !mounted || !_current(operation)) return;
    final status = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(_t('提出状況', 'Submission status')),
        children: [
          for (final item in [
            ('not_submitted', _t('未提出', 'Not submitted')),
            ('submitted', _t('提出済み', 'Submitted')),
            ('missing', _t('不足', 'Missing')),
            ('expired', _t('期限切れ', 'Expired')),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, item.$1),
              child: Text(item.$2),
            ),
        ],
      ),
    );
    if (status == null || !mounted || !_current(operation)) return;
    final changes = await _form(_t('書類情報', 'Document details'), [
      ('expires_at', _t('有効期限（YYYY-MM-DD）', 'Expiry date (YYYY-MM-DD)')),
    ], row ?? {});
    if (changes == null || !_current(operation)) return;
    await _save(operation, () async {
      await operation.repository.saveDocument(
        workerId: wid,
        id: row?['id'] ?? _newResourceId(),
        requirementId: requirement['id'],
        expected: row,
        changes: {...changes, 'status': status},
      );
      return _t('保存しました。', 'Saved.');
    });
  }

  bool _locked(Map<String, dynamic> row) =>
      row['original_verified'] == true ||
      row['status'] == 'verified' ||
      row['license_not_held'] == true;
  Future<void> _upload(
    Map<String, dynamic> row, {
    bool qualification = false,
  }) async {
    if (_picking != null || _busy) return;
    final operation = _operation();
    _picking = operation;
    try {
      await _pickAndUpload(row, operation, qualification: qualification);
    } catch (e) {
      if (_current(operation)) setState(() => _error = _message(e));
    } finally {
      if (identical(_picking, operation)) _picking = null;
    }
  }

  Future<void> _pickAndUpload(
    Map<String, dynamic> row,
    _ResourceOperation operation, {
    bool qualification = false,
  }) async {
    if (_busy || (!qualification && _locked(row))) return;
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'heic', 'heif'],
    );
    if (file == null ||
        !mounted ||
        !_current(operation) ||
        (qualification && _workerId != row['worker_id'])) {
      return;
    }
    final size = await file.length();
    if (!mounted || !_current(operation)) return;
    if (size == null || size < 1 || size > 10485760) {
      if (_current(operation)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                '10MB以内の写真またはPDFを選択してください。',
                'Choose an image or PDF no larger than 10 MB.',
              ),
            ),
          ),
        );
      }
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted || !_current(operation)) return;
    final mime = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'pdf': 'application/pdf',
      'heic': 'image/heic',
      'heif': 'image/heif',
    }[file.extension?.toLowerCase()];
    if (mime == null || bytes.isEmpty || bytes.length > 10485760) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t(
              '10MB以内の写真またはPDFを選択してください。',
              'Choose an image or PDF no larger than 10 MB.',
            ),
          ),
        ),
      );
      return;
    }
    await _save(operation, () async {
      if (qualification) {
        if (_workerId != row['worker_id']) return null;
        await operation.repository.uploadQualificationPhoto142(
          row,
          bytes,
          mime,
          isCurrent: () => _current(operation) && _workerId == row['worker_id'],
        );
        return _t('資格の写真を追加しました。', 'Qualification photo added.');
      }
      await operation.repository.upload(row, bytes, mime);
      return _t('書類を保存しました。', 'Document saved.');
    });
  }

  Future<void> _resumeQualificationPhoto142() async {
    if (_busy || _repo?.hasPendingQualificationPhoto142 != true) return;
    final operation = _operation();
    await _save(operation, () async {
      await operation.repository.resumeQualificationPhoto142();
      return _t('資格の写真を追加しました。', 'Qualification photo added.');
    });
  }

  Widget _photoRecovery142() => OutlinedButton.icon(
    key: const ValueKey('qualification-photo-result142'),
    onPressed: _busy ? null : _resumeQualificationPhoto142,
    icon: const Icon(Icons.fact_check_outlined),
    label: Text(_t('写真の保存結果を確認', 'Check photo result')),
  );

  Future<void> _publication() async {
    if (_busy) return;
    final operation = _operation();
    setState(() => _busy = true);
    try {
      final options = await operation.repository.publicationOptions();
      if (!mounted || !_current(operation)) return;
      final row = await _choose(
        _t('カード利用者への公開設定', 'Documents visible to card users'),
        options,
      );
      if (row == null || !mounted || !_current(operation)) return;
      var published = row['effective_published'] == true;
      final accepted = await showDialog<bool>(
        context: context,
        builder: (c) => StatefulBuilder(
          builder: (c, set) => AlertDialog(
            title: Text(row['name'] as String),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: published,
                  onChanged: (v) => set(() => published = v == true),
                  title: Text(
                    _t(
                      'このカードの利用者に公開する',
                      'Make visible to people with this card',
                    ),
                  ),
                ),
                Text(
                  _t(
                    '資格・書類の内容を確認し、カード利用者に公開するものを選択してください。',
                    'Review the contents and choose which qualifications and documents card users may see.',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(_t('キャンセル', 'Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(_t('保存', 'Save')),
              ),
            ],
          ),
        ),
      );
      if (!mounted || !_current(operation)) return;
      if (accepted == true) {
        await operation.repository.publish(row, published);
      }
      if (_current(operation)) await _load();
    } catch (e) {
      if (_current(operation)) setState(() => _error = _message(e));
    } finally {
      if (_current(operation)) setState(() => _busy = false);
    }
  }

  Widget _files(String kind, Map<String, dynamic> row) => Wrap(
    spacing: 8,
    children: [
      for (final (index, path) in EmployeeResourceCardRepository.paths(
        row,
      ).indexed)
        TextButton.icon(
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text('${_t('写真・PDF', 'Image / PDF')} ${index + 1}'),
          onPressed: _busy
              ? null
              : () async {
                  final operation = _operation();
                  try {
                    await operation.repository.verifyFile(kind, row, path);
                    if (!mounted || !_current(operation)) return;
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => EmployeeResourceFilePage(
                          repository: operation.repository,
                          kind: kind,
                          row: row,
                          path: path,
                        ),
                      ),
                    );
                    if (_current(operation)) await _load();
                  } catch (e) {
                    if (_current(operation)) {
                      setState(() => _error = _message(e));
                    }
                  }
                },
        ),
    ],
  );
  Future<void> _openAdministration() async {
    if (_busy || widget.onOpenAdministration == null) return;
    final operation = _operation();
    setState(() => _busy = true);
    try {
      final fresh = await operation.repository.read();
      if (!mounted || !_current(operation)) return;
      if (!fresh.administrator) throw StateError('管理者のみ設定できます。');
      widget.onOpenAdministration?.call();
    } catch (e) {
      if (_current(operation)) {
        setState(() {
          _snapshot = null;
          _error = _message(e);
        });
      }
    } finally {
      if (_current(operation)) setState(() => _busy = false);
    }
  }

  String _status(Object? value) => switch (value) {
    'not_submitted' => _t('未提出', 'Not submitted'),
    'submitted' => _t('提出済み', 'Submitted'),
    'missing' => _t('不足', 'Missing'),
    'expired' => _t('期限切れ', 'Expired'),
    'verified' => _t('確認済み', 'Verified'),
    _ => '',
  };
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final s = _snapshot;
    final workers = s?.workers ?? const <Map<String, dynamic>>[];
    final worker = workers.where((w) => w['id'] == _workerId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('社員資格書類', 'Employee records and documents')),
        bottom: skoLanguageAppBarBottom(context),
        actions: [
          IconButton(
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: _t('再読み込み', 'Reload'),
          ),
        ],
      ),
      body: _busy && s == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!),
                    if (_repo?.hasPendingQualificationPhoto142 == true)
                      _photoRecovery142(),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _busy ? null : _load,
                      child: Text(_t('再読み込み', 'Reload')),
                    ),
                  ],
                ),
              ),
            )
          : s == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_repo?.hasPendingQualificationPhoto142 == true)
                  _photoRecovery142(),
                Text(
                  s.canEdit ? _t('編集OK', 'Can edit') : _t('閲覧のみ', 'Read only'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                if (s.administrator)
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _publication,
                        icon: const Icon(Icons.visibility_outlined),
                        label: Text(
                          _t('公開する書類を選択', 'Choose visible documents'),
                        ),
                      ),
                      if (widget.onOpenAdministration != null)
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _openAdministration,
                          icon: const Icon(Icons.manage_accounts_outlined),
                          label: Text(
                            _t('管理者用の全データを開く', 'Open full administration'),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey(_workerId),
                  initialValue: _workerId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: _t('従業員', 'Employee')),
                  items: [
                    for (final w in workers)
                      DropdownMenuItem(
                        value: w['id'] as String,
                        child: Text(w['name']?.toString() ?? ''),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _workerId = v),
                ),
                if (worker != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            worker['name']?.toString() ?? '',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          for (final f in [
                            ('phone', _t('電話番号', 'Phone')),
                            ('employee_number', _t('社員番号', 'Employee number')),
                            ('department', _t('部署', 'Department')),
                            ('hire_date', _t('入社日', 'Hire date')),
                          ])
                            if (worker[f.$1] != null && worker[f.$1] != '')
                              Text('${f.$2}: ${worker[f.$1]}'),
                          if (s.canEdit)
                            TextButton.icon(
                              onPressed: _busy ? null : () => _basic(worker),
                              icon: const Icon(Icons.edit_outlined),
                              label: Text(
                                _t(
                                  '基本情報の変更を申請',
                                  'Request a basic-details change',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _t('従業員資格', 'Qualifications'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (_recordEditable(s, _workerId))
                        IconButton(
                          onPressed: _busy ? null : () => _qualification(),
                          icon: const Icon(Icons.add),
                          tooltip: _t('資格を追加', 'Add qualification'),
                        ),
                    ],
                  ),
                  for (final q in s.qualifications.where(
                    (q) => q['worker_id'] == _workerId,
                  ))
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.qualificationMasters
                                  .singleWhere(
                                    (m) =>
                                        m['id'] == q['qualification_master_id'],
                                  )['name']
                                  .toString(),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            for (final f in [
                              (
                                'certificate_number',
                                _t('資格番号', 'Certificate number'),
                              ),
                              ('issued_at', _t('交付日', 'Issued')),
                              ('expires_at', _t('有効期限', 'Expires')),
                              ('issuer', _t('発行元', 'Issuer')),
                            ])
                              if (q[f.$1] != null && q[f.$1] != '')
                                Text('${f.$2}: ${q[f.$1]}'),
                            _files('qualification', q),
                            if (_recordEditable(s, q['worker_id'] as String) &&
                                q['can_edit'] == true)
                              OutlinedButton.icon(
                                key: ValueKey(
                                  'qualification-photo-add142-${q['id']}',
                                ),
                                onPressed: _busy
                                    ? null
                                    : () => _upload(q, qualification: true),
                                icon: const Icon(
                                  Icons.add_photo_alternate_outlined,
                                ),
                                label: Text(_t('写真を追加', 'Add photo')),
                              ),
                            if (s.canEdit && q['can_edit'] == true)
                              TextButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _qualification(q),
                                icon: const Icon(Icons.edit_outlined),
                                label: Text(
                                  _t('資格情報を編集', 'Edit qualification details'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _t('必要書類', 'Required documents'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (_recordEditable(s, _workerId))
                        IconButton(
                          onPressed: _busy ? null : () => _document(),
                          icon: const Icon(Icons.add),
                          tooltip: _t('書類を追加', 'Add document'),
                        ),
                    ],
                  ),
                  if (s.requirements.isEmpty)
                    Text(
                      _t(
                        '管理者が公開した書類はありません。',
                        'No documents have been published by the administrator.',
                      ),
                    ),
                  for (final d in s.documents.where(
                    (d) => d['worker_id'] == _workerId,
                  ))
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.requirements
                                  .singleWhere(
                                    (r) => r['id'] == d['requirement_id'],
                                  )['name']
                                  .toString(),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              d['license_not_held'] == true
                                  ? _t(
                                      '免許証未所持（本人申告）',
                                      'No driver’s license (self-reported)',
                                    )
                                  : _status(d['status']),
                            ),
                            if (d['expires_at'] != null)
                              Text(
                                '${_t('有効期限', 'Expires')}: ${d['expires_at']}',
                              ),
                            _files('document', d),
                            if (s.canEdit &&
                                d['can_edit'] == true &&
                                !_locked(d))
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _document(d),
                                    icon: const Icon(Icons.edit_outlined),
                                    label: Text(
                                      _t('書類情報を編集', 'Edit document details'),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: _busy ? null : () => _upload(d),
                                    icon: const Icon(
                                      Icons.upload_file_outlined,
                                    ),
                                    label: Text(
                                      _t('写真・PDFを登録', 'Add image / PDF'),
                                    ),
                                  ),
                                ],
                              ),
                            if (s.canEdit &&
                                _locked(d) &&
                                d['license_not_held'] != true)
                              Text(
                                _t(
                                  '確認済み原本の変更は、既存の訂正手続きから申請してください。',
                                  'Use the existing correction process to change a verified original.',
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ] else
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _t('対象の従業員がいません。', 'No employees are available.'),
                    ),
                  ),
                const SizedBox(height: 32),
              ],
            ),
    );
  }
}

/// Every preview, print and share asks the server for the current document.
/// No signed URL or retained download cache is used.
class EmployeeResourceFilePage extends StatefulWidget {
  const EmployeeResourceFilePage({
    super.key,
    required this.repository,
    required this.kind,
    required this.row,
    required this.path,
  });
  final EmployeeResourceCardRepository repository;
  final String kind, path;
  final Map<String, dynamic> row;
  @override
  State<EmployeeResourceFilePage> createState() => _FileState();
}

class _FileState extends State<EmployeeResourceFilePage> {
  StreamSubscription<AuthState>? _auth;
  late final Session? _capturedSession;
  late final String? _capturedIdentity;
  bool _revoked = false;
  void _revoke() {
    if (mounted && !_revoked) setState(() => _revoked = true);
  }

  bool get _current =>
      mounted &&
      !_revoked &&
      _capturedSession != null &&
      !_capturedSession.isExpired &&
      identical(
        _capturedSession,
        widget.repository.client.auth.currentSession,
      ) &&
      _capturedIdentity != null &&
      _capturedIdentity ==
          SecondaryResetSessionGuard.identityOf(
            widget.repository.client.auth.currentSession,
          );
  @override
  void initState() {
    super.initState();
    _capturedSession = widget.repository.client.auth.currentSession;
    _capturedIdentity = SecondaryResetSessionGuard.identityOf(_capturedSession);
    _revoked =
        _capturedSession == null ||
        _capturedSession.isExpired ||
        _capturedIdentity == null;
    final replay = SdkSessionReplayBaseline(_capturedSession);
    _auth = widget.repository.authChanges.listen(
      (event) {
        if (replay.consume(event, widget.repository.client.auth.currentSession)) {
          return;
        }
        _revoke();
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
    unawaited(Future<void>.value().then((_) => replay.close()));
  }

  @override
  void didUpdateWidget(EmployeeResourceFilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.repository, widget.repository) ||
        oldWidget.kind != widget.kind ||
        oldWidget.path != widget.path ||
        !identical(oldWidget.row, widget.row)) {
      _revoke();
    }
  }

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }

  Future<Uint8List> _pdf(PdfPageFormat format) async {
    if (!_current) throw StateError('Document session changed');
    final bytes = await widget.repository.download(
      widget.kind,
      widget.row,
      widget.path,
    );
    if (!_current) throw StateError('Document session changed');
    Uint8List pdfBytes;
    if (bytes.length >= 5 && String.fromCharCodes(bytes.take(5)) == '%PDF-') {
      pdfBytes = bytes;
    } else {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      if (png == null) throw StateError('Image format unavailable');
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: format,
          build: (_) => pw.Center(
            child: pw.Image(
              pw.MemoryImage(png.buffer.asUint8List()),
              fit: pw.BoxFit.contain,
            ),
          ),
        ),
      );
      pdfBytes = await doc.save();
    }
    if (!_current) throw StateError('Document session changed');
    await widget.repository.verifyFile(widget.kind, widget.row, widget.path);
    if (!_current) throw StateError('Document session changed');
    return pdfBytes;
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('写真・PDF', 'Image / PDF')),
        bottom: skoLanguageAppBarBottom(context),
      ),
      body: _revoked
          ? Center(
              child: Text(
                _t(
                  'ログイン情報が変更されました。開き直してください。',
                  'Your session changed. Reopen this document.',
                ),
              ),
            )
          : PdfPreview(
              build: _pdf,
              pdfFileName: 'SKO-document-${widget.row['id']}.pdf',
              onError: (_, __) => Center(
                child: Text(
                  _t(
                    '書類を確認できません。権限と保存済みの内容を確認してください。',
                    'The document could not be verified. Check your access and reload.',
                  ),
                ),
              ),
            ),
    );
  }
}

class _ResourceEditDialog extends StatefulWidget {
  const _ResourceEditDialog({
    required this.title,
    required this.fields,
    required this.initial,
  });
  final String title;
  final List<(String, String)> fields;
  final Map<String, dynamic> initial;
  @override
  State<_ResourceEditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_ResourceEditDialog> {
  final _key = GlobalKey<FormState>();
  late final _controllers = {
    for (final f in widget.fields)
      f.$1: TextEditingController(text: widget.initial[f.$1]?.toString() ?? ''),
  };
  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TaskPage(
    title: Text(widget.title),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _key,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: _controllers[f.$1],
                    decoration: InputDecoration(labelText: f.$2),
                    maxLines: f.$1 == 'notes' ? 3 : 1,
                    validator: (v) {
                      if (f.$1 == 'name' && (v ?? '').trim().isEmpty) {
                        return _t('名前を入力してください。', 'Enter a name.');
                      }
                      if (const {
                            'hire_date',
                            'issued_at',
                            'expires_at',
                          }.contains(f.$1) &&
                          (v ?? '').isNotEmpty &&
                          (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v!) ||
                              DateTime.tryParse(v) == null ||
                              DateTime.tryParse(v)!
                                      .toIso8601String()
                                      .substring(0, 10) !=
                                  v)) {
                        return _t(
                          '日付はYYYY-MM-DDで入力してください。',
                          'Use YYYY-MM-DD for dates.',
                        );
                      }
                      return null;
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(_t('キャンセル', 'Cancel')),
      ),
      FilledButton(
        onPressed: () {
          if (_key.currentState?.validate() != true) return;
          Navigator.pop(context, {
            for (final f in widget.fields)
              f.$1: _controllers[f.$1]!.text.trim().isEmpty
                  ? null
                  : _controllers[f.$1]!.text.trim(),
          });
        },
        child: Text(_t('送信', 'Submit')),
      ),
    ],
  );
}

class _ResourceOperation {
  const _ResourceOperation(
    this.repository,
    this.companyId,
    this.session,
    this.epoch,
  );
  final EmployeeResourceCardRepository repository;
  final String companyId, session;
  final int epoch;
}

import '../document_scan/document_scan129.dart';
import 'warehouse_stamp_library117.dart';
import 'dart:typed_data';
import 'package:url_launcher/url_launcher.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'document_editor87.dart';
import 'document_warehouse_help87.dart';
import 'document_reader87.dart';
import 'document_image_cache88.dart';
import 'document_permissions87.dart';
import 'document_standard_template_page87.dart';
import 'document_scope_page87.dart';
import 'document_warehouse_repository87.dart';

class DocumentWarehousePage87 extends StatefulWidget {
  const DocumentWarehousePage87({
    super.key,
    required this.repository,
    this.employeeOnly = false,
    this.companyId,
    this.employeeWorkerId,
  });
  final DocumentWarehouseRepository87 repository;
  final bool employeeOnly;
  final String? companyId;
  final String? employeeWorkerId;
  @override
  State<DocumentWarehousePage87> createState() =>
      _DocumentWarehousePage87State();
}

class _DocumentWarehousePage87State extends State<DocumentWarehousePage87> {
  WarehouseSnapshot87? _value;
  String? _error;
  bool _busy = false, _trash = false;
  int _tab = 0;
  @override
  void initState() {
    super.initState();
    widget.repository.addListener(_scope);
    if (widget.employeeOnly) _tab = 1;
    _load();
  }

  void _scope() {
    try {
      widget.repository.requireCurrent();
    } catch (_) {
      if (mounted) {
        setState(() {
          _value = null;
          _error = warehouseText87(
            '会社・権限が変更されました。開き直してください。',
            'Company or access changed. Reopen this page.',
          );
        });
      }
    }
  }

  @override
  void dispose() {
    widget.repository.removeListener(_scope);
    _value = null;
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final v = await widget.repository.load();
      widget.repository.requireCurrent();
      if (mounted) {
        setState(() {
          _value = v;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _value = null;
          _error = warehouseText87(
            '書類倉庫を取得できません。再読み込みしてください。',
            'Unable to load the warehouse. Reload to verify access.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _action(Future<void> Function() run) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      widget.repository.requireCurrent();
      await run();
      await _load();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = warehouseText87(
            '保存結果を確認できません。再送せず再読み込みで確認してください。',
            'Save status is uncertain. Reload to check before retrying.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addPdf() async {
    final camera = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.upload_file),
              title: Text(warehouseText87('PDFファイルを追加', 'Add PDF file')),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.document_scanner),
              title: Text(
                warehouseText87('カメラで書類をスキャン', 'Scan document with camera'),
              ),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (camera == null || !mounted) return;
    if (!camera) {
      await _template();
      return;
    }
    try {
      widget.repository.requireCurrent();
      final scan = await Navigator.of(context).push<DocumentScan129>(
        MaterialPageRoute(
          builder: (_) => DocumentScopePage87(
            repository: widget.repository,
            child: _ScanStart129(widget.repository),
          ),
        ),
      );
      if (scan == null || !mounted) return;
      widget.repository.requireCurrent();
      final name = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => DocumentScopePage87(
            repository: widget.repository,
            child: _NamePage87(name: ''),
          ),
        ),
      );
      if (name == null || !mounted) return;
      await _action(() async {
        await widget.repository.saveTemplate(name: name, pdf: scan.pdf);
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = warehouseText87(
            'スキャンできませんでした。カメラの許可と書類を確認してください。',
            'Unable to scan. Check camera permission and the document.',
          ),
        );
      }
    }
  }

  Future<void> _template([WarehouseEntry87? old]) async {
    final name = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => DocumentScopePage87(
          repository: widget.repository,
          child: _NamePage87(name: old?.name ?? ''),
        ),
      ),
    );
    if (name == null || !mounted) return;
    widget.repository.requireCurrent();
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (f == null || !mounted) return;
    final bytes = await f.readAsBytes();
    if (bytes.length > 20 * 1024 * 1024) return;
    await _action(() async {
      await widget.repository.saveTemplate(prior: old, name: name, pdf: bytes);
    });
  }

  Future<void> _open(WarehouseEntry87 entry) async {
    final v = _value;
    if (v == null || _trash) return;
    try {
      entry = _tab == 0
          ? await widget.repository.templateVersion(entry.id, entry.version)
          : await widget.repository.readDraft(entry.id, entry.version);
      widget.repository.requireCurrent();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = warehouseText87(
            '書類の現在の版・権限を確認できません。',
            'Unable to verify the document version and access.',
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    if (_tab == 1 && entry.assetId.isEmpty && !entry.canEdit) {
      setState(
        () => _error = warehouseText87(
          '入力途中の書類です。完成PDFはまだありません。編集を許可された担当者へ確認してください。',
          'This document is incomplete and has no completed PDF. Contact an authorized editor.',
        ),
      );
      return;
    }
    if (_tab == 1 && (widget.employeeOnly || !entry.canEdit)) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              DocumentReader87(repository: widget.repository, entry: entry),
        ),
      );
      return;
    }
    if (_tab == 0) {
      final use = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => DocumentReader87(
            repository: widget.repository,
            entry: entry,
            kind: 'template',
            chooseEmployee: v.permits('draft_create'),
          ),
        ),
      );
      if (use != true || !mounted) return;
      widget.repository.requireCurrent();
    }
    WarehouseEntry87 template = entry;
    String? wid = entry.workerId;
    if (_tab == 1) {
      final matches = v.templates.where(
        (t) => t.id == entry.templateId && t.version == entry.templateVersion,
      );
      if (matches.length == 1 && matches.single.elements.isNotEmpty) {
        template = matches.single;
      } else {
        try {
          template = await widget.repository.templateVersion(
            entry.templateId!,
            entry.templateVersion!,
          );
          widget.repository.requireCurrent();
        } catch (_) {
          if (mounted) {
            setState(
              () => _error = warehouseText87(
                '保存時のひな型を取得できません。開き直してください。',
                'Unable to retrieve the original template version. Reopen this page.',
              ),
            );
          }
          return;
        }
      }
    }
    if (!mounted) return;
    if (_tab == 0) {
      wid = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => DocumentScopePage87(
            repository: widget.repository,
            child: _WorkerPage87(workers: v.workers),
          ),
        ),
      );
    }
    if ((_tab == 0 && wid == null) || !mounted) return;
    if (wid == '__company__') wid = null;
    widget.repository.requireCurrent();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DocumentEditor87(
          repository: widget.repository,
          template: template,
          workerId: wid,
          draft: _tab == 1 ? entry : null,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<bool> _confirm(String title) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(warehouseText87('戻る', 'Back')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(warehouseText87('実行', 'Confirm')),
            ),
          ],
        ),
      ) ??
      false;
  @override
  Widget build(BuildContext context) {
    final v = _value;
    final rows =
        (_tab == 0 ? v?.templates : v?.drafts)
            ?.where(
              (e) =>
                  e.trashed == _trash &&
                  (!widget.employeeOnly ||
                      e.shared && e.workerId == widget.employeeWorkerId),
            )
            .toList() ??
        <WarehouseEntry87>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.employeeOnly
              ? warehouseText87(
                  '会社から共有された書類',
                  'Documents shared by your company',
                )
              : warehouseText87('書類倉庫（ひな型）', 'Document warehouse (templates)'),
        ),
        actions: [
          IconButton(
            tooltip: warehouseText87(
              'iPad書類署名（PDFを選んで端末に保存）',
              'iPad document signatures (choose PDFs and save to device)',
            ),
            icon: const Icon(Icons.draw_outlined),
            onPressed: () async {
              widget.repository.requireCurrent();
              await launchUrl(
                Uri.parse('https://skojapan.com/employee-sign/'),
                mode: LaunchMode.externalApplication,
              );
            },
          ),
          if (!widget.employeeOnly && v?.permits('manage_permissions') == true)
            IconButton(
              tooltip: warehouseText87('倉庫の担当者権限', 'Warehouse permissions'),
              onPressed: _busy
                  ? null
                  : () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DocumentPermissions87(
                            repository: widget.repository,
                          ),
                        ),
                      );
                      if (mounted) await _load();
                    },
              icon: const Icon(Icons.manage_accounts_outlined),
            ),
          if (!widget.employeeOnly && v?.permits('stamp_use') == true)
            IconButton(
              tooltip: warehouseText87(
                '印鑑一覧・背景切り抜きPNG保存',
                'Stamp library / transparent PNG',
              ),
              icon: const Icon(Icons.photo_library_outlined),
              onPressed: _busy
                  ? null
                  : () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => WarehouseStampLibrary117(
                            repository: widget.repository,
                          ),
                        ),
                      );
                      if (mounted) await _load();
                    },
            ),
          if (!widget.employeeOnly && v?.permits('stamp_register') == true)
            IconButton(
              tooltip: warehouseText87('会社設定の印鑑を倉庫へ登録', 'Import company stamp'),
              onPressed: _busy
                  ? null
                  : () => _action(() => widget.repository.importCompanyStamp()),
              icon: const Icon(Icons.approval_outlined),
            ),
          IconButton(
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          if (!widget.employeeOnly)
            IconButton(
              tooltip: warehouseText87('ゴミ箱', 'Trash'),
              onPressed: () => setState(() => _trash = !_trash),
              icon: Icon(_trash ? Icons.delete : Icons.delete_outline),
            ),
        ],
      ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (!widget.employeeOnly)
            SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  label: Text(warehouseText87('ひな型', 'Templates')),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text(warehouseText87('従業員別書類', 'Employee documents')),
                ),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.single),
            ),
          ExpansionTile(
            title: Text(DocumentWarehouseHelp87.title),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  warehouseText87(
                    'ひな型→従業員→入力・確認→非公開保存→明示的に共有／印刷。既存の注文書・請書の一覧とは別です。ひな型の変更は保存済み書類を変更しません。',
                    'Template → employee → edit and review → save privately → explicitly share or print. Existing orders and acknowledgements remain in their own lists. Template changes do not alter saved documents.',
                  ),
                ),
              ),
            ],
          ),
          if (_error != null) Text(_error!),
          if (_trash)
            Text(warehouseText87('ゴミ箱（復元できます）', 'Trash (restorable)')),
          if (v != null && rows.isEmpty && !_busy)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                warehouseText87('登録された書類はありません', 'No documents registered'),
              ),
            ),
          if (!widget.employeeOnly &&
              _tab == 0 &&
              !_trash &&
              v?.permits('template_create') == true)
            OutlinedButton.icon(
              icon: const Icon(Icons.post_add),
              label: Text(warehouseText87('標準書式から追加', 'Add a standard form')),
              onPressed: _busy
                  ? null
                  : () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DocumentStandardTemplatePage87(
                            includeSumidaEmployment35:
                                widget.companyId ==
                                '0f117273-0a06-4a2f-85ec-720a3c9f4cf4',
                            repository: widget.repository,
                          ),
                        ),
                      );
                      if (mounted) await _load();
                    },
            ),
          if (widget.repository.hasMore)
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      try {
                        final next = await widget.repository.loadMore();
                        if (mounted) setState(() => _value = next);
                      } catch (_) {
                        if (mounted) {
                          setState(
                            () => _error = warehouseText87(
                              '一覧が変更されました。再読み込みしてください。',
                              'The list changed. Reload before continuing.',
                            ),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _busy = false);
                      }
                    },
              child: Text(warehouseText87('さらに表示', 'Load more')),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: rows.length,
              itemBuilder: (_, i) {
                final e = rows[i];
                return ListTile(
                  leading: SizedBox(
                    width: 44,
                    height: 60,
                    child: e.thumbnailId == null
                        ? const Icon(Icons.picture_as_pdf)
                        : _PrivateThumbnail87(
                            repository: widget.repository,
                            id: e.thumbnailId!,
                          ),
                  ),
                  title: Text(e.name),
                  subtitle: Text(
                    'v${e.version} ${e.shared ? warehouseText87('本人へ共有済み', 'Shared with employee') : warehouseText87('非公開', 'Private')}',
                  ),
                  onTap: _busy || _trash ? null : () => _open(e),
                  trailing:
                      widget.employeeOnly ||
                          !(v?.permissions.any(
                                {
                                  'template_edit',
                                  'template_trash',
                                  'draft_trash',
                                  'share',
                                  'manage_permissions',
                                }.contains,
                              ) ??
                              false)
                      ? null
                      : PopupMenuButton<String>(
                          onSelected: (a) async {
                            if (a == 'rename') {
                              final n = await Navigator.of(context)
                                  .push<String>(
                                    MaterialPageRoute(
                                      builder: (_) => DocumentScopePage87(
                                        repository: widget.repository,
                                        child: _NamePage87(name: e.name),
                                      ),
                                    ),
                                  );
                              if (n != null) {
                                await _action(
                                  () => widget.repository.rename(e, n),
                                );
                              }
                            }
                            if (!mounted || !context.mounted) return;
                            if (a == 'layout') {
                              final full = await widget.repository
                                  .templateVersion(e.id, e.version);
                              widget.repository.requireCurrent();
                              if (!mounted || !context.mounted) return;
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => DocumentEditor87(
                                    repository: widget.repository,
                                    template: full,
                                    templateMode: true,
                                  ),
                                ),
                              );
                              await _load();
                            }
                            if (a == 'permissions') {
                              final full = await widget.repository.readDraft(
                                e.id,
                                e.version,
                              );
                              if (!mounted || !context.mounted) return;
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => DocumentPermissions87(
                                    repository: widget.repository,
                                    draft: full,
                                  ),
                                ),
                              );
                              if (mounted) await _load();
                            }
                            if (a == 'replace-standard') {
                              if (!mounted || !context.mounted) return;
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => DocumentStandardTemplatePage87(
                                    repository: widget.repository,
                                    replacement: e,
                                    includeSumidaEmployment35:
                                        widget.companyId ==
                                        '0f117273-0a06-4a2f-85ec-720a3c9f4cf4',
                                  ),
                                ),
                              );
                              if (mounted) await _load();
                            }
                            if (a == 'replace') await _template(e);
                            if (a == 'trash' &&
                                await _confirm(
                                  warehouseText87(
                                    'ゴミ箱へ移動しますか？',
                                    'Move to trash?',
                                  ),
                                )) {
                              await _action(
                                () => widget.repository.trash(e, true),
                              );
                            }
                            if (a == 'restore') {
                              await _action(
                                () => widget.repository.trash(e, false),
                              );
                            }
                            if (a == 'share' &&
                                await _confirm(
                                  warehouseText87(
                                    'この版を対象本人へ共有しますか？',
                                    'Share this version with this employee?',
                                  ),
                                )) {
                              await _action(
                                () => widget.repository.share(e, true),
                              );
                            }
                            if (a == 'revoke') {
                              await _action(
                                () => widget.repository.share(e, false),
                              );
                            }
                          },
                          itemBuilder: (_) => [
                            if (_trash &&
                                v?.permits(
                                      _tab == 0
                                          ? 'template_trash'
                                          : 'draft_trash',
                                    ) ==
                                    true)
                              PopupMenuItem(
                                value: 'restore',
                                child: Text(warehouseText87('復元', 'Restore')),
                              ),
                            if (!_trash &&
                                _tab == 0 &&
                                v?.permits('template_edit') == true) ...[
                              PopupMenuItem(
                                value: 'rename',
                                child: Text(warehouseText87('名前変更', 'Rename')),
                              ),
                              PopupMenuItem(
                                value: 'layout',
                                child: Text(
                                  warehouseText87(
                                    '文字欄・印鑑の配置',
                                    'Edit fields and stamp placement',
                                  ),
                                ),
                              ),
                              PopupMenuItem(
                                value: 'replace-standard',
                                child: Text(
                                  warehouseText87(
                                    '標準書式で更新（新しい版）',
                                    'Update from standard form (new version)',
                                  ),
                                ),
                              ),
                              PopupMenuItem(
                                value: 'replace',
                                child: Text(
                                  warehouseText87(
                                    'PDF差し替え（新しい版）',
                                    'Replace PDF (new version)',
                                  ),
                                ),
                              ),
                            ],
                            if (!_trash &&
                                _tab == 1 &&
                                v?.permits('manage_permissions') == true)
                              PopupMenuItem(
                                value: 'permissions',
                                child: Text(
                                  warehouseText87(
                                    'この下書きの担当者',
                                    'Handlers for this draft',
                                  ),
                                ),
                              ),
                            if (!_trash &&
                                _tab == 1 &&
                                v?.permits('share') == true &&
                                e.workerId != null &&
                                e.assetId.isNotEmpty)
                              PopupMenuItem(
                                value: e.shared ? 'revoke' : 'share',
                                child: Text(
                                  e.shared
                                      ? warehouseText87(
                                          '共有解除',
                                          'Revoke sharing',
                                        )
                                      : warehouseText87(
                                          '本人へ共有',
                                          'Share with employee',
                                        ),
                                ),
                              ),
                            if (!_trash &&
                                v?.permits(
                                      _tab == 0
                                          ? 'template_trash'
                                          : 'draft_trash',
                                    ) ==
                                    true)
                              PopupMenuItem(
                                value: 'trash',
                                child: Text(
                                  warehouseText87('ゴミ箱へ', 'Move to trash'),
                                ),
                              ),
                          ],
                        ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton:
          _tab == 0 && !_trash && v?.permits('template_create') == true
          ? FloatingActionButton.extended(
              onPressed: _busy ? null : () => _addPdf(),
              icon: const Icon(Icons.add),
              label: Text(warehouseText87('PDFを追加', 'Add PDF')),
            )
          : null,
    );
  }
}

class _NamePage87 extends StatefulWidget {
  const _NamePage87({required this.name});
  final String name;
  @override
  State<_NamePage87> createState() => _NamePage87State();
}

class _NamePage87State extends State<_NamePage87> {
  late final _c = TextEditingController(text: widget.name);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(warehouseText87('書類名', 'Document name'))),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(controller: _c, maxLength: 120, autofocus: true),
          FilledButton(
            onPressed: () {
              if (_c.text.trim().isNotEmpty) {
                Navigator.pop(context, _c.text.trim());
              }
            },
            child: Text(warehouseText87('次へ', 'Next')),
          ),
        ],
      ),
    ),
  );
}

class _WorkerPage87 extends StatelessWidget {
  const _WorkerPage87({required this.workers});
  final List<WarehouseWorker87> workers;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(warehouseText87('対象の従業員', 'Select employee'))),
    body: ListView(
      children: [
        ListTile(
          leading: const Icon(Icons.business_outlined),
          title: Text(
            warehouseText87('従業員に紐付けない書類', 'Document without an employee link'),
          ),
          onTap: () => Navigator.pop(context, '__company__'),
        ),

        for (final w in workers)
          ListTile(
            title: Text(w.name),
            onTap: () => Navigator.pop(context, w.id),
          ),
      ],
    ),
  );
}

class _PrivateThumbnail87 extends StatefulWidget {
  const _PrivateThumbnail87({required this.repository, required this.id});
  final DocumentWarehouseRepository87 repository;
  final String id;
  @override
  State<_PrivateThumbnail87> createState() => _PrivateThumbnail87State();
}

class _PrivateThumbnail87State extends State<_PrivateThumbnail87> {
  Uint8List? _bytes;
  @override
  void initState() {
    super.initState();
    widget.repository.addListener(_check);
    _load();
  }

  void _check() {
    try {
      widget.repository.requireCurrent();
    } catch (_) {
      evictDocumentImage88(_bytes);
      if (mounted) setState(() => _bytes = null);
    }
  }

  Future<void> _load() async {
    try {
      final b = await widget.repository.asset(widget.id);
      widget.repository.requireCurrent();
      if (mounted) setState(() => _bytes = b);
    } catch (_) {}
  }

  @override
  void dispose() {
    widget.repository.removeListener(_check);
    evictDocumentImage88(_bytes);
    _bytes = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _bytes == null
      ? const Icon(Icons.picture_as_pdf)
      : Image.memory(_bytes!, fit: BoxFit.contain);
}

class _ScanStart129 extends StatefulWidget {
  const _ScanStart129(this.repository);
  final DocumentWarehouseRepository87 repository;
  @override
  State<_ScanStart129> createState() => _ScanStart129State();
}

class _ScanStart129State extends State<_ScanStart129> {
  bool _error = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final scan = await DocumentScan129.capture(
          context,
          isCurrent: () {
            widget.repository.requireCurrent();
            return true;
          },
          scope: (child) =>
              DocumentScopePage87(repository: widget.repository, child: child),
        );
        if (mounted) Navigator.pop(context, scan);
      } catch (_) {
        if (mounted) setState(() => _error = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _error ? AppBar() : null,
    body: Center(
      child: _error
          ? Text(
              warehouseText87(
                'スキャンできませんでした。カメラの許可を確認してください。',
                'Unable to scan. Check camera permission.',
              ),
            )
          : const CircularProgressIndicator(),
    ),
  );
}

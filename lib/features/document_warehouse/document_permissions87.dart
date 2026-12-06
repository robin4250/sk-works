import 'package:flutter/material.dart';

import 'document_warehouse_help87.dart';
import 'document_warehouse_repository87.dart';

class DocumentPermissions87 extends StatefulWidget {
  const DocumentPermissions87({
    super.key,
    required this.repository,
    this.draft,
  });
  final DocumentWarehouseRepository87 repository;
  final WarehouseEntry87? draft;
  @override
  State<DocumentPermissions87> createState() => _DocumentPermissions87State();
}

class _DocumentPermissions87State extends State<DocumentPermissions87> {
  VoidCallback? _releaseWatch;
  WarehouseSnapshot87? _value;
  WarehouseManager87? _manager;
  Set<String> _selected = {};
  bool _busy = false, _revoked = false, _uncertain = false;
  String? _error;
  static const _labels = {
    'template_create': ('ひな型の追加', 'Add templates'),
    'template_edit': ('ひな型の編集', 'Edit templates'),
    'template_trash': ('ひな型の削除・復元', 'Trash and restore templates'),
    'draft_create': ('本人書類の作成', 'Create employee documents'),
    'draft_edit': ('許可された下書きの編集', 'Edit authorized drafts'),
    'draft_trash': ('許可された下書きの削除', 'Trash authorized drafts'),
    'share': ('本人への共有', 'Share with employee'),
    'stamp_use': ('許可された印鑑の使用', 'Use authorized stamps'),
    'read': ('この書類の閲覧', 'Read this document'),
    'edit': ('この書類の編集', 'Edit this document'),
  };
  @override
  void initState() {
    super.initState();
    widget.repository.addListener(_scope);
    final draft = widget.draft;
    if (draft != null) {
      _releaseWatch = widget.repository.retainDocument(
        kind: 'draft',
        id: draft.id,
        version: draft.version,
      );
    }
    _load();
  }

  void _scope() {
    try {
      widget.repository.requireCurrent();
    } catch (_) {
      if (mounted) {
        setState(() {
          _revoked = true;
          _value = null;
          _manager = null;
          _selected.clear();
        });
      }
    }
  }

  Future<void> _load() async {
    try {
      final v = await widget.repository.load();
      if (!v.permits('manage_permissions')) {
        throw StateError('Permission unavailable');
      }
      if (mounted) setState(() => _value = v);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = warehouseText87(
            '権限を確認できません。',
            'Unable to verify permissions.',
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    widget.repository.removeListener(_scope);
    _releaseWatch?.call();
    _releaseWatch = null;
    _value = null;
    _manager = null;
    _selected.clear();
    super.dispose();
  }

  Future<void> _save() async {
    final m = _manager;
    if (m == null || _busy || _uncertain) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          warehouseText87(
            '選択した担当者の許可を変更しますか？',
            'Change permissions for the selected person?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(warehouseText87('戻る', 'Back')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(warehouseText87('変更する', 'Change')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || _revoked) return;
    setState(() => _busy = true);
    try {
      widget.repository.requireCurrent();
      if (widget.draft == null) {
        await widget.repository.grantManager(m, _selected);
      } else {
        await widget.repository.grantDraft(
          widget.draft!,
          m.id,
          canRead: _selected.contains('read') || _selected.contains('edit'),
          canEdit: _selected.contains('edit'),
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _uncertain = true;
          _error = warehouseText87(
            '保存結果が未確認です。再送せず開き直してください。',
            'Save status is uncertain. Reopen without retrying.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        warehouseText87('書類の担当者・権限', 'Document handlers and permissions'),
      ),
    ),
    body: _revoked
        ? const SizedBox.shrink()
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                warehouseText87(
                  '倉庫の許可だけで給与や他人の下書きは公開されません。個人下書きへのアクセスは書類ごとに明示します。',
                  'Warehouse permissions do not expose payroll or other private drafts. Grant access to each private document explicitly.',
                ),
              ),
              if (_error != null) Text(_error!),
              DropdownButtonFormField<String>(
                items: [
                  for (final m
                      in (_value?.managers ?? <WarehouseManager87>[]).where(
                        (m) =>
                            widget.draft != null ||
                            {'manager', 'viewer'}.contains(m.role),
                      ))
                    DropdownMenuItem(value: m.id, child: Text(m.name)),
                ],
                onChanged: _busy || _uncertain
                    ? null
                    : (id) {
                        final m = _value!.managers.firstWhere(
                          (m) => m.id == id,
                        );
                        setState(() {
                          _manager = m;
                          _selected = Set.of(
                            widget.draft == null
                                ? m.capabilities
                                : widget.draft!.documentManagers[id] ?? {},
                          );
                        });
                      },
                decoration: InputDecoration(
                  labelText: warehouseText87('担当者', 'Handler'),
                ),
              ),
              if (_manager != null)
                for (final k
                    in widget.draft == null
                        ? [
                            'read',
                            ..._labels.keys.where(
                              (k) => !{'read', 'edit'}.contains(k),
                            ),
                          ]
                        : ['read', 'edit'])
                  CheckboxListTile(
                    title: Text(
                      widget.draft == null && k == 'read'
                          ? warehouseText87(
                              'ひな型・許可された書類を閲覧',
                              'View templates and authorized documents',
                            )
                          : warehouseText87(_labels[k]!.$1, _labels[k]!.$2),
                    ),
                    subtitle: widget.draft == null && k == 'read'
                        ? Text(
                            warehouseText87(
                              '他の人の下書きには、書類ごとの閲覧許可も必要です。',
                              'Other people’s drafts also require permission for that specific document.',
                            ),
                          )
                        : null,
                    value: _selected.contains(k),
                    onChanged: _busy || _uncertain
                        ? null
                        : (on) => setState(() {
                            if (on == true) {
                              _selected.add(k);
                            } else {
                              _selected.remove(k);
                            }
                          }),
                  ),
              FilledButton(
                onPressed: _manager == null || _busy || _uncertain
                    ? null
                    : _save,
                child: Text(warehouseText87('許可を保存', 'Save permissions')),
              ),
            ],
          ),
  );
}

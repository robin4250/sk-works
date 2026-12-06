import 'package:flutter/material.dart';
import '../../data/supabase_backend.dart';
import '../document_warehouse/document_warehouse_page87.dart';
import '../document_warehouse/document_warehouse_transport87.dart';
import 'worker_document_repository.dart';

Future<Map<String, dynamic>?> selectRequiredWarehouseForm104(
  BuildContext context,
  WorkerDocumentRepository repository,
) => Navigator.of(context).push<Map<String, dynamic>>(
  MaterialPageRoute(builder: (_) => _Picker(repository: repository)),
);

class _Picker extends StatefulWidget {
  const _Picker({required this.repository});
  final WorkerDocumentRepository repository;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  List<Map<String, dynamic>> _templates = [];
  bool _busy = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await widget.repository.warehouseRequest104('list');
      if (r['templates'] is! List) throw const FormatException();
      final rows = (r['templates'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (rows.any(
        (e) =>
            e['id'] is! String || e['name'] is! String || e['version'] is! int,
      )) {
        throw const FormatException();
      }
      if (mounted) setState(() => _templates = rows);
    } catch (_) {
      if (mounted) {
        setState(() => _error = '倉庫の書式を取得できません。倉庫の閲覧権限と必要書類の編集権限を確認してください。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      final company = (await widget.repository.membership()).companyId;
      if (!mounted) return;
      final transport = DocumentWarehouseTransport87(
        SupabaseBackend.client,
        companyId: company,
        currentCompany: () => mounted ? company : null,
      );
      try {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DocumentWarehousePage87(
              repository: transport,
              companyId: company,
            ),
          ),
        );
      } finally {
        transport.dispose();
      }
      if (mounted) await _load();
    } catch (_) {
      if (mounted) setState(() => _error = '倉庫を開けませんでした。ログインと権限を確認してください。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('必要書類に使う倉庫の書式'),
      actions: [
        IconButton(
          onPressed: _busy ? null : _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Column(
      children: [
        if (_busy) const LinearProgressIndicator(),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            '書式を選ぶと、この版を必要書類に紐づけます。新しい書式は倉庫へ保存し、入力欄を設定してから選んでください。従業員の登録・署名は別に進みます。',
          ),
        ),
        if (_error != null)
          Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
        Expanded(
          child: ListView(
            children: [
              if (!_busy && _templates.isEmpty && _error == null)
                const ListTile(title: Text('倉庫に書式がありません')),
              for (final t in _templates)
                ListTile(
                  key: ValueKey('warehouse-required-${t['id']}'),
                  leading: const Icon(Icons.description_outlined),
                  title: Text(t['name'] as String),
                  subtitle: Text('第${t['version']}版'),
                  onTap: _busy ? null : () => Navigator.pop(context, t),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _busy ? null : _create,
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('書式を作成・倉庫へ保存'),
            ),
          ),
        ),
      ],
    ),
  );
}

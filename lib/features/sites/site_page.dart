import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SiteStatus { preparing, active, paused, completed }

extension SiteStatusLabel on SiteStatus {
  String get localizedLabel =>
      this == SiteStatus.preparing && SkoLanguageController.isEnglish
      ? 'Preparing'
      : SkoLanguageController.tr(label);

  String get label => switch (this) {
    SiteStatus.preparing => '準備中',
    SiteStatus.active => '進行中',
    SiteStatus.paused => '一時停止',
    SiteStatus.completed => '完了',
  };
}

class SiteRecord {
  const SiteRecord({
    required this.id,
    required this.name,
    required this.customerName,
    required this.status,
    this.customerId = '',
    this.managerWorkerId = '',
    this.address = '',
    this.managerName = '',
    this.startDate = '',
    this.endDate = '',
    this.notes = '',
    this.formalName = '',
    this.nearestStation = '',
    this.representativeName = '',
    this.representativePhone = '',
    this.creatorName = '',
    this.createdAt = '',
    this.updatedAt = '',
  });

  final String id;
  final String name;
  final String customerName;
  final SiteStatus status;
  final String customerId;
  final String managerWorkerId;
  final String address;
  final String managerName;
  final String startDate;
  final String endDate;
  final String notes;
  final String formalName;
  final String nearestStation;
  final String representativeName;
  final String representativePhone;
  final String creatorName;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'customerName': customerName,
    'status': status.name,
    'customerId': customerId,
    'managerWorkerId': managerWorkerId,
    'address': address,
    'managerName': managerName,
    'startDate': startDate,
    'endDate': endDate,
    'notes': notes,
    'formalName': formalName,
    'nearestStation': nearestStation,
    'representativeName': representativeName,
    'representativePhone': representativePhone,
    'creatorName': creatorName,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  factory SiteRecord.fromJson(Map<String, dynamic> json) {
    return SiteRecord(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? '',
      status: SiteStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => SiteStatus.preparing,
      ),
      customerId: json['customerId']?.toString() ?? '',
      managerWorkerId: json['managerWorkerId']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      managerName: json['managerName']?.toString() ?? '',
      startDate: json['startDate']?.toString() ?? '',
      endDate: json['endDate']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      formalName: json['formalName']?.toString() ?? '',
      nearestStation: json['nearestStation']?.toString() ?? '',
      representativeName: json['representativeName']?.toString() ?? '',
      representativePhone: json['representativePhone']?.toString() ?? '',
      creatorName: json['creatorName']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString() ?? '',
    );
  }
}

class SitePage extends StatefulWidget {
  const SitePage({super.key});

  @override
  State<SitePage> createState() => _SitePageState();
}

class _SitePageState extends State<SitePage> {
  static const _storageKey = 'sk_works_sites_v2';
  final _sites = <SiteRecord>[];
  String _query = '';
  SiteStatus? _filter;
  bool _loading = true;

  static const _samples = [
    SiteRecord(
      id: 'sumida-renovation',
      name: '墨田区〇〇改修工事',
      customerName: '株式会社ABC',
      status: SiteStatus.active,
      managerName: '山田 太郎',
      address: '東京都墨田区',
    ),
    SiteRecord(
      id: 'koto-newbuild',
      name: '江東区△△新築工事',
      customerName: '株式会社XYZ',
      status: SiteStatus.preparing,
      managerName: '佐藤 次郎',
      address: '東京都江東区',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var loaded = <SiteRecord>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        loaded = decoded
            .map((item) => SiteRecord.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      loaded = [];
    }
    if (loaded.isEmpty) loaded = List<SiteRecord>.from(_samples);
    if (!mounted) return;
    setState(() {
      _sites
        ..clear()
        ..addAll(loaded);
      _loading = false;
    });
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_sites.map((site) => site.toJson()).toList()),
      );
    } catch (_) {
      // Prototype persistence is best-effort until cloud storage is connected.
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final needle = _query.trim().toLowerCase();
    final filtered = _sites.where((site) {
      final matchesStatus = _filter == null || site.status == _filter;
      final haystack = [
        site.name,
        site.customerName,
        site.address,
        site.managerName,
        site.notes,
      ].join(' ').toLowerCase();
      return matchesStatus && (needle.isEmpty || haystack.contains(needle));
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(SkoLanguageController.tr("現場管理"))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _add,
        icon: const Icon(Icons.add_business),
        label: Text(SkoLanguageController.tr("現場登録")),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: SkoLanguageController.tr("現場名・取引先・担当者・住所で検索"),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text(SkoLanguageController.tr("すべて")),
                    selected: _filter == null,
                    onSelected: (_) => setState(() => _filter = null),
                  ),
                  const SizedBox(width: 8),
                  for (final status in SiteStatus.values) ...[
                    ChoiceChip(
                      label: Text(status.localizedLabel),
                      selected: _filter == status,
                      onSelected: (_) => setState(() => _filter = status),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                  ? Center(
                      child: Text(SkoLanguageController.tr("該当する現場はありません")),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final site = filtered[index];
                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.apartment_outlined),
                            ),
                            title: Text(
                              site.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              [
                                site.customerName,
                                site.status.localizedLabel,
                                if (site.managerName.isNotEmpty)
                                  site.managerName,
                              ].join(' / '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _showDetails(site),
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

  Future<void> _add() async {
    final site = await Navigator.of(
      context,
    ).push<SiteRecord>(MaterialPageRoute(builder: (_) => const SiteFormPage()));
    if (site == null) return;
    setState(() => _sites.insert(0, site));
    await _save();
  }

  void _showDetails(SiteRecord site) {
    showTaskSheetPage<void>(
      pageTitle: SkoLanguageController.isEnglish ? "Site details" : "現場の詳細",
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(site.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(
                SkoLanguageController.trParams("取引先: {value0}", {
                  "value0": site.customerName,
                }),
              ),
              Text(
                SkoLanguageController.trParams("状態: {value0}", {
                  "value0": site.status.localizedLabel,
                }),
              ),
              if (site.managerName.isNotEmpty)
                Text(
                  SkoLanguageController.trParams("担当者: {value0}", {
                    "value0": site.managerName,
                  }),
                ),
              if (site.address.isNotEmpty)
                Text(
                  SkoLanguageController.trParams("住所: {value0}", {
                    "value0": site.address,
                  }),
                ),
              if (site.startDate.isNotEmpty)
                Text(
                  SkoLanguageController.trParams("開始日: {value0}", {
                    "value0": site.startDate,
                  }),
                ),
              if (site.endDate.isNotEmpty)
                Text(
                  SkoLanguageController.trParams("終了日: {value0}", {
                    "value0": site.endDate,
                  }),
                ),
              if (site.notes.isNotEmpty)
                Text(
                  SkoLanguageController.trParams("備考: {value0}", {
                    "value0": site.notes,
                  }),
                ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  setState(() => _sites.remove(site));
                  await _save();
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
}

class SiteFormPage extends StatefulWidget {
  const SiteFormPage({super.key, this.onSave});

  final Future<SiteRecord> Function(SiteRecord draft)? onSave;

  @override
  State<SiteFormPage> createState() => _SiteFormPageState();
}

class _SiteFormPageState extends State<SiteFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _customer = TextEditingController();
  final _address = TextEditingController();
  final _manager = TextEditingController();
  final _formalName = TextEditingController();
  final _nearestStation = TextEditingController();
  final _representativeName = TextEditingController();
  final _representativePhone = TextEditingController();
  final _startDate = TextEditingController();
  final _endDate = TextEditingController();
  final _notes = TextEditingController();
  SiteStatus _status = SiteStatus.preparing;
  bool _saving = false;
  bool _returning = false;
  String? _saveError;
  String? _draftId;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _customer,
      _address,
      _manager,
      _formalName,
      _nearestStation,
      _representativeName,
      _representativePhone,
      _startDate,
      _endDate,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(SkoLanguageController.tr("現場 - 新規登録"))),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _saving,
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    enabled: !_saving && !_returning,
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("現場名"),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? SkoLanguageController.tr("現場名を入力してください")
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    enabled: !_saving && !_returning,
                    controller: _customer,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("取引先"),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? SkoLanguageController.tr("取引先を入力してください")
                        : null,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<SiteStatus>(
                    initialValue: _status,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("状態"),
                    ),
                    items: SiteStatus.values
                        .map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(status.localizedLabel),
                          ),
                        )
                        .toList(),
                    onChanged: _saving || _returning
                        ? null
                        : (value) => setState(() => _status = value ?? _status),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    enabled: !_saving && !_returning,
                    controller: _formalName,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("現場正式名称"),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    enabled: !_saving && !_returning,
                    controller: _manager,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("担当者"),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    enabled: !_saving && !_returning,
                    controller: _representativeName,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("現場責任者"),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    enabled: !_saving && !_returning,
                    controller: _representativePhone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("責任者電話番号"),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    enabled: !_saving && !_returning,
                    controller: _address,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("現場住所"),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    enabled: !_saving && !_returning,
                    controller: _nearestStation,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("最寄りの駅"),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    enabled: !_saving && !_returning,
                    controller: _startDate,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("開始日 (YYYY/MM/DD)"),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    enabled: !_saving && !_returning,
                    controller: _endDate,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("終了日 (YYYY/MM/DD)"),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    enabled: !_saving && !_returning,
                    controller: _notes,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("備考"),
                    ),
                  ),
                  if (_saveError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _saveError!,
                      key: const Key('site-save-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _saving || _returning ? null : _submit,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _saving
                          ? SkoLanguageController.tr("保存中…")
                          : SkoLanguageController.tr("登録する"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_saving ||
        _returning ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    _draftId ??= DateTime.now().microsecondsSinceEpoch.toString();
    final draft = SiteRecord(
      id: _draftId!,
      name: _name.text.trim(),
      customerName: _customer.text.trim(),
      status: _status,
      address: _address.text.trim(),
      managerName: _manager.text.trim(),
      startDate: _startDate.text.trim(),
      endDate: _endDate.text.trim(),
      notes: _notes.text.trim(),
      formalName: _formalName.text.trim(),
      nearestStation: _nearestStation.text.trim(),
      representativeName: _representativeName.text.trim(),
      representativePhone: _representativePhone.text.trim(),
    );
    final onSave = widget.onSave;
    if (onSave == null) {
      Navigator.of(context).pop(draft);
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final saved = await onSave(draft);
      if (!mounted) return;
      setState(() {
        _returning = true;
        _saving = false;
      });
      // PopScope must rebuild before this intentional successful return.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(saved);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = '登録結果を確認できませんでした。入力内容は残っています。重複登録を避けるため、再送前に現場一覧をご確認ください。';
      });
    }
  }
}

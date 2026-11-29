// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'vehicle_route_repository.dart';
import '../../international/language_controller.dart';

class RouteEditorPage extends StatefulWidget {
  const RouteEditorPage({
    super.key,
    required this.sites,
    required this.customers,
    required this.partners,
    required this.vehicles,
    this.route,
    this.repository,
  });

  final List<Map<String, dynamic>> sites;
  final List<Map<String, dynamic>> customers;
  final List<Map<String, dynamic>> partners;
  final List<Map<String, dynamic>> vehicles;
  final Map<String, dynamic>? route;
  final VehicleRouteRepository? repository;

  @override
  State<RouteEditorPage> createState() => _RouteEditorPageState();
}

class _RouteEditorPageState extends State<RouteEditorPage> {
  late final _repository =
      widget.repository ?? VehicleRouteRepository.maybeCreate();
  late final TextEditingController _name;
  late final TextEditingController _notes;
  late final TextEditingController _responsibleName;
  late final TextEditingController _responsiblePhone;
  late List<_StopDraft> _stops;
  bool _saving = false;

  List<_StopChoice> get _choices {
    final result = <_StopChoice>[
      for (final site in widget.sites)
        _StopChoice(
          kind: 'site',
          id: site['id']?.toString() ?? '',
          label: '現場：${site['name']?.toString() ?? '現場'}',
          address: site['address']?.toString() ?? '',
          siteId: site['id']?.toString(),
          latitude: (site['latitude'] as num?)?.toDouble(),
          longitude: (site['longitude'] as num?)?.toDouble(),
        ),
      for (final customer in widget.customers)
        _StopChoice(
          kind: 'customer',
          id: customer['id']?.toString() ?? '',
          label: '取引会社：${customer['customer_name']?.toString() ?? '会社'}',
          address: customer['address']?.toString() ?? '',
        ),
      for (final partner in widget.partners)
        _StopChoice(
          kind: 'partner',
          id: partner['id']?.toString() ?? '',
          label: '下請け会社：${partner['partner_name']?.toString() ?? '会社'}',
          address: partner['address']?.toString() ?? '',
        ),
      for (final vehicle in widget.vehicles)
        if ((vehicle['storage_address']?.toString().trim() ?? '').isNotEmpty)
          _StopChoice(
            kind: 'parking',
            id: vehicle['id']?.toString() ?? '',
            label: '駐車場：${vehicle['display_name']?.toString() ?? '車両'}',
            address: vehicle['storage_address']?.toString() ?? '',
          ),
    ];
    return result.where((choice) => choice.id.isNotEmpty).toList();
  }

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: widget.route?['route_name']?.toString() ?? '',
    );
    _notes = TextEditingController(
      text: widget.route?['notes']?.toString() ?? '',
    );

    _responsibleName = TextEditingController(
      text: widget.route?['responsible_name']?.toString() ?? '',
    );
    _responsiblePhone = TextEditingController(
      text: widget.route?['responsible_phone']?.toString() ?? '',
    );

    final raw = widget.route?['route_stops'];
    _stops = raw is List
        ? raw.whereType<Map>().map((row) {
            final site = row['sites'];
            final siteId = row['site_id']?.toString();
            final sourceKind = row['source_kind']?.toString();
            final sourceId = row['source_id']?.toString();
            return _StopDraft(
              siteId: siteId,
              sourceKind: sourceKind ?? (siteId != null ? 'site' : 'address'),
              sourceId: sourceId ?? siteId,
              sourceLabel:
                  row['source_label']?.toString() ??
                  (site is Map ? site['name']?.toString() ?? '' : ''),
              address:
                  row['address']?.toString() ??
                  (site is Map ? site['address']?.toString() ?? '' : ''),
              latitude:
                  (row['latitude'] as num?)?.toDouble() ??
                  (site is Map ? (site['latitude'] as num?)?.toDouble() : null),
              longitude:
                  (row['longitude'] as num?)?.toDouble() ??
                  (site is Map
                      ? (site['longitude'] as num?)?.toDouble()
                      : null),
            );
          }).toList()
        : <_StopDraft>[];

    if (_stops.isEmpty) _stops = [_StopDraft()];
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _responsibleName.dispose();
    _responsiblePhone.dispose();
    for (final stop in _stops) {
      stop.dispose();
    }
    super.dispose();
  }

  void _addStop() => setState(() => _stops.add(_StopDraft()));

  void _removeStop(int index) {
    if (_stops.length == 1) {
      setState(() => _stops[index].clear());
      return;
    }
    final removed = _stops.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  String? _selectedKey(_StopDraft stop) {
    final kind = stop.sourceKind;
    final id = stop.sourceId;
    if (kind == null || id == null || id.isEmpty || kind == 'address') {
      return null;
    }
    final key = '$kind:$id';
    return _choices.any((choice) => choice.key == key) ? key : null;
  }

  Future<void> _save() async {
    final repository = _repository;
    if (repository == null || _saving) return;

    final stops = <Map<String, Object?>>[];
    for (final stop in _stops) {
      final siteId = stop.siteId?.trim();
      final address = stop.address.text.trim();
      if ((siteId == null || siteId.isEmpty) && address.isEmpty) continue;
      stops.add({
        'site_id': siteId,
        'address': address.isEmpty ? null : address,
        'source_kind': stop.sourceKind ?? 'address',
        'source_id': stop.sourceId,
        'source_label': stop.sourceLabel?.trim().isEmpty == true
            ? null
            : stop.sourceLabel,
        'latitude': stop.latitude,
        'longitude': stop.longitude,
      });
    }

    if (_name.text.trim().isEmpty || stops.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(SkoLanguageController.tr("ルート名と地点を1件以上登録してください")),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          widget.route == null
              ? SkoLanguageController.tr("ルートを登録しますか？")
              : SkoLanguageController.tr("ルートを更新しますか？"),
        ),
        content: Text(
          SkoLanguageController.trParams("{value0} / 地点 {value1}件", {
            "value0": _name.text.trim(),
            "value1": stops.length.toString(),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(SkoLanguageController.tr("確定して保存")),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _saving = false);
      return;
    }
    try {
      await repository.saveRoute(
        id: widget.route?['id']?.toString(),
        name: _name.text,
        notes: _notes.text,
        responsibleName: _responsibleName.text,
        responsiblePhone: _responsiblePhone.text,
        stops: stops,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(SkoLanguageController.tr('保存完了')),
            content: Text(
              SkoLanguageController.tr(
                widget.route == null
                    ? 'ルートを登録しました。ルート一覧で確認できます。'
                    : 'ルートを更新しました。ルート一覧で確認できます。',
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(SkoLanguageController.tr('ルート一覧へ')),
              ),
            ],
          ),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("ルートを保存できませんでした: {value0}", {
              "value0": error.toString(),
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.route == null
              ? SkoLanguageController.tr("ルートを登録")
              : SkoLanguageController.tr("ルートを変更"),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("ルート名"),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _responsibleName,
            maxLength: 120,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("責任者名"),
              helperText: SkoLanguageController.tr(
                "ルートの日報サインに初期表示します。未登録の場合は日報で入力できます。",
              ),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _responsiblePhone,
            keyboardType: TextInputType.phone,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("責任者電話番号"),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            SkoLanguageController.tr("ルート地点"),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(SkoLanguageController.tr("現場・取引会社・下請け会社・駐車場を選ぶか、住所を直接入力できます。")),
          const SizedBox(height: 10),
          for (var i = 0; i < _stops.length; i++) _stopCard(i, _stops[i]),
          OutlinedButton.icon(
            onPressed: _saving ? null : _addStop,
            icon: const Icon(Icons.add_location_alt_outlined),
            label: Text(SkoLanguageController.tr("地点を追加")),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notes,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("備考"),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(
              _saving
                  ? SkoLanguageController.tr("保存中…")
                  : SkoLanguageController.tr("確定して保存"),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _captureStopLocation(_StopDraft stop) async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("位置情報の許可が必要です"))),
      );
      return;
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    if (!mounted) return;
    setState(() {
      stop.latitude = position.latitude;
      stop.longitude = position.longitude;
    });
  }

  Widget _stopCard(int index, _StopDraft stop) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(radius: 15, child: Text((index + 1).toString())),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _selectedKey(stop),
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("登録済み地点から選択"),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(SkoLanguageController.tr("住所を直接入力")),
                      ),
                      for (final choice in _choices)
                        DropdownMenuItem<String?>(
                          value: choice.key,
                          child: Text(
                            choice.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) {
                            setState(() {
                              if (value == null) {
                                stop.siteId = null;
                                stop.sourceKind = 'address';
                                stop.sourceId = null;
                                stop.sourceLabel = null;
                                stop.address.clear();
                                return;
                              }
                              final choice = _choices.firstWhere(
                                (item) => item.key == value,
                              );
                              stop.siteId = choice.siteId;
                              stop.sourceKind = choice.kind;
                              stop.sourceId = choice.id;
                              stop.sourceLabel = choice.label;
                              stop.address.text = choice.address;
                              stop.latitude = choice.latitude;
                              stop.longitude = choice.longitude;
                            });
                          },
                  ),
                ),
                IconButton(
                  tooltip: SkoLanguageController.tr("地点を削除"),
                  onPressed: _saving ? null : () => _removeStop(index),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: stop.address,
              enabled: !_saving,
              onChanged: (_) {
                if (_selectedKey(stop) != null) {
                  setState(() {
                    stop.siteId = null;
                    stop.sourceKind = 'address';
                    stop.sourceId = null;
                    stop.sourceLabel = null;
                    stop.latitude = null;
                    stop.longitude = null;
                  });
                }
              },
              decoration: InputDecoration(
                labelText: SkoLanguageController.tr("住所"),
                hintText: SkoLanguageController.tr("選択した地点の住所、または任意住所"),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    stop.latitude != null && stop.longitude != null
                        ? SkoLanguageController.tr("GPS基準位置 登録済み")
                        : SkoLanguageController.tr("GPS基準位置 未登録"),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _saving ? null : () => _captureStopLocation(stop),
                  icon: const Icon(Icons.my_location),
                  label: Text(SkoLanguageController.tr("現在地を登録")),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StopChoice {
  const _StopChoice({
    required this.kind,
    required this.id,
    required this.label,
    required this.address,
    this.siteId,
    this.latitude,
    this.longitude,
  });

  final String kind;
  final String id;
  final String label;
  final String address;
  final String? siteId;
  final double? latitude;
  final double? longitude;

  String get key => '$kind:$id';
}

class _StopDraft {
  _StopDraft({
    this.siteId,
    this.sourceKind,
    this.sourceId,
    this.sourceLabel,
    String address = '',
    this.latitude,
    this.longitude,
  }) : address = TextEditingController(text: address);

  String? siteId;
  String? sourceKind;
  String? sourceId;
  String? sourceLabel;
  double? latitude;
  double? longitude;
  final TextEditingController address;

  void clear() {
    siteId = null;
    sourceKind = null;
    sourceId = null;
    sourceLabel = null;
    latitude = null;
    longitude = null;
    address.clear();
  }

  void dispose() {
    address.dispose();
  }
}

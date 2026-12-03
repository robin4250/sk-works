import '../../international/language_controller.dart';
// ignore_for_file: prefer_interpolation_to_compose_strings, curly_braces_in_flow_control_structures

import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/supabase_backend.dart';

import 'route_editor_page.dart';
import 'vehicle_editor_page.dart';
import 'vehicle_route_repository.dart';

class VehicleRoutePage extends StatefulWidget {
  const VehicleRoutePage({
    super.key,
    this.initialVehicleId,
    this.companyId,
    this.legacyOwner = false,
    this.repository,
    this.actorChanges,
    this.notificationEditorBuilder,
  });
  final String? initialVehicleId;
  final String? companyId;
  final bool legacyOwner;
  @visibleForTesting
  final VehicleRouteRepository? repository;
  @visibleForTesting
  final Stream<String?>? actorChanges;
  @visibleForTesting
  final Widget Function(Map<String, dynamic>)? notificationEditorBuilder;

  @override
  State<VehicleRoutePage> createState() => _VehicleRoutePageState();
}

class _VehicleRoutePageState extends State<VehicleRoutePage> {
  bool _controlsExpanded133 = true;

  late final _repository =
      widget.repository ??
      VehicleRouteRepository.maybeCreate(
        companyId: widget.companyId,
        legacyOwner: widget.legacyOwner,
      );
  StreamSubscription<String?>? _actorSubscription;
  Stream<String?>? _actorChanges;
  String? _notificationActor;
  bool _notificationInvalidated = false;
  bool _targetOpened = false;
  bool _targetOpening = false;
  Map<String, dynamic>? _targetVehicle;
  int _targetEpoch = 0;

  List<Map<String, dynamic>> _vehicles = const [];
  List<Map<String, dynamic>> _routes = const [];
  List<Map<String, dynamic>> _sites = const [];
  List<Map<String, dynamic>> _customers = const [];
  List<Map<String, dynamic>> _partners = const [];
  bool _canManageVehicles = false;
  bool _canManageRoutes = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialVehicleId != null) {
      _notificationActor = _repository?.selectionActorId;
      _actorChanges =
          widget.actorChanges ??
          (SupabaseBackend.isInitialized
              ? SupabaseBackend.client.auth.onAuthStateChange.map(
                  (event) => event.session?.user.id,
                )
              : null);
      _actorSubscription = _actorChanges?.listen((actor) {
        if (actor != _notificationActor && mounted) {
          _targetEpoch++;
          _notificationInvalidated = true;
          setState(() {
            _targetVehicle = null;
            _loading = false;
            _error = 'ログイン情報が変更されました。通知一覧から開き直してください。';
          });
        }
      });
      _loadNotificationVehicle();
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    _actorSubscription?.cancel();
    super.dispose();
  }

  bool get _notificationActorValid =>
      !_notificationInvalidated &&
      _notificationActor != null &&
      _repository?.selectionActorId == _notificationActor;

  Future<void> _loadNotificationVehicle() async {
    final epoch = ++_targetEpoch;
    final repository = _repository;
    try {
      if (!_notificationActorValid || repository == null) {
        throw StateError('ログイン情報が変更されました。通知一覧から開き直してください。');
      }
      final id = widget.initialVehicleId ?? '';
      if (!RegExp(
        r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
      ).hasMatch(id)) {
        throw StateError('通知の車両IDが無効です。');
      }
      setState(() {
        _loading = true;
        _error = null;
      });
      final values = await Future.wait([
        repository.vehicles(),
        repository.permissions(),
      ]);
      if (!mounted || epoch != _targetEpoch) return;
      if (!_notificationActorValid)
        throw StateError('ログイン情報が変更されました。通知一覧から開き直してください。');
      final permissions = values[1] as Map<String, dynamic>;
      if (permissions['can_manage_vehicles'] != true) {
        throw StateError('この車両の書類を編集する権限がありません。');
      }
      final matches = (values[0] as List<Map<String, dynamic>>)
          .where((row) => row['id'] == id)
          .toList(growable: false);
      if (matches.length != 1)
        throw StateError('通知の車両が見つかりません。削除済み、または閲覧権限がありません。');
      setState(() {
        _targetVehicle = Map<String, dynamic>.from(matches.single);
        _loading = false;
      });
      if (!_targetOpened) {
        _targetOpened = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && epoch == _targetEpoch && _notificationActorValid) {
            _openNotificationVehicle();
          }
        });
      }
    } catch (error) {
      if (mounted && epoch == _targetEpoch)
        setState(() {
          _loading = false;
          _targetVehicle = null;
          _error = '通知の車両書類を開けませんでした: $error';
        });
    }
  }

  Future<void> _openNotificationVehicle() async {
    final vehicle = _targetVehicle;
    if (_targetOpening || vehicle == null || !_notificationActorValid) return;
    _targetOpening = true;
    try {
      final changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => _VehicleNotificationActorBoundary(
            actorChanges: _actorChanges,
            actorValid: () => _notificationActorValid,
            child:
                widget.notificationEditorBuilder?.call(vehicle) ??
                VehicleEditorPage(vehicle: vehicle, repository: _repository),
          ),
        ),
      );
      if (mounted && changed == true && _notificationActorValid) {
        await _loadNotificationVehicle();
      }
    } finally {
      if (mounted) setState(() => _targetOpening = false);
    }
  }

  Widget _notificationView() => Scaffold(
    appBar: AppBar(title: Text(SkoLanguageController.tr("通知の車両書類"))),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? _ErrorState(message: _error!, onRetry: _loadNotificationVehicle)
        : Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _targetVehicle?['display_name']?.toString() ??
                      SkoLanguageController.tr("通知の車両"),
                ),
                Text(SkoLanguageController.tr("この車両の書類を確認してください。")),
                TextButton(
                  onPressed: _targetOpening ? null : _openNotificationVehicle,
                  child: Text(SkoLanguageController.tr("車両書類を開く")),
                ),
              ],
            ),
          ),
  );

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = '車両・ルート情報を利用できません。';
      });
      return;
    }

    try {
      final values = await Future.wait([
        repository.vehicles(),
        repository.routes(),
        repository.permissions(),
        repository.sites(),
        repository.routeCompanyDirectories(),
      ]);
      final permissions = values[2] as Map<String, dynamic>;
      final directories = values[4] as Map<String, List<Map<String, dynamic>>>;
      if (!mounted) return;
      setState(() {
        _vehicles = values[0] as List<Map<String, dynamic>>;
        _routes = values[1] as List<Map<String, dynamic>>;
        _sites = values[3] as List<Map<String, dynamic>>;
        _customers = directories['customers'] ?? const [];
        _partners = directories['partners'] ?? const [];
        _canManageVehicles = permissions['can_manage_vehicles'] == true;
        _canManageRoutes = permissions['can_manage_routes'] == true;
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
    if (widget.initialVehicleId != null) return _notificationView();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            SkoLanguageController.tr("車両・ルート"),
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          actions: [
            IconButton(
              tooltip: SkoLanguageController.isEnglish
                  ? 'Show/hide controls'
                  : '操作欄を開閉',
              onPressed: () =>
                  setState(() => _controlsExpanded133 = !_controlsExpanded133),
              icon: Icon(
                _controlsExpanded133 ? Icons.expand_less : Icons.expand_more,
              ),
            ),
          ],
          bottom: _controlsExpanded133
              ? TabBar(
                  tabs: [
                    Tab(
                      icon: Icon(Icons.directions_car_outlined),
                      text: SkoLanguageController.tr("車両"),
                    ),
                    Tab(
                      icon: Icon(Icons.route_outlined),
                      text: SkoLanguageController.tr("ルート"),
                    ),
                  ],
                )
              : null,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorState(message: _error!, onRetry: _reload)
            : TabBarView(children: [_vehicleList(), _routeList()]),
      ),
    );
  }

  Widget _vehicleList() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(
        SkoLanguageController.tr(
          "表示名・車両番号・走行距離・保管場所（駐車場住所）と、車検証・自賠責保険・任意保険証書を管理します。",
        ),
      ),
      const SizedBox(height: 12),
      if (_canManageVehicles)
        FilledButton.icon(
          onPressed: () => _openVehicleEditor(),
          icon: const Icon(Icons.add),
          label: Text(SkoLanguageController.tr("車両を登録")),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      const SizedBox(height: 12),
      if (_vehicles.isEmpty)
        Card(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: Text(SkoLanguageController.tr("登録された車両はありません")),
          ),
        )
      else
        for (final row in _vehicles)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(
                  row['is_active'] == true
                      ? Icons.directions_car_outlined
                      : Icons.pause_circle_outline,
                ),
              ),
              title: Text(
                row['display_name']?.toString() ??
                    SkoLanguageController.tr("車両"),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: Text(
                [
                  if ((row['registration_number']?.toString() ?? '').isNotEmpty)
                    SkoLanguageController.trParams("車両番号 {value0}", {
                      "value0": row['registration_number'].toString(),
                    }),
                  SkoLanguageController.trParams("走行距離 {value0} km", {
                    "value0": _km(row['odometer_km']),
                  }),
                  if ((row['storage_address']?.toString() ?? '').isNotEmpty)
                    SkoLanguageController.trParams("駐車場 {value0}", {
                      "value0": row['storage_address'].toString(),
                    }),
                  _documentSummary(row),
                  if (row['is_active'] != true) SkoLanguageController.tr("休止中"),
                ].join(' / '),
              ),
              isThreeLine: true,
              trailing: _canManageVehicles
                  ? PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') _openVehicleEditor(row);
                        if (value == 'active') _toggleVehicle(row);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(SkoLanguageController.tr("内容を変更")),
                        ),
                        PopupMenuItem(
                          value: 'active',
                          child: Text(
                            row['is_active'] == true
                                ? SkoLanguageController.tr("休止する")
                                : SkoLanguageController.tr("再開する"),
                          ),
                        ),
                      ],
                    )
                  : null,
              onTap: _canManageVehicles ? () => _openVehicleEditor(row) : null,
            ),
          ),
    ],
  );

  Widget _routeList() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(SkoLanguageController.tr("ルート名と、現場・登録車両の駐車場・住所を必要な数だけ順番に登録できます。")),
      const SizedBox(height: 12),
      if (_canManageRoutes)
        FilledButton.icon(
          onPressed: () => _openRouteEditor(),
          icon: const Icon(Icons.add_road_outlined),
          label: Text(SkoLanguageController.tr("ルートを登録")),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      const SizedBox(height: 12),
      if (_routes.isEmpty)
        Card(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: Text(SkoLanguageController.tr("登録されたルートはありません")),
          ),
        )
      else
        for (final row in _routes)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(
                  row['is_active'] == true
                      ? Icons.route_outlined
                      : Icons.pause_circle_outline,
                ),
              ),
              title: Text(
                row['route_name']?.toString() ??
                    SkoLanguageController.tr("ルート"),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: Text(
                [
                  _routeStopSummary(row),
                  if ((row['notes']?.toString() ?? '').isNotEmpty)
                    row['notes'].toString(),
                  if (row['is_active'] != true) SkoLanguageController.tr("休止中"),
                ].where((text) => text.isNotEmpty).join(' / '),
              ),
              isThreeLine: true,
              trailing: _canManageRoutes
                  ? PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') _openRouteEditor(row);
                        if (value == 'active') _toggleRoute(row);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(SkoLanguageController.tr("内容を変更")),
                        ),
                        PopupMenuItem(
                          value: 'active',
                          child: Text(
                            row['is_active'] == true
                                ? SkoLanguageController.tr("休止する")
                                : SkoLanguageController.tr("再開する"),
                          ),
                        ),
                      ],
                    )
                  : null,
              onTap: _canManageRoutes ? () => _openRouteEditor(row) : null,
            ),
          ),
    ],
  );

  Future<void> _openVehicleEditor([Map<String, dynamic>? row]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            VehicleEditorPage(vehicle: row, repository: _repository),
      ),
    );
    if (changed == true) await _reload();
  }

  Future<void> _openRouteEditor([Map<String, dynamic>? row]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RouteEditorPage(
          repository: _repository,
          route: row,
          sites: _sites,
          customers: _customers,
          partners: _partners,
          vehicles: _vehicles,
        ),
      ),
    );
    if (changed == true) await _reload();
  }

  Future<void> _toggleVehicle(Map<String, dynamic> row) async {
    final repository = _repository;
    if (repository == null) return;
    final active = row['is_active'] == true;
    final name = row['display_name']?.toString() ?? '車両';
    if (!await _confirm(
      active ? '車両を休止しますか？' : '車両を再開しますか？',
      active ? name + 'を休止します。履歴は残ります。' : name + 'を再開します。',
    ))
      return;
    await repository.setVehicleActive(row['id'].toString(), !active);
    await _reload();
  }

  Future<void> _toggleRoute(Map<String, dynamic> row) async {
    final repository = _repository;
    if (repository == null) return;
    final active = row['is_active'] == true;
    final name = row['route_name']?.toString() ?? 'ルート';
    if (!await _confirm(
      active ? 'ルートを休止しますか？' : 'ルートを再開しますか？',
      active ? name + 'を休止します。履歴は残ります。' : name + 'を再開します。',
    ))
      return;
    await repository.setRouteActive(row['id'].toString(), !active);
    await _reload();
  }

  Future<bool> _confirm(String title, String body) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(SkoLanguageController.tr("戻る")),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(SkoLanguageController.tr("確定")),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    await _load();
  }

  String _documentSummary(Map<String, dynamic> row) {
    var count = 0;
    if ((row['registration_document_path']?.toString() ?? '').isNotEmpty) {
      count++;
    }
    if ((row['compulsory_insurance_path']?.toString() ?? '').isNotEmpty) {
      count++;
    }
    if ((row['voluntary_insurance_path']?.toString() ?? '').isNotEmpty) {
      count++;
    }
    return '書類 ' + count.toString() + '/3';
  }

  String _routeStopSummary(Map<String, dynamic> row) {
    final raw = row['route_stops'];
    if (raw is! List || raw.isEmpty) return '地点未登録';
    final names = <String>[];
    for (final value in raw) {
      if (value is! Map) continue;
      final site = value['sites'];
      final siteName = site is Map ? site['name']?.toString().trim() ?? '' : '';
      final label = value['source_label']?.toString().trim() ?? '';
      final address = value['address']?.toString().trim() ?? '';
      if (label.isNotEmpty) {
        names.add(label);
      } else if (siteName.isNotEmpty) {
        names.add(siteName);
      } else if (address.isNotEmpty) {
        names.add(address);
      }
    }
    return names.isEmpty ? '地点未登録' : names.join(' → ');
  }

  String _km(Object? value) {
    final number =
        (value as num?)?.toDouble() ??
        double.tryParse(value?.toString() ?? '') ??
        0;
    if (number == number.roundToDouble()) return number.toInt().toString();
    return number.toStringAsFixed(1);
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(
              SkoLanguageController.trError(message),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: Text(SkoLanguageController.tr("再試行")),
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleNotificationActorBoundary extends StatelessWidget {
  const _VehicleNotificationActorBoundary({
    required this.actorChanges,
    required this.actorValid,
    required this.child,
  });
  final Stream<String?>? actorChanges;
  final bool Function() actorValid;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return StreamBuilder<String?>(
      stream: actorChanges,
      builder: (context, snapshot) => actorValid()
          ? child
          : Scaffold(
              appBar: AppBar(title: Text(SkoLanguageController.tr("通知の車両書類"))),
              body: Center(
                child: Text(
                  SkoLanguageController.tr("ログイン情報が変更されました。通知一覧から開き直してください。"),
                ),
              ),
            ),
    );
  }
}

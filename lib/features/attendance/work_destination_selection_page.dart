import '../../international/language_controller.dart';
import '../settings/master_feature_availability.dart';
import 'package:flutter/material.dart';

import '../operations/vehicle_route_repository.dart';
import '../operations/route_stops_preview.dart';
import 'attendance_verification_repository.dart';
import 'attendance_selection_loader.dart';
import 'gps_auto_schedule_dialog.dart';
import 'gps_work_schedule_selection_flow.dart';

/// Fixed sites become available again only after clearing the selected route.
class WorkDestinationSiteField extends StatelessWidget {
  const WorkDestinationSiteField({
    super.key,
    required this.siteId,
    required this.routeId,
    required this.sites,
    required this.saving,
    required this.onChanged,
  });
  final String? siteId;
  final String? routeId;
  final List<Map<String, dynamic>> sites;
  final bool saving;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String?>(
    key: ValueKey('fixed-site:${routeId == null ? siteId : null}:$routeId'),
    initialValue: routeId == null ? siteId : null,
    decoration: InputDecoration(
      labelText: SkoLanguageController.tr("固定の1現場"),
      prefixIcon: const Icon(Icons.business_outlined),
      border: const OutlineInputBorder(),
      helperText: routeId == null
          ? null
          : SkoLanguageController.tr(
              "ルートを選択中です。固定現場に変更する場合は、先にルートを未登録にしてください。",
            ),
    ),
    items: [
      DropdownMenuItem<String?>(
        value: null,
        child: Text(SkoLanguageController.tr("未登録")),
      ),
      for (final site in sites)
        DropdownMenuItem<String?>(
          value: site['id']?.toString(),
          child: Text(
            site['name']?.toString() ?? SkoLanguageController.tr("現場"),
          ),
        ),
    ],
    onChanged: saving || routeId != null ? null : onChanged,
  );
}

class WorkDestinationSelectionPage extends StatefulWidget {
  const WorkDestinationSelectionPage({super.key});

  @override
  State<WorkDestinationSelectionPage> createState() =>
      _WorkDestinationSelectionPageState();
}

class _WorkDestinationSelectionPageState
    extends State<WorkDestinationSelectionPage> {
  final _attendanceRepository = AttendanceVerificationRepository.maybeCreate();
  final _vehicleRouteRepository = VehicleRouteRepository.maybeCreate();

  List<Map<String, dynamic>> _sites = const [];
  List<Map<String, dynamic>> _routes = const [];
  String? _siteId;
  String? _routeId;
  String _mode = 'manual';
  List<int> _gpsWeekdays = const [1, 2, 3, 4, 5];
  TimeOfDay _gpsTime = const TimeOfDay(hour: 8, minute: 0);
  String? _loadedActorId;
  void _requireLoadedActor() {
    if (_loadedActorId == null ||
        _vehicleRouteRepository?.selectionActorId != _loadedActorId) {
      throw StateError('ログイン情報が変更されました。再読み込みしてください。');
    }
  }

  MasterFeatureAvailability _availability =
      MasterFeatureAvailability.unavailable;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final attendanceRepository = _attendanceRepository;
    final vehicleRouteRepository = _vehicleRouteRepository;
    if (attendanceRepository == null || vehicleRouteRepository == null) {
      setState(() {
        _loading = false;
        _error = '勤務先選択を利用できません。';
      });
      return;
    }

    try {
      final actor = vehicleRouteRepository.selectionActorId;
      final values = await loadAttendanceSelectionValues(
        isCurrent: () => mounted && actor != null && vehicleRouteRepository.selectionActorId == actor,
        reads: [
          attendanceRepository.loadSites,
          attendanceRepository.loadAttendanceSelectionWorkspace,
          () => vehicleRouteRepository.routes(activeOnly: true),
          vehicleRouteRepository.loadTodaySelection,
          vehicleRouteRepository.featureAvailability,
        ],
      );

      final sites = values[0] as List<Map<String, dynamic>>;
      final workspace = values[1] as Map<String, dynamic>;
      final routes = values[2] as List<Map<String, dynamic>>;
      final routeSelection = values[3] as Map<String, dynamic>;
      final selection = workspace['selection'] is Map
          ? Map<String, dynamic>.from(workspace['selection'] as Map)
          : const <String, dynamic>{};
      final schedule = workspace['gps_schedule'] is Map
          ? Map<String, dynamic>.from(workspace['gps_schedule'] as Map)
          : const <String, dynamic>{};
      final scheduleDays = schedule['weekdays'] is List
          ? (schedule['weekdays'] as List)
                .whereType<num>()
                .map((value) => value.toInt())
                .toList(growable: false)
          : const <int>[1, 2, 3, 4, 5];

      var mode =
          selection['mode']?.toString() ??
          (schedule['enabled'] == true ? 'gps_auto' : 'manual');
      if (mode == 'location') mode = 'gps_auto';

      final selectedSiteId = selection['site_id']?.toString();
      final selectedRouteId =
          selection['route_assignment_id']?.toString() ??
          routeSelection['route_assignment_id']?.toString();

      if (!mounted) return;
      if (actor == null || vehicleRouteRepository.selectionActorId != actor) {
        throw StateError('ログイン情報が変更されました。再読み込みしてください。');
      }
      setState(() {
        _loadedActorId = actor;
        _availability = values[4] as MasterFeatureAvailability;
        _sites = sites
            .where((row) => row['status']?.toString() != 'completed')
            .toList(growable: false);
        _routes = routes;
        _siteId = selectedSiteId;
        _routeId = selectedSiteId != null ? null : selectedRouteId;
        _mode = mode;
        _gpsWeekdays = scheduleDays.isEmpty
            ? const [1, 2, 3, 4, 5]
            : scheduleDays;
        _gpsTime = gpsTimeFromDatabase(schedule['local_time']);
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

  Future<void> _showExclusiveGuide({required bool fixedSite}) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          fixedSite
              ? SkoLanguageController.tr("固定の1現場へ出勤")
              : SkoLanguageController.tr("複数現場を回るルートへ出勤"),
        ),
        content: Text(
          fixedSite
              ? SkoLanguageController.tr(
                  "勤務先は「固定の1つの現場」か「複数の現場を回るルート」のどちらか一方です。固定現場を選ぶと、今日のルート選択は解除されます。",
                )
              : SkoLanguageController.tr(
                  "勤務先は「固定の1つの現場」か「複数の現場を回るルート」のどちらか一方です。ルートを選ぶと、今日の固定現場選択は解除されます。車両は別の任意選択なので、徒歩や電車でもルート勤務できます。",
                ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(SkoLanguageController.tr("確認")),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final attendanceRepository = _attendanceRepository;
    final vehicleRouteRepository = _vehicleRouteRepository;
    if (attendanceRepository == null ||
        vehicleRouteRepository == null ||
        _saving) {
      return;
    }

    setState(() => _saving = true);
    try {
      _requireLoadedActor();
      if (_mode == 'gps_auto') {
        final siteId = _routeId == null ? _siteId : null;
        final seed = await GpsWorkScheduleSelection.load(
          siteId: siteId,
          routeId: _routeId,
          fallbackWeekdays: _gpsWeekdays,
          fallbackClockIn: _gpsTime,
        );
        if (!mounted) return;
        final schedule = seed.expectedRevision > 0
            ? seed
            : await seed.choose(context);
        if (schedule == null || !mounted) {
          return;
        }
        _requireLoadedActor();
        if (!await schedule.save(context, siteId: siteId, routeId: _routeId)) {
          return;
        }
        _requireLoadedActor();
        await vehicleRouteRepository.saveTodayRouteSelection(_routeId);
      } else {
        final siteId = _routeId == null ? _siteId : null;
        if (siteId != null) {
          _requireLoadedActor();
          await attendanceRepository.saveAttendanceSelection(
            mode: _mode,
            siteId: siteId,
            weekdays: _mode == 'gps_auto' ? _gpsWeekdays : null,
            localTime: _mode == 'gps_auto'
                ? '${_gpsTime.hour.toString().padLeft(2, '0')}:${_gpsTime.minute.toString().padLeft(2, '0')}:00'
                : null,
          );
          _requireLoadedActor();
          await vehicleRouteRepository.saveTodayRouteSelection(null);
        } else if (_routeId != null) {
          _requireLoadedActor();
          await vehicleRouteRepository.saveTodayRouteSelection(_routeId);
          _requireLoadedActor();
          await attendanceRepository.saveAttendanceSelection(
            mode: _mode,
            siteId: null,
            weekdays: _mode == 'gps_auto' ? _gpsWeekdays : null,
            localTime: _mode == 'gps_auto'
                ? '${_gpsTime.hour.toString().padLeft(2, '0')}:${_gpsTime.minute.toString().padLeft(2, '0')}:00'
                : null,
          );
        } else {
          _requireLoadedActor();
          await vehicleRouteRepository.saveTodayRouteSelection(null);
          _requireLoadedActor();
          await attendanceRepository.saveAttendanceSelection(
            mode: _mode,
            siteId: null,
            weekdays: _mode == 'gps_auto' ? _gpsWeekdays : null,
            localTime: _mode == 'gps_auto'
                ? '${_gpsTime.hour.toString().padLeft(2, '0')}:${_gpsTime.minute.toString().padLeft(2, '0')}:00'
                : null,
          );
        }
        await GpsWorkScheduleRuntime.instance.refresh();
      }
      if (!mounted) return;
      _requireLoadedActor();
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("勤務先を保存できませんでした: {value0}", {
              "value0": error,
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
        toolbarHeight: kToolbarHeight,
        title: Text(
          SkoLanguageController.tr("現場の選択"),
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(SkoLanguageController.tr(_error!), textAlign: TextAlign.center),
                    TextButton(onPressed: _load, child: Text(SkoLanguageController.tr('再読み込み'))),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        SkoLanguageController.tr(
                          "勤務先はどちらか一方です。\n・固定の1現場へ出勤 → 現場を選択\n・外回りで複数現場へ出勤 → ルートを選択\n車両を使うかどうかは別画面で選択します。",
                        ),
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  WorkDestinationSiteField(
                    siteId: _siteId,
                    routeId: _routeId,
                    sites: _sites,
                    saving: _saving,
                    onChanged: (value) => setState(() => _siteId = value),
                  ),
                  const SizedBox(height: 14),
                  if (!_availability.routeAssignment)
                    Text(
                      SkoLanguageController.tr(
                        "新しいルートの利用は一時停止中です。固定現場への出勤と出勤中の勤務記録は継続できます。",
                      ),
                    ),
                  DropdownButtonFormField<String?>(
                    key: ValueKey('route:$_routeId'),
                    initialValue: _routeId,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("複数現場のルート"),
                      prefixIcon: Icon(Icons.route_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(SkoLanguageController.tr("未登録")),
                      ),
                      for (final route in _routes)
                        DropdownMenuItem<String?>(
                          value: route['id']?.toString(),
                          enabled: _availability.routeAssignment,
                          child: Text(
                            route['route_name']?.toString() ??
                                SkoLanguageController.tr("ルート"),
                          ),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) async {
                            if (value != null &&
                                value != _routeId &&
                                _siteId != null) {
                              await _showExclusiveGuide(fixedSite: false);
                            }
                            if (!mounted) return;
                            setState(() {
                              _routeId = value;
                              if (value != null) _siteId = null;
                            });
                          },
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.check),
                    label: Text(
                      _saving
                          ? SkoLanguageController.tr("保存中…")
                          : SkoLanguageController.tr("確定して保存"),
                    ),
                  ),
                  if (_siteId == null)
                    RouteStopsPreview(
                      route: _routes
                          .where((row) => row['id'] == _routeId)
                          .firstOrNull,
                    ),
                ],
              ),
      ),
    );
  }
}

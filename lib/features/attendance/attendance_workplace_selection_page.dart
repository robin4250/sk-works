import '../../international/language_controller.dart';
import '../settings/master_feature_availability.dart';
import 'package:flutter/material.dart';

import '../operations/vehicle_route_repository.dart';
import 'attendance_verification_repository.dart';
import 'gps_auto_schedule_dialog.dart';
import 'gps_work_schedule_selection_flow.dart';

class AttendanceWorkplaceSelectionPage extends StatefulWidget {
  const AttendanceWorkplaceSelectionPage({super.key});

  @override
  State<AttendanceWorkplaceSelectionPage> createState() =>
      _AttendanceWorkplaceSelectionPageState();
}

class _AttendanceWorkplaceSelectionPageState
    extends State<AttendanceWorkplaceSelectionPage> {
  final _attendanceRepository = AttendanceVerificationRepository.maybeCreate();
  final _routeRepository = VehicleRouteRepository.maybeCreate();

  List<Map<String, dynamic>> _sites = const [];
  List<Map<String, dynamic>> _routes = const [];
  String _kind = 'site';
  String? _siteId;
  String? _routeId;
  String _mode = 'manual';
  List<int> _gpsWeekdays = const [1, 2, 3, 4, 5];
  TimeOfDay _gpsTime = const TimeOfDay(hour: 8, minute: 0);
  String? _loadedActorId;
  void _requireLoadedActor() {
    if (_loadedActorId == null ||
        _routeRepository?.selectionActorId != _loadedActorId) {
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
    final attendance = _attendanceRepository;
    final routes = _routeRepository;
    if (attendance == null || routes == null) {
      setState(() {
        _loading = false;
        _error = '勤務先選択を利用できません。';
      });
      return;
    }

    try {
      final actor = routes.selectionActorId;
      final values = await Future.wait([
        attendance.loadSites(),
        attendance.loadAttendanceSelectionWorkspace(),
        routes.routes(activeOnly: true),
        routes.loadTodaySelection(),
        routes.featureAvailability(),
      ]);
      final workspace = values[1] as Map<String, dynamic>;
      final selection = workspace['selection'] is Map
          ? Map<String, dynamic>.from(workspace['selection'] as Map)
          : const <String, dynamic>{};
      final schedule = workspace['gps_schedule'] is Map
          ? Map<String, dynamic>.from(workspace['gps_schedule'] as Map)
          : const <String, dynamic>{};
      final routeSelection = values[3] as Map<String, dynamic>;
      final routeId =
          selection['route_assignment_id']?.toString() ??
          routeSelection['route_assignment_id']?.toString();

      if (!mounted) return;
      if (actor == null || routes.selectionActorId != actor) {
        throw StateError('ログイン情報が変更されました。再読み込みしてください。');
      }
      setState(() {
        _loadedActorId = actor;
        _availability = values[4] as MasterFeatureAvailability;
        _sites = (values[0] as List<Map<String, dynamic>>)
            .where((row) => row['status']?.toString() != 'completed')
            .toList(growable: false);
        _routes = values[2] as List<Map<String, dynamic>>;
        _siteId = selection['site_id']?.toString();
        _routeId = routeId;
        _kind = routeId?.isNotEmpty == true ? 'route' : 'site';
        _mode =
            selection['mode']?.toString() ??
            (schedule['enabled'] == true ? 'gps_auto' : 'manual');
        if (_mode == 'location') {
          _mode = 'gps_auto';
        }
        final rawDays = schedule['weekdays'];
        _gpsWeekdays = rawDays is List
            ? rawDays.whereType<num>().map((e) => e.toInt()).toList()
            : const [1, 2, 3, 4, 5];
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

  Future<void> _save() async {
    final attendance = _attendanceRepository;
    final routes = _routeRepository;
    if (attendance == null || routes == null || _saving) return;

    setState(() => _saving = true);
    try {
      _requireLoadedActor();
      if (_mode == 'gps_auto') {
        final siteId = _kind == 'site' ? _siteId : null;
        final routeId = _kind == 'route' ? _routeId : null;
        final seed = await GpsWorkScheduleSelection.load(
          siteId: siteId,
          routeId: routeId,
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
        if (!await schedule.save(context, siteId: siteId, routeId: routeId)) {
          return;
        }
        _requireLoadedActor();
        await routes.saveTodayRouteSelection(routeId);
      } else {
        if (_kind == 'route') {
          _requireLoadedActor();
          await routes.saveTodayRouteSelection(_routeId);
          _requireLoadedActor();
          await attendance.saveAttendanceSelection(
            mode: _mode,
            siteId: null,
            weekdays: _mode == 'gps_auto' ? _gpsWeekdays : null,
            localTime: _mode == 'gps_auto'
                ? '${_gpsTime.hour.toString().padLeft(2, '0')}:${_gpsTime.minute.toString().padLeft(2, '0')}:00'
                : null,
          );
        } else {
          _requireLoadedActor();
          await attendance.saveAttendanceSelection(
            mode: _mode,
            siteId: _siteId,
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
                child: Text(
                  SkoLanguageController.tr(_error!),
                  textAlign: TextAlign.center,
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  Text(
                    SkoLanguageController.tr(
                      "今日の勤務先を「1つの現場」か「複数現場を回るルート」のどちらか一方で選びます。",
                    ),
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'site',
                        icon: Icon(Icons.business_outlined),
                        label: Text(SkoLanguageController.tr("1つの現場")),
                      ),
                      ButtonSegment(
                        value: 'route',
                        icon: Icon(Icons.route_outlined),
                        label: Text(SkoLanguageController.tr("複数現場")),
                      ),
                    ],
                    selected: {_kind},
                    onSelectionChanged: _saving
                        ? null
                        : (values) => setState(() {
                            _kind = values.first;
                            if (_kind == 'site') {
                              _routeId = null;
                            } else {
                              _siteId = null;
                            }
                          }),
                  ),
                  const SizedBox(height: 16),
                  if (!_availability.routeAssignment)
                    Text(
                      SkoLanguageController.tr(
                        "新しいルートの利用は一時停止中です。出勤中の勤務記録は継続できます。",
                      ),
                    ),
                  if (_kind == 'site')
                    DropdownButtonFormField<String?>(
                      initialValue: _siteId,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("現場"),
                        prefixIcon: Icon(Icons.business_outlined),
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(SkoLanguageController.tr("未登録")),
                        ),
                        for (final site in _sites)
                          DropdownMenuItem<String?>(
                            value: site['id']?.toString(),
                            child: Text(
                              site['name']?.toString() ??
                                  SkoLanguageController.tr("現場"),
                            ),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _siteId = value),
                    )
                  else
                    DropdownButtonFormField<String?>(
                      initialValue: _routeId,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("ルート"),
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
                          : (value) => setState(() => _routeId = value),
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
                ],
              ),
      ),
    );
  }
}

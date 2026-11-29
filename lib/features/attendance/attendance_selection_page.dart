import '../../international/language_controller.dart';
import '../settings/master_feature_availability.dart';
import 'package:flutter/material.dart';

import '../operations/vehicle_route_repository.dart';
import 'attendance_verification_repository.dart';
import 'gps_auto_schedule_dialog.dart';
import 'gps_work_schedule_dialog.dart';
import 'gps_work_schedule_selection_flow.dart';

class AttendanceSelectionPage extends StatefulWidget {
  const AttendanceSelectionPage({super.key});

  @override
  State<AttendanceSelectionPage> createState() =>
      _AttendanceSelectionPageState();
}

class _AttendanceSelectionPageState extends State<AttendanceSelectionPage> {
  final _attendanceRepository = AttendanceVerificationRepository.maybeCreate();
  final _vehicleRouteRepository = VehicleRouteRepository.maybeCreate();

  List<Map<String, dynamic>> _vehicles = const [];
  String _mode = 'none';
  String? _siteId;
  String? _routeId;
  String? _vehicleId;
  List<int> _gpsWeekdays = const [1, 2, 3, 4, 5];
  TimeOfDay _gpsTime = const TimeOfDay(hour: 8, minute: 0);
  GpsWorkScheduleSelection? _gpsSchedule;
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
    final attendanceRepository = _attendanceRepository;
    final vehicleRouteRepository = _vehicleRouteRepository;
    if (attendanceRepository == null || vehicleRouteRepository == null) {
      setState(() {
        _loading = false;
        _error = '出勤方法・車両選択を利用できません。';
      });
      return;
    }

    try {
      final actor = vehicleRouteRepository.selectionActorId;
      final values = await Future.wait([
        attendanceRepository.loadAttendanceSelectionWorkspace(),
        vehicleRouteRepository.vehicles(activeOnly: true),
        vehicleRouteRepository.loadTodaySelection(),
        vehicleRouteRepository.featureAvailability(),
      ]);
      final workspace = values[0] as Map<String, dynamic>;
      final vehicles = values[1] as List<Map<String, dynamic>>;
      final vehicleSelection = values[2] as Map<String, dynamic>;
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
          (schedule['enabled'] == true ? 'gps_auto' : 'none');
      if (mode == 'location') mode = 'gps_auto';
      final gpsSchedule = mode == 'gps_auto'
          ? await GpsWorkScheduleSelection.load(
              siteId: selection['site_id']?.toString(),
              routeId:
                  selection['route_assignment_id']?.toString() ??
                  vehicleSelection['route_assignment_id']?.toString(),
              fallbackWeekdays: scheduleDays,
              fallbackClockIn: gpsTimeFromDatabase(schedule['local_time']),
            )
          : null;

      if (!mounted) return;
      if (actor == null || vehicleRouteRepository.selectionActorId != actor) {
        throw StateError('ログイン情報が変更されました。再読み込みしてください。');
      }
      setState(() {
        _loadedActorId = actor;
        _availability = values[3] as MasterFeatureAvailability;
        _vehicles = vehicles;
        _mode = mode;
        _siteId = selection['site_id']?.toString();
        _routeId =
            selection['route_assignment_id']?.toString() ??
            vehicleSelection['route_assignment_id']?.toString();
        _vehicleId = vehicleSelection['vehicle_id']?.toString();
        _gpsWeekdays = scheduleDays.isEmpty
            ? const [1, 2, 3, 4, 5]
            : scheduleDays;
        _gpsSchedule = gpsSchedule;
        _gpsWeekdays = gpsSchedule?.draft.weekdays ?? _gpsWeekdays;
        _gpsTime =
            gpsSchedule?.draft.clockIn ??
            gpsTimeFromDatabase(schedule['local_time']);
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

  Future<void> _chooseMode(String? value) async {
    if (value == null) return;
    if (value != 'gps_auto') {
      setState(() => _mode = value);
      return;
    }

    await _editGpsSchedule(selectMode: true);
  }

  Future<void> _editGpsSchedule({bool selectMode = false}) async {
    try {
      _requireLoadedActor();
      final seed =
          _gpsSchedule ??
          await GpsWorkScheduleSelection.load(
            siteId: _siteId,
            routeId: _routeId,
            fallbackWeekdays: _gpsWeekdays,
            fallbackClockIn: _gpsTime,
          );
      if (!mounted) return;
      final edited = await seed.choose(context);
      if (edited == null || !mounted) return;
      _requireLoadedActor();
      setState(() {
        if (selectMode) {
          _mode = 'gps_auto';
        }
        _gpsSchedule = edited;
        _gpsWeekdays = edited.draft.weekdays;
        _gpsTime = edited.draft.clockIn;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.trParams("出退勤時刻を確認できません: {value0}", {
                "value0": error,
              }),
            ),
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    final attendanceRepository = _attendanceRepository;
    final vehicleRouteRepository = _vehicleRouteRepository;
    if (attendanceRepository == null ||
        vehicleRouteRepository == null ||
        _saving) {
      return;
    }

    if (_mode == 'none') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("出勤方法を選択してください"))),
      );
      return;
    }

    if (_mode == 'gps_auto' && _siteId == null && _routeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.tr("GPS自動出勤は、固定現場またはルートを先に選択してください"),
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      _requireLoadedActor();
      _requireLoadedActor();
      if (_mode == 'gps_auto') {
        final schedule = _gpsSchedule;
        if (schedule == null) {
          throw StateError('出勤・退勤確認時刻を設定してください。');
        }
        if (!await schedule.save(
          context,
          siteId: _siteId,
          routeId: _siteId == null ? _routeId : null,
        )) {
          return;
        }
      } else {
        await attendanceRepository.saveAttendanceSelection(
          mode: _mode,
          siteId: _siteId,
          weekdays: _mode == 'gps_auto' ? _gpsWeekdays : null,
          localTime: _mode == 'gps_auto'
              ? '${_gpsTime.hour.toString().padLeft(2, '0')}:${_gpsTime.minute.toString().padLeft(2, '0')}:00'
              : null,
        );
      }
      _requireLoadedActor();
      await vehicleRouteRepository.saveTodayVehicleSelection(_vehicleId);
      if (_mode != 'gps_auto') {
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
            SkoLanguageController.trParams("保存できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String get _destinationLabel {
    if (_siteId != null) return '固定現場を選択中';
    if (_routeId != null) return '複数現場のルートを選択中';
    return '勤務先は未登録';
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: kToolbarHeight,
        title: Text(
          SkoLanguageController.tr("出勤方法と車両を選択"),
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
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text(
                        SkoLanguageController.tr("勤務先"),
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(
                        SkoLanguageController.tr(_destinationLabel),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _mode,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("出勤方法"),
                      prefixIcon: Icon(Icons.tune_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'none',
                        child: Text(SkoLanguageController.tr("未選択")),
                      ),
                      DropdownMenuItem(
                        value: 'manual',
                        child: Text(SkoLanguageController.tr("手動")),
                      ),
                      DropdownMenuItem(
                        value: 'gps_auto',
                        child: Text(SkoLanguageController.tr("GPS自動出勤")),
                      ),
                      DropdownMenuItem(
                        value: 'location_photo',
                        child: Text(SkoLanguageController.tr("位置情報＋写真（確定時のみ）")),
                      ),
                    ],
                    onChanged: _saving ? null : _chooseMode,
                  ),
                  if (_mode == 'gps_auto') ...[
                    const SizedBox(height: 10),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.schedule_outlined),
                        title: Text(SkoLanguageController.tr("曜日・出勤・退勤確認時刻")),
                        subtitle: Text(
                          (_gpsSchedule?.draft ??
                                  GpsWorkScheduleDraft(
                                    weekdays: _gpsWeekdays,
                                    clockIn: _gpsTime,
                                    checkoutReminder: const TimeOfDay(
                                      hour: 17,
                                      minute: 0,
                                    ),
                                  ))
                              .label,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _saving ? null : () => _editGpsSchedule(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (!_availability.vehicleManagement)
                    Text(
                      SkoLanguageController.tr(
                        "新しい車両の利用は一時停止中です。車両を使わない現場・ルート出勤は利用できます。出勤中の勤務記録は継続できます。",
                      ),
                    ),
                  DropdownButtonFormField<String?>(
                    initialValue: _vehicleId,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("車両（任意）"),
                      prefixIcon: Icon(Icons.directions_car_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(SkoLanguageController.tr("車両を使わない")),
                      ),
                      for (final vehicle in _vehicles)
                        DropdownMenuItem<String?>(
                          value: vehicle['id']?.toString(),
                          enabled: _availability.vehicleManagement,
                          child: Text(
                            vehicle['display_name']?.toString() ??
                                SkoLanguageController.tr("車両"),
                          ),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _vehicleId = value),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    SkoLanguageController.tr(
                      "車両は勤務先とは別の任意登録です。固定現場でもルートでも、使う場合だけ選択してください。",
                    ),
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

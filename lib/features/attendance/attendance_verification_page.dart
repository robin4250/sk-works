import '../daily_reports/work_session_report_entry139.dart';
import '../settings/company_work_category_policy.dart';
import '../settings/company_work_category_repository.dart';
import 'clock_in_intent139.dart';
import 'self_declared_attendance_repository139.dart';
import '../../widgets/input_step_heading.dart';
import 'saved_capture_photo_status.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../daily_reports/daily_report_page.dart';
import '../../data/supabase_backend.dart';
import '../route_billing/route_customer_day_quantity_page.dart';
import '../../international/language_controller.dart';
import '../notifications/notification_bell.dart';
import 'attendance_cloud_repository.dart';
import 'attendance_verification_repository.dart';
import 'attendance_shift_context.dart';
import 'employee_shift_capture58.dart';
import 'attendance_checkout_minute_guard.dart';
import 'gps_photo_capture_controller.dart';
import 'gps_photo_capture_result.dart';
import 'capture_verification_draft.dart';
import 'attendance_capture_metadata_service.dart';
import 'route_journey_capture_repository.dart';
import 'route_journey_capture_page.dart';
import 'group_checkout_dialog.dart';
import 'bulk_attendance_page.dart';
import 'gps_auto_attendance_service.dart';
import 'gps_auto_schedule_dialog.dart';
import 'gps_work_schedule_selection_flow.dart';
import 'scheduled_checkout_repository.dart';
import 'scheduled_checkout_gate.dart';
import 'checkout_native_reminder_coordinator.dart';
import 'checkout_report_resume_repository.dart';
import 'checkout_report_gate.dart';
import 'checkout_report_resume_action.dart';
import '../auth/secondary_reset_session_guard.dart';

/// Today's explicit destination wins over a saved GPS schedule, including nulls.
({String? siteId, String? routeId}) resolveAttendanceClockInDestination({
  required Map<String, dynamic> selection,
  required Map<String, dynamic> gpsSchedule,
  String? selectedRouteId,
}) {
  String? id(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  if (selection.isNotEmpty) {
    final site = id(selection['site_id']);
    return (
      siteId: site,
      routeId: site == null ? id(selection['route_assignment_id']) : null,
    );
  }
  final route = id(selectedRouteId) ?? id(gpsSchedule['route_assignment_id']);
  return (
    siteId: route == null ? id(gpsSchedule['site_id']) : null,
    routeId: route,
  );
}

class AttendanceDestinationSiteField extends StatelessWidget {
  const AttendanceDestinationSiteField({
    super.key,
    required this.siteId,
    required this.routeId,
    required this.sites,
    required this.locked,
    required this.onChanged,
  });
  final String? siteId;
  final String? routeId;
  final List<Map<String, dynamic>> sites;
  final bool locked;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String?>(
    key: ValueKey('site:$siteId'),
    isExpanded: true,
    initialValue: siteId,
    decoration: InputDecoration(
      labelText: SkoLanguageController.tr("現場"),
      prefixIcon: Icon(Icons.business_outlined),
      border: OutlineInputBorder(),
    ),
    items: [
      DropdownMenuItem<String?>(
        value: null,
        child: Text(
          SkoLanguageController.tr("未登録（ルートで出勤）"),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      for (final site in sites)
        DropdownMenuItem<String?>(
          value: site['id']?.toString(),
          child: Text(
            site['name']?.toString() ?? SkoLanguageController.tr("現場"),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    // A route's individual stops are selected after clock-in, at arrival.
    onChanged: locked || (routeId?.trim().isNotEmpty ?? false)
        ? null
        : onChanged,
  );
}

class AttendanceVerificationPage extends StatefulWidget {
  const AttendanceVerificationPage({
    super.key,
    this.initialEventType,
    this.initialSourceClockInId,
    this.scheduledCheckoutTarget,
    @visibleForTesting this.repository,
    @visibleForTesting this.openSavedReport,
    @visibleForTesting this.reportResumeRepository,
    @visibleForTesting this.scheduledCheckoutRepositoryForTesting,
    @visibleForTesting this.groupCheckoutForTesting,
    @visibleForTesting this.journeyRepositoryForTesting,
    @visibleForTesting this.companyCategoryRepositoryForTesting,
    @visibleForTesting this.selfDeclaredRepositoryForTesting,
  });

  final CompanyWorkCategoryRepository? companyCategoryRepositoryForTesting;
  final SelfDeclaredAttendanceRepository139? selfDeclaredRepositoryForTesting;
  final String? initialEventType;

  /// Scheduled confirmation is bound to one saved clock-in, never the first
  /// open shift returned by the workspace.
  final String? initialSourceClockInId;
  final ScheduledCheckoutTarget? scheduledCheckoutTarget;
  final AttendanceVerificationRepository? repository;
  final Future<void> Function(BuildContext, Map<String, dynamic>)?
  openSavedReport;
  final CheckoutReportResumeRepository? reportResumeRepository;
  @visibleForTesting
  final ScheduledCheckoutRepository? scheduledCheckoutRepositoryForTesting;
  @visibleForTesting
  final Future<void> Function(BuildContext, String sourceId, DateTime workDate)?
  groupCheckoutForTesting;
  final RouteJourneyCaptureRepository? journeyRepositoryForTesting;

  @override
  State<AttendanceVerificationPage> createState() =>
      _AttendanceVerificationPageState();
}

class _AttendanceVerificationPageState
    extends State<AttendanceVerificationPage> {
  late final _repository =
      widget.repository ?? AttendanceVerificationRepository.maybeCreate();
  late final _scheduledSettings =
      widget.scheduledCheckoutRepositoryForTesting ??
      (widget.repository == null && SupabaseBackend.isInitialized
          ? ScheduledCheckoutRepository(SupabaseBackend.client)
          : null);
  late final _categoryRepository139 =
      widget.companyCategoryRepositoryForTesting ??
      CompanyWorkCategoryRepository.maybeCreate();
  late final SelfDeclaredAttendanceRepository139? _selfDeclaredRepository139 =
      widget.selfDeclaredRepositoryForTesting ??
      (widget.repository == null && SupabaseBackend.isInitialized
          ? SelfDeclaredAttendanceRepository139(SupabaseBackend.client)
          : null);
  SelfDeclaredAttendanceRequest139? _pendingSelfDeclared139;
  SecondaryResetSessionGuard? _pendingDeclarationGuard139;
  String? _pendingDeclarationActor139;
  final _bulkAttendanceRepository = AttendanceCloudRepository.maybeCreate();
  final _picker = ImagePicker();
  late final _journeyRepository =
      widget.journeyRepositoryForTesting ??
      RouteJourneyCaptureRepository.maybeCreate();
  List<AttendanceShiftContext> _journeyShifts = const [];
  List<String> _pendingJourneySourceIds = const [];
  final _captureMetadata = const AttendanceCaptureMetadataService();
  final _noteController = TextEditingController();

  List<Map<String, dynamic>> _workers = const [];
  List<Map<String, dynamic>> _sites = const [];
  List<Map<String, dynamic>> _recent = const [];
  int _loadEpoch139 = 0, _recentRequest139 = 0, _journeyRequest139 = 0;
  bool _recentLoading139 = false,
      _recentLoaded139 = false,
      _journeyLoading139 = false;
  String? _recentError139,
      _journeyError139,
      _recentContext139,
      _journeyContext139;
  SecondaryResetSessionGuard? _recentGuard139, _journeyGuard139;

  String get _deferredContext139 => [
    _loadEpoch139,
    _repository?.userId,
    _eventType,
    _workerId,
    _siteId,
    _routeId,
    _shift?.id,
    _shift?.workDate.toIso8601String(),
    DateUtils.dateOnly(DateTime.now()).toIso8601String(),
  ].join('|');

  void _resetDeferred139() {
    _recentRequest139++;
    _journeyRequest139++;
    unawaited(_recentGuard139?.close());
    unawaited(_journeyGuard139?.close());
    _recentGuard139 = null;
    _journeyGuard139 = null;
    _recent = const [];
    _recentLoading139 = false;
    _recentLoaded139 = false;
    _recentError139 = null;
    _recentContext139 = null;
    _journeyShifts = const [];
    _pendingJourneySourceIds = const [];
    _journeyLoading139 = false;
    _journeyError139 = null;
    _journeyContext139 = null;
  }

  List<AttendanceShiftContext> _openShifts = const [];
  bool _declaredSourcesUnavailable139 = false;
  AttendanceShiftContext? _shift;
  String? _pinnedCheckoutActor;

  String _mode = 'none';
  String? _workerId;
  String? _siteId;
  EmployeeShiftCaptureCapability58? _employeeShiftCapability58;
  EmployeeShiftKind58 _employeeShiftKind58 = EmployeeShiftKind58.day;
  late String _eventType;
  List<int> _gpsWeekdays = const [1, 2, 3, 4, 5];
  TimeOfDay _gpsTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _gpsCheckoutTime = const TimeOfDay(hour: 17, minute: 0);
  GpsWorkScheduleSelection? _gpsSelection;
  bool _gpsTwoTimesConfirmed = false;

  String? _vehicleName;
  String? _vehicleId;
  String? _routeId;
  String? _routeName;

  bool _loading = true;
  bool _saving = false;
  CaptureVerificationDraft? _pendingCaptureDraft;
  Map<String, dynamic>? _savedCaptureVerification;
  String? _savedVerificationActor;
  AttendanceShiftContext? _unconfirmedCheckout;
  bool get _editingLocked =>
      _saving ||
      _pendingCaptureDraft != null ||
      _pendingSelfDeclared139 != null ||
      _savedCaptureVerification != null ||
      _unconfirmedCheckout != null;
  bool _canManageAttendance = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _eventType = widget.initialEventType == 'clock_out'
        ? 'clock_out'
        : 'clock_in';
    _load();
  }

  @override
  void dispose() {
    unawaited(_pendingDeclarationGuard139?.close());
    _loadEpoch139++;
    _resetDeferred139();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final loadEpoch = ++_loadEpoch139;
    setState(() {
      _loading = true;
      _resetDeferred139();
    });
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = 'Supabase接続が利用できません。';
      });
      return;
    }

    try {
      if (widget.initialSourceClockInId != null) {
        _pinnedCheckoutActor ??= repository.userId;
        if (_pinnedCheckoutActor == null ||
            repository.userId != _pinnedCheckoutActor) {
          throw StateError('通知のログイン状態が変わりました。退勤確認を開き直してください。');
        }
      }
      final values = await Future.wait([
        repository.loadWorkers(),
        repository.loadSites(),
        repository.loadAttendanceSelectionWorkspace(),
        repository.loadHomeAttendanceStatus(),
        repository.canManageAttendance(),
        repository.loadEmployeeShiftCapability58(),
      ]);

      if (!mounted || loadEpoch != _loadEpoch139) return;
      final workspace = values[2] as Map<String, dynamic>;
      final selection = workspace['selection'] is Map
          ? Map<String, dynamic>.from(workspace['selection'] as Map)
          : const <String, dynamic>{};
      final schedule = workspace['gps_schedule'] is Map
          ? Map<String, dynamic>.from(workspace['gps_schedule'] as Map)
          : const <String, dynamic>{};
      final status = values[3] as HomeAttendanceStatus;
      var openShifts = status.openShifts;
      var unavailableDeclared = false;
      final declarationReader = _selfDeclaredRepository139;
      final workerRows = values[0] as List<Map<String, dynamic>>;
      if (_eventType == 'clock_out' &&
          declarationReader != null &&
          workerRows.isNotEmpty) {
        final worker = workerRows.first['id']?.toString();
        final guard = repository.captureDeferredRead139();
        var changedScope = false;
        try {
          if (worker == null || guard == null) {
            throw const SelfDeclaredAttendanceUnavailable139();
          }
          await guard.checkAfterQueuedEvents();
          final company = await repository.captureCompanyId();
          final additional = await declarationReader
              .loadOpenSources(companyId: company, workerId: worker)
              .timeout(const Duration(seconds: 2));
          await guard.checkAfterQueuedEvents();
          if (!mounted || loadEpoch != _loadEpoch139) return;
          if (await repository.captureCompanyId() != company) {
            changedScope = true;
            throw StateError('会社が変わりました。出退勤を開き直してください。');
          }
          await guard.checkAfterQueuedEvents();
          final combined = {for (final item in openShifts) item.id: item};
          for (final item in additional) {
            if (item.workerId != worker) throw StateError('未退勤の本人を確認してください。');
            combined[item.id] = item;
          }
          openShifts = combined.values.toList()
            ..sort((a, b) => a.clockIn.compareTo(b.clockIn));
        } catch (_) {
          if (changedScope || (guard != null && !guard.isCurrent)) rethrow;
          unavailableDeclared = true;
        } finally {
          unawaited(guard?.close());
        }
      }

      final scheduleDays = schedule['weekdays'] is List
          ? (schedule['weekdays'] as List)
                .whereType<num>()
                .map((value) => value.toInt())
                .toList(growable: false)
          : const <int>[1, 2, 3, 4, 5];

      var selectedMode =
          selection['mode']?.toString() ??
          (schedule['enabled'] == true ? 'gps_auto' : 'none');
      if (selectedMode == 'location') selectedMode = 'gps_auto';

      final sites = values[1] as List<Map<String, dynamic>>;
      final destination = resolveAttendanceClockInDestination(
        selection: selection,
        gpsSchedule: schedule,
        selectedRouteId: status.selectedRouteId,
      );

      final pendingCapture = await repository.loadPendingCaptureDraft();
      final gpsSelection =
          _eventType == 'clock_in' &&
              selectedMode == 'gps_auto' &&
              pendingCapture == null &&
              _scheduledSettings != null
          ? await GpsWorkScheduleSelection.load(
              repository: _scheduledSettings,
              siteId: destination.siteId,
              routeId: destination.routeId,
              fallbackWeekdays: scheduleDays,
              fallbackClockIn: gpsTimeFromDatabase(schedule['local_time']),
            )
          : null;
      final requestedSource = widget.initialSourceClockInId;
      if (requestedSource != null &&
          (widget.initialEventType != 'clock_out' ||
              openShifts.where((shift) => shift.id == requestedSource).length !=
                  1 ||
              (pendingCapture != null &&
                  (pendingCapture.payload['event_type'] != 'clock_out' ||
                      pendingCapture.payload['source_clock_in_id'] !=
                          requestedSource)))) {
        throw StateError('通知の勤務原本を確認できません。退勤確認へ戻って再読み込みしてください。');
      }
      final scheduledTarget = widget.scheduledCheckoutTarget;
      if (scheduledTarget != null) {
        final selected = openShifts
            .where((shift) => shift.id == scheduledTarget.sourceId)
            .toList();
        if (requestedSource != scheduledTarget.sourceId ||
            selected.length != 1 ||
            selected.single.workerId != scheduledTarget.workerId ||
            selected.single.workDate !=
                DateTime.parse(scheduledTarget.workDate) ||
            selected.single.siteId != scheduledTarget.siteId ||
            selected.single.routeId != scheduledTarget.routeId ||
            await repository.captureCompanyId() != scheduledTarget.companyId) {
          throw StateError('通知の本人・会社・勤務日・現場が一致しません。退勤確認へ戻ってください。');
        }
      }
      if (!mounted || loadEpoch != _loadEpoch139) return;
      if (widget.initialSourceClockInId != null &&
          repository.userId != _pinnedCheckoutActor) {
        throw StateError('通知のログイン状態が変わりました。退勤確認を開き直してください。');
      }
      setState(() {
        _workers = values[0] as List<Map<String, dynamic>>;
        _sites = sites
            .where(
              (row) =>
                  row['status']?.toString() != 'completed' ||
                  openShifts.any(
                    (shift) => shift.siteId == row['id']?.toString(),
                  ),
            )
            .toList(growable: false);
        _workerId = _workers.isEmpty ? null : _workers.first['id']?.toString();
        _siteId = destination.siteId;
        _mode = selectedMode;
        _gpsWeekdays = scheduleDays.isEmpty
            ? const [1, 2, 3, 4, 5]
            : scheduleDays;
        _gpsTime = gpsTimeFromDatabase(schedule['local_time']);
        _gpsSelection = gpsSelection;
        _gpsTwoTimesConfirmed =
            gpsSelection != null && gpsSelection.expectedRevision > 0;
        if (gpsSelection != null) {
          _gpsWeekdays = gpsSelection.draft.weekdays;
          _gpsTime = gpsSelection.draft.clockIn;
          _gpsCheckoutTime = gpsSelection.draft.checkoutReminder;
        }
        _vehicleName = status.selectedVehicleName;
        _vehicleId = status.selectedVehicleId;
        _routeId = destination.routeId;
        _routeName = status.selectedRouteName;
        _canManageAttendance = values[4] == true;
        _employeeShiftCapability58 =
            values[5] as EmployeeShiftCaptureCapability58?;
        _openShifts = openShifts;
        _declaredSourcesUnavailable139 = unavailableDeclared;
        _shift = requestedSource != null
            ? _openShifts.singleWhere((shift) => shift.id == requestedSource)
            : _eventType == 'clock_out' && _openShifts.length == 1
            ? _openShifts.single
            : null;
        if (_shift != null) _selectShift(_shift!);
        if (requestedSource != null) _workerId = _shift!.workerId;
        _pendingCaptureDraft = pendingCapture;
        if (pendingCapture != null) {
          _shift = null;
          for (final shift in _openShifts) {
            if (shift.id == pendingCapture.payload['source_clock_in_id']) {
              _shift = shift;
            }
          }
          _eventType = pendingCapture.payload['event_type'] as String;
          _employeeShiftKind58 =
              pendingCapture.payload['work_category'] == 'night'
              ? EmployeeShiftKind58.night
              : EmployeeShiftKind58.day;
          _mode = 'location_photo';
          _workerId = pendingCapture.payload['worker_id'] as String;
          _siteId = pendingCapture.payload['site_id'] as String?;
          _routeId = pendingCapture.payload['route_assignment_id'] as String?;
          _vehicleId = pendingCapture.payload['vehicle_id'] as String?;
          _noteController.text =
              pendingCapture.payload['note'] as String? ?? '';
        }
        _loading = false;
        _error = null;
      });
      unawaited(_loadJourneys139());
    } catch (error) {
      if (!mounted || loadEpoch != _loadEpoch139) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<T> _readDeferred139<T>(
    SecondaryResetSessionGuard guard,
    bool Function() current,
    Future<T> Function() read,
  ) async {
    final repository = _repository!;
    await guard.checkAfterQueuedEvents();
    if (!current()) throw StateError('Attendance context changed');
    final company = await repository.captureCompanyId();
    await guard.checkAfterQueuedEvents();
    if (!current()) throw StateError('Attendance context changed');
    final result = await read();
    await guard.checkAfterQueuedEvents();
    if (!current() || await repository.captureCompanyId() != company) {
      throw StateError('Attendance company changed');
    }
    await guard.checkAfterQueuedEvents();
    if (!current()) throw StateError('Attendance context changed');
    return result;
  }

  Future<void> _loadRecent139() async {
    final repository = _repository;
    if (repository == null) return;
    final contextKey = _deferredContext139;
    if (_recentLoading139 && _recentContext139 == contextKey) return;
    final request = ++_recentRequest139;
    await _recentGuard139?.close();
    _recentGuard139 = null;
    if (!mounted || request != _recentRequest139) return;
    setState(() {
      _recentLoading139 = true;
      _recentLoaded139 = false;
      _recentContext139 = contextKey;
      _recentError139 = null;
      _recent = const [];
    });
    SecondaryResetSessionGuard? guard;
    var accepted = false;
    bool current() =>
        mounted &&
        request == _recentRequest139 &&
        contextKey == _deferredContext139;
    try {
      guard = repository.captureDeferredRead139(
        onInvalidated: () {
          if (!mounted || request != _recentRequest139) return;
          setState(() {
            _recent = const [];
            _recentLoaded139 = false;
            _recentLoading139 = false;
            _recentError139 = 'ログイン状態が変わりました。再読み込みしてください。';
          });
        },
      );
      if (guard == null) throw StateError('Session verification unavailable');
      _recentGuard139 = guard;
      final rows = await _readDeferred139(
        guard,
        current,
        () => repository.loadRecent(),
      );
      if (!current()) return;
      setState(() {
        _recent = rows;
        _recentLoaded139 = true;
        _recentLoading139 = false;
      });
      accepted = true;
    } catch (_) {
      if (mounted && request == _recentRequest139) {
        setState(() {
          _recentLoading139 = false;
          _recentError139 = '履歴を確認できません。再読み込みしてください。';
        });
      }
    } finally {
      if (!accepted) {
        await guard?.close();
        if (identical(_recentGuard139, guard)) _recentGuard139 = null;
      }
    }
  }

  Future<void> _loadJourneys139() async {
    final journeys = _journeyRepository;
    final repository = _repository;
    if (journeys == null || repository == null) return;
    final request = ++_journeyRequest139;
    final contextKey = _deferredContext139;
    await _journeyGuard139?.close();
    _journeyGuard139 = null;
    if (!mounted || request != _journeyRequest139) return;
    setState(() {
      _journeyLoading139 = true;
      _journeyError139 = null;
      _journeyContext139 = contextKey;
      _journeyShifts = const [];
      _pendingJourneySourceIds = const [];
    });
    SecondaryResetSessionGuard? guard;
    var accepted = false;
    bool current() =>
        mounted &&
        request == _journeyRequest139 &&
        contextKey == _deferredContext139;
    try {
      guard = repository.captureDeferredRead139(
        onInvalidated: () {
          if (!mounted || request != _journeyRequest139) return;
          setState(() {
            _journeyShifts = const [];
            _pendingJourneySourceIds = const [];
            _journeyLoading139 = false;
            _journeyError139 = 'ログイン状態が変わりました。再読み込みしてください。';
          });
        },
      );
      if (guard == null) throw StateError('Session verification unavailable');
      _journeyGuard139 = guard;
      final result = await _readDeferred139(guard, current, () async {
        final pending = await journeys.allPending();
        final shifts = <AttendanceShiftContext>[];
        for (final shift in _openShifts.where(
          (row) =>
              row.routeId != null && row.verificationMode == 'location_photo',
        )) {
          // Do not convert transport/authorization failure into "not enabled".
          final workspace = await journeys.workspace(shift.id);
          if (workspace['enabled'] == true) shifts.add(shift);
        }
        return (
          pending: pending.map((draft) => draft.sourceId).toList(),
          shifts: shifts,
        );
      });
      if (!current()) return;
      setState(() {
        _pendingJourneySourceIds = result.pending;
        _journeyShifts = result.shifts;
        _journeyLoading139 = false;
      });
      accepted = true;
    } catch (_) {
      if (mounted && request == _journeyRequest139) {
        setState(() {
          _journeyLoading139 = false;
          _journeyError139 = '途中現場を確認できません。再読み込みしてください。';
        });
      }
    } finally {
      if (!accepted) {
        await guard?.close();
        if (identical(_journeyGuard139, guard)) _journeyGuard139 = null;
      }
    }
  }

  Widget _recentSection139() {
    final contextMatches = _recentContext139 == _deferredContext139;
    final ready =
        _recentLoaded139 &&
        contextMatches &&
        _recentGuard139?.isCurrent == true;
    final loading = _recentLoading139 && contextMatches;
    return ExpansionTile(
      key: const ValueKey('attendance-recent139'),
      title: Text(SkoLanguageController.tr('最近の確認')),
      onExpansionChanged: (expanded) {
        if (expanded && !ready) unawaited(_loadRecent139());
      },
      children: [
        if (loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(),
          )
        else if (!ready)
          TextButton.icon(
            key: const ValueKey('attendance-recent-retry139'),
            onPressed: () => unawaited(_loadRecent139()),
            icon: const Icon(Icons.refresh),
            label: Text(SkoLanguageController.tr(_recentError139 ?? '履歴を読み込む')),
          )
        else if (_recent.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(SkoLanguageController.tr('確認履歴はまだありません。')),
          )
        else
          for (final item in _recent)
            ListTile(
              leading: Icon(
                item['event_type'] == 'clock_in' ? Icons.login : Icons.logout,
              ),
              title: Text('${_workerName(item)} / ${_siteName(item)}'),
              subtitle: Text(
                SkoLanguageController.trParams(
                  '{value0} ・ {value1}\n{value2}',
                  {
                    'value0': _eventLabel(item['event_type']),
                    'value1': _modeLabel(item['verification_mode']),
                    'value2': _statusLabel(item),
                  },
                ),
              ),
              isThreeLine: true,
            ),
      ],
    );
  }

  void _selectShift(AttendanceShiftContext shift) {
    _shift = shift;
    _siteId = shift.siteId;
    _routeId = shift.routeId;
    _routeName = shift.routeName;
    _vehicleName = shift.vehicleName;
    _vehicleId = shift.vehicleId;
    if (_mode == 'none') {
      _mode = shift.verificationMode == 'gps_auto' ? 'gps_auto' : 'manual';
    }
  }

  String _shiftLabel(AttendanceShiftContext shift) {
    final time = shift.clockIn;
    return '${shift.workDate.month}/${shift.workDate.day} '
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} '
        '${shift.siteName ?? shift.routeName ?? '勤務'}';
  }

  Future<void> _openPastBulkAttendance() async {
    final repository = _bulkAttendanceRepository;
    if (repository == null) return;
    final count = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => BulkAttendancePage(repository: repository),
      ),
    );
    if (count == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          SkoLanguageController.trParams("{value0}件の過去出勤をまとめて登録しました", {
            "value0": count,
          }),
        ),
      ),
    );
    await _load();
  }

  Future<void> _changeMode(String? value) async {
    if (value == null) return;
    if (value != 'gps_auto') {
      setState(() => _mode = value);
      return;
    }
    if (_eventType == 'clock_out') {
      setState(() => _mode = 'gps_auto');
      return;
    }
    try {
      final selection =
          _gpsSelection ??
          await GpsWorkScheduleSelection.load(
            repository: _scheduledSettings,
            siteId: _siteId,
            routeId: _routeId,
            fallbackWeekdays: _gpsWeekdays,
            fallbackClockIn: _gpsTime,
          );
      if (!mounted) return;
      final schedule = await selection.choose(context);
      if (schedule == null || !mounted) return;

      setState(() {
        _mode = 'gps_auto';
        _gpsSelection = schedule;
        _gpsWeekdays = schedule.draft.weekdays;
        _gpsTime = schedule.draft.clockIn;
        _gpsCheckoutTime = schedule.draft.checkoutReminder;
        _gpsTwoTimesConfirmed = true;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.trParams("出退勤時刻の設定を確認できません: {value0}", {
                "value0": error,
              }),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final isClockOut = _eventType == 'clock_out';

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: kToolbarHeight,
        title: Text(
          isClockOut
              ? SkoLanguageController.tr("退勤")
              : SkoLanguageController.tr("出勤"),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            key: const ValueKey('checkout-report-resume-help'),
            tooltip: SkoLanguageController.tr('退勤後の日報'),
            onPressed: () => showCheckoutReportResumeHelp(context),
            icon: const Icon(Icons.help_outline),
          ),
          if (widget.initialSourceClockInId == null)
            const SkoNotificationBell(),
          IconButton(
            tooltip: SkoLanguageController.tr("再読み込み"),
            onPressed: _editingLocked ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  if (_pendingSelfDeclared139 != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          SkoLanguageController.isEnglish
                              ? 'The selected date and time are kept. Confirm again with the same entry.'
                              : '選んだ日時を保持しています。同じ日時で再確認してください。',
                        ),
                      ),
                    ),
                  if (_pendingCaptureDraft != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          SkoLanguageController.tr(
                            '撮影記録の登録結果が未確認です。同じ記録で再確認してください。対象・写真は変更できません。',
                          ),
                        ),
                      ),
                    ),
                  if (_error != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          SkoLanguageController.tr(_error!),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  if (_journeyRepository != null &&
                      (_journeyLoading139 ||
                          _journeyError139 != null ||
                          _journeyContext139 != _deferredContext139 ||
                          _journeyGuard139?.isCurrent != true))
                    OutlinedButton.icon(
                      key: const ValueKey('attendance-journey-state139'),
                      onPressed:
                          _saving ||
                              (_journeyLoading139 &&
                                  _journeyContext139 == _deferredContext139)
                          ? null
                          : () => unawaited(_loadJourneys139()),
                      icon:
                          _journeyLoading139 &&
                              _journeyContext139 == _deferredContext139
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                      label: Text(
                        SkoLanguageController.tr(
                          _journeyLoading139 &&
                                  _journeyContext139 == _deferredContext139
                              ? '途中現場を確認中…'
                              : '途中現場を再確認',
                        ),
                      ),
                    ),
                  if (_journeyContext139 == _deferredContext139 &&
                      _journeyGuard139?.isCurrent == true)
                    for (final pendingJourneySourceId
                        in _pendingJourneySourceIds)
                      OutlinedButton.icon(
                        onPressed: _saving
                            ? null
                            : () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => RouteJourneyCapturePage(
                                      sourceId: pendingJourneySourceId,
                                    ),
                                  ),
                                );
                                if (mounted) await _load();
                              },
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Text(SkoLanguageController.tr('保留中の途中現場記録を再確認')),
                      ),
                  if (_journeyContext139 == _deferredContext139 &&
                      _journeyGuard139?.isCurrent == true)
                    for (final journey in _journeyShifts)
                      OutlinedButton.icon(
                        onPressed: _saving || _pendingCaptureDraft != null
                            ? null
                            : () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => RouteJourneyCapturePage(
                                      sourceId: journey.id,
                                    ),
                                  ),
                                );
                                if (mounted) await _load();
                              },
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: Text(
                          '${SkoLanguageController.tr('途中現場のGPS＋写真')}: ${_shiftLabel(journey)}',
                        ),
                      ),
                  if (isClockOut && _declaredSourcesUnavailable139)
                    TextButton.icon(
                      onPressed: _editingLocked ? null : _load,
                      icon: const Icon(Icons.refresh),
                      label: Text(
                        SkoLanguageController.isEnglish
                            ? 'Other clock-ins could not be checked. Retry'
                            : 'ほかの出勤の読込を再確認',
                      ),
                    ),
                  if (isClockOut && _openShifts.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      key: ValueKey(
                        'shift:${_shift?.id}:${_openShifts.length}',
                      ),
                      initialValue: _shift?.id,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("退勤する勤務"),
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final shift in _openShifts)
                          DropdownMenuItem(
                            value: shift.id,
                            child: Text(
                              _shiftLabel(shift),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged:
                          _editingLocked ||
                              widget.initialSourceClockInId != null
                          ? null
                          : (value) {
                              if (value == null) return;
                              setState(
                                () => _selectShift(
                                  _openShifts.firstWhere(
                                    (shift) => shift.id == value,
                                  ),
                                ),
                              );
                            },
                    ),
                    const SizedBox(height: 12),
                  ],
                  const InputStepHeading(number: '①', title: '出勤方法を確認'),
                  DropdownButtonFormField<String>(
                    key: ValueKey('method:$_mode'),
                    isExpanded: true,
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
                        child: Text(
                          SkoLanguageController.tr("位置情報＋写真（確定時のみ）"),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    onChanged: _editingLocked ? null : _changeMode,
                  ),
                  if (_mode == 'gps_auto') ...[
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.schedule_outlined),
                        title: Text(SkoLanguageController.tr("GPS出勤・退勤確認の設定")),
                        subtitle: Text(
                          SkoLanguageController.trParams(
                            "{value0}\n退勤確認：{value1}",
                            {
                              "value0": GpsAutoScheduleDraft(
                                weekdays: _gpsWeekdays,
                                time: _gpsTime,
                              ).label,
                              "value1": _gpsTwoTimesConfirmed
                                  ? '${_gpsCheckoutTime.hour.toString().padLeft(2, '0')}:${_gpsCheckoutTime.minute.toString().padLeft(2, '0')}'
                                  : SkoLanguageController.tr("未設定"),
                            },
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _editingLocked || isClockOut
                            ? null
                            : () => _changeMode('gps_auto'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const InputStepHeading(number: '②', title: '勤務先を確認'),
                  AttendanceDestinationSiteField(
                    siteId: _siteId,
                    routeId: _routeId,
                    sites: _sites,
                    locked: _editingLocked || _shift != null,
                    onChanged: (value) => setState(() => _siteId = value),
                  ),
                  if (_selectedSite != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _siteLocationText(_selectedSite!),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (_canManageAttendance)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _editingLocked
                              ? null
                              : _setSelectedSiteLocation,
                          icon: const Icon(Icons.my_location),
                          label: Text(
                            SkoLanguageController.tr("この現場の基準位置を現在地で登録"),
                          ),
                        ),
                      ),
                  ],
                  if ((_vehicleName ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _ReadOnlySelectionCard(
                      icon: Icons.directions_car_outlined,
                      label: '車両',
                      value: _vehicleName!,
                    ),
                  ],
                  if ((_routeName ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _ReadOnlySelectionCard(
                      icon: Icons.route_outlined,
                      label: 'ルート',
                      value: _routeName!,
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteController,
                    enabled: !_editingLocked,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("メモ"),
                      prefixIcon: Icon(Icons.notes_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  InputStepHeading(
                    number: '③',
                    title: _savedCaptureVerification != null
                        ? '登録状況を確認して日報へ'
                        : _pendingCaptureDraft != null
                        ? '同じ写真・記録の保存状況を再確認'
                        : _mode == 'location_photo'
                        ? '写真を撮影し、位置情報と一緒に登録'
                        : '内容を確認して登録',
                    status: _mode != 'location_photo'
                        ? null
                        : _pendingCaptureDraft != null
                        ? '保存未確認'
                        : _savedCaptureVerification == null
                        ? null
                        : savedCapturePhotoRegistered(_savedCaptureVerification)
                        ? '写真登録済み'
                        : '写真未登録',
                    complete:
                        _mode == 'location_photo' &&
                        _pendingCaptureDraft == null &&
                        savedCapturePhotoRegistered(_savedCaptureVerification),
                  ),
                  FilledButton.icon(
                    onPressed:
                        _saving ||
                            (_pendingCaptureDraft == null &&
                                _savedCaptureVerification == null &&
                                (_workerId == null ||
                                    (_siteId == null && _routeId == null) ||
                                    (isClockOut && _shift == null)))
                        ? null
                        : _confirm,
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(isClockOut ? Icons.logout : Icons.login),
                    label: Text(
                      _saving
                          ? SkoLanguageController.tr("確認中…")
                          : _savedCaptureVerification != null
                          ? SkoLanguageController.tr('日報を再開')
                          : _pendingSelfDeclared139 != null
                          ? SkoLanguageController.tr('同じ日時で再確認')
                          : _pendingCaptureDraft != null
                          ? SkoLanguageController.tr('同じ撮影記録で再確認')
                          : isClockOut
                          ? SkoLanguageController.tr("退勤を確定")
                          : SkoLanguageController.tr("出勤を確定"),
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                  if (!isClockOut && _canManageAttendance) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _editingLocked
                          ? null
                          : _openPastBulkAttendance,
                      icon: const Icon(
                        Icons.playlist_add_check_circle_outlined,
                      ),
                      label: Text(SkoLanguageController.tr("過去の出勤をまとめて登録する")),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  _recentSection139(),
                ],
              ),
      ),
    );
  }

  Map<String, dynamic>? get _selectedSite {
    final id = _siteId;
    if (id == null) return null;
    for (final site in _sites) {
      if (site['id']?.toString() == id) return site;
    }
    return null;
  }

  Future<Position> _currentPosition() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw StateError('端末の位置情報サービスをONにしてください。');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('位置情報の許可が必要です。');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError('位置情報が拒否されています。iPhone設定からSKOの位置情報を許可してください。');
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  Future<void> _setSelectedSiteLocation() async {
    final repository = _repository;
    final siteId = _siteId;
    if (repository == null || siteId == null) return;

    setState(() => _saving = true);
    try {
      final position = await _currentPosition();
      await repository.updateSiteLocation(
        siteId: siteId,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("現場の基準位置を登録しました"))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("現場位置を登録できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submitSelfDeclared139() async {
    final request = _pendingSelfDeclared139;
    final guard = _pendingDeclarationGuard139;
    final target = _selfDeclaredRepository139;
    if (request == null || guard == null || target == null) {
      throw const SelfDeclaredAttendanceUnavailable139();
    }
    await guard.checkAfterQueuedEvents();
    if (_repository?.userId != _pendingDeclarationActor139) {
      throw StateError('ログイン状態を再確認してください。');
    }
    if (!await target.enabled(
      companyId: request.companyId,
      workerId: request.workerId,
    )) {
      throw const SelfDeclaredAttendanceUnavailable139();
    }
    await guard.checkAfterQueuedEvents();
    final saved = await target.record(request);
    await guard.checkAfterQueuedEvents();
    if (!mounted || !identical(request, _pendingSelfDeclared139)) return;
    setState(() {
      _savedCaptureVerification = saved;
      _savedVerificationActor = _pendingDeclarationActor139;
      _pendingSelfDeclared139 = null;
      _pendingDeclarationGuard139 = null;
    });
    unawaited(guard.close());
    await _finishSavedVerification(saved);
  }

  Future<void> _confirm() async {
    final repository = _repository;
    final workerId = _workerId;
    final siteId = _siteId;
    if (_saving ||
        repository == null ||
        (_pendingCaptureDraft == null &&
            _savedCaptureVerification == null &&
            ((_eventType == 'clock_out' && _shift == null) ||
                workerId == null ||
                (siteId == null && _routeId == null)))) {
      return;
    }
    if (widget.initialSourceClockInId != null &&
        (_eventType != 'clock_out' ||
            _shift?.id != widget.initialSourceClockInId ||
            repository.userId != _pinnedCheckoutActor)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.tr("通知と退勤する勤務が一致しません。退勤確認へ戻ってください。"),
          ),
        ),
      );
      return;
    }

    if (_mode == 'none') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("出勤方法を選択してください"))),
      );
      return;
    }

    final operationActor = repository.userId;
    if (operationActor == null) return;
    SecondaryResetSessionGuard? submissionGuard139;
    void requireActor() {
      if (repository.userId != operationActor ||
          (submissionGuard139 != null && !submissionGuard139.isCurrent)) {
        throw StateError('操作したアカウントを再確認してください');
      }
    }

    setState(() => _saving = true);
    try {
      if (_savedVerificationActor != null &&
          repository.userId != _savedVerificationActor) {
        throw StateError('操作したアカウントを再確認してください');
      }
      final uncertain = _unconfirmedCheckout;
      if (uncertain != null) {
        final recovered = await repository.recoverClockOut(uncertain);
        requireActor();
        if (recovered == null) {
          throw StateError('退勤の保存結果を確認できませんでした。再読み込みしてください');
        }
        _savedCaptureVerification = recovered;
        _unconfirmedCheckout = null;
      }
      final completed = _savedCaptureVerification;
      if (completed != null) {
        await _finishSavedVerification(completed);
        return;
      }
      final pending = _pendingCaptureDraft;
      if (pending != null) {
        final saved = await repository.submitCaptureDraft(pending);
        requireActor();
        if (mounted) {
          setState(() {
            _pendingCaptureDraft = null;
            _savedCaptureVerification = saved;
            _savedVerificationActor = operationActor;
          });
        }
        await _finishSavedVerification(saved);
        return;
      }
      if (workerId == null) {
        throw StateError('社員情報を確認してください');
      }
      if (_pendingSelfDeclared139 != null) {
        await _submitSelfDeclared139();
        return;
      }
      final intentGuard = repository.captureDeferredRead139();
      submissionGuard139 = intentGuard;
      if (intentGuard == null) throw StateError('ログイン状態を再確認してください。');
      await intentGuard.checkAfterQueuedEvents();
      final companyFuture = repository
          .captureCompanyId()
          .timeout(const Duration(seconds: 2))
          .then<String?>(
            (value) => value,
            onError: (Object _, StackTrace __) => null,
          );
      final source = _shift;
      final event = _eventType;
      final route = _routeId;
      bool current() =>
          mounted &&
          intentGuard.isCurrent &&
          repository.userId == operationActor &&
          _workerId == workerId &&
          _siteId == siteId &&
          _routeId == route &&
          _eventType == event &&
          _shift?.id == source?.id;
      Future<CompanyWorkCategoryPolicy?> readPolicy() async {
        final company = await companyFuture;
        if (company == null) throw StateError('会社を確認できません。再確認してください。');
        await intentGuard.checkAfterQueuedEvents();
        if (!current()) throw StateError('出退勤の対象を再確認してください。');
        final policy = _categoryRepository139 == null
            ? null
            : (await _categoryRepository139
                      .load(company)
                      .timeout(const Duration(seconds: 2)))
                  .policy;
        await intentGuard.checkAfterQueuedEvents();
        if (!current()) throw StateError('出退勤の対象を再確認してください。');
        return policy;
      }

      if (!current()) throw StateError('出退勤の対象を再確認してください。');
      if (!mounted) return;
      final intent = event == 'clock_in'
          ? await showClockInIntent139(
              context,
              now: DateTime.now(),
              isCurrent: current,
              policyFuture: readPolicy(),
            )
          : await showClockOutIntent139(
              context,
              now: DateTime.now(),
              sourceClockInAt: source!.clockIn,
              sourceCategory:
                  source.declaredWorkCategory ?? source.workCategory,
              isCurrent: current,
            );
      await intentGuard.checkAfterQueuedEvents();
      if (!current() || intent == null) return;
      final company = await companyFuture;
      if (company == null) throw StateError('会社を確認できません。再確認してください。');
      if (await repository.captureCompanyId() != company) {
        throw StateError('会社を再確認してください。');
      }
      await intentGuard.checkAfterQueuedEvents();
      if (intent.enteredLater) {
        final jst = intent.actualAt.toUtc().add(const Duration(hours: 9));
        final request = SelfDeclaredAttendanceRequest139(
          companyId: company,
          workerId: workerId,
          eventType: event,
          actualAt: intent.actualAt,
          workDate: event == 'clock_out'
              ? source!.workDate
              : DateTime(jst.year, jst.month, jst.day),
          workCategory: intent.workCategory,
          siteId: siteId,
          routeAssignmentId: route,
          sourceClockInId: event == 'clock_out' ? source!.id : null,
          expectedSourceRevision: event == 'clock_out'
              ? source!.sourceRevision
              : 0,
        );
        setState(() {
          _pendingSelfDeclared139 = request;
          _pendingDeclarationGuard139 = intentGuard;
          _pendingDeclarationActor139 = operationActor;
        });
        await _submitSelfDeclared139();
        return;
      }
      if (event == 'clock_in') {
        final night = intent.workCategory.contains('night');
        if (night && _employeeShiftCapability58?.nightCapture != true) {
          throw StateError('夜勤の登録機能を確認できません。選択した夜勤を日勤として保存せず、再確認してください。');
        }
        setState(() {
          _employeeShiftKind58 = night
              ? EmployeeShiftKind58.night
              : EmployeeShiftKind58.day;
          if (night) _mode = 'location_photo';
        });
      }
      // Recover already-saved/uncertain requests above before checking a new end.
      // Fail before requesting a new photograph, location or signature.
      if (_eventType == 'clock_out' &&
          _shift != null &&
          isSameAttendanceMinute(_shift!.clockIn, DateTime.now())) {
        throw StateError(sameMinuteCheckoutMessage);
      }
      if (_eventType == 'clock_in') {
        if (_mode == 'gps_auto') {
          if (!_gpsTwoTimesConfirmed) {
            await _changeMode('gps_auto');
            requireActor();
            if (!_gpsTwoTimesConfirmed || !mounted) return;
          }
          if (!mounted) return;
          final selection = _gpsSelection;
          if (selection == null) throw StateError('出退勤時刻の保存機能を確認できません。');
          if (!await selection.save(
            context,
            siteId: siteId,
            routeId: _routeId,
          )) {
            return;
          }
          requireActor();
        } else {
          await repository.saveAttendanceSelection(
            mode: _mode,
            siteId: siteId,
            weekdays: _mode == 'gps_auto' ? _gpsWeekdays : null,
            localTime: _mode == 'gps_auto'
                ? '${_gpsTime.hour.toString().padLeft(2, '0')}:${_gpsTime.minute.toString().padLeft(2, '0')}:00'
                : null,
          );
        }
        if (_mode != 'gps_auto') {
          await GpsAutoAttendanceService.instance.refresh();
        }
        await repository.validateNewClockInOptions();
      }

      if (_mode == 'gps_auto' && _eventType == 'clock_in') {
        final position = await _currentPosition();
        final result = await repository.attemptGpsAutoAttendance(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracyM: position.accuracy,
        );
        if (!mounted) return;
        final status = result['status']?.toString() ?? '';
        if (status == 'clocked_in') {
          await ScheduledCheckoutGateController.instance.requestCheck();
          unawaited(CheckoutNativeReminderCoordinator.refreshCurrent());
          requireActor();
        }
        if (!mounted) return;
        final message = switch (status) {
          'clocked_in' => 'GPS自動出勤で出勤を記録しました',
          'outside_site' => '現場にいないようなのでGPS自動出勤は出勤を登録しませんでした',
          'site_location_missing' => '現場の基準位置が未登録のためGPS自動出勤を登録しませんでした',
          'route_location_missing' => 'ルート内の駐車場・経由地にGPS基準位置がないため自動出勤を登録しませんでした',
          'already_recorded' => '本日の出勤はすでに登録されています',
          _ => 'GPS自動出勤の曜日・取得時間を保存しました',
        };
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(SkoLanguageController.tr(message))),
        );
        Navigator.of(context).pop(true);
        return;
      }

      double? latitude;
      double? longitude;
      double? accuracy;
      double? distance;
      var proximityStatus = 'not_checked';
      Uint8List? photoBytes;
      String? photoFilename;

      GpsPhotoCaptureResult? capture;
      if (_mode == 'location_photo' && await repository.captureEnabled()) {
        final captureContext = CaptureShiftContext(
          companyId: await repository.captureCompanyId(),
          workDate: (_shift?.workDate ?? DateTime.now())
              .toIso8601String()
              .substring(0, 10),
          requestedMethod: _mode,
          sourceClockInId: _shift?.id,
          siteId: siteId,
          routeId: _shift?.routeId ?? _routeId,
          vehicleId: _shift?.vehicleId ?? _vehicleId,
        );
        capture = await GpsPhotoCaptureController(
          camera: () async {
            final image = await _picker.pickImage(
              source: ImageSource.camera,
              imageQuality: 85,
              maxWidth: 2200,
            );
            if (image == null) {
              return null;
            }
            final observedAt = DateTime.now();
            return CapturedPhoto(
              bytes: await image.readAsBytes(),
              observedAt: observedAt,
              capturedAt: await _captureMetadata.readPhotoCapturedAt(
                image.path,
              ),
            );
          },
          sampleGps: () async {
            final position = await _currentPosition();
            return CapturedGpsSample(
              latitude: position.latitude,
              longitude: position.longitude,
              sampledAt: position.timestamp,
              accuracyM: position.accuracy,
              address: await _captureMetadata.reverseGeocodeCapturedLocation(
                latitude: position.latitude,
                longitude: position.longitude,
              ),
            );
          },
          upload: (photo, context) =>
              repository.uploadCapturedPhoto(photo, context, workerId),
          prompt: _promptCaptureFailure,
          now: DateTime.now,
        ).capture(captureContext);
        latitude = capture.gps?.latitude;
        longitude = capture.gps?.longitude;
        accuracy = capture.gps?.accuracyM;
      }

      if (capture == null &&
          (_mode == 'location_photo' || _mode == 'gps_auto')) {
        final position = await _currentPosition();
        latitude = position.latitude;
        longitude = position.longitude;
        accuracy = position.accuracy;

        final site = _selectedSite;
        final siteLatitude = _asDouble(site?['latitude']);
        final siteLongitude = _asDouble(site?['longitude']);
        if (siteId == null) {
          proximityStatus = 'not_checked';
        } else if (siteLatitude == null || siteLongitude == null) {
          proximityStatus = 'site_location_missing';
        } else {
          distance = Geolocator.distanceBetween(
            latitude,
            longitude,
            siteLatitude,
            siteLongitude,
          );
          proximityStatus = distance <= 300 ? 'near_site' : 'outside_radius';
        }
      }

      if (capture != null && latitude != null && longitude != null) {
        final siteLatitude = _asDouble(_selectedSite?['latitude']);
        final siteLongitude = _asDouble(_selectedSite?['longitude']);
        if (siteId != null && siteLatitude != null && siteLongitude != null) {
          distance = Geolocator.distanceBetween(
            latitude,
            longitude,
            siteLatitude,
            siteLongitude,
          );
          proximityStatus = distance <= 300 ? 'near_site' : 'outside_radius';
        } else if (siteId != null) {
          proximityStatus = 'site_location_missing';
        }
      }

      if (_mode == 'location_photo' && capture == null) {
        final photo = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          maxWidth: 2200,
        );
        if (photo == null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                SkoLanguageController.tr("写真撮影をキャンセルしたため、確認は登録していません。"),
              ),
            ),
          );
          return;
        }
        photoBytes = await photo.readAsBytes();
        photoFilename = photo.name;
      }

      if (_eventType == 'clock_out') {
        _unconfirmedCheckout = capture == null ? _shift : null;
        _savedVerificationActor = operationActor;
      }
      requireActor();
      final saved = await repository.createVerification(
        workerId: workerId,
        siteId: siteId,
        eventType: _eventType,
        workCategory: _employeeShiftKind58,
        verificationMode: _mode,
        latitude: latitude,
        longitude: longitude,
        accuracyM: accuracy,
        distanceToSiteM: distance,
        proximityStatus: proximityStatus,
        photoBytes: photoBytes,
        photoFilename: photoFilename,
        note: _noteController.text,
        shift: _shift,
        capture: capture,
        onCaptureDraftPrepared: (draft) {
          if (mounted) {
            setState(() => _pendingCaptureDraft = draft);
          }
        },
      );

      requireActor();
      if (mounted) {
        setState(() {
          _pendingCaptureDraft = null;
          _savedCaptureVerification = saved;
          _savedVerificationActor = operationActor;
          _unconfirmedCheckout = null;
        });
      }
      await _finishSavedVerification(saved);
    } catch (error) {
      if (!mounted) return;
      if (error is ArchivedCaptureVerification &&
          _pendingCaptureDraft != null) {
        final pending = _pendingCaptureDraft!;
        final restart = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: Text(SkoLanguageController.tr('以前の出勤は履歴化されています')),
            content: Text(
              SkoLanguageController.tr(
                'この出勤は削除・修正後の履歴に保存されています。同じ記録では再出勤できません。記録と写真を保持して、新しい出勤を始めます。',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(SkoLanguageController.tr('戻る')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(SkoLanguageController.tr('新しい出勤を始める')),
              ),
            ],
          ),
        );
        if (restart == true && mounted && repository.userId == operationActor) {
          try {
            await repository.acknowledgeArchivedCaptureDraft(pending);
            requireActor();
            if (!mounted) return;
            setState(() {
              _pendingCaptureDraft = null;
              _noteController.clear();
            });
            await _load();
          } catch (recoveryError) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    SkoLanguageController.trParams("確認を登録できませんでした: {value0}", {
                      "value0": recoveryError,
                    }),
                  ),
                ),
              );
            }
          }
        }
        return;
      }
      if (error is PostgrestException &&
          error.message == 'existing_night_record_requires_manager_review') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.isEnglish
                  ? 'A night shift is already recorded for this date. Ask your administrator to check it.'
                  : '同日に夜勤扱いの既存記録があります。管理者に確認してください。',
            ),
          ),
        );
        return;
      }
      if (error is PostgrestException &&
          error.code == 'P0001' &&
          error.message == 'finish current visit before clock-out') {
        _unconfirmedCheckout = null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr('作業中の現場があります。現場移動を記録してから退勤してください。'),
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      if (isSameMinuteCheckoutError(error)) {
        _unconfirmedCheckout = null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(SkoLanguageController.tr(sameMinuteCheckoutMessage)),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _savedCaptureVerification != null
                ? SkoLanguageController.trParams(
                    "退勤は記録済みです。日報を開けませんでした: {value0}",
                    {"value0": error},
                  )
                : SkoLanguageController.trParams("確認を登録できませんでした: {value0}", {
                    "value0": error,
                  }),
          ),
        ),
      );
    } finally {
      if (!identical(submissionGuard139, _pendingDeclarationGuard139)) {
        unawaited(submissionGuard139?.close());
      }
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _finishSavedVerification(Map<String, dynamic> saved) async {
    if (!mounted) return;
    if (_savedVerificationActor == null ||
        _repository?.userId != _savedVerificationActor) {
      throw StateError('操作したアカウントを再確認してください');
    }
    if (widget.initialSourceClockInId != null &&
        saved['source_clock_in_id'] != widget.initialSourceClockInId) {
      throw StateError('通知と保存された退勤の勤務原本が一致しません。再確認してください。');
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _eventType == 'clock_in'
              ? SkoLanguageController.tr("出勤を確認しました")
              : SkoLanguageController.tr("退勤を確認しました"),
        ),
      ),
    );

    if (_eventType == 'clock_out') {
      unawaited(CheckoutNativeReminderCoordinator.refreshCurrent());
      final sourceId = saved['source_clock_in_id']?.toString() ?? _shift?.id;
      final date =
          DateTime.tryParse(saved['work_date']?.toString() ?? '') ??
          _shift?.workDate;
      final siteId = saved['site_id']?.toString() ?? _shift?.siteId ?? _siteId;
      final routeId =
          saved['route_assignment_id']?.toString() ??
          _shift?.routeId ??
          _routeId;
      final reportWorkerId = _workerId;
      if (sourceId == null) throw StateError('退勤した勤務原本を確認できません。');
      final gateHandled = await CheckoutReportGateController.instance
          .handleSavedCheckout(sourceId);
      if (!mounted) return;
      if (_repository?.userId != _savedVerificationActor) {
        throw StateError('操作したアカウントを再確認してください');
      }
      if (gateHandled) {
        // The outer gate owns authoritative registration and isolates this
        // ordinary Navigator before it returns to its previous screen.
        if (mounted) {
          Navigator.of(context).pop(true);
        }
        return;
      }
      if (widget.openSavedReport != null &&
          sourceId.isNotEmpty &&
          date != null &&
          siteId != null &&
          routeId == null) {
        final groupOverride = widget.groupCheckoutForTesting;
        if (groupOverride != null) {
          await groupOverride(context, sourceId, date);
        } else {
          await showGroupCheckoutAfterPersonalSave(
            context,
            anchorId: sourceId,
            workDate: date,
          );
        }
        if (!mounted) return;
        if (_repository?.userId != _savedVerificationActor) {
          throw StateError('操作したアカウントを再確認してください');
        }
      }
      final reportOverride = widget.openSavedReport;
      if (reportOverride != null) {
        await reportOverride(context, saved);
        // The legacy override is test-only. Production always verifies the
        // saved server state below, never the Navigator return value.
        if (widget.reportResumeRepository != null &&
            !await _confirmSavedReporter(saved)) {
          return;
        }
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WorkSessionReportEntry139(
            anchorSourceId: sourceId,
            expectedReportId: null,
            beforeLegacy: (context) async {
              if (sourceId.isNotEmpty &&
                  date != null &&
                  siteId != null &&
                  routeId == null) {
                final group = widget.groupCheckoutForTesting;
                if (group != null) {
                  await group(context, sourceId, date);
                } else {
                  await showGroupCheckoutAfterPersonalSave(
                    context,
                    anchorId: sourceId,
                    workDate: date,
                  );
                }
              }
            },
            reportBuilder: (context, binding) => DailyReportPage(
              initialReportId: binding.reportId,
              workSession139: binding,
              initialDate: binding.candidates.workDate,
              initialSiteId: binding.candidates.siteId,
              initialRouteAssignmentId: binding.candidates.routeAssignmentId,
              vehicleClockInId:
                  saved['source_clock_in_id']?.toString() ?? _shift?.id,
              groupClockInAnchorId:
                  saved['source_clock_in_id']?.toString() ?? _shift?.id,
            ),
          ),
        ),
      );
      if (!mounted) return;
      if (_repository?.userId != _savedVerificationActor) {
        throw StateError('操作したアカウントを再確認してください');
      }
      if (!await _confirmSavedReporter(saved)) {
        return;
      }
      if (!mounted) return;
      final reportState =
          await (widget.reportResumeRepository ??
                  CheckoutReportResumeRepository.maybeCreate())!
              .inspectSavedCheckout(saved);
      if (!mounted) return;
      if (_repository?.userId != _savedVerificationActor) {
        throw StateError('操作したアカウントを再確認してください');
      }
      if (!reportState.responsibleSignatureSaved) {
        Navigator.of(context).pop(true);
        return;
      }
      var signedCheckoutBilling = false;
      if (routeId != null) {
        try {
          signedCheckoutBilling = await _repository!
              .usesSignedCheckoutBilling();
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  SkoLanguageController.isEnglish
                      ? 'Could not confirm the updated billing flow. Showing the saved quantity screen; attendance was already saved.'
                      : SkoLanguageController.tr(
                          "請求の更新方式を確認できませんでした。保存済み数量の画面を表示します。退勤記録は保存済みです。",
                        ),
                ),
              ),
            );
          }
        }
      }
      if (!mounted) return;
      if (_repository?.userId != _savedVerificationActor) {
        throw StateError('操作したアカウントを再確認してください');
      }
      if (routeId != null &&
          date != null &&
          reportWorkerId != null &&
          !signedCheckoutBilling) {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => RouteCustomerDayQuantityPage(
              workerId: reportWorkerId,
              workDate: date,
            ),
          ),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } else {
      Navigator.of(context).pop(true);
    }
  }

  Future<bool> _confirmSavedReporter(Map<String, dynamic> saved) async {
    final reader =
        widget.reportResumeRepository ??
        CheckoutReportResumeRepository.maybeCreate();
    if (reader == null) throw StateError('日報の保存状態を確認できません。');
    final state = await reader.inspectSavedCheckout(saved);
    if (!mounted) return false;
    if (_repository?.userId != _savedVerificationActor) {
      throw StateError('操作したアカウントを再確認してください');
    }
    if (!state.reporterSignatureSaved) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.removeCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.tr(
              '退勤は記録済みです。日報の登録と報告者サインを完了してください。出勤し直す必要はありません。',
            ),
          ),
        ),
      );
      return false;
    }
    if (!state.responsibleSignatureSaved) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.removeCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(SkoLanguageController.tr('現場責任者のサインがないため、給与に未反映です。')),
        ),
      );
    }
    return true;
  }

  Future<CaptureDecision> _promptCaptureFailure(CaptureFailure failure) async {
    if (!mounted) {
      return CaptureDecision.confirm;
    }
    final message = switch (failure) {
      CaptureFailure.camera => '写真が未登録です。撮り直すか、未登録の状態を残して確認してください。',
      CaptureFailure.gps => '撮影時のGPSを取得できませんでした。撮り直すか、取得失敗を残して確認してください。',
      CaptureFailure.upload => '写真の送信に失敗しました。撮り直すか、送信失敗を残して確認してください。',
    };
    return await showDialog<CaptureDecision>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Text(SkoLanguageController.tr('撮影情報の確認')),
            content: Text(SkoLanguageController.tr(message)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, CaptureDecision.retake),
                child: Text(SkoLanguageController.tr('撮り直す')),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(context, CaptureDecision.confirm),
                child: Text(SkoLanguageController.tr('確認')),
              ),
            ],
          ),
        ) ??
        CaptureDecision.confirm;
  }

  String _modeLabel(Object? mode) => switch (mode?.toString()) {
    'none' => '未選択',
    'gps_auto' || 'location' => 'GPS自動出勤',
    'location_photo' => '位置情報＋写真',
    _ => '手動',
  };

  String _eventLabel(Object? eventType) =>
      eventType == 'clock_out' ? '退勤' : '出勤';

  String _workerName(Map<String, dynamic> item) {
    final worker = item['workers'];
    return worker is Map ? worker['name']?.toString() ?? '' : '';
  }

  String _siteName(Map<String, dynamic> item) {
    final site = item['sites'];
    final siteName = site is Map ? site['name']?.toString().trim() ?? '' : '';
    if (siteName.isNotEmpty) return siteName;
    final route = item['route_assignments'];
    final routeName = route is Map
        ? route['route_name']?.toString().trim() ?? ''
        : '';
    return routeName.isNotEmpty ? routeName : '勤務先未登録';
  }

  String _statusLabel(Map<String, dynamic> item) {
    switch (item['proximity_status']) {
      case 'near_site':
        final distance = _asDouble(item['distance_to_site_m']);
        return distance == null ? '現場付近で確認' : '現場付近で確認（約${distance.round()}m）';
      case 'outside_radius':
        final distance = _asDouble(item['distance_to_site_m']);
        return distance == null ? '基準範囲外' : '基準範囲外（約${distance.round()}m）';
      case 'site_location_missing':
        return '位置取得済み・現場基準位置未登録';
      default:
        return '本人操作で確認';
    }
  }

  String _siteLocationText(Map<String, dynamic> site) {
    final lat = _asDouble(site['latitude']);
    final lon = _asDouble(site['longitude']);
    if (lat == null || lon == null) return '基準位置: 未登録';
    return '基準位置: 登録済み / GPS判定半径 300m';
  }

  double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}

class _ReadOnlySelectionCard extends StatelessWidget {
  const _ReadOnlySelectionCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(SkoLanguageController.tr(label)),
        subtitle: Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}

import 'required_document_evidence_notice.dart';

import 'dart:io';

import 'package:flutter/material.dart';

import '../attendance/attendance_verification_repository.dart';
import '../../international/language_controller.dart';
import 'home_attention_repository.dart';
import '../notifications/notification_settings_button.dart';
import '../notifications/required_document_labels.dart';
import 'home_route_action_state.dart';
import 'initial_company_rates_card.dart';
import 'home_appearance.dart';
import 'home_information_card.dart';
import 'home_action_order_policy.dart';
import 'home_card_metrics.dart';
import 'home_membership_repository.dart';

enum HomeShortcutAccess { general, subAdmin, viewer, admin }

final _cjkHomeLabel = RegExp(
  r'[\u1100-\u11ff\u3040-\u30ff\u3130-\u318f\u3400-\u9fff\uac00-\ud7af\uf900-\ufaff]',
);

class HomeShortcut {
  const HomeShortcut(
    this.key,
    this.label,
    this.icon, {
    this.twoLineLabel,
    this.access = HomeShortcutAccess.general,
    this.decorateIcon,
  });

  final String key;
  final String label;
  final String? twoLineLabel;
  final IconData icon;
  final HomeShortcutAccess access;
  final Widget Function(Widget child)? decorateIcon;
}

class FriendlyHomeContent extends StatelessWidget {
  const FriendlyHomeContent({
    super.key,
    required this.identity,
    required this.requiredDocumentAttention,
    required this.moduleEnabled,
    this.announcementCard,
    this.tutorialCard,
    this.weatherCard,
    this.trafficCard,
    this.showWeatherForecast = true,
    this.showTrafficGuidance = true,
    this.gridColumns = 2,
    this.actionOrder = const <String>[],
    this.visibleHomeKeys = const <String>{},
    this.shortcuts = const <HomeShortcut>[],
    this.showAttendanceReport = true,
    this.showTodayAttendance = true,
    this.attendanceUpdateCount,
    this.attendanceUpdateUnavailable = false,
    this.attendanceUpdateLoading = false,
    this.onRetryAttendanceUpdate,
    this.attendanceStatus = const HomeAttendanceStatus(),
    this.routeActionState = HomeRouteActionState.unavailable,
    this.optionalClockInAllowed = true,
    this.hasPendingRouteRecord = false,
    this.hasPendingRouteReports = false,
    this.appearance = const HomeAppearance(),
    this.contentTopInset = 10,
    required this.onOpen,
    required this.onRefresh,
    this.onReorderAction,
  });

  final HomeIdentity identity;
  final RequiredDocumentAttention requiredDocumentAttention;
  final Widget? announcementCard;
  final Widget? tutorialCard;
  final Widget? weatherCard;
  final Widget? trafficCard;
  final bool showWeatherForecast;
  final bool showTrafficGuidance;
  final bool Function(String key) moduleEnabled;
  final int gridColumns;
  final List<String> actionOrder;
  final Set<String> visibleHomeKeys;
  final List<HomeShortcut> shortcuts;
  final bool showAttendanceReport;
  final bool showTodayAttendance;
  final int? attendanceUpdateCount;
  final bool attendanceUpdateUnavailable;
  final bool attendanceUpdateLoading;
  final Future<void> Function()? onRetryAttendanceUpdate;
  final HomeAttendanceStatus attendanceStatus;
  final HomeRouteActionState routeActionState;
  final bool optionalClockInAllowed;
  final bool hasPendingRouteRecord;
  final bool hasPendingRouteReports;
  final HomeAppearance appearance;
  final double contentTopInset;
  final Future<void> Function(String key) onOpen;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String draggedKey, String targetKey)?
  onReorderAction;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final wallpaperPath = appearance.wallpaperPath;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (wallpaperPath != null && File(wallpaperPath).existsSync())
          Opacity(
            opacity: appearance.wallpaperOpacity,
            child: Image.file(File(wallpaperPath), fit: BoxFit.cover),
          ),
        RefreshIndicator(
          onRefresh: onRefresh,
          child: SingleChildScrollView(
            key: const ValueKey<String>('friendly-home-scroll'),
            primary: false,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, contentTopInset, 16, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (announcementCard != null) announcementCard!,
                if (tutorialCard != null) tutorialCard!,
                if (!identity.isSupportAccount &&
                    (requiredDocumentAttention.hasMissing ||
                    identity.isViewer)) ...[
                  const SizedBox(height: 12),
                  Opacity(
                    opacity: appearance.cardOpacity,
                    child: _RequiredDocumentAttentionCard(
                      key: const ValueKey('home-attention-card'),
                      attention: requiredDocumentAttention,
                      onOpen: onOpen,
                    ),
                  ),
                ],
                if (!identity.isSupportAccount &&
                    requiredDocumentAttention.hasUnknownDocumentEvidence) ...[
                  const SizedBox(height: 12),
                  RequiredDocumentEvidenceNotice(
                    attention: requiredDocumentAttention,
                    onOpen: () => onOpen('notifications'),
                  ),
                ],
                if (hasPendingRouteReports ||
                    (hasPendingRouteRecord && !showAttendanceReport))
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.edit_document),
                      title: Text(
                        SkoLanguageController.tr(
                          hasPendingRouteReports ? '現場別日報を再開' : '保留記録を再確認',
                        ),
                      ),
                      subtitle: Text(
                        SkoLanguageController.tr('退勤後も記録・サインを仕上げられます'),
                      ),
                      onTap: () => onOpen('route_visit_recover'),
                    ),
                  ),
                if (const {'owner', 'admin'}.contains(identity.role))
                  const InitialCompanyRatesCard(),
                const SizedBox(height: 14),
                _OrderedHomeContent(
                  weatherCard: showWeatherForecast ? weatherCard : null,
                  trafficCard: showTrafficGuidance ? trafficCard : null,
                  attentionCard: null,
                  identity: identity,
                  moduleEnabled: moduleEnabled,
                  gridColumns: gridColumns,
                  actionOrder: actionOrder,
                  visibleHomeKeys: visibleHomeKeys,
                  shortcuts: shortcuts,
                  showAttendanceReport: showAttendanceReport,
                  showTodayAttendance: showTodayAttendance,
                  attendanceUpdateCount: attendanceUpdateCount,
                  attendanceUpdateUnavailable: attendanceUpdateUnavailable,
                  attendanceUpdateLoading: attendanceUpdateLoading,
                  onRetryAttendanceUpdate: onRetryAttendanceUpdate,
                  attendanceStatus: attendanceStatus,
                  routeActionState: routeActionState,
                  optionalClockInAllowed: optionalClockInAllowed,
                  hasPendingRouteRecord: hasPendingRouteRecord,
                  appearance: appearance,
                  onOpen: onOpen,
                  onReorderAction: onReorderAction,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RequiredDocumentAttentionCard extends StatefulWidget {
  const _RequiredDocumentAttentionCard({
    super.key,
    required this.attention,
    required this.onOpen,
  });

  final RequiredDocumentAttention attention;
  final Future<void> Function(String key) onOpen;

  @override
  State<_RequiredDocumentAttentionCard> createState() =>
      _RequiredDocumentAttentionCardState();
}

class _RequiredDocumentAttentionCardState
    extends State<_RequiredDocumentAttentionCard> {
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final scheme = Theme.of(context).colorScheme;
    return HomeInformationCard(
      heightFactor: 0.8,
      icon: Icons.notifications_active_outlined,
      leading: const Text('⚠️', style: TextStyle(fontSize: 25, height: 1)),
      title: SkoLanguageController.tr('要対応'),
      details:
          (widget.attention.notificationPreviewItems.isEmpty
                  ? widget.attention.notificationPreviews
                  : widget.attention.notificationPreviewItems
                        .map(attentionItemPreview)
                        .toList())
              .join('\n'),
      trailing: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '${SkoLanguageController.tr('未対応')} ${widget.attention.unresolvedCount}${SkoLanguageController.isEnglish ? '' : '件'}',
          style: TextStyle(color: scheme.error, fontWeight: FontWeight.w900),
        ),
      ),
      onTap: () => widget.onOpen('notifications'),
    );
  }
}

class _PersonalAttendanceCard extends StatelessWidget {
  const _PersonalAttendanceCard({
    required this.status,
    required this.routeActionState,
    required this.optionalClockInAllowed,
    required this.hasPendingRouteRecord,
    required this.vehicleRoutesEnabled,
    required this.buttonOpacity,
    required this.onOpen,
  });

  final HomeAttendanceStatus status;
  final HomeRouteActionState routeActionState;
  final bool optionalClockInAllowed;
  final bool hasPendingRouteRecord;
  final bool vehicleRoutesEnabled;
  final double buttonOpacity;
  final Future<void> Function(String key) onOpen;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final colors = Theme.of(context).colorScheme;
    final isWorking = status.phase == HomeAttendancePhase.working;
    final canClockIn =
        optionalClockInAllowed &&
        status.openShifts.isEmpty &&
        (status.phase == HomeAttendancePhase.notStarted ||
            status.phase == HomeAttendancePhase.finished);
    // A selected route is only a future destination. These controls belong to
    // one confirmed, currently open route shift, including when selection has
    // subsequently changed.
    final hasActiveRouteShift =
        isWorking &&
        status.openShifts.length == 1 &&
        (status.openShifts.single.routeId?.trim().isNotEmpty ?? false);
    final hasRouteDestination =
        hasActiveRouteShift ||
        (status.selectedRouteId?.trim().isNotEmpty ?? false);
    final routeName =
        status.selectedRouteName ??
        (hasActiveRouteShift ? status.openShifts.single.routeName : null);
    final disabledActionStyle = OutlinedButton.styleFrom(
      disabledForegroundColor: colors.onSurface.withValues(alpha: 0.38),
      side: BorderSide(color: colors.onSurface.withValues(alpha: 0.12)),
    );

    return _CompactAttendanceCard133(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 11.2, 16, 11.2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    SkoLanguageController.tr('本日の勤怠報告'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isWorking
                          ? colors.primaryContainer
                          : colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      SkoLanguageController.tr(status.phaseLabel),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5.4),
              Text(
                SkoLanguageController.trParams("選択中の出勤方法：{value0}", {
                  "value0": SkoLanguageController.tr(
                    status.verificationModeLabel,
                  ),
                }),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (status.verificationMode == 'gps_auto' &&
                  status.gpsTime?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 1.8),
                Text(
                  SkoLanguageController.trParams("GPS自動出勤：{value0} {value1}", {
                    "value0": _weekdayLabel(status.gpsWeekdays),
                    "value1": _shortTime(status.gpsTime!),
                  }),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
              if (!hasRouteDestination &&
                  status.siteName?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 1.8),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onOpen('workplace_select'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            SkoLanguageController.trParams("選択中の現場：{value0}", {
                              "value0": status.siteName,
                            }),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Icon(Icons.chevron_right, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
              if (vehicleRoutesEnabled &&
                  status.selectedVehicleName?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 1.8),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onOpen('attendance_method_vehicle'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            SkoLanguageController.trParams("選択中の車両：{value0}", {
                              "value0": status.selectedVehicleName,
                            }),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Icon(Icons.chevron_right, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
              if (vehicleRoutesEnabled &&
                  routeName?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 1.8),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onOpen('workplace_select'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            SkoLanguageController.trParams("選択中のルート：{value0}", {
                              "value0": routeName,
                            }),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Icon(Icons.chevron_right, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
              if (status.clockIn != null || status.clockOut != null) ...[
                const SizedBox(height: 3),
                Text(
                  SkoLanguageController.trParams("出勤 {value0}　退勤 {value1}", {
                    "value0": _time(status.clockIn),
                    "value1": _time(status.clockOut),
                  }),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Opacity(
                opacity: buttonOpacity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => onOpen('workplace_select'),
                      icon: const Icon(
                        Icons.place_outlined,
                        color: Color(0xFFC94D59),
                      ),
                      label: Text(SkoLanguageController.tr('現場の選択（1現場／複数現場）')),
                    ),
                    const SizedBox(height: 5.4),
                    OutlinedButton.icon(
                      onPressed: () => onOpen('attendance_method_vehicle'),
                      icon: const Text(
                        '🚶 🚙',
                        style: TextStyle(fontSize: 20, height: 1),
                      ),
                      label: Text(SkoLanguageController.tr('出勤方法と車両を選択')),
                    ),
                    if (vehicleRoutesEnabled && hasActiveRouteShift) ...[
                      const SizedBox(height: 5.4),
                      Row(
                        children: [
                          Expanded(
                            child:
                                routeActionState ==
                                        HomeRouteActionState.arrive &&
                                    isWorking
                                ? FilledButton.icon(
                                    onPressed: () =>
                                        onOpen('route_visit_arrive'),
                                    icon: const Icon(Icons.place_outlined),
                                    label: Text(
                                      SkoLanguageController.tr('現場到着'),
                                    ),
                                  )
                                : OutlinedButton.icon(
                                    style: disabledActionStyle,
                                    onPressed: null,
                                    icon: const Icon(Icons.place_outlined),
                                    label: Text(
                                      SkoLanguageController.tr('現場到着'),
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child:
                                routeActionState == HomeRouteActionState.move &&
                                    isWorking
                                ? FilledButton.icon(
                                    onPressed: () => onOpen('route_visit_move'),
                                    icon: const Icon(Icons.route_outlined),
                                    label: Text(
                                      SkoLanguageController.tr('現場移動'),
                                    ),
                                  )
                                : OutlinedButton.icon(
                                    style: disabledActionStyle,
                                    onPressed: null,
                                    icon: const Icon(Icons.route_outlined),
                                    label: Text(
                                      SkoLanguageController.tr('現場移動'),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                      if (routeActionState == HomeRouteActionState.unavailable)
                        TextButton.icon(
                          onPressed: () => onOpen('route_visit'),
                          icon: const Icon(Icons.info_outline),
                          label: Text(SkoLanguageController.tr('現場記録の状態を確認')),
                        ),
                    ],
                    if (hasPendingRouteRecord) ...[
                      const SizedBox(height: 5.4),
                      TextButton.icon(
                        onPressed: () => onOpen('route_visit_recover'),
                        icon: const Icon(Icons.refresh),
                        label: Text(SkoLanguageController.tr('保留記録を再確認')),
                      ),
                    ],
                    const SizedBox(height: 5.4),
                    Row(
                      children: [
                        Expanded(
                          child: !canClockIn
                              ? OutlinedButton.icon(
                                  style: disabledActionStyle,
                                  onPressed: null,
                                  icon: const Icon(Icons.login),
                                  label: Text(SkoLanguageController.tr('出勤')),
                                )
                              : FilledButton.icon(
                                  onPressed: () => onOpen('clock_in'),
                                  icon: const Icon(Icons.login),
                                  label: Text(SkoLanguageController.tr('出勤')),
                                ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: isWorking
                              ? FilledButton.icon(
                                  onPressed: () => onOpen('clock_out'),
                                  icon: const Icon(Icons.logout),
                                  label: Text(SkoLanguageController.tr('退勤')),
                                )
                              : OutlinedButton.icon(
                                  style: disabledActionStyle,
                                  onPressed: null,
                                  icon: const Icon(Icons.logout),
                                  label: Text(SkoLanguageController.tr('退勤')),
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _weekdayLabel(List<int> days) {
    const names = <int, String>{
      1: '月',
      2: '火',
      3: '水',
      4: '木',
      5: '金',
      6: '土',
      7: '日',
    };
    return days
        .map((day) => SkoLanguageController.tr(names[day] ?? ''))
        .where((v) => v.isNotEmpty)
        .join(SkoLanguageController.isEnglish ? ', ' : '・');
  }

  String _shortTime(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return value;
    return '${parts[0]}:${parts[1]}';
  }

  String _time(DateTime? value) {
    if (value == null) return '--:--';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }
}

class _OrderedHomeContent extends StatelessWidget {
  const _OrderedHomeContent({
    required this.identity,
    this.weatherCard,
    this.trafficCard,
    this.attentionCard,
    required this.moduleEnabled,
    required this.gridColumns,
    required this.actionOrder,
    required this.visibleHomeKeys,
    required this.shortcuts,
    required this.showAttendanceReport,
    required this.showTodayAttendance,
    required this.attendanceUpdateCount,
    required this.attendanceUpdateUnavailable,
    required this.attendanceUpdateLoading,
    required this.onRetryAttendanceUpdate,
    required this.attendanceStatus,
    required this.routeActionState,
    required this.optionalClockInAllowed,
    required this.hasPendingRouteRecord,
    required this.appearance,
    required this.onOpen,
    required this.onReorderAction,
  });

  final HomeIdentity identity;
  final Widget? weatherCard;
  final Widget? trafficCard;
  final Widget? attentionCard;
  final bool Function(String key) moduleEnabled;
  final int gridColumns;
  final List<String> actionOrder;
  final Set<String> visibleHomeKeys;
  final List<HomeShortcut> shortcuts;
  final bool showAttendanceReport;
  final bool showTodayAttendance;
  final int? attendanceUpdateCount;
  final bool attendanceUpdateUnavailable;
  final bool attendanceUpdateLoading;
  final Future<void> Function()? onRetryAttendanceUpdate;
  final HomeAttendanceStatus attendanceStatus;
  final HomeRouteActionState routeActionState;
  final bool optionalClockInAllowed;
  final bool hasPendingRouteRecord;
  final HomeAppearance appearance;
  final Future<void> Function(String key) onOpen;
  final Future<void> Function(String draggedKey, String targetKey)?
  onReorderAction;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final keys = <String>[
      if (moduleEnabled('attendance') &&
          showAttendanceReport &&
          visibleHomeKeys.contains('attendance_verify'))
        'attendance_verify',
      if (moduleEnabled('attendance') &&
          showTodayAttendance &&
          visibleHomeKeys.contains('attendance_today'))
        'attendance_today',
      if (weatherCard != null) 'weather_forecast',
      if (trafficCard != null) 'traffic_guidance',
      if (attentionCard != null) 'home_attention',
      for (final shortcut in shortcuts)
        if (visibleHomeKeys.contains(shortcut.key) &&
            shortcut.key != 'attendance_verify' &&
            shortcut.key != 'attendance_today' &&
            shortcut.key != 'weather_forecast' &&
            shortcut.key != 'traffic_guidance' &&
            shortcut.key != 'home_attention')
          shortcut.key,
    ];
    final effectiveOrder = normalizeHomeActionOrder(actionOrder, keys);
    final rank = <String, int>{
      for (var i = 0; i < effectiveOrder.length; i++) effectiveOrder[i]: i,
    };
    final fallbackRank = <String, int>{
      for (var i = 0; i < keys.length; i++) keys[i]: i,
    };
    keys.sort((a, b) {
      final ai = rank[a] ?? 100000;
      final bi = rank[b] ?? 100000;
      if (ai != bi) return ai.compareTo(bi);
      return (fallbackRank[a] ?? 0).compareTo(fallbackRank[b] ?? 0);
    });

    final shortcutByKey = <String, HomeShortcut>{
      for (final shortcut in shortcuts) shortcut.key: shortcut,
    };
    final children = <Widget>[];
    final pending = <_HomeAction>[];

    void flushGrid() {
      if (pending.isEmpty) return;
      children.add(
        _ActionGrid(
          items: List<_HomeAction>.from(pending),
          columns: gridColumns,
          actionOrder: actionOrder,
          opacity: appearance.buttonOpacity,
          onOpen: (key) async {
            await onOpen(key);
          },
          onReorderAction: onReorderAction,
        ),
      );
      children.add(const SizedBox(height: 12));
      pending.clear();
    }

    for (final key in keys) {
      if (key == 'weather_forecast' ||
          key == 'traffic_guidance' ||
          key == 'home_attention') {
        flushGrid();
        children.add(
          _DraggableHomeCard(
            keyName: key,
            onReorderAction: onReorderAction,
            child: Opacity(
              opacity: appearance.cardOpacity,
              child: key == 'weather_forecast'
                  ? weatherCard!
                  : key == 'traffic_guidance'
                  ? trafficCard!
                  : attentionCard!,
            ),
          ),
        );
        children.add(const SizedBox(height: 12));
        continue;
      }
      if (key == 'attendance_verify') {
        flushGrid();
        children.add(
          _DraggableHomeCard(
            keyName: 'attendance_verify',
            onReorderAction: onReorderAction,
            child: Opacity(
              opacity: appearance.cardOpacity,
              child: _PersonalAttendanceCard(
                status: attendanceStatus,
                routeActionState: routeActionState,
                optionalClockInAllowed: optionalClockInAllowed,
                hasPendingRouteRecord: hasPendingRouteRecord,
                vehicleRoutesEnabled: moduleEnabled('vehicle_routes'),
                buttonOpacity: appearance.cardButtonOpacity,
                onOpen: onOpen,
              ),
            ),
          ),
        );
        children.add(const SizedBox(height: 12));
        continue;
      }
      if (key == 'attendance_today') {
        flushGrid();
        children.add(
          _DraggableHomeCard(
            keyName: 'attendance_today',
            onReorderAction: onReorderAction,
            child: Opacity(
              opacity: appearance.cardOpacity,
              child: _TodayAttendanceHomeCard(
                updateCount: attendanceUpdateCount,
                updateUnavailable: attendanceUpdateUnavailable,
                updateLoading: attendanceUpdateLoading,
                onRetryUpdate: onRetryAttendanceUpdate,
                buttonOpacity: appearance.cardButtonOpacity,
                onOpen: onOpen,
              ),
            ),
          ),
        );
        children.add(const SizedBox(height: 12));
        continue;
      }

      final shortcut = shortcutByKey[key];
      if (shortcut != null) {
        pending.add(
          _HomeAction(
            shortcut.key,
            shortcut.label,
            shortcut.icon,
            twoLineLabel: shortcut.twoLineLabel,
            access: shortcut.access,
            decorateIcon: shortcut.decorateIcon,
          ),
        );
      }
    }
    flushGrid();

    if (children.isNotEmpty && children.last is SizedBox) {
      children.removeLast();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _DraggableHomeCard extends StatelessWidget {
  const _DraggableHomeCard({
    required this.keyName,
    required this.child,
    required this.onReorderAction,
  });

  final String keyName;
  final Widget child;
  final Future<void> Function(String draggedKey, String targetKey)?
  onReorderAction;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final reorder = onReorderAction;
    if (reorder == null) return child;

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => details.data != keyName,
      onAcceptWithDetails: (details) {
        reorder(details.data, keyName);
      },
      builder: (context, candidateData, rejectedData) {
        final highlighted = candidateData.isNotEmpty;
        return AnimatedScale(
          scale: highlighted ? 1.015 : 1,
          duration: const Duration(milliseconds: 120),
          child: _HomeReorderSurface(
            data: keyName,
            lowerLeadingHandle: keyName == 'weather_forecast',
            upperLeadingHandle: keyName == 'traffic_guidance',
            bodyLongPress:
                keyName == 'weather_forecast' || keyName == 'traffic_guidance',
            feedbackWidth: MediaQuery.sizeOf(context).width - 32,
            child: child,
          ),
        );
      },
    );
  }
}

// Menu buttons support body long presses; information-card text stays scrollable.
class _HomeReorderSurface extends StatelessWidget {
  const _HomeReorderSurface({
    required this.data,
    required this.feedbackWidth,
    required this.child,
    this.lowerLeadingHandle = false,
    this.upperLeadingHandle = false,
    this.bodyLongPress = false,
  });
  final String data;
  final double feedbackWidth;
  final bool lowerLeadingHandle;
  final bool upperLeadingHandle;
  final bool bodyLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    // Keep the grid cell constraints; loosening them shrinks the button
    // to its icon/label while the positioned handle stays at the cell edge.
    fit: StackFit.passthrough,
    children: [
      if (bodyLongPress)
        LongPressDraggable<String>(
          data: data,
          delay: const Duration(milliseconds: 600),
          feedback: SizedBox(
            width: feedbackWidth,
            child: Material(color: Colors.transparent, child: child),
          ),
          childWhenDragging: Opacity(opacity: 0.35, child: child),
          child: child,
        )
      else
        child,
      if (!bodyLongPress)
        Positioned(
          top: lowerLeadingHandle
              ? 8
              : upperLeadingHandle
              ? 10
              : 0,
          right: lowerLeadingHandle || upperLeadingHandle ? null : 0,
          left: lowerLeadingHandle
              ? 44
              : upperLeadingHandle
              ? 10
              : null,
          bottom: null,
          child: LongPressDraggable<String>(
            data: data,
            delay: const Duration(milliseconds: 600),
            feedback: SizedBox(
              width: feedbackWidth,
              child: Material(color: Colors.transparent, child: child),
            ),
            childWhenDragging: const SizedBox(width: 28, height: 28),
            child: Semantics(
              label: SkoLanguageController.tr("ここを長押しして並べ替え"),
              button: true,
              child: SizedBox(
                key: ValueKey('home-reorder-$data'),
                width: 28,
                height: 28,
                child: Icon(
                  Icons.drag_indicator,
                  size: 18,
                  color: lowerLeadingHandle
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _TodayAttendanceHomeCard extends StatelessWidget {
  const _TodayAttendanceHomeCard({
    required this.buttonOpacity,
    required this.updateCount,
    required this.updateUnavailable,
    required this.updateLoading,
    required this.onRetryUpdate,
    required this.onOpen,
  });

  final double buttonOpacity;
  final int? updateCount;
  final bool updateUnavailable;
  final bool updateLoading;
  final Future<void> Function()? onRetryUpdate;
  final Future<void> Function(String key) onOpen;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return _CompactAttendanceCard133(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final heading = Row(
                    children: [
                      const Icon(
                        Icons.groups_rounded,
                        color: Color(0xFF1976D2),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          SkoLanguageController.tr('本日の出勤'),
                          key: const ValueKey('today-attendance-heading'),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                      ),
                      AttendanceUpdateCountBadge(count: updateCount),
                    ],
                  );
                  // Notification labels can be much longer in English. Give the
                  // title its own line on compact or enlarged-text layouts.
                  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                  if (constraints.maxWidth / scale < 560) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heading,
                        const SizedBox(height: 4.8),
                        const Align(
                          alignment: Alignment.centerRight,
                          child: NotificationSettingsButton(),
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: heading),
                      const SizedBox(width: 8),
                      const NotificationSettingsButton(),
                    ],
                  );
                },
              ),
              if (updateUnavailable)
                Text(
                  SkoLanguageController.tr("未確認更新を確認できません。再読み込みしてください。"),
                  key: ValueKey('attendance-update-unavailable'),
                ),
              if (updateLoading)
                const LinearProgressIndicator(
                  key: ValueKey('attendance-update-loading'),
                ),
              if (updateUnavailable && onRetryUpdate != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const ValueKey('attendance-update-retry'),
                    onPressed: updateLoading ? null : onRetryUpdate,
                    child: Text(SkoLanguageController.tr('再読み込み')),
                  ),
                ),
              const SizedBox(height: 3.6),
              if (SkoLanguageController.isEnglish)
                Text(
                  "View attendance counts by site, separated into your company and subcontractors.",
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontSize: 11),
                )
              else
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    SkoLanguageController.tr("自社と下請けを分けて、現場ごとの出勤人数を確認できます。"),
                    maxLines: 1,
                    softWrap: false,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(fontSize: 11),
                  ),
                ),
              const SizedBox(height: 7.2),
              Opacity(
                opacity: buttonOpacity,
                child: FilledButton.icon(
                  onPressed: () => onOpen('attendance_today'),
                  icon: const Icon(Icons.groups_outlined),
                  label: Text(SkoLanguageController.tr('出勤状況を確認')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({
    required this.items,
    required this.columns,
    required this.actionOrder,
    required this.opacity,
    required this.onOpen,
    required this.onReorderAction,
  });

  final List<_HomeAction> items;
  final int columns;
  final List<String> actionOrder;
  final double opacity;
  final Future<void> Function(String key) onOpen;
  final Future<void> Function(String draggedKey, String targetKey)?
  onReorderAction;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final columnCount = columns.clamp(1, 4);
    final rank = <String, int>{
      for (var i = 0; i < actionOrder.length; i++) actionOrder[i]: i,
    };
    final ordered = List<_HomeAction>.from(items);
    ordered.sort((a, b) {
      final ai = rank[a.key] ?? 100000;
      final bi = rank[b.key] ?? 100000;
      if (ai != bi) return ai.compareTo(bi);
      return 0;
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final metrics = HomeCardMetrics(
          availableWidth: constraints.maxWidth,
          columns: columnCount,
          textScaler: MediaQuery.textScalerOf(context),
        );
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: metrics.gridWidth,
            child: Opacity(
              opacity: opacity,
              // One dashboard viewport owns all vertical input. A shrink-wrapped
              // GridView still introduces a disabled ScrollPosition that can absorb
              // keyboard/accessibility scrolling originating inside a menu button.
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final item in ordered)
                    SizedBox(
                      width: metrics.tileWidth,
                      height: metrics.height,
                      child: _HomeActionTile(
                        item: item,
                        metrics: metrics,
                        onOpen: onOpen,
                        onReorderAction: onReorderAction,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeActionTile extends StatelessWidget {
  const _HomeActionTile({
    required this.item,
    required this.metrics,
    required this.onOpen,
    required this.onReorderAction,
  });

  final _HomeAction item;
  final HomeCardMetrics metrics;
  bool get compact => metrics.compact;
  bool get fourColumns => metrics.fourColumns;
  final Future<void> Function(String key) onOpen;
  final Future<void> Function(String draggedKey, String targetKey)?
  onReorderAction;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final scheme = Theme.of(context).colorScheme;
    final isSubAdmin = item.access == HomeShortcutAccess.subAdmin;
    final isViewer = item.access == HomeShortcutAccess.viewer;
    final hasDoubleBorder =
        isViewer ||
        item.key == 'payment_certificates' ||
        item.key == 'invoice_payments';
    final isAdmin = item.access == HomeShortcutAccess.admin;
    final background = scheme.surfaceContainerLowest;
    final borderColor = scheme.primary;
    final borderWidth = isAdmin ? 4.0 : (isSubAdmin || isViewer ? 1.8 : 0.0);

    final icon = CircleAvatar(
      radius: fourColumns ? 12 : (compact ? 16 : 20),
      child:
          item.decorateIcon?.call(
            Icon(item.icon, size: fourColumns ? 14 : (compact ? 18 : 24)),
          ) ??
          Icon(item.icon, size: fourColumns ? 14 : (compact ? 18 : 24)),
    );

    final labelStyle = metrics.labelStyle;

    Widget label = LayoutBuilder(
      builder: (context, constraints) {
        // Compact cards can lose a final character to their frames. Fit short
        // titles first, while retaining the device's accessibility text scale.
        var fittedStyle = fourColumns || metrics.twoColumns
            ? DefaultTextStyle.of(context).style.merge(labelStyle)
            : labelStyle;
        final painter = TextPainter(
          text: TextSpan(text: item.label, style: fittedStyle),
          maxLines: 1,
          textScaler: MediaQuery.textScalerOf(context),
          textDirection: Directionality.of(context),
        )..layout(maxWidth: double.infinity);
        final needsTwoLines = painter.width > constraints.maxWidth;
        painter.dispose();
        final overrideLabel = item.twoLineLabel;
        // Keep the saved name intact. In English, show the translated feature
        // name instead of a CJK label saved for the Japanese layout.
        final useOverride =
            overrideLabel != null &&
            overrideLabel.trim().isNotEmpty &&
            (!SkoLanguageController.isEnglish ||
                !_cjkHomeLabel.hasMatch(overrideLabel));
        var display = needsTwoLines && useOverride ? overrideLabel : item.label;
        if (fourColumns && needsTwoLines && !useOverride) {
          // Keep a parenthetical explanation together on the second line.
          display = display.replaceFirstMapped(
            RegExp(r'[(（]'),
            (match) => '\n${match[0]}',
          );
        }
        final fitWords = fourColumns && !_cjkHomeLabel.hasMatch(display);
        if (fourColumns &&
            (fitWords ||
                display.split('\n').every((line) => line.runes.length <= 6))) {
          for (var size = labelStyle.fontSize!; size >= 9; size -= 0.25) {
            final candidate = fittedStyle.copyWith(fontSize: size);
            final measure = TextPainter(
              text: TextSpan(
                text: fitWords
                    ? display.replaceAll(RegExp(r'\s+'), '\n')
                    : display,
                style: candidate,
              ),
              textScaler: MediaQuery.textScalerOf(context),
              textDirection: Directionality.of(context),
            )..layout(maxWidth: double.infinity);
            final fits = measure.width <= constraints.maxWidth;
            measure.dispose();
            fittedStyle = candidate;
            if (fits) break;
          }
        }
        final lineHeight =
            MediaQuery.textScalerOf(context)
                .scale(fittedStyle.fontSize ?? labelStyle.fontSize!) *
            1.15;
        final visibleLines = fourColumns && constraints.hasBoundedHeight
            ? (constraints.maxHeight / lineHeight).floor().clamp(
                1,
                metrics.maxLabelLines,
              )
            : metrics.maxLabelLines;
        return Text(
          display,
          maxLines: needsTwoLines ? visibleLines : 1,
          overflow: TextOverflow.ellipsis,
          textAlign: fourColumns || metrics.twoColumns
              ? TextAlign.center
              : (compact ? TextAlign.center : TextAlign.start),
          style: fittedStyle,
        );
      },
    );

    Widget content() => metrics.twoColumns
        ? Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 6),
              Flexible(child: label),
            ],
          )
        : fourColumns
        ? LayoutBuilder(
            builder: (context, constraints) {
              final scaler = MediaQuery.textScalerOf(context);
              final twoLines = scaler.scale(metrics.labelFontSize) * 1.15 * 2;
              final minimumTwoLines = scaler.scale(9) * 1.15 * 2;
              final iconSide = constraints.maxHeight >= twoLines + 28
                  ? 24.0
                  : constraints.maxHeight >= minimumTwoLines + 18
                  ? 16.0
                  : 0.0;
              // Preserve the user's text scale. A narrow square gives text the
              // room first; the Text retains the full accessible feature name.
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (iconSide > 0) ...[
                    CircleAvatar(
                      radius: iconSide / 2,
                      child:
                          item.decorateIcon?.call(
                            Icon(item.icon, size: iconSide == 24 ? 14 : 11),
                          ) ??
                          Icon(item.icon, size: iconSide == 24 ? 14 : 11),
                    ),
                    SizedBox(height: iconSide == 24 ? 4 : 2),
                  ],
                  Flexible(child: label),
                ],
              );
            },
          )
        : compact
        ? Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 6),
              Flexible(child: label),
            ],
          )
        : Row(
            children: [
              icon,
              const SizedBox(width: 10),
              Expanded(child: label),

              const Icon(Icons.chevron_right),
            ],
          );

    Widget tile({bool dragging = false}) {
      Widget core = Material(
        key: ValueKey('home-button-${item.key}'),
        color: background.withValues(alpha: dragging ? 0.88 : 1),
        elevation: dragging ? 8 : 0,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: dragging ? null : () => onOpen(item.key),
          child: Container(
            padding: fourColumns
                ? const EdgeInsets.symmetric(horizontal: 3, vertical: 5)
                : metrics.twoColumns
                ? const EdgeInsets.all(8)
                : EdgeInsets.all(compact ? (hasDoubleBorder ? 5 : 8) : 14),
            decoration: BoxDecoration(
              border: borderWidth > 0
                  ? Border.all(color: borderColor, width: borderWidth)
                  : null,
              borderRadius: BorderRadius.circular(20),
            ),
            child: content(),
          ),
        ),
      );

      if (hasDoubleBorder && item.key != 'employee_resources') {
        core = Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            border: Border.all(color: borderColor, width: 1.8),
            borderRadius: BorderRadius.circular(23),
          ),
          child: core,
        );
      }
      return core;
    }

    final reorder = onReorderAction;
    if (reorder == null) return Tooltip(message: item.label, child: tile());

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => details.data != item.key,
      onAcceptWithDetails: (details) {
        reorder(details.data, item.key);
      },
      builder: (context, candidateData, rejectedData) {
        final highlighted = candidateData.isNotEmpty;
        return AnimatedScale(
          scale: highlighted ? 1.04 : 1,
          duration: const Duration(milliseconds: 120),
          child: _HomeReorderSurface(
            data: item.key,
            bodyLongPress: true,
            feedbackWidth: fourColumns ? 92 : (compact ? 120 : 220),
            child: tile(),
          ),
        );
      },
    );
  }
}

class _HomeAction {
  const _HomeAction(
    this.key,
    this.label,
    this.icon, {
    this.twoLineLabel,
    this.access = HomeShortcutAccess.general,
    this.decorateIcon,
  });

  final String key;
  final String label;
  final String? twoLineLabel;
  final IconData icon;
  final HomeShortcutAccess access;
  final Widget Function(Widget child)? decorateIcon;
}

class AttendanceUpdateCountBadge extends StatelessWidget {
  const AttendanceUpdateCountBadge({super.key, required this.count});
  final int? count;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final value = count;
    if (value == null || value <= 0) return const SizedBox.shrink();
    return Semantics(
      label: SkoLanguageController.trParams("未確認の出勤更新{value0}件", {
        "value0": value,
      }),
      child: Container(
        key: const ValueKey('attendance-update-count'),
        constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Colors.red,
          shape: BoxShape.circle,
        ),
        child: Text(
          value > 99 ? '99+' : '$value',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

/// Compact the requested cards without scaling glyphs or clipping larger text.
class _CompactAttendanceCard133 extends StatelessWidget {
  const _CompactAttendanceCard133({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ButtonStyle compact(ButtonStyle? style, double fallback) {
      final original = style?.minimumSize?.resolve({}) ?? Size(0, fallback);
      return (style ?? const ButtonStyle()).copyWith(
        minimumSize: WidgetStatePropertyAll(
          Size(original.width, original.height * 0.8),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
    }

    return Theme(
      data: theme.copyWith(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        filledButtonTheme: FilledButtonThemeData(
          style: compact(theme.filledButtonTheme.style, 40),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: compact(theme.outlinedButtonTheme.style, 40),
        ),
      ),
      child: child,
    );
  }
}

import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../international/language_controller.dart';
import '../auth/secondary_reset_session_guard.dart';

class WorkSessionReportSummary139 {
  const WorkSessionReportSummary139({
    required this.reportId,
    required this.clockInAt,
    required this.clockOutAt,
    required this.shiftOccurrence,
  });
  final String reportId;
  final DateTime clockInAt;
  final DateTime? clockOutAt;
  final int shiftOccurrence;
  String get label {
    final start = clockInAt.toUtc().add(const Duration(hours: 9));
    final end = clockOutAt?.toUtc().add(const Duration(hours: 9));
    String time(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    String day(DateTime d) => '${d.month}/${d.day}';
    final endLabel = end == null
        ? (SkoLanguageController.isEnglish ? 'Open' : '退勤前')
        : '${day(end) == day(start) ? '' : '${day(end)} '}${time(end)}';
    final record = SkoLanguageController.isEnglish
        ? 'Clock-in record $shiftOccurrence'
        : '出勤記録$shiftOccurrence回目';
    return '$record · ${day(start)} ${time(start)}〜$endLabel';
  }
}

class WorkSessionSummarySessionChanged139 implements Exception {}

class WorkSessionSummaryResult139 {
  const WorkSessionSummaryResult139(this.visibleIds, this.summaries);
  final Set<String> visibleIds;
  final Map<String, WorkSessionReportSummary139> summaries;
}

/// Batch metadata only. No signatures, worker names, GPS or raw source IDs.
class WorkSessionReportSummaryRepository139 {
  WorkSessionReportSummaryRepository139(this.client);
  final SupabaseClient client;
  Future<WorkSessionSummaryResult139> load(Iterable<String> reportIds) async {
    final ids = reportIds.toSet().toList()..sort();
    if (ids.isEmpty) return const WorkSessionSummaryResult139({}, {});
    final session = client.auth.currentSession;
    if (session == null) throw StateError('summary_session_unavailable');
    final guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
    );
    Future<void> check() async {
      try {
        await guard.checkAfterQueuedEvents();
      } catch (_) {
        throw WorkSessionSummarySessionChanged139();
      }
    }

    final visible = <String>{};
    final summaries = <String, WorkSessionReportSummary139>{};
    final elapsed = Stopwatch()..start();
    try {
      for (var offset = 0; offset < ids.length; offset += 100) {
        await check();
        final remaining = const Duration(seconds: 2) - elapsed.elapsed;
        if (remaining <= Duration.zero) {
          throw TimeoutException('report_summary_timeout');
        }
        final chunk = ids.skip(offset).take(100).toSet();
        final value = await client
            .rpc(
              'read_work_session_report_summaries139',
              params: {'p_report_ids': chunk.toList()},
            )
            .setHeader(
              'Authorization',
              'Bearer ${client.auth.currentSession!.accessToken}',
            )
            .timeout(remaining);
        await check();
        if (value is! Map ||
            value['schema'] != 1 ||
            value['actor_id'] != session.user.id ||
            value['items'] is! List) {
          throw const FormatException('invalid_report_summary');
        }
        for (final item in value['items'] as List) {
          if (item is! Map ||
              item['report_id'] is! String ||
              !chunk.contains(item['report_id']) ||
              !visible.add(item['report_id'] as String) ||
              item['is_session'] is! bool) {
            throw const FormatException('invalid_report_summary');
          }
          if (item['is_session'] == false) {
            if (item['clock_in_at'] != null ||
                item['clock_out_at'] != null ||
                item['shift_occurrence'] != null) {
              throw const FormatException('invalid_legacy_summary');
            }
            continue;
          }
          final start = DateTime.tryParse(
            item['clock_in_at']?.toString() ?? '',
          );
          final end = item['clock_out_at'] == null
              ? null
              : DateTime.tryParse(item['clock_out_at'].toString());
          final count = item['shift_occurrence'];
          if (start == null ||
              !start.isUtc ||
              (item['clock_out_at'] != null && (end == null || !end.isUtc)) ||
              (end != null && !end.isAfter(start)) ||
              count is! int ||
              count < 1) {
            throw const FormatException('invalid_session_summary');
          }
          final id = item['report_id'] as String;
          summaries[id] = WorkSessionReportSummary139(
            reportId: id,
            clockInAt: start,
            clockOutAt: end,
            shiftOccurrence: count,
          );
        }
      }
      await check();
      return WorkSessionSummaryResult139(visible, summaries);
    } finally {
      await guard.close();
    }
  }
}

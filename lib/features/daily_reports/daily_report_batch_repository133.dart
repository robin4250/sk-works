import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import 'daily_report_company_allowance_selection.dart';
import 'daily_report_repository.dart';
import 'shared_daily_report_repository.dart';

class BatchReportSnapshot133 {
  const BatchReportSnapshot133(this.report, this.context);
  final DailyReportRecord report;
  final SharedDailyReportContext context;
}

/// Its only read/write endpoint verifies attendance in the same selected batch.
/// It never impersonates another worker or supplies a substitute clock-in ID.
class DailyReportBatchRepository133 {
  DailyReportBatchRepository133(this.client);
  final SupabaseClient client;
  static DailyReportBatchRepository133? maybeCreate() =>
      SupabaseBackend.isInitialized
      ? DailyReportBatchRepository133(SupabaseBackend.client)
      : null;
  Future<BatchReportSnapshot133> load({
    required List<String> reports,
    required String target,
    required String actor,
  }) => _call('review', reports, target, actor, const {});
  Future<BatchReportSnapshot133> sign({
    required List<String> reports,
    required String target,
    required String actor,
    required SharedDailyReportContext before,
    required String name,
    required Object signature,
  }) {
    if (before.actorId != actor ||
        before.reportId != target ||
        !before.batchAttendanceAuthorized133 ||
        !before.canCollectSupervisor ||
        before.expectedUpdatedAt == null ||
        before.signatureScopeFingerprint == null ||
        name.trim().isEmpty) {
      throw StateError('Batch review changed before signing');
    }
    return _call('sign', reports, target, actor, {
      'signer_name': name,
      'signature': signature,
      'expected_updated_at': before.expectedUpdatedAt
          ?.toUtc()
          .toIso8601String(),
      'expected_signature_scope': before.signatureScopeFingerprint,
    });
  }

  Future<BatchReportSnapshot133> _call(
    String action,
    List<String> ids,
    String target,
    String actor,
    Map<String, dynamic> command,
  ) async {
    final session = client.auth.currentSession;
    if (session == null ||
        session.isExpired ||
        session.user.id != actor ||
        ids.isEmpty ||
        ids.length > 100 ||
        !ids.contains(target) ||
        ids.toSet().length != ids.length) {
      throw StateError('Batch session or target changed');
    }
    final raw = await client
        .rpc(
          'site_daily_report_batch133',
          params: {
            'p_action': action,
            'p_data': {
              'version': 133,
              'report_ids': ids,
              'report_id': target,
              ...command,
            },
          },
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}');
    if (!identical(session, client.auth.currentSession) ||
        client.auth.currentUser?.id != actor) {
      throw const DailyReportActorChanged();
    }
    if (raw is! Map ||
        raw['version'] != 133 ||
        raw['actor_id'] != actor ||
        raw['report'] is! Map) {
      throw const FormatException('Invalid batch response');
    }
    final context = SharedDailyReportContext.parse(
      raw['context'],
      actorId: actor,
      reportId: target,
    );
    if (!context.batchAttendanceAuthorized133) {
      throw const FormatException('Batch authority unverified');
    }
    final report = raw['report'] as Map;
    if (report['id'] != target ||
        report['company_id'] != context.companyId ||
        report['date'] !=
            DailyReportBatchRepository133._date(context.workDate) ||
        report['workers'] is! List ||
        report['work_description'] is! String ||
        report['status'] is! String) {
      throw const FormatException('Batch report changed');
    }
    final basis = context.workBasis?['report'] as Map?;
    if (basis == null ||
        report['site_id'] != basis['site_id'] ||
        report['route_id'] != basis['route_assignment_id'] ||
        report['work_description'] != basis['work_description']) {
      throw const FormatException('Batch work basis changed');
    }
    final workers = <DailyReportWorkerDraft>[];
    final seen = <String>{};
    for (final rawWorker in report['workers'] as List) {
      if (rawWorker is! Map ||
          rawWorker['worker_id'] is! String ||
          rawWorker['worker_name'] is! String ||
          !seen.add(rawWorker['worker_id'])) {
        throw const FormatException('Invalid batch worker');
      }
      if (rawWorker['allowance_amount'] is! int ||
          (rawWorker['allowance_label'] != null &&
              rawWorker['allowance_label'] is! String) ||
          (rawWorker['work_category'] != null &&
              rawWorker['work_category'] is! String)) {
        throw const FormatException('Invalid batch work details');
      }
      double number(String key) {
        final value = rawWorker[key];
        if (value is! num ||
            !value.toDouble().isFinite ||
            value < 0 ||
            value > 24) {
          throw const FormatException('Unverified work hours');
        }
        return value.toDouble();
      }

      workers.add(
        DailyReportWorkerDraft(
          workerId: rawWorker['worker_id'],
          workerName: rawWorker['worker_name'],
          overtimeHours: number('overtime_hours'),
          earlyHours: number('early_hours'),
          nightHours: number('night_hours'),
          workCategory: rawWorker['work_category'] as String?,
          allowanceLabel: rawWorker['allowance_label'] as String? ?? '',
          allowanceAmount: rawWorker['allowance_amount'] as int? ?? 0,
          companyAllowanceSelections:
              rawWorker['company_allowance_selections'] == null
              ? null
              : DailyReportCompanyAllowanceSelections.fromJson(
                  rawWorker['company_allowance_selections'],
                ),
        ),
      );
    }
    if (context.workRosterIds.toSet().length != seen.length ||
        !context.workRosterIds.toSet().containsAll(seen)) {
      throw const FormatException('Batch roster changed');
    }
    if (workers.isEmpty ||
        report['site_id'] is! String && report['route_id'] is! String) {
      throw const FormatException('Missing batch attendance');
    }
    return BatchReportSnapshot133(
      DailyReportRecord(
        id: target,
        companyId: context.companyId,
        siteId: report['site_id'] as String?,
        routeAssignmentId: report['route_id'] as String?,
        siteName: '',
        date: context.workDate,
        workDescription: report['work_description'],
        status: report['status'],
        workers: workers,
      ),
      context,
    );
  }

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

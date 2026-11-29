import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/language_controller.dart';
import '../auth/secondary_reset_session_guard.dart';

/// Classifies only IDs already visible through the caller's original query.
/// It grants no roster access, reads no invitation/phone columns in the client,
/// and is never applied to saved reports, payroll, or attendance history.
class WorkerCandidateFilter74 {
  const WorkerCandidateFilter74(this.client);
  final SupabaseClient client;
  static const maxBatch = 500;
  Never _invalid() => throw StateError(
    SkoLanguageController.isEnglish
        ? 'Worker candidates could not be verified. Reload this page.'
        : '作業員候補を確認できません。再読み込みしてください。',
  );

  Future<List<T>> filter<T>({
    required String companyId,
    required List<T> rows,
    required String Function(T row) workerId,
  }) async {
    if (rows.isEmpty) return List<T>.unmodifiable(rows);
    final ids = rows.map(workerId).toSet().toList()..sort();
    if (companyId.isEmpty || ids.any((id) => id.isEmpty)) _invalid();
    final guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
    );
    final actor = client.auth.currentUser!.id;
    final excluded = <String>{};
    try {
      for (var start = 0; start < ids.length; start += maxBatch) {
        final batch = ids.sublist(
          start,
          start + maxBatch < ids.length ? start + maxBatch : ids.length,
        );
        await guard.checkAfterQueuedEvents();
        final token = client.auth.currentSession!.accessToken;
        final raw = await client
            .rpc(
              'workforce_candidate_filter74',
              params: {'p_company_id': companyId, 'p_worker_ids': batch},
            )
            .setHeader('Authorization', 'Bearer $token')
            .timeout(const Duration(seconds: 15));
        await guard.checkAfterQueuedEvents();
        if (raw is! Map ||
            raw['contract_version'] != 1 ||
            raw['actor_id'] != actor ||
            raw['company_id'] != companyId ||
            raw['checked_worker_ids'] is! List ||
            raw['excluded_worker_ids'] is! List) {
          _invalid();
        }
        final checked = raw['checked_worker_ids'] as List;
        final blocked = raw['excluded_worker_ids'] as List;
        if (checked.length != batch.length ||
            checked.toSet().length != checked.length ||
            checked.any((id) => id is! String || !batch.contains(id)) ||
            blocked.toSet().length != blocked.length ||
            blocked.any((id) => id is! String || !batch.contains(id))) {
          _invalid();
        }
        excluded.addAll(blocked.cast<String>());
      }
      await guard.checkAfterQueuedEvents();
      return List<T>.unmodifiable(
        rows.where((row) => !excluded.contains(workerId(row))),
      );
    } finally {
      await guard.close();
    }
  }

  /// Evidence-based candidate RPCs sometimes omit company_id. Resolve each
  /// existing worker through its RLS-visible row, never the actor's first company.
  Future<List<T>> filterVisible<T>({
    required List<T> rows,
    required String Function(T row) workerId,
  }) async {
    if (rows.isEmpty) return List<T>.unmodifiable(rows);
    final ids = rows.map(workerId).toSet().toList();
    if (ids.any((id) => id.isEmpty)) _invalid();
    final guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
    );
    final companies = <String, List<String>>{};
    final seen = <String>{};
    try {
      for (var start = 0; start < ids.length; start += maxBatch) {
        final batch = ids.sublist(
          start,
          start + maxBatch < ids.length ? start + maxBatch : ids.length,
        );
        await guard.checkAfterQueuedEvents();
        final result = await client
            .from('workers')
            .select('id,company_id')
            .inFilter('id', batch)
            .setHeader(
              'Authorization',
              'Bearer ${client.auth.currentSession!.accessToken}',
            );
        await guard.checkAfterQueuedEvents();
        for (final row in result) {
          final id = row['id'], company = row['company_id'];
          if (id is! String ||
              !batch.contains(id) ||
              !seen.add(id) ||
              company is! String ||
              company.isEmpty) {
            _invalid();
          }
          (companies[company] ??= []).add(id);
        }
      }
      if (seen.length != ids.length) _invalid();
      final eligible = <String>{};
      for (final entry in companies.entries) {
        eligible.addAll(
          await filter<String>(
            companyId: entry.key,
            rows: entry.value,
            workerId: (id) => id,
          ),
        );
      }
      await guard.checkAfterQueuedEvents();
      return List<T>.unmodifiable(
        rows.where((row) => eligible.contains(workerId(row))),
      );
    } finally {
      await guard.close();
    }
  }
}

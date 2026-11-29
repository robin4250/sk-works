import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../settings/company_payroll_rates_repository.dart';
import '../settings/initial_official_company_rates.dart';
import 'company_payroll_rates_home_entry.dart';

/// Owned widget tests supply ordinary read/initialization boundaries, never tokens.
@visibleForTesting
abstract class InitialCompanyRatesAccess {
  String? get actor;
  Object? get session;
  Future<String?> company();
  Future<CompanyPayrollRatesData> read(String companyId);
  Future<InitialOfficialRateResult> initialize(
    String companyId,
    bool Function() isCurrent,
  );
}

class _SupabaseInitialCompanyRatesAccess implements InitialCompanyRatesAccess {
  @override
  String? get actor => SupabaseBackend.isInitialized
      ? SupabaseBackend.client.auth.currentUser?.id
      : null;
  @override
  Object? get session => SupabaseBackend.isInitialized
      ? SupabaseBackend.client.auth.currentSession
      : null;
  @override
  Future<String?> company() async {
    final actorId = actor;
    if (actorId == null) return null;
    final memberships = await SupabaseBackend.client
        .from('company_members')
        .select('company_id,role')
        .eq('user_id', actorId)
        .limit(2);
    if (memberships.length != 1 ||
        !const {'owner', 'admin'}.contains(memberships.single['role'])) {
      return null;
    }
    return memberships.single['company_id'] as String;
  }

  @override
  Future<CompanyPayrollRatesData> read(String companyId) =>
      SupabaseCompanyPayrollRatesRepository().read(companyId);

  @override
  Future<InitialOfficialRateResult> initialize(
    String companyId,
    bool Function() isCurrent,
  ) {
    final client = SupabaseBackend.client;
    final repository = SupabaseCompanyPayrollRatesRepository();
    return InitialOfficialCompanyRates(
      repository: repository,
      fetcher: repository,
      isCurrent: isCurrent,
      commit: (version, candidates, fallback) async {
        if (!isCurrent()) throw StateError('Session changed');
        final raw = await client.rpc(
          'initialize_official_company_rates',
          params: {
            'p_company_id': companyId,
            'p_scope_version': version,
            'p_candidates': candidates,
            'p_fallback': fallback,
          },
        );
        if (raw is! Map ||
            raw['initialized'] is! bool ||
            (raw['initialized'] == true && raw['fallback'] != fallback)) {
          throw const FormatException('Initial rate result unavailable');
        }
        return raw['initialized'] as bool;
      },
    ).run(companyId);
  }
}

/// A failed or disposed attempt must never automatically replay a possible write.
/// Only identities and a non-sensitive review-only outcome are retained.
/// No session, credential, or failed Future is cached.
@visibleForTesting
class InitialCompanyRatesAttempts {
  final _started = <String>{};
  final _reviewOnly = <String, int>{};
  void recordReviewOnly(String actor, String company, int scopeVersion) =>
      _reviewOnly['$actor:$company'] = scopeVersion;
  bool reviewOnly(String actor, String company, int scopeVersion) =>
      _reviewOnly['$actor:$company'] == scopeVersion;
  void discardReviewForChangedScope(
    String actor,
    String company,
    int scopeVersion,
  ) {
    final key = '$actor:$company', prior = _reviewOnly['$actor:$company'];
    if (prior != null && prior != scopeVersion) {
      // Only a confirmed no-commit outcome can be rearmed. Unknown writes have
      // no review entry and must remain gated even after a scope change.
      _reviewOnly.remove(key);
      _started.remove(key);
    }
  }

  bool claim(String actor, String company) => _started.add('$actor:$company');
  bool contains(String actor, String company) =>
      _started.contains('$actor:$company');
}

/// Runs after sign-in/company registration. Installation alone has no company.
class InitialCompanyRatesCard extends StatefulWidget {
  const InitialCompanyRatesCard({
    super.key,
    @visibleForTesting this.access,
    @visibleForTesting this.attempts,
  });
  final InitialCompanyRatesAccess? access;
  final InitialCompanyRatesAttempts? attempts;
  @override
  State<InitialCompanyRatesCard> createState() =>
      _InitialCompanyRatesCardState();
}

class _InitialRatesOutcome {
  const _InitialRatesOutcome.success(this.result) : failed = false;
  const _InitialRatesOutcome.failure() : result = null, failed = true;
  final InitialOfficialRateResult? result;
  final bool failed;
}

class _InitialCompanyRatesCardState extends State<InitialCompanyRatesCard> {
  static final _attempts = InitialCompanyRatesAttempts();
  late final InitialCompanyRatesAccess _access;
  late final Object? _session;
  late Future<_InitialRatesOutcome> _run;
  String? _actor;
  bool _dismissed = false;
  bool _initializationStarted = false;

  @override
  void initState() {
    super.initState();
    _access = widget.access ?? _SupabaseInitialCompanyRatesAccess();
    _actor = _access.actor;
    _session = _access.session;
    _run = _start();
  }

  bool _sameSession() =>
      _actor != null &&
      _session != null &&
      _access.actor == _actor &&
      identical(_access.session, _session);
  bool _current() => mounted && _sameSession();

  Future<_InitialRatesOutcome> _start({bool readOnly = false}) async {
    try {
      return _InitialRatesOutcome.success(
        await _readAndInitialize(readOnly: readOnly),
      );
    } catch (_) {
      // Dispose or retry must not leak an unobserved asynchronous error.
      // Never expose transport/auth exception text or retain a failed Future.
      return const _InitialRatesOutcome.failure();
    }
  }

  Future<InitialOfficialRateResult> _readAndInitialize({
    required bool readOnly,
  }) async {
    if (!_current()) return InitialOfficialRateResult.preserved;
    final companyId = await _access.company();
    if (!_current() || companyId == null) {
      return InitialOfficialRateResult.preserved;
    }
    final data = await _access.read(companyId);
    if (!_current() || !data.canEdit) {
      return InitialOfficialRateResult.preserved;
    }
    if (data.items.isNotEmpty) {
      return hasInitialReference(data)
          ? InitialOfficialRateResult.fallback
          : InitialOfficialRateResult.preserved;
    }
    if (initialRatesRequireCompanyReview(data)) {
      return InitialOfficialRateResult.requiresCompanyReview;
    }
    final attempts = widget.attempts ?? _attempts;
    final scopeVersion = data.companyScope!.version;
    attempts.discardReviewForChangedScope(_actor!, companyId, scopeVersion);
    if (attempts.reviewOnly(_actor!, companyId, scopeVersion)) {
      return InitialOfficialRateResult.requiresRateReview;
    }

    // Returning from settings before any initialization is not an uncertain write.
    // Keep the explicit setup entry; never initialize as a side effect of Back.
    if (readOnly && !attempts.contains(_actor!, companyId)) {
      return InitialOfficialRateResult.requiresRateReview;
    }

    if (readOnly || !attempts.claim(_actor!, companyId)) {
      _initializationStarted = attempts.contains(_actor!, companyId);
      throw StateError('Saved rates require confirmation');
    }
    _initializationStarted = true;
    final result = await _access.initialize(companyId, _current);
    if (!_current()) return InitialOfficialRateResult.preserved;
    if (result == InitialOfficialRateResult.requiresRateReview ||
        result == InitialOfficialRateResult.requiresCompanyReview) {
      // The helper returned before any financial commit. This is a known review
      // state, not an uncertain write, and it still must not auto-retry a fetch.
      attempts.recordReviewOnly(_actor!, companyId, scopeVersion);
    }
    return result;
  }

  Future<void> _openRates() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const CompanyPayrollRatesHomePage()),
    );
    if (!mounted) return;
    setState(() {
      _run = _start(readOnly: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    if (_dismissed || _actor == null || !_sameSession()) {
      return const SizedBox.shrink();
    }
    return FutureBuilder<_InitialRatesOutcome>(
      future: _run,
      builder: (context, snapshot) {
        if (snapshot.data?.result == InitialOfficialRateResult.preserved) {
          return const SizedBox.shrink();
        }
        final failed = snapshot.data?.failed ?? false;
        final loading = snapshot.connectionState != ConnectionState.done;
        final fallback =
            snapshot.data?.result == InitialOfficialRateResult.fallback;
        final needsReview =
            snapshot.data?.result ==
            InitialOfficialRateResult.requiresCompanyReview;
        final needsRates =
            snapshot.data?.result ==
            InitialOfficialRateResult.requiresRateReview;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loading
                      ? SkoLanguageController.tr("初期料率を確認しています")
                      : needsReview
                      ? SkoLanguageController.tr('会社の加入先・業種を選択してください')
                      : needsRates
                      ? SkoLanguageController.tr('会社に適用する料率を確認してください')
                      : fallback
                      ? SkoLanguageController.tr("初期参考値で設定しました（最新未確認）")
                      : failed
                      ? SkoLanguageController.tr(
                          _initializationStarted
                              ? "初期料率の保存結果を確認できません"
                              : "初期料率を読み取れませんでした",
                        )
                      : SkoLanguageController.tr("公式料率で初期設定しました"),
                ),
                if (loading)
                  const LinearProgressIndicator()
                else ...[
                  Text(
                    needsReview
                        ? SkoLanguageController.tr(
                            '健康保険の加入先・都道府県・雇用保険の事業区分を税率設定で確認してください。未設定の条件は自動登録しません。',
                          )
                        : needsRates
                        ? SkoLanguageController.tr(
                            '適用する公式料率は未確認です。税率設定で情報元・適用月を確認してください。参考値を自動保存しません。',
                          )
                        : fallback
                        ? SkoLanguageController.tr(
                            "最新の料率がある可能性があります。税率設定で「最新の公式料率を取得」を押して確認してください。",
                          )
                        : failed
                        ? SkoLanguageController.tr(
                            "通信状態と会社の適用条件を確認してください。税率設定で保存済みの値を確認できます。",
                          )
                        : SkoLanguageController.tr(
                            "会社の加入条件と適用月をご確認ください。子ども・子育て支援金は初期設定に含めていません。",
                          ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: _openRates,
                        child: Text(
                          SkoLanguageController.tr(
                            needsReview ? '税率設定で加入先・業種を選ぶ' : '税率設定を確認',
                          ),
                        ),
                      ),
                      if (failed)
                        TextButton(
                          onPressed: () => setState(() {
                            _run = _start(readOnly: true);
                          }),
                          child: Text(SkoLanguageController.tr("保存済みの設定を再確認")),
                        ),
                      if (!fallback && !failed)
                        TextButton(
                          onPressed: () => setState(() => _dismissed = true),
                          child: Text(SkoLanguageController.tr("閉じる")),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'company_payroll_rates_repository.dart';
import 'payroll_rate_month_picker.dart';

const initialOfficialRateKinds = <String>{
  'health_insurance',
  'nursing_insurance',
  'pension_insurance',
  'employment_insurance',
};

enum InitialOfficialRateResult {
  preserved,
  initialized,
  fallback,
  requiresCompanyReview,
  requiresRateReview,
}

/// Fetches rates only for explicit company conditions; missing official data waits for review.
class InitialOfficialCompanyRates {
  InitialOfficialCompanyRates({
    required this.repository,
    required this.fetcher,
    required this.commit,
    required this.isCurrent,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  final CompanyPayrollRatesRepository repository;
  final OfficialCompanyPayrollRateFetcher fetcher;
  final Future<bool> Function(
    int scopeVersion,
    Map<String, String> candidates,
    bool fallback,
  )
  commit;
  final bool Function() isCurrent;
  final DateTime Function() now;

  void _check() {
    if (!isCurrent()) throw StateError('Session changed');
  }

  Future<InitialOfficialRateResult> run(String companyId) async {
    _check();
    var data = await repository.read(companyId);
    _check();
    if (!data.canEdit) return InitialOfficialRateResult.preserved;
    if (data.items.isNotEmpty) {
      return hasInitialReference(data)
          ? InitialOfficialRateResult.fallback
          : InitialOfficialRateResult.preserved;
    }
    // New companies must choose their actual insurer, prefecture and business.
    // Never infer these from an address or write construction/kenpo defaults.
    if (initialRatesRequireCompanyReview(data)) {
      return InitialOfficialRateResult.requiresCompanyReview;
    }
    final scope = data.companyScope!;
    final months = {
      for (final entry in payrollRateStartingMonths(now()).entries)
        entry.key: '${entry.value}-01',
    };
    final oldIds = data.candidates.map((candidate) => candidate.id).toSet();
    final selected = <String, String>{};
    try {
      await fetcher.fetchOfficial(companyId, months);
      _check();
      data = await repository.read(companyId);
      _check();
      if (!data.canEdit) return InitialOfficialRateResult.preserved;
      if (data.items.isNotEmpty) {
        return hasInitialReference(data)
            ? InitialOfficialRateResult.fallback
            : InitialOfficialRateResult.preserved;
      }
      if (data.companyScope?.version != scope.version) {
        throw StateError('Company scope changed');
      }
      for (final kind in initialOfficialRateKinds) {
        final matches = data.candidates
            .where(
              (candidate) =>
                  candidate.itemId == kind &&
                  candidate.value['kind'] == kind &&
                  !oldIds.contains(candidate.id) &&
                  candidate.scopeVersion == scope.version &&
                  months.entries.every(
                    (month) => candidate.value[month.key] == month.value,
                  ),
            )
            .toList();
        if (matches.length != 1) {
          throw StateError('Fresh official rates incomplete');
        }
        selected[kind] = matches.single.id;
      }
      _check();
    } catch (_) {
      _check();
      return InitialOfficialRateResult.requiresRateReview;
    }
    _check();
    final initialized = await commit(scope.version, selected, false);
    _check();
    return initialized
        ? InitialOfficialRateResult.initialized
        : InitialOfficialRateResult.preserved;
  }
}

bool hasInitialReference(CompanyPayrollRatesData data) => data.items.any(
  (item) =>
      (item.value['source'] as Map?)?['applicability'] is Map &&
      ((item.value['source'] as Map)['applicability'] as Map).containsKey(
        'initial_reference',
      ),
);

/// A complete stored scope is required before any automatic fetch or commit.
/// Non-kyokai insurers use the existing settings/notice workflow instead.
bool initialRatesRequireCompanyReview(CompanyPayrollRatesData data) {
  final scope = data.companyScope?.value;
  return scope == null ||
      scope['insurer'] != 'kyokai' ||
      !companyPayrollScopePrefectures.contains(scope['prefecture']) ||
      !const {
        'general',
        'agriculture_forestry_fisheries_sake',
        'construction',
      }.contains(scope['employment_business']);
}

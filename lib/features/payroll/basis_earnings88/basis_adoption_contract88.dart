import 'company_basis_contract88.dart';
import 'worker_basis_contract88.dart';
import 'basis_adoption_financial88.dart';

class BasisAdoptionOrigin88 {
  BasisAdoptionOrigin88({
    required this.workerId,
    required this.itemId,
    this.catalogId,
  }) {
    basisUuid88(workerId);
    basisUuid88(itemId);
    if (catalogId != null) basisUuid88(catalogId);
  }
  final String workerId, itemId;
  final String? catalogId;
  String get key => '$workerId/$itemId';
  Map<String, dynamic> toJson() => {
    'worker_id': workerId,
    'source': 'individual_unit',
    'item_id': itemId,
    'catalog_id': catalogId,
  };
  factory BasisAdoptionOrigin88.fromJson(Object? raw) {
    final m = basisMap88(raw, {'worker_id', 'source', 'item_id', 'catalog_id'});
    if (m['source'] != 'individual_unit') basisWireError88();
    return BasisAdoptionOrigin88(
      workerId: basisUuid88(m['worker_id']),
      itemId: basisUuid88(m['item_id']),
      catalogId: m['catalog_id'] == null ? null : basisUuid88(m['catalog_id']),
    );
  }
}

class BasisAdoptionRow88 {
  BasisAdoptionRow88.fromJson(Object? raw, {required String companyId}) {
    final m = basisMap88(raw, {
      'origin',
      'worker_name',
      'item_name',
      'unit',
      'catalog_id',
      'catalog_name',
      'before_group',
      'after_group',
      'before_rate_yen',
      'after_rate_yen',
      'before_quantity',
      'after_quantity',
      'before_amount_yen',
      'after_amount_yen',
      'calculation_contract',
      'before_legacy_flags',
      'after_effective_flags',
      'legacy_raw_preserved',
    });
    final o = basisMap88(m['origin'], {
      'company_id',
      'worker_id',
      'source',
      'item_id',
    });
    if (o['company_id'] != companyId || o['source'] != 'individual_unit') {
      basisWireError88();
    }
    workerId = basisUuid88(o['worker_id']);
    itemId = basisUuid88(o['item_id']);
    workerName = basisText88(m['worker_name']);
    itemName = basisText88(m['item_name']);
    if (!['hour', 'day', 'month'].contains(m['unit']) ||
        !['basic_pay', 'separate_allowance'].contains(m['before_group']) ||
        m['after_group'] != 'basic_pay') {
      basisWireError88();
    }
    unit = m['unit'];
    beforeGroup = m['before_group'];
    catalogId = m['catalog_id'] == null ? null : basisUuid88(m['catalog_id']);
    catalogName = basisText88(m['catalog_name']);
    beforeRate = basisCount88(m['before_rate_yen']);
    afterRate = basisCount88(m['after_rate_yen']);
    beforeQuantity = basisQuantity88(m['before_quantity']);
    afterQuantity = basisQuantity88(m['after_quantity']);
    beforeAmount = m['before_amount_yen'] == null
        ? null
        : basisCount88(m['before_amount_yen']);
    afterAmount = m['after_amount_yen'] == null
        ? null
        : basisCount88(m['after_amount_yen']);
    contract = basisText88(m['calculation_contract']);
    if (!['preserve_existing85', 'explicit_basic_pay'].contains(contract)) {
      basisWireError88();
    }
    beforeFlags = basisFlags88(m['before_legacy_flags']);
    afterFlags = basisFlags88(m['after_effective_flags']);
    rawPreserved = basisBool88(m['legacy_raw_preserved']);
  }
  late final String workerId,
      itemId,
      workerName,
      itemName,
      unit,
      beforeGroup,
      catalogName,
      contract;
  late final String? catalogId;
  late final int beforeRate, afterRate;
  late final num? beforeQuantity, afterQuantity;
  late final int? beforeAmount, afterAmount;
  late final Map<String, bool> beforeFlags, afterFlags;
  late final bool rawPreserved;
  String get key => '$workerId/$itemId';
  bool get verified =>
      rawPreserved &&
      beforeRate == afterRate &&
      beforeQuantity != null &&
      beforeQuantity == afterQuantity &&
      beforeAmount != null &&
      beforeAmount == afterAmount &&
      (contract == 'preserve_existing85'
          ? beforeFlags.keys.every((key) => beforeFlags[key] == afterFlags[key])
          : afterFlags.values.every((v) => v));
}

class BasisAdoptionMonthReview88 {
  BasisAdoptionMonthReview88.fromJson(
    Object? raw, {
    required String companyId,
  }) {
    final m = basisMap88(raw, {
      'month',
      'rows',
      'financial_comparisons',
      'can_adopt',
      'blocking_reasons',
    });
    month = basisMonth88(m['month']);
    serverCanAdopt = basisBool88(m['can_adopt']);
    if (m['rows'] is! List ||
        m['financial_comparisons'] is! List ||
        m['blocking_reasons'] is! List) {
      basisWireError88();
    }
    rows = List.unmodifiable(
      (m['rows'] as List).map(
        (r) => BasisAdoptionRow88.fromJson(r, companyId: companyId),
      ),
    );
    financials = List.unmodifiable(
      (m['financial_comparisons'] as List).map(
        BasisAdoptionFinancial88.fromJson,
      ),
    );
    reasons = List.unmodifiable(
      (m['blocking_reasons'] as List).map((v) => basisText88(v)),
    );
    if (rows.map((r) => r.key).toSet().length != rows.length ||
        financials.map((f) => f.workerId).toSet().length != financials.length ||
        financials.any((f) => f.month != month)) {
      basisWireError88();
    }
  }
  late final String month;
  late final bool serverCanAdopt;
  late final List<BasisAdoptionRow88> rows;
  late final List<BasisAdoptionFinancial88> financials;
  late final List<String> reasons;
  bool get verified => serverCanAdopt && completeFinancialProof;
  bool get completeFinancialProof {
    final workers = rows.map((r) => r.workerId).toSet();
    return rows.isNotEmpty &&
        rows.every((r) => r.verified) &&
        financials.length == workers.length &&
        financials.every((f) => workers.contains(f.workerId) && f.preserved) &&
        rows.every((row) {
          final proof = financials.singleWhere(
            (f) => f.workerId == row.workerId,
          );
          bool matches(
            BasisFinancialSnapshot88 snapshot,
            int rate,
            num? quantity,
            int? amount,
          ) {
            final lines = snapshot.lineItems
                .where(
                  (l) =>
                      l['source'] == 'individual_unit' &&
                      l['item_id'] == row.itemId,
                )
                .toList();
            return lines.length == 1 &&
                lines.single['section'] == 'earning' &&
                lines.single['unit'] == row.unit &&
                lines.single['name'] == row.itemName &&
                lines.single['rate_yen'] == rate &&
                lines.single['quantity'] == quantity &&
                lines.single['amount_yen'] == amount;
          }

          return matches(
                proof.before,
                row.beforeRate,
                row.beforeQuantity,
                row.beforeAmount,
              ) &&
              matches(
                proof.after,
                row.afterRate,
                row.afterQuantity,
                row.afterAmount,
              );
        });
  }
}

class BasisAdoptionPreview88 {
  BasisAdoptionPreview88.fromJson(
    Object? raw, {
    required String companyId,
    required String actorId,
    required String sessionId,
    required List<String> expectedMonths,
    required List<BasisAdoptionOrigin88> expectedOrigins,
  }) {
    final m = basisMap88(raw, {
      'contract_version',
      'company_id',
      'company_name',
      'actor_id',
      'session_id',
      'source_token',
      'months',
      'can_edit',
      'can_adopt',
      'origins',
      'catalog_plan',
      'reviews',
      'writes_performed',
      'blocking_reasons',
    });
    if (m['contract_version'] != 1 ||
        basisUuid88(m['company_id']) != companyId ||
        basisUuid88(m['actor_id']) != actorId ||
        basisUuid88(m['session_id']) != sessionId ||
        m['writes_performed'] != false) {
      basisWireError88();
    }
    this.companyId = companyId;
    this.actorId = actorId;
    this.sessionId = sessionId;
    companyName = basisText88(m['company_name']);
    sourceToken = basisText88(m['source_token']);
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(sourceToken)) basisWireError88();
    canEdit = basisBool88(m['can_edit']);
    serverCanAdopt = basisBool88(m['can_adopt']);
    for (final k in [
      'months',
      'origins',
      'catalog_plan',
      'reviews',
      'blocking_reasons',
    ]) {
      if (m[k] is! List) basisWireError88();
    }
    months = List.unmodifiable((m['months'] as List).map(basisMonth88));
    origins = List.unmodifiable(
      (m['origins'] as List).map(BasisAdoptionOrigin88.fromJson),
    );
    if (months.isEmpty ||
        months.toSet().length != months.length ||
        months.toSet().difference(expectedMonths.toSet()).isNotEmpty ||
        months.length != expectedMonths.length ||
        origins.length != expectedOrigins.length ||
        origins.map((o) => o.key).toSet().length != origins.length) {
      basisWireError88();
    }
    for (final o in origins) {
      final match = expectedOrigins.where((v) => v.key == o.key).toList();
      if (match.length != 1 || match.single.catalogId != o.catalogId) {
        basisWireError88();
      }
    }
    final plans = <Map<String, dynamic>>[];
    for (final row in m['catalog_plan'] as List) {
      final p = basisMap88(row, {
        'catalog_id',
        'name',
        'unit',
        'create_on_adopt',
      });
      if (p['catalog_id'] != null) basisUuid88(p['catalog_id']);
      basisText88(p['name']);
      if (!['hour', 'day', 'month'].contains(p['unit'])) basisWireError88();
      basisBool88(p['create_on_adopt']);
      plans.add(Map.unmodifiable(p));
    }
    catalogPlan = List.unmodifiable(plans);
    reviews = List.unmodifiable(
      (m['reviews'] as List).map(
        (v) => BasisAdoptionMonthReview88.fromJson(v, companyId: companyId),
      ),
    );
    if (reviews.map((v) => v.month).toSet().length != reviews.length ||
        reviews.any((v) => !months.contains(v.month))) {
      basisWireError88();
    }
    reasons = List.unmodifiable(
      (m['blocking_reasons'] as List).map((v) => basisText88(v)),
    );
  }
  late final String companyId, companyName, actorId, sessionId, sourceToken;
  late final bool canEdit, serverCanAdopt;
  late final List<String> months, reasons;
  late final List<BasisAdoptionOrigin88> origins;
  late final List<Map<String, dynamic>> catalogPlan;
  late final List<BasisAdoptionMonthReview88> reviews;
  bool get canAdopt =>
      canEdit &&
      serverCanAdopt &&
      reasons.isEmpty &&
      reviews.every((v) => v.serverCanAdopt && v.reasons.isEmpty) &&
      completeFinancialProof;
  bool get completeFinancialProof =>
      origins.isNotEmpty &&
      reviews.length == months.length &&
      reviews.every(
        (v) =>
            v.completeFinancialProof &&
            v.rows.length == origins.length &&
            v.rows.every(
              (r) => origins.any(
                (o) =>
                    o.key == r.key &&
                    (o.catalogId == null || o.catalogId == r.catalogId),
              ),
            ),
      );
}

class BasisAdoptionApplied88 {
  BasisAdoptionApplied88.fromJson(
    Object? raw, {
    required BasisAdoptionPreview88 preview,
    required String operationId,
  }) {
    final m = basisMap88(raw, {
      'contract_version',
      'company_id',
      'actor_id',
      'session_id',
      'operation_id',
      'months',
      'source_token',
      'applied',
      'classified_origins',
      'catalog_created',
      'classification_months',
      'recalculation',
      'postcheck',
    });
    if (m['contract_version'] != 1 ||
        m['company_id'] != preview.companyId ||
        m['actor_id'] != preview.actorId ||
        m['session_id'] != preview.sessionId ||
        basisUuid88(m['operation_id']) != operationId ||
        m['applied'] != true ||
        basisCount88(m['classified_origins']) != preview.origins.length) {
      basisWireError88();
    }
    classifiedCount = basisCount88(m['classified_origins']);
    catalogCreated = basisCount88(m['catalog_created']);
    if (catalogCreated > classifiedCount) basisWireError88();
    for (final k in ['months', 'classification_months']) {
      if (m[k] is! List ||
          (m[k] as List).length != preview.months.length ||
          (m[k] as List).toSet().length != preview.months.length ||
          !(m[k] as List).every(preview.months.contains)) {
        basisWireError88();
      }
    }
    sourceToken = basisText88(m['source_token']);
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(sourceToken)) basisWireError88();
    counts = basisRecalculationCounts88(m['recalculation']);
    postcheck = BasisAdoptionPreview88.fromJson(
      m['postcheck'],
      companyId: preview.companyId,
      actorId: preview.actorId,
      sessionId: preview.sessionId,
      expectedMonths: preview.months,
      expectedOrigins: preview.origins,
    );
    if (!postcheck.completeFinancialProof ||
        postcheck.sourceToken != sourceToken) {
      basisWireError88();
    }
  }
  late final int classifiedCount, catalogCreated;
  late final String sourceToken;
  late final Map<String, int> counts;
  late final BasisAdoptionPreview88 postcheck;
}

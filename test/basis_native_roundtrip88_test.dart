// Private native-SQL RPC responses are read in place, never copied
// into this app's source/assets/fixtures. This does NOT establish real-GoTrue
// HTTP auth coverage. Absent local evidence is an explicit skip.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/basis_earnings88/company_basis_contract88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/worker_basis_contract88.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_adoption_contract88.dart';

const root = '../backend-tools';
Map<String, dynamic> readPrivate(String path) =>
    Map<String, dynamic>.from(jsonDecode(File(path).readAsStringSync()) as Map);
List<BasisAdoptionOrigin88> savedOrigins() {
  final input = readPrivate(
    '../qa-reclassification/origin-items21.private.json',
  );
  return [
    for (final row in input['items'] as List)
      BasisAdoptionOrigin88(
        workerId: row['worker_id'],
        itemId: row['origin_item_id'],
      ),
  ];
}

BasisAdoptionPreview88 nativePreview(Map<String, dynamic> response) =>
    BasisAdoptionPreview88.fromJson(
      response,
      companyId: response['company_id'],
      actorId: response['actor_id'],
      sessionId: response['session_id'],
      expectedMonths: const ['2026-10-01', '2026-11-01'],
      expectedOrigins: savedOrigins(),
    );
void main() {
  test(
    'actual native company/worker responses pass the exact SDK DTO without numeric coercion',
    () {
      final raw = readPrivate('$root/native-workspace-response.private.json'),
          before = jsonEncode(raw);
      final c = Map<String, dynamic>.from(raw['company'] as Map),
          w = Map<String, dynamic>.from(raw['worker'] as Map);
      final company = BasisCompanyWorkspace88.fromJson(
        c,
        companyId: c['company_id'],
        actorId: c['actor_id'],
        sessionId: c['session_id'],
        month: c['month'],
      );
      final worker = BasisWorkerWorkspace88.fromJson(
        w,
        companyId: company.companyId,
        actorId: company.actorId,
        sessionId: company.sessionId,
        workerId: w['worker_id'],
        month: company.month,
      );
      expect(worker.items.isNotEmpty, true);
      expect(jsonEncode(raw) == before, true);
    },
    skip: !File('$root/native-workspace-response.private.json').existsSync(),
  );
  test(
    'actual 21 origins over both months contain 42 rows and 8 independent known financial comparisons',
    () {
      final raw = Map<String, dynamic>.from(
            readPrivate('$root/native-preview-response.private.json')['preview']
                as Map,
          ),
          before = jsonEncode(raw);
      final p = nativePreview(raw);
      expect(p.canAdopt, true);
      expect(p.origins.length, 21);
      expect(p.reviews.fold<int>(0, (n, r) => n + r.rows.length), 42);
      expect(p.reviews.fold<int>(0, (n, r) => n + r.financials.length), 8);
      expect(
        p.reviews.every((r) => r.financials.every((f) => f.preserved)),
        true,
      );
      expect(jsonEncode(raw) == before, true);
    },
    skip: !File('$root/native-preview-response.private.json').existsSync(),
  );
  test(
    'actual applied receipt verifies full postcheck while can_adopt is false after completion',
    () {
      final preview = nativePreview(
        Map<String, dynamic>.from(
          readPrivate('$root/native-preview-response.private.json')['preview']
              as Map,
        ),
      );
      final raw = Map<String, dynamic>.from(
            readPrivate('$root/native-adopt-response.private.json')['adopt']
                as Map,
          ),
          before = jsonEncode(raw);
      final r = BasisAdoptionApplied88.fromJson(
        raw,
        preview: preview,
        operationId: raw['operation_id'],
      );
      expect(r.classifiedCount, 21);
      expect(r.postcheck.canAdopt, false);
      expect(r.postcheck.completeFinancialProof, true);
      expect(jsonEncode(raw) == before, true);
    },
    skip: !File('$root/native-adopt-response.private.json').existsSync(),
  );
  test(
    'actual native missing-conversion response preserves null quantities and never permits adoption',
    () {
      final raw = readPrivate(
        '$root/native-missing-preview-response.private.json',
      );
      final p = BasisAdoptionPreview88.fromJson(
        raw,
        companyId: raw['company_id'],
        actorId: raw['actor_id'],
        sessionId: raw['session_id'],
        expectedMonths: (raw['months'] as List).cast<String>(),
        expectedOrigins: (raw['origins'] as List)
            .map(BasisAdoptionOrigin88.fromJson)
            .toList(),
      );
      expect(p.canAdopt, false);
      expect(
        p.reviews.any(
          (r) => r.rows.any(
            (row) => row.beforeQuantity == null || row.afterQuantity == null,
          ),
        ),
        true,
      );
      expect(
        p.reviews.any(
          (r) => r.rows.any(
            (row) => row.beforeAmount == null || row.afterAmount == null,
          ),
        ),
        true,
      );
      expect(p.completeFinancialProof, false);
    },
    skip: !File(
      '$root/native-missing-preview-response.private.json',
    ).existsSync(),
  );
}

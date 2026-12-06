import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'fixtures/baseline_home_membership_repository68.dart' as baseline;
import 'home_individual_payroll_card_access_test.dart' as cards;
import 'scoped_required_document_attention_test.dart' as base;

class LatencyFixture extends cards.CardFixture {
  int active = 0, maxActive = 0, reads = 0;
  @override
  Future<http.Response> respond(http.Request request) async {
    if (!request.url.path.startsWith('/rest/v1/')) {
      return super.respond(request);
    }
    active++;
    reads++;
    if (active > maxActive) maxActive = active;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 40));
      return await super.respond(request);
    } finally {
      active--;
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'compare historical sequential reads and current scoped reads at 40ms latency',
    () async {
      final results = <Map<String, Object>>[];
      for (final role in ['owner', 'viewer']) {
        final before = LatencyFixture()
          ..members = [
            {'company_id': base.company, 'role': role},
          ];
        final after = LatencyFixture()
          ..members = [
            {'company_id': base.company, 'role': role},
          ];
        addTearDown(before.client.dispose);
        addTearDown(after.client.dispose);
        await before.login(base.sidA);
        await after.login(base.sidA);
        final timer = Stopwatch()..start();
        final previous = await baseline.HomeMembershipRepository.forClient(
          before.client,
        ).loadIdentity();
        final beforeMs = timer.elapsedMilliseconds;
        timer.reset();
        final current = await HomeMembershipRepository.forClient(
          after.client,
        ).loadIdentity();
        final afterMs = timer.elapsedMilliseconds;
        timer.stop();
        expect(current.role, previous.role);
        expect(current.companyId, previous.companyId);
        expect(current.companyName, previous.companyName);
        expect(current.displayName, previous.displayName);
        // New onboarding permission was added after the historical baseline.
        // Compare every original permission and require the new one to stay denied
        // for this fixture; do not mask privilege regressions in the comparison.
        for (final entry in previous.permissions.entries) {
          expect(current.permissions[entry.key], entry.value);
        }
        expect(
          current.permissions.keys.toSet().difference(
            previous.permissions.keys.toSet(),
          ),
          {
            'can_review_employee_onboarding',
            'can_view_message_box',
            'can_view_card_expense_claims',
            'can_edit_card_expense_claims',
            'can_view_card_document_warehouse',
            'can_edit_card_document_warehouse',
          },
        );
        for (final key in current.permissions.keys.toSet().difference(
          previous.permissions.keys.toSet(),
        )) {
          expect(current.permissions[key], false, reason: key);
        }
        // Keep explicit per-role request budgets as the historical and current
        // feature sets differ by onboarding capability verification.
        expect(before.reads, role == 'owner' ? 6 : 7);
        expect(after.reads, 8);
        expect(before.maxActive, 1);
        expect(after.maxActive, 6);
        results.add({
          'role': role,
          'mockLatencyMs': 40,
          'beforeMs': beforeMs,
          'afterMs': afterMs,
          'readCount': after.reads,
          'beforeMaxConcurrentReads': before.maxActive,
          'afterMaxConcurrentReads': after.maxActive,
        });
      }
      final report = {
        'kind':
            'historical mocked HTTP comparison; current adds onboarding capability verification; not real-device startup time',
        'results': results,
      };
      File(
        '../performance-comparison.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
    },
  );
}

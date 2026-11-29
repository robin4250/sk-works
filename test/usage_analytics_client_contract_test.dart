import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('usage analytics client is non-blocking and uses fixed product keys', () {
    final repository = File(
      'lib/features/analytics/usage_analytics_repository.dart',
    ).readAsStringSync();
    final app = File('lib/app_v2.dart').readAsStringSync();

    expect(repository, source_match.literal('record_usage_event'));
    expect(repository, source_match.code("'p_event_key': eventKey"));
    expect(repository, source_match.code('catch (_)'));
    expect(repository, source_match.code('Analytics must never block normal SKO operation'));

    expect(app, source_match.code('UsageAnalyticsRepository.maybeCreate()'));
    expect(app, source_match.code("_recordCloudUsageForAction(key);"));
    expect(app, source_match.code("eventKey: 'page_open'"));
    expect(app, source_match.literal("clock_in' => 'clock_in"));
    expect(app, source_match.literal("clock_out' => 'clock_out"));
    expect(app, source_match.literal("vehicle_routes' => 'vehicle_routes"));
    expect(app, source_match.literal("company_deliveries' || 'trade_companies' || 'subcontractors"));
    expect(app, source_match.literal('company_connection'));

    final permissionCheck = app.indexOf(
      "if (permission != null && !_identity.can(permission))",
    );
    final usageRecord = app.indexOf('_recordCloudUsageForAction(key);');
    expect(permissionCheck, greaterThanOrEqualTo(0));
    expect(usageRecord, greaterThan(permissionCheck));
  });
}

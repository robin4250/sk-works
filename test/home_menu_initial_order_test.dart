import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/home_action_order_policy.dart';

void main() {
  test('initial menu uses the same order regardless of label sorting', () {
    final available = ['help', 'traffic_guidance', 'settings', 'tutorial'];
    expect(effectiveHomeMenuActionOrder([], available), [
      'settings',
      'traffic_guidance',
      'tutorial',
      'help',
    ]);
  });

  test('saved menu order keeps Settings pinned and removes unavailable items', () {
    expect(
      effectiveHomeMenuActionOrder(
        ['help', 'invoices', 'settings'],
        ['settings', 'help', 'tutorial'],
      ),
      ['settings', 'help', 'tutorial'],
    );
  });
}

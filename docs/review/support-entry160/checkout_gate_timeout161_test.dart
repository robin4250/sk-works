import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/checkout_report_gate.dart';
import 'package:sk_works/features/attendance/checkout_report_gate_repository.dart';

class NoClient extends Fake implements SupabaseClient {}

class PendingRead extends CheckoutReportGateRepository {
  PendingRead(super.client);
  @override String? get actorId => '11111111-1111-4111-8111-111111111111';
  final pending = Completer<List<PendingCheckoutRegistration>>();
  int reads = 0;
  @override Future<List<PendingCheckoutRegistration>> readPending() {
    reads++;
    return reads == 1 ? pending.future : Future.value([]);
  }
}
void main() {
  testWidgets('a stalled check stays closed, offers retry, and ignores a late result', (tester) async {
    final repo = PendingRead(NoClient());
    final controller = CheckoutReportGateController();
    controller.activate(repo.actorId!, () async {});
    await tester.pumpWidget(MaterialApp(home: CheckoutReportGate(
      controller: controller, repository: repo,
      child: const Scaffold(body: Text('protected-company-screen')),
    )));
    expect(find.text('protected-company-screen'), findsNothing);
    await tester.pump(const Duration(seconds: 21));
    await tester.pump();
    expect(find.text('再試行'), findsOneWidget);
    expect(find.text('protected-company-screen'), findsNothing);
    repo.pending.complete([]);
    await tester.pump();
    expect(find.text('protected-company-screen'), findsNothing);
    await tester.tap(find.text('再試行'));
    await tester.pumpAndSettle();
    expect(repo.reads, 2);
    expect(find.text('protected-company-screen'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}

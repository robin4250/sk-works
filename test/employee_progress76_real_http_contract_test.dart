import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_registration_progress.dart';

void main() {
  test('real native Auth/PostgREST canonical worker metadata reaches existing workspace All Green', () {
    final raw = jsonDecode(
      File('test/fixtures/worker-registration76-real-http.json')
          .readAsStringSync(),
    ) as Map;
    final rows = (raw['employees'] as List)
        .map(EmployeeRegistrationProgressRow.fromJson)
        .toList();
    final worker = rows.singleWhere((r) => !r.isViewer);
    expect(worker.progress, EmployeeRegistrationProgress.registered);
    expect(worker.workerActive, isTrue);
    expect(worker.hasActiveMembership, isTrue);
    expect(worker.facts!.accountActive, isTrue);
    expect(worker.facts!.initialSetup!.isComplete, isTrue);
    expect(worker.facts!.initialSetup!.workspace!.progress.required.missing, 0);
    expect(
      worker.facts!.initialSetup!.workspace!.progress.required.externalWaiting,
      0,
    );
    expect(
      rows.singleWhere((r) => r.isViewer).progress,
      isNot(EmployeeRegistrationProgress.registered),
    );
  });
}

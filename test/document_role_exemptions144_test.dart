import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/document_role_exemptions144.dart';

void main() {
  test('unknown or malformed saved roles are never silently discarded', () {
    expect(() => documentExemptRoles144(['owner', 'unknown']), throwsFormatException);
    expect(() => documentExemptRoles144(['admin', 'admin']), throwsFormatException);
    expect(() => documentExemptRoles144('admin'), throwsFormatException);
    expect(documentExemptRoles144(null), isEmpty);
  });
  testWidgets('author can choose all role groups on a narrow phone and edit saved settings', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var roles = <String>[];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StatefulBuilder(
      builder: (context, setState) => SingleChildScrollView(child: DocumentRoleExemptions144(
        roles: roles,
        onChanged: (next) => setState(() => roles = next),
      )),
    ))));
    for (final label in ['管理者', 'サブ管理者', '一般', '閲覧者']) {
      await tester.tap(find.text(label));
      await tester.pump();
    }
    expect(roles, ['owner', 'admin', 'manager', 'worker', 'viewer']);
    await tester.tap(find.text('管理者'));
    await tester.pump();
    expect(roles, ['manager', 'worker', 'viewer']);
    expect(tester.takeException(), isNull);
  });
}

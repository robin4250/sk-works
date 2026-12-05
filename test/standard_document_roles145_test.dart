import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/standard_employee_documents111.dart';

void main() {
  testWidgets('each standard document has its own role editor, including hidden rows', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final opened = <String>[];
    var visibilityChanges = 0;
    final rows = [for (var i = 0; i < standardEmployeeDocuments111.length; i++) {
      'id': 'existing-$i', 'name': standardEmployeeDocuments111[i].name,
      'scope': 'internal', 'is_active': i != 1, 'archived_at': null,
      'exempt_roles': ['owner', 'admin'],
    }];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ListView(children: [
      StandardEmployeeDocuments111(rows: rows, busy: const {},
        onChanged: (_, __) => visibilityChanges++,
        onEditRoles: (item, saved) {
          expect(saved, same(rows[standardEmployeeDocuments111.indexOf(item)]));
          opened.add(saved!['id'] as String);
        }),
    ]))));
    for (final item in standardEmployeeDocuments111) {
      final button = find.byKey(ValueKey('standard-roles145:${item.name}'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
    }
    expect(opened, ['existing-0', 'existing-1', 'existing-2']);
    expect(visibilityChanges, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets('missing standard row can be configured before first creation', (tester) async {
    StandardEmployeeDocument111? chosen;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ListView(children: [
      StandardEmployeeDocuments111(rows: const [], busy: const {}, onChanged: (_, __) {},
        onEditRoles: (item, saved) { expect(saved, isNull); chosen = item; }),
    ]))));
    await tester.tap(find.byKey(const ValueKey('standard-roles145:運転免許証')));
    expect(chosen?.name, '運転免許証');
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/home/home_action_order_policy.dart';
import 'package:sk_works/widgets/menu_layout_controls142.dart';

void main() {
  const groups = {
    'thick': HomeMenuCardGroup.thick,
    'double': HomeMenuCardGroup.doubleBorder,
    'thin': HomeMenuCardGroup.thin,
    'password': HomeMenuCardGroup.secondaryPassword,
  };
  test('existing layouts receive requested initial categories', () {
    final available = [
      'ordinary',
      'password',
      'thin',
      'double',
      'thick',
      'traffic_guidance',
      'attendance_today',
      'attendance_verify',
      'settings',
    ];
    expect(
      effectiveHomeMenuActionOrder(available, available, cardGroups: groups),
      [
        'settings',
        'attendance_verify',
        'attendance_today',
        'traffic_guidance',
        'thick',
        'double',
        'thin',
        'password',
        'ordinary',
      ],
    );
  });
  test('future cards follow their presentation group, with stable peers', () {
    expect(
      effectiveHomeMenuActionOrder(
        ['thin', 'thick'],
        ['thin', 'thick', 'future_thick', 'password', 'ordinary'],
        cardGroups: {...groups, 'future_thick': HomeMenuCardGroup.thick},
      ),
      ['thick', 'future_thick', 'thin', 'password', 'ordinary'],
    );
  });
  test('manual order survives; new cards enter their category', () {
    expect(
      effectiveHomeMenuActionOrder(
        ['settings', 'ordinary', 'thick', 'thin'],
        ['settings', 'ordinary', 'thick', 'thin', 'double'],
        categoryBase: false,
        cardGroups: groups,
      ),
      ['settings', 'ordinary', 'thick', 'double', 'thin'],
    );
  });
  test('duplicates and retired cards do not survive normalization', () {
    expect(
      effectiveHomeMenuActionOrder(
        ['retired', 'thin', 'thin', 'thick'],
        ['thin', 'thick'],
        cardGroups: groups,
      ),
      ['thick', 'thin'],
    );
  });
  test('drag starts from displayed category order', () {
    final displayed = effectiveHomeMenuActionOrder(
      ['thin', 'thick', 'ordinary'],
      ['thin', 'thick', 'ordinary'],
      cardGroups: groups,
    );
    final moved = reorderHomeMenuActions(displayed, displayed, 2, 0);
    expect(
      effectiveHomeMenuActionOrder(
        moved,
        displayed,
        categoryBase: false,
        cardGroups: groups,
      ),
      ['ordinary', 'thick', 'thin'],
    );
  });
  testWidgets('first active visit opens once; later visits collapse', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Widget screen(bool active, {String actor = 'worker-a'}) => MaterialApp(
      home: Scaffold(
        body: MenuLayoutControls142(
          key: const ValueKey('menu'),
          actor: actor,
          isActive: active,
          child: const Text('layout controls'),
        ),
      ),
    );
    await tester.pumpWidget(screen(false));
    await tester.pumpAndSettle();
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    await tester.pumpWidget(screen(true));
    await tester.pumpAndSettle();
    expect(find.text('layout controls').hitTestable(), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getBool(
        'sko_menu_intro142_worker-a',
      ),
      isTrue,
    );
    await tester.pumpWidget(screen(false));
    await tester.pumpWidget(screen(true));
    await tester.pumpAndSettle();
    expect(find.text('layout controls').hitTestable(), findsNothing);
    await tester.tap(find.text('説明'));
    await tester.pumpAndSettle();
    expect(find.text('layout controls').hitTestable(), findsOneWidget);
    await tester.pumpWidget(screen(true, actor: 'worker-b'));
    await tester.pumpAndSettle();
    expect(find.text('layout controls').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(screen(true));
    await tester.pumpAndSettle();
    expect(find.text('layout controls').hitTestable(), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/sites/site_cloud_page.dart';

void main() {
  for (final scenario in [(390.0, 844.0, 34.0), (360.0, 800.0, 24.0), (768.0, 1024.0, 0.0)]) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('site actions clear footer at ${scenario.$1}px, inset ${scenario.$3}, text $scale', (tester) async {
        tester.view.physicalSize = Size(scenario.$1, scenario.$2);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
          builder: (_, child) => MediaQuery(
            data: MediaQueryData(size: Size(scenario.$1, scenario.$2),
              padding: EdgeInsets.only(bottom: scenario.$3),
              viewPadding: EdgeInsets.only(bottom: scenario.$3),
              textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            extendBody: true,
            body: const SiteCloudPage(),
            bottomNavigationBar: NavigationBar(
              key: const ValueKey('root-footer'), height: 88,
              selectedIndex: 2, onDestinationSelected: (_) {},
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home), label: 'ホーム'),
                NavigationDestination(icon: Icon(Icons.calendar_month), label: '出勤表'),
                NavigationDestination(icon: Icon(Icons.business), label: '現場'),
                NavigationDestination(icon: Icon(Icons.chat), label: 'チャット'),
                NavigationDestination(icon: Icon(Icons.menu), label: 'メニュー'),
              ],
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final footer = tester.getRect(find.byKey(const ValueKey('root-footer')));
        for (final key in ['site_map', 'site_register']) {
          final bounds = tester.getRect(find.byKey(ValueKey(key)));
          expect(bounds.bottom, lessThanOrEqualTo(footer.top - 8),
            reason: '$key button $bounds must sit above footer $footer');
          expect(bounds.left, greaterThanOrEqualTo(0));
          expect(bounds.right, lessThanOrEqualTo(scenario.$1));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}

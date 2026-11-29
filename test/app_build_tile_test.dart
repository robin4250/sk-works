import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sk_works/features/settings/app_build_tile.dart';

void main() {
  testWidgets('shows the installed app version and build number', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'SKO',
      packageName: 'com.skworks.sko',
      version: '0.2.0',
      buildNumber: '41',
      buildSignature: '',
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AppBuildTile())),
    );
    await tester.pumpAndSettle();
    expect(find.text('ビルド番号'), findsOneWidget);
    expect(find.text('0.2.0 (41)'), findsOneWidget);
  });
}

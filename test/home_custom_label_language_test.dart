import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/features/home/home_attention_repository.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  const saved = {
    'company_profile': '会社\nデータ',
    'salary_advance': '前借り\n(給与調整)',
    'vehicle_routes': '車両設定\nルート',
    'english_custom': 'Custom cash advance',
    'chinese_custom': '公司資料',
    'korean_custom': '차량 관리',
  };
  const english = {
    'company_profile': 'Company information',
    'salary_advance': 'Advance payments (payroll adjustment)',
    'vehicle_routes': 'Vehicle settings and routes',
    'english_custom': 'Advance payments with a custom label',
    'chinese_custom': 'Company information and details',
    'korean_custom': 'Vehicle information and settings',
  };
  final originalPack = SkoLanguageController.pack.value;
  tearDown(() => SkoLanguageController.pack.value = originalPack);
  for (final width in [320.0, 390.0]) {
    for (final scale in [1.0, 1.6]) {
      testWidgets(
        'saved custom names preserved across JA/EN/JA at $width scale $scale',
        (tester) async {
          SharedPreferences.setMockInitialValues({
            for (final e in saved.entries)
              'sko_home_label_override_${e.key}': e.value,
          });
          final preferences = await SharedPreferences.getInstance();
          final before = jsonEncode({
            for (final key in preferences.getKeys()) key: preferences.get(key),
          });
          tester.view.physicalSize = Size(width, 1200);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final opened = <String>[];
          for (final language in ['ja', 'en', 'ja']) {
            SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
              language,
            );
            await tester.pumpWidget(
              MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: FriendlyHomeContent(
                    identity: const HomeIdentity(
                      role: 'owner',
                      companyName: 'Synthetic company',
                      displayName: 'Synthetic owner',
                    ),
                    requiredDocumentAttention: const RequiredDocumentAttention(
                      missingCount: 0,
                      missingNames: [],
                      needsLicense: false,
                      needsQualification: false,
                    ),
                    moduleEnabled: (_) => true,
                    gridColumns: 4,
                    showAttendanceReport: false,
                    showTodayAttendance: false,
                    showWeatherForecast: false,
                    showTrafficGuidance: false,
                    visibleHomeKeys: saved.keys.toSet(),
                    shortcuts: [
                      for (final entry in english.entries)
                        HomeShortcut(
                          entry.key,
                          entry.value,
                          Icons.business,
                          twoLineLabel: preferences.getString(
                            'sko_home_label_override_${entry.key}',
                          ),
                        ),
                    ],
                    onOpen: (key) async => opened.add(key),
                    onRefresh: () async {},
                  ),
                ),
              ),
            );
            await tester.pump();
            if (language == 'en') {
              for (final key in saved.keys.where(
                (key) => key != 'english_custom',
              )) {
                // Compact English cards may insert a semantic line break before
                // parentheses. Verify the full wording independently of wrapping.
                final expected = english[key]!.replaceAll(RegExp(r'\s+'), ' ');
                expect(find.byWidgetPredicate((widget) => widget is Text &&
                    widget.data?.replaceAll(RegExp(r'\s+'), ' ') == expected), findsOneWidget);
                expect(find.text(saved[key]!), findsNothing);
              }
              expect(find.text(saved['english_custom']!), findsOneWidget);
            } else {
              for (final value in saved.values) {
                expect(find.text(value), findsOneWidget);
              }
            }
            expect(tester.takeException(), isNull);
            expect(
              jsonEncode({
                for (final key in preferences.getKeys())
                  key: preferences.get(key),
              }),
              before,
              reason: 'Rendering must never rewrite saved custom names.',
            );
          }
          await tester.tap(find.text(saved['company_profile']!));
          await tester.pump();
          expect(opened, ['company_profile']);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

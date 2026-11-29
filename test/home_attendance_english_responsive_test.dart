import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/attendance/attendance_verification_repository.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/features/home/home_attention_repository.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('HomeQaFont');
    font.addFont(rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'));
    await font.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );
  const modes = ['none', 'gps_auto', 'location_photo', 'photo'];
  const permissions = ['unknown', 'denied', 'notDetermined', 'authorized'];
  for (final language in ['ja', 'en']) {
    for (final width in [320.0, 390.0, 1440.0]) {
      for (final scale in [1.0, 1.6]) {
        for (final role in ['worker', 'owner']) {
          for (final phase in HomeAttendancePhase.values) {
            testWidgets('$language $role home $phase width $width scale $scale', (
              tester,
            ) async {
              tester.view.physicalSize = Size(width, 2600);
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);
              SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
                language,
              );
              final messenger = TestDefaultBinaryMessengerBinding
                  .instance
                  .defaultBinaryMessenger;
              messenger.setMockMethodCallHandler(
                const MethodChannel('sko.notification_settings'),
                (call) async => permissions[phase.index],
              );
              addTearDown(
                () => messenger.setMockMethodCallHandler(
                  const MethodChannel('sko.notification_settings'),
                  null,
                ),
              );
              final opened = <String>[];
              await tester.pumpWidget(
                MaterialApp(
                  theme: ThemeData(fontFamily: 'HomeQaFont'),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                  home: Scaffold(
                    body: FriendlyHomeContent(
                      identity: HomeIdentity(
                        role: role,
                        companyName: 'Synthetic company',
                        displayName: 'Synthetic employee',
                      ),
                      requiredDocumentAttention: RequiredDocumentAttention(
                        missingCount: phase == HomeAttendancePhase.working
                            ? 1
                            : 0,
                        missingNames: phase == HomeAttendancePhase.working
                            ? const ['Synthetic document']
                            : const [],
                        needsLicense: false,
                        needsQualification: false,
                        documentEvidenceUnavailable:
                            phase == HomeAttendancePhase.unknown,
                        unknownDocumentNames:
                            phase == HomeAttendancePhase.finished
                            ? const ['Synthetic evidence']
                            : const [],
                        notificationPreviews:
                            phase == HomeAttendancePhase.working
                            ? const ['Synthetic notification']
                            : const [],
                      ),
                      moduleEnabled: (_) => true,
                      visibleHomeKeys: const {
                        'attendance_verify',
                        'attendance_today',
                      },
                      attendanceStatus: HomeAttendanceStatus(
                        phase: phase,
                        verificationMode: modes[phase.index],
                        gpsWeekdays: const [1, 3, 5],
                        gpsTime: '08:00',
                      ),
                      attendanceUpdateCount: 12,
                      showWeatherForecast: false,
                      weatherCard: const Text('WEATHER_SHOULD_NOT_APPEAR'),
                      showTrafficGuidance: false,
                      onOpen: (key) async => opened.add(key),
                      onRefresh: () async {},
                    ),
                  ),
                ),
              );
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 100));
              expect(tester.takeException(), isNull);
              expect(find.text('WEATHER_SHOULD_NOT_APPEAR'), findsNothing);
              final title = find.byKey(
                const ValueKey('today-attendance-heading'),
              );
              expect(title, findsOneWidget);
              // A flexible title must keep meaningful width, not wrap each
              // character beside a long notification-permission button.
              expect(tester.getSize(title).width, greaterThan(140));
              expect(tester.getSize(title).height, lessThan(125));
              if (language == 'en') {
                final japanese = RegExp(r'[\u3040-\u30ff\u3400-\u9fff]');
                final untranslated = tester
                    .widgetList<Text>(find.byType(Text))
                    .map(
                      (text) => text.data ?? text.textSpan?.toPlainText() ?? '',
                    )
                    .where(japanese.hasMatch)
                    .toList();
                expect(
                  untranslated,
                  isEmpty,
                  reason:
                      'Fixed home UI must be English; fixture names contain no Japanese.',
                );
                expect(
                  find.text(
                    SkoLanguageController.tr(
                      HomeAttendanceStatus(phase: phase).phaseLabel,
                    ),
                  ),
                  findsOneWidget,
                );
              }
              final action = find.text(SkoLanguageController.tr('出勤状況を確認'));
              await tester.ensureVisible(action);
              await tester.tap(action);
              await tester.pump();
              expect(opened, ['attendance_today']);
              expect(tester.takeException(), isNull);
            });
          }
        }
      }
    }
  }
}

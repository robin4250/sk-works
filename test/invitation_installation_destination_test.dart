import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/auth/invitation_installation_destination.dart';
import 'package:sk_works/features/auth/employee_onboarding_pages.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  const invite = '00000000-0000-4000-8000-000000000055';
  Uri link([String? query, String id = invite]) => Uri.parse(
    'https://app.skojapan.com/${query == null ? '' : '?$query'}#/?guide_invite=$id',
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );

  test(
    'selected device survives refresh but cannot leak to another invitation',
    () async {
      for (final destination in InvitationInstallationDestination.values) {
        expect(
          await InvitationInstallationDestination.load(
            link('device=${destination.name}'),
          ),
          destination,
        );
        expect(
          await InvitationInstallationDestination.load(link()),
          destination,
        );
        expect(
          await InvitationInstallationDestination.load(
            link(null, '00000000-0000-4000-8000-000000000056'),
          ),
          isNull,
        );
      }
    },
  );
  test(
    'malformed choices clear stale device and no unknown URL is accepted',
    () async {
      for (final query in [
        'device=evil',
        'device=apple&device=web',
        'device=https://example.invalid',
      ]) {
        await InvitationInstallationDestination.load(link('device=apple'));
        expect(
          await InvitationInstallationDestination.load(link(query)),
          isNull,
        );
        expect(await InvitationInstallationDestination.load(link()), isNull);
      }
      expect(
        await InvitationInstallationDestination.load(
          Uri.parse('https://app.skojapan.com/?device=apple'),
        ),
        isNull,
      );
      expect(
        InvitationInstallationDestination.apple.url.toString(),
        'https://testflight.apple.com/join/1rNHSpdC',
      );
      expect(
        InvitationInstallationDestination.android.url.toString(),
        'https://play.google.com/apps/internaltest/4700107848298222406',
      );
      expect(
        InvitationInstallationDestination.web.url.toString(),
        'https://app.skojapan.com/',
      );
    },
  );
  for (final language in ['ja', 'en']) {
    for (final destination in InvitationInstallationDestination.values) {
      testWidgets(
        '$language pending page shows only the selected ${destination.name} installation link',
        (tester) async {
          SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
            language,
          );
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              home: EmployeeApprovalWaitingPage(
                name: 'Synthetic',
                installationDestination: destination,
                onRefresh: () {},
                onSignOut: () async {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('invitation-installation-link')),
            findsOneWidget,
          );
          expect(
            find.text(SkoLanguageController.tr(destination.label)),
            findsOneWidget,
          );
          for (final other in InvitationInstallationDestination.values.where(
            (d) => d != destination,
          )) {
            expect(
              find.text(SkoLanguageController.tr(other.label)),
              findsNothing,
            );
          }
          expect(
            find.text(SkoLanguageController.tr('登録申請を送りました。承認をお待ちください。')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

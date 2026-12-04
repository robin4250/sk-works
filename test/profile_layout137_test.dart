import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/profile/profile_content_layout137.dart';
import 'package:sk_works/features/profile/personal_details_page.dart';
import 'personal_details_page_test.dart' show Gateway;

void main() {
  for (final width in [320.0, 768.0, 1440.0]) {
    testWidgets(
      'profile at $width remains readable and editable with large text',
      (t) async {
        await t.binding.setSurfaceSize(Size(width, 900));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final controller = TextEditingController(text: 'Test user');
        addTearDown(controller.dispose);
        final gateway = Gateway();
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Scaffold(
              body: ProfileContentLayout137(
                children: [
                  const Center(
                    child: CircleAvatar(radius: 58, child: Icon(Icons.person)),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    key: const ValueKey('account-card'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        key: const ValueKey('account-name'),
                        controller: controller,
                        decoration: const InputDecoration(
                          labelText: '氏名 / Name',
                          helperText:
                              'プロフィールから変更できます。 Profile details can be updated here.',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: PersonalDetailsPage(
                        embedded: true,
                        gateway: gateway,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final card = t.getRect(find.byKey(const ValueKey('account-card')));
        expect(card.width, lessThanOrEqualTo(720));
        expect(card.left, greaterThanOrEqualTo(16));
        expect(card.right, lessThanOrEqualTo(width - 16));
        await t.enterText(
          find.byKey(const ValueKey('account-name')),
          'Updated user',
        );
        await t.ensureVisible(find.byKey(const Key('personal-birth-date')));
        await t.enterText(
          find.byKey(const Key('personal-birth-date')),
          '1990-01-02',
        );
        await t.pumpAndSettle();
        expect(controller.text, 'Updated user');
        expect(gateway.writes, 0);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}

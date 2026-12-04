import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/own_document_registration_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

class _Gateway implements OwnDocumentRegistrationGateway {
  int saves = 0;
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll() async => {
    'workers': [
      {'id': 'worker', 'name': 'Employee'},
    ],
    'statuses': [],
    'requirements': [
      for (var i = 0; i < 15; i++)
        {
          'id': 'document-$i',
          'name': 'Own document $i',
          'scope': 'internal',
          'is_active': true,
        },
    ],
  };
  @override
  Future<void> saveOwnDocument({
    required String requirementId,
    DateTime? expiresAt,
    required String notes,
    Uint8List? attachmentBytes,
    String? originalFilename,
    bool requireEmptyAttachment = false,
  }) async {
    saves++;
  }
}

void main() {
  for (final language in ['ja', 'en']) {
    testWidgets(
      '$language guide and search scroll away while last document remains reachable',
      (t) async {
        final before = SkoLanguageController.pack.value;
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        addTearDown(() => SkoLanguageController.pack.value = before);
        await t.binding.setSurfaceSize(const Size(320, 568));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final gateway = _Gateway();
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.3)),
              child: child!,
            ),
            home: OwnDocumentRegistrationPage(gateway: gateway),
          ),
        );
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.text('Own document 14'),
          300,
          scrollable: find
              .descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(Scrollable),
              )
              .first,
          maxScrolls: 100,
        );
        await t.pumpAndSettle();
        expect(find.text('Own document 14').hitTestable(), findsOneWidget);
        expect(find.byType(TextField).hitTestable(), findsNothing);
        expect(
          find.byKey(const ValueKey('own-document-guide113')).hitTestable(),
          findsNothing,
        );
        expect(gateway.saves, 0);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}

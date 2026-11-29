import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/data/document_thumbnail109.dart';
import 'package:sk_works/features/shared/resource_registration_card.dart';

final image = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a6AAAAABJRU5ErkJggg==',
);
void main() {
  test('visible reads have bounded concurrency even during a burst', () async {
    var active = 0, peak = 0;
    final gates = List.generate(5, (_) => Completer<void>());
    final reads = List.generate(
      5,
      (i) => ThumbnailReadQueue109.run(() async {
        active++;
        if (active > peak) peak = active;
        await gates[i].future;
        active--;
        return i;
      }),
    );
    await Future<void>.delayed(Duration.zero);
    expect(active, 2);
    for (final gate in gates) {
      gate.complete();
      await Future<void>.delayed(Duration.zero);
    }
    expect(await Future.wait(reads), [0, 1, 2, 3, 4]);
    expect(peak, 2);
  });

  testWidgets(
    'offscreen photo reads nothing, visible photo loads only small image, rebuild does not repeat it',
    (tester) async {
      var small = 0, original = 0;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final attachment = ResourceAttachment(
        label: 'front',
        path: 'c/w/a.jpg',
        loadThumbnail: () async {
          small++;
          return image;
        },
        loadBytes: () async {
          original++;
          return image;
        },
      );
      Widget host() => MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: scroll,
            children: [
              const SizedBox(height: 1000),
              ResourceAttachmentThumbnail(attachment: attachment),
            ],
          ),
        ),
      );
      await tester.pumpWidget(host());
      await tester.pumpAndSettle();
      expect(small, 0);
      expect(original, 0);
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(small, 1);
      expect(original, 0);
      await tester.pumpWidget(host());
      await tester.pumpAndSettle();
      expect(small, 1);
      expect(original, 0);
    },
  );

  testWidgets('PDF card never fetches original for a thumbnail', (
    tester,
  ) async {
    var small = 0, original = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResourceAttachmentThumbnail(
            attachment: ResourceAttachment(
              label: 'PDF',
              path: 'c/w/a.pdf',
              loadThumbnail: () async {
                small++;
                return image;
              },
              loadBytes: () async {
                original++;
                return Uint8List(0);
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(small, 0);
    expect(original, 0);
    expect(find.byIcon(Icons.picture_as_pdf_outlined), findsOneWidget);
  });
}

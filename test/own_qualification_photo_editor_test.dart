import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/worker_document_photo_editor.dart';
import 'package:sk_works/features/people/worker_document_photos.dart';

void main() {
  testWidgets('upload stop keeps retained PDF reorder and removal editable', (
    tester,
  ) async {
    List<WorkerDocumentPhoto>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await editWorkerDocumentPhotos(
                  context,
                  paths: ['front.pdf', 'back.pdf'],
                  signedUrl: (_) async => 'unused',
                  allowNewPhotos: false,
                  uploadNotice: '新規送信停止・保存済み編集可能',
                );
              },
              child: const Text('編集'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('編集'));
    await tester.pumpAndSettle();
    for (final button in tester.widgetList<OutlinedButton>(
      find.byType(OutlinedButton),
    )) {
      expect(button.onPressed, isNull);
    }
    for (final button in tester.widgetList<IconButton>(
      find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == '差し替え',
      ),
    )) {
      expect(button.onPressed, isNull);
    }
    await tester.tap(find.byTooltip('前へ').last);
    await tester.pump();
    await tester.tap(find.byTooltip('写真を一覧から削除').last);
    await tester.pump();
    await tester.tap(find.text('写真を確定'));
    await tester.pumpAndSettle();
    expect(result!.map((photo) => photo.path), ['back.pdf']);
  });

  testWidgets(
    'normal photo editor and preview stay inside the private navigator and back cancels',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final nested = GlobalKey<NavigatorState>();
      final outer = GlobalKey<NavigatorState>();
      final bytes = Uint8List.fromList(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
      );
      final original = [WorkerDocumentPhoto.pending(bytes, 'front.png')];
      List<WorkerDocumentPhoto>? result;
      var completed = false, signedReads = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: outer,
          home: Scaffold(
            body: Navigator(
              key: nested,
              onGenerateRoute: (_) => MaterialPageRoute(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () async {
                      result = await editWorkerDocumentPhotos(
                        context,
                        paths: const [],
                        initialPhotos: original,
                        useRootNavigator: false,
                        signedUrl: (_) async {
                          signedReads++;
                          return 'unused';
                        },
                      );
                      completed = true;
                    },
                    child: const Text('Private editor'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Private editor'));
      await tester.pumpAndSettle();
      expect(outer.currentState!.canPop(), isFalse);
      expect(nested.currentState!.canPop(), isTrue);
      expect(find.text('登録写真 1枚'), findsOneWidget);
      await tester.runAsync(
        () => precacheImage(
          MemoryImage(bytes),
          tester.element(find.byType(Image).first),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .ancestor(
              of: find.byType(Image).first,
              matching: find.byType(InkWell),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('写真のプレビュー'), findsOneWidget);
      expect(outer.currentState!.canPop(), isFalse);
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      expect(find.text('登録写真 1枚'), findsOneWidget);
      expect(completed, isFalse);
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
      expect(result, isNull);
      expect(nested.currentState!.canPop(), isFalse);
      expect(signedReads, 0);
      expect(original.single.bytes, bytes);
      expect(tester.takeException(), isNull);
    },
  );
}

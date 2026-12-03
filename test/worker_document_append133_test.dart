import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/worker_document_photos.dart';
import 'package:sk_works/features/people/worker_document_photo_editor.dart';

void main() {
  const old = ['company/worker/front.jpg', 'company/worker/back.jpg'];
  final retained = old.map(WorkerDocumentPhoto.saved).toList();
  final added = WorkerDocumentPhoto.pending(Uint8List.fromList([1]), 'extra.jpg');
  test('employee additions preserve existing evidence and its order', () {
    expect(() => requireWorkerDocumentAppendOnly(old, [...retained, added]), returnsNormally);
    for (final invalid in <List<WorkerDocumentPhoto>>[
      [retained.first, added], [retained.last, retained.first, added],
      [...retained, const WorkerDocumentPhoto.saved('another/worker.jpg')],
      [...retained, ...List.filled(19, added)],
    ]) {
      expect(() => requireWorkerDocumentAppendOnly(old, invalid), throwsStateError);
    }
  });
  testWidgets('append editor locks existing evidence but permits removing an unsaved addition', (t) async {
    await t.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () => editWorkerDocumentPhotos(context,
        paths: old, initialPhotos: [...retained, added], appendOnly: true,
        thumbnail: (_) async => throw StateError('synthetic preview unavailable')),
        child: const Text('Open'))))));
    await t.tap(find.text('Open')); await t.pumpAndSettle();
    final removes = find.widgetWithIcon(IconButton, Icons.delete_outline);
    expect(removes, findsNWidgets(3));
    expect(t.widget<IconButton>(removes.at(0)).onPressed, isNull);
    expect(t.widget<IconButton>(removes.at(1)).onPressed, isNull);
    expect(t.widget<IconButton>(removes.at(2)).onPressed, isNotNull);
    for (final button in t.widgetList<IconButton>(find.widgetWithIcon(IconButton, Icons.edit_outlined))) {
      expect(button.onPressed, isNull);
    }
    expect(t.takeException(), isNull);
  });
}

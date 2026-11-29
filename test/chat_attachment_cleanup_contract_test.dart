import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

void main() {
  test('chat attachment upload keeps metadata available for cleanup', () {
    final source =
        source_match.normalizedCode(File('lib/features/chat/chat_cloud_repository.dart').readAsStringSync());

    final metadataIndex = source.indexOf("from('chat_attachments').insert");
    final uploadIndex =
        source.indexOf('storage.from(_attachmentBucket).uploadBinary');
    final catchIndex = source.indexOf('}catch(_)', uploadIndex);
    final removeIndex =
        source.indexOf('storage.from(_attachmentBucket).remove', catchIndex);
    final deleteIndex =
        source.indexOf("from('chat_attachments').delete()", catchIndex);
    final messageDeleteIndex =
        source.indexOf("from('chat_messages').delete()", deleteIndex);

    expect(metadataIndex, greaterThanOrEqualTo(0));
    expect(uploadIndex, greaterThan(metadataIndex));
    expect(catchIndex, greaterThan(uploadIndex));
    expect(removeIndex, greaterThan(catchIndex));
    expect(deleteIndex, greaterThan(removeIndex));
    expect(messageDeleteIndex, greaterThan(deleteIndex));
  });
}

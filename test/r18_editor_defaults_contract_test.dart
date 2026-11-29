import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults stay in initial load and saved presence protects reopened payload', () {
    final source=File('lib/features/shared/trade_document_attachment_editor_page.dart').readAsStringSync();
    final load=source.substring(source.indexOf('Future<void> _load()'),RegExp(r'@override\s+void dispose').firstMatch(source)!.start);
    expect(load,source_match.code('hasSavedAttachment: saved is Map'));
    expect(load,source_match.code("if (saved is! Map && widget.subjectKind == 'invoice')"));
    expect(load.indexOf("_payload.remove('issue_date')"),lessThan(load.indexOf('r18InitialValues')));
    expect(load.indexOf('r18InitialValues'),lessThan(load.indexOf('widget.initialInput?.apply')));
    expect(load,source_match.code("sourceDefaults: Map<String, dynamic>.from(data['defaults'] as Map)"));
    expect(load,isNot(source_match.code('_repo!.save')));
    expect(load,isNot(source_match.code('_repo.save')));
    final save=source.substring(source.indexOf('Future<void> _save()'),RegExp(r'@override\s+Widget build').firstMatch(source)!.start);
    expect(save,isNot(source_match.code('r18InitialValues')));
    expect(source,source_match.code('before the explicit save'));
  });
}

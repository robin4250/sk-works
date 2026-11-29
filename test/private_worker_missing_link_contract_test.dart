import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('private worker views fail closed when current worker link is absent', () {
    for (final path in [
      'lib/features/qualifications/qualification_certificate_repository.dart',
      'lib/features/qualifications/qualification_cloud_repository.dart',
    ]) {
      final source = File(path).readAsStringSync();
      final load = source.substring(source.indexOf('Future<Map<String, dynamic>> loadAll()'), source.length);
      expect(load, source_match.code('await scope.ownWorker()'), reason: path);
      expect(source, source_match.code('QualificationDocumentReadScope.capture(_client)'), reason: path);
    }
    final scope = File('lib/features/qualifications/qualification_document_read_scope.dart').readAsStringSync();
    expect(scope, source_match.code(".eq('company_id', companyId).eq('user_id', actor)"));
    expect(scope, source_match.code('.limit(2)'));
    expect(scope, isNot(source_match.code(".inFilter('status'")));
    expect(scope, source_match.code("!const ['active', 'inactive'].contains(rows.single['status'])"));
    expect(scope, source_match.code('rows.length != 1'));
    expect(scope, source_match.code("rows.single['user_id'] != actor"));
    expect(scope, isNot(source_match.code("rpc('ensure_current_user_worker')")));
    final workerDocs = File('lib/features/people/worker_document_repository.dart')
        .readAsStringSync();
    final loadStart = workerDocs.indexOf('>>>> loadAll(');
    final loadEnd = workerDocs.indexOf('>>>> loadOwnDocuments()', loadStart);
    expect(loadStart, greaterThanOrEqualTo(0));
    expect(loadEnd, greaterThan(loadStart));
    final load = workerDocs.substring(loadStart, loadEnd);
    expect(load, isNot(source_match.code("rpc('ensure_current_user_worker')")));
    expect(load, source_match.code(".eq('company_id', companyId).eq('user_id', actor!)"));
    expect(load, source_match.code(".inFilter('status', ['active', 'inactive']).limit(2)"));
    expect(load, source_match.code('rows.length != 1'));
    expect(load, source_match.code("rows.single['user_id'] != actor"));
    expect(load, source_match.code("throw StateError('本人の保存済み書類を確認できません。')"));
  });
}

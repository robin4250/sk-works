import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('worker private documents are scoped to self or people managers', () {
    final workerDocs =
        File('lib/features/people/worker_document_repository.dart')
            .readAsStringSync();
    final qualifications =
        File('lib/features/qualifications/qualification_certificate_repository.dart')
            .readAsStringSync();
    final qualificationCloud =
        File('lib/features/qualifications/qualification_cloud_repository.dart')
            .readAsStringSync();
    final page =
        File('lib/features/qualifications/qualification_certificate_page.dart')
            .readAsStringSync();

    expect(workerDocs, source_match.code("value.role == 'manager'"));
    expect(workerDocs, source_match.code("rpc('ensure_current_user_worker')"));
    final loadStart = workerDocs.indexOf('>>>> loadAll(');
    final loadEnd = workerDocs.indexOf('>>>> loadOwnDocuments()', loadStart);
    expect(loadStart, greaterThanOrEqualTo(0));
    expect(loadEnd, greaterThan(loadStart));
    final documentRead = workerDocs.substring(loadStart, loadEnd);
    expect(documentRead, source_match.code("if (!canManage) { statusesQuery = statusesQuery.eq('worker_id', ownWorkerId!); }"));
    expect(documentRead, source_match.code("row['company_id'] != companyId || row['worker_id'] != ownWorkerId"));
    expect(documentRead, source_match.code(".eq('company_id', companyId).eq('status', 'active')"));
    expect(documentRead, isNot(source_match.code("rpc('ensure_current_user_worker')")));

    expect(qualifications, source_match.code("permissions['can_manage_people'] == true"));
    expect(qualifications, isNot(source_match.code("rpc('ensure_current_user_worker')")));
    expect(
      qualifications,
      source_match.code("query.eq('worker_id', ownWorkerId!)"),
    );
    expect(qualificationCloud, source_match.code("value.role == 'manager'"));
    expect(
      qualificationCloud,
      source_match.code("query.eq('worker_id', ownWorkerId!)"),
    );
    expect(page, source_match.code('if (_canManage)'));
    expect(page, source_match.code('資格証写真はまだ登録されていません。'));
  });
}

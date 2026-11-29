import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/approvals/approval_inbox_repository.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'scoped_required_document_attention_test.dart' as base;

class _Fixture extends base.Fixture {
  final firstRead = Completer<void>(), releaseFirst = Completer<void>();
  int memberships = 0;
  @override
  Future<http.Response> respond(http.Request request) async {
    if (request.url.path == '/rest/v1/company_members') {
      memberships++;
      if (memberships == 1) {
        firstRead.complete();
        await releaseFirst.future;
      }
    }
    return super.respond(request);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'concurrent badges share one guarded read; later refresh performs a fresh read',
    () async {
      final f = _Fixture()
        ..members = [
          {'company_id': base.company, 'role': 'employee'},
        ];
      addTearDown(f.client.dispose);
      await f.login(base.sidA);
      const identity = HomeIdentity(
        role: 'employee',
        companyName: 'synthetic',
        displayName: 'synthetic',
        companyId: base.company,
      );
      final first = ApprovalInboxRepository(f.client).load(identity);
      await f.firstRead.future;
      final second = ApprovalInboxRepository(f.client).load(identity);
      expect(second, same(first));
      expect(f.memberships, 1);
      f.releaseFirst.complete();
      final results = await Future.wait([first, second]);
      expect(results.first.complete, isTrue);
      final prior = f.memberships;
      await ApprovalInboxRepository(f.client).load(identity);
      expect(f.memberships, greaterThan(prior));
    },
  );
}

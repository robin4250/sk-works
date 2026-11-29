import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/notifications/attention_center_item.dart';
import 'package:sk_works/features/home/home_attention_repository.dart';

void main() {
  test(
    'home attention counts paid leave approvals only for authorized approvers',
    () {
      final repository = File(
        'lib/features/home/home_attention_repository.dart',
      ).readAsStringSync();
      final content = File(
        'lib/features/home/friendly_home_content.dart',
      ).readAsStringSync();

      final center = File(
        'lib/features/notifications/attention_center_repository.dart',
      ).readAsStringSync();
      expect(repository, source_match.code('AttentionCenterRepository'));
      expect(
        repository,
        source_match.code(
          'await _repository.load(companyId: companyId, currentCompany: currentCompany)',
        ),
      );
      expect(center, source_match.code('pending_paid_leave_request_batches'));
      expect(center, source_match.code("readSource('paid_leave'"));
      expect(repository, source_match.code('paidLeaveApprovalCount'));
      expect(repository, source_match.code('unresolvedCount'));
      expect(
        repository,
        source_match.code(
          "item.needsAction && (includeRequiredDocuments || item.source != 'required_document')",
        ),
      );
      expect(
        repository,
        source_match.code(
          "paidLeaveApprovalCount: pending.where((item) => item.source == 'paid_leave').length",
        ),
      );
      expect(
        repository,
        source_match.code('unresolvedCountOverride: pending.length'),
      );
      expect(content, source_match.code("widget.onOpen('notifications')"));
      expect(content, isNot(source_match.code("? 'approvals'")));
      expect(content, source_match.code('attention.unresolvedCount'));
    },
  );
  test(
    'only actionable pending tasks contribute; informational and hidden tasks do not',
    () {
      final snapshot = AttentionCenterSnapshot(const [
        AttentionCenterItem(
          id: 'allowed',
          source: 'paid_leave',
          title: 'Allowed',
          state: AttentionCenterState.pending,
        ),
        AttentionCenterItem(
          id: 'hidden',
          source: 'paid_leave',
          title: 'No access',
          state: AttentionCenterState.pending,
          actionable: false,
        ),
        AttentionCenterItem(
          id: 'info',
          source: 'paid_leave',
          title: 'Information',
          state: AttentionCenterState.information,
        ),
        AttentionCenterItem(
          id: 'done',
          source: 'paid_leave',
          title: 'Done',
          state: AttentionCenterState.completed,
        ),
        AttentionCenterItem(
          id: 'doc',
          source: 'required_document',
          title: 'Document',
          state: AttentionCenterState.pending,
        ),
      ], now: DateTime(2026, 10));
      expect(snapshot.unresolvedCount, 2);
      expect(
        snapshot.items
            .where((item) => item.source == 'paid_leave' && item.needsAction)
            .map((item) => item.id),
        ['allowed'],
      );
      const projected = RequiredDocumentAttention(
        missingCount: 0,
        missingNames: [],
        needsLicense: false,
        needsQualification: false,
        paidLeaveApprovalCount: 1,
        unresolvedCountOverride: 1,
      );
      expect(projected.unresolvedCount, 1);
      expect(projected.paidLeaveApprovalCount, 1);
      expect(projected.hasMissing, isTrue);
    },
  );
}

/// Server-owned registration state. This model never grants company access;
/// membership and record permissions remain enforced by server policies.
class InvitationRegistrationState131 {
  const InvitationRegistrationState131({
    required this.status,
    required this.hasExistingAccess,
    this.kind,
    this.requestId,
    this.recipientName,
    this.reviewState,
  });
  final String status;
  final bool hasExistingAccess;
  final String? kind, requestId, recipientName, reviewState;
  bool get awaitingApproval => status == 'approval_pending';
  bool get mustWait => awaitingApproval && !hasExistingAccess;
  factory InvitationRegistrationState131.fromJson(Object? raw) {
    if (raw is! Map ||
        !const {
          'none',
          'approved',
          'approval_pending',
        }.contains(raw['status']) ||
        raw['has_existing_access'] is! bool) {
      throw const FormatException(
        'Registration approval state is unavailable.',
      );
    }
    final status = raw['status'] as String;
    final kind = raw['kind'];
    final id = raw['request_id'];
    final name = raw['recipient_name'];
    final reviewState = raw['state'];
    if (reviewState != null && reviewState is! String) {
      throw const FormatException('Registration review state is invalid.');
    }
    if (status != 'none' &&
        (!const {'employee', 'viewer', 'sko', 'trade'}.contains(kind) ||
            id is! String ||
            !RegExp(
              r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
            ).hasMatch(id))) {
      throw const FormatException('Registration approval state is invalid.');
    }
    if (name != null && name is! String) {
      throw const FormatException(
        'Registration approval recipient is invalid.',
      );
    }
    return InvitationRegistrationState131(
      status: status,
      hasExistingAccess: raw['has_existing_access'] as bool,
      kind: kind is String ? kind : null,
      requestId: id is String ? id : null,
      recipientName: name as String?,
      reviewState: reviewState as String?,
    );
  }
}

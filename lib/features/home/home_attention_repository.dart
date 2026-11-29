import '../notifications/attention_center_repository.dart';
import '../notifications/attention_center_item.dart';

class RequiredDocumentAttention {
  const RequiredDocumentAttention({
    required this.missingCount,
    required this.missingNames,
    required this.needsLicense,
    required this.needsQualification,
    this.paidLeaveApprovalCount = 0,
    this.generationIssueCount = 0,
    this.generationIssueMessages = const [],
    this.unresolvedCountOverride,
    this.notificationPreviews = const [],
    this.notificationPreviewItems = const [],
    this.unknownDocumentNames = const [],
    this.documentEvidenceUnavailable = false,
  });

  final int missingCount;
  final List<String> missingNames;
  final bool needsLicense;
  final bool needsQualification;
  final int paidLeaveApprovalCount;
  final int generationIssueCount;
  final List<String> generationIssueMessages;

  final int? unresolvedCountOverride;
  final List<String> notificationPreviews;
  final List<AttentionCenterItem> notificationPreviewItems;
  final List<String> unknownDocumentNames;
  final bool documentEvidenceUnavailable;
  bool get hasUnknownDocumentEvidence =>
      documentEvidenceUnavailable || unknownDocumentNames.isNotEmpty;

  int get unresolvedCount =>
      unresolvedCountOverride ??
      (missingCount + paidLeaveApprovalCount + generationIssueCount);
  bool get hasMissing => unresolvedCount > 0;
}

class HomeAttentionRepository {
  HomeAttentionRepository._(this._repository);

  final AttentionCenterRepository _repository;

  static HomeAttentionRepository? maybeCreate() {
    final repository = AttentionCenterRepository.maybeCreate();
    return repository == null ? null : HomeAttentionRepository._(repository);
  }

  Future<RequiredDocumentAttention> loadRequiredDocumentAttention({
    required String companyId,
    String? Function()? currentCompany,
    bool includeRequiredDocuments = true,
  }) async {
    final data = await _repository.load(
      companyId: companyId,
      currentCompany: currentCompany,
    );
    final pending = data.snapshot.items.where(
      (item) =>
          item.needsAction &&
          (includeRequiredDocuments || item.source != 'required_document'),
    );
    final documents = pending.where(
      (item) => item.source == 'required_document',
    );
    final generation = pending.where(
      (item) => item.source == 'generation_setting',
    );
    return RequiredDocumentAttention(
      unknownDocumentNames: includeRequiredDocuments
          ? data.snapshot.items
                .where(
                  (item) =>
                      item.source == 'required_document' &&
                      item.state == AttentionCenterState.unknown,
                )
                .map((item) => item.title)
                .toList()
          : const [],
      documentEvidenceUnavailable:
          includeRequiredDocuments &&
          data.unavailableSources.contains('required_documents'),
      notificationPreviews: pending
          .map(
            (item) => item.body.trim().isEmpty
                ? item.title
                : '${item.title}：${item.body}',
          )
          .toList(),
      notificationPreviewItems: pending.toList(growable: false),
      missingCount: documents.length,
      missingNames: documents.map((item) => item.title).toList(),
      needsLicense: false,
      needsQualification: false,
      paidLeaveApprovalCount: pending
          .where((item) => item.source == 'paid_leave')
          .length,
      generationIssueCount: generation.length,
      generationIssueMessages: generation.map((item) => item.body).toList(),
      unresolvedCountOverride: pending.length,
    );
  }
}

import '../tutorial/tutorial_evidence_repository.dart';
import '../tutorial/tutorial_workspace.dart';

/// Minimal target-scoped evidence from the same initial-preparation guide.
/// This class never accepts a client checkbox or a terminal preference as proof.
class RegistrationInitialSetup {
  RegistrationInitialSetup._({
    required this.applicable,
    required this.role,
    required this.unknownReason,
    required this.workspace,
  });
  final bool? applicable;
  final String? role;
  final String unknownReason;
  final TutorialWorkspace? workspace;
  bool get isNotApplicable => applicable == false && role == 'viewer';
  bool get isComplete =>
      isNotApplicable ||
      (applicable == true &&
          unknownReason.isEmpty &&
          workspace?.canCompleteInitial == true);
  String? get nextActionKey {
    final w = workspace;
    if (w == null) return null;
    return w.tasksById[w.nextTaskId]?.actionKey;
  }

  factory RegistrationInitialSetup.fromJson(Object? raw) {
    Never invalid() =>
        throw const FormatException('Initial-preparation evidence is invalid.');
    if (raw is! Map ||
        raw['guide_contract_version'] != 1 ||
        (raw['applicable'] != null && raw['applicable'] is! bool) ||
        raw['tasks'] is! List ||
        (raw['unknown_reason'] != null && raw['unknown_reason'] is! String) ||
        (raw['role'] != null && raw['role'] is! String)) {
      invalid();
    }
    final role = raw['role'] as String?;
    final applicable = raw['applicable'] as bool?;
    final reason = raw['unknown_reason']?.toString() ?? '';
    if (role != null &&
        !{
          'owner',
          'admin',
          'manager',
          'employee',
          'worker',
          'member',
          'viewer',
        }.contains(role)) {
      invalid();
    }
    if (applicable == false &&
        (role != 'viewer' || (raw['tasks'] as List).isNotEmpty)) {
      invalid();
    }
    final tasks = <TutorialEvidenceTask>[];
    final taskIds = <String>{};
    const actions = {
      'profile',
      'document_register',
      'document_settings',
      'qualification_register',
      'company_documents',
      'documents',
      'trade_companies',
      'subcontractors',
      'site_register',
      'payroll_settings',
      'payment_certificate_settings',
    };
    for (final item in raw['tasks'] as List) {
      if (item is! Map ||
          item['key'] is! String ||
          (item['key'] as String).isEmpty ||
          !taskIds.add(item['key'] as String) ||
          item['action_key'] is! String ||
          !actions.contains(item['action_key']) ||
          item['required_for_completion'] is! bool ||
          item['checkpoints'] is! List) {
        invalid();
      }
      final checkpoints = <TutorialEvidenceCheckpoint>[];
      final ids = <String>{};
      for (final checkpoint in item['checkpoints'] as List) {
        if (checkpoint is! Map ||
            checkpoint['key'] is! String ||
            (checkpoint['key'] as String).isEmpty ||
            !ids.add(checkpoint['key'] as String) ||
            (checkpoint['label'] != null && checkpoint['label'] is! String) ||
            (checkpoint['status_label'] != null &&
                checkpoint['status_label'] is! String) ||
            (checkpoint['evidence_key'] != null &&
                checkpoint['evidence_key'] is! String)) {
          invalid();
        }
        final state = switch (checkpoint['state']) {
          'saved' => TutorialEvidenceState.saved,
          'missing' => TutorialEvidenceState.missing,
          'unknown' => TutorialEvidenceState.unknown,
          'exempt' ||
          'not_applicable' ||
          'notApplicable' => TutorialEvidenceState.notApplicable,
          _ => throw const FormatException(
            'Unknown initial-preparation evidence state.',
          ),
        };
        final evidence = checkpoint['evidence_key'] as String?;
        if (state == TutorialEvidenceState.saved &&
            (evidence == null || evidence.trim().isEmpty)) {
          invalid();
        }
        checkpoints.add(
          TutorialEvidenceCheckpoint(
            checkpoint['key'] as String,
            state,
            label: checkpoint['label']?.toString() ?? '',
            statusLabel: checkpoint['status_label'] as String?,
            evidenceKey: evidence,
          ),
        );
      }
      tasks.add(
        TutorialEvidenceTask(
          key: item['key'] as String,
          actionKey: item['action_key'] as String,
          requiredForCompletion: item['required_for_completion'] as bool,
          checkpoints: checkpoints,
        ),
      );
    }
    final workspace = TutorialWorkspace.fromSnapshot(
      TutorialEvidenceSnapshot(role: role, tasks: tasks),
    );
    return RegistrationInitialSetup._(
      applicable: applicable,
      role: role,
      unknownReason: reason,
      workspace: workspace,
    );
  }
}

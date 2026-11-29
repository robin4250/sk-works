import 'tutorial_evidence_repository.dart' as source;
import 'tutorial_progress.dart' as model;

enum TutorialGuideAudience { administrator, employee }

typedef TutorialSnapshotLoader =
    Future<source.TutorialEvidenceSnapshot> Function(
      Set<String> availableActionKeys,
    );
typedef TutorialOpenAction = Future<void> Function(String actionKey);

class TutorialWorkspace {
  TutorialWorkspace._(this.snapshot, this.progress, this.tasksById);

  final source.TutorialEvidenceSnapshot snapshot;
  final model.TutorialProgress progress;
  final Map<String, source.TutorialEvidenceTask> tasksById;

  static const titles = <String, String>{
    'personal_profile': '本人情報',
    'personnel_profile': '社員情報',
    'personnel_details_recommended': '社員情報の追加項目',
    'company_profile': '会社情報',
    'company_details_recommended': '会社情報の追加項目',
    'required_documents': '必要書類',
    'company_payroll_policy': '会社の給与方針・確認者',
    'company_document_selection': '会社の必要書類指定',
    'personal_qualifications': '本人の資格',
    'setup_trade_companies': '取引会社',
    'setup_subcontractors': '下請け会社',
    'setup_site_register': '現場',
    'setup_payroll_settings': '個別給与設定',
    'setup_payment_certificate_settings': '支払証明書設定',
  };

  // The actual accessible tasks decide the sections. An administrative role
  // alone does not advertise controls which the account cannot open.
  TutorialGuideAudience audienceFor(String taskId) =>
      taskId == 'company_profile' ||
          taskId == 'company_details_recommended' ||
          taskId == 'company_payroll_policy' ||
          taskId == 'company_document_selection' ||
          taskId.startsWith('setup_')
      ? TutorialGuideAudience.administrator
      : TutorialGuideAudience.employee;

  bool get hasAdministratorTasks => snapshot.tasks.any(
    (task) => audienceFor(task.key) == TutorialGuideAudience.administrator,
  );

  static const instructions = <String, String>{
    'personal_profile': 'ご自身の氏名・住所などを確認して保存します。保存済みの本人情報を、会社から指定された書類の入力に使います。',
    'personnel_profile': '会社に登録するご自身の社員情報を確認します。不足する項目を入力し、本人情報と合わせて保存してください。',
    'company_profile': '会社名を登録します。倉庫の書式と必要書類の指定は、この会社に紐づけて保存します。',
    'company_document_selection':
        '倉庫の書式を選ぶか、新しい書式を倉庫に保存して連携します。会社が設定する欄・本人が入力する欄を確認し、社員に必要な書類の選択内容を確定してください。',
    'required_documents':
        '会社が指定した書類をタップし、自動入力された本人情報と書類の内容を確認して、不足項目を入力します。個人で進める署名は仮サインです。会社のiPadで内容を再確認し、本人がPencilで本サインして保存すると本登録になります。写真を提出する書類は、各書類の案内に従ってください。保証人の署名・身分証は保証人本人が登録します。',
  };

  factory TutorialWorkspace.fromSnapshot(
    source.TutorialEvidenceSnapshot snapshot,
  ) {
    final definitions = <model.TutorialTask>[];
    final evidence = <String, model.TutorialEvidence>{};
    final byId = <String, source.TutorialEvidenceTask>{};
    for (final task in snapshot.tasks) {
      if (byId.containsKey(task.key)) {
        throw StateError('Duplicate tutorial evidence task: ${task.key}');
      }
      byId[task.key] = task;
      final checkpointIds = <String>[];
      for (final checkpoint in task.checkpoints) {
        final id = '${task.key}:${checkpoint.key}';
        if (evidence.containsKey(id)) {
          throw StateError('Duplicate tutorial evidence checkpoint: $id');
        }
        checkpointIds.add(id);
        evidence[id] = switch (checkpoint.state) {
          source.TutorialEvidenceState.saved =>
            checkpoint.evidenceKey?.trim().isNotEmpty == true
                ? model.TutorialEvidence.saved(checkpoint.evidenceKey!)
                : const model.TutorialEvidence.unknown(),
          source.TutorialEvidenceState.missing =>
            const model.TutorialEvidence.missing(),
          source.TutorialEvidenceState.unknown =>
            const model.TutorialEvidence.unknown(),
          source.TutorialEvidenceState.notApplicable =>
            const model.TutorialEvidence.notApplicable(),
        };
      }
      if (checkpointIds.isEmpty) {
        checkpointIds.add('${task.key}:unloaded');
      }
      definitions.add(
        model.TutorialTask(
          id: task.key,
          title: titles[task.key] ?? '準備項目',
          roles: model.TutorialRole.values,
          requirement: task.requiredForCompletion
              ? model.TutorialRequirement.required
              : model.TutorialRequirement.recommended,
          applicability: snapshot.role == null
              ? model.TutorialApplicability.unknown
              : model.TutorialApplicability.applicable,
          checkpointIds: checkpointIds,
          priority:
              task.key == 'personal_profile' || task.key == 'personnel_profile'
              ? model.TutorialPriority.high
              : task.requiredForCompletion
              ? model.TutorialPriority.normal
              : model.TutorialPriority.low,
        ),
      );
    }
    return TutorialWorkspace._(
      snapshot,
      model.TutorialProgress.evaluate(
        tasks: definitions,
        role: model.tutorialRoleFromMembership(snapshot.role ?? ''),
        evidence: evidence,
        now: DateTime.now(),
      ),
      Map.unmodifiable(byId),
    );
  }

  /// A known all-inapplicable required set is complete; an empty registry is not.
  bool get canCompleteInitial =>
      snapshot.role != null &&
      snapshot.tasks.any((task) => task.requiredForCompletion) &&
      progress.required.isKnown &&
      progress.required.missing == 0 &&
      progress.required.externalWaiting == 0;

  String? get nextTaskId {
    for (final task in progress.tasks) {
      if (task.task.requirement == model.TutorialRequirement.required &&
          !task.counts.isComplete &&
          task.counts.total > 0) {
        return task.task.id;
      }
    }
    for (final task in progress.tasks) {
      if (!task.counts.isComplete && task.counts.total > 0) {
        return task.task.id;
      }
    }
    return progress.tasks.isEmpty ? null : progress.tasks.first.task.id;
  }
}

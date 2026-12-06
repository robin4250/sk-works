import 'registration_initial_setup.dart';

/// Registration progress is independent of an Auth account link or SMS delivery.
enum EmployeeRegistrationProgress {
  notInvited,
  inProgress,
  awaitingApproval,
  registered,
  needsReview,
  unverified;

  String label(bool english) => switch (this) {
    notInvited => english ? 'Not invited' : '未招待',
    inProgress => english ? 'Registration in progress' : '登録途中',
    awaitingApproval => english ? 'Awaiting approval' : '承認待ち',
    registered => english ? 'Registration complete' : '本登録済み',
    needsReview => english ? 'Registration needs review' : '登録状況の確認が必要',
    unverified => english ? 'Registration status unverified' : '本登録状況未確認',
  };
}

bool registrationUuid(Object? value) =>
    value is String &&
    RegExp(
      r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$',
    ).hasMatch(value);

class EmployeeRegistrationProgressRow {
  EmployeeRegistrationProgressRow.fromJson(Object? raw) {
    if (raw is! Map ||
        !registrationUuid(raw['id']) ||
        raw['name'] is! String ||
        raw['phone'] is! String ||
        raw['account_linked'] is! bool ||
        raw['worker_active'] is! bool ||
        raw['has_active_membership'] is! bool ||
        raw['initial_registration_completed'] is! bool ||
        raw['initial_password_expired'] is! bool ||
        raw['registration_basis'] is! String) {
      throw const FormatException('Registration progress response is invalid.');
    }
    id = raw['id'] as String;
    name = raw['name'] as String;
    phone = raw['phone'] as String;
    accountLinked = raw['account_linked'] as bool;
    workerActive = raw['worker_active'] as bool;
    hasActiveMembership = raw['has_active_membership'] as bool;
    facts = raw['registration_details'] == null
        ? null
        : EmployeeRegistrationFacts.fromJson(raw['registration_details']);
    expired = raw['initial_password_expired'] as bool;
    basis = raw['registration_basis'] as String;
    if (raw['invitation_id'] != null &&
        !registrationUuid(raw['invitation_id'])) {
      throw const FormatException('Registration invitation is invalid.');
    }
    invitationId = raw['invitation_id'] as String?;
    progress = switch (raw['registration_state']) {
      'not_invited' => EmployeeRegistrationProgress.notInvited,
      'in_progress' => EmployeeRegistrationProgress.inProgress,
      'awaiting_approval' => EmployeeRegistrationProgress.awaitingApproval,
      'registered' => EmployeeRegistrationProgress.registered,
      'needs_review' => EmployeeRegistrationProgress.needsReview,
      _ => throw const FormatException('Unknown registration progress state.'),
    };
    final kind = raw['registration_kind'];
    if (kind != null && kind != 'employee' && kind != 'viewer') {
      throw const FormatException('Unknown registration kind.');
    }
    isViewer = kind == 'viewer';
    final status = raw['invitation_status'];
    invitationStatus = EmployeeInvitationStatus.fromRaw(status);
    if (status != null &&
        !const [
          'invited',
          'password_changed',
          'profile_pending',
          'approval_pending',
          'approved',
          'cancelled',
        ].contains(status)) {
      throw const FormatException('Unknown invitation status.');
    }
    if (facts?.initialSetup?.isNotApplicable == true && !isViewer) {
      throw const FormatException(
        'Employee guide cannot be exempted as a viewer.',
      );
    }
    if ((progress == EmployeeRegistrationProgress.registered) !=
            (raw['initial_registration_completed'] == true) ||
        (progress == EmployeeRegistrationProgress.registered &&
            (!accountLinked ||
                raw['worker_active'] != true ||
                raw['has_active_membership'] != true ||
                !const [
                  'approved_invitation',
                  'existing_active_membership',
                ].contains(basis) ||
                (basis == 'approved_invitation' && status != 'approved') ||
                (basis == 'existing_active_membership' && status != null))) ||
        (progress == EmployeeRegistrationProgress.awaitingApproval &&
            (!accountLinked || status != 'approval_pending')) ||
        (progress == EmployeeRegistrationProgress.notInvited &&
            (accountLinked || status != null)) ||
        (expired && status != 'invited')) {
      throw const FormatException(
        'Registration completion evidence is inconsistent.',
      );
    }
  }
  late final String id, name, phone, basis;
  late final bool isViewer;
  late final String? invitationId;
  late final bool accountLinked, expired, workerActive, hasActiveMembership;
  late final EmployeeRegistrationFacts? facts;
  late final EmployeeRegistrationProgress progress;
  late final EmployeeInvitationStatus? invitationStatus;
}

/// Authoritative invitation stage, separate from whether an Auth identity exists.
enum EmployeeInvitationStatus {
  invited,
  passwordChanged,
  profilePending,
  approvalPending,
  approved,
  cancelled;

  static EmployeeInvitationStatus? fromRaw(Object? value) => switch (value) {
    null => null,
    'invited' => invited,
    'password_changed' => passwordChanged,
    'profile_pending' => profilePending,
    'approval_pending' => approvalPending,
    'approved' => approved,
    'cancelled' => cancelled,
    _ => throw const FormatException('Unknown invitation status.'),
  };
}

class EmployeeRegistrationJourney {
  const EmployeeRegistrationJourney({
    required this.completed,
    required this.label,
    required this.nextActor,
    required this.nextAction,
    this.current,
    this.note = '',
  });
  final Set<int> completed;
  final int? current;
  final String label, nextActor, nextAction, note;

  static EmployeeRegistrationJourney from({
    required EmployeeRegistrationProgress progress,
    required EmployeeInvitationStatus? invitation,
    required bool expired,
    required String basis,
    required bool english,
    EmployeeRegistrationFacts? facts,
  }) {
    String tr(String ja, String en) => english ? en : ja;
    EmployeeRegistrationJourney value(
      int count,
      int? current,
      String ja,
      String en,
      String whoJa,
      String whoEn,
      String actionJa,
      String actionEn, {
      String note = '',
    }) => EmployeeRegistrationJourney(
      completed: {for (var i = 0; i < count; i++) i},
      current: current,
      label: tr(ja, en),
      nextActor: tr(whoJa, whoEn),
      nextAction: tr(actionJa, actionEn),
      note: note,
    );
    if (progress == EmployeeRegistrationProgress.registered) {
      if (facts?.accountActive != true) {
        return value(
          6,
          6,
          facts?.accountActive == false ? '本登録完了・アカウント要確認' : '本登録完了・利用可否未確認',
          facts?.accountActive == false
              ? 'Registered · Check account access'
              : 'Registered · Access unverified',
          '管理者',
          'Administrator',
          '再読み込みし、アカウントの利用状態を確認してください。',
          'Reload and check whether the account can be used.',
        );
      }
      if (facts?.initialSetup?.isComplete != true) {
        return value(
          7,
          7,
          '利用可能・初期設定を確認',
          'Ready · Check initial preparation',
          '本人',
          'Employee',
          facts?.initialSetup == null ||
                  facts!.initialSetup!.unknownReason.isNotEmpty
              ? '準備ガイドの必須項目を確認してください。状況が取得できない項目は未確認です。'
              : '準備ガイドの残っている必須項目を進めてください。',
          'Complete the remaining required items in the preparation guide. Unavailable evidence stays unverified.',
          note: tr(
            '登録・在籍・アカウント利用状態を確認しました。実際の業務稼働の履歴とは別です。',
            'Registration, membership and account access verified; this is separate from work-activity history.',
          ),
        );
      }
      return value(
        8,
        null,
        '登録・初期設定完了',
        'Initial preparation complete · All green',
        'なし',
        'None',
        '必須の準備が完了しています。通常のログインでSKOを利用できます。',
        'Required preparation is complete. Use SKO through the normal login.',
        note: tr(
          basis == 'existing_active_membership'
              ? '既存の有効な登録を確認しました。過去の招待手順・日時は未確認です。'
              : '承認と有効な在籍を確認しました。',
          basis == 'existing_active_membership'
              ? 'Existing active registration verified. Earlier invitation steps and dates are unverified.'
              : 'Approval and active membership verified.',
        ),
      );
    }
    if (invitation == EmployeeInvitationStatus.cancelled ||
        facts?.lastInvitationCancelled == true) {
      return value(
        0,
        null,
        '招待取消済み',
        'Invitation cancelled',
        '管理者',
        'Administrator',
        '招待案内で状態を確認し、必要な場合だけ再招待してください。',
        'Check the invitation guide and invite again if needed.',
      );
    }
    if (progress == EmployeeRegistrationProgress.needsReview) {
      return value(
        0,
        null,
        '登録状況の確認が必要',
        'Registration needs review',
        '管理者',
        'Administrator',
        '再読み込みし、在籍と招待の状態を確認してください。',
        'Reload and check membership and invitation status.',
      );
    }
    if (expired && invitation == EmployeeInvitationStatus.invited) {
      return value(
        1,
        1,
        '初回パスワード期限切れ',
        'First password expired',
        '管理者',
        'Administrator',
        '招待案内から初回パスワードを再発行してください。',
        'Reissue the first password from the invitation guide.',
      );
    }
    if (progress == EmployeeRegistrationProgress.notInvited) {
      return value(
        0,
        0,
        '未招待',
        'Not invited',
        '管理者',
        'Administrator',
        '登録SMSを送るか、招待案内を本人へ渡してください。',
        'Send the registration SMS or give the employee the invitation guide.',
      );
    }
    if (progress == EmployeeRegistrationProgress.awaitingApproval &&
        invitation == EmployeeInvitationStatus.approvalPending) {
      return value(
        4,
        4,
        '申請済・管理者承認待ち',
        'Submitted · Awaiting administrator approval',
        '管理者',
        'Administrator',
        '承認一覧で登録申請を確認してください。',
        'Review the registration request in the approval list.',
      );
    }
    if (progress == EmployeeRegistrationProgress.inProgress) {
      return switch (invitation) {
        EmployeeInvitationStatus.invited => value(
          1,
          1,
          '招待済み・初回設定待ち',
          'Invited · Waiting for initial setup',
          '本人',
          'Employee',
          '招待の案内を開き、初回パスワードの設定を進めてください。',
          'Open the invitation and complete the initial password setup.',
        ),
        EmployeeInvitationStatus.passwordChanged => value(
          2,
          2,
          '初回設定完了・本人情報待ち',
          'Initial setup complete · Personal details needed',
          '本人',
          'Employee',
          '本人情報を入力し、登録申請を進めてください。',
          'Enter personal details and submit the registration request.',
        ),
        EmployeeInvitationStatus.profilePending => value(
          2,
          2,
          '本人情報入力中',
          'Entering personal details',
          '本人',
          'Employee',
          '不足している本人情報を入力して申請してください。',
          'Complete personal details and submit the request.',
        ),
        _ => value(
          0,
          null,
          '詳しい登録段階は未確認',
          'Detailed registration stage unverified',
          '管理者',
          'Administrator',
          '再読み込みして登録状況を確認してください。',
          'Reload to verify registration progress.',
        ),
      };
    }
    return value(
      0,
      null,
      '本登録状況未確認',
      'Registration status unverified',
      '管理者',
      'Administrator',
      '再読み込みして登録状況を確認してください。',
      'Reload to verify registration progress.',
    );
  }
}

class EmployeeRegistrationFacts {
  EmployeeRegistrationFacts.fromJson(Object? raw) {
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['account_active'] is! bool ||
        raw['last_invitation_cancelled'] is! bool ||
        raw['auth_activity_visible'] is! bool) {
      throw const FormatException('Registration details are invalid.');
    }
    accountActive = raw['account_active'] as bool;
    initialSetup = raw['initial_setup'] == null
        ? null
        : RegistrationInitialSetup.fromJson(raw['initial_setup']);
    lastInvitationCancelled = raw['last_invitation_cancelled'] as bool;
    authActivityVisible = raw['auth_activity_visible'] as bool;
    DateTime? date(String key) {
      final value = raw[key];
      if (value == null) return null;
      if (value is! String || DateTime.tryParse(value) == null) {
        throw const FormatException('Registration timestamp is invalid.');
      }
      return DateTime.parse(value);
    }

    invitedAt = date('invitation_created_at');
    expiresAt = date('invitation_expires_at');
    passwordChangedAt = date('password_changed_at');
    submittedAt = date('submitted_at');
    approvedAt = date('approved_at');
    lastSignInAt = date('auth_last_sign_in_at');
    if (!authActivityVisible && lastSignInAt != null) {
      throw const FormatException('Registration activity scope is invalid.');
    }
  }
  late final bool accountActive, lastInvitationCancelled, authActivityVisible;
  late final RegistrationInitialSetup? initialSetup;
  late final DateTime? invitedAt,
      expiresAt,
      passwordChangedAt,
      submittedAt,
      approvedAt,
      lastSignInAt;
}

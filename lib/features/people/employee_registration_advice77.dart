import '../tutorial/tutorial_evidence_repository.dart';
import 'employee_registration_progress.dart';

/// A short recipient-facing draft until normal SKO use becomes available.
/// No initial password, approval code, document details or new invite is created.
String? employeeRegistrationSms77({
  required String name,
  required EmployeeRegistrationProgress progress,
  required EmployeeInvitationStatus? invitation,
  required bool expired,
  required bool english,
}) {
  if (progress == EmployeeRegistrationProgress.registered ||
      progress == EmployeeRegistrationProgress.needsReview ||
      progress == EmployeeRegistrationProgress.unverified ||
      progress == EmployeeRegistrationProgress.notInvited ||
      invitation == EmployeeInvitationStatus.cancelled) {
    return null;
  }
  String tr(String ja, String en) => english ? en : ja;
  final heading = tr('【SKO 登録サポート】\n\n', 'SKO registration support\n\n');
  if (expired && invitation == EmployeeInvitationStatus.invited) {
    return heading +
        tr(
          '初回ログインの案内が期限切れになっています。会社の担当者から新しい招待案内を受け取ってから、初回設定を進めてください。パスワードを返信する必要はありません。',
          'Your first sign-in invitation has expired. Ask your company contact for an updated invitation before continuing. Do not send your password in a reply.',
        );
  }
  if (invitation == EmployeeInvitationStatus.invited) {
    return heading +
        tr(
          '先に届いたコードをコピーし、案内からSKOをダウンロードしてください。アプリの初回画面にコードを貼り付け、電話番号と本パスワードを入力してください。続いて本人情報を入力し、登録申請を送ってください。画面で止まった場合は、どの画面で止まったか会社の担当者へお知らせください。パスワードを返信する必要はありません。',
          'Copy the code from your invitation, download SKO from its guide, then paste the code on the app’s first-use screen and enter your phone number and new password. Then complete your personal details and submit the registration request. If you get stuck, tell your company contact which screen you see. Do not send your password in a reply.',
        );
  }
  if (invitation == EmployeeInvitationStatus.passwordChanged ||
      invitation == EmployeeInvitationStatus.profilePending) {
    return heading +
        tr(
          '初回パスワード設定は済んでいます。SKOへ登録済みの方法でログインし、本人情報の入力を終えて登録申請を送ってください。申請が届くと会社側で承認できます。申請を送れない場合は、画面に出ている案内やエラーを会社の担当者へお知らせください。',
          'Your initial password is set. Sign in to SKO using your existing method, complete your personal details, and submit your registration request. Your company can approve it after submission. If you cannot submit, tell your company contact the message or error shown.',
        );
  }
  if (progress == EmployeeRegistrationProgress.awaitingApproval &&
      invitation == EmployeeInvitationStatus.approvalPending) {
    return heading +
        tr(
          '登録申請は届いており、会社側で承認内容を確認する段階です。再申請は不要です。承認後はSKOへログインし、ホームの準備ガイドに沿って初期設定を進めてください。',
          'Your registration request has arrived and is awaiting company review. You do not need to submit again. After approval, sign in to SKO and follow the preparation guide on Home.',
        );
  }
  return null;
}

/// Guidance for the supporter. Reads progress metadata; never changes approval.
String employeeRegistrationAdvice77({
  required EmployeeRegistrationProgress progress,
  required EmployeeInvitationStatus? invitation,
  required bool expired,
  required EmployeeRegistrationFacts? facts,
  required bool english,
}) {
  String tr(String ja, String en) => english ? en : ja;
  if (invitation == EmployeeInvitationStatus.cancelled ||
      facts?.lastInvitationCancelled == true) {
    return tr(
      '管理者側：取消済みの招待です。招待案内で現在の状態を確認し、必要な場合だけ再招待してください。',
      'Administrator: this invitation was cancelled. Check its current status and invite again only if needed.',
    );
  }
  if (progress == EmployeeRegistrationProgress.needsReview ||
      progress == EmployeeRegistrationProgress.unverified) {
    return tr(
      '管理者側：登録状況を確認できていません。まず一覧を再読み込みし、本人の画面に出ている内容と照合してください。招待の作り直しや承認済みへの変更はしないでください。',
      'Administrator: reload this list and compare it with the employee’s screen. Do not recreate the invitation or mark it approved while the status is unverified.',
    );
  }
  if (expired && invitation == EmployeeInvitationStatus.invited) {
    return tr(
      '管理者側：この人の「招待案内」を開き、初回パスワードを再発行して、新しい案内を本人へ渡してください。古い案内では進めません。',
      'Administrator: open this person’s invitation guide, reissue the initial password, and give them the updated guide. The old guide no longer works.',
    );
  }
  if (progress == EmployeeRegistrationProgress.notInvited) {
    return tr(
      '管理者側：「登録SMSを送る」または「招待案内」から本人へ案内してください。本人には、その案内を開いて初回設定を進めてもらいます。',
      'Administrator: use Send registration SMS or the invitation guide. Ask the employee to open that guide and complete initial setup.',
    );
  }
  if (progress == EmployeeRegistrationProgress.awaitingApproval &&
      invitation == EmployeeInvitationStatus.approvalPending) {
    return tr(
      '管理者側：本人の申請は届いています。承認一覧でこの人の登録申請を開き、内容を確認して承認してください。本人による再申請は不要です。',
      'Administrator: the application has arrived. Open this person’s registration request in Approvals and review it. They do not need to submit again.',
    );
  }
  if (progress == EmployeeRegistrationProgress.inProgress) {
    if (invitation == EmployeeInvitationStatus.invited) {
      return tr(
        '本人へ：「届いた招待案内を開き、初回パスワードを設定してください」と案内してください。設定は本人が行います。その後、本人情報を入力して登録申請へ進みます。',
        'Tell the employee: open your invitation and set your initial password yourself. Then enter your personal details and submit the registration request.',
      );
    }
    if (invitation == EmployeeInvitationStatus.passwordChanged ||
        invitation == EmployeeInvitationStatus.profilePending) {
      return tr(
        '本人へ：「初回パスワード設定は済んでいます。SKOへログインし、本人情報の入力を終えて登録申請を送ってください」と案内してください。現在は申請送信前のため、管理者の承認一覧にはまだ出ません。本人の画面で申請を送れない場合は、表示内容を確認してください。',
        'Tell the employee: your initial password is set. Log in to SKO, complete your personal details, and submit the registration request. It will appear in Approvals after submission. If they cannot submit, check the message shown on their screen.',
      );
    }
  }
  if (progress == EmployeeRegistrationProgress.registered) {
    if (facts?.accountActive != true) {
      return tr(
        '管理者側：本登録は済んでいますが、利用状態を確認する必要があります。一覧を再読み込みして確認してください。本人へ初回登録のやり直しを案内しないでください。',
        'Administrator: registration is complete, but account availability needs checking. Reload the list; do not ask them to register again.',
      );
    }
    final setup = facts?.initialSetup;
    if (setup?.isComplete == true) {
      return tr(
        '登録・必須初期設定とも完了しています。追加の登録案内は不要です。',
        'Registration and required initial preparation are complete. No further registration guidance is needed.',
      );
    }
    if (setup?.workspace == null || setup!.unknownReason.isNotEmpty) {
      return tr(
        '本登録と利用可能な状態は確認済みです。初期設定の状況は未確認なので、本人のホームから準備ガイドを開き、残りの項目を一緒に確認してください。未確認を未提出と決めつけないでください。',
        'Registration and account availability are verified. Open the preparation guide on the employee’s home screen together to check remaining items. Unverified does not mean unsubmitted.',
      );
    }
    final missing = <String>[];
    var unknown = 0;
    for (final task in setup.workspace!.snapshot.tasks) {
      if (!task.requiredForCompletion) continue;
      for (final point in task.checkpoints) {
        if (point.state == TutorialEvidenceState.missing) {
          missing.add(point.label.isEmpty ? point.key : point.label);
        } else if (point.state == TutorialEvidenceState.unknown) {
          unknown++;
        }
      }
    }
    final names = missing.take(3).join(english ? ', ' : '・');
    final more = missing.length > 3
        ? tr('ほか${missing.length - 3}項目', ' and ${missing.length - 3} more')
        : '';
    if (missing.isNotEmpty) {
      return tr(
        '本人へ：ホームの「準備ガイドを開く」から、未登録の${missing.length}項目（$names$more）を登録するよう案内してください。全項目は下の「工程・初期設定の詳細」で確認できます。本人が保有していない書類は、会社側で提出要否・免除を確認してください。',
        'Ask the employee to open the preparation guide from Home and complete ${missing.length} missing items ($names$more). The full list is in Progress and preparation details below. If they do not have a document, the company should review whether it is required or exempt.',
      );
    }
    if (unknown > 0) {
      return tr(
        '本登録は済んでいます。準備ガイドに未確認の項目が$unknown件あるため、本人の画面と保存状況を確認してください。確認できない項目を登録し直す必要があるとは限りません。',
        'Registration is complete. Verify $unknown unknown preparation items against the employee’s screen and saved state; they may not need to be entered again.',
      );
    }
  }
  return tr(
    '一覧を再読み込みし、本人の画面と登録状況を照合してください。確認できるまでは、招待の作り直しや承認の代行をしないでください。',
    'Reload and compare the registration status with the employee’s screen. Do not recreate the invitation or approve on their behalf while the status is unclear.',
  );
}

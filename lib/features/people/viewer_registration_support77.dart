import 'employee_registration_progress.dart';
import 'viewer_registration_repository71.dart';

/// Presentation only, derived from the existing authorized viewer workspace.
/// It does not grant cards, issue invitations or infer password/login history.
class ViewerRegistrationSupport77 {
  const ViewerRegistrationSupport77({
    required this.completed,
    required this.unknown,
    required this.current,
    required this.title,
    required this.actor,
    required this.screen,
    required this.action,
    required this.note,
    required this.isComplete,
  });
  final Set<int> completed, unknown;
  final int? current;
  final String title, actor, screen, action, note;
  final bool isComplete;
  bool get currentRegistrationOnly => isComplete && completed.length == 1;
  static ViewerRegistrationSupport77 from(
    ViewerRegistrationRow71 row, {
    required bool english,
  }) {
    String tr(String ja, String en) => english ? en : ja;
    ViewerRegistrationSupport77 value({
      Set<int> done = const {},
      Set<int> unknown = const {},
      int? current,
      required String title,
      required String actor,
      required String screen,
      required String action,
      required String note,
      bool complete = false,
    }) => ViewerRegistrationSupport77(
      completed: done,
      unknown: unknown,
      current: current,
      title: title,
      actor: actor,
      screen: screen,
      action: action,
      note: note,
      isComplete: complete,
    );
    final invitation = row.invitationStatus;
    final issued = row.invitationId != null && invitation != null;
    if (row.registered &&
        row.progress == EmployeeRegistrationProgress.registered) {
      final approved = issued && invitation == 'approved';
      return value(
        done: approved ? {0, 1, 2, 3} : {0},
        unknown: {},
        title: tr('登録完了', 'Registration complete'),
        actor: tr('ご本人／必要時は会社の管理者', 'Viewer / company administrator if needed'),
        screen: tr(
          'SKOの通常ログイン → ホーム／詳細の「許可したカード」',
          'Normal SKO sign-in → Home / Permitted cards in the details',
        ),
        action: tr(
          '既存の許可カードを確認し、通常ログインから開いてください。見当たらない場合は管理者が保存済みの権限を確認します。初回登録をやり直す必要はありません。',
          'Check the existing permitted cards and use normal sign-in. If a card is missing, ask the administrator to review saved access. Do not repeat initial registration.',
        ),
        note: approved
            ? tr(
                '登録完了は保存済みの登録・所属状態の確認です。初回パスワード変更の個別履歴と現在の実ログイン可否は、この一覧では未確認です。',
                'Saved registration and membership are verified. Individual initial-password history and actual sign-in availability are not verified by this list.',
              )
            : tr(
                '現在の保存済みの登録状態を確認しています。過去の招待・申請・承認・初回パスワード操作の履歴と現在の実ログイン可否は、この一覧では未確認です。',
                'Current saved registration is verified. Past invitation, submission, approval and initial-password action history, and actual sign-in availability, are not verified by this list.',
              ),
        complete: true,
      );
    }
    if (row.progress == EmployeeRegistrationProgress.needsReview ||
        row.progress == EmployeeRegistrationProgress.unverified ||
        row.progress == EmployeeRegistrationProgress.registered ||
        (invitation != null &&
            !{
              'invited',
              'password_changed',
              'profile_pending',
              'approval_pending',
              'approved',
              'cancelled',
            }.contains(invitation))) {
      return value(
        unknown: {0, 1, 2, 3},
        title: tr('登録状態を確認', 'Verify registration status'),
        actor: tr('会社の管理者／サポートする方', 'Company administrator / supporter'),
        screen: tr(
          'この閲覧者一覧 → 再読み込み → ご本人の画面と照合',
          'This viewer list → Reload → compare with the viewer’s screen',
        ),
        action: tr(
          '状態を確認できるまで招待を作り直さず、ご本人の画面に表示された内容を確認してください。未確認を未申請と決めつけないでください。',
          'Do not recreate the invitation while its status is unverified. Check the message on the viewer’s screen; unknown does not mean unsubmitted.',
        ),
        note: tr(
          '保存済みの状態だけで判断します。初回操作や承認の完了を推測しません。',
          'Only saved state is used. Initial actions or approval are not inferred.',
        ),
      );
    }
    if (invitation == 'cancelled') {
      return value(
        title: tr('取消済みの招待を確認', 'Check the cancelled invitation'),
        actor: tr('会社の管理者', 'Company administrator'),
        screen: tr(
          'この閲覧者の詳細 → 既存の招待状況',
          'Viewer details → existing invitation status',
        ),
        action: tr(
          '取消理由と現在の登録状態を確認し、再案内が必要か判断してください。本人に新規アカウントを重ねて作ってもらわないでください。',
          'Review the cancellation and current registration before deciding whether to invite again. Do not ask the viewer to create a duplicate account.',
        ),
        note: tr(
          '取消は登録完了を意味しません。',
          'Cancellation does not mean registration is complete.',
        ),
      );
    }
    if (row.initialPasswordExpired == true) {
      return value(
        done: issued ? {0} : {},
        current: 0,
        title: tr('招待の期限切れ', 'Invitation expired'),
        actor: tr('会社の管理者', 'Company administrator'),
        screen: tr(
          'この閲覧者の詳細 → 既存招待の初回パスワード再発行',
          'Viewer details → reissue the initial password on the existing invitation',
        ),
        action: tr(
          '既存の招待から初回パスワードを再発行し、新しい案内を本人へ渡してください。古い案内で繰り返さず、閲覧者を重複登録しないでください。',
          'Reissue the initial password from the existing invitation and give the updated guide to the viewer. Do not keep retrying the old guide or create a duplicate viewer.',
        ),
        note: tr(
          '期限切れは保存済みの初回パスワード状態に基づきます。',
          'Expiry follows the saved initial-password state.',
        ),
      );
    }
    if (row.progress == EmployeeRegistrationProgress.awaitingApproval &&
        invitation == 'approval_pending') {
      return value(
        done: {0, 1},
        current: 2,
        title: tr('管理者の承認待ち', 'Awaiting administrator approval'),
        actor: tr('会社側の登録関係の承認担当者', 'Company registration approver'),
        screen: tr(
          'メニュー → 承認一覧 → この人の登録申請',
          'Menu → Approvals → this viewer’s registration request',
        ),
        action: tr(
          '申請は届いています。承認担当者が内容を確認して承認してください。ご本人の再申請や別の招待作成は不要です。',
          'The request has arrived. The assigned approver should review it; no resubmission or new invitation is needed.',
        ),
        note: tr(
          'カードの許可設定と、登録申請を承認する担当は別です。',
          'Card permissions and the duty to approve registration are separate.',
        ),
      );
    }
    if (row.progress == EmployeeRegistrationProgress.inProgress &&
        {'password_changed', 'profile_pending'}.contains(invitation)) {
      return value(
        done: issued ? {0} : {},
        current: 1,
        title: tr('登録申請へ進む', 'Continue to the registration request'),
        actor: tr(
          'ご本人（サポートする方は画面を一緒に確認）',
          'Viewer, with help checking the screen if needed',
        ),
        screen: tr(
          '本人のSKO → 初回登録の画面',
          'Viewer’s SKO → initial registration screen',
        ),
        action: tr(
          '画面の案内に沿って登録内容を確認し、登録申請を送ってください。現在は申請送信前のため管理者の承認一覧にまだ出ません。送信できない場合は表示内容を一緒に確認してください。',
          'Follow the registration screen and submit the request. It is not in the administrator’s approval list before submission. If submission is blocked, check the displayed message together.',
        ),
        note: tr(
          '初回操作の個別履歴は表示していません。給与設定や従業員の必須書類は閲覧者の完了条件に含めません。',
          'Individual initial-action history is not shown. Payroll setup and employee document requirements are not viewer completion conditions.',
        ),
      );
    }
    if (row.progress == EmployeeRegistrationProgress.notInvited) {
      return value(
        current: 0,
        title: tr('招待の作成前', 'Invitation not yet prepared'),
        actor: tr('会社の管理者', 'Company administrator'),
        screen: tr('この一覧 → 閲覧者招待', 'This list → Invite viewer'),
        action: tr(
          '既存の登録・招待がないか確認してから、閲覧者として案内してください。必要なカードだけを管理者が選びます。',
          'Check for an existing registration or invitation before inviting this person as a viewer. The administrator chooses only the necessary cards.',
        ),
        note: tr(
          '招待の作成や送信は、このアドバイスから自動実行しません。',
          'This advice does not create or send invitations.',
        ),
      );
    }
    if (row.progress == EmployeeRegistrationProgress.inProgress &&
        invitation == 'invited') {
      return value(
        done: issued ? {0} : {},
        current: 1,
        title: tr('本人の初回登録待ち', 'Waiting for initial registration'),
        actor: tr('ご本人', 'Viewer'),
        screen: tr(
          '届いている招待案内 → SKOの初回ログイン',
          'Existing invitation guide → initial SKO sign-in',
        ),
        action: tr(
          '届いている案内を本人が開き、案内の電話番号と初回ログインパスワードで進めてください。途中で止まる場合は本人の画面を確認し、同じ招待から続けます。',
          'The viewer should open the existing guide and follow its phone number and initial-password sign-in. If blocked, check their screen and continue from the same invitation.',
        ),
        note: tr(
          '初回パスワード変更が済んだとは推測しません。期限を確認できない場合も、まず既存招待の状態を確認してください。',
          'Initial-password completion is not inferred. If expiry is unverified, check the existing invitation first.',
        ),
      );
    }
    return value(
      unknown: {0, 1, 2, 3},
      title: tr('登録の進み具合を再確認', 'Recheck registration progress'),
      actor: tr('会社の管理者／ご本人', 'Company administrator / viewer'),
      screen: tr('一覧の再読み込み → 本人の画面', 'Reload list → viewer’s screen'),
      action: tr(
        '一覧と本人の画面を照合してください。確認できるまで新しい招待を重ねて発行しないでください。',
        'Compare the list with the viewer’s screen before issuing another invitation.',
      ),
      note: tr(
        '取得できない操作履歴は未確認のまま表示します。',
        'Unavailable action history remains unverified.',
      ),
    );
  }

  String copyText({required bool english}) =>
      '${english ? 'For the supporter' : 'サポートする方へ'}\n${english ? 'Person responsible' : '担当'}：$actor\n${english ? 'Next screen' : '次の画面'}：$screen\n${english ? 'Action' : '操作'}：$action\n$note';
}

import '../../international/language_controller.dart';

String supportText147(String text) =>
    SkoLanguageController.isEnglish ? (_english147[text] ?? text) : text;
const _english147 = <String, String>{
  '伝言BOX': 'Message box',
  '閲覧者一覧': 'Viewers',
  '閲覧者招待': 'Invite a viewer',
  'サポート会社一覧': 'Companies you support',
  'カードごとの閲覧・編集設定': 'Card-specific read/edit access',
  '会社が選択したカードごとの閲覧・編集':
      'Card-specific read/edit access selected by the company',
  'サブID管理': 'Sub ID management',
  'サポートしている会社': 'Companies you support',
  '自社のサブID': 'Your company’s sub IDs',
  'キャンセル': 'Cancel',
  '確認して実行': 'Confirm',
  '閉じる': 'Close',
  '案内文をコピー': 'Copy invitation',
  'SMSの案内文': 'SMS invitation draft',
  '自社のサブIDを作成': 'Create a company sub ID',
  '会社側の表示名': 'Company display name',
  '例：サポートID（山田先生）': 'Example: Support ID (Yamada)',
  'フルアクセス': 'Full access',
  '会社業務の編集を含みます': 'Includes editing company business data',
  '閲覧を許可するカードを選択してください。': 'Select the cards this person can read.',
  '招待の受け取りと認証設定の後に、会社側の承認が必要です。':
      'Company approval is required after acceptance and credential setup.',
  '招待を作成': 'Create invitation',
  '保存': 'Save',
  '利用可能': 'Available',
  '受け取り待ち': 'Awaiting acceptance',
  '認証設定待ち': 'Awaiting credentials',
  '会社の承認待ち': 'Awaiting company approval',
  '停止中': 'Paused',
  '終了': 'End',
  'サポート連携': 'Support connection',
  'サポート連携を再開': 'Resume support connections',
  'サポート連携を停止': 'Pause support connections',
  '承認済みのIDが再び利用可能になります。': 'Approved sub IDs will become available again.',
  'この会社のサポートIDから業務を開けなくなります。':
      'Support sub IDs will no longer be able to open this company’s business data.',
  '読み込めませんでした。再読み込みしてください。': 'Could not load. Please refresh.',
  '操作できませんでした。再読み込みして確認してください。':
      'The action could not be completed. Refresh and check the current state.',
  '選択したカードの閲覧のみ': 'Read selected cards only',
  '表示名': 'Display name',
  '招待を作り直す': 'Replace invitation',
  'サポート利用を承認': 'Approve support access',
  '会社として承認': 'Approve as company',
  '連携を終了': 'End connection',
  '連携を停止': 'Pause connection',
  '連携を再開': 'Resume connection',
  '停止': 'Pause',
  '再開': 'Resume',
  '再読み込み': 'Refresh',
  'このIDでのサポート利用を終了します。会社の書類や履歴は残ります。':
      'End support access for this ID. Company documents and history are retained.',
  'リンクを受け取る相手を確認して送ってください。ここでは送信されません。':
      'Check the recipient before sending. This screen does not send the message.',
  'この会社の業務をサポートしてもらうためのIDです。相手の本IDに紐付け、会社ごとに権限とパスワードを分けます。':
      'These IDs let people support your company. Each links to the recipient’s main ID with separate company permissions and passwords.',
  'サポート招待': 'Support invitation',
  '招待を確認できません。会社から届いたリンクを開き直してください。':
      'Could not verify the invitation. Reopen the link sent by the company.',
  '会社業務のフルアクセス': 'Full business access',
  '会社が選択したカードの閲覧': 'Read cards selected by the company',
  '招待の期限切れ、または会社側で停止されています。会社へお問い合わせください。':
      'The invitation has expired or has been paused. Contact the company.',
  'SKOを初めて登録する': 'Register for SKO',
  '登録済みのSKOでログイン': 'Sign in to existing SKO',
  '案内PDFを開く': 'Open PDF guide',
  'インストール済みのSKOで開く': 'Open installed SKO',
  'サポートIDの受け取り': 'Accept support sub ID',
  'この本IDでサブIDを受け取る': 'Accept with this main ID',
  '別の本IDでログインする': 'Sign in with a different main ID',
  '受け取れませんでした。招待の期限、会社の利用状態、ログイン中の本IDを確認してください。':
      'Could not accept. Check the invitation, company availability and signed-in main ID.',
  'アプリを入れる場合は、テスト配布の利用資格を確認してください。インストール後は元のSMSリンクを開き直します。':
      'Check eligibility for test distribution before installing. After installation, reopen the original SMS link.',
};

String supportChoice147(String japanese, String english) =>
    SkoLanguageController.isEnglish ? english : japanese;

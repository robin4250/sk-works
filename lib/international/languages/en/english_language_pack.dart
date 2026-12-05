import '../../core/language_pack.dart';

const englishLanguagePack = LanguagePack(
  languageCode: 'en',
  fallbackLanguageCode: 'ja',
  strings: <String, String>{
    // Release141 fixed interface text
    "LINEの出勤報告を待っています。": "Waiting for attendance reports from LINE.",
    "〆確認済み（投稿前・過去分）": "Closing reports confirmed (historical, not posted)",
    "この下書きの自動投稿：OFF": "Automatic posting for this draft: OFF",
    "この範囲を使う": "Use this area",
    "その1・日ごと": "Rule 1: Daily",
    "その1：全員の〆後に日次投稿\nその2：月末後、全日分がそろったら月次ノート":
        "Rule 1: Daily post after everyone closes\nRule 2: Monthly note after month-end and all days are confirmed",
    "その1：日ごとの出勤まとめ": "Rule 1: Daily attendance summary",
    "その2・月ごと": "Rule 2: Monthly",
    "その2：月の現場別集計をノートへ": "Rule 2: Monthly site totals in notes",
    "その日の出勤者全員の〆報告がそろったら、トークに投稿。":
        "Post to the chat after every worker has a closing report for that day.",
    "まとめ方・投稿する条件": "Summary instructions and posting conditions",
    "コードコピー": "Copy code",
    "ルールを追加": "Add rule",
    "ルール名": "Rule name",
    "ルール名を80文字以内で入力してください。": "Enter a rule name of no more than 80 characters.",
    "ログインが切り替わりました。": "The signed-in account has changed.",
    "ログインしてください。": "Please sign in.",
    "ログインし直してください。": "Please sign in again.",
    "下書きを保存しました。稼働中のルールにはまだ反映していません。":
        "Draft saved. The active rules have not been changed.",
    "例（氏名・現場名は仮名です）": "Example (fictional people and sites)",
    "保存済みのルール": "Saved rules",
    "保存済みの内容を再読み込み": "Reload saved details",
    "保存結果を特定できません。": "The save result could not be identified.",
    "保存結果を確認できませんでした。入力内容は残しています。再読み込みして保存済みの内容を確認してください。":
        "The save result could not be confirmed. Your input is preserved. Reload and check the saved details.",
    "元の報告や掲載内容を確認してください。自動では上書きしません。":
        "Review the original reports and posted content. They will not be overwritten automatically.",
    "写真を切り取れませんでした。選び直してください。":
        "The photo could not be cropped. Please select it again.",
    "写真を動かす・拡大して、枠の中に合わせます。":
        "Move and zoom the photo to position it inside the frame.",
    "切り取り": "Crop",
    "報告・〆待ち": "Waiting for reports or closing reports",
    "変更内容は下書きとして保存します。下書きの保存だけでは、稼働中のルールには反映されません。":
        "Changes are saved as a draft. Saving a draft alone does not change the active rules.",
    "対象の開始日": "Start date",
    "投稿先のトーク": "Destination chat",
    "投稿先は別のトークを選んでください。": "Choose a different chat as the destination.",
    "投稿条件を4000文字以内で入力してください。":
        "Enter posting conditions of no more than 4,000 characters.",
    "拾うLINEトーク": "Source LINE chat",
    "拾うトークと投稿先を選んでください。": "Choose both the source and destination chats.",
    "掲載済み": "Posted",
    "文章の形式": "Message format",
    "文章の形式を2000文字以内で入力してください。":
        "Enter a message format of no more than 2,000 characters.",
    "月末を過ぎ、全日分の〆がそろったらチャットのノートに掲載。手当は回数、金額は載せません。":
        "Post a chat note after month-end when closing reports cover every day. Allowances are occurrence counts; no monetary amounts are shown.",
    "未対応のルールです。": "This rule is not supported.",
    "状態を再読み込み": "Refresh status",
    "稼働中の自動集計はありません。": "There are no active automatic summaries.",
    "稼働状況を確認できません。再読み込みしてください。": "Status could not be checked. Please reload.",
    "自動処理を停止": "Pause automation",
    "自動処理を開始": "Start automation",
    "自動投稿ルール": "Automatic posting rules",
    "自動集計・投稿：停止中": "Automatic summaries and posting: Paused",
    "自動集計・投稿：稼働中": "Automatic summaries and posting: Active",
    "訂正を確認して反映": "Review and apply correction",
    "訂正を確認して反映しますか？": "Review and apply this correction?",
    "訂正・内容の確認待ち": "Awaiting review of corrections or content",
    "訂正前": "Before correction",
    "訂正後": "After correction",
    "設定の権限または状態を確認できません。":
        "Settings permission or status could not be verified.",
    "設定を読み込めません。": "Settings could not be loaded.",
    "設定を読み込めませんでした。権限と接続を確認して再読み込みしてください。":
        "Settings could not be loaded. Check your permissions and connection, then reload.",
    "設定・権限の確認が必要です。現在は投稿を保留しています。":
        "Settings or permissions need review. Posting is currently on hold.",
    "開始日より前の報告は対象にしません。": "Reports before the start date are excluded.",
    "開始日を確認してください。": "Check the start date.",
    "12/1（火）6名\n第1現場：山田・佐藤　定時／鉄骨\n第2現場：鈴木　定時\n第3現場：田中・高橋・伊藤　定時\n合計：6名／残業0h":
        "Dec 1 (Tue): 6 workers\nSite 1: Yamada, Sato — regular hours / steelwork\nSite 2: Suzuki — regular hours\nSite 3: Tanaka, Takahashi, Ito — regular hours\nTotal: 6 workers / 0h overtime",

    // Release141 help and verification
    "LINEトーク / 自動投稿ルール": "LINE chats / Automatic posting rules",
    "LINE出勤まとめ・その1（日ごと）": "LINE attendance summary: Rule 1 (daily)",
    "LINE出勤まとめ・その2（月ごと）": "LINE attendance summary: Rule 2 (monthly)",
    "その日の出勤者全員の〆がそろったら、指定したSKOトークへ自動投稿します。":
        "A summary is posted to the selected SKO chat after every reported worker has a closing report for the day.",
    "チャット / トーク名": "Chat / Chat name",
    "チャットの参加者": "Chat participants",
    "トーク上部の名前をタップする": "Tap the chat name at the top.",
    "トーク名の右に人数を表示します。参加者は名前から確認できます。":
        "The member count appears beside the chat name. Tap the name to check participants.",
    "プロフィールの本人写真または背景写真の変更を開く":
        "Open the option to change your profile or cover photo.",
    "プロフィール写真と本人サイン": "Profile photos and your saved signature",
    "休日も「全員休み」などの報告で確定する":
        "Confirm days off with an explicit report such as Everyone off.",
    "保存済み受信トークは閲覧専用です。LINE連携が有効な共有チャットでは、新しいテキストをLINEへ送信できます。出勤の自動まとめは指定したSKOトーク・ノートへ投稿します。月の実人数と延べ人工は別に集計します。現在の単価を過去へ自動適用しません。対象月の保存データと集計範囲を確認します。実LINE投稿の保存・表示と実履歴での請求書作成は社内試験で確認が必要です。参加状況と閲覧できる範囲は参加済みグループ一覧で確認します。連携先の追加はLINEへの送信や、正式な勤怠・請求書の権限を増やす操作ではありません。":
        "Saved incoming chats are read-only. Shared chats with an active LINE connection can send new text messages to LINE. Automatic attendance summaries are posted to the selected SKO chat and notes. Monthly headcount and total person-days are separate. Current rates are not applied to past months automatically. Check saved records and the date range for the selected month. Verify incoming LINE messages and invoices against actual records during internal testing. Check participation and access in Joined groups. Adding a connection does not itself send a LINE message or grant attendance or invoice management permissions.",
    "保留があれば、不明な日付・名前・時間を確認する":
        "If processing is on hold, check unclear dates, names or hours.",
    "共有チャットでは、LINE連携が有効なら新しいテキストをLINEへ送信できます。保存済み受信トークは閲覧専用です。「自動投稿ルール」で稼働状態と読取元・投稿先を確認します。その1は全員の〆がそろってから日次投稿し、投稿後の訂正は内容を確認して反映します。その2は月末後、全日分が確定してから現場別の月次ノートを作成します。手当は回数、金額は載せません。自動まとめの投稿先はSKOです。下書き保存だけでは稼働中のルールは変わりません。「マスター権限」に履歴のチャット・請求書・単価設定・月別の表をまとめています。保存済み履歴の集計と、正式な出勤・請求の登録はそれぞれの確認・承認手順で進めます。":
        "Shared chats with an active LINE connection can send new text messages to LINE. Saved incoming chats are read-only. Open Automatic posting rules to check status, source and destination. Rule 1 posts daily after everyone has a closing report; review corrections before applying them to a posted summary. Rule 2 creates a monthly note after month-end when every day is confirmed. Allowances are occurrence counts; no monetary amounts are shown. Automatic summaries are posted within SKO. Saving a draft does not change active rules. Master permissions contains history chats, invoices, rates and monthly tables. Historical totals, official attendance and invoices retain their own review and approval procedures.",
    "写真の使う範囲を選び、保存後の表示を確認します。":
        "Select the area of the photo to use, then check the saved result.",
    "写真を選び、枠の中に使う部分を合わせる":
        "Choose a photo and position the area you want inside the crop frame.",
    "切り取りを確定し、保存後の表示を確認する": "Confirm the crop and check the saved photo.",
    "切り替え後も5秒間表示されるので、必要ならもう一度選ぶ":
        "The controls stay visible for another five seconds after switching; choose again if needed.",
    "初回登録でコード、招待された番号、パスワードを入力する":
        "Enter the code, invited phone number and password in initial registration.",
    "参加者一覧と閲覧範囲を確認する": "Check the participant list and access information.",
    "参加者限定・個人トークは、管理者でも参加が必要です。会社・現場など権限で見えるトークでは、参加者一覧が閲覧可能な全員を表すとは限りません。元のLINEの参加者とSKOの参加者は別です。":
        "Administrators also need to participate in member-only and private chats. For company, site and other permission-based chats, the list may not include everyone who can view the chat. LINE participants and SKO participants are separate.",
    "名前の右に人数、右側に招待ボタンを表示します。トーク名をタップするとプロフィールアイコンが並び、アイコンから参加者一覧を開けます。参加者限定・個人トークは管理者でも参加が必要です。会社・現場などの権限で見えるトークでは、一覧が閲覧可能な全員を示すとは限りません。元のLINEとSKOの参加者は別です。友達・グループを選んでトークし、未読は赤い数字で確認します。右スワイプはピン留め・通知音、左スワイプは非表示・削除です。個別トークの削除は自分の端末の一覧だけに反映します。グループ設定から写真の変更・友達の招待・参加者の確認・LINEトークの追加ができます。":
        "The member count appears beside the name, with Invite on the right. Tap the name to show profile icons, then tap an icon to open participants. Administrators also need to participate in member-only and private chats. For company, site and other permission-based chats, the list may not include everyone with access. LINE and SKO participants are separate. Choose a friend or group to chat; red numbers show unread messages. Swipe right for pin and notification sound settings, or left to hide or delete. Deleting a private chat removes it only from the list on your device. Group settings includes photo changes, invitations, participants and adding a LINE chat.",
    "対象月の未報告日と、訂正の確認待ちがないか確認する":
        "Check for missing days and corrections awaiting confirmation in the selected month.",
    "承認後にログインし、会社名・本人情報・引き継いだデータを確認する":
        "After approval, sign in and check the company, personal information and inherited records.",
    "投稿後の訂正は、訂正前後を確認してから反映する":
        "Review the original and corrected totals before applying a correction to a posted summary.",
    "日本語 / English": "Japanese / English",
    "日本語／Englishの切り替え": "Switching between Japanese and English",
    "月末を過ぎ、対象月の全日分が確定したら、投稿先のノートへ月次集計を載せます。":
        "After month-end, a monthly summary is added to the destination chat notes once every day in the month is confirmed.",
    "朝の現場・出勤者と、定時・残業などの〆報告がそろうまで待つ":
        "Wait for morning site and worker reports and closing reports, including regular hours or overtime.",
    "未報告を定時や休日として補完しません。正式なSKO出勤の保存とは別です。投稿前の明確な訂正は反映し、投稿後に集計が変わる訂正は確認待ちにします。下書き保存だけでは稼働中のルールは変わりません。":
        "Missing reports are not filled in as regular work or days off. This is separate from official SKO attendance. Clear corrections received before posting are reflected. Changes to a posted total await confirmation. Saving a draft does not change active rules.",
    "本人サインはプレビューで確認する": "Check your saved signature in the preview.",
    "本人写真と背景写真は別に保存します。サインは縦横比を保って表示します。写真やサインの変更は、画面に表示される本人確認・承認の手順に従います。":
        "Your profile photo and cover photo are saved separately. Signatures retain their aspect ratio. Follow the identity verification and approval steps shown when changing a photo or signature.",
    "案内URL / 初回登録": "Guide URL / Initial registration",
    "案内URLを開き、自分の端末にSKOを入れる":
        "Open the guide URL and install SKO on your device.",
    "準備済み会社を引き継ぐ": "Receiving a prepared company",
    "現場別に出勤・残業・早出・手当・夜勤を集計し、最後に出勤・早出・残業・手当の総合計を載せます。出勤と夜勤は人日、残業と早出は時間、手当は回数です。金額は載せません。例：A現場、山田・佐藤。実際の設定は権限のあるトークを選びます。":
        "Each site lists attendance, overtime, early work, allowances and night shifts. The final total lists attendance, early work, overtime and allowances across all sites. Attendance and night shifts use person-days; overtime and early work use hours; allowances use occurrence counts. No monetary amounts are shown. Example: Site A, Yamada and Sato. Choose chats you have permission to use for the actual settings.",
    "登録済みの番号では現在のパスワードを使います。対象として準備された資格証・提出書類と、2026年10月1日から本人が引き継ぎを完了した日までの出勤を確認します。通常の会社移動で提出書類を一律に共有する設定ではありません。検証用コードは本人用コードと別です。":
        "For an existing phone account, use its current password. Check the qualifications, submitted documents and attendance prepared for transfer, from 1 October 2026 through the date the representative completes receipt. This does not automatically share submitted documents during ordinary company moves. Test codes are separate from representative codes.",
    "登録準備を送信し、招待元の最終承認を待つ":
        "Submit registration preparation and wait for final approval from the inviter.",
    "管理者が準備した会社を、代表者本人の登録と最終承認で受け取ります。":
        "The representative receives the company prepared by the administrator after registering and receiving final approval.",
    "翌月になってから、ノートの「何年何月分の集計」を確認する":
        "In the following month, check the note headed with the year and month of the summary.",
    "自動投稿ルール / その2・月ごと": "Automatic posting rules / Rule 2: Monthly",
    "表示されたプロフィールアイコンをタップする": "Tap one of the profile icons shown.",
    "読取元のLINEトーク、投稿先、対象開始日と稼働状態を確認する":
        "Check the source LINE chat, destination, start date and active status.",
    "起動後5秒以内にヘッダーの「日本語」または「English」を押す":
        "Within five seconds of launch, tap Japanese or English in the header.",
    "起動時のヘッダーから表示言語を選びます。":
        "Choose the display language from the header when the app starts.",
    "選んだ言語はこの端末に保存します。会社名・人名・入力した文章は翻訳しません。":
        "Your choice is saved on this device. Company names, personal names and text you enter are not translated.",
    "ベータ版の利用手順です。自分の役割と、画面に表示される権限を確認してご利用ください。":
        "These are beta instructions. Check your role and the permissions shown on each screen.",
    "ベータ版の主な機能と操作手順をまとめています。":
        "An overview of the beta features and how to use them.",
    "検証用コードを発行": "Issue a test code",
    "検証用コード": "Test code",
    "末尾0001だけが使える検証用コードを発行します。本人用コードと会社の管理者は確定しません。":
        "Issue a test code for the phone ending in 0001 only. The representative code stays unused and permanent company ownership is not assigned.",
    "今回の検証を終了": "Finish this test",
    "今回の検証用権限と、変更されていない検証用の添付を終了します。本人用コードと元の会社連携・出勤・書類は保持します。":
        "Remove this test access and its unchanged test evidence. The representative code, original company connections, attendance and documents are preserved.",
    "ベータ版 改訂 2026-12-05": "Beta edition, revised 5 December 2026",

    '「背景写真」から写真を選ぶ（横長・軽量で保存）':
        'Choose Cover photo to save a small landscape background image.',
    "休日日勤": "Holiday day shift",
    "現場とメンバーは合っていますか？": "Are the site and members correct?",
    "このメンバーで進む": "Continue with these members",
    "詳細で確認する": "Review details",
    "早出や残業はありましたか？": "Was there early work or overtime?",
    "全員、早出・残業なし": "No early work or overtime for anyone",
    "変更がある人を選ぶ": "Choose people with changes",
    "時間の入力を確認してください": "Check the entered hours",
    "人を選んで修正する": "Choose a person to correct",
    "詳細入力を開く": "Open detailed input",
    "この内容で進みますか？": "Continue with these details?",
    "作業内容はあとで入力": "Work description will be entered later",
    "仮保存する": "Save draft",
    "本人サインへ": "Reporter signature",
    "変更する人をタップ": "Tap the person to change",
    "変更完了": "Done",
    "手当の候補を確認するには、いったん仮保存してから開き直してください。今の手当は変更しません。":
        "Save a draft and reopen to verify the allowance choices. Existing allowances stay unchanged.",
    "手当を選んでください": "Choose allowances",
    "手当なしを選択": "Choose no allowances",
    "この内容にする": "Use these details",
    "0〜24の数値を入力してください": "Enter a number from 0 to 24",
    "時間を選ぶ": "Choose time",
    "直接入力": "Enter manually",
    "時間（0〜24）": "Hours (0–24)",
    "今日の作業内容を確認": "Check today’s work",
    "作業内容を入力してください": "Enter the work description",
    "この作業内容で進む": "Continue with this work",
    "あとで入力する": "Enter later",
    "{value0}人の内容を確認して登録": "Review and register {value0} people",
    "{value0}人の出勤を登録しました。": "Registered attendance for {value0} people.",
    "{value0}分": "{value0} min",
    "{value0}時間": "{value0} h",
    "{value0}時間{value1}分": "{value0} h {value1} min",
    "この内容で登録": "Register these details",
    "この内容で登録しますか？": "Register these details?",
    "この現場にはサイン・確定済みの日報があります。詳細入力から確認してください。":
        "This site has a signed or finalized report. Review it in detailed input.",
    "サイン・確定済みの日報があります": "A signed or finalized report exists",
    "ログイン状態が変わりました。勤怠管理を開き直してください。":
        "Your sign-in session changed. Reopen attendance management.",
    "全員1人工です。変更していない人は定時・追加手当なしで登録します。":
        "Everyone is set to one person-day. People you have not changed will be registered as regular attendance with no additional allowances.",
    "出勤する人を選ぶ": "Choose people attending",
    "出退勤の打刻があります": "Clock-in or clock-out records exist",
    "別の登録が入りました。再読み込みして登録済みの出勤を確認してください。":
        "Another registration was saved. Reload and check the registered attendance.",
    "変更がある人だけ、名前をタップしてください。": "Tap only the names of people with changes.",
    "定時（1人工）": "Regular (1 person-day)",
    "日報があります": "A report exists",
    "有休申請があります": "A leave request exists",
    "現場を選ぶ": "Choose a site",
    "登録済み出勤や手当を読み込めません。再読み込みするか、詳細入力を開いてください。":
        "Registered attendance or allowances could not be loaded. Reload or open detailed input.",
    "登録済み（変更しません）": "Registered (kept unchanged)",
    "簡単入力": "Simple input",
    "複数勤務・別勤務があります": "Multiple or separate shifts exist",
    "解除": "Clear selection",
    "詳細入力": "Detailed input",
    "選択できる手当はありません。": "No allowances are available to select.",
    "「日報を入力する」を押し、質問に答える順に進めます。\n\n① 現場と出勤メンバーを確認します。違う場合は「詳細で確認する」へ進みます。\n② 早出・残業がなければ「全員、早出・残業なし」。ある場合は変更がある人だけ選び、時間を設定します。この回答で夜間や手当は消えません。\n③ 手当は今の選択で進むか、変更する人を選びます。「仮保存して手当を選ぶ」が表示されたら、その操作で登録済みの適用可能な手当を確認します。\n④ 作業内容を確認します。あとで入力する場合は仮保存だけに進めます。\n⑤ 全員の内容をまとめて確認し、「仮保存する」または「本人サインへ」を選びます。閉じるだけでは質問中の変更を反映しません。\n\n報告者名は本人の登録名を初期表示します。この端末に登録した本人サインは同じ本人・会社で再利用できます。職長名は現場の登録名を初期表示し、職長サインは必ず本人にもらいます。作業内容や必要な勤務実績を確認できないままサインはできません。実勤務時間を打刻の差から推測しません。\n\n仮保存後は保存済みの日報から再開できます。職長サイン前の通常日報は「勤務内容を変更（職長サイン前）」から変更できます。訪問別日報の署名後と確定後は、既存の編集・承認手順を使います。複数日分は「まとめて確認・サイン」で同じ現場・同じ職長へ確認を依頼できます。\n\n責任者サインの保存と「保存して確定」の完了は別です。最終退勤の日報を保存して確定したときに、既存の条件に従って給与・請求へ反映します。途中現場の文書だけで勤務全体を確定せず、確定済み給与や請求書を書き換えません。保存結果が不明なら、退勤や登録を繰り返さず再読み込みして確認してください。":
        "Press Enter daily report and follow the questions.\n\n1. Check the site and attendance members. If they are wrong, choose Review details.\n2. Choose No early work or overtime for anyone, or select only people with changes and set their hours. This answer does not remove night work or allowances.\n3. Keep the current allowances or choose people with changes. If Save draft and choose allowances is shown, use it to verify the registered eligible allowances.\n4. Check the work description. If you will enter it later, continue with draft saving only.\n5. Review everyone together and choose Save draft or Reporter signature. Closing the questions does not apply staged changes.\n\nYour registered name is prefilled as the reporter. A personal signature saved on this device can be reused for the same person and company. The registered site supervisor name is prefilled, but the supervisor must sign personally. Signing remains unavailable until required work details and attendance facts can be verified. Actual working hours are never inferred from the gap between punches.\n\nReopen a saved draft from the saved reports. For ordinary reports, use Edit work details before the supervisor signs. Signed visit reports and finalized reports retain their existing edit and approval procedures. Use Review and sign together to have the same supervisor review several days at the same site.\n\nSaving a supervisor signature and completing Save and finalize are separate actions. Existing rules connect payroll and invoicing when the final clock-out report is saved and finalized. An intermediate-site document alone does not finalize the whole shift, and finalized payroll and invoices are not overwritten. If a save result is unclear, reload and check instead of clocking out or registering again.",
    "日報を入力するを押し、現場と出勤メンバーを確認する":
        "Press Enter daily report and check the site and attendance members",
    "早出・残業なし、または変更がある人を選んで時間・手当を確認する":
        "Choose no early work or overtime, or select people with changes to check their hours and allowances",
    "勤怠管理の簡単入力で日付・現場・未登録の従業員を選ぶ":
        "In Simple input in attendance management, choose a date, site and employees not yet registered",
    "早出・残業・手当がある人だけ名前をタップして変更する":
        "Tap only people with early work, overtime or allowances to adjust their details",
    "全員の内容と1人工の定時を確認して一度に登録する":
        "Review everyone and the one-person-day regular defaults, then register together",
    "登録済み・複数勤務・有休・打刻・サイン済みは詳細入力で確認する":
        "Use Detailed input for existing attendance, multiple shifts, leave requests, punches or signed reports",
    "日報修正申請を確認し、既存の手順で承認または却下する":
        "Review report correction requests, then approve or reject through the existing procedure",
    "月別の現場名一覧から日付を開き、「日報を入力する」で質問に答えて進みます。「詳細入力を開く」から従来の入力欄も使えます。":
        "Open a date from the monthly site list, then press Enter daily report and follow the questions. Open detailed input keeps the original fields available.",

    "2026-12-04改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "Beta edition revised December 4, 2026. Internal test findings are being incorporated; all role manuals and the brochure will receive a final review before public release.",
    "2026-12-04改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "Beta edition revised December 4, 2026. The final revision will be checked against real-device operation before public release.",
    "全従業員の予定を確認します。": "View planned shifts for all employees.",
    "月の一覧から日付をタップし、「現場別」「時間ごと」を切り替えます。":
        "Tap a date in the monthly list, then switch between By site and By time.",
    "月は左右のスワイプで移動します。管理者・サブ管理者は従業員、現場、出勤・退勤予定、メモを登録・編集・削除できます。メモのある名前には下線が付き、タップすると読めます。変更は対象者へ通知します。出勤表のシフトボタンで本人の予定を確認でき、出勤済みの日は実績を優先します。予定は給与や請求の実績に加算しません。":
        "Swipe left or right to change month. Administrators and Sub-administrators can create, edit or delete employees, sites, planned start/end times and memos for shifts. Names with a memo are underlined; tap to read it. Changes notify affected employees. The Shift button in Attendance shows your plans, with actual attendance taking priority on worked days. Plans do not add payroll or invoice amounts.",
    "同じ現場の複数日の日報をまとめて確認し、職長サインをもらいます。":
        "Review several days of reports at the same site and collect the supervisor signature.",
    "日報の月別画面から「まとめて確認・サイン」を開きます。":
        "Open Review and sign together from the daily report monthly page.",
    "選んだ日のどこかに出勤したメンバー・管理者":
        "Attendance members who worked on at least one selected day, and authorized managers",
    "日報は「仮保存（サインはあとで）」で残せます。職長のサイン前は勤務内容・個人ごとの残業・早出・手当を直せます。まとめてサインでは同じ現場の日を選び、全日のメンバーと勤務内容を職長に確認してもらってサインを受けます。自分が休んだ日も、選んだ日のどこかに出勤していれば含められます。本人のサインは端末へ登録して次回利用できますが、職長サインは毎回確認してもらいます。":
        "Keep reports with Save draft (sign later). Before the supervisor signs, you can edit work details and each member's overtime, early work and allowances. For a combined review, select days at the same site and let the supervisor check every day's members and work before signing. You can include days you were absent if you attended at least one selected day. Your own signature can be saved on this device for next time, but the supervisor must review and sign each time.",

    "書類は実際に保存された画像・PDFの枚数を確認する":
        "Check the actual number of saved images and PDF pages.",
    "書類が0枚なら登録なしです。空の追加ページは作りません。「写真を追加」が表示される登録済み書類は画像・PDFを追加できます。本人は既存写真を削除・差し替え・並べ替えできず、保存前の追加分だけ取り消せます。資格の表面・裏面と旧データは保持します。期限・提出状態などの変更は既存の確認・申請手順を使います。個人番号やマイナンバーカード裏面は通常の書類・資格欄へ登録しないでください。":
        "Zero document pages means Not registered; no empty extra pages are created. Registered documents that show Add photos accept additional images or PDFs. Employees cannot delete, replace or reorder saved photos, but can remove unsaved additions. Qualification front/back positions and old data are retained. Changes to expiry dates and submission status follow the existing review or request procedures. Never upload personal numbers or the back of a My Number card to ordinary document or qualification fields.",

    "日付・曜日は土曜日が青文字、日曜日と日本の祝日が赤文字です。祝日が土曜日と重なる場合は赤文字を優先します。◀・▶で月を変更し、ヘッダーの「月まとめて共有・保存」で全現場または選択した現場の日報をZIPにまとめます。登録日には実際の保存日報を「写真無し」「写真付き」の枚数で表示し、同じ日が複数枚なら古い順に選べます。日報の文字は大きめです。プレビューは2本指で拡大縮小できます。サイン画面ではiPhoneを横向きにすると大きく記入でき、終了後は通常の縦向きへ戻ります。新しく記入するサインは最初の一筆の縦横比を保ち、回転後やPDFでも引き伸ばしません。元の記入寸法がない旧サインは、従来PDFの比率で表示します。プレビューは右スライドで次の日、左スライドで古い日報へ進みます。印刷と編集ボタンがあり、署名済み日報の編集制限は維持します。「＋」から新規日報を作成できます。本人が出勤メンバーのとき、報告者名は本人の登録名を自動表示します。最初の本人サインをこの端末に登録すると、同じ本人・会社で次回から利用できます。職長サインは登録して使い回しません。責任者名は登録された現場・ルートの責任者から初期表示し、未登録の場合は手入力します。保存済み署名の名前を優先します。移動時の日報は訪問別に保存し、責任者サイン後に次の現場へ進みます。訪問別日報は報告者サイン後、内容と数量・報告者名・手書きサインを変更できません。責任者サインで仕上げてください。途中で閉じても同じ訪問の日報を再開できます。通常退勤の日報とは別に保存し、勤怠と給与を重複登録しません。訪問別日報のサインは勤務全体の退勤ではありません。通常の退勤後に日報のサインを終え、ホームへ戻ると勤務状態を再確認します。退勤済みで未退勤の勤務がなければ「本日は退勤済」と表示し、退勤ボタンは無効になります。新しい出勤を登録できます。日報では手当金額の入力・表示は行いません。保存済みの金額は保持します。保存済みサインは該当する日報で確認します。「保存済み一覧」から訪問先ごとの日報と退勤日報を別々に開き、1枚ずつ印刷・保存できます。複数現場の請求は退勤時の正式日報のサインを根拠にします。途中の訪問日報だけでは確定しません。同じ日に同じ取引会社を複数現場で訪問しても1人工、異なる取引会社は会社ごとに1人工です。別の請求数量申請・承認は不要です。退勤署名・訪問先・登録単価を確認できない場合は請求額を未確定と表示します。請求書の承認印は別の確認操作です。保存済みの訪問日報は、自分が作成した対象日の完了件数と、元の出勤・退勤記録の確認状況を表示します。根拠を確認できない日報は、管理者に日付・現場・保存済み日報の確認を依頼してください。過去の退勤日時や人工を推測して登録しません。同じ月に未署名の退勤日報や確認できない訪問先・単価が残る間は、請求書の確定を停止します。現場メンバー退勤が有効な会社では、本人の退勤を登録した後、同じ現場・勤務日の出勤メンバーを確認できます。退勤する人を選び、代理退勤を登録して日報へ進みます。早退・退勤済みの時刻は変更しません。本人のGPS・写真を他メンバーへコピーしません。通信結果が不明な場合は対象を変えず同じ内容で再確認してください。機能が無効な会社では従来の本人退勤・日報を使用します。メンバー通知が有効な会社では、全員の元出勤・退勤が連携された日報の「登録」後に、他メンバーへ確認案内を通知します。署名前の内部下書き保存では通知しません。通知結果が未確認でも日報の保存は取り消されません。「登録済み日報の通知のみ再確認」で同じ日報の通知だけを再確認できます。再確認情報は利用者・会社ごとに端末へ保存され、アプリ再起動後も残ります。日付や現場を変えても元の日報だけを照会し、通知のみ再確認します。照会失敗・機能未提供・通知0件の場合は未確認として保持します。通知を読むことと日報の確認・承認は別です。「勤怠・現場記録」では、出勤・現場到着・現場移動・退勤を実際の記録時刻順に確認します。移動は時刻のみを記録し、GPS＋写真方式の到着証跡は該当記録から確認します。既存の勤務・訪問記録を参照するため、日報を開いても二重登録しません。撮影住所は実GPS住所だけを使用し、未取得は未取得のまま表示します。写真観測時刻と実撮影時刻は別です。退勤後は日報の案内に沿って作業内容を入力し、各メンバーの早出・残業・手当を確認します。サインがまだの場合は「仮保存（サインはあとで）」で保存します。通常の日報は職長サイン前に「勤務内容を変更（職長サイン前）」から修正できます。訪問別日報や確定後の修正制限は別です。複数日分は月別画面の「まとめて確認・サイン」へ進み、同じ現場・同じ職長に確認してもらう日を選びます。選んだ日のどこかに出勤していれば、自分が休んだ日も含めて全日のメンバー・勤務時間・早出・残業・手当を職長に確認してもらえます。職長に会うまで仮保存でき、まとめて確認した後に職長の手書きサインをもらいます。サインを受けることと、日報の確定・給与の確定は別です。":
        "Saturdays are blue; Sundays and Japanese public holidays are red. A holiday on Saturday is red. Use the arrows to change months, and Save and share the month in the header to ZIP reports for all or selected sites. Dates show actual saved report counts as With photos or Without photos. Multiple reports on a date can be selected oldest first. Reports use larger text, and previews support two-finger zoom. Rotate iPhone horizontally for a larger signature area; it returns to portrait afterward. New signatures preserve the aspect ratio of the first stroke through rotation and PDF output. Older signatures without original dimensions retain their existing PDF proportions. Swipe right to the next day or left to older reports. Print and Edit are available subject to existing signed-report restrictions. Use + to create a report. When you are an attendance member, your registered name is filled in as the reporter. You can save your first personal signature on this device and reuse it for the same account and company. Supervisor signatures are never registered for reuse. The supervisor initially comes from the registered site or route contact; enter it manually if missing. A saved signature name takes priority. Reports at site departure are saved per visit; proceed after the supervisor signs. After the reporter signs a visit report, its contents, quantities, reporter name and handwritten signature cannot be changed. Complete it with the supervisor's signature. A partially closed report can be resumed for the same visit. Visit reports are stored separately from ordinary clock-out reports and do not duplicate attendance or payroll. Signing a visit report does not clock out the whole shift. After completing the ordinary clock-out report signature and returning Home, the shift status is rechecked. If no shifts remain open, Already clocked out today appears and Clock out is disabled. You can start a new shift. Daily reports do not accept or display allowance amounts; saved amounts are retained. View saved signatures in their reports. In Saved reports, open visit reports and clock-out reports separately to print or save each one. Multi-site billing is based on the signed official clock-out report; intermediate visit reports alone do not finalize billing. Multiple sites for the same Client on one date count as one person-day, while different Clients each count as one. Separate billing quantity requests and approvals are unnecessary. If the clock-out signature, visited sites or saved rates cannot be verified, the billing amount remains unconfirmed. Invoice approval seals require a separate review action. Saved visit reports show your completed count for the date and the verification status of original clock-in and clock-out records. Ask an Administrator to review the date, site and saved report when evidence cannot be verified. Past clock-out times and person-days are not inferred. Invoice finalization is blocked while the month has unsigned clock-out reports or unverified visited sites or rates. Where site-member clock-out is enabled, after clocking yourself out, review attendance members for the same site and working date. Select people to clock out on their behalf, then proceed to the daily report. Existing early-leave and clock-out times remain unchanged. Your GPS and photo are not copied to other members. If a communication result is unclear, recheck the same target and contents. Companies without this feature use the existing individual clock-out and report flow. Where member notifications are enabled, registering a daily report linked to every member's original clock-in and clock-out sends the other members a review notice. Internal draft saves before signature do not notify them. An unconfirmed notification result does not undo the saved report. Use Recheck notifications for saved report to check only notifications for that same report. Recheck information is stored locally by user and company and survives app restarts. Changing the selected date or site still checks the original report's notifications only. Query failures, an unavailable feature or zero notifications remain unconfirmed. Reading a notification is separate from reviewing or approving a report. Attendance and site records shows clock-in, site arrival, site departure and clock-out in actual recorded time order. Departure records only the time; GPS and photo arrival evidence is available from its record. Opening a report refers to existing shift and visit records without registering them again. Captured addresses use actual GPS addresses only; unavailable addresses remain unavailable. The photo observation time is separate from its actual capture time. After clocking out, follow the daily-report guidance to enter the work description and check each member's early work, overtime and allowances. If signatures are not ready, choose Save draft (sign later). An ordinary report can be edited through Edit work details before the supervisor signs. Visit-report restrictions and changes after finalization remain separate. For several days, open Review and sign together from the monthly page and select days at the same site for the same supervisor. If you attended at least one selected day, you can include days you were absent and let the supervisor review every day's members, working hours, early work, overtime and allowances. Keep drafts until you meet the supervisor, then collect their handwritten signature after reviewing the selected reports together. Collecting a signature, finalizing a report and finalizing payroll are separate actions.",
    "「必要書類を追加」では全用途の登録済み一覧から選びます。他の用途の書類を選ぶと同じ項目を両方で共用します。新しい名称だけ「新しい書類を登録」から作成します。管理者・サブ管理者は「従業員データ編集」で検索・選択し、提出済みの状態と写真を確認・編集します。写真の削除は保存済み履歴を保持します。「必要書類設定」では項目の用途に「自社・取引会社で共用」を選べます。同じ項目・登録・写真を両方で参照し、本人の登録は1回です。取引会社へ自動送信はされません。既に同名の項目が二つある場合は、保存済み写真と期限を確認して使う項目を共用にし、不要な項目は一覧から外します。既存の提出済みデータ・写真・送信済み帳票は保持します。項目の追加・編集と表示・非表示の切り替えができます。不要な重複項目はごみ箱の「書類項目を削除」で、管理一覧と選択候補から削除できます。「自社・取引会社で共用」の項目は両方から外れます。提出済みの登録・添付写真・履歴・送信済みデータは保持します。「削除済みの項目」から元の登録IDで復元できます。復元直後は非表示なので、必要なら表示チェックを入れます。書類選択と新規登録のポップアップは画面幅に合わせて表示し、入力欄をスクロールできます。非表示の項目は本人の書類登録には表示しません。管理側の必要書類設定では非表示の項目も確認でき、「表示」で戻せます。非表示にしても提出済みデータと写真は保持します。本人は自分の書類を登録します。本人と管理側の社員書類は同じカードで表示します。画面下の「書類を登録」から項目を選んで登録できます。書類は登録済みの画像・PDFだけを表示し、0枚は「登録なし」、1枚は1枚、実際に2枚あれば2枚を表示します。サムネイルを押すとその場で拡大できます。「登録」または「確認・編集」から既存の登録画面を開きます。追加添付は詳細で確認でき、管理者の削除は詳細画面から行います。保存済み写真は個別にプレビューできます。写真を選択・確定しただけでは未保存です。登録画面で保存してください。登録後も、表示された「写真を追加」から画像・PDFを追加できます。本人は既存の写真を削除・差し替え・並べ替えできません。まだ保存していない追加写真は取り消せます。追加後は保存し、必要な提出確認を受けてください。有効期限と備考など登録内容の変更は、既存の変更申請と承認手順に従います。管理者・サブ管理者の編集・削除も、現在の権限と確認・承認手順に従い、保存済み履歴を保持します。必要書類の「変更申請一覧」では社員名・書類名と変更前後を確認し、承認または理由を添えて却下します。対象情報を確認できない場合は承認できません。提出確認・原本確認は内容変更と区別します。通信結果が不明な場合は、保存した申請の結果を再確認してください。機能の準備が整っていない場合、登録済み内容を直接変更しません。":
        "Add required document lets you choose from saved documents for all purposes. Selecting a document from another purpose shares the same item across both. Use Register new document only for a new name. Administrators and Sub-administrators can search and select in Edit employee data to review or edit submission status and photos. Photo deletion retains saved history. In Required document settings, an item can be Shared by our company and Clients. Both reference the same item, registration and photos, so the employee registers once. Nothing is sent automatically to Clients. If duplicate names exist, check saved photos and expiry dates, share the item to keep and remove the unnecessary item from the list. Existing submissions, photos and sent documents are retained. Items can be added, edited, shown or hidden. Delete document item in the trash removes unnecessary duplicates from management and selection lists. Shared items are removed from both purposes. Submitted registrations, attached photos, history and sent data are retained. Deleted items can be restored with their original registration ID. Restored items start hidden; enable Show if needed. Document selection and registration dialogs fit the screen and allow scrolling. Hidden items are absent from personal document registration but remain visible in management settings, where Show restores them. Hiding retains submissions and photos. Employees register their own documents. Personal and management lists use the same cards. Use Register document at the bottom to choose an item. Only saved images and PDFs appear: zero pages shows Not registered, one page shows one, and two appear only if actually saved. Tap a thumbnail to enlarge it. Register or Review and edit opens the existing registration screen. View additional attachments in Details; Administrators delete through Details. Saved photos can be previewed separately. Selecting and confirming photos does not save them; save on the registration screen. After registration, use Add photos when shown to append images or PDFs. Employees cannot delete, replace or reorder existing photos. Newly added photos can be removed before they are saved. Save the additions and obtain any required submission review. Changes to registered information such as expiry dates and notes follow the existing request and approval process. Administrator and Sub-administrator editing and deletion also follow current permissions and verification or approval requirements, retaining saved history. In Document change requests, review the employee, document and before-and-after details, then approve or reject with a reason. Approval is unavailable if the target information cannot be verified. Submission and original-document checks are separate from content changes. If a communication result is unclear, check the saved request again. Where a feature is not ready, registered contents are not changed directly.",
    "利用できる設定だけが表示されます。会社名・住所などの会社情報は「会社データ」で確認・編集します。設定には会社情報の入力欄を表示しません。新規帳票は保存済みの会社データを参照し、確定済み帳票の会社情報は保持します。マスターで車両またはルートをOFFにすると、その機能の新しい選択・登録と、選択したままの新しい出勤を停止します。勤務中の現場到着・現場移動・退勤と履歴確認は継続できます。車両だけがOFFでルートがONの場合は、車両なしのルート出勤を利用できます。フローティングヘルプをONにすると、画面上の「？」からいつでも使い方を確認できます。通知音はアプリ全体とグループ単位で分けて設定できます。現在のテーマカラーは色見本とカラーコードで表示します。「SKOカラー」で標準色へ戻し、「他の色を選ぶ」で色合い・鮮やかさ・明るさ、またはカラーコードを指定します。プレビューを確認して「この色にする」でこの端末へ保存します。キャンセルでは変更しません。色は対応する文字・アイコン・ボタン・背景へ反映します。":
        "Only available settings are shown. Review or edit company details such as name and address in Company data; Settings does not contain those fields. New documents use saved company data; finalized documents retain their existing company details. If Master settings turn off vehicles or routes, new selections, registration and clock-ins using that feature are stopped. Ongoing site arrivals, departures, clock-out and history remain available. If vehicles are off but routes are on, route attendance can use No vehicle. Enable Floating help to read guidance anytime from ?. Notification sounds can be set separately for the whole app and individual groups. Your current theme color is shown as a swatch and color code. Choose SKO color to restore the default, or Choose another color to adjust hue, saturation and brightness or enter a color code. Review the preview and select Use this color to save it on this device. Cancel keeps your previous color. Supported text, icons, buttons and backgrounds use the selected theme.",
    "勤務内容を仮保存し、本人と職長のサインを確認して確定します。":
        "Save the work details as a draft, then check the reporter and supervisor signatures before finalizing.",
    "退勤後の案内から日報を開く": "Open the daily report from the clock-out guidance",
    "作業内容と、各メンバーの早出・残業・手当を確認する":
        "Check the work description and each member's early work, overtime and allowances",
    "未署名なら仮保存し、本人サインを確認する":
        "Save a draft if unsigned and check the reporter signature",
    "職長に勤務内容を確認してもらい、サイン後に保存して確定する":
        "Ask the supervisor to review the work details, then save and finalize after signing",
    "通常の日報は職長サイン前に勤務内容を変更できます。報告者名は本人の登録名を自動表示し、この端末に登録した本人サインを同じ本人・会社で再利用できます。職長名は現場の登録名を初期表示し、職長サインはその都度もらいます。訪問別日報の変更制限は維持し、確定後の修正は既存の承認手順に従います。":
        "Ordinary report details can be edited before the supervisor signs. The reporter name is filled from your registered name, and a personal signature saved on this device can be reused for the same person and company. The registered site supervisor name is prefilled, but the supervisor must sign each review. Visit-report restrictions stay in place, and changes after finalization follow the existing approval process.",
    "未提出などの対応事項はホームの「要対応」で確認します。登録後も「写真を追加」が表示される書類では画像・PDFを追加できます。本人は既存写真を削除・差し替え・並べ替えできません。追加分は保存して提出状態を確認します。管理者・サブ管理者の編集・削除は既存の権限と確認・承認手順に従い、履歴を保持します。個人番号やマイナンバーカード裏面は通常の書類・資格欄へ登録しないでください。":
        "Check Attention on Home for missing submissions. After registration, documents that show Add photos accept additional images or PDFs. Employees cannot delete, replace or reorder existing photos. Save added attachments and check their submission status. Administrator and Sub-administrator changes and deletion follow existing permissions and verification or approval requirements, retaining history. Never upload personal numbers or the back of a My Number card to ordinary document or qualification fields.",
    "全従業員の予定を、月の一覧と日別の時間帯で確認します。":
        "View all employees' planned shifts by month and by time within a day.",
    "月を上下にスクロールし、左右スワイプで前月・翌月へ移動する":
        "Scroll through the month vertically and swipe sideways to the previous or next month",
    "日付をタップし、「現場別」「時間ごと」で勤務時間の重なりを確認する":
        "Tap a date and switch between By site and By time to compare overlapping shifts",
    "下線がある名前をタップしてメモを読む": "Tap an underlined name to read its memo",
    "管理者・サブ管理者は日付から従業員・現場・出勤と退勤の予定時刻・メモを登録、編集、削除する":
        "Administrators and Sub-administrators can create, edit or delete an employee's site, planned start and end times and memo from the date",
    "一般ユーザーは会社内の全従業員のシフトを閲覧でき、編集はできません。本人の予定は下部の出勤表からも確認できます。出勤済みの日は勤務実績を優先して表示し、元の予定は残します。シフトの作成・変更・削除は対象者へ通知します。予定だけで出勤実績・給与・請求を増やしません。会社で機能がOFFの場合は利用できません。":
        "General employees can view the schedules of everyone in their company but cannot edit them. Your plans are also available from Attendance in the footer. Actual attendance takes display priority on worked days, while the original plan is retained. Shift creation, changes and deletion notify the affected employee. Plans never create attendance, payroll or invoice amounts. The feature is unavailable when disabled for the company.",
    "同じ現場の複数日の日報を一度に確認し、同じ職長にサインをもらいます。":
        "Review several days of reports at the same site and collect a signature from the same supervisor.",
    "日報を「仮保存（サインはあとで）」で残す": "Keep reports with Save draft (sign later)",
    "月別画面の「まとめて確認・サイン」で同じ現場の日を選ぶ":
        "Open Review and sign together from the monthly page and select days at the same site",
    "全日の出勤メンバー・勤務時間・早出・残業・手当を職長と一緒に確認する":
        "Review every selected day's members, working hours, early work, overtime and allowances with the supervisor",
    "職長に手書きサインをもらい、保存結果を確認する":
        "Collect the supervisor's handwritten signature and check the save result",
    "選んだ日のうち少なくとも1日に実際に出勤したメンバーは、自分が休んだ日も含めてサインをもらえます。同じ現場・同じ職長でまとめ、別の現場は分けます。職長サインは本人の保存サインと別で、使い回しません。入力不足や確定済みの制限は維持します。サイン取得と日報・給与の確定は別です。":
        "An attendance member who actually worked on at least one selected day can collect signatures for the selected days, including days they were absent. Group only the same site and supervisor; use separate reviews for other sites. Supervisor signatures are separate from your stored personal signature and are never reused. Required work-data and finalized-record restrictions remain. Collecting a signature is separate from finalizing reports or payroll.",
    "テーマカラーを選ぶ": "Choose a theme color",
    "現在の色を見ながら、標準色や好みの色へ変更します。":
        "See your current color and choose the default or a custom color.",
    "設定 / テーマカラー": "Settings / Theme color",
    "設定の色見本とカラーコードで現在の色を確認する":
        "Check the swatch and code in Settings to see your current color",
    "「SKOカラー」で標準色、「他の色を選ぶ」で細かい調整を開く":
        "Choose SKO color for the default or Choose another color for detailed adjustment",
    "色合い・鮮やかさ・明るさ、または6桁のカラーコードを指定する":
        "Adjust hue, saturation and brightness, or enter a six-digit color code",
    "プレビューを確認して「この色にする」を押す": "Review the preview and select Use this color",
    "選んだ色はこの端末に保存され、対応するボタン・アイコン・画面表示に反映されます。キャンセルでは変更せず、いつでもSKOカラーへ戻せます。他の利用者の色や書類の内容は変更しません。":
        "Your selected color is saved on this device and applied to supported buttons, icons and screens. Cancel keeps the previous color, and you can return to SKO color anytime. This does not change other users' colors or document contents.",

    "管理者・サブ管理者は編集、従業員は閲覧": "Administrators edit; employees view",
    "シフトを再読み込み": "Reload shifts",
    "予定なし": "No shifts planned",
    "シフトを削除しますか？": "Delete this shift?",
    "シフトを追加": "Add shift",
    "退勤は翌日です。": "The shift ends the following day.",
    "マップ": "Map",
    "シフトの閲覧・登録・変更を制御。保存済みの予定は保持":
        "Control viewing and editing shifts. Saved plans are retained.",
    "まとめて確認・サイン": "Review and sign reports",
    "日報をまとめて確認して職長サインを受ける機能。既存の日報は保持":
        "Review multiple reports and collect a supervisor signature. Existing reports are retained.",

    "現在のカラー": "Current color",
    "SKOカラー": "SKO color",
    "他の色を選ぶ": "Choose another color",
    "カスタムカラー": "Custom color",
    "カラーを保存できませんでした。": "Could not save the color.",
    "カラーのプレビュー": "Color preview",
    "色合い": "Hue",
    "鮮やかさ": "Saturation",
    "明るさ": "Brightness",
    "カラーコード（#RRGGBB）": "Color code (#RRGGBB)",
    "6桁のカラーコードを入力してください。": "Enter a six-digit color code.",
    "この色にする": "Use this color",

    "シフト表": "Shift schedule",
    "実績": "Actual",
    "予定": "Planned",

    "現場別": "By site",
    "時間ごと": "By time",
    "翌日": "Next day ",
    "この日のシフトはありません。": "No shifts for this day.",
    "時間未設定": "Time not set",

    "自分のサインをこの端末に登録し、次回から使う": "Save my signature on this device for next time",
    "自分のサインを登録し直す": "Replace my saved signature",
    "サインの端末登録はできませんでした。今回の日報の保存は続けます。":
        "Your signature shortcut could not be saved. This report will still be saved.",
    "本人の名前を自動入力": "Your name is filled in automatically",
    "残業・早出の時間を入力し、手当を選んでください。":
        "Enter overtime and early-work hours, then choose allowances.",
    "② 勤務内容を確認し、③で報告者のサインをしてください。":
        "2. Check the work details, then add the reporter’s signature in step 3.",
    "仮保存（サインはあとで）": "Save draft (sign later)",
    "勤務内容を変更（職長サイン前）": "Edit work details before the supervisor signs",
    "写真を保存できませんでした。再読み込みして確認してください。":
        "Photos could not be saved. Reload to check.",
    "登録内容を変更": "Edit registered details",

    "次にすること": "Next step",
    "日報の登録は完了しています。": "This daily report is complete.",
    "サインは保存済みです。勤務実績の確認は管理者に依頼してください。":
        "Signatures are saved. Ask an administrator to review the work record.",
    "保存済みサインの確認が必要です。サイン欄を開いてください。":
        "A saved signature needs review. Open the signature section.",
    "① 今日の作業内容を書いてください。": "1. Enter today’s work.",
    "② 名前をタップして勤務内容を確認し、③で報告者のサインをしてください。":
        "2. Tap each name and check the work details. Then add the reporter’s signature in step 3.",
    "④ 現場責任者にサインをもらってください。": "4. Ask the site supervisor to sign.",
    "⑤ 下の「保存して確定」を押してください。": "5. Press “Save and finalize” below.",
    "残業・早出・手当がなければ、追加せず勤務内容を確認してください。":
        "If there is no overtime, early work or allowance, check the work details without adding anything.",

    "画面表示": "Display",
    "マスター": "Master",
    "アカウント": "Account",
    "第一パスワードを保存しました。": "First password saved.",
    "ログイン用です。第二パスワードは変更しません。":
        "For sign-in. Your second password stays unchanged.",
    "アプリ情報": "App information",
    "会社・業務": "Company and work",
    "クラウド保存": "Cloud storage",
    "マスター管理": "Master administration",
    "変更・追加": "Change or add",
    "このログイン中に保存済み。登録状態は確認できません。":
        "Saved during this sign-in. Registration status is unavailable.",
    "確認できません（未設定とは限りません）": "Status unavailable; it may already be set.",
    "生体認証": "Biometric authentication",
    "この端末では利用できません": "Unavailable on this device",
    "設定済み（この端末）": "Configured on this device",
    "第一パスワードはログイン用、第二パスワードは重要情報用です。\nメールでログインする場合は、確認済みメールと第一パスワードを使います。\n生体認証は端末内の本人確認です。Apple・Google連携とは別です。\n「確認できません」は未設定を意味しません。\nこのログイン中の保存確認は、次回起動時の登録状態を示しません。\n第二パスワードの表示は、マスター管理の権限や専用パスワードの設定状況を示しません。":
        "The first password is for sign-in; the second protects sensitive information.\nFor email sign-in, use your verified email and first password.\nBiometrics verify you on this device, separately from Apple or Google linking.\nAn unavailable status does not mean unconfigured.\nA save confirmed during this sign-in does not establish the status after restarting.\nSecond-password status does not indicate master permissions or a master password.",
    "2026-12-01改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "This beta was revised on December 1, 2026. It will be checked against actual device operation and finalized before publication.",
    "2026-12-01改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "This beta was revised on December 1, 2026. Internal testing results will inform the final revision of all role guides and the brochure before publication.",
    "招待コードで初回登録": "First-time registration with an invitation code",
    "招待時に発行されたコードで登録準備を進め、招待元の最終承認後に利用を開始します。":
        "Use the code issued with your invitation to prepare registration, then start using SKO after final approval from the inviter.",
    "SMSのコードをコピーし、案内から言語と端末を選んでSKOを入れる":
        "Copy the SMS code, choose your language and device in the guide, then install SKO",
    "SKOの初回画面でコードを貼り付け、招待された電話番号と本パスワードを入力":
        "On the first-time screen in SKO, paste the code, enter the invited phone number and choose your SKO password",
    "登録準備ができたら招待元の最終承認を待つ":
        "After preparing registration, wait for final approval from the inviter",
    "承認の通知後にSKOを開いて利用を開始":
        "Open SKO after the approval notification to start using it",
    "従業員・閲覧者・SKO招待・連携会社は同じ流れです。案内ページでは登録しません。期限切れは招待元へ確認し、登録済みの方は同じアカウントで通常ログインします。閲覧者は出勤登録不要です。":
        "Employees, viewers, SKO invitations and partner companies follow the same flow. Do not register on the guide page. Ask the inviter about expired codes. Existing users sign in normally with the same account. Viewers do not need to clock in.",
    "発行されたコードと案内を共有": "Share the issued code and guide",
    "登録準備完了の通知から本人を確認して最終承認":
        "Review the person from the registration-ready notification and give final approval",
    "招待時に発行されたコードと案内を共有": "Share the code and guide issued with the invitation",
    "招待された方の初回登録はSMSのコードをSKOに貼り付ける":
        "Invited users paste the SMS code into SKO for first-time registration",
    "名前と電話番号で招待し、コード共有から最終承認まで進めます。":
        "Invite by name and phone number, share the code, then complete final approval.",
    "従業員登録の権限がある方が招待し、登録準備の通知から権限のある担当者が最終承認します。":
        "Users with employee registration permission can invite. An authorized reviewer gives final approval from the registration-ready notification.",
    "招待時に発行されたコードと、ダウンロード案内を共有します。":
        "Share the code issued with the invitation and the download guide.",
    "名前と電話番号で招待するとコードを自動発行します。コードと案内を共有し、相手はコピー→SKOをダウンロード→初回画面に貼り付け→電話番号・本パスワードの順で登録準備を進めます。準備完了の通知から本人を確認して最終承認すると利用開始です。承認前は招待先の業務情報を利用できません。登録済みの方は同じアカウントと進捗を使います。":
        "Inviting by name and phone number automatically issues a code. Share the code and guide. The recipient copies it, downloads SKO, pastes it on the first-time screen, then enters the phone number and chooses an SKO password to prepare registration. Review the person from the ready notification and give final approval to enable access. The invited workspace is unavailable before approval. Existing users keep their account and progress.",

    "会社情報を変更（この書類だけ）": "Change company information for this document",
    "会社名・住所・氏名・電話番号などをこの書類だけ変更できます。会社データは変更しません。":
        "Change the company name, address, name and phone for this document only. Company data stays unchanged.",
    "氏名・代表者名": "Name / representative",
    "会社情報は各項目の文字数以内の1行で入力してください。":
        "Enter company details on one line within each field limit.",
    "会社名を変更（この書類だけ）": "Change company name for this document",
    "会社名はこの書類だけ変更できます。会社データは変更しません。":
        "Change the name for this document only. Company data stays unchanged.",
    "会社名は200文字以内の1行で入力してください。":
        "Enter a single-line company name, up to 200 characters.",

    "管理者の登録申請が届きました。本人確認後に内容を確認し、承認または却下してください。":
        "An administrator registration application has arrived. Verify your identity, review it, then approve or reject it.",
    "工期：完成日を着手日以降にしてください。":
        "Work period: Set the completion date on or after the start date.",
    "うち消費税等：発注金額以下の金額にしてください。":
        "Tax: Enter an amount no greater than the order amount.",
    "1.「開く」でマスター本人確認へ進みます。\n2. ログイン用・第2パスワードで確認後、対象の利用申請を表示します。\n3. 本人と電話番号を確認して承認すると、登録承認コードが発行されます。通知を開くだけでは承認しません。":
        "1. Open the master identity check.\n2. Verify with your sign-in and second passwords to view this application.\n3. Confirm the applicant and phone number, then approve to issue a registration approval code. Opening the notification does not approve the application.",

    "注文書・請書の金額と工期": "Order and acknowledgement amount and work period",
    "発注金額の文面を残して金額を併記し、工期の完成日表示を選びます。":
        "Keep the amount caption alongside an entered amount and choose how to display the end of the work period.",
    "書類制作 → 注文書・請書 → 入力・設定":
        "Document creation → Orders / acknowledgements → Input / settings",
    "発注金額には初期文「下記「施工単価内訳書」による」を表示し、必要に応じて金額と消費税額を入力する":
        "The amount field starts with the construction unit price breakdown caption; enter the amount and tax if needed.",
    "工期の着手日をカレンダーで選び、完成日は「日付を指定」「完成まで」「〜」から選ぶ":
        "Choose the start date with the calendar, then select a date, Until completion, or an open end (〜).",
    "入力用紙と印刷・PDFで金額と文面、工期の「〜」を確認する":
        "Check the amount, caption and work-period separator (〜) on the input sheet and printed PDF.",
    "新規に印刷・保存する注文書・請書の表示設定です。会社や契約を新規登録しません。過去の保存済み帳票は元の表示を保ちます。":
        "These display options apply to new print-and-save orders and acknowledgements. They do not register a company or contract. Previously saved documents retain their original format.",
    "完成まで": "Until completion",
    "発注金額（円・任意）": "Order amount (JPY, optional)",
    "うち消費税等（円・任意）": "Included tax (JPY, optional)",
    "本人の打刻、日報確定、管理用の勤怠確認は別です。指定された給与確認者は、閲覧できる対象の明細を確認します。 全員一覧では週間の各日に出勤した人の表示用の名字を詰めて表示し、同じ名字は下の名前の1文字で区別します。名前を押すと勤務区分・現場・残業・早出・手当の詳細を確認できます。名前にポインターを当てても現場名と勤務詳細を確認できます。同日日勤・夜勤は名前を分け、人数は重複させません。手当は四角枠、残業・早出のみは下線、両方は太字の四角枠、夜勤は反転表示です。夜勤の手当は内側の枠で示します。人数が多い日は折り畳みを展開します。月内は上下にスクロールし、開いた時は当日付近を表示します。個人の週間表は左右スワイプで週を切り替えます。協力会社の従業員も権限の範囲で同じ週間表示から確認できます。":
        "Personal clock-in, finalized daily reports and management attendance checks are separate. Assigned payroll reviewers check the statements they are allowed to access. In the all-employee weekly view, employees are shown by their display surname, with one given-name character added for duplicate surnames. Tap or hover over a name to see the shift, site, overtime, early work and allowances. Day and night shifts on the same day have separate names, without double-counting people. Allowances use a box, overtime or early work alone uses an underline, both use a bold boxed name, and night shifts use inverted colors. Night-shift allowances have an inner border. Expand busy days. Scroll vertically within a month; the view initially opens near today. Swipe the personal weekly view sideways to change weeks. Partner-company employees use the same weekly display within the permitted scope.",
    "2026-11-30改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "This beta was revised on November 30, 2026. Internal test results will be reflected in a final revision of all role manuals and the brochure before public launch.",
    "2026-11-30改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "This beta was revised on November 30, 2026. The manual will receive a final revision after checking the workflows on actual devices before public launch.",
    "出勤表一覧は「開けない」「閲覧のみ」の2つから選びます。勤務の登録・変更・取消はこのカードでは行えず、別の編集権限と承認手順に従います。 全員一覧では週間の各日に出勤した人の表示用の名字を詰めて表示し、同じ名字は下の名前の1文字で区別します。名前を押すと勤務区分・現場・残業・早出・手当の詳細を確認できます。名前にポインターを当てても現場名と勤務詳細を確認できます。同日日勤・夜勤は名前を分け、人数は重複させません。手当は四角枠、残業・早出のみは下線、両方は太字の四角枠、夜勤は反転表示です。夜勤の手当は内側の枠で示します。人数が多い日は折り畳みを展開します。月内は上下にスクロールし、開いた時は当日付近を表示します。個人の週間表は左右スワイプで週を切り替えます。協力会社の従業員も権限の範囲で同じ週間表示から確認できます。":
        "Attendance list access offers No access and View only. This card does not register, change or cancel work records; separate editing permissions and approval steps apply. In the all-employee weekly view, employees are shown by their display surname, with one given-name character added for duplicate surnames. Tap or hover over a name to see the shift, site, overtime, early work and allowances. Day and night shifts on the same day have separate names, without double-counting people. Allowances use a box, overtime or early work alone uses an underline, both use a bold boxed name, and night shifts use inverted colors. Night-shift allowances have an inner border. Expand busy days. Scroll vertically within a month; the view initially opens near today. Swipe the personal weekly view sideways to change weeks. Partner-company employees use the same weekly display within the permitted scope.",
    "印鑑の登録・水平調整・比較表示": "Register stamps, level them and compare images",
    "倉庫の印鑑を透明PNGで管理し、元画像と調整後を見比べて調整します。":
        "Manage warehouse stamps as transparent PNGs and compare the original with the adjusted image.",
    "書類制作 → 書類倉庫 → 倉庫の印鑑":
        "Document creation → Document warehouse → Warehouse stamps",
    "印鑑は「倉庫の印鑑」から登録・選択します。各印鑑のメニューから「水平・背景調整」を開くと、元画像と調整後を左右または上下で比較できます。青線を目安に角度を調整し、透明部分は市松模様で確認します。角度の操作を終えるとプレビューが更新されます。「調整したPNGに入れ替える」で保存します。☆はこの端末の先頭固定です。名前変更と削除は印鑑のメニューから、復元は右上の削除済みの印鑑から操作できます。過去の書類の印影は変更しません。":
        "Register and choose stamps in Warehouse stamps. Open Level / background from a stamp menu to compare Before / crop area with After adjustment side by side or vertically. Use the blue line to judge the angle and the checkerboard to check transparency. Release the angle slider to update the preview. Save with Replace with adjusted PNG. A star pins a favorite first on this device. Rename and remove stamps from their menu; restore removed stamps from the removed-stamps button. Existing documents keep their original stamp.",
    "JPEG・PNGファイル、写真、または透明PNGから印鑑を登録する":
        "Register a stamp from a JPEG / PNG file, a photo or a transparent PNG.",
    "印鑑のメニューから「水平・背景調整」を開き、元画像と調整後を比較する":
        "Open Level / background from the stamp menu and compare the original with the adjusted image.",
    "青い水平線を目安に角度を調整し、市松模様で透明部分を確認する":
        "Adjust the angle against the blue level guide and check transparent areas against the checkerboard.",
    "プレビューを確認して「調整したPNGに入れ替える」を押す":
        "Review the preview, then press Replace with adjusted PNG.",
    "マイナンバーカードまたは住民票": "My Number card or residence certificate",
    "免許証をアップロードするか、「持っていない」を選ぶと、この項目は完了します。":
        "Upload a driver’s license or select “I do not have one” to complete this item.",
    "マイナンバーカードまたは住民票の、どちらか1点をアップロードします。":
        "Upload either a My Number card or a residence certificate.",
    "登録済みの口座情報を確認します。未登録の場合は口座を入力します。":
        "Review the registered bank account, or enter it if it has not been registered.",
    "どちらか1点で登録できます。個別のマイナンバーカード・住民票の項目がある場合は非表示にまとめ、提出済みの写真と履歴は保持します。":
        "Either document is sufficient. Separate My Number card and residence certificate items will be hidden; submitted photos and history will be retained.",
    "保存結果を確認できません。再読み込みして表示設定を確認してください。":
        "Could not confirm the save result. Reload and check the visibility settings.",
    "会社が表示した必要書類の写真・PDFを登録できます。保存済みの写真と履歴は保持します。":
        "Upload photos or PDFs for the documents selected by your company. Saved photos and history are retained.",
    "会社が表示した必要書類に写真・PDFを添付します。免許証は「持っていない」の申告でも完了できます。":
        "Attach photos or PDFs for company-selected documents. For a driver’s license, selecting “I do not have one” also completes the item.",
    "見出し・一覧・登録フォームの文字を小さめに揃えています。iPhoneの文字サイズ設定による拡大は利用できます。\n\n写真は表面・裏面・追加写真をまとめて保存できます。写真をタップすると拡大表示できます。自社・取引会社で共用の書類は、一度の登録を両方で使います。再撮影は不要です。保存済み書類は一覧から変更申請に進み、期限・備考と保存済み写真の並べ替え・一覧からの除外を申請できます。承認されるまで正式な書類は変わりません。保存済み書類への新しい写真の追加・差し替えは準備中です。小さい画像・PDFを押すと、その場で拡大できます。下の「書類を登録」から既存の書類を登録します。写真の選択や撮影をキャンセルした場合は保存しません。\n\n写真の送信や登録に失敗した場合は、登録成功として扱いません。送信結果が不明な場合は、書類一覧を再読み込みして確認してください。すでに保存した写真は、この画面の差し替えで削除しません。\n\n会社が表示した必要書類の写真・PDFを登録できます。免許証は「持っていない」の申告でも完了できます。本人確認書類はマイナンバーカードまたは住民票のどちらか1点です。銀行口座情報は入力済みの内容を確認します。失敗表示が出た場合は登録完了ではありません。":
        "Headings, lists and registration forms use a consistent smaller text size. You can still enlarge text with iPhone text size settings.\n\nFront, back and additional photos can be saved together. Tap a photo to enlarge it. Documents shared by your company and a client reuse one registration; no new photo is needed. From a saved document's list entry, request changes to expiry dates, notes, photo order or removal from the list. The official record remains unchanged until approval. Adding or replacing photos on saved documents is not available yet. Tap a small image or PDF to enlarge it. Use Register document below to register an existing document. Canceling photo selection or capture does not save anything.\n\nA failed photo upload or registration is not a successful registration. If the result is unclear, reload the document list to check. Replacing a photo on this screen does not delete previously saved photos.\n\n Upload photos or PDFs for company-selected documents. For a driver’s license, you may declare that you do not have one. Upload either a My Number card or a residence certificate for identity documents. Review the saved bank account information. A failed upload does not complete registration.",
    "月次注文書・請書": "Monthly orders and acceptances",
    "連携会社ごとに月次の作成設定と未署名の保存原本を確認します。":
        "Review monthly generation settings and unsigned saved originals for each linked company.",
    "連携会社登録で会社名から「月次注文書・請書」を開き、既存の本人確認を行う":
        "In Linked company registration, select a company and open Monthly orders and acceptances, then complete the existing identity verification.",
    "出勤実績がある月、または契約期間中の各月を選び、開始月・終了月・帳票専用単価・特記事項を確認する":
        "Choose months with attendance or each month in the contract period. Check the start/end months, document-only unit price and special notes.",
    "対象期間は毎月1日〜末日、発行日は前月15日として未署名で保存する":
        "Save unsigned originals for the first through the last day of each work month, dated the 15th of the preceding month.",
    "保存済みの月から注文書または請書を選んで表示・印刷する":
        "Select an order or acceptance from a saved month to view or print it.",
    "停止は「月次作成を有効にする」をOFFにして保存する。保存済み原本は保持する":
        "To stop, turn off Enable monthly generation and save. Existing originals are kept.",
    "保存には書類制作の編集権限が必要です。単価設定は既存の給与・支払金額を変更しません。保存結果が未確認の場合は再送せず再読み込みし、保存内容を確認します。設定変更で保存済み原本を書き換えず、相手会社の署名・承諾は別手順です。":
        "Saving requires document editing permission. Document pricing does not change existing payroll or payment amounts. If a save result is unconfirmed, reload to check saved facts instead of resending. Plan changes never rewrite saved originals; the other company signs or accepts through a separate process.",
    "社員情報を再確認してください。顔写真の画面を開き直してください。":
        "Recheck the employee information, then reopen the portrait page.",
    "写真の登録情報を読み込めませんでした。画面を開き直して確認してください。":
        "Could not load the portrait registration information. Reopen the page to check.",
    "顔写真の初回読込に失敗した場合は、社員情報を確認して画面を開き直し、保存完了と判断しない":
        "If the portrait fails to load initially, recheck the employee information and reopen the page. Do not assume the photo has been saved.",
    "電話をかける場合は、詳細とは別の「電話する」ボタンと電話番号を確認する":
        "To call, check the separate Call button and phone number rather than opening details.",
    "1項目の編集画面では金額と単位を確認し、金額・適用の説明や既存手当との関連付けは必要なときだけ開きます。個別額で置き換える操作と共通額へ戻す操作は別で、どちらも確認後に保存します。":
        "On an individual item edit page, check the amount and unit. Open rate and effective-setting details or existing allowance links only when needed. Replacing the individual amount and returning to the company rate are separate actions; each is saved after confirmation.",
    "同じ名称・区分・単位の共通手当が複数ある場合は、登録元の表示で区別します。編集画面でも登録元を確認し、名前だけで統合・削除しません。":
        "When common allowances have the same name, section and unit, distinguish them by their registration source. Check that source in the editor too; do not merge or delete items based on names alone.",
    "共通手当は名称・適用額・共通／個別の一覧から選び、1項目ずつ編集する":
        "Select an allowance from the list of names, applied rates and company/individual settings, then edit one item at a time.",
    "編集画面で適用開始月と置き換える金額を確認する（0円も有効）。戻るだけでは保存しない":
        "Check the effective month and replacement amount on the edit page; zero is valid. Going back does not save changes.",
    "既存の個別手当との関連付けは編集画面の詳細設定を開き、名前と金額を確認する":
        "Open advanced settings on the edit page to link an existing individual allowance, and check its name and amount.",
    "社員ごとの日給/時給、残業・早出・夜勤・休日系の計算式、追加支給、追加控除を設定します。共通手当は一覧から項目を選び、1項目ずつ別画面で編集します。同名の共通手当は登録元で区別します。編集画面では金額・単位を先に確認し、説明や関連付けは必要なときだけ開きます。":
        "Set each employee’s daily/hourly pay, overtime, early-start, night and holiday formulas, additional earnings and deductions. Select a common allowance from the list to edit it on a separate page. Distinguish same-name allowances by their registration source. Check the amount and unit first, and open explanations or links only when needed.",
    "会社の項目画面の「日手当の共通項目セット」から「共通項目セットを設定・確認」を開き、自動セット・項目・除外者を確認して「新規従業員の設定を保存」を押す":
        "From Daily allowance common item set on the company item page, open Configure and review the common item set. Review automatic setup, items and exclusions, then select Save settings for new employees.",
    "登録済みの社員へは「登録済みの従業員にもそろえる」から対象月・従業員を選び、「不足する項目を確認」の後に「不足項目だけ0円で追加」を明示して実行する":
        "For existing employees, select Align existing employees, choose the months and employees, review missing items, then explicitly select Add only missing items at zero yen.",
    "確定した0円の項目は「0円の項目（件数）を設定」から開いて編集する":
        "Open Set zero-value items (count) to edit items with confirmed zero amounts.",
    "給料一覧の「基本給に含める支給」を開き、「会社の項目名・換算条件」「個人ごとの金額」「日手当の移行・分類変更」から目的を選ぶ":
        "Open Earnings included in basic pay from the payroll list, then choose Company item names and conversion conditions, Amounts by employee or Daily allowance migration and reclassification.",
    "個人の金額は「個人ごとの金額」から許可された社員を選び、「基本給に含める支給・別手当」で入力する":
        "Choose an authorized employee in Amounts by employee, then enter values in Earnings included in basic pay / Separate allowances.",
    "既存の日手当は「日手当の移行・分類変更」から許可された社員を選び、分類確認を直接開く。移行前後の支給・税・保険・控除・差引と計算保留を確認してから登録する":
        "For existing daily allowances, choose an authorized employee in Daily allowance migration and reclassification to open the classification review directly. Review earnings, tax, insurance, deductions, net pay and blocked calculations before saving.",
    "比較する勤務月は年月で選び、表示された年月のチップを確認する。前月を追加する場合も、ボタンに表示された対象年月を確認する":
        "Choose the comparison work month by year and month and check its month chip. When adding the previous month, also check the target year and month shown on the button.",
    "会社の項目設定・個人の金額入力・既存日手当の分類変更は別の入口です。社員一覧には許可された社員だけを表示します。分類確認では選択した年月を使い、月を選ぶだけでは保存や給与確定を行いません。":
        "Company item settings, employee amounts and reclassification of existing daily allowances have separate entries. The employee list shows only employees you are permitted to access. Reclassification uses the selected year and month; selecting a month does not save settings or finalize payroll.",
    "個人の金額は「個人ごとの金額」で社員を選び、「基本給に含める支給・別手当」で入力する":
        "For employee amounts, choose an employee in Amounts by employee and enter values in Earnings included in basic pay / Separate allowances.",
    "個別給与設定から開く場合も同じ社員・勤務月・会社項目を確認する":
        "When opening from individual payroll settings, confirm the same employee, work month and company items.",
    "基本給に含める支給（会社）": "Earnings included in basic pay (company)",
    "会社で時間・日・月の項目を定義し、個人の既存支給を重複させずに分類します。":
        "Define hourly, daily and monthly items for the company and classify existing employee earnings without duplicating them.",
    "給料一覧 → 基本給に含める支給": "Payroll list → Earnings included in basic pay",
    "給料一覧の「基本給に含める支給」を開き、「会社の項目名・換算条件」で会社と適用勤務月を確認する":
        "Open Earnings included in basic pay in the payroll list, then Company item names and conversion conditions, and confirm the company and effective work month.",
    "時間・日・月を選び、会社で使う項目名を登録する（個人の金額は別に設定する）":
        "Select hour, day or month and register a company item name; set employee amounts separately.",
    "「換算条件」で通常勤務時間・年平均の月所定労働時間・支給済み範囲を確認する":
        "In Conversion conditions, check ordinary hours, annual-average scheduled monthly hours and work already covered by ordinary pay.",
    "既存項目の分類変更は移行前後の支給・税・保険・控除・差引と計算保留を確認してから登録する":
        "Before saving a reclassification, review earnings, tax, insurance, deductions, net pay and blocked calculations before and after the change.",
    "戻るで給料一覧へ戻り、対象勤務月の明細を確認する":
        "Return to the payroll list and check the statement for the selected work month.",
    "会社の項目設定・個人の金額入力・既存日手当の分類変更は別の入口です。社員一覧には許可された社員だけを表示します。分類確認では選択した年月を使い、月を選ぶだけでは保存や給与確定を行いません。会社の項目定義だけでは社員へ金額を追加しません。同じ支給元・項目IDを分類し、基本給や既存手当をコピーして二重支給しません。「別手当」も支給されます。基本給に含める日額支給は、設定に従い有給の日数・日勤の残業早出基礎・夜勤日給基礎へ反映します。既存の計算条件を保護する移行と、新しい分類の明示適用を区別して確認します。時間単位は明示された通常勤務時間を使い、残業・早出・夜間時間を通常支給時間へ転用しません。月単位は月1回だけ支給し、時間換算には年平均の月所定労働時間などの根拠が必要です。有給や夜勤の通常勤務分が既に含まれる場合は再度支給しません。換算条件が不明な場合は0円や推測額で完了にしません。1日の時間数・倍率・直接単価は別の既存条件を保持し、分類だけで8時間を7時間に変えません。共通のPC・鉄骨、協力会社3名の特例手当、未選択の家族手当や交通費を自動で取り込みません。勤務月は支払月と別です。確定済み・手動の明細は変更せず、未来月を選ぶだけでは給与を生成しません。保存結果が不明な場合は再送せず、保存状態を確認してください。確定した0円の項目は「0円の項目（件数）を設定」から開いて編集できます。編集中に0円へ変えても入力行は消えず、保存・再読み込み後に整理されます。明細・PDFの0円行は表示しません。未確認の数量や金額を0円と認定して隠しません。共通項目セットの設定保存と、登録済み従業員への適用は別です。新規従業員の設定を保存するだけでは既存の従業員を変更しません。会社で選んだ有効な時間・日・月の項目から、確認済みの不足項目の0円枠だけを追加します。除外された従業員は変更しません。既存項目のID・金額・分類・計算条件を保持し、給与や勤怠の生成・再計算は行いません。同名・同単位の既存未連携項目は推測で関連付けず、確認を止めます。数量・金額が不明な項目を0円とみなしません。保存や適用の結果が不明な場合は再送せず、再読み込みで保存状態を確認してください。選択した開始月より後に保存済みの設定がある場合も、同じ0円項目IDの不足分だけを継承します。未作成の未来月の設定は新しく作らず、既存の非0円・別ID・保護済みの設定は変更しません。":
        "Company item settings, employee amounts and reclassification of existing daily allowances have separate entries. The employee list shows only employees you are permitted to access. Reclassification uses the selected year and month; selecting a month does not save settings or finalize payroll.Defining a company item does not add employee pay. Reclassify the same source and item ID without copying basic pay or existing allowances. Separate allowances are still paid. Daily earnings included in basic pay contribute, as configured, to paid-leave days, ordinary overtime/early-start bases and night daily pay. Distinguish migration that preserves existing calculation conditions from explicit adoption of the new classification. Hourly items use explicit ordinary hours; overtime, early-start and night hours are not ordinary-pay quantities. Monthly items are paid once and require supported conversion conditions such as annual-average scheduled monthly hours. Do not pay ordinary work again when it is already covered during paid leave or night work. Missing conversion conditions block calculation rather than imply zero or an estimated amount. Existing daily hours, multipliers and direct rates remain separate; classification alone does not change eight hours to seven. Common PC/steel allowances, the three partner special allowances, and unselected family or transport allowances are not adopted automatically. Work month and payment month differ. Finalized and manual statements remain unchanged; choosing a future month does not generate payroll. If a save result is uncertain, verify the saved state before resending. Open Set zero-value items (count) to edit items with confirmed zero amounts. Changing an amount to zero while editing keeps its input row visible; rows are organized after saving and reloading. Confirmed zero-value rows are omitted from statements and PDFs. Unverified quantities or amounts are not treated as zero and hidden. Saving the common item-set policy and applying it to existing employees are separate actions. Saving settings for new employees does not change existing employees. Only confirmed missing zero-value slots are added from the company-selected active hourly, daily and monthly items. Excluded employees remain unchanged. Existing item IDs, amounts, classifications and calculation conditions are preserved; payroll and attendance are not generated or recalculated. An unlinked item with the same name and unit is not linked by guesswork: review is blocked. Unknown quantities or amounts are not treated as zero. If a save or apply result is uncertain, reload to verify the saved state instead of resending. If later settings are already saved after the selected starting month, only missing rows for the same zero-value item ID are carried forward. New future-month settings are not created, and existing nonzero, different-ID or protected settings remain unchanged.",
    "会社項目の定義・換算条件・個人への分類は、それぞれ既存の閲覧・編集権限に従います。":
        "Company item definitions, conversion conditions and employee classification each follow existing viewing and editing permissions.",
    "標準書式から書類を作る": "Create a document from a standard form",
    "汎用契約書・領収書・業種共通の注文書／請書を、明示してひな型へ追加します。":
        "Explicitly add generic contracts, receipts or general orders and acknowledgements as templates.",
    "書類倉庫 → 標準書式から追加": "Document warehouse \u2192 Add a standard form",
    "書式を選び、プレビュー後に「この書式をひな型へ追加」を押す":
        "Choose a form, preview it and select Add this form as a template.",
    "従業員または従業員に紐付けない書類を選び、必須欄と実額を入力する":
        "Select an employee or a document without an employee link, then enter the required fields and actual amounts.",
    "実額と内容を確認して完成PDFを保存し、必要なら印刷・本人共有する":
        "Confirm actual amounts and contents, save the completed PDF and explicitly print or share it if needed.",
    "倉庫へ標準書式を自動登録しません。契約書と領収書は1ページ、業種共通の注文書・請書は基本事項と追加条件の2ページです。既存の注文書・請書や保存原本は変更しません。法的条文や税額を自動で決めず、内容は当事者が入力します。必須欄や実額確認が未完なら、入力配置だけを非公開下書きとして保存し、完成PDFは生成しません。完成PDFがない書類は共有・印刷できません。従業員に紐付けない書類も非公開で保存できますが、本人への共有には対象本人が必要です。":
        "Standard forms are never registered automatically. Contracts and receipts have one page; general orders and acknowledgements have two pages for basic details and additional terms. Existing originals are unchanged. The parties enter the contents; legal terms and tax amounts are not decided automatically. Missing required fields or amount confirmation are saved only as a private editable draft, without a completed PDF. Incomplete documents cannot be shared or printed. Documents without an employee link can be saved privately; sharing with an employee requires a named recipient.",

    "ひな型倉庫と従業員別書類を管理します。既存の注文書・請書の作成済み一覧とは分けて利用します。":
        "Manage templates and employee documents separately from existing orders and acknowledgements.",
    "書類制作 → 書類倉庫（ひな型）／作成済み書類。本人への共有分は書類登録 → 会社から共有された書類。倉庫の明示権限がある担当者は書類登録から管理入口も開けます。":
        "Document creation \u2192 Template warehouse or Created documents. Shared employee PDFs are under Document registration \u2192 Documents shared by your company. Explicit warehouse handlers also have a management entry in Document registration.",
    "書類の種類、相手会社、内容、確認・印刷の順で進みます。会社の選択は検索できる通常ページで行い、戻るで前の画面へ戻ります。利用できるのは注文書・請書の2種類です。閲覧のみでは許可された保存済み書類を確認し、作成・変更には既存の編集権限と機能設定が必要です。選択や戻るだけで保存・送信・承認は行いません。内容と会社情報・印影を確認してから、必要な保存・出力操作を選びます。会社間の連携や現場の受発注、送信・押印・承認は別の既存手順を維持します。送信済みの原本・履歴は残し、編集内容の保存だけで自動送信しません。 新しいひな型倉庫は登録がなければ空です。PDF・名前・版・ゴミ箱を管理し、従業員を選んで文字・印鑑を配置して非公開保存します。共有は対象本人の完成PDFの版を明示して行います。倉庫・下書きの許可は金銭カードと別で、担当者ごと・書類ごとに指定します。ピンチ拡大で保存する用紙座標は変わりません。元PDFと入力配置と完成PDFは別に保持し、ひな型変更で過去の従業員書類は変わりません。":
        "Follow Document, Company, Details, then Preview and print. Select a company on the normal searchable page and use Back to return. Only orders and acceptances are available here. View-only access permits saved documents; creating or changing them requires existing edit permission and feature availability. Selecting or going back does not save, send or approve anything. Review the document, company details and seal before choosing a save or output action. Existing procedures for company links, site orders, sending, seals and approval remain separate. Sent originals and history are retained; saving edits does not send them automatically. The new template warehouse starts empty. Manage PDFs, names, versions and Trash; choose an employee, position text and stamps, and save privately. Share only an explicitly selected completed PDF version with the named employee. Warehouse and private-draft permissions are separate from financial cards and are granted per handler and per document. Pinch zoom never changes saved paper coordinates. Original PDF, editable layout and completed PDF are retained separately. Template changes never alter saved employee documents.",

    "書類倉庫と従業員別の非公開書類": "Template warehouse and private employee documents",
    "会社のひな型と、本人へ共有する入力済み書類を分けて保存します。":
        "Store company templates separately from completed employee documents.",
    "書類制作 → 書類倉庫（ひな型）": "Document creation \u2192 Template warehouse",
    "PDFを追加して書類名を登録し、サムネイルから全画面で確認する":
        "Add a PDF and name it. Tap the thumbnail for a full-screen preview.",
    "従業員を選び、許可された登録情報・文字・印鑑を用紙上に配置する":
        "Select an employee and position authorized registered data, text and stamps on the paper.",
    "非公開で保存して完成PDFを確認し、共有または印刷を明示的に選ぶ":
        "Save privately, check the completed PDF, then explicitly choose sharing or printing.",
    "差し替えは新しい版として保存し、削除はゴミ箱から復元する":
        "Save replacements as new versions. Restore deleted documents from Trash.",
    "ひな型倉庫は既存の注文書・請書一覧とは別です。保存済みの従業員書類は保存時のひな型版を使い、後日の差し替えでは変更しません。ピンチ拡大は印刷座標を変えません。下書きは作成者と個別に許可した担当者のみが扱い、倉庫権限だけで給与や全員の個人書類を公開しません。本人へ共有した完成PDFだけが本人の閲覧・印刷対象です。面接用の下書き保存で採用・本登録・保険加入・外部提出は行いません。":
        "The template warehouse is separate from existing order and acknowledgement lists. Employee documents retain the template version used when saved; replacement templates do not change them. Pinch zoom does not change print coordinates. Private drafts are available only to their creator and explicitly authorized document handlers. Warehouse permission does not expose payroll or all personal documents. Employees can view and print only explicitly shared completed PDFs. Saving an interview draft does not hire, register, enroll in insurance or submit anything externally.",

    "書類の種類、相手会社、内容、確認・印刷の順で進みます。会社の選択は検索できる通常ページで行い、戻るで前の画面へ戻ります。利用できるのは注文書・請書の2種類です。閲覧のみでは許可された保存済み書類を確認し、作成・変更には既存の編集権限と機能設定が必要です。選択や戻るだけで保存・送信・承認は行いません。内容と会社情報・印影を確認してから、必要な保存・出力操作を選びます。会社間の連携や現場の受発注、送信・押印・承認は別の既存手順を維持します。送信済みの原本・履歴は残し、編集内容の保存だけで自動送信しません。":
        "Follow Document, Company, Details, then Preview and print. Select a company on the normal searchable page and use Back to return. Only orders and acceptances are available here. View-only access permits saved documents; creating or changing them requires existing edit permission and feature availability. Selecting or going back does not save, send or approve anything. Review the document, company details and seal before choosing a save or output action. Existing procedures for company links, site orders, sending, seals and approval remain separate. Sent originals and history are retained; saving edits does not send them automatically.",
    "書類制作": "Document creation",
    "対象は税率設定・個別給与設定・給与調整・会社データ・現場管理・書類制作・請求・支払・給料一覧・出勤表一覧・車両ルート・従業員登録・社員資格書類・連携会社登録・社内共通手当です。":
        "The cards are Tax rates, Individual payroll settings, Payroll adjustments, Company data, Site management, Document creation, Invoices and payments, Payroll list, Attendance list, Vehicle routes, Employee registration, Employee resources, Partner companies, and Company allowances.",
    "請求・支払 / 書類制作": "Invoices and payments / Document creation",
    "別添書類は書類制作カードで許可された保存済みの内容を確認する":
        "Use Document creation to view permitted saved appendices.",
    "主帳票と別添書類の権限は別です。別添が開けなくても主帳票を出力できる場合があります。新規作成・変更は書類制作の編集可を持つ担当者が行います。承認・会社角印の使用は別の責任を維持します。":
        "Access to the main statement and to appendices is separate. You may be able to output the main statement without an appendix. A person with edit access to Document creation creates or changes appendices. Approval and use of company seals retain their separate responsibilities.",
    "現場管理 / 書類制作": "Site management / Document creation",
    "閲覧のみでは保存済みの支払証明書を会社・月ごとに確認し、同じPDFをプレビュー・印刷・共有します。閲覧だけで自動再計算や未作成帳票の保存は行いません。設定プレビューは編集可の場合に未保存の試算として開きます。カード利用者向けの現場合意は保存済み帳票だけを開き、未作成の場合は管理者へ確認します。管理者は既存の作成・会社設定・角印・承認者設定の手続きを利用します。編集可だけで現場合意の作成や会社間の確認を許可しません。金額や元の会社情報を保持し、月次合計へ重複加算しません。別添は書類制作で許可された保存済みの注文書だけを追加し、未保存の既定文面から自動生成しません。経費の差引方向と保存済みの帳票版を確認し、旧帳票を推測で反転しません。 「契約に基づく精算項目」では、対象会社・適用開始月・精算理由を確認し、本人負担保険料、会社負担保険料、明細の個別控除、固定額から参照元を選びます。明細に連動する場合は表示された対象者を選び、固定額のみなら対象者なしも選べます。個別の合意内容を記録する機能で、契約の法的適否を保証するものではありません。設定の保存と対象月の明細・支払証明書の下書き再計算は別です。参照元が未作成・古い版・計算保留の場合は元の明細を確認し、0円で完了と判断しません。経費・立替金や既に収受した会費を重ねて登録せず、確定済み帳票は変更しません。":
        "With view access, inspect saved payment certificates by company and month, then preview, print or share the same PDF. Viewing does not recalculate or save missing documents. Edit access can open settings previews as unsaved estimates. Card users can open only saved site-agreement documents; ask an administrator if a copy has not been created. Administrators retain the existing creation, company settings, seals and approver-setting procedures. Edit access alone does not authorize creating site agreements or confirming them between companies. Saved amounts and original company details are retained and are not added to monthly totals again. Only permitted saved orders from Document creation are appended; defaults never generate unsaved appendices automatically. Check expense direction and the saved document revision; legacy statements are never reversed by assumption. In Contract-based settlement items, check the company, effective month and agreed reason, then choose employee insurance, employer insurance, an individual statement deduction, or a fixed amount as the source. For statement-linked items, select an available recipient; fixed-only settings can have no recipient. This records individual agreements and does not guarantee their legal validity. Saving settings and recalculating the month’s statement and payment certificate drafts are separate actions. If a source is missing, outdated or blocked, review the source statement rather than treating zero as completion. Do not duplicate expenses, advances or membership fees already collected. Finalized documents are not changed.",
    "保存済みの請求書を対象会社・月で選びます。閲覧だけで再計算・通知送信・承認データの新規作成は行いません。未確定の根拠や単価がある場合は未確定と表示し、0円の確定帳票と区別します。小計・福利厚生費・消費税・請求金額を確認し、保存済みの現場別料率と金額を保持します。明細は35行を基本にA4縦で表示し、プレビュー・印刷・共有は同じPDFを使用します。承認は編集可だけでは行えず、管理者が指定した担当者が実際に確認します。承認日時と履歴は保持します。未保存の注文請書は自動生成せず、書類制作カードで許可された保存済みの別添だけを追加します。別添が開けない場合も主帳票を出力できる場合があります。設定変更・新規作成は該当カードの編集可が必要です。":
        "Select a saved invoice by company and month. Viewing does not recalculate invoices, send notifications or initialize approval records. Missing source evidence or rates are shown as pending, distinct from finalized zero amounts. Check subtotal, welfare, tax and total while retaining saved site-specific rates and amounts. A4 portrait uses a 35-row base layout; preview, printing and sharing use the same PDF. Edit access alone does not grant approval: an administrator-assigned approver must perform the confirmation. Actual approval timestamps and history remain intact. Unsaved acceptances are never generated automatically. Only permitted saved appendices from Document creation are added. The main statement may be output without an appendix. Changes or new creation require edit access to the relevant card.",
    "作成する書類の種類を選び、相手会社・内容を確認して注文書・請書を作成します。閲覧のみは保存済み書類を確認します。":
        "Choose a document type, then review the other company and details to create an order or acceptance. View-only access permits saved documents only.",
    "書類制作 → 書類の種類 → 相手の会社 → 内容を入力 → 確認・印刷。会社は検索できる通常ページで選びます。":
        "Document creation > Document > Company > Details > Preview and print. Select the company on a normal searchable page.",
    "書類の種類、相手会社、内容、確認・印刷の順で進みます。会社の選択は検索できる通常ページで行い、戻るで前の画面へ戻ります。利用できるのは注文書・請書の2種類です。選択や戻るだけで保存・送信・承認は行いません。 連携会社登録の後、SKO招待で会社間の連携を完了し、対象現場から注文書を作ります。内容と自社印を確認して保存し、送信は別に明示して行います。協力会社が承認して請書を返信したら、管理倉庫で元の注文書と請書を確認します。保存した注文書の編集・削除から訂正版を作成できます。編集内容の保存だけで自動送信しません。送信済みの原本・履歴は残し、削除は自社の一覧からの非表示です。閲覧のみと編集可、会社間の連携・押印・承認の権限はそれぞれ確認します。":
        "Follow Document, Company, Details, then Preview and print. Choose a company on the searchable full page and use Back to return. Only orders and acceptances are available here. Selecting or going back does not save, send or approve anything. Register the partner and complete the company connection through an SKO invitation, then create the order for the site. Review the contents and your company seal before saving. Sending requires a separate explicit action. After the partner approves and returns an acceptance, view both originals in the document archive. Use Edit or delete saved orders to create a corrected version. Saving changes does not send them automatically. Sent originals and history are retained; deletion hides the order from your company's list. Check read or edit access separately from authority for company connections, seals and approvals.",
    "書類制作で種類と相手会社を選ぶ": "Choose a document and company",
    "注文書・請書の種類から始め、相手会社と内容を順に確認して作成します。":
        "Start with an order or acceptance, then review the company and document details in sequence.",
    "書類制作で注文書または請書を選ぶ": "Choose an order or acceptance in Document creation.",
    "会社名で検索できる通常ページから相手会社を選ぶ":
        "Select the other company on the normal page with company-name search.",
    "選んだ種類と会社を確認し、書類の内容を入力する":
        "Check the type and company, then enter the document details.",
    "確認画面で内容を確認し、必要な場合に印刷する": "Review the details and print if needed.",
    "戻るで前の画面へ戻り、変更する内容を選び直す": "Use Back to return and choose what to change.",
    "この入口で利用できるのは注文書・請書の2種類です。閲覧のみでは許可された保存済み書類を確認し、作成・変更には既存の編集権限と機能設定が必要です。種類や会社を選ぶだけ、または戻るだけで保存・送信・承認は行いません。会社間の連携・送信・押印・承認は別の既存手順を維持します。ログインや権限が変わった場合は戻って開き直します。":
        "Only orders and acceptances are available here. View-only access permits saved documents; creating or changing them requires existing edit permission and feature availability. Selecting a type or company, or going back, does not save, send or approve anything. Existing procedures for company links, sending, seals and approval remain separate. If sign-in or access changes, go back and reopen.",
    "会社の加入先・業種を選択してください": "Choose your company insurer and business category",
    "健康保険の加入先・都道府県・雇用保険の事業区分を税率設定で確認してください。未設定の条件は自動登録しません。":
        "Check the health insurer, prefecture and employment-insurance business category in Tax rates. Unset conditions are never registered automatically.",
    "税率設定で加入先・業種を選ぶ": "Choose insurer and business in Tax rates",
    "会社に適用する料率を確認してください": "Review the rates applicable to your company",
    "適用する公式料率は未確認です。税率設定で情報元・適用月を確認してください。参考値を自動保存しません。":
        "Applicable official rates are unverified. Check sources and applicable months in Tax rates. No reference values are saved automatically.",
    "健康保険の加入先と、雇用保険の事業区分は別の設定です。":
        "The health insurer and employment-insurance business category are separate settings.",
    "給与控除の料額は給与月ごとに確認します。直接納付の過去料額は参考として保持し、この月の給与控除には使いません。":
        "Payroll deductions need a confirmed amount for each payroll month. Earlier direct-payment amounts remain as reference only and are not deducted from this month’s pay.",
    "国保と厚生年金の加入条件は独立しています。保険者は自動選択しません。対応した保険者・年度だけを自動計算し、その他は正式保険者名と通知書の月別料額を登録します。市区町村国保の年額は給与月額ではありません。年額から納期・月額を推測しません。直接納付の場合は給与から差し引かず、給与控除の場合だけ本人の社会保険料控除へ連動します。厚生年金・雇用保険などを0円へ置き換えず、全保険手入力への自動変換はしません。入力結果は元の設定画面で確認して保存します。給与控除で翌月以降の料額が未登録なら対象月を保留として確認し、0円で完了と扱いません。":
        "NHI and pension enrollment are independent. An insurer is never selected automatically. Only supported insurer-year combinations are calculated; others use the official insurer name and notice monthly amounts. Municipal annual estimates are not monthly pay amounts. No installments or monthly amounts are inferred. Direct payments are not deducted from pay; payroll deductions alone join the employee social-insurance deduction base. Pension and employment insurance are not replaced with zero, and all-insurance manual mode is not enabled automatically. Review and save in the original settings. Payroll-deduction months lacking amounts remain pending and are not treated as completed with zero. Direct-payment references can continue without a current payroll deduction.",
    "保険者の選択や試算だけでは加入申込み・保存・給与確定を行いません。全国建設工事業国保は対応した年度・加入区分の月額、墨田区国保は対応年度の年額試算です。他の国保組合を同じ料率で計算しません。市区町村国保の年額を12分割して給与控除に使いません。空欄・未申告・未対応条件を0円と扱いません。勤務先の健康保険を外しても厚生年金は外れません。国保等は医療・介護・支援分だけを差し替え、全保険の手入力モードへ自動変更しません。直接納付は給与控除0円、会社負担分は自動生成しません。対応した保存機能や権限が無い場合は試算だけです。加入家族以外を自動追加せず、保険月と給与月の関係を推測しません。給与控除は給与月ごとの料額が必要です。直接納付は過去料額を参考として保持できますが、この給与月の控除額にはしません。会社共通の保険者既定を自動保存する機能は今回の対象外です。":
        "Selecting an insurer or estimating neither enrolls nor saves or finalizes payroll. The Nationwide Construction Industry NHI calculator supports monthly amounts for verified years and membership types. Sumida NHI supports annual estimates for its verified year. Other NHI societies do not use these rates. Annual municipal NHI is not divided by twelve for payroll. Blank, undeclared or unsupported amounts are not zero. Removing employer health insurance does not remove pension. Only the medical, care and support components are replaced; all-insurance manual mode is not enabled automatically. Direct payment creates no payroll deduction or employer contribution. Unsupported saving or permissions permit estimates only. Family members are not added automatically. Insurance and payroll months are not inferred. Payroll deductions require an amount for each payroll month. Direct-payment amounts may remain as historical references without becoming current payroll deductions. Company-wide insurer defaults are not saved by this feature.",
    "参考料額です。この給与月の国保等の控除はありません。":
        "These amounts are reference only. No NHI deduction applies to this payroll month.",
    "国保等の試算と給与月への入力": "NHI estimates and payroll-month conditions",
    "勤務先の健康保険と厚生年金を独立して確認し、個人・協力会社の手当明細で使う国保等の料額を設定します。":
        "Check employer health insurance and pension independently, and set NHI amounts for individual or partner allowance statements.",
    "保険料・加入条件 / 国保・建設国保を計算":
        "Insurance conditions / Calculate national health insurance",
    "保険者を明示選択し、控除する給与月と対象の保険月を別々に入力する":
        "Explicitly select an insurer and enter the payroll deduction month and insurance month separately.",
    "対応する保険者・年度は本人と加入家族だけの生年月日や所得で試算する":
        "For supported insurers and years, estimate using birth dates and income of the member and insured family only.",
    "未対応の保険者や月次料額は正式な通知書の名称・根拠と医療・介護・支援分を入力する":
        "For unsupported insurers or monthly amounts, enter the official notice reference and medical, care and support portions.",
    "直接納付か給与控除かを選び、この月の給与条件へ入力する":
        "Choose direct payment or payroll deduction, then add it to this month’s conditions.",
    "元の保険料設定で厚生年金・雇用保険・所得税などを確認し、通常の確認画面から保存する":
        "Review pension, employment insurance and income tax in the original settings, then save through the normal confirmation screen.",
    "後続月に料額未登録の案内があれば、その給与月の通知額・計算結果を別に確認する":
        "If later months lack amounts, check separate notices or calculations for those payroll months.",
    "保険者の選択や試算だけでは加入申込み・保存・給与確定を行いません。全国建設工事業国保は対応した年度・加入区分の月額、墨田区国保は対応年度の年額試算です。他の国保組合を同じ料率で計算しません。市区町村国保の年額を12分割して給与控除に使いません。空欄・未申告・未対応条件を0円と扱いません。勤務先の健康保険を外しても厚生年金は外れません。国保等は医療・介護・支援分だけを差し替え、全保険の手入力モードへ自動変更しません。直接納付は給与控除0円、会社負担分は自動生成しません。対応した保存機能や権限が無い場合は試算だけです。加入家族以外を自動追加せず、保険月と給与月の関係を推測しません。給与月ごとの料額が必要で、過去の料額を翌月へ流用しません。会社共通の保険者既定を自動保存する機能は今回の対象外です。":
        "Selecting an insurer or estimating neither enrolls nor saves or finalizes payroll. The Nationwide Construction Industry NHI calculator supports monthly amounts for verified years and membership types. Sumida NHI supports annual estimates for its verified year. Other NHI societies do not use these rates. Annual municipal NHI is not divided by twelve for payroll. Blank, undeclared or unsupported amounts are not zero. Removing employer health insurance does not remove pension. Only the medical, care and support components are replaced; all-insurance manual mode is not enabled automatically. Direct payment creates no payroll deduction or employer contribution. Unsupported saving or permissions permit estimates only. Family members are not added automatically. Insurance and payroll months are not inferred. Each payroll month needs its own amount; old amounts are not carried forward. Company-wide insurer defaults are not saved by this feature.",
    "対応表による試算と通知書の料額を、保険月と給与月を分けて確認します。":
        "Check table-based estimates and notice amounts with insurance and payroll months kept separate.",
    "個別または協力会社手当の保険料設定から開きます。":
        "Open from individual or partner-allowance insurance settings.",
    "既存の保険料設定の閲覧・編集権限に従います。保存未対応の場合は試算だけです。":
        "Existing insurance view and edit permissions apply. Without saving support, only estimates are available.",
    "国保と厚生年金の加入条件は独立しています。保険者は自動選択しません。対応した保険者・年度だけを自動計算し、その他は正式保険者名と通知書の月別料額を登録します。市区町村国保の年額は給与月額ではありません。年額から納期・月額を推測しません。直接納付の場合は給与から差し引かず、給与控除の場合だけ本人の社会保険料控除へ連動します。厚生年金・雇用保険などを0円へ置き換えず、全保険手入力への自動変換はしません。入力結果は元の設定画面で確認して保存します。翌月以降の料額が未登録なら対象月を保留として確認し、0円で完了と扱いません。":
        "NHI and pension enrollment are independent. An insurer is never selected automatically. Only supported insurer-year combinations are calculated; others use the official insurer name and notice monthly amounts. Municipal annual estimates are not monthly pay amounts. No installments or monthly amounts are inferred. Direct payments are not deducted from pay; payroll deductions alone join the employee social-insurance deduction base. Pension and employment insurance are not replaced with zero, and all-insurance manual mode is not enabled automatically. Review and save in the original settings. Months lacking amounts remain pending and are not treated as completed with zero.",
    "給与月": "Payroll month",
    "保険月": "Insurance month",
    "控除を反映する給与月（YYYY-MM）": "Payroll month receiving the deduction (YYYY-MM)",
    // Version 86 independent national health insurance conditions.
    "国保・建設国保を計算": "Calculate national health insurance",
    "保険者を選択": "Select an insurer",
    "保険者を選択してください。": "Select an insurer.",
    "全国建設工事業国保（対応表で月額計算）":
        "Nationwide Construction Industry NHI (monthly calculation)",
    "墨田区国保（対応表で年額試算）": "Sumida NHI (annual estimate)",
    "その他の市区町村国保（通知額）": "Other municipal NHI (notice amount)",
    "その他の国保組合（通知額）": "Other NHI society (notice amount)",
    "加入の申込みではありません。選択した保険者・年度の試算と、通知額の入力を行います。":
        "This is not an enrollment application. Estimate the selected insurer and fiscal year, or enter a notice amount.",
    "対象の保険月（YYYY-MM）": "Insurance month (YYYY-MM)",
    "年度は対象の保険月から判定します。未登録年度は自動計算しません。":
        "The insurance month determines the fiscal year. Unverified years are not calculated automatically.",
    "加入区分": "Membership category",
    "加入区分を選択してください。": "Select a membership category.",
    "法人の事業主": "Corporate owner",
    "法人の従業員": "Corporate employee",
    "個人事業主": "Sole proprietor",
    "個人事業所の従業員": "Employee of a sole proprietor",
    "一人親方": "Independent contractor",
    "本人と、この保険に加入している家族だけを入力してください。家族全員を自動追加しません。":
        "Enter the member and only family members enrolled in this insurance. The whole family is not added automatically.",
    "加入家族": "Insured family member",
    "加入家族を追加": "Add insured family member",
    "前年の総所得等（円・給与収入ではありません）":
        "Previous-year total income (yen, not gross salary receipts)",
    "軽減・所得申告などの確認": "Reductions and income declarations",
    "世帯主等を含む軽減判定所得（円）":
        "Income used to assess reductions, including the household head (yen)",
    "給与・年金所得者等の人数": "Number of salary or pension income recipients",
    "世帯の所得申告を確認済み": "Household income declarations confirmed",
    "減免・年度途中の加入など通知確認が必要な事情がある":
        "A reduction or partial-year enrollment requires checking the notice",
    "計算表ではなく通知書の月額を入力する":
        "Enter the notice monthly amount instead of using the table",
    "保険者の正式名称": "Official insurer name",
    "通知書の名称・根拠": "Notice name and reference",
    "当月の医療分・後期高齢者支援分（円）":
        "This month: medical and elderly support portions (yen)",
    "当月の介護分（円・対象外は0）":
        "This month: nursing-care portion (yen; enter 0 if inapplicable)",
    "当月の子ども・子育て支援分（円・対象外は0）":
        "This month: child support portion (yen; enter 0 if inapplicable)",
    "納付方法を選択": "Select a payment method",
    "本人が直接納付する": "Paid directly by the member",
    "この月の給与から控除する": "Deduct from this month’s pay",
    "通知額を確認": "Check notice amount",
    "保存しない試算": "Estimate without saving",
    "この条件の自動計算は対象外です。保険者の通知額を登録してください。":
        "These conditions are unsupported for automatic calculation. Enter the insurer notice amount.",
    "対象月・生年月日・所得・通知額を確認してください。空欄を0円として扱いません。":
        "Check the month, birth dates, income and notice amounts. Blank fields are not treated as zero.",
    "保険者名と根拠は合わせて240文字以内で入力してください。":
        "Use no more than 240 characters for the insurer name and reference combined.",
    "年額は給与控除額ではありません。12分割や納期への自動変換は行いません。月額は通知書で確認してください。":
        "An annual estimate is not a payroll deduction. It is not divided by 12 or converted into installments. Check the notice for monthly amounts.",
    "医療分・後期高齢者支援分": "Medical and elderly support portions",
    "介護分": "Nursing-care portion",
    "子ども・子育て支援分": "Child support portion",
    "会社負担分を自動で作成しません。直接納付の場合、給与の控除は0円です。":
        "No employer contribution is generated automatically. Direct payment results in no payroll deduction.",
    "給与条件に入力する前に、納付方法を選択してください。":
        "Select a payment method before adding this to payroll conditions.",
    "現在は試算のみです。対応した保存機能・編集権限・料率計算モードが必要です。":
        "Estimates only. Applying requires supported saving, edit permission and rate-based calculation mode.",
    "この月の給与条件に入力（まだ保存しない）": "Add to this month’s conditions (not saved yet)",
    "この月の給与条件に入力しますか？": "Add to this month’s payroll conditions?",
    "ここでは保存しません。健康保険・介護保険・支援金の勤務先料率は外し、この月の国保等を使います。厚生年金・雇用保険は変更しません。":
        "This does not save. Employer health, care and child-support rates are replaced by this month’s NHI amounts. Pension and employment insurance remain unchanged.",
    "条件に入力": "Add to conditions",
    "勤務先の健康保険に加入": "Enrolled in employer health insurance",
    "協会けんぽ・健康保険組合など。国保等とは別に設定します。":
        "Association or employer health insurance is configured separately from NHI.",
    "厚生年金に加入": "Enrolled in employees’ pension insurance",
    "健康保険の選択と連動して外しません。加入条件を個別に確認してください。":
        "Changing health insurance does not remove pension enrollment. Check its conditions separately.",
    "国保等の設定は指定した保険月だけに適用します。翌月以降は別の通知額・計算結果を確認して保存してください。":
        "NHI amounts apply only to the specified insurance month. Check and save separate notice amounts or calculations for later months.",
    "国保等の料額確認が必要な月": "Months requiring NHI amounts",
    "この月の国保等の指定を解除（まだ保存しない）":
        "Remove this month’s NHI selection (not saved yet)",
    "国保等の指定を解除する方法": "Choose how to remove NHI",
    "解除だけで健康保険料を0円にしません。切替先を確認してください。厚生年金と雇用保険は変更しません。":
        "Removal alone does not set health premiums to zero. Confirm the replacement. Pension and employment insurance remain unchanged.",
    "勤務先の健康保険へ切り替える": "Switch to employer health insurance",
    "健康保険未加入を確認": "Confirm no health insurance enrollment",
    "まだ保存していません。健康保険・介護保険・支援金の加入条件を確認して保存してください。":
        "Not saved yet. Check health, care and child-support enrollment before saving.",
    "国保等を入力しました。まだ保存していません。納付方法と対象月を確認して保存してください。":
        "NHI amounts added but not saved. Check the payment method and month before saving.",
    "国保等の対象月・勤務先保険との重複を確認してください。未計算の月へ金額を流用しません。":
        "Check the NHI month and overlapping employer coverage. Amounts are not reused for uncalculated months.",
    "国保等：対象の保険月・納付方法・根拠額を確認してください。厚生年金と雇用保険は従来の条件を使います。":
        "NHI: check the insurance month, payment method and source amounts. Existing pension and employment-insurance conditions apply.",
    "国保等の月別料額と、厚生年金・雇用保険の登録条件":
        "Monthly NHI amounts and saved pension and employment-insurance conditions",
    "国保等の後続月の確認状態を取得できません": "Could not verify NHI conditions for later months.",
    "国保等の計算条件を確認できません": "Could not verify NHI calculation conditions.",
    "この自治体・年度の公式料率は未登録です。納入通知書を確認してください。":
        "Official rates for this municipality and fiscal year are unavailable. Check the payment notice.",
    "加入世帯の人数を確認してください。": "Check the number of insured household members.",
    "世帯主等を含む軽減判定所得・申告状況の確認が必要です。":
        "Confirm reduction-assessment income, including the household head, and declaration status.",
    "給与所得者等・旧国保被保険者の人数を確認してください。":
        "Check salary-income recipients and former insured-member counts.",
    "特別な軽減・所得調整・旧被保険者の取扱いは納入通知書で確認してください。":
        "Check the notice for special reductions, income adjustments and former-insured treatment.",
    "加入者の識別情報が重複または未入力です。":
        "An insured member identifier is missing or duplicated.",
    "前年の総所得金額等は未申告・不明のまま0円にできません。":
        "Undeclared or unknown previous-year income cannot be treated as zero.",
    "生年月日・75歳到達と後期高齢者医療への切替を確認してください。":
        "Check birth dates, turning 75 and transition to elderly health coverage.",
    "40歳・65歳到達による介護分の月割を通知書で確認してください。":
        "Check the notice for care premiums when turning 40 or 65.",
    "年度途中の加入・脱退は月割と更正通知の確認が必要です。":
        "Partial-year enrollment or departure requires checking proration and revised notices.",
    "高所得の基礎控除額は個別確認が必要です。43万円を固定適用しません。":
        "High-income basic deductions require individual confirmation. A fixed 430,000-yen deduction is not assumed.",
    "18歳未満の所得割の取扱いは通知確認が必要です。":
        "Income-based premiums for members under 18 require checking the notice.",
    "1円未満の年額端数処理を当年度通知書で確認してください。納付期の10円端数処理を流用しません。":
        "Check the fiscal-year notice for annual fractional-yen rounding. Installment rounding to 10 yen is not reused.",
    "墨田区・令和8年度の通年試算です。正式額は納入通知書を確認してください。":
        "This is a full-year FY2026 Sumida estimate. Check the notice for the official amount.",
    "年額は納付期別額・給与月額ではありません。給与控除額は自動設定しません。":
        "The annual amount is neither an installment nor monthly pay amount. No payroll deduction is set automatically.",
    // Independent night-shift daily allowance base.
    "夜勤日給の計算に含める": "Include in night-shift daily pay calculation",
    "支給額や残業基礎とは別に、この日額手当を夜勤日給の計算基礎に使います。":
        "Independently of payment and the overtime base, include this daily allowance in the night-shift daily pay base.",
    "夜勤日給の計算設定は更新後に利用できます":
        "Night-shift daily pay settings require the server update.",
    "夜勤日給の保存結果を確認できません":
        "Could not verify saved night-shift daily pay settings.",
    "夜勤日給の基礎に使う手当は「夜勤日給の計算に含める」で別に選ぶ":
        "Select allowances for the night-shift daily pay base separately using Include in night-shift daily pay calculation.",
    "勤務月は支払月ではありません。月を選ぶだけでは条件を保存せず、未来の給与や出勤も作成しません。有給対象の設定は日額手当の日数だけに適用し、有給賃金を重ねて加算しません。残業基礎の選択を外しても日額手当の支給自体は残ります。基本日給と選択した日額手当から通常日勤の残業・早出を計算し、月額手当・交通費は基礎に含めません。登録済みの正の直接単価を優先し、0円は自動計算です。会社設定を変更しても個人の明示設定は保持し、確定済み給与は変更しません。予定試算は保存済み条件による通常日勤の総支給見込みで、夜勤・休日出勤は対象外です。税・保険料が未算定の場合は差引額を表示しません。試算から給与の承認・発行・実勤怠の保存は行いません。「夜勤日給の計算に含める」は通常の夜勤日給の基礎だけを選び、有給対象・残業基礎・手当の支給自体とは独立しています。夜勤日給の正の直接単価は優先し、月額手当や交通費は基礎に加えません。予定試算の夜勤・休日対象外という制限は変わりません。":
        "The work month is not the payment month. Selecting a month alone saves no conditions and creates no future payroll or attendance. Paid-leave inclusion changes only daily allowance quantities and does not duplicate paid-leave wages. Excluding an allowance from the overtime base does not remove its payment. Normal-day overtime and early-start pay use basic daily pay and selected daily allowances; monthly allowances and travel expenses are excluded. Saved positive direct rates take priority; zero means automatic calculation. Company settings retain explicit individual settings and do not alter finalized payroll. Forecasts show provisional normal-day gross pay using saved settings; night and holiday work are unsupported. Net pay is not displayed when tax and insurance have not been calculated. Forecasts do not approve or issue payroll or save attendance. Include in night-shift daily pay calculation selects only the regular night-shift daily pay base, independently of paid-leave eligibility, the overtime base and allowance payment. A positive direct night-shift daily rate takes priority; monthly allowances and travel expenses are excluded from the base. Forecasts still exclude night shifts and holiday work.",
    "日額手当ごとの「有給を含める」は支給日数、「残業計算に含める」は残業基礎の選択です。残業基礎から外しても支給額は減りません。適用するのは勤務月で、支払月ではありません。月を選ぶだけでは給与下書きや出勤を作成しません。会社共通の時間数と個人の明示設定を分けて保存し、個人の明示設定や確定済み給与は保持します。予定試算は保存済み条件と入力数量による通常日勤の総支給見込みです。対象は実出勤日数・有給日数・残業時間・早出時間で、夜勤・休日出勤は対象外です。税・保険料が未算定の差引額を0円として表示しません。設定保存と保存しない試算は別のボタンです。給与の承認・発行は行いません。「夜勤日給の計算に含める」は通常の夜勤日給の基礎だけを選び、有給対象・残業基礎・手当の支給自体とは独立しています。夜勤日給の正の直接単価は優先し、月額手当や交通費は基礎に加えません。予定試算の夜勤・休日対象外という制限は変わりません。":
        "Include paid leave controls allowance days; Include in overtime calculation base controls the premium base. Exclusion from the overtime base does not reduce the allowance payment. Settings apply to the month worked, not the payment month. Selecting a month alone creates no payroll draft or attendance. Company hours and explicit individual settings are saved separately, retaining individual settings and finalized payroll. Forecasts show provisional normal-day gross pay using saved settings and entered working days, paid leave days, overtime and early-start hours. Night and holiday work are unsupported. Uncalculated net pay is not shown as zero. Saving conditions and forecasting without saving use separate buttons. Payroll is not approved or issued. Include in night-shift daily pay calculation selects only the regular night-shift daily pay base, independently of paid-leave eligibility, the overtime base and allowance payment. A positive direct night-shift daily rate takes priority; monthly allowances and travel expenses are excluded from the base. Forecasts still exclude night shifts and holiday work.",
    "選択日額手当を含むこの夜勤・休日の割増区分は未対応です。通常の夜勤日給とは分けて確認してください。":
        "This night-shift or holiday premium category with selected daily allowances is unsupported. Review it separately from regular night-shift daily pay.",
    // Version 85 calculation limitations and approvals.
    "承認一覧": "Approvals",
    "承認待ちを確認できません。再読み込みしてください。":
        "Could not load pending approvals. Reload to try again.",
    "この通常日勤の予定試算では、別の支給項目の数量が必要です。未対応項目を省いた金額は表示しません。":
        "This normal-day forecast needs quantities for other earning items. No amount is shown with unsupported items omitted.",
    "家族手当が複数の設定元にあります。重複がないか保存済みの支給項目を確認してください。":
        "Family allowance appears in multiple settings. Check saved earnings for duplicate entries.",
    "選択日額手当の夜勤・休日の割増計算は未対応です。通常日勤と分けて確認してください。":
        "Night-shift and holiday premium calculations with selected daily allowances are unsupported. Review them separately from normal day work.",
    "この予定試算は通常の日給勤務が対象です。給与形態と対象の明細を確認してください。":
        "This forecast supports normal daily-pay work. Check the pay type and selected statement.",
    "予定の数量が対象月の日数・時間の範囲を超えているか、未対応の数量です。入力を確認してください。":
        "Planned quantities exceed the days or hours available in this month, or include unsupported quantities. Check your entries.",
    "予定の金額が計算可能な範囲を超えています。単価と数量を確認してください。":
        "The forecast amount exceeds the supported range. Check rates and quantities.",
    "計算条件が更新されています。保存済みの状態を再読み込みして確認してください。":
        "Calculation settings have changed. Reload and check the saved settings.",
    "確定済みまたは手動計算の給与は、この設定から変更できません。対象月と明細を確認してください。":
        "These settings cannot change finalized or manually calculated payroll. Check the month and statement.",
    "予定試算を完了できません。入力内容と保存済み条件を確認してください。":
        "Could not complete the forecast. Check your entries and saved settings.",
    "計算設定を確認できません。保存済みの状態を再読み込みしてください。":
        "Could not verify calculation settings. Reload the saved settings.",
    // Version 85 work-month formulas and read-only forecasts.
    "1日の時間数": "Hours per day",
    "1日の時間数を0より大きく24以下で入力してください":
        "Enter hours per day greater than 0 and no more than 24.",
    "ログイン状態を確認できません": "Could not verify your sign-in.",
    "予定の内訳を確認できません": "Could not verify the forecast breakdown.",
    "予定の実出勤日数": "Planned working days",
    "予定の控除条件を確認できません": "Could not verify forecast deductions.",
    "予定の数量を0以上の数値で入力してください":
        "Enter planned quantities as numbers of 0 or more.",
    "予定の数量を確認してください": "Check the planned quantities.",
    "予定の早出時間": "Planned early-start hours",
    "予定の有給日数": "Planned paid leave days",
    "予定の残業時間": "Planned overtime hours",
    "予定の注意事項を確認できません": "Could not verify forecast notes.",
    "予定の試算結果": "Provisional forecast results",
    "予定の試算結果を確認できません": "Could not verify forecast results.",
    "予定を試算（保存しない）": "Calculate forecast (do not save)",
    "会社の従業員に適用": "Apply to company employees",
    "会社設定を引き継ぐ": "Use company settings",
    "保存しない予定試算": "Forecast without saving",
    "保存済みの税・保険条件による予定です。確定額ではありません。":
        "This estimate uses saved tax and insurance settings. It is not a finalized amount.",
    "保存済みの計算条件を使った予定です。入力した数量は出勤・給与明細に保存しません。":
        "This forecast uses saved calculation settings. Entered quantities are not saved as attendance or payroll.",
    "個人の明示設定は保持します。協力会社の別手当明細には適用しません。":
        "Explicit individual settings are retained. Separate partner allowance statements are excluded.",
    "個人設定": "Individual settings",
    "勤務月から適用します。支払月ではありません。":
        "Applies from the month worked, not the payment month.",
    "勤務月から適用します。給与の承認・発行はしません。":
        "Applies from the month worked. Payroll is not approved or issued.",
    "勤務月別の計算設定を保存しました": "Calculation settings for this work month were saved.",
    "勤務月別の計算設定を保存しますか？": "Save calculation settings for this work month?",
    "勤務月別の計算設定を保存できません":
        "Cannot save calculation settings for this work month.",
    "勤務月別の計算設定を確認できません":
        "Could not verify calculation settings for this work month.",
    "勤務月別の計算設定・予定試算": "Work-month calculation settings and forecast",
    "基本日給と、選んだ日額手当を割増計算の基礎に使います。月額手当や交通費は含めません。":
        "Basic daily pay and selected daily allowances form the premium calculation base. Monthly allowances and travel expenses are excluded.",
    "従来の設定": "Legacy settings",
    "日勤の予定を試算します。夜勤・休日出勤を含む予定は現在対象外です。":
        "Forecasts cover normal day work. Night shifts and holiday work are currently unsupported.",
    "月別の計算設定": "Monthly calculation settings",
    "税・保険料はこの予定試算では未算定のため、差引額は表示しません。":
        "Tax and insurance are not calculated in this forecast, so net pay is not displayed.",
    "計算中…": "Calculating…",
    "有給を含める": "Include paid leave",
    "残業計算に含める": "Include in overtime calculation base",
    "承認済みの有給も日額手当の対象日数に含めます。":
        "Include approved paid leave in the days eligible for this daily allowance.",
    "支給額は変えず、この日額手当を残業の計算基礎にも使います。":
        "Keep the allowance payment and also include its daily rate in the overtime calculation base.",
    "日額手当の計算設定は更新後に利用できます":
        "Daily allowance calculation settings require the server update.",
    "日額手当の保存結果を確認できません": "Could not verify the saved daily allowance settings.",
    "予定数量と保存済み条件による通常日勤の試算です。税・保険料・差引は未算定です。":
        "This normal-day-work forecast uses planned quantities and saved settings. Tax, insurance, and net pay have not been calculated.",
    "勤務月別の計算設定と予定試算": "Work-month calculation settings and forecast",
    "日額手当の有給対象と残業基礎を分け、勤務月から適用する時間数を設定します。":
        "Choose paid-leave eligibility and overtime-base inclusion separately for daily allowances, and set hours from a selected work month.",
    "個別給与設定 / 勤務月別の計算設定・予定試算":
        "Individual payroll settings / Work-month calculation settings and forecast",
    "支給の日単位で、対象の手当ごとに「有給を含める」と「残業計算に含める」を確認する":
        "Under daily earnings, check Include paid leave and Include in overtime calculation base for each allowance.",
    "計算機ボタンから対象の勤務月を選び、会社共通か個人設定かを確認する":
        "Use the calculator button, select the month worked, and check company or individual scope.",
    "必要な場合だけ1日の時間数を入力し、適用範囲と勤務月を確認して設定を保存する":
        "Only if needed, enter hours per day, verify the scope and work month, and save settings.",
    "予定試算では実出勤日数・有給日数・残業時間・早出時間を入力して「予定を試算（保存しない）」を押す":
        "For a forecast, enter working days, paid leave days, overtime and early-start hours, then select Calculate forecast (do not save).",
    "予定総支給額と注意事項を確認し、戻るで個別給与設定へ戻る":
        "Check provisional gross pay and notes, then go back to individual payroll settings.",
    "日額手当の有給対象・残業基礎と勤務月別の時間数を確認し、保存しない予定試算を行います。":
        "Check paid-leave eligibility, overtime-base inclusion and work-month hours, and forecast without saving.",
    "個別給与設定の計算機ボタンから開きます。":
        "Open using the calculator button in individual payroll settings.",
    "個別給与設定の既存の閲覧・編集権限に従います。会社設定の保存には会社管理の権限が必要です。":
        "Existing individual payroll view and edit permissions apply. Saving company settings requires company management permission.",
    "勤務月は支払月ではありません。月を選ぶだけでは条件を保存せず、未来の給与や出勤も作成しません。有給対象の設定は日額手当の日数だけに適用し、有給賃金を重ねて加算しません。残業基礎の選択を外しても日額手当の支給自体は残ります。基本日給と選択した日額手当から通常日勤の残業・早出を計算し、月額手当・交通費は基礎に含めません。登録済みの正の直接単価を優先し、0円は自動計算です。会社設定を変更しても個人の明示設定は保持し、確定済み給与は変更しません。予定試算は保存済み条件による通常日勤の総支給見込みで、夜勤・休日出勤は対象外です。税・保険料が未算定の場合は差引額を表示しません。試算から給与の承認・発行・実勤怠の保存は行いません。":
        "The work month is not the payment month. Selecting a month alone saves no conditions and creates no future payroll or attendance. Paid-leave inclusion changes only daily allowance quantities and does not duplicate paid-leave wages. Excluding an allowance from the overtime base does not remove its payment. Normal-day overtime and early-start pay use basic daily pay and selected daily allowances; monthly allowances and travel expenses are excluded. Saved positive direct rates take priority; zero means automatic calculation. Company settings retain explicit individual settings and do not alter finalized payroll. Forecasts show provisional normal-day gross pay using saved settings; night and holiday work are unsupported. Net pay is not displayed when tax and insurance have not been calculated. Forecasts do not approve or issue payroll or save attendance.",
    "日額手当ごとの「有給を含める」は支給日数、「残業計算に含める」は残業基礎の選択です。残業基礎から外しても支給額は減りません。適用するのは勤務月で、支払月ではありません。月を選ぶだけでは給与下書きや出勤を作成しません。会社共通の時間数と個人の明示設定を分けて保存し、個人の明示設定や確定済み給与は保持します。予定試算は保存済み条件と入力数量による通常日勤の総支給見込みです。対象は実出勤日数・有給日数・残業時間・早出時間で、夜勤・休日出勤は対象外です。税・保険料が未算定の差引額を0円として表示しません。設定保存と保存しない試算は別のボタンです。給与の承認・発行は行いません。":
        "Include paid leave controls allowance days; Include in overtime calculation base controls the premium base. Exclusion from the overtime base does not reduce the allowance payment. Settings apply to the month worked, not the payment month. Selecting a month alone creates no payroll draft or attendance. Company hours and explicit individual settings are saved separately, retaining individual settings and finalized payroll. Forecasts show provisional normal-day gross pay using saved settings and entered working days, paid leave days, overtime and early-start hours. Night and holiday work are unsupported. Uncalculated net pay is not shown as zero. Saving conditions and forecasting without saving use separate buttons. Payroll is not approved or issued.",
    "2026-11-28改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "This beta edition was revised on 2026-11-28. It will be checked against actual device operation before the final pre-release revision.",
    "2026-11-28改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "This beta edition was revised on 2026-11-28. Internal testing results will inform the final revision of every role manual and brochure before publication.",
    "ベータ版 改訂 2026-11-28": "Beta / Revised 2026-11-28",
    // Version 83 additional localized task guidance.
    "申請を取り下げ": "Application withdrawn",
    "負担先を変更": "Cost allocation changed",
    "申請を変更": "Application changed",
    "担当：{name}": "Reviewer: {name}",
    "負担先：{destination}": "Cost allocated to: {destination}",
    "精算方法：{method}": "Settlement method: {method}",
    "修正前：{description}　{amount}円": "Before: {description}  ¥{amount}",
    "修正後：{description}　{amount}円": "After: {description}  ¥{amount}",
    "メモ：{memo}": "Memo: {memo}",

    // Build 113 display wording only; settlement source keys are unchanged.
    "月次業務支援費精算": "Monthly business support fee settlement",
    "月次業務支援費精算（固定額）": "Monthly business support fee settlement (fixed amount)",
    "月次業務支援費精算の項目名": "Monthly business support fee settlement item name",
    "安全衛生管理及び業務支援に関する費用負担":
        "Cost allocation for occupational safety and health management and business support",
    "月次業務支援費精算：安全衛生管理及び業務支援に関する費用負担":
        "Monthly business support fee settlement: cost allocation for occupational safety and health management and business support",
    "安全衛生管理及び業務支援に関する費用負担を、同じ対象月の支払証明書に反映します。明細連動の金額は毎月計算し、固定額は変更するまで継続します。確定済み帳票は変更しません。":
        "Costs for occupational safety and health management and business support are reflected in the payment certificate for the same month. Statement-linked amounts are calculated each month. Fixed amounts continue until changed. Finalized documents remain unchanged.",

    // Version 83 task pages, help and contract settlement.
    "契約に基づく精算項目": "Contract settlement items",
    "手当明細：本人負担の保険料": "Allowance statement: employee insurance contribution",
    "手当明細：会社負担の保険料": "Allowance statement: employer insurance contribution",
    "手当明細：個別の控除項目": "Allowance statement: individual deduction item",
    "固定額": "Fixed amount",
    "設定を読み込めませんでした。認証と権限を確認して再読み込みしてください。":
        "Could not load settings. Check your sign-in and permissions, then reload.",
    "明細に連動する項目には対象者を選んでください。":
        "Select a person for items linked to a statement.",
    "対象月の明細にある控除項目を選び直してください。":
        "Select a deduction item from the statement for this month again.",
    "設定を保存しました。対象月の手当明細と支払証明書の下書きを再計算してください。":
        "Settings saved. Recalculate the allowance statement and payment certificate drafts for this month.",
    "保存を確認できません。重複操作を避け、再読み込みして設定を確認してください。":
        "The save result is unknown. Do not save again. Reload to check the saved settings.",
    "認証状態が変わりました。画面を開き直してください。":
        "Your authentication changed. Reopen this page.",
    "認証状態が変わりました。開き直してください。": "Your authentication changed. Reopen this page.",
    "{year}年{month}月から適用": "Applies from {year}-{month}",
    "選んだ項目を、同じ対象月の支払証明書に反映します。明細連動の金額は毎月計算し、固定額は変更するまで継続します。確定済み帳票は変更しません。":
        "Selected items are applied to the payment certificate for the same month. Statement-linked amounts are calculated each month. Fixed amounts continue until changed. Finalized documents remain unchanged.",
    "精算元の対象者": "Statement source person",
    "固定額のみ（対象者なし）": "Fixed amounts only (no person)",
    "氏名未設定": "Name not set",
    "対象者を確認してください": "Check the selected person",
    "：{amount}円／月": ": ¥{amount} / month",
    "項目を削除": "Delete item",
    "精算項目を追加": "Add a settlement item",
    "経費・立替金は既存の経費精算設定で対象を指定します。同じ費用をここで重ねて登録しないでください。":
        "Use the existing expense reimbursement settings for expenses and advances. Do not add the same cost again here.",
    "この月からの設定を保存": "Save settings from this month",
    "精算項目の設定": "Settlement item settings",
    "支払証明書に載せる項目名": "Item name on the payment certificate",
    "契約に基づく精算理由": "Contractual settlement reason",
    "理由を入力してください": "Enter a reason",
    "金額の参照元": "Amount source",
    "控除項目を選んでください": "Select a deduction item",
    "毎月の固定額（円）": "Monthly fixed amount (JPY)",
    "この項目を使用": "Use this item",
    "この協力会社に紐づく対象者だけ表示します。対象者を選ばない場合は固定額のみ設定できます。":
        "Only people linked to this partner company are shown. Without a person, you can configure fixed amounts only.",
    "準備率は保存済みの登録内容から計算します。通常の登録画面で保存しても更新されます。必須項目と推奨項目は別に表示し、対象外は計算に含めません。取得できない項目は未確定と表示します。初期準備の完了後はホームの準備カードを非表示にし、案内はメニューから開き直せます。案内を初めからにしても登録データは消えません。 長い入力・設定・詳細は通常ページで開き、左上の「戻る」で前の画面へ戻ります。戻るだけでは保存・登録・承認は行いません。任意の説明は見出しを押して展開・折り畳みできます。短い確認や簡単な選択は小さな確認画面で行います。":
        "Progress is calculated from saved registrations and also updates when you save from regular pages. Required and recommended items are separate; inapplicable items are excluded. Unavailable items remain unknown. The home setup card disappears after initial completion; reopen the guide from the menu. Restarting the guide does not delete saved data. Long forms, settings and details open as full pages. Use Back at the upper left to return. Going back does not save, register or approve anything. Tap an optional explanation heading to expand or collapse it. Short confirmations and simple choices still use small dialogs.",
    "閲覧者という役割だけで、すべての会社情報を開けるわけではありません。開けないカードは管理者へ確認してください。 長い入力・設定・詳細は通常ページで開き、左上の「戻る」で前の画面へ戻ります。戻るだけでは保存・登録・承認は行いません。任意の説明は見出しを押して展開・折り畳みできます。短い確認や簡単な選択は小さな確認画面で行います。":
        "The viewer role does not grant access to all company information. Ask your administrator about cards you cannot open. Long forms, settings and details open as full pages. Use Back at the upper left to return. Going back does not save, register or approve anything. Tap an optional explanation heading to expand or collapse it. Short confirmations and simple choices still use small dialogs.",
    "従業員は一般ユーザーとして招待します。本登録の承認は管理者または承認担当者が行います。サブ管理者への変更と閲覧者の招待は、管理者が「権限付与」から行います。 招待の進捗は緑のゲージと％で確認し、未完了の段階から「次にすること」を確認します。従業員は従業員登録、SKO招待はSKO招待、会社への招待は連携会社登録、閲覧者は閲覧者一覧で確認します。進行中と完了済みを分け、必要な初期設定まで確認できた時だけ完了とします。状態を取得できない場合は完了と判断しません。ログイン前の案内は、許可された招待担当者がサポート文を確認してSMS送信画面を開けます。SMSは自動送信されません。ログイン後は本人の初期準備ガイドも使います。":
        "Employees are invited as Standard users. An Administrator or designated approver approves their registration. Administrators use Permissions to promote employees to Sub-administrators and invite Viewers. Check invitation progress with the green gauge and percentage, then open the unfinished stage to see the next step. Use Employee registration for employees, SKO invitations for SKO invites, Linked companies for company invites, and the viewer list for viewers. In-progress and completed invitations are separate. Completion requires verification of the required initial settings; an unavailable status is not complete. Before the recipient logs in, an authorized inviter can review the support message and open the SMS composer. SMS messages are not sent automatically. After login, the recipient can also use the initial setup guide.",
    "アプリ全体の通知音とグループごとの設定は別です。会社共通の設定と本人の表示設定も区別します。表示される管理・マスター専用項目は既存の役割と権限に従います。説明書・パンフレットはベータ版で、機能ごとに更新します。 長い入力・設定・詳細は通常ページで開き、左上の「戻る」で前の画面へ戻ります。戻るだけでは保存・登録・承認は行いません。任意の説明は見出しを押して展開・折り畳みできます。短い確認や簡単な選択は小さな確認画面で行います。":
        "App notification sounds and per-group settings are separate. Company-wide settings are also separate from personal display preferences. Management and Master-only items follow existing roles and permissions. Manuals and the brochure are beta documents updated by feature. Long forms, settings and details open as full pages. Use Back at the upper left to return. Going back does not save, register or approve anything. Tap an optional explanation heading to expand or collapse it. Short confirmations and simple choices still use small dialogs.",
    "本人の打刻、日報確定、管理用の勤怠確認は別です。指定された給与確認者は、閲覧できる対象の明細を確認します。 全員一覧では週間の各日に出勤した人の表示用の名字を詰めて表示し、同じ名字は下の名前の1文字で区別します。名前を押すと勤務区分・現場・残業・早出・手当の詳細を確認できます。人数が多い日は折り畳みを展開します。月内は上下にスクロールし、開いた時は当日付近を表示します。個人の週間表は左右スワイプで週を切り替えます。協力会社の従業員も権限の範囲で同じ週間表示から確認できます。":
        "Personal clocking, report finalization and management attendance review are separate. Assigned payroll reviewers check payslips they are authorized to view. The all-worker weekly view packs the configured surnames into each day; one given-name character distinguishes matching surnames. Tap a name for the shift category, site, overtime, early work and allowances. Expand crowded days to see more names. Scroll vertically through the month; the view initially shows the area around today. Swipe left or right in an individual weekly view to change weeks. Subcontractor employees use the same weekly presentation within your permissions.",
    "会社住所から地図、電話番号から電話発信画面を開けます。使用中の会社は削除せず理由を確認します。協力会社の支払証明書単価は支払証明書設定です。契約金額、現場請求単価、社員給与単価は別の設定です。 連携会社登録で協力会社名を押し、「手当明細」を開きます。個別給与設定・保険料設定・共通手当設定は表示される権限の範囲で利用します。手当明細は保存済みの出勤日数と日額から計算し、残業・早出・追加手当を含めません。対象月の保険料設定を確認して下書きを生成します。10月・11月の履歴再計算は設定の「協力会社の特例登録」から行います。12月以降は手当明細ページから対象月の下書きを生成します。承認済み・確定済みの原本は保持します。":
        "Tap the company address for a map or a phone number for the dialing screen. If a company is in use, review the reason it cannot be deleted. Subcontractor payment certificate rates are set in Payment certificate settings. Contract amounts, site billing rates and employee pay rates are separate settings. Select the subcontractor in Linked companies and open Allowance statements. Individual payroll, insurance and common allowance settings remain subject to the displayed permissions. The allowance uses saved attendance units and the daily rate, excluding overtime, early work and additional allowances. Check the selected month’s insurance settings before generating a draft. Historical October and November recalculation is available under Settings, Special subcontractor registration. From December onward, generate the selected month’s draft on the allowance page. Approved and finalized originals are preserved.",
    "登録済み協力会社は出勤なしの空欄プレビューも開けます。月次のプレビューだけでは出勤・支払記録を作りません。一方、双方が最新版を確認した現場別合意は、未作成なら開いた時に合意帳票を初めて確定保存します。保存済みの金額と会社情報は保持し、月次合計へ加算しません。 「契約に基づく精算項目」では、対象会社・適用開始月・精算理由を確認し、本人負担保険料、会社負担保険料、明細の個別控除、固定額から参照元を選びます。明細に連動する場合は表示された対象者を選び、固定額のみなら対象者なしも選べます。個別の合意内容を記録する機能で、契約の法的適否を保証するものではありません。設定の保存と対象月の明細・支払証明書の下書き再計算は別です。参照元が未作成・古い版・計算保留の場合は元の明細を確認し、0円で完了と判断しません。経費・立替金や既に収受した会費を重ねて登録せず、確定済み帳票は変更しません。":
        "Registered Subcontractors can open a blank preview even with no attendance. A monthly preview does not create attendance or payment records. A site-specific agreement whose latest version is confirmed by both parties is finalized and saved on first opening if not already created. Saved amounts and company details are retained and are not added to monthly totals. In Contract-based settlement items, check the company, effective month and agreed reason, then choose employee insurance, employer insurance, an individual statement deduction, or a fixed amount as the source. For statement-linked items, select an available recipient; fixed-only settings can have no recipient. This records individual agreements and does not guarantee their legal validity. Saving settings and recalculating the month’s statement and payment certificate drafts are separate actions. If a source is missing, outdated or blocked, review the source statement rather than treating zero as completion. Do not duplicate expenses, advances or membership fees already collected. Finalized documents are not changed.",
    "出勤表一覧は「開けない」「閲覧のみ」の2つから選びます。勤務の登録・変更・取消はこのカードでは行えず、別の編集権限と承認手順に従います。 全員一覧では週間の各日に出勤した人の表示用の名字を詰めて表示し、同じ名字は下の名前の1文字で区別します。名前を押すと勤務区分・現場・残業・早出・手当の詳細を確認できます。人数が多い日は折り畳みを展開します。月内は上下にスクロールし、開いた時は当日付近を表示します。個人の週間表は左右スワイプで週を切り替えます。協力会社の従業員も権限の範囲で同じ週間表示から確認できます。":
        "Choose No access or Read only for Attendance list. This card does not register, change or cancel attendance; those actions follow separate editing permissions and approval procedures. The all-worker weekly view packs the configured surnames into each day; one given-name character distinguishes matching surnames. Tap a name for the shift category, site, overtime, early work and allowances. Expand crowded days to see more names. Scroll vertically through the month; the view initially shows the area around today. Swipe left or right in an individual weekly view to change weeks. Subcontractor employees use the same weekly presentation within your permissions.",
    "閲覧のみでは登録状況を確認します。編集可の場合に名前と電話番号を登録し、本人専用の招待を作成・更新できます。本登録の承認は管理者または指定された承認担当者が行います。役割やカード権限の変更は管理者の権限付与から行います。 招待の進捗は緑のゲージと％で確認し、未完了の段階から「次にすること」を確認します。従業員は従業員登録、SKO招待はSKO招待、会社への招待は連携会社登録、閲覧者は閲覧者一覧で確認します。進行中と完了済みを分け、必要な初期設定まで確認できた時だけ完了とします。状態を取得できない場合は完了と判断しません。ログイン前の案内は、許可された招待担当者がサポート文を確認してSMS送信画面を開けます。SMSは自動送信されません。ログイン後は本人の初期準備ガイドも使います。":
        "View access shows registration status. Edit access permits entering a name and phone number and creating or regenerating a personal invitation. Administrators or assigned approvers approve initial registration. Administrators change roles and card access from Permissions. Check invitation progress with the green gauge and percentage, then open the unfinished stage to see the next step. Use Employee registration for employees, SKO invitations for SKO invites, Linked companies for company invites, and the viewer list for viewers. In-progress and completed invitations are separate. Completion requires verification of the required initial settings; an unavailable status is not complete. Before the recipient logs in, an authorized inviter can review the support message and open the SMS composer. SMS messages are not sent automatically. After login, the recipient can also use the initial setup guide.",
    "閲覧者も指定されたカードが編集可なら数値などを保存できます。カードの編集可は、承認担当者への指定や本人写真の変更承認を追加するものではありません。会社機能のONだけで権限は増えません。 招待の進捗は緑のゲージと％で確認し、未完了の段階から「次にすること」を確認します。従業員は従業員登録、SKO招待はSKO招待、会社への招待は連携会社登録、閲覧者は閲覧者一覧で確認します。進行中と完了済みを分け、必要な初期設定まで確認できた時だけ完了とします。状態を取得できない場合は完了と判断しません。ログイン前の案内は、許可された招待担当者がサポート文を確認してSMS送信画面を開けます。SMSは自動送信されません。ログイン後は本人の初期準備ガイドも使います。":
        "A viewer can save figures when granted edit access to that card. Edit access does not assign the viewer as an approver or grant approval of personal-photo changes. Enabling a company feature does not add permission. Check invitation progress with the green gauge and percentage, then open the unfinished stage to see the next step. Use Employee registration for employees, SKO invitations for SKO invites, Linked companies for company invites, and the viewer list for viewers. In-progress and completed invitations are separate. Completion requires verification of the required initial settings; an unavailable status is not complete. Before the recipient logs in, an authorized inviter can review the support message and open the SMS composer. SMS messages are not sent automatically. After login, the recipient can also use the initial setup guide.",
    "「招待と利用案内をコピー」で、代表者に渡す招待リンクと端末別案内をまとめてコピーできます。受け取った代表者は招待元・区分・開始月を確認し、「承認して連携する」を押します。双方が「連携会社登録」で連携済みを確認してください。会社名・会社電話番号・代表者氏名・代表者電話番号・郵便番号・住所・メール・法人番号・備考を確認/編集できます。住所を押すと地図、会社・代表者の電話番号や備考内の電話番号を押すと電話発信画面が開きます。削除はDB上で参照がない場合だけ完了します。現場・請求書などで使用中の場合は削除せず、使用中の理由を表示します。現場側で別の取引先へ付け替え、請求書等からも参照がなくなった後に削除できます。SKO連携中の会社は先に連携解除が必要です。 連携会社登録で協力会社名を押し、「手当明細」を開きます。個別給与設定・保険料設定・共通手当設定は表示される権限の範囲で利用します。手当明細は保存済みの出勤日数と日額から計算し、残業・早出・追加手当を含めません。対象月の保険料設定を確認して下書きを生成します。10月・11月の履歴再計算は設定の「協力会社の特例登録」から行います。12月以降は手当明細ページから対象月の下書きを生成します。承認済み・確定済みの原本は保持します。":
        "Copy invitation and guidance copies the invitation link and device instructions together for the representative. The recipient checks the inviter, category and starting month, then taps Approve and link. Both parties should verify Linked in Linked companies. Review or edit the company name and phone, representative name and phone, postal code, address, email, corporate number and notes. Tap an address for maps, or a company, representative or note phone number for dialing. Deletion succeeds only when there are no database references. If sites or invoices use the company, the reason is shown and deletion is stopped. Reassign sites to another Client and remove all other references before deleting. An SKO-linked company must be unlinked first. Select the subcontractor in Linked companies and open Allowance statements. Individual payroll, insurance and common allowance settings remain subject to the displayed permissions. The allowance uses saved attendance units and the daily rate, excluding overtime, early work and additional allowances. Check the selected month’s insurance settings before generating a draft. Historical October and November recalculation is available under Settings, Special subcontractor registration. From December onward, generate the selected month’s draft on the allowance page. Approved and finalized originals are preserved.",
    "会社名・会社電話番号・代表者氏名・代表者電話番号・郵便番号・住所・メール・法人番号・備考を確認/編集できます。住所を押すと地図、会社・代表者の電話番号や備考内の電話番号を押すと電話発信画面が開きます。1日単価・月単価・平米単価・請負金額を設定できます。削除時は確認画面を表示し、関連契約設定も削除されます。SKO未連携の協力会社でも支払証明書の計算対象にできます。後からSKO連携する場合は同一会社であることを確認して統合します。 「契約に基づく精算項目」では、対象会社・適用開始月・精算理由を確認し、本人負担保険料、会社負担保険料、明細の個別控除、固定額から参照元を選びます。明細に連動する場合は表示された対象者を選び、固定額のみなら対象者なしも選べます。個別の合意内容を記録する機能で、契約の法的適否を保証するものではありません。設定の保存と対象月の明細・支払証明書の下書き再計算は別です。参照元が未作成・古い版・計算保留の場合は元の明細を確認し、0円で完了と判断しません。経費・立替金や既に収受した会費を重ねて登録せず、確定済み帳票は変更しません。":
        "Review or edit the company name and phone, representative name and phone, postal code, address, email, corporate number and notes. Tap addresses for maps and company, representative or note phone numbers for dialing. Set daily, monthly, per-square-meter and fixed contract amounts. Deletion requires confirmation and also removes related contract settings. Subcontractors without an SKO link can still be included in payment certificate calculations. If linking later, verify that it is the same company before merging. In Contract-based settlement items, check the company, effective month and agreed reason, then choose employee insurance, employer insurance, an individual statement deduction, or a fixed amount as the source. For statement-linked items, select an available recipient; fixed-only settings can have no recipient. This records individual agreements and does not guarantee their legal validity. Saving settings and recalculating the month’s statement and payment certificate drafts are separate actions. If a source is missing, outdated or blocked, review the source statement rather than treating zero as completion. Do not duplicate expenses, advances or membership fees already collected. Finalized documents are not changed.",
    "協力会社を選んで保存済みの単価・計算式・手当・福利厚生費率・消費税率を確認します。閲覧のみでは数値を保存・変更できません。編集可の場合だけ単価や名称付き手当を保存し、対象の自動下書きへ反映します。0円の単価は自動計算を使い、1円以上の直接入力を優先します。設定プレビューは未保存の試算として表示し、保存済み支払証明書と区別します。会社間の交渉・確認と別添書類の作成は別のカード・責任に従います。 「契約に基づく精算項目」では、対象会社・適用開始月・精算理由を確認し、本人負担保険料、会社負担保険料、明細の個別控除、固定額から参照元を選びます。明細に連動する場合は表示された対象者を選び、固定額のみなら対象者なしも選べます。個別の合意内容を記録する機能で、契約の法的適否を保証するものではありません。設定の保存と対象月の明細・支払証明書の下書き再計算は別です。参照元が未作成・古い版・計算保留の場合は元の明細を確認し、0円で完了と判断しません。経費・立替金や既に収受した会費を重ねて登録せず、確定済み帳票は変更しません。":
        "Select a subcontractor to inspect saved rates, formulas, allowances, welfare and tax rates. View access cannot save or change figures. Edit access permits saving rates and named allowances for the affected automatic drafts. A zero rate uses the formula; a direct rate of at least one yen takes precedence. Settings previews are unsaved estimates, distinct from saved payment certificates. Company negotiations, confirmations and appendix creation follow their separate cards and responsibilities. In Contract-based settlement items, check the company, effective month and agreed reason, then choose employee insurance, employer insurance, an individual statement deduction, or a fixed amount as the source. For statement-linked items, select an available recipient; fixed-only settings can have no recipient. This records individual agreements and does not guarantee their legal validity. Saving settings and recalculating the month’s statement and payment certificate drafts are separate actions. If a source is missing, outdated or blocked, review the source statement rather than treating zero as completion. Do not duplicate expenses, advances or membership fees already collected. Finalized documents are not changed.",
    "閲覧のみでは保存済みの支払証明書を会社・月ごとに確認し、同じPDFをプレビュー・印刷・共有します。閲覧だけで自動再計算や未作成帳票の保存は行いません。設定プレビューは編集可の場合に未保存の試算として開きます。カード利用者向けの現場合意は保存済み帳票だけを開き、未作成の場合は管理者へ確認します。管理者は既存の作成・会社設定・角印・承認者設定の手続きを利用します。編集可だけで現場合意の作成や会社間の確認を許可しません。金額や元の会社情報を保持し、月次合計へ重複加算しません。別添は注文・請書で許可された保存済みの注文書だけを追加し、未保存の既定文面から自動生成しません。経費の差引方向と保存済みの帳票版を確認し、旧帳票を推測で反転しません。 「契約に基づく精算項目」では、対象会社・適用開始月・精算理由を確認し、本人負担保険料、会社負担保険料、明細の個別控除、固定額から参照元を選びます。明細に連動する場合は表示された対象者を選び、固定額のみなら対象者なしも選べます。個別の合意内容を記録する機能で、契約の法的適否を保証するものではありません。設定の保存と対象月の明細・支払証明書の下書き再計算は別です。参照元が未作成・古い版・計算保留の場合は元の明細を確認し、0円で完了と判断しません。経費・立替金や既に収受した会費を重ねて登録せず、確定済み帳票は変更しません。":
        "With view access, inspect saved payment certificates by company and month, then preview, print or share the same PDF. Viewing does not recalculate or save missing documents. Edit access can open settings previews as unsaved estimates. Card users can open only saved site-agreement documents; ask an administrator if a copy has not been created. Administrators retain the existing creation, company settings, seals and approver-setting procedures. Edit access alone does not authorize creating site agreements or confirming them between companies. Saved amounts and original company details are retained and are not added to monthly totals again. Only permitted saved orders from Orders and acceptances are appended; defaults never generate unsaved appendices automatically. Check expense direction and the saved document revision; legacy statements are never reversed by assumption. In Contract-based settlement items, check the company, effective month and agreed reason, then choose employee insurance, employer insurance, an individual statement deduction, or a fixed amount as the source. For statement-linked items, select an available recipient; fixed-only settings can have no recipient. This records individual agreements and does not guarantee their legal validity. Saving settings and recalculating the month’s statement and payment certificate drafts are separate actions. If a source is missing, outdated or blocked, review the source statement rather than treating zero as completion. Do not duplicate expenses, advances or membership fees already collected. Finalized documents are not changed.",
    "画面右側の「？」は少し長めに長押しして好きな位置へ移動できます。タップすると現在画面の説明が最初に出ます。検索欄には「出勤」「日報」「チャット」「給与」「現場」などの機能名を入力して使い方を探せます。 説明書とパンフレットは「ベータ版」の機能別目次から開けます。全体のPDFと各機能だけのPDFを選べます。内容に応じてページを増やし、新しい機能は章を追加します。画面の操作が変わった場合は、その章と「？」の説明を更新します。 長い入力・設定・詳細は通常ページで開き、左上の「戻る」で前の画面へ戻ります。戻るだけでは保存・登録・承認は行いません。任意の説明は見出しを押して展開・折り畳みできます。短い確認や簡単な選択は小さな確認画面で行います。":
        "Press and hold the ? button on the right to move it. Tap it to see help for the current screen. Search for a feature such as attendance, daily reports, chat, payroll or sites. Open the beta manuals and brochure from their feature contents. Choose the complete PDF or a PDF for one feature. Pages expand to fit the content, and new features are added as chapters. When an operation changes, its chapter and ? help are updated. Long forms, settings and details open as full pages. Use Back at the upper left to return. Going back does not save, register or approve anything. Tap an optional explanation heading to expand or collapse it. Short confirmations and simple choices still use small dialogs.",
    "本人と管理側の社員資格は同じカードで表示します。画面下の「資格を登録」から初回の資格情報を登録できます。登録済み資格の表面・裏面・追加写真は確認できます。管理側の登録済み内容・写真の直接変更と資格削除は停止中です。登録後の変更には承認が必要です。変更申請の準備が整うまで編集できません。写真が空の場合の追加も登録後の変更に含みます。本人の既存変更申請、資格マスター、原本確認・提出状態の確認、既存の権限は維持します。資格登録と資格マスター追加は通常ページで開き、キーボード表示中も入力欄をスクロールできます。左上の「戻る」だけでは登録しません。":
        "Personal and management qualification lists use the same cards. Use Register qualification at the bottom for initial details. Saved front, back and additional photos can be viewed. Management-side direct changes to registered details or photos and qualification deletion are currently disabled. Post-registration changes require approval and cannot be edited until change requests are ready. Adding a missing photo also counts as a change. Existing personal change requests, qualification master data, original-document and submission checks, and permissions remain available. Qualification registration and qualification-master creation now open as full pages. You can scroll with the keyboard open. Back alone does not register the form.",

    "手当明細": "Allowance statements",
    "手当明細書": "Allowance statement",
    "保険料設定": "Insurance settings",
    "共通手当設定": "Common allowance settings",
    "その他の操作": "More actions",
    "住所・連絡先・登録内容を確認": "View the address, contacts and company details",
    "自社から支給する手当の明細・金額・保険料を確認":
        "View allowances paid by your company, amounts and insurance",
    "日給単価・契約条件を確認・変更": "View or change daily rates and contract terms",
    "この会社の登録を案内": "Help this company register",
    "相手会社から受け取った書類を確認": "View documents received from this company",
    "取引会社への注文請書を作成": "Create an order acceptance for this customer",
    "協力会社への注文書を作成": "Create an order for this subcontractor",
    "共有する従業員や情報の範囲を設定": "Select the employees and information to share",
    "登録済みの連絡先などを修正": "Edit registered contact details",
    "取引会社・協力会社の区分を変更": "Change customer or subcontractor categories",
    "取引・協力・共有の関係を選択": "Choose customer, subcontractor or shared relationships",
    "現場で使用する会社の区分を設定": "Set the company category used at sites",
    "現場設定と会社契約の適用元を確認":
        "Check whether site settings or company contracts apply",
    "この会社の登録を削除する前に確認": "Review before removing this company",
    "この手当明細は出勤日数×日額で計算します。日勤・夜勤・休日は同じ日額で、残業・早出・追加手当は含めません。保険料・税は対象月の設定を使います。10月・11月の日額は4,500円を保持し、12月以降は保存した日額を使います。":
        "This allowance is attendance units multiplied by the daily rate. Day, night and holiday work use the same rate; overtime, early work and additional allowances are excluded. Insurance and tax use the selected month’s settings. October and November retain ¥4,500 per unit; December onward uses the saved daily rate.",
    "12月以降の日額": "Daily rate from December",
    "自社から支給する手当の日額・対象者別の設定":
        "Daily allowance rate and individual settings for this recipient",
    "対象者の加入条件・標準報酬月額・適用月":
        "Insurance enrollment, standard monthly remuneration and effective month",
    "発行元会社全体の共通設定です。この協力会社専用の設定ではありません。":
        "These settings apply across the issuing company, rather than only to this subcontractor.",
    "手当明細の下書きを生成": "Generate allowance draft",
    "この月の手当明細はまだありません。出勤と設定を確認して下書きを生成してください。":
        "There is no allowance statement for this month. Check attendance and settings, then generate a draft.",
    "選択月の保存済み出勤と設定から再計算します。支払証明書の下書きも合わせて更新します。承認済み明細は保持します。":
        "Recalculate the selected month from saved attendance and settings. The payment certificate draft is updated as well. Approved originals are preserved.",
    "生成結果を確認できません。続けて生成せず、再読み込みで保存状態を確認してください。":
        "The result could not be verified. Reload to check the saved state before generating again.",
    "下書きの生成結果を保存しました。内容を確認してください。":
        "The draft result was saved. Review its contents.",
    "未確認の計算条件があります。": "Some calculation conditions need review.",
    "この会社には手当明細の設定がありません。対象者との紐付けを確認してください。":
        "This company has no allowance setup. Check the recipient mapping.",
    "手当明細を確認できません。権限と接続状態を確認して再読み込みしてください。":
        "Allowance statements could not be verified. Check your access and connection, then reload.",
    "共有出勤の署名・確定・利用許可を確認してください。":
        "Check the signatures, finalization and access permission for shared attendance.",
    "確定・承認中の手当明細を保持しているため再生成できません。":
        "The finalized or approval-in-progress allowance statement is preserved and cannot be regenerated.",
    "確定済みの支払明細を保持しています。": "The finalized payment statement is preserved.",
    "手当計算と出勤根拠の照合が必要です。":
        "Reconcile the allowance calculation with its attendance evidence.",
    "社会保険・会費と支払計算の照合が必要です。":
        "Reconcile social insurance and membership fees with the payment calculation.",
    "計算条件の確認が必要": "Calculation conditions need review",
    "計算条件を確認して再読み込みしてください。": "Check the calculation conditions, then reload.",
    "10月・11月は保存済みの手当明細を表示します。再計算は設定の「協力会社の特例登録」から行います。":
        "October and November show saved allowance statements. To recalculate them, use One-time partner registration in Settings.",
    "協力会社の特例登録": "One-time partner registration",
    "対象3社の準備・検証・本人への引き継ぎ":
        "Prepare and test the three companies, then hand them to their representatives",
    "確認して進む": "Confirm and continue",
    "今回の対象2社だけを準備します。過去の出勤・給与はここでは移行しません。":
        "Prepare only the two designated companies. Past attendance and payroll are not migrated here.",
    "検証用ログインの割り当て待ち": "Waiting for test account assignment",
    "iPhoneでの受領待ち": "Waiting to be accepted on iPhone",
    "検証中": "Testing",
    "社長ご本人の受領待ち": "Waiting for the representative to accept",
    "社長ご本人の受領済み": "Accepted by the representative",
    "準備を中止": "Preparation cancelled",
    "会社の準備待ち": "Waiting for company preparation",
    "状態を確認してください。": "Check the current status.",
    "登録済みの検証番号（末尾0001）に、この会社を受け取る権限を割り当てます。社長本人の登録完了にはなりません。":
        "Allow the registered test number ending in 0001 to accept this company. This does not complete registration for its representative.",
    "末尾0001に検証用の会社を割り当てる":
        "Assign the test company to the number ending in 0001",
    "すみだとの検証用連携を解除します。出勤や履歴は残します。":
        "Disconnect the test link with Sumida. Attendance and history will be kept.",
    "検証用の連携を解除する": "Disconnect the test company link",
    "検証用アカウントの管理権限とログインを終了し、社長ご本人の受領待ちにします。連携中は先に解除してください。":
        "End administrator access and sessions for the test account, leaving the company ready for its representative. Disconnect any company link first.",
    "検証を終了して本人の受領待ちにする": "End testing and prepare for the representative",
    "操作を完了できません。検証番号の登録・会社連携・最新の準備状況を確認してください。":
        "Could not complete the action. Check test number registration, company links, and the latest preparation status.",
    "{company}を受け取る": "Accept {company}",
    "代表者：{name}": "Representative: {name}",
    "準備済みの会社を受け取る": "Accept a prepared company",
    "会社を新しく作り直す必要はありません。受け取る会社を確認してください。":
        "You do not need to create the company again. Check the company you are accepting.",
    "検証用の管理者として、この会社を開きます。社長ご本人の登録完了にはなりません。":
        "Open this company as a test administrator. This does not complete registration for its representative.",
    "この会社を管理者として受け取ります。準備済みの会社と実績を引き継ぎます。":
        "Accept this company as its administrator, keeping the prepared company and its records.",
    "検証用登録・本人未受領": "Test registration — not yet accepted by the representative",
    "本人の受領待ち": "Ready for the representative to accept",
    "会社の準備を進めています。": "The company is being prepared.",
    "検証用の会社を開く": "Open the test company",
    "この会社を受け取る": "Accept this company",
    "確認して受け取る": "Confirm and accept",
    "受領できませんでした。再読み込みして、ログインと準備状況を確認してください。":
        "Could not accept the company. Reload and check your sign-in and preparation status.",
    "請求書を再読み込みしてください": "Reload the invoice",
    "請書を確認して作成を再開": "Review and resume the acceptance",
    "ログインし直したため、内容と自社印を確認してください。":
        "Review the contents and your company seal after signing in again.",
    "この内容で請書を作成し、注文元へ返信します":
        "Create this acceptance and send it to the ordering company.",
    "確認して請書を作成・返信": "Confirm, create and reply",
    "前の作成処理を停止しました。内容と自社印を確認して再開できます。":
        "The previous generation was stopped. Review the contents and your company seal to resume.",
    "請書の作成再開情報を確認できません。":
        "The acceptance generation recovery could not be verified.",
    "請書の内容と自社印を確認できません。":
        "The acceptance contents and your company seal could not be verified.",
    "請書の作成再開情報が変わりました。":
        "The acceptance generation recovery information has changed.",
    "請書の作成を再開できません。": "Acceptance generation could not be resumed.",
    "請書の保存結果を確認できません。": "Could not verify the saved acceptance.",
    "承認後、請書の作成前にログインし直した場合は、内容と自社印を確認して再開する":
        "If you sign in again after approval but before creating the acceptance, review the contents and your company seal to resume.",
    "経費の変更後に再読み込みの案内が出たら、一覧に戻って最新の請求書を開く":
        "If asked to reload after expenses change, return to the list and open the latest invoice.",
    "経費申請が変更・削除されました。一覧に戻り、最新の請求書を読み込んでください。":
        "An expense was changed or deleted. Return to the list and load the latest invoice.",
    "一覧に戻って再読み込み": "Return to list and reload",
    "この注文の入力は変更済みです。": "This order's input has already changed.",
    "この注文の共有結果は保管済みです。再送せず保存状態を確認してください。":
        "This order's sending result is already saved. Check the saved status before trying again.",
    "不明な共有処理の元記録を保持しています。":
        "The original request record is being retained while the sending result is unknown.",
    "会社・本人・現場を確認できません。": "Could not verify the company, user and site.",
    "会社・現場を確認してください。": "Check the company and site.",
    "保存された原本を確認できません。": "Could not verify the saved original.",
    "保存された注文の識別情報を確認できません。": "Could not verify the saved order's identity.",
    "保存された注文書とPDFが一致しません。": "The saved order and PDF do not match.",
    "保存した注文書の内容を確認できません。": "Could not verify the saved order's contents.",
    "保存した注文書の変更状態を確認できません。":
        "Could not verify the saved order's change status.",
    "保存した注文確認を照合できません。": "Could not verify the saved order confirmation.",
    "保存中の注文が一致しません。再送せず状態を確認してください。":
        "The order being saved does not match. Check its status before trying again.",
    "保存原本と押印内容を照合できません。":
        "Could not verify the saved original against the confirmed company seal.",
    "保存原本のPDFが一致しません。共有せず状態を確認してください。":
        "The saved original's PDF does not match. Check its status before sending.",
    "保存原本の会社・注文が一致しません。":
        "The saved original's company or order does not match.",
    "保存原本の照合情報が一致しません。":
        "The saved original's verification details do not match.",
    "保存原本の確認情報が一致しません。":
        "The saved original's confirmation details do not match.",
    "保存原本の自社名と角印が一致しません。":
        "The company name and seal in the saved original do not match.",
    "保存原本の自社角印を確認できません。":
        "Could not verify your company seal in the saved original.",
    "保存済み原本を確認できません。閉じて開き直してください。":
        "Could not verify the saved original. Close and reopen this page.",
    "保存状態が変わりました。": "The saved status has changed.",
    "保存状態の識別情報を確認できません。": "Could not verify the identity of the saved request.",
    "元の注文確認が不足・不一致です。記録を保持してください。":
        "The original order confirmation is missing or does not match. Keep the request record.",
    "元の注文記録が不足・不一致です。記録を保持して照会してください。":
        "The original order record is missing or does not match. Keep it and check the status.",
    "入力項目を確認してください。": "Check the input fields.",
    "共有先への保存結果が未確認です。元の注文記録を保持してください。":
        "Saving to the recipient is unconfirmed. Keep the original order record.",
    "共有結果が未解決です。再送せず状態を照会してください。":
        "The sending result is unresolved. Check the status before trying again.",
    "共有結果が未解決です。再送せず状態を確認してください。":
        "The sending result is unresolved. Check the status before trying again.",
    "共有結果が未解決です。再送せず確認してください。":
        "The sending result is unresolved. Check it before trying again.",
    "共有結果と元の注文確認が一致しません。":
        "The sending result does not match the original order confirmation.",
    "共有結果の保管が未確認です。状態を再照会してください。":
        "Saving the sending result is unconfirmed. Check the status again.",
    "共有結果の保管を確認できません。元の記録を保持しています。":
        "Could not verify that the sending result was saved. The original record is being retained.",
    "共有結果の保管記録が不明です。": "The saved record of the sending result is unknown.",
    "共有結果の保管記録が不明です。原記録を保持してください。":
        "The saved record of the sending result is unknown. Keep the original record.",
    "共有結果の保管記録が不明です。原記録を保持して照会してください。":
        "The saved record of the sending result is unknown. Keep the original record and check the status.",
    "共有結果の識別情報が不明です。": "The sending result's identity is unknown.",
    "内容の変更を検出しました。記録を保持して確認してください。":
        "A change was detected. Keep the request record and check the details.",
    "別の共有結果が保管されています。上書きしません。":
        "A different sending result is already saved. It will not be overwritten.",
    "原本が変わりました。": "The original has changed.",
    "原本はまだ確認できません。": "The original cannot be verified yet.",
    "原本・共有の元記録が一致しません。":
        "The original and sending request records do not match.",
    "変更前の状態を保持できません。": "Could not retain the state before the changes.",
    "変更履歴が変わりました。": "The change history has changed.",
    "変更履歴を保持できません。": "Could not retain the change history.",
    "変更状態が変わりました。": "The change status has changed.",
    "変更結果を保持できません。": "Could not retain the change result.",
    "履歴の保存版が変わりました。": "The saved history version has changed.",
    "承認前の保存状態を保持できません。": "Could not retain the saved status before approval.",
    "承認結果を保持できません。": "Could not retain the approval result.",
    "押印確認の結果は未確認です。再実行せず記録を保持しています。":
        "Confirmation of the company seal is unverified. The request record is being retained without retrying.",
    "注文の会社・本人・現場を確認できません。":
        "Could not verify the order's company, user and site.",
    "注文の会社・現場・契約条項を確認できません。":
        "Could not verify the order's company, site and contract terms.",
    "注文の保存・共有結果を照合できません。再送せず状態を確認してください。":
        "Could not verify the order's saving and sending result. Check the status before trying again.",
    "注文の保存情報を確認できません。": "Could not verify the saved order information.",
    "注文の保存結果が一致しません。再送せず状態を確認してください。":
        "The order's save result does not match. Check the status before trying again.",
    "注文の未確認状態を照合できません。": "Could not verify the order's unconfirmed status.",
    "注文の本人・会社・保存段階を確認できません。":
        "Could not verify the order's user, company and saved stage.",
    "注文の本人・会社・現場を確認できません。":
        "Could not verify the order's user, company and site.",
    "注文の照合情報を保存できません。": "Could not save the order's verification details.",
    "注文の確認情報が変わりました。": "The order's confirmation details have changed.",
    "注文の確認情報を保存できません。": "Could not save the order's confirmation details.",
    "注文の確認情報を照合できません。": "Could not verify the order's confirmation details.",
    "注文の結果を確認できません。再送せず状態を確認してください。":
        "Could not verify the order result. Check the status before trying again.",
    "注文の識別情報を確認できません。": "Could not verify the order's identity.",
    "注文前の保存状態を保持できません。":
        "Could not retain the saved status before placing the order.",
    "注文書のページ数を確認できません。": "Could not verify the number of pages in the order.",
    "注文書の利用状態を確認できません。": "Could not verify the order's availability.",
    "注文書を表示できません。": "Could not display the order.",
    "現場・ログイン状態を確認してください。": "Check the site and your login status.",
    "画面が閉じられました。": "The page was closed.",
    "結果の保存を確認できません。": "Could not verify that the result was saved.",
    "通知の保存対象を確認できません。": "Could not verify the notification's saved target.",
    "通知の対象を確認できません。": "Could not verify the notification's target.",
    "保存された注文書を選択": "Select a saved order",
    "保存された注文書を選択してください。": "Select a saved order.",
    "保存した注文の原本・共有状態を確認できます。":
        "You can check the saved order's original and sending status.",
    "保存済み原本と共有先・条件を確認してください。": "Check the saved original, recipient and terms.",
    "前の変更結果を確認してください。": "Check the result of the previous change.",
    "前の承認結果を確認してください。": "Check the result of the previous approval.",
    "前の注文の結果を確認してください。": "Check the result of the previous order.",
    "変更の保存結果を確認してください。": "Check whether the changes were saved.",
    "変更前の注文書を確認してください。": "Check the order before the changes.",
    "工事名称": "Work name",
    "工事名称・場所を入力してください。": "Enter the work name and location.",
    "工事場所": "Work location",
    "工期はYYYY-MM-DDで入力してください。": "Enter the work dates as YYYY-MM-DD.",
    "工期を確認してください。": "Check the work period.",
    "工期未設定": "Work period not set",
    "工期終了日": "Work end date",
    "工期開始日": "Work start date",
    "承認済み・請書の返信を確認": "Approved - check acceptance delivery",
    "承認済み・請書待ち": "Approved - awaiting acceptance",
    "数量・単位を確認してください。": "Check the quantity and unit.",
    "注文書の変更履歴を確認してください。": "Check the order's change history.",
    "注文書の変更状態を確認してください。": "Check the order's change status.",
    "注文書の識別情報を確認してください。": "Check the order details.",
    "注文書を受信・承認待ち": "Order received - awaiting approval",
    "消費税額が発注金額を超えています。": "The consumption tax exceeds the order amount.",
    "準備の停止を確認しました。注文の取消ではありません。":
        "Preparation was stopped. The order has not been cancelled.",
    "準備済みです。署名・共有は行っていません。": "Prepared. It has not been signed or sent.",
    "発注金額（円）": "Order amount (JPY)",
    "相手会社の受信箱に保存されています。相手の承認は未確認です。":
        "Saved in the other company's inbox. Their approval has not been confirmed.",
    "確認中の注文があります。保存状態を確認してください。":
        "An order is being checked. Check its saved status.",
    "結果はまだ確認できません。再送せず、記録を保持しています。":
        "The result is still unknown. The request record is being retained without resending.",
    "署名などが進んでいるため停止していません。保存済みの注文を確認してください。":
        "Preparation was not stopped because signing or a later step has begun. Check the saved order.",
    "訂正版の識別情報を確認してください。": "Check the corrected version's details.",
    "請書を返信済み": "Acceptance returned",
    "請書受領済み": "Acceptance received",
    "送信済み・請書待ち": "Sent - awaiting acceptance",
    "通知を開き直してください。": "Reopen the notification.",
    "金額の上限を超えています。": "The amount exceeds the limit.",
    "金額を入力してください。": "Enter an amount.",
    "連携会社登録の後、SKO招待で会社間の連携を完了し、対象現場から注文書を作ります。内容と自社印を確認して保存し、送信は別に明示して行います。協力会社が承認して請書を返信したら、管理倉庫で元の注文書と請書を確認します。保存した注文書の編集・削除から訂正版を作成できます。編集内容の保存だけで自動送信しません。送信済みの原本・履歴は残し、削除は自社の一覧からの非表示です。閲覧のみと編集可、会社間の連携・押印・承認の権限はそれぞれ確認します。":
        "Register the partner and complete the company connection through an SKO invitation, then create the order for the site. Review the contents and your company seal before saving. Sending requires a separate explicit action. After the partner approves and returns an acceptance, view both originals in the document archive. Use Edit or delete saved orders to create a corrected version. Saving changes does not send them automatically. Sent originals and history are retained; deletion hides the order from your company's list. Check read or edit access separately from authority for company connections, seals and approvals.",
    "PDFを確認できません。": "Could not load the PDF.",
    "ログイン状態が変わりました。結果照会から確認してください。":
        "Your login has changed. Check the request status.",
    "ログイン状態が変わりました。結果照会を先に行ってください。":
        "Your login has changed. Check the request status first.",
    "一覧を更新してください。": "Refresh the list.",
    "人日": "person-days",
    "会社データで自社の角印を登録してください。": "Register your company seal in Company data.",
    "会社・権限が変わりました。開き直してください。":
        "Your company or permissions have changed. Reopen this page.",
    "会社登録を確認してください。": "Check the company registration.",
    "保存された注文を確認できません。": "Could not verify the saved order.",
    "保存した共有先を照合できません。": "Could not verify the saved recipient.",
    "保存した注文の共有先を確認できません。": "Could not verify the saved order's recipient.",
    "保存した注文書の一覧が変わりました。": "The saved order list has changed.",
    "保存した注文書の現場を確認してください。": "Check the site for the saved order.",
    "保存した注文書を確認できません。": "Could not verify the saved order.",
    "保存・共有を確認中です。再送せず状態を照会してください。":
        "Saving and sending are being checked. Check the status before trying again.",
    "保存・共有内容の明示確認が必要です。": "Confirm the contents before saving and sending.",
    "保存内容が入力と一致しません。": "The saved details do not match your input.",
    "保存原本を確認できません。": "Could not verify the saved original.",
    "保存原本を表示できません。": "Could not display the saved original.",
    "保存済み原本を確認できません。": "Could not verify the saved original.",
    "保存状態を確認できません。": "Could not confirm the saved status.",
    "保存状態を確認できません。開き直してください。":
        "Could not confirm the saved status. Reopen this page.",
    "保存結果は未確認です。再実行せず状態を照会してください。":
        "The save result is unknown. Check the status before trying again.",
    "保存結果は未確認です。再実行せず記録を保持しています。":
        "The save result is unknown. The request record is being kept without resending it.",
    "先に「SKO招待」から協力会社との連携を完了してください。":
        "Complete the partner company connection through SKO invitation first.",
    "入力を確認してください。": "Check your input.",
    "入力画面を開き直してください。": "Reopen the input page.",
    "共有結果の保管を確認できません。": "Could not verify the saved sending result.",
    "削除する注文書を確認してください。": "Check the order you want to delete.",
    "前の変更を停止できません。": "Could not stop the previous change.",
    "前の承認は受け付けられていません。内容を確認して承認し直せます。":
        "The previous approval was not accepted. Review the details before approving again.",
    "前の辞退は受け付けられていません。内容をご確認ください。":
        "The previous refusal was not accepted. Check the details.",
    "前の返信を停止しました。内容と自社印を確認して再開できます。":
        "The previous reply has been stopped. Review the contents and your company seal before restarting.",
    "協力会社との現場情報の共有状態を確認してください。":
        "Check the site information shared with the partner company.",
    "単価・単位を入力してください。": "Enter the unit price and unit.",
    "原本の保存を確認できません。": "Could not verify that the original was saved.",
    "原本の保存状態を確認できません。": "Could not confirm the original's saved status.",
    "取引会社の登録を一つに確認してください。":
        "Check that there is one matching partner company registration.",
    "取引会社の登録を確認してください。": "Check the partner company registration.",
    "同じログイン状態の準備結果を確認できません。":
        "Could not verify the prepared order in this login session.",
    "履歴を確認できません。": "Could not load the history.",
    "承認しました。請書は相手の保管先に保存されました。":
        "Approved. The acceptance has been saved in the other company's archive.",
    "承認の保存を確認しました。請書の送信状態を確認してください。":
        "The approval was saved. Check the acceptance's delivery status.",
    "承認内容を確認できません。": "Could not verify the approval details.",
    "承認済みです。請書の送信状態を確認してください。":
        "Already approved. Check the acceptance's delivery status.",
    "押印内容の明示確認が必要です。": "Confirm the contents and company seal.",
    "押印内容の確認を保存しています。原本・共有状態は次の画面で確認してください。":
        "Saving your confirmation of the contents and company seal. Check the original and sending status on the next page.",
    "押印内容の確認を保存しました。原本・共有の確認へ進めます。":
        "Your confirmation of the contents and company seal was saved. Continue to check the original and sending status.",
    "支払条件の確認状態を確認してください。":
        "Check the confirmation status of the payment terms.",
    "新しい入力確認が必要です。": "Review the input again.",
    "未送信": "Not sent",
    "正式名称": "Official name",
    "注文の入力元が変わりました。": "The order's source information has changed.",
    "注文の共有を確認できません。": "Could not verify that the order was sent.",
    "注文の原本・共有先を確認できません。":
        "Could not verify the order's original and recipient.",
    "注文の押印前確認を開始できません。":
        "Could not start the order review before applying the company seal.",
    "注文の押印前表示を確認できません。":
        "Could not load the order preview before applying the company seal.",
    "注文の準備を保存できません。": "Could not save the prepared order.",
    "注文の準備停止を確認できません。": "Could not verify that order preparation was stopped.",
    "注文の準備結果を確認できません。": "Could not verify the order preparation result.",
    "注文の確認を保存できません。": "Could not save the order confirmation.",
    "注文の確認元が変わりました。": "The order details being reviewed have changed.",
    "注文の結果を確認できません。": "Could not verify the order result.",
    "注文の辞退が保存されています。": "The order refusal has been saved.",
    "注文の辞退を確認できません。": "Could not verify the order refusal.",
    "注文を確認できません。": "Could not verify the order.",
    "注文・請書を確認できません。状態を確認して開き直してください。":
        "Could not load orders and acceptances. Check the status and reopen this page.",
    "注文書の削除を確認できません。": "Could not verify that the order was deleted.",
    "注文書の変更を保存できません。": "Could not save the order changes.",
    "注文書の変更権限を確認してください。": "Check your permission to change this order.",
    "注文書の変更結果を確認できません。": "Could not verify the order change result.",
    "注文書の準備結果を確認できません。": "Could not verify the order preparation result.",
    "注文書の登録元を確認できません。": "Could not verify the order's source registration.",
    "注文書の登録元・会社を確認できません。":
        "Could not verify the order's source registration and company.",
    "注文書の登録情報を確認できません。": "Could not verify the order's registered details.",
    "注文書を確認してください。": "Check the order.",
    "準備停止の確認が必要です。": "Confirm that preparation has been stopped.",
    "準備停止を確認できません。": "Could not verify that preparation was stopped.",
    "版": "Version",
    "現場が変わりました。": "The site has changed.",
    "現場の注文履歴を確認できません。": "Could not load the site's order history.",
    "現場を確認してください。": "Check the site.",
    "現場を開き直してください。": "Reopen the site.",
    "登録会社の件数を確認できません。": "Could not verify the number of registered companies.",
    "登録会社の全件を確認できません。画面を開き直してください。":
        "Could not load all registered companies. Reopen this page.",
    "登録会社の続き状態を確認できません。": "Could not load the next registered companies.",
    "登録会社の識別情報を確認できません。": "Could not verify the registered company's identity.",
    "登録会社を確認してください。": "Check the registered company.",
    "登録済み協力会社の状態を確認できません。":
        "Could not verify the registered partner company's status.",
    "登録済み協力会社を確認できません。": "Could not verify the registered partner company.",
    "相手の保管先への保存を確認しました。":
        "Confirmed that it was saved in the other company's archive.",
    "確認する注文の保存版が変わりました。":
        "The saved version of the order being reviewed has changed.",
    "確認中の注文があります。再送せず保存結果を照会してください。":
        "An order is being checked. Check its saved status before trying again.",
    "終了日": "End date",
    "結果はまだ確定できません。再送せず、保存状態を再確認してください。":
        "The result is still unknown. Check the saved status again before trying again.",
    "自社の登録角印を確認できません。": "Could not verify your registered company seal.",
    "自社印と請書の内容を確認できません。":
        "Could not verify your company seal and the acceptance contents.",
    "自社印を確認できません。": "Could not verify your company seal.",
    "表示を確認できません。": "Could not load the display.",
    "訂正版の保存状態を確認してください。": "Check the corrected version's saved status.",
    "訂正版の入力元を確認してください。":
        "Check the source information for the corrected version.",
    "読み込みを確認できません。もう一度開いてください。":
        "Could not load the details. Reopen this page.",
    "請書の保存版を確認できません。": "Could not verify the saved acceptance version.",
    "請書の再確認を開始できません。": "Could not start reviewing the acceptance again.",
    "請書の再確認情報が変わりました。": "The acceptance details being reviewed have changed.",
    "請書の再開を確認できません。": "Could not verify that the acceptance was resumed.",
    "請書の相手先保管を確認しました。":
        "Confirmed that the acceptance was saved in the other company's archive.",
    "送信済み": "Sent",
    "通知一覧から開き直してください。": "Reopen it from the notification list.",
    "開始日": "Start date",
    "変更前の注文書を特定できません。再送せず、保存結果を確認して画面を開き直してください。":
        "The original order could not be identified. Check the saved result and reopen the page before trying again.",
    "閉じて保存一覧へ戻る": "Close and return to saved orders",
    "注文書の送信と請書の受領": "Send orders and receive acceptances",
    "連携済みの協力会社へ注文書を送り、受領した請書と一緒に管理倉庫へ保存します。":
        "Send an order to a connected partner and keep it with the returned acceptance in the document archive.",
    "現場管理 / 注文・請書": "Site management / Orders and acceptances",
    "連携会社登録の後、SKO招待で相手会社との連携を完了する":
        "Register the partner, then complete the company connection through an SKO invitation",
    "対象現場で注文書を作り、内容と自社印を確認する":
        "Create the order for the site and review its contents and your company seal",
    "保存した原本を確認し、送信する": "Review the saved original and send it",
    "協力会社が承認して請書を返信した後、管理倉庫で両方の原本を確認する":
        "After the partner approves and returns an acceptance, view both originals in the document archive",
    "閲覧のみでは保存済みの書類を確認します。作成・変更は編集の許可が必要です。会社間の連携と現場の受発注関係を確認し、出勤共有の許可とは分けて扱います。原本を保存しただけでは相手へ送信されません。相手が辞退した場合は請書受領済みと区別します。":
        "Read access lets you view saved documents. Creating or changing them requires edit access. Check the company connection and each company's ordering role for the site separately from attendance-sharing permission. Saving an original does not send it. A declined order is shown separately from one with a returned acceptance.",
    "保存した注文書の編集と削除": "Edit and delete saved orders",
    "保存した注文書を選び、内容を変更した新しい版を確認するか、自社の一覧から削除します。":
        "Select a saved order to review a revised version or remove it from your company's list.",
    "保存した注文書を選び、保存した原本を見る":
        "Select the saved order and view its saved original",
    "編集または訂正版を作るを選び、変更内容を保存して確認へ進む":
        "Choose Edit or Create corrected version, then save the changes for review",
    "新しい版と自社印を確認し、必要な場合だけ送信する":
        "Review the new version and your company seal, then send it if needed",
    "削除する場合は確認画面で対象と保存済み原本の扱いを確認する":
        "Before deleting, check the selected order and how saved originals will be retained",
    "編集内容を保存しても自動送信はされません。送信済みの注文書は訂正版として扱い、相手が受領した元の原本と履歴を残します。削除は自社一覧からの非表示で、保存済み原本や相手側の原本を消しません。通信結果が不明な場合は同じ変更を再送せず、保存状態を確認してください。":
        "Saving changes does not send them automatically. Changes to a sent order create a corrected version while retaining the recipient's original and history. Deletion hides the order from your company's list without removing saved originals or the recipient's copy. If the result of a request is unknown, check the saved status before trying again.",
    "保存した注文書の変更権限を確認してください。": "Check your permission to change saved orders.",
    "保存した注文書を確認できません。更新して確認してください。":
        "Could not load saved orders. Refresh and check again.",
    "保存した注文書": "Saved orders",
    "未送信の原本も、ここから確認・編集・削除できます。":
        "You can also view, edit or delete originals that have not been sent.",
    "保存した注文書はありません。": "No saved orders.",
    "変更内容を保存すると、新しい版を確認できます。まだ送信されません。":
        "Save your changes to review a new version. It will not be sent yet.",
    "変更内容を確認できません。保存状態を確認してください。":
        "Could not confirm your changes. Check the saved status.",
    "変更結果が不明です。再送せず、保存状態を確認してください。":
        "The change result is unknown. Check the saved status before trying again.",
    "注文書を削除しますか？": "Delete this order?",
    "自社の一覧から非表示にします。相手が受領した原本と履歴は残ります。":
        "Hide it from your company's list. The recipient's original and history will be retained.",
    "一覧から削除し、この入力からの送信を停止します。保存済みの原本と履歴は残ります。":
        "Remove it from the list and prevent this draft from being sent. Saved originals and history will be retained.",
    "削除結果が不明です。再送せず、保存状態を確認してください。":
        "The deletion result is unknown. Check the saved status before trying again.",
    "前の変更を停止しますか？": "Stop the previous change?",
    "保存結果を確認し、未実行の変更を停止します。すでに保存された変更は取り消しません。":
        "Check the saved result and stop any change that has not run. Changes already saved will remain.",
    "停止して確認": "Stop and check",
    "前の変更を停止しました。内容を確認してやり直せます。":
        "The previous change has been stopped. Review the details before starting again.",
    "結果はまだ確定できません。再送せず、保存状態を確認してください。":
        "The result is still unknown. Check the saved status before trying again.",
    "保存した原本": "Saved original",
    "保存した原本を確認できません。": "Could not load the saved original.",
    "注文書の編集と削除": "Edit or delete an order",
    "保存した原本を見る": "View saved original",
    "訂正版を作る": "Create corrected version",
    "変更内容を保存して確認へ": "Save changes and review",
    "前の変更結果を確認してから、次の操作へ進んでください。":
        "Check the result of the previous change before continuing.",
    "前の変更を停止してやり直す": "Stop previous change and start again",
    "保存した注文書を編集・削除": "Edit or delete saved orders",
    "現場の会社と受注・発注の関係を確認してください。":
        "Check the companies and ordering roles for this site.",
    "初期料率を読み取れませんでした": "Could not read the initial rates",
    "保存済みの設定を再確認": "Check saved settings again",
    // Required-document presentation: translate atoms, preserve custom names.
    "2026-11-23改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "Beta edition revised on November 23, 2026. Internal test results are reflected; all role manuals and the pamphlet will be finalized before public release.",
    "2026-11-23改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "Beta edition revised on November 23, 2026. It will be checked against actual device operation and finalized before public release.",
    "出勤表一覧は閲覧専用です。「開けない」「閲覧のみ」の2つから選び、編集権限は付与しません。":
        "Attendance list is view-only. Choose No access or Read only; editing is not available.",
    "管理者、または出勤表一覧の閲覧を許可された人":
        "Administrators and people granted view access to Attendance list",
    "出勤表一覧は「開けない」「閲覧のみ」の2つから選びます。勤務の登録・変更・取消はこのカードでは行えず、別の編集権限と承認手順に従います。":
        "Choose No access or Read only for Attendance list. This card does not register, change or cancel attendance; those actions follow separate editing permissions and approval procedures.",
    "出勤表一覧は「開けない・閲覧のみ」、他の13枚は「開けない・閲覧のみ・編集可」から選び、保存する":
        "Choose No access or Read only for Attendance list, and No access, Read only or Can edit for the other 13 cards, then save",
    "管理者設定：{value0}": "Administrator setting: {value0}",
    "添付 {value0}件（詳細で確認）": "Attachments: {value0} (see details)",
    "次に選択": "Select next",
    "準備完了に必要": "Required for setup completion",
    "履歴書": "Resume",
    "住民票": "Certificate of residence",
    "マイナンバーカード": "My Number card",
    "身元保証書": "Personal guarantee form",
    "社員登録票": "Employee registration form",
    "通勤届": "Commuting details form",
    "賃金の口座振込同意書": "Salary bank transfer consent",
    "入社連絡票": "New employee notice",
    "年金手帳": "Pension handbook",
    "雇用保険被保険者証": "Employment insurance certificate",
    "就業規則同意書": "Work rules agreement",
    "未成年就業同意書": "Minor employment consent",
    "運転免許証": "Driver's license",
    "健康診断書": "Medical examination certificate",
    "雇用契約書": "Employment contract",
    "誓約書": "Written pledge",
    "自由項目1": "Custom field 1",
    "自由項目2": "Custom field 2",
    "マイナンバー or 住民票": "My Number card or certificate of residence",
    "マイナンバーor住民票": "My Number card or certificate of residence",
    "マイナンバーカードor住民票": "My Number card or certificate of residence",
    "就業規則 同意書": "Work rules agreement",
    "就業規則  同意書": "Work rules agreement",
    "扶養親族承認申請書": "Dependent approval application",
    "身分証明用 写真": "ID photo",
    "身分証明 写真": "ID photo",
    "顔写真": "Portrait photo",
    "証明写真": "ID photo",
    "キャリアアップカード": "Construction Career Up System card",
    "添付待ち": "Attachment pending",
    "状態を確認": "Check status",
    "登録済み・期限を確認": "Registered — check expiry",
    "登録済み・期限未入力": "Registered — expiry missing",
    "登録済み・期限切れ": "Registered — expired",
    "口座情報を確認": "Check bank details",
    "提出免除": "Submission exempt",
    "添付情報を確認": "Check attachment details",
    "社内・取引会社": "Internal and client",
    "{scope}：{document}": "{scope}: {document}",
    "{title}：{body}": "{title}: {body}",
    // Final card-scope documentation: basic4 / qualification4 / document2.
    "社員資格書類で扱える情報": "Information available through Employee resources",
    "カードの閲覧・編集権限と、管理者が公開した資格・書類の範囲を確認します。":
        "Check your view or edit access to the card and which qualifications and documents the administrator has made visible.",
    "閲覧のみでは表示された社員情報と、公開された資格・書類を確認する":
        "With view access, inspect the displayed employee information and the qualifications and documents made visible to you.",
    "基本情報の編集対象は氏名・社員番号・部署・入社日の4項目で、登録済み本人情報の変更は既存の承認申請になる":
        "Basic edits cover name, employee number, department and hire date. Changes to registered personal information use the existing approval request.",
    "資格情報の編集対象は資格番号・交付日・有効期限・発行元の4項目、提出書類は提出状況・有効期限の2項目を確認する":
        "Qualification edits cover certificate number, issue date, expiry date and issuer. Document details cover submission status and expiry date.",
    "確認済み原本や免許証未所持の記録は、この画面で書き換えず既存の訂正手続きを使う":
        "Use the existing correction procedure for verified originals or records stating that a driving licence is not held; do not overwrite them here.",
    "管理者は公開する資格・書類を選び、必要な場合は管理者用の全データ画面を開く":
        "Administrators select which qualifications and documents are visible and can open full administration when needed.",
    "編集可でも、他の社員の役割・給与・家族情報・個人口座をこのカードから変更することはできません。本人の資格・書類は本人側の既存手続きを使います。公開範囲の指定と変更申請の承認は、カードの編集可とは別の管理権限です。":
        "Edit access to this card does not let you change another employee's role, payroll, family information or personal bank account. Use the existing personal procedures for your own qualifications and documents. Choosing visibility and approving change requests require their separate administrative authority.",
    "管理者用の全データ画面では、本人側と同じカード・プレビューと既存の申請・訂正手続きを利用します。資格マスターなどの管理機能は管理者が扱います。カード利用者向けの画面では、公開された資格・書類と、編集を許可された基本4項目・資格4項目・提出書類2項目を扱います。登録済み写真の変更・削除や確認済み原本の訂正を、カードの編集可だけで許可しません。本人の既存申請、原本確認・提出状態の確認は維持します。個人番号やマイナンバーカード裏面は通常の書類・資格欄へ登録しないでください。":
        "Full administration uses the same cards and previews as the personal pages, together with the existing request and correction procedures. Administrators manage qualification masters and other administrative settings. The card-user page covers visible qualifications and documents and the permitted four basic, four qualification and two submission fields. Edit access alone does not authorize changing or deleting registered photos or correcting verified originals. Existing personal requests, original verification and submission checks remain in place. Do not upload a personal number or the back of a My Number card to ordinary document or qualification fields.",
    "会社の機能設定と、サブ管理者・閲覧者に付与されたカードの閲覧・編集権限に従います。":
        "Availability follows company feature settings and the view or edit access granted to sub-administrators and viewers.",
    "閲覧のみは表示された情報の確認だけです。編集可の場合、基本情報は氏名・社員番号・部署・入社日、資格は資格番号・交付日・有効期限・発行元、提出書類は提出状況・有効期限を扱います。登録済み本人情報の変更は既存の承認申請に進みます。資格・書類の閲覧範囲は管理者が公開したものに限ります。確認済み原本・免許証未所持の記録と、本人側の資格・書類は既存の手続きで扱います。公開設定・承認担当者の指定・管理者用の全データは別の管理権限です。":
        "View access only permits inspection of the information displayed. With edit access, basic fields are name, employee number, department and hire date; qualification fields are certificate number, issue date, expiry date and issuer; document fields are submission status and expiry date. Changes to registered personal information follow the existing approval request. Qualification and document visibility is limited to what the administrator publishes. Use existing procedures for verified originals, records stating no driving licence is held, and your own qualifications and documents. Visibility settings, approver assignments and full administration require separate administrative authority.",
    "閲覧のみでは保存済みの支払証明書を会社・月ごとに確認し、同じPDFをプレビュー・印刷・共有します。閲覧だけで自動再計算や未作成帳票の保存は行いません。設定プレビューは編集可の場合に未保存の試算として開きます。カード利用者向けの現場合意は保存済み帳票だけを開き、未作成の場合は管理者へ確認します。管理者は既存の作成・会社設定・角印・承認者設定の手続きを利用します。編集可だけで現場合意の作成や会社間の確認を許可しません。金額や元の会社情報を保持し、月次合計へ重複加算しません。別添は注文・請書で許可された保存済みの注文書だけを追加し、未保存の既定文面から自動生成しません。経費の差引方向と保存済みの帳票版を確認し、旧帳票を推測で反転しません。":
        "With view access, inspect saved payment certificates by company and month, then preview, print or share the same PDF. Viewing does not recalculate or save missing documents. Edit access can open settings previews as unsaved estimates. Card users can open only saved site-agreement documents; ask an administrator if a copy has not been created. Administrators retain the existing creation, company settings, seals and approver-setting procedures. Edit access alone does not authorize creating site agreements or confirming them between companies. Saved amounts and original company details are retained and are not added to monthly totals again. Only permitted saved orders from Orders and acceptances are appended; defaults never generate unsaved appendices automatically. Check expense direction and the saved document revision; legacy statements are never reversed by assumption.",
    "給料一覧は保存済み明細を確認します。給与の確認・確定は指定された確認担当者が行い、編集可だけでは承認担当者になりません。個別の給与下書きをこの画面から再計算する機能は、現在提供していません。給与条件の変更は、別に許可された個別給与設定や税率設定で行います。確定済み給与は保持します。":
        "Payroll list shows saved statements. Only assigned payroll confirmers perform confirmation and finalization; edit access alone does not make you a confirmer. Recalculating an individual payroll draft from this page is currently unavailable. Change payroll conditions through separately permitted individual payroll or tax-rate settings. Finalized payroll remains intact.",
    "この会社の管理者権限を確認できません":
        "Unable to verify your administrator access to this company.",
    "機能の提供状態が変わりました。画面を開き直してください":
        "Feature availability has changed. Please reopen this page.",
    "ログイン状態と会社を確認してください":
        "Please check your sign-in status and selected company.",
    "カードの権限が対象者と一致しません。":
        "The card permissions do not match the selected member.",
    // Card permissions and four user roles, release 60.
    "カードごとの閲覧・編集権限": "View and edit access for each card",
    "管理者はサブ管理者・閲覧者に、14枚のカードを一つずつ指定します。":
        "Administrators select access separately for each of the 14 cards for sub-administrators and viewers.",
    "開けない：そのカードを表示・利用できません。": "No access: the card cannot be opened or used.",
    "閲覧のみ：保存済みの情報を確認します。登録・変更・取消はできません。":
        "View only: view saved information. Creating, changing and cancelling records are unavailable.",
    "編集可：そのカードで許可された登録・変更を行えます。":
        "Can edit: perform the creation and changes permitted by that card.",
    "対象は税率設定・個別給与設定・給与調整・会社データ・現場管理・注文・請書・請求・支払・給料一覧・出勤表一覧・車両ルート・従業員登録・社員資格書類・連携会社登録・社内共通手当です。":
        "The cards are Tax rates, Individual payroll settings, Payroll adjustments, Company data, Site management, Orders and acceptances, Invoices and payments, Payroll list, Attendance list, Vehicle routes, Employee registration, Employee resources, Partner companies, and Company allowances.",
    "カードを変更したら保存し、対象者の画面を開き直して確認します。":
        "Save the changes, then reopen the affected page to check access.",
    "会社の機能ONだけでは権限は増えません。承認担当者の指定・本人情報や写真の変更承認・会社間の連携や送信は別の権限と手順を維持します。自分の申請は承認できません。":
        "Enabling a company feature does not add permission. Assigning approvers, approving changes to personal information or photos, and company links or deliveries retain their separate permissions and procedures. You cannot approve your own request.",
    "閲覧者の使い方": "Using a viewer account",
    "閲覧者もカードごとの許可に従って確認・編集します。":
        "Viewers can view or edit according to the access granted for each card.",
    "ホーム / メニュー": "Home / Menu",
    "自分の登録済みアカウントでログインする": "Sign in with your registered account.",
    "利用する会社と表示言語を確認する": "Check the company and display language.",
    "表示されるカードから必要な画面を開く": "Open the required page from the visible cards.",
    "閲覧者という役割だけで、すべての会社情報を開けるわけではありません。開けないカードは管理者へ確認してください。":
        "The viewer role does not grant access to all company information. Ask your administrator about cards you cannot open.",
    "閲覧のみと編集可を確認する": "Check whether you can view or edit",
    "税率や個別給与設定も、カードが編集可の場合だけ保存できます。":
        "Tax rates and individual payroll settings can be saved only when edit access to the relevant card is granted.",
    "権限付与 / 各カード": "Permissions / Each card",
    "閲覧のみでは保存済みの数値と書類を確認する":
        "With view access, check saved figures and documents.",
    "編集可では対象者・会社・適用開始月を確認して保存する":
        "With edit access, check the person, company and effective month before saving.",
    "保存結果が不明な場合は再送せず、保存状態を確認する":
        "If the result is uncertain, check the saved state instead of resending.",
    "編集可は承認担当への指定ではありません。本人写真・個人情報の変更と承認は既存の申請手順に従います。権限や所属が変わった場合は画面を開き直してください。":
        "Edit access does not make you an approver. Changes to personal photos or information and their approval follow the existing request procedures. Reopen the page if your access or membership changes.",
    "保存済み帳票と別添書類": "Saved statements and appendices",
    "許可された保存済み帳票をプレビュー・印刷・共有します。":
        "Preview, print and share saved statements you are permitted to access.",
    "請求・支払 / 注文・請書": "Invoices and payments / Orders and acceptances",
    "請求・支払から保存済みの請求書または支払証明書を選ぶ":
        "Select a saved invoice or payment certificate from Invoices and payments.",
    "別添書類は注文・請書カードで許可された保存済みの内容を確認する":
        "Use Orders and acceptances to view permitted saved appendices.",
    "未保存の書類は自動生成されないことを確認する":
        "Unsaved documents are not generated automatically.",
    "主帳票と別添書類の権限は別です。別添が開けなくても主帳票を出力できる場合があります。新規作成・変更は注文・請書の編集可を持つ担当者が行います。承認・会社角印の使用は別の責任を維持します。":
        "Access to the main statement and to appendices is separate. You may be able to output the main statement without an appendix. A person with edit access to Orders and acceptances creates or changes appendices. Approval and use of company seals retain their separate responsibilities.",
    "従業員登録カードが編集可の場合、名前と電話番号から招待を作れます。":
        "Create invitations from a name and phone number only with edit access to Employee registration.",
    "14枚のカードそれぞれを「開けない・閲覧のみ・編集可」から選び、保存する":
        "Choose No access, View only or Can edit for each of the 14 cards, then save.",
    "役割とカード権限の指定・承認担当者の指定は管理者が行います。サブ管理者・閲覧者もカードごとに閲覧と編集を分けて設定します。カードの編集可だけで、本人情報・写真の変更承認や会社間の連携・送信を許可しません。同じ会社で使用中の社員番号は登録できません。会社の機能ONだけで権限は増えません。":
        "Administrators assign roles, card access and approvers. Set viewing and editing separately for each card for sub-administrators and viewers. Edit access to a card alone does not authorize approval of personal-information or photo changes, company links or deliveries. Employee numbers must be unique within the company. Enabling a company feature does not add permission.",
    "社員個人情報のこの画面では既存の閲覧・変更申請・送信・印刷の権限に従います。他のカードが編集可でも、個人情報の変更や承認担当者の責任は増えません。管理者が個人情報の承認者を1〜3名登録し、申請時の登録人数で承認します。申請者本人は自分の申請を承認できません。日報修正や初回本登録とは別の承認手順です。":
        "This employee personal-information page retains its existing permissions for viewing, change requests, sending and printing. Edit access to another card does not add personal-information or approver responsibilities. Administrators select one to three personal-information approvers; the number registered when the request is submitted determines the approvals required. You cannot approve your own request. This process is separate from daily-report corrections and initial employee registration.",
    "役割とカードごとの権限": "Roles and per-card access",
    "一般ユーザー・閲覧者・サブ管理者・管理者の役割と、カードごとの閲覧・編集権限を確認します。":
        "Check the worker, viewer, sub-administrator or administrator role and the viewing or editing access granted for each card.",
    "会社機能のONだけでは権限は増えません。14枚のカードを開けない・閲覧のみ・編集可で指定します。承認担当者・本人写真や個人情報の変更承認・会社間連携と送信は別の責任です。":
        "Enabling a company feature does not add permission. Set each of the 14 cards to No access, View only or Can edit. Approvers, approval of personal-photo or information changes, company links and deliveries remain separate responsibilities.",
    "許可された保存済みの請求書・支払証明書・給与明細をプレビュー・印刷・共有します。請求書と支払証明書はそれぞれ本体のみのPDFとし、注文書・請書は添付しません。注文書・請書の作成・送受信・保存は現場管理で行います。請求・支払の閲覧のみでは、登録や再計算を行わず保存済みの帳票を確認します。承認担当者の指定・承認・会社角印の使用は別の責任を維持します。通信結果が不明な場合は同じ申請を再送せず、保存状態を確認します。":
        "Preview, print and share permitted saved invoices, payment certificates and payslips. Invoice and payment-certificate PDFs contain only the statement itself, without an order or acceptance attached. Create, send, receive and store orders and acceptances in Site management. View-only access to Invoices and payments reads saved statements without creating or recalculating them. Assigning approvers, approval and use of company seals retain their separate responsibilities. If the result is uncertain, check the saved state instead of resending the same request.",
    "給料一覧の個別給与設定から対象社員を選びます。個別給与設定カードの閲覧のみでは保存済みの設定を確認し、編集可の場合だけ保存・変更できます。税率設定は別に付与されたカード権限に従います。":
        "Select an employee from Individual payroll settings in Payroll list. View access shows saved settings; only edit access permits saving or changing them. Tax rates follow their separate card permission.",
    "管理者、または対象カードの閲覧・編集を許可された人":
        "Administrators or people granted view or edit access to this card",
    "一つの請求・支払カードから請求書と支払証明書を選びます。":
        "Select invoices and payment certificates from the single Invoices and payments card.",
    "閲覧のみでは両方の保存済み帳票を確認・出力できます。編集可では許可された月次調整・協力会社別の単価設定などを変更できます。閲覧による再計算・自動作成は行いません。承認担当者への指定や管理者の共通設定は別の責任を維持します。":
        "View access allows reading and outputting saved invoices and payment certificates. Edit access permits supported monthly adjustments and subcontractor rate settings. Viewing does not recalculate or create documents. Approver assignments and administrator configuration retain their separate responsibilities.",
    "協力会社を選んで保存済みの単価・計算式・手当・福利厚生費率・消費税率を確認します。閲覧のみでは数値を保存・変更できません。編集可の場合だけ単価や名称付き手当を保存し、対象の自動下書きへ反映します。0円の単価は自動計算を使い、1円以上の直接入力を優先します。設定プレビューは未保存の試算として表示し、保存済み支払証明書と区別します。会社間の交渉・確認と別添書類の作成は別のカード・責任に従います。":
        "Select a subcontractor to inspect saved rates, formulas, allowances, welfare and tax rates. View access cannot save or change figures. Edit access permits saving rates and named allowances for the affected automatic drafts. A zero rate uses the formula; a direct rate of at least one yen takes precedence. Settings previews are unsaved estimates, distinct from saved payment certificates. Company negotiations, confirmations and appendix creation follow their separate cards and responsibilities.",
    "閲覧のみでは保存済みの支払証明書を会社・月ごとに確認し、同じPDFをプレビュー・印刷・共有します。閲覧だけで自動再計算や未作成帳票の保存は行いません。設定プレビューは編集可の場合に未保存の試算として開きます。双方確認済みの現場合意も保存済み帳票だけを開き、未作成の場合は編集可の担当が「帳票を作成」を選びます。金額や元の会社情報を保持し、月次合計へ重複加算しません。別添は注文・請書で許可された保存済みの注文書だけを追加し、未保存の既定文面から自動生成しません。経費の差引方向と保存済みの帳票版を確認し、旧帳票を推測で反転しません。":
        "With view access, inspect saved payment certificates by company and month, then preview, print or share the same PDF. Viewing does not recalculate or save missing documents. Edit access can open settings previews as unsaved estimates. Mutually confirmed site agreements open only saved copies; an editor explicitly selects Create saved copy for missing documents. Saved amounts and original company details are retained and are not added to monthly totals again. Only permitted saved orders from Orders and acceptances are appended; defaults never generate unsaved appendices automatically. Check expense direction and the saved document revision; legacy statements are never reversed by assumption.",
    "連携会社の一覧から会社を選び、保存済みの会社情報と契約設定を確認します。閲覧のみは確認だけ、編集可は許可された登録・変更を行います。":
        "Select a registered partner to inspect saved company information and contract settings. View access is read-only; edit access permits supported registration and changes.",
    "保存済みの請求書を対象会社・月で選びます。閲覧だけで再計算・通知送信・承認データの新規作成は行いません。未確定の根拠や単価がある場合は未確定と表示し、0円の確定帳票と区別します。小計・福利厚生費・消費税・請求金額を確認し、保存済みの現場別料率と金額を保持します。明細は35行を基本にA4縦で表示し、プレビュー・印刷・共有は同じPDFを使用します。承認は編集可だけでは行えず、管理者が指定した担当者が実際に確認します。承認日時と履歴は保持します。未保存の注文請書は自動生成せず、注文・請書カードで許可された保存済みの別添だけを追加します。別添が開けない場合も主帳票を出力できる場合があります。設定変更・新規作成は該当カードの編集可が必要です。":
        "Select a saved invoice by company and month. Viewing does not recalculate invoices, send notifications or initialize approval records. Missing source evidence or rates are shown as pending, distinct from finalized zero amounts. Check subtotal, welfare, tax and total while retaining saved site-specific rates and amounts. A4 portrait uses a 35-row base layout; preview, printing and sharing use the same PDF. Edit access alone does not grant approval: an administrator-assigned approver must perform the confirmation. Actual approval timestamps and history remain intact. Unsaved acceptances are never generated automatically. Only permitted saved appendices from Orders and acceptances are added. The main statement may be output without an appendix. Changes or new creation require edit access to the relevant card.",
    "個別画面は項目を表で表示し、必要書類の顔写真を参照します。家族構成・扶養家族の氏名・生年月日・続柄は、プロフィールと同じ保存済み情報を表示します。管理者・閲覧者・サブ管理者が閲覧できます。この社員個人情報画面の変更申請・送信・印刷は既存の権限に従い、他のカードの編集可だけで追加されません。社員番号は会社ごとに自動採番し、任意の番号にも変更できます。同じ会社で使用済みの番号は登録できません。所属・職種・入社日は社員データに保存し、本人プロフィールも同じ情報を参照します。登録済みの社員個人情報を変更する場合は承認申請になります。社員個人情報の承認者は管理者が1〜3名で登録でき、申請時に必要な承認人数は登録済み承認者数です。1名登録なら1名、2名登録なら2名、3名登録なら3名の承認で反映されます。申請者本人は自分の申請を承認できません。氏名と会社内の社員番号を確認してください。社員番号は同じ会社内で重複できません。社員データの登録情報を給与明細にも使用します。":
        "The individual page displays saved fields in a table and uses the portrait from the required documents. Family and dependent details use the same saved information as the profile. Existing permissions govern personal-information change requests, sending and printing; edit access to another card alone does not add those operations. Employee numbers are assigned within the company and must remain unique. Department, occupation and start date are saved in employee data and shared with the profile. Changes to registered personal information require a request. Administrators select one to three approvers; all approvers registered at submission are required. Requesters cannot approve their own requests. Check the employee name and company employee number. Saved employee data are also used on payslips.",
    "会社の登録料率を確認し、編集可の場合に変更します。":
        "Inspect company rates and change them only with edit access.",
    "該当カードから、権限に応じた保存済み一覧・設定画面を開きます。":
        "Open the saved list or settings available to you from the corresponding card.",
    "開けない・閲覧のみ・編集可は管理者がカードごとに指定します。承認担当者・本人情報や写真の変更承認・会社間の連携や送信は別の責任を維持します。":
        "Administrators assign No access, View only or Can edit for each card. Approvers, approval of personal-information or photo changes, company links and deliveries retain their separate responsibilities.",
    "会社共通の手当を確認し、編集可の場合に金額と適用開始月を保存します。":
        "Inspect company allowances and, with edit access, save amounts and effective months.",
    "保存済みの注文書・注文請書を確認し、編集可の場合だけ作成・変更します。":
        "Inspect saved orders and acceptances; create or change them only with edit access.",
    "社員の保存済み給与を確認します。編集可と給与確認担当者の指定は別です。":
        "Inspect saved employee payroll. Edit access and assignment as a payroll confirmer are separate.",
    "保存済みの出勤表を確認し、勤務の修正は別の編集権限と承認手順に従います。":
        "Inspect saved attendance sheets. Corrections follow their separate edit permission and approval procedure.",
    "サブ管理者・閲覧者に14枚のカードを開けない・閲覧のみ・編集可で指定します。":
        "Assign No access, View only or Can edit for each of the 14 cards for sub-administrators and viewers.",
    "対象者を選び、役割とカードごとの権限を確認して保存します。":
        "Select a person, review the role and access for each card, then save.",
    "閲覧者も指定されたカードが編集可なら数値などを保存できます。カードの編集可は、承認担当者への指定や本人写真の変更承認を追加するものではありません。会社機能のONだけで権限は増えません。":
        "A viewer can save figures when granted edit access to that card. Edit access does not assign the viewer as an approver or grant approval of personal-photo changes. Enabling a company feature does not add permission.",
    "閲覧のみでは登録状況を確認します。編集可の場合に名前と電話番号を登録し、本人専用の招待を作成・更新できます。本登録の承認は管理者または指定された承認担当者が行います。役割やカード権限の変更は管理者の権限付与から行います。":
        "View access shows registration status. Edit access permits entering a name and phone number and creating or regenerating a personal invitation. Administrators or assigned approvers approve initial registration. Administrators change roles and card access from Permissions.",
    "本人の出退勤は本人・勤務先の登録状態と既存の権限に従います。カード権限だけで他人の本人機能は使えません。":
        "Personal clock-in and clock-out follow the employee and workplace registration and existing permissions. Card access alone does not grant use of another person's personal functions.",

    // Employee resource card messages, release 60.
    "本人用の申請・訂正手続きから登録してください。":
        "Use your personal submission or correction process to register this information.",
    "会社またはログイン情報が変更されました。":
        "The company or your login session changed. Reopen this page.",
    "社員資格書類の権限が変更されました。開き直してください。":
        "Your employee resource access changed. Reopen this page.",
    "保存済みの内容を再読み込みして確認してください。": "Reload to check the saved information.",
    "社員資格書類の編集権限を確認してください。":
        "Check your permission to edit employee resources.",
    "資格を再読み込みしてください。": "Reload the qualification list.",
    "確認済み書類の変更は、既存の訂正手続きから申請してください。":
        "Use the existing correction process to request changes to a verified document.",
    "書類が変更されました。再読み込みしてください。":
        "The document changed. Reload before continuing.",
    "この書類へ写真を登録できません。": "A photo cannot be added to this document.",
    "申請の内容を確認できません。一覧を開き直してください。":
        "The request could not be verified. Reopen the list.",
    "社員情報または権限が変更されたため反映していません。申請者に確認と再申請を依頼してください。":
        "The employee information or permissions changed, so this request was not applied. Ask the requester to check and submit it again.",
    "申請の状態が変更されています。一覧を開き直して確認してください。":
        "The request status has changed. Reopen the list to check it.",
    "この申請を処理できません。権限を確認し、一覧を開き直してください。":
        "This request could not be processed. Check your permissions and reopen the list.",
    // Payroll card errors, release 60.
    "給料一覧の会社・権限を確認できません。":
        "The company and your access to the payroll list could not be verified.",
    "給料一覧を再読み込みしてください。": "Reload the payroll list before continuing.",
    "給与の確認状態を再読み込みしてください。":
        "Reload the payroll confirmation status before continuing.",
    "給料確認の会社・権限を確認できません。":
        "The company and your payroll confirmation permissions could not be verified.",
    "確認結果を読み取れません。再読み込みしてください。":
        "The confirmation result could not be verified. Reload before continuing.",
    "給料一覧の権限が変更されました。ホームから開き直してください。":
        "Your payroll list access changed. Open it again from Home.",
    "処理結果を確認できません。再読み込みして確認してください。":
        "The result could not be confirmed. Reload to check the saved state.",
    "給料一覧を読み込めませんでした。再読み込みしてください。":
        "The payroll list could not be loaded. Reload to try again.",
    // Card permissions and employee registration, release 60.
    "従業員登録の編集権限を確認してください。":
        "Check your permission to edit employee registration.",
    "会社情報が変わりました。ホームから開き直してください。":
        "The company changed. Open this page again from Home.",
    "従業員登録の編集権限を確認できませんでした。":
        "Your permission to edit employee registration could not be verified.",
    "初回登録の送信権限がありません。":
        "You do not have permission to issue an initial registration invitation.",
    "会社データの権限を確認できません。":
        "Your permission to access company documents could not be verified.",
    "書類情報を確認できません。": "The document information could not be verified.",
    "会社データを再読み込みしてください。": "Reload the company documents before saving.",
    "保存結果を確認できません。再読み込みしてください。":
        "The save result could not be confirmed. Reload before continuing.",
    "会社・権限を確認できません。": "The company and your permissions could not be verified.",
    // Own driver-license possession; separate from administrator exemptions.
    "持っていない": "I don't have a driver's license",
    "免許証を登録する": "Register a driver's license",
    "未所持": "Not held",
    "本人申告：未所持": "Self-reported: not held",
    "運転免許証（未所持）": "Driver's license (not held)",
    "免許証の保存結果を確認できません。再読み込みして確認してください。":
        "Unable to confirm whether your driver's license status was saved. Reload to check.",
    "免許証の保存結果を確認できません。再読み込みしてください。":
        "Unable to confirm whether your driver's license status was saved. Please reload.",

    // Registration-only emergency fixes.
    "SMS送信サービスが受付済み（受信は未確認）":
        "Accepted by the SMS service (receipt unconfirmed)",
    "招待作成済み（SMSの送信・受信は未確認）":
        "Invitation created (SMS sending and receipt unconfirmed)",
    "従業員の登録状況が変わりました。画面を開き直してください。":
        "The employee registration details have changed. Reopen this screen.",
    "従業員の登録状況を確認できませんでした。再度お試しください。":
        "Could not verify the employee registration status. Please try again.",
    "その他の招待方法": "Other invitation options",
    "Web版SKOを開く": "Open SKO on the web",
    "Google Play内部テストでSKOを入れる": "Install SKO with Google Play internal testing",
    "TestFlightでSKOを入れる": "Install SKO with TestFlight",
    "登録申請を送りました。承認をお待ちください。":
        "Your registration application has been sent. Please wait for approval.",
    "本登録に必要な本人情報と本人写真を登録します。マイナンバーカードの写真は初回申請に不要です。":
        "Enter your personal details and add a photo of yourself. My Number card photos are not needed for your initial application.",
    // Registration invitation flow, release 54.
    "登録SMSを送る": "Send registration SMS",
    "「登録SMSを送る」で本人専用の案内を作成し、SMS送信画面を開きます。送信はSMSアプリで確認してください。\n招待未作成 {value0}人 / 登録済み {value1}人":
        "Choose Send registration SMS to prepare a personal invitation and open your messaging app. Confirm sending in that app.\nNot invited: {value0} / Registered: {value1}",
    "従業員の登録情報が変わりました。再読み込みしてください。":
        "The employee details have changed. Reload the employee list.",
    "招待を確認できません": "Invitation unavailable",
    "SMSのリンクをもう一度開いてください。有効期限が切れている場合は、会社の担当者へ新しい招待をご依頼ください。":
        "Open the link in the SMS again. If the invitation has expired, ask your company for a new invitation.",
    "登録確認済み": "Registration verified",
    "未連携": "Not linked",
    "第一パスワードの本人確認": "Verify identity for the sign-in password",
    "8文字以上のパスワード": "Password (at least 8 characters)",
    "確認済みのメール・電話番号でログインするためのパスワードです。既に設定がある場合は変更します。第二パスワードとGoogle連携は保持します。":
        "This password is for signing in with a verified email or phone number. An existing password will be changed. Your second password and Google account link are kept.",
    "届いた確認コード": "Verification code received",
    "入力した番号へSMSの確認コードを送ります。番号の確認後、第一パスワードと組み合わせてログインできます。":
        "A verification code will be sent by SMS to the number you enter. After verifying the number, you can sign in with it and your sign-in password.",
    "届いた確認メールの案内に従い、この画面を再読み込みしてください。確認後に第一パスワードを設定できます。":
        "Follow the instructions in the verification email, then reload this screen. After verification, you can set your sign-in password.",
    "\n未登録書類は後から追加できます：{value0}":
        "\nMissing documents can be added later: {value0}",
    "手当1{value0}": "Allowance 1 {value0}",
    "事業区分": "Business category",
    "会社条件の版": "Company conditions version",
    "適用条件の確認": "Applicability confirmation",
    "状態を確認できません。再読み込みしてください。": "Unable to check the status. Please reload.",
    "添付・登録情報の確認が必要です。":
        "The attached documents and registration details need to be checked.",
    // Audited authentication and settings interface (release 51).
    "Apple連携を確認中": "Checking Apple account linking",
    "現在のログインを保ったまま、連携の状態を確認しています。":
        "Checking the link while keeping you signed in.",
    "Apple連携を確認しています": "Checking the Apple account link",
    "連携の結果を確認できるまで、Appleの追加は保留です。現在のログイン方法を引き続き使えます。":
        "Adding Apple is on hold until the result can be verified. You can continue using your current sign-in method.",
    "連携の状態を確認できません": "Unable to check the account link",
    "通信状態を確認してから再度お試しください。現在のログイン方法を引き続き使えます。":
        "Check your connection and try again. You can continue using your current sign-in method.",
    "Apple連携を確認しました": "Apple account link verified",
    "同じSKOアカウントへの連携が確認できました。":
        "The link to the same SKO account has been verified.",
    "Appleの本人確認からやり直せます": "You can restart Apple verification",
    "新しくAppleの本人確認を行ってください。": "Start a new Apple identity verification.",
    "追加前の確認ができました。Appleの本人確認と連携はまだ完了していません。":
        "The preliminary checks passed. Apple identity verification and account linking are not complete yet.",
    "このアカウントへのApple連携は確認済みです。":
        "The Apple link to this account has been verified.",
    "Appleアカウントの追加は準備中です。Google・Face IDと現在の会社設定は引き続き使えます。":
        "Adding an Apple account is not available yet. You can continue using Google, Face ID, and your current company settings.",
    "Apple連携は提供準備中です。現在のログイン方法を引き続き使えます。":
        "Apple account linking is not available yet. You can continue using your current sign-in method.",
    "同じログインを保った追加の本人確認が必要です。この接続は準備中です。":
        "Additional identity verification is required while keeping you signed in. This connection is not available yet.",
    "現在のログインを確認できません。Apple追加は開始できません。":
        "Your current sign-in could not be verified. Adding Apple cannot be started.",
    "登録済みGoogleとの連携を確認できないため、Apple追加は開始できません。":
        "The link to your registered Google account could not be verified, so adding Apple cannot be started.",
    "Appleの提供状態または本人の登録状況を確認できませんでした。再確認してください。":
        "Apple availability or your registration status could not be verified. Please check again.",
    "現在のログイン状態を確認できません。設定画面を開き直してください。":
        "Your current sign-in status could not be verified. Reopen Settings.",
    "本人の登録情報を取得できませんでした。再読み込みしてください。":
        "Your registration details could not be loaded. Please reload.",
    "ログイン方法の提供状態を取得できませんでした。再読み込みしてください。":
        "Sign-in method availability could not be loaded. Please reload.",
    "ログイン方法の提供状態の応答を確認できませんでした。再読み込みしてください。":
        "The response for sign-in method availability could not be verified. Please reload.",
    "登録状況と提供状態を確認できませんでした。再読み込みしてください。":
        "Registration status and availability could not be verified. Please reload.",
    "Googleでログインできる方は「通常ログインへ戻る」からログインし、アカウント設定で第一パスワードを設定・変更できます。":
        "If you can sign in with Google, select “Back to sign-in”, sign in, and set or change your sign-in password in Account settings.",
    "この環境ではGoogleログインは利用できません。Googleでログインしていた方は、対応する登録済み端末のSKOでアカウント設定を確認してください。":
        "Google sign-in is unavailable in this environment. If you previously used Google, check Account settings in SKO on a supported device you have already registered.",
    "本パスワードはログイン用で、第2パスワードとは別です。":
        "Your sign-in password is separate from your second password.",
    "Face IDによる第2パスワードの再設定では、本パスワードは変わりません。":
        "Resetting your second password with Face ID does not change your sign-in password.",
    "登録済みの電話番号または確認済みメールと、保存した本パスワードを使います。Google用のパスワードとは別です。":
        "Use your registered phone number or verified email with your saved sign-in password. This is separate from your Google password.",
    "この画面からの再設定・SMS復旧は利用できません。":
        "Password reset and SMS recovery are unavailable on this screen.",
    "現在のログイン": "Current sign-in",
    "このログインで使った認証": "Authentication used for this sign-in",
    "連携済みのログイン方法": "Linked sign-in methods",
    "パスワードと本人確認": "Passwords and identity verification",
    "第一パスワード（ログイン用）": "Sign-in password",
    "第二パスワード（重要情報用）": "Second password (sensitive information)",
    "重要情報用の端末内設定：{state}": "Device setting for sensitive information: {state}",
    "この端末での利用：{state}": "Availability on this device: {state}",
    "生体認証の登録あり（本人確認は未実施）": "Biometrics enrolled (identity not verified yet)",
    "生体認証の未登録または利用不可": "Biometrics not enrolled or unavailable",
    "端末内の本人確認です。ログイン方法の連携や番号所有確認とは別です。":
        "This verifies your identity on this device. It is separate from linking sign-in methods or verifying phone ownership.",
    "ログイン情報": "Sign-in details",
    "ログイン用の電話番号": "Sign-in phone number",
    "登録確認済み（今回の番号所有確認ではありません）":
        "Registration verified (phone ownership was not verified this time)",
    "連携アカウント": "Linked accounts",
    "連携状況を確認できません": "Unable to check the account link",
    "現在のアカウントに連携を追加": "Link a method to your current account",
    "アカウントの復旧": "Account recovery",
    "マスター復旧用メール（2件）": "Master recovery emails (2)",
    "本人確認して確認・変更": "Verify your identity to view or change",
    "有効・未使用": "Enabled, unused",
    "有効・使用あり": "Enabled, used",
    "承認済み・登録待ち": "Approved, awaiting registration",
    "審査待ち": "Awaiting review",
    "{count}人登録済み": "{count} workers registered",
    "{count}現場登録済み": "{count} sites registered",
    "{count}グループ登録済み": "{count} groups registered",
    "{count}件の連携が有効": "{count} active links",
    "{count}件受信済み": "{count} messages received",
    "{count}件登録済み": "{count} records registered",
    "作業員マスター": "Worker records",
    "作業員の登録が必要です": "Workers need to be registered.",
    "現場マスター": "Site records",
    "現場の登録が必要です": "Sites need to be registered.",
    "通信グループの準備が必要です": "Communication groups need to be set up.",
    "有効なLINE連携はまだありません": "There are no active LINE links yet.",
    "会社に紐付いたLINE受信はまだありません":
        "No LINE messages linked to this company have been received yet.",
    "正式な勤怠実績はまだありません": "There are no recorded attendance entries yet.",
    "LINE受信実績": "LINE messages received",
    "名称・単位・0以上の金額を入力してください": "Enter a name, unit, and amount of zero or more.",
    // Audited fixed interface text (release 51).

    "PDF・画像未登録": "No PDF or image uploaded",
    "{value0} / 保存済み": "{value0} / Saved",
    "{value0} / 地点 {value1}件": "{value0} / {value1} stops",
    "{value0}からデータが届いています": "Data received from {value0}",
    "{value0}から受信した{value1}件を協力会社フォルダへ保存します。":
        "Save {value1} items received from {value0} to the subcontractor folder.",
    "{value0}のデータはすべて保存済みです": "All data from {value0} has been saved",
    "{value0}のデータを一括保存しました": "All data from {value0} has been saved",
    "{value0}の協力会社フォルダへ保存しました。":
        "Saved to the subcontractor folder for {value0}.",
    "{value0}へ会社提出書類を送信しました": "Company documents sent to {value0}",
    "{value0}へ送信しました": "Sent to {value0}",
    "{value0}を一覧から外します。履歴・送信済みデータは削除しません。":
        "Remove {value0} from the list. History and previously sent data will be retained.",
    "　現在 {value0}歳": "  Age {value0}",
    "その他特記事項": "Other special notes",
    "サイン: {value0}": "Signature: {value0}",
    "ルートを保存できませんでした: {value0}": "Could not save the route: {value0}",
    "上位会社へ送信（{value0}件）": "Send to the parent company ({value0} items)",
    "今回のファイル・受信データに対象投稿なし・保存版を維持":
        "No matching posts in this upload or received data; saved version retained",
    "今回の投稿から候補 {value0}件 ／ ": "Candidates from this upload: {value0} / ",
    "件数：{value0}件": "Items: {value0}",
    "任意": "Optional",
    "休止中": "Inactive",
    "会社データ {value0}件": "Company data: {value0} items",
    "保存済みの押印記録との一致を確認しました。相手承認・適用日まで現行条件を保持します。":
        "The saved seal record matches. Current terms remain in effect until the other party approves and the effective date is reached.",
    "保有者不明": "Unknown holder",
    "原額を別途加算：下請け会社の支払証明書（税・福利厚生費の対象外）":
        "Add the original amount separately to the subcontractor payment certificate (excluded from tax and welfare costs)",
    "原額を別途加算：取引会社の請求書（税・福利厚生費の対象外）":
        "Add the original amount separately to the client invoice (excluded from tax and welfare costs)",
    "基本総額（円）": "Base total (JPY)",
    "夜間{value0}h": "Night {value0}h",
    "夜間{value0}時間": "Night {value0} hours",
    "実行結果を確認できません。自動再送せず、再読み込みで保存記録を確認してください。":
        "The result could not be confirmed. Do not resend automatically; reload to check the saved record.",
    "対象期間 終了（YYYY-MM-DD）": "Period end (YYYY-MM-DD)",
    "対象期間 開始（YYYY-MM-DD）": "Period start (YYYY-MM-DD)",
    "対象版・条件・会社印または利用者が変わりました。再読み込みして確認し直してください。":
        "The version, terms, company seal, or user has changed. Reload and review again.",
    "工事名の初期文": "Default project name",
    "工事場所の初期文": "Default project location",
    "平米単価（円）": "Rate per m² (JPY)",
    "従業員情報なし": "Employee information unavailable",
    "手当1": "Allowance 1",
    "承諾文（{order_date}を注文書日に置換）":
        "Acceptance text ({order_date} is replaced with the order date)",
    "提出ファイル {value0}枚登録済み": "{value0} submission files uploaded",
    "操作を実行できません。確認項目・適用開始日・利用状態を見直してください。":
        "The action could not be completed. Review the checklist, effective date, and availability.",
    "新規資格名: {value0}": "New qualification name: {value0}",
    "既存資格: {value0}": "Existing qualification: {value0}",
    "日報未確定": "Daily report not finalized",
    "早出{value0}h": "Early work {value0}h",
    "早出{value0}時間": "Early work {value0} hours",
    "月別表を開いて確認・入れ直し": "Open the monthly table to review or replace data",
    "有効期限 {value0}": "Expiry date: {value0}",
    "未登録書類は後から追加してください：{value0}": "Add the missing documents later: {value0}",
    "残業{value0}h": "Overtime {value0}h",
    "残業{value0}時間": "Overtime {value0} hours",
    "注文書の冒頭文": "Order introduction text",
    "消費税額（円）": "Consumption tax (JPY)",
    "理由: {value0}": "Reason: {value0}",
    "税率（%）": "Tax rate (%)",
    "経費明細の表示先：下請け会社の支払証明書":
        "Expense details appear on the subcontractor payment certificate",
    "経費明細の表示先：取引会社の請求書": "Expense details appear on the client invoice",
    "自社が負担する経費として管理します。": "Manage this as an expense paid by your company.",
    "表面未登録": "Front not uploaded",
    "表面登録済み": "Front uploaded",
    "裏面なし": "No back image",
    "裏面登録済み": "Back uploaded",
    "読み取り {value0}件": "Scanned: {value0} items",
    "課税対象額（円）": "Taxable amount (JPY)",
    "資格マスター: {value0}": "Qualification master: {value0}",
    "走行距離 {value0} km": "Mileage: {value0} km",
    "車両を更新しました。": "Vehicle updated.",
    "車両を登録しました。": "Vehicle registered.",
    "車両一覧で確認できます。": "You can view it in the vehicle list.",
    "車両番号 {value0}": "Vehicle registration: {value0}",
    "追加{value0}枚": "{value0} additional images",
    "送信できませんでした: {value0}": "Could not send: {value0}",
    "送信方法：{value0}": "Send via: {value0}",
    "駐車場 {value0}": "Parking: {value0}",
    // Default traffic shortcuts (release 50).
    "雨雲": "Rain radar",
    "その他①": "Other 1",
    "その他②": "Other 2",
    // Runtime attendance states on the home screen (release 49).
    "未出勤": "Not clocked in",
    "本日は退勤済": "Clocked out for today",
    "出勤中": "Clocked in",
    "位置情報＋写真": "Location and photo",
    // Dedicated initial registration pages (release 48).
    "初回登録は専用ページで進めます。": "First-time setup has its own page.",
    "初回登録へ進む": "Go to first-time setup",
    "初めて利用する方はこちらから進んでください。": "Choose how you will start using SKO.",
    "従業員として初めて利用する": "Start as an employee",
    "会社から届いたSMSの初回パスワードや従業員登録QRは、従業員の初回登録で使います。":
        "Use the initial password from your company's SMS or your employee registration QR on the employee first-time setup page.",
    "通常ログインの「初回登録へ進む」→「従業員として初めて利用する」を選ぶ（招待リンクからは直接専用画面へ）":
        "From regular sign-in, choose Go to first-time setup, then Start as an employee. An invitation link opens the dedicated page directly.",
    // Initial setup and sign-in helper text (release 47).
    "個人情報登録": "Personal information",
    "提出書類登録": "Submitted documents",
    "資格設定": "Qualification settings",
    "送信へ": "Send options",
    "管理者本人の氏名・電話番号などを登録します。":
        "Register the administrator's name, phone number and other personal details.",
    "会社名・住所・連絡先などの会社基本情報を登録します。":
        "Register the company name, address, contact details and other basic information.",
    "会社として提出・保管する書類を確認・登録します。":
        "Review and register documents the company submits or keeps.",
    "会社で使う資格種類・資格情報を確認し、必要な資格を設定します。":
        "Review qualification types and information, then select the qualifications your company needs.",
    "登録済み従業員へ、端末に合った案内と本人専用の初回ログイン情報を送ります。":
        "Send registered employees guidance for their device and their personal initial sign-in details.",
    "通常ログイン": "Regular sign-in",
    "登録済みのGoogle・Apple、または確認済みの電話番号・メールと本パスワードを使います。":
        "Sign in with your linked Google or Apple account, or a verified phone number or email and your sign-in password.",
    "重要情報": "Sensitive information",
    "第2パスワード。対応端末ではFace ID / Touch IDも利用できます。":
        "Use your second password. Face ID or Touch ID is also available on supported devices.",
    "会社情報（請求書に記載）": "Company information (shown on invoices)",
    "振込先金融機関（請求書に記載）": "Bank details (shown on invoices)",
    "重要情報のロック解除に生体認証を使用します":
        "Use biometric authentication to unlock sensitive information.",
    '初回パスワード': 'Initial password',
    '本パスワード（ログイン用）': 'Sign-in password',
    // Approved Workpass introduction; portability remains an explicit vision.
    "SKOとは": "About SKO",
    "あなたの歩みを、次の仕事へ。": "Your journey, your next opportunity.",
    "SKO・ワークパス": "SKO / Workpass",
    "ワークパス：プロフィール・経歴・資格を、本人とともに次の職場へつなぐ仕組みを目指します":
        "Workpass aims to carry your profile, work history and qualifications with you to your next workplace.",
    "個人の仕事の情報と、会社が管理する情報を区別します":
        "Keep personal work information separate from company-managed information.",
    "会社には、人員管理・勤怠・給与・書類業務を支える総合ツール":
        "For companies, a comprehensive tool for workforce management, attendance, payroll and documents.",
    "業種を問わず、働く人と会社をつなぎます":
        "Connecting working people and companies across industries.",
    "ワークパスはSKOが目指す仕事の情報を持ち歩く仕組みです。会社をまたぐ情報の引継ぎ・共有は、本人の選択と権限を確認しながら整備しています。ベータ版で利用できる機能と今後の構想を分けてご案内します。":
        "Workpass is SKO's vision for carrying your work information with you. Cross-company transfer and sharing are being developed with checks of each person's choices and access rights. We distinguish features available in the beta from future plans.",

    "プロフィール・ヘルプ・印刷": "Profile, help and printing",
    "プロフィール / ヘルプ": "Profile / Help",
    "プロフィールを開く": "Open Profile",
    // Updated personal-profile help chapters (on-screen text; PDFs remain Japanese).
    "本人の誕生日・個人口座": "Your date of birth and personal bank account",
    "本人の誕生日・個人口座は「個人プロフィール」に登録します。会社書類や家族の誕生日とは別に保存します。社員番号・所属・職種・入社日は社員データで管理します。":
        "Register your date of birth and personal bank account in Personal profile, separately from company documents and family dates of birth. Employee numbers, company membership, job roles and joining dates are managed in employee records.",
    "「個人プロフィール（本人の誕生日・個人口座）」を開く":
        "Open Personal profile (your date of birth and bank account)",
    "本人の誕生日や個人口座を入力": "Enter your date of birth or personal bank account",
    "「変更内容を確認して保存」で内容と本人確認を済ませる":
        "Use Review changes and save, confirm the details and verify your identity",
    "使い方は「使い方・説明書」、印刷はPDFプレビューから開く":
        "Open How to use / Manuals for instructions, or PDF preview to print",
    "本人の情報を会社への提出書類や家族の誕生日とは別に登録します。":
        "Register your personal information separately from company documents and family dates of birth.",
    "プロフィール → 個人プロフィール": "Profile → Personal profile",
    "本人の誕生日を入力": "Enter your date of birth",
    "銀行名・支店名・口座番号・口座名義・口座種別を入力":
        "Enter the bank, branch, account number, account holder and account type",
    "「変更内容を確認して保存」を押す": "Tap Review changes and save",
    "内容と本人確認を済ませて保存": "Confirm the details, verify your identity and save",
    "本人の誕生日は介護保険の年齢判定に使用します。口座の表示・変更には本人確認が必要です。会社書類の口座を自動で取り込まず、発行済み給与明細も書き換えません。保存結果が不明な時は「保存結果を確認」を使い、重ねて保存しないでください。":
        "Your date of birth is used to determine age eligibility for nursing care insurance. Identity verification is required to view or change your bank account. Company-document bank accounts are not imported automatically, and issued payslips are not changed. If a save result is uncertain, use Check save result without saving again.",
    "本人の誕生日は介護保険の年齢判定に使用します。連携済み本人の誕生日が未登録の場合、介護保険の計算前に本人の登録が必要です。未連携の従業員や会社管理の精算情報は会社側の登録を使用します。会社書類の口座を自動で取り込まず、発行済み給与明細も書き換えません。保存結果が不明な時は「保存結果を確認」を使い、重ねて保存しないでください。プロフィールの「アカウント削除の案内」で受付状況を確認できます。現在、削除受付は停止しています。":
        "Your date of birth is used to determine age eligibility for nursing care insurance. Linked employees must register a missing date of birth before that calculation. Unlinked employees and company-managed settlement information use company records. Company-document bank accounts are not imported automatically, and issued payslips are not changed. If a save result is uncertain, use Check save result without saving again. Account deletion information in Profile shows the intake status. Deletion intake is currently paused.",
    "自分の氏名、電話番号、写真、会社SKO ID等を確認します。本人の誕生日・個人口座は「個人プロフィール」で登録します。":
        "View your name, phone number, photo and company SKO ID. Register your date of birth and personal bank account in Personal profile.",
    "プロフィール画面へ移動します。「個人プロフィール（本人の誕生日・個人口座）」から本人情報を開けます。":
        "Open Profile, then Personal profile (your date of birth and bank account).",
    "本人の誕生日と個人口座は、所属会社や会社への提出書類、家族の誕生日とは別に保存します。誕生日は介護保険の年齢判定に使用します。銀行名・支店名・口座番号・口座名義・口座種別を入力し、「変更内容を確認して保存」から内容と本人確認を済ませて保存します。口座の表示にも本人確認が必要です。会社書類の口座を自動で取り込むことはなく、発行済み給与明細も書き換えません。保存結果が不明な時は「保存結果を確認」を使い、重ねて保存しないでください。アカウント削除の案内では受付状況を確認できます。現在、削除受付は停止しています。":
        "Your date of birth and personal bank account are stored separately from company membership, company documents and family dates of birth. Your date of birth is used for nursing care insurance age eligibility. Enter the bank, branch, account number, account holder and type, then use Review changes and save to confirm and verify your identity. Viewing the account also requires verification. Company-document bank accounts are not imported automatically, and issued payslips are not changed. If a save result is uncertain, use Check save result without saving again. Account deletion information shows the intake status; intake is currently paused.",

    // Personal profile, same-route locale changes, and bounded save errors.
    "個人プロフィール": "Personal profile",
    "個人プロフィール（本人の誕生日・個人口座）":
        "Personal profile (your date of birth and bank account)",
    "所属会社や会社書類とは別の本人情報":
        "Your personal information, separate from company records",
    "本人の誕生日・個人口座。会社への提出書類や家族の誕生日とは別に保存します。":
        "Your date of birth and personal bank account are saved separately from company documents and family dates of birth.",
    "本人の誕生日（YYYY-MM-DD）": "Your date of birth (YYYY-MM-DD)",
    "本人の誕生日": "Your date of birth",
    "個人口座": "Personal bank account",
    "介護保険の年齢判定に使用します。":
        "Used to determine age eligibility for nursing care insurance.",
    "この個人プロフィールに口座の記録があります。":
        "This personal profile has a bank account record.",
    "この個人プロフィールに口座は登録されていません。":
        "No bank account is registered in this personal profile.",
    "本人確認して口座を表示": "Verify identity and view account",
    "銀行名": "Bank name",
    "支店名": "Branch name",
    "口座番号（7桁）": "Account number (7 digits)",
    "口座名義": "Account holder",
    "口座種別": "Account type",
    "普通": "Ordinary deposit",
    "当座": "Current account",
    "貯蓄": "Savings account",
    "個人口座の登録を削除する（確認後に反映）":
        "Remove the personal bank account (after confirmation)",
    "変更内容を確認して保存": "Review changes and save",
    "前回の保存結果を確認するまで、新しい保存は行いません。":
        "No new save is allowed until the previous result is checked.",
    "保存結果を確認": "Check save result",
    "確認して保存": "Confirm and save",
    "個人情報を保存しますか？": "Save your personal information?",
    "変更する項目：{items}\nこの本人アカウントの個人情報として保存します。会社書類・発行済み給与明細は変更しません。":
        "Changes: {items}\nSave these as personal information for this account. Company documents and issued payslips will not change.",
    "個人情報を保存しました。": "Personal information saved.",
    "個人情報": "Personal information",
    "個人情報の本人確認": "Verify your identity",
    "ログイン用の本パスワードで本人確認してください。会社の書類情報は変更しません。":
        "Verify your identity with your sign-in password. Company document information will not change.",
    "本人確認": "Verify identity",
    "ログイン用の本パスワード": "Sign-in password",
    "本人確認して変更": "Verify identity and change",
    "機能を有効にする": "Enable feature",
    "機能を一時停止する": "Pause feature",
    "有効": "Enabled",
    "一時停止": "Paused",
    "「{label}」を{state}にします。ログイン用の本パスワードで本人確認してください。":
        "Set {label} to {state}. Verify your identity with your sign-in password.",
    "本人確認からやり直してください。": "Start identity verification again.",
    "ログイン状態と本パスワードを確認してください。":
        "Check your sign-in session and sign-in password.",
    "ログイン状態が変わりました。本人確認をやり直してください。":
        "Your sign-in session changed. Verify your identity again.",
    "本パスワードで本人確認できませんでした。もう一度お試しください。":
        "Your sign-in password could not be verified. Try again.",
    "ログイン状態が変わりました。画面を開き直してください。":
        "Your sign-in session changed. Reopen this screen.",
    "個人情報を利用できません。": "Personal information is unavailable.",
    "個人情報を確認できません。未登録とは判断せず、再読み込みしてください。":
        "Could not load your personal information. Reload to check whether information is registered.",
    "本人確認を利用できません。": "Identity verification is unavailable.",
    "口座内容を確認できません。再度読み込んでください。":
        "The bank account could not be checked. Reload it.",
    "本人の誕生日をYYYY-MM-DD形式で確認してください。":
        "Check your date of birth in YYYY-MM-DD format.",
    "銀行名・支店名・口座種別・7桁の口座番号・口座名義を確認してください。":
        "Check the bank, branch, account type, seven-digit account number and account holder.",
    "保存できませんでした。変更結果を確認してから操作してください。":
        "Could not save. Check the result before taking another action.",
    "保存結果を確認できません。再送せず「保存結果を確認」を選んでください。":
        "The save result is uncertain. Do not resend; select Check save result.",
    "保存結果は不明です。再送せず、そのまま保持しています。":
        "The save result is unknown. Your input is retained without resubmitting.",
    "保存結果を確認できません。再送せず保持しています。":
        "Could not verify the save result. Your input is retained without resubmitting.",
    "このブラウザでは安全に保存できません。別の端末をご利用ください。":
        "Safe saving is unavailable in this browser. Use another device.",
    "別のタブで保存処理中です。結果を確認してから操作してください。":
        "Another tab is saving. Check its result before taking another action.",
    "保存処理の結果を確認できません。再送せず状況を確認してください。":
        "The save result could not be verified. Check the status without resending.",

    "保存済み日報 {count}件": "{count} saved reports",
    "写真付き {count}件": "With photos: {count}",
    "写真無し {count}件": "Without photos: {count}",
    "{number}件目 / {kind}": "Report {number} / {kind}",
    "日報 {count}件": "Reports: {count}",
    "画面を横向きにしてサインしてください": "Rotate your screen to landscape to sign.",
    "この日報の内容と報告者サインは保存済みです。重複登録は不要です。責任者本人のサインは対象メンバーが取得できます。内容の変更には編集承認が必要です。":
        "The report content and reporter signature are saved. No duplicate report is needed. Any report member can collect the supervisor's own signature. Changes require edit approval.",
    "{name}さんが日報を登録しました": "{name} registered the daily report",
    "退勤後の日報登録": "Daily report after clock-out",
    "退勤後の日報通知について": "About report registration reminders",
    "対象の日報を再開": "Resume this report",
    "対象の日報を確認できません。管理者が勤務原本を確認してください。":
        "Report unavailable. Ask an administrator to verify the original work record.",
    "日報と退勤の対応確認が必要です。管理者に確認してください。":
        "The daily report needs to be matched to the clock-out record. Ask an administrator to check.",
    "日報の必須項目が未登録です。": "Required report fields are incomplete.",
    "日報の報告者サインが未登録です。": "The reporter signature is missing.",
    "報告者の登録は完了しています。現場責任者のサイン待ちです。":
        "The reporter has completed the report. Waiting for the site supervisor's signature.",
    "日報は署名済みです。給与・勤怠への反映確認が必要です。":
        "The report is signed. Check that payroll and attendance have been updated.",
    "日報の状態を確認できません。": "Report status is unavailable.",
    "ログイン状態が変わりました。通知を開き直してください。":
        "Your session changed. Reopen the notification.",
    "通知の日報を確認できません。対象・権限・接続を確認してください。":
        "Could not load the daily report linked to this notification. Check the report, your permissions and your connection.",
    "日報の状態が変わったか、対象を確認できません。再読み込みしてください。":
        "The report changed or its target is unavailable. Reload it.",
    "日報登録通知の提供状態を確認してください。未登録が解消したという意味ではありません。":
        "Check report-reminder availability. This does not mean the report is complete.",
    "この日報の登録に関する未完項目はありません。給与への反映完了を示すものではありません。":
        "All report registration steps are complete. Payroll updates still need to be checked.",
    "通知を既読にしても日報の未登録は解消しません。保存済みの退勤と同じ日・勤務先の日報を再開します。もう一度出勤・退勤する必要はありません。報告者の登録、責任者のサイン待ち、署名済みの給与反映待ちは別の状態です。給与への反映済みとは、この通知だけでは判断しません。":
        "Reading a notice does not complete the report. Resume the report for its saved checkout date and workplace; do not clock in or out again. Reporter registration, supervisor signature and signed payroll projection are separate states. This notice alone does not prove payroll projection.",
    "単価未確認": "Rate not verified",
    "{amount}円／{unit}": "JPY {amount} / {unit}",
    "時間・日・月の単位ごとに、追加ボタンから手当を登録します。登録済みの手当も同じ一覧で編集・削除できます。会社共通手当は現在登録されている名前と単価を共通の見出しから確認します。権限不足や取得失敗などで単価を照合できないときは「単価未確認」と表示し、0円とは扱いません。ここでの現在単価は過去の給与への適用額とは別です。「共通設定」で編集します。「個別手当」はこの社員だけの設定です。同名でも保存元を分けて保持し、共通を個別へコピーしません。会社共通の定義や確定済み明細は、この社員の手当編集では削除しません。保存結果を確認できない場合は入力を保持し、再送せず保存済みの状態を確認します。":
        "Add allowances by hour, day or month. Edit or remove registered individual allowances in the same list. The company section shows current registered names and verified rates. If a rate cannot be verified because of permissions or a read failure, it is shown as unverified, not zero. Current rates are separate from rates applied to past payroll. Use Company settings to edit shared allowances. Individual allowances apply only to this employee. Items with the same name retain separate sources and are not copied automatically. Editing this employee's allowances does not delete shared definitions or finalized statements. If a save result is uncertain, keep the input and check the saved state without resending.",
    "個別手当（この社員だけ）": "Individual allowances (this employee only)",
    "同じPDFを印刷・共有します。登録した下請け会社は出勤なしでも支払証明書をプレビューできます。会社角印のON／OFFは会社データで設定し、3帳票へ共通反映します。確認印・承認印と履歴は保持します。連携会社との注文書・注文請書の確認機能が利用できる場合は、内容と自社角印の使用を確認して承認します。請求書は最終承認と同時に記録し、通常の担当者承認はそのまま行えます。支払証明書の「注文書の内容確認・角印」は内容確認であり、支払確定ではありません。取引会社・協力会社の「受領した承認済み書類」で相手からの書類を別ページで開き、同じ承認済みPDFを印刷・共有できます。通信結果が不明なときは「結果を確認」を使い、同じ申請を重ねて送らないでください。過去の承認済み書類は現在と内容が異なる場合があります。単体の書類生成・印刷はこれまでどおり利用できます。":
        "Print and share the same PDF. Registered subcontractors can preview a payment certificate without attendance. Company seal visibility is managed in Company Data; confirmation stamps and approval history are retained. When linked-company confirmation is available, review the document and explicitly approve use of your own registered company seal. This accompanies final invoice approval and preserves ordinary assigned approvals. Order content review on a payment certificate does not finalize payment. Open Received approved documents in customer or partner registration to view the other company's separate copy and print or share the same approved PDF. If delivery is uncertain, use Check result without sending another request. Archived approved content may differ from the current document. Existing standalone generation and printing remain available.",
    "承認済み注文請書を開く": "Open approved order acknowledgement",
    "注文書の内容確認・角印": "Review order and company seal",
    "承認済み注文書を開く": "Open approved order",
    "受領した承認済み書類": "Received approved documents",
    "確認する内容": "What you are confirming",
    "会社に登録した自社の角印の使用を承認します": "I approve use of our registered company seal",
    "確認して承認": "Confirm and approve",
    "過去の承認済み書類を開く": "Open archived approved document",
    "注文請書の確認": "Review order acknowledgement",
    "注文書の確認": "Review order",
    "請求書の最終承認と注文請書の内容を確認しました":
        "I have reviewed final invoice approval and the order acknowledgement",
    "支払証明書と注文書の内容を確認しました": "I have reviewed the payment certificate and order",
    "請求書の最終承認と注文請書への自社角印の使用を、一度の操作で記録します。":
        "Record final invoice approval and use of our seal on the order acknowledgement together.",
    "支払証明書・注文書の内容確認と自社角印の使用を記録します。支払確定は行いません。":
        "Record content review of the payment certificate and order, and use of our company seal. This does not finalize payment.",
    "前の確認申請を保持しています。新しい申請は送信しません。":
        "The original confirmation request is retained. No new request will be sent.",
    "受領した承認済み書類はありません。": "No approved documents have been received.",
    "過去の承認済み書類です。現在の内容とは異なる場合があります。":
        "This is an archived approved document and may differ from current content.",
    "現在の書類内容とは異なる承認時点の書類です。":
        "This document shows the content at approval and differs from the current document.",
    "過去の承認済み書類": "Archived approved document",
    "承認済み書類": "Approved document",
    "確認結果が不明です。「結果を確認」で同じ申請の結果を確認してください。":
        "The result is uncertain. Use Check result to look up the original request.",
    "まだ結果を確認できません。同じ申請を保持しています。":
        "The result is not yet available. The original request is retained.",
    "自社の角印を使用できる管理者の確認が必要です。":
        "An administrator authorized to use your company seal must confirm.",
    "他の担当者の確認が終わってから、もう一度開いてください。":
        "Reopen after the other assigned reviewers have confirmed.",
    "先に注文書・注文請書の内容を保存してください。":
        "Save the order or order acknowledgement content first.",
    "書類の角印確認機能はまだ利用できません。": "Document seal confirmation is not yet available.",
    "書類の内容が変わっています。過去の承認済み書類を開くことができます。":
        "The document has changed. You can open the archived approved version.",
    "この書類の角印使用はまだ承認されていません。":
        "Use of the seal on this document has not been approved.",
    "書類・会社連携・承認権限を確認して、もう一度開いてください。":
        "Check the document, company connection and approval permissions, then reopen.",
    "印刷・共有を完了できません。書類を再読み込みしてください。":
        "Could not print or share. Reload the document.",
    "{type}・{year}年{month}月以降の未確定給与":
        "{type} unfinalized payroll from {year}/{month}",
    "反映対象 {target}件　除外 {excluded}件　要確認 {unresolved}件":
        "To update: {target} · Excluded: {excluded} · Needs review: {unresolved}",
    "{type}の共通手当の給与反映を開始する":
        "Start applying common allowances to {type} payroll",
    "未確定給与への反映を登録しました。対象 {target}件・除外 {excluded}件。":
        "The payroll update request was registered. To update: {target} · Excluded: {excluded}.",
    "{type} {month} 適用登録済み": "{type} {month}: update request registered",
    "共通手当を保存した後は「未確定給与への反映」を開き、日給・時給・月給と適用開始月を選んで「対象を確認して反映」を押します。対象・除外・要確認の件数を確認し、必要な承認にチェックして「確認して反映」を押してください。登録済み手当がある場合は先に共通手当を保存します。日ごとの旧手当は、その手当を選択した出勤日だけが対象です。結果が不明な場合は「結果を確認」を使い、重ねて申請しないでください。反映できることを確認できない場合も設定の保存はできます。従来の反映画面が出る場合は「給与への適用月」で対象月を選び「保存済み手当を適用」を使います。反映件数・除外理由を確認し、計算保留や件数不明を全件反映済みと扱わないでください。適用月は当月以降で、確定済み給与・手動調整は変更しません。旧単価は登録済み設定の折りたたみ欄に保持します。有給支給額・通常勤務の夜間割増が未登録なら設定を確認し、計算完了と判断しないでください。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "After saving common allowances, open Apply to unfinalized payroll, select daily, hourly or monthly pay and the start month, then choose Review targets and apply. Check target, excluded and review counts and provide the required approval before confirming. Save existing shared allowances first. Legacy daily allowances count only the attendance dates on which that allowance was selected. If the result is unknown, use Check result for the same request; do not submit another request. Settings can still be saved when payroll application is unavailable. If the earlier screen appears, choose Payroll application month and Apply saved allowances. Review recalculation counts and exclusion reasons; pending calculations or unknown counts do not mean all payroll was updated. Start months must be current or future. Finalized payroll and manual adjustments are retained. Legacy rates remain in the saved settings' collapsed section. Check missing paid-leave pay and ordinary night premiums before treating calculation as complete. For daily pay, a paid-leave day uses the registered daily rate; for hourly pay its initial value is eight hours at the hourly rate and can be edited. Monthly pay uses the configured daily amount as a breakdown without adding to base salary or deducting for paid leave. Automatic calculation is unavailable while server preparation is pending. Only approved paid leave that does not overlap attendance is included; finalized payroll is retained.",
    "未確定給与への反映": "Apply to unfinalized payroll",
    "保存済みの共通手当・適用開始月": "Saved common allowances and start month",
    "対象を確認して反映": "Review targets and apply",
    "結果を確認": "Check result",
    "反映方法を確認しています": "Checking how to apply allowances",
    "共通手当の登録・保存は利用できます": "You can register and save common allowances",
    "反映方法を確認": "Check application availability",
    "共通手当を給与へ反映": "Apply common allowances to payroll",
    "対象・除外・要確認の詳細": "Items to update, exclusions and review details",
    "確定済み給与・手動調整は保持します。未保存の編集は含みません。":
        "Finalized payroll and manual adjustments are retained. Unsaved edits are excluded.",
    "日報で選んだ手当を、選択した日数で反映する":
        "Apply allowances for the days selected in daily reports",
    "同じ日は1回。選んでいない日は加算しません。":
        "Each date counts once. Unselected dates are not added.",
    "要確認の設定を解消してから反映してください。":
        "Resolve settings requiring review before applying.",
    "適用準備を確認できません。給与は変更されません。":
        "Readiness could not be verified. Payroll will remain unchanged.",
    "適用月の設定を確認してください。詳細は確認理由を開いてください。":
        "Check the start month. Open the review reason for details.",
    "確認して反映": "Confirm and apply",
    "日報で選んだ日数を反映しています。同じ日は1回、未選択の日は0回です。":
        "Uses dates selected in daily reports: once per selected date and zero for unselected dates.",
    "ログイン情報が変わりました。画面を開き直してください。":
        "Your login information has changed. Please reopen this screen.",
    "給与への反映を確認できません。時間をおいて、もう一度確認してください。":
        "Payroll application could not be verified. Try checking again later.",
    "前の給与反映の確認記録を読み取れません。給与への反映を止めています。":
        "Could not load the previous payroll update request. Further updates are paused.",
    "給与反映の設定を取得できません。もう一度確認してください。":
        "Payroll application settings could not be loaded. Check again.",
    "給与反映の結果を確認できません。「結果を確認」で同じ申請の結果を確認してください。":
        "The result is unknown. Use Check result to look up this same request.",
    "給与へ反映できませんでした。保存済みの設定を再読み込みして確認してください。":
        "Could not apply to payroll. Reload and review the saved settings.",
    "まだ結果を確認できません。同じ申請を保持しています。時間をおいて確認してください。":
        "The result is not available yet. The same request is retained. Check again later.",
    "結果を確認できません。同じ申請を保持しています。":
        "The result could not be verified. The same request is retained.",
    "先に共通手当を保存してください。保存後に未確定給与へ反映できます。":
        "Save common allowances first, then apply them to unfinalized payroll.",
    "給与への反映を確認できません。設定を保存後、もう一度確認してください。":
        "Payroll application could not be verified. Save settings and check again.",
    "既存の適用開始月は前倒しできません。開始月を確認してください。":
        "An existing start month cannot be moved earlier. Check the start month.",
    "適用開始月の設定を確認してください": "Check the start month",
    "手動設定の給与は保持します": "Manually adjusted payroll is retained",
    "確定済み給与は保持します": "Finalized payroll is retained",
    "ログインと連絡先、重要情報を開く本人確認、ログイン方法の追加を分けて表示します。":
        "Sign-in and contact details, verification for sensitive information and adding sign-in methods are shown separately.",
    "重要情報を開く本人確認": "Verification for sensitive information",
    "ログインと連絡先": "Sign-in methods and contact details",
    "従業員の初回登録": "Employee initial registration",
    "管理者は初回登録、従業員は会社から届いた登録QRを使います。":
        "Administrators use initial registration. Employees use the registration QR received from their company.",
    "初めて使う方": "First-time users",
    "電話番号でログイン": "Sign in with phone number",
    "登録済みの方法でログインしてください。初めて使う方は下の初回登録へ進んでください。":
        "Sign in with a method already registered to your account. For first-time use, continue to initial registration below.",
    "週間表示は日付・曜日を大きめに同じ行へ表示し、祝日名は小さく細い文字で表示します。休みの日は右側だけに「休み」を表示します。小さい画面や文字拡大時は週間一覧を上下にスクロールできます。手当が多い日は横にスワイプして確認します。月間カレンダーは祝日を赤い日付で表示し、祝日名は表示しません。A4印刷プレビューはカレンダー右上の印刷ボタン、または画面下から開けます。プレビューを閉じるとフッター表示を戻します。出勤表一覧のフッターから、権限のある管理者・サブ管理者が勤怠管理を開けます。勤怠管理で出退勤の打刻だけがあり給与用の勤務記録がない日は「未確定」と表示します。保存済み打刻を確認し、出勤を選んで現場・人工・作業内容を登録してください。保存するまでは給与の日数へ加算しません。以前の出勤が履歴化済みと表示された場合は、記録と写真を保持して「新しい出勤を始める」で保留を解除し、新しく撮影・出勤してください。通信結果が未確認の場合は同じ記録で再確認します。GPSの小数表示がDBで丸められても同じ撮影記録として照合します。本人・会社・勤務・写真・時刻が違う記録は再利用しません。夜勤が翌朝・翌月へ続く場合も、退勤と日報は出勤した勤務日にまとめます。未退勤の勤務が複数ある場合は退勤対象を選択してください。日報からホームへ戻ると勤務状態を再確認します。退勤済みで未退勤の勤務がなければ「本日は退勤済」と表示し、退勤ボタンは無効になります。新しい出勤を登録できます。選択中の車両・ルートが停止中の場合は、通常出勤へ変更してください。出勤時の現場・ルート・車両を引き継ぎ、実際の出退勤時刻は保持します。週間表示は開いた時に本日を含む週を表示し、今日の勤務日は枠で確認できます。週/月を切り替え、月間集計では出勤日数・残業・早出・夜間・回数制手当を確認できます。日付・勤務修正・有給画面から戻った後も下部ナビを再表示します。勤務修正が承認された日は有給との重複を解消し、給与明細・請求書の自動計算にも反映します。同じ日の複数現場は勤務量を合算して確認してください。勤務区分と承認済み有給を確認し、重複を避けます。給与条件の警告がある場合は個別給与設定と会社の支給条件を確認してください。途中現場の記録が有効な会社では、複数現場ルートの出勤後、ホームの本日の勤怠報告にある「現場到着」「現場移動」から記録画面を開きます。青いボタンだけ操作でき、到着後は移動、移動後は次の到着が青になります。未出勤・退勤済み・記録を確認できない場合は無効です。GPS＋写真方式は到着時に位置と写真を記録し、移動時は時刻のみ記録します。手動方式は到着・移動とも時刻のみ記録します。作業する登録済みルートの現場を選び、「現場到着」を押します。途中現場は保存後の案内を確認してホームへ戻り、作業終了時に「現場移動」を押します。移動の保存と日報・サイン（または作成しない）の完了後、次の現場到着の案内を確認してホームへ戻ります。最後の現場に到着すると到着・移動ボタンは無効になり、退勤だけ操作できます。退勤保存時に最後の現場を同時に終了し、日報・サインを登録します。取得失敗は直ちに案内し、確認で閉じても記録に残します。保留中はホームの「保留記録を再確認」から対象と写真を変更せず同じ記録を再確認します。現場移動の保存後、この訪問の日報を作成するか選びます。日報を途中で閉じた場合はホームの「現場別日報を再開」で続けられます。退勤後・機能OFF・勤務報告を非表示にした場合も再開できます。署名完了または作成しないの確定後に次の現場へ進みます。同日の同じ現場も訪問ごとに分かれます。":
        "Review weekly and monthly attendance, overtime and allowances. In Attendance Management, clock-only days without payroll work records are marked Unfinalized. Review saved clock times, select Work and confirm the site, work quantity and description before saving. The day is not added to payroll until its work record is saved. Existing permissions, approved leave, report signatures and route visit flows still apply.",
    "出退勤の打刻があります。勤務内容を確認して出勤として登録してください。削除する場合は削除ボタンで確認してください。":
        "Clock records exist. Review the work details and register the work. Use the Delete button and confirmation to remove records.",
    "出退勤の打刻がありますが、給与用の勤務記録は未確定です。出勤を選び、現場・人工・作業内容を確認して登録してください。":
        "Clock records exist, but the payroll work record is not finalized. Select Work, verify the site, work quantity and description, then save.",
    "登録後の変更には承認が必要です。変更申請の準備が整うまで編集できません。":
        "Changes after registration require approval. Editing is unavailable until change requests are ready.",
    "資格証を確認": "View qualification certificate",
    "登録後の変更について": "About changes after registration",
    "本人と管理側の社員資格は同じカードで表示します。画面下の「資格を登録」から初回の資格情報を登録できます。登録済み資格の表面・裏面・追加写真は確認できます。管理側の登録済み内容・写真の直接変更と資格削除は停止中です。登録後の変更には承認が必要です。変更申請の準備が整うまで編集できません。写真が空の場合の追加も登録後の変更に含みます。本人の既存変更申請、資格マスター、原本確認・提出状態の確認、既存の権限は維持します。":
        "Personal and employee qualifications use the same cards. Use Register Qualification for the initial qualification details. Saved front, back and extra photos remain viewable. Direct changes to saved employee qualification details or photos and deletion are unavailable. Changes after registration require approval; editing is unavailable until change requests are ready. Adding a photo to an empty slot also changes a registered record. Existing personal change requests, qualification master data, original-document and submission checks, and permissions remain available.",
    "本人書類・本人資格・社員書類・社員資格の4一覧を統一しています。資格マスターなど既存の管理機能・権限は維持します。基本情報・給与・勤怠の画面や登録データを、この見た目の統一で変更することはありません。管理側の資格は初回の資格情報登録と写真の確認を利用できます。登録済み資格の内容・写真の変更と削除には承認が必要なため、変更申請の準備が整うまで直接編集できません。未登録の表面・裏面への写真追加も登録後の変更です。本人の既存申請、原本確認・提出状態の確認は維持します。":
        "The four personal and employee document and qualification lists share one layout. Existing qualification master data and permissions remain unchanged. This layout does not change basic information, payroll, attendance or stored records. Employee qualifications still support initial detail registration and photo viewing. Changes to saved details or photos and deletion require approval and remain unavailable until change requests are ready. Adding a front or back photo to an empty slot is also a change after registration. Existing personal requests and original-document and submission checks remain available.",
    "保存完了": "Saved",
    "ルート一覧へ": "Back to routes",
    "ルートを登録しました。ルート一覧で確認できます。":
        "The route was registered. Review it in the route list.",
    "ルートを更新しました。ルート一覧で確認できます。":
        "The route was updated. Review it in the route list.",
    "ルート登録では責任者名・責任者電話番号を入力できます。責任者名はルート日報のサインに初期表示され、日報で入力し直せます。未登録の場合は手入力します。マスターで車両またはルートがOFFの場合、その機能の新しい選択・登録と、選択したままの新しい出勤は利用できません。通常出勤へ変更する場合は停止中の選択を解除してください。車両だけがOFFでルートがONの場合は、車両を選択せずルート出勤を利用できます。勤務中の現場到着・現場移動・退勤と、既存の勤務・車両・ルートの履歴確認は継続できます。選択を解除しても勤務中の現場・ルートや履歴は変更しません。ルートの登録・更新が保存されたら完了案内を表示します。「ルート一覧へ」で戻り、保存した内容を確認してください。保存に失敗した場合は入力を保持するため、内容を確認して再試行してください。":
        "Enter a responsible person and phone number when registering a route. The name pre-fills the route daily report signature and can be edited there. Enter it manually when absent. When the master switches vehicles or routes off, new selection, registration and new attendance with that selection are unavailable. Clear stopped selections to use ordinary attendance. When only vehicles are off, route attendance remains available without a vehicle. Arrival, departure, clock-out and existing records remain available during an active shift. Clearing a selection does not change an active shift or its history. After a route is saved, a completion message appears. Choose Back to routes to review it. If saving fails, your input is retained for review and retry.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・天気カード・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。請求書の通知では対象の請求書と対象月を確認し、「請求書を開く」で帳票へ進みます。金額が未確定、または出力の準備が整っていない間は帳票を開けません。対象が見つからない場合は他の請求書を表示しません。帳票の承認情報を読み込めない場合は、帳票を表示せず再読み込みをご案内します。解消しない場合は管理者へ確認してください。アプリを離れたりログイン状態が変わったりすると、請求書のプレビューと確認画面を閉じます。戻ったら通知から対象を確認してください。既に送信した承認・保存の結果は、履歴を確認してください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button, Weather card or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・天気カード・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。請求書の通知では対象の請求書と対象月を確認し、「請求書を開く」で帳票へ進みます。金額が未確定、または出力の準備が整っていない間は帳票を開けません。対象が見つからない場合は他の請求書を表示しません。帳票の承認情報を読み込めない場合は、帳票を表示せず再読み込みをご案内します。解消しない場合は管理者へ確認してください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button, Weather card or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "承認情報を確認できません。請求書を再読み込みしてください。":
        "Approval information could not be verified. Reload the invoice.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・天気カード・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。請求書の通知では対象の請求書と対象月を確認し、「請求書を開く」で帳票へ進みます。金額が未確定、または出力の準備が整っていない間は帳票を開けません。対象が見つからない場合は他の請求書を表示しません。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button, Weather card or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "第2認証後、請求書画面へ移動します。月末の承認通知では対象の請求書を確認し、「請求書を開く」から帳票へ進みます。":
        "After secondary authentication, open Invoices. Month-end approval notifications show the matching invoice; choose Open invoice to view the document.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・天気カード・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button, Weather card or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    '対象の申請は完了済み、または閲覧できません。': 'This request is complete or unavailable.',
    '通知の対象を確認できません。通知一覧を更新して、もう一度お試しください。':
        'The notification target could not be verified. Refresh notifications and try again.',
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・天気カード・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button, Weather card or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "一覧は名前の下に最新メッセージを2行まで表示し、更新日時を右上に表示します。未読は各トークとタブの赤い数字で確認でき、表示したメッセージは既読になります。グループ作成時に写真を選べます。参加中の作成者または既存の管理権限がある利用者は「グループ設定」の「写真を変更」から変更できます。写真未設定では標準アイコンを表示します。写真の保存が失敗した場合は再試行できます。友達の氏名をタップすると公開名・所属会社を確認して個別トークを開始できます。写真と会社名は承認済み友達の公開情報だけを取得し、取得不可では未確認と標準アイコンを表示します。個別トーク上部の検索は読み込み済み本文のみが対象です。結果を押すと元の発言へ移動します。ログイン利用者が変わると検索・公開プロフィール画面を閉じます。グループでは友達招待、承認/拒否、メンバー確認、脱退、メンバー追放ができます。グループを右スワイプするとピン留め・通知音、左スワイプすると非表示・削除を選べます。個別トークも右スワイプでピン留め・通知音を設定できます。個別トークを左スワイプして削除を確認すると、自分のこの端末の一覧から外します。相手の一覧・友達関係・メッセージは削除せず、友達から再開すると一覧へ戻ります。これらの一覧設定はログイン利用者ごとに保存します。ホームでチャットをOFFにしても保存済みの会話や設定は削除しません。現場タブには利用権限のある現場チャットが表示されます。個別トークやグループトークを開いた後でも、上部のタブを押すとそのタブの一覧へ戻れます。通常グループを先に作成した後でも、トーク機能（︙）またはグループ設定の「LINEトークを追加」から連携できます。グループ名・写真・メンバーはそのままです。本文は古い投稿が上、新しい投稿が下です。トークの日付は吹き出しの上に小さく表示します。当日は省略し、同じ月は日、同じ年は月日、別の年は年月日を表示します。時刻はこれまでどおり確認できます。一覧には一番新しいメッセージを表示し、送受信のあったグループだけ更新します。招待の通知から開くと、その通知に対応する招待を表示します。完了済み、または閲覧できない招待は操作できません。承認・拒否の処理中は、結果が出るまでお待ちください。":
        "Names appear above a two-line latest-message preview, with the update time at the upper right. Red number badges show unread messages for conversations and tabs, and messages become read when displayed. Choose a photo when creating a group. Participants who created the group or hold existing management permission can change it in Group Settings. Groups without a photo use the standard icon. Retry if saving the photo fails. Tap a friend's name to review their public name and company and start a direct chat. Only approved-friend public details are fetched; unavailable details use an unverified label and standard avatar. The search at the top of a direct conversation searches only loaded message bodies. Tap a result to return to its original message. Search and public-profile screens close when the signed-in user changes. Groups support invitations, acceptance or rejection, member lists, leaving and member removal. Swipe a group right for pinning or notification sounds, or left to hide or delete it. The Sites tab shows site chats you are permitted to access. After opening a direct or group chat, tap a tab at the top to return to that tab's list. After creating an ordinary group, add LINE from Talk functions (︙) or Group settings. The existing group keeps its name, photo and members. Messages run from older at the top to newer at the bottom. Lists show the latest message and refresh only the group with a sent or received event. Direct chats also support right-swipe pinning and notification sound settings. Confirming a left-swipe removal hides only this account's conversation on this device. It does not delete messages, friendship or the other person's list. Reopen the same chat from Friends to restore it. Turning off the Home chat entry retains conversations and local settings. Opening an invitation notification shows its matching invitation. Completed or unavailable invitations cannot be acted on. After choosing accept or decline, wait for the result before trying again. Small dates appear above messages: today is omitted, other dates in this month show the day, dates in this year show month and day, and other years show year, month and day. Message times remain visible.",
    '対象の招待は完了済み、または閲覧できません。': 'This invitation is complete or unavailable.',
    "設定の「会社共通手当」を開く": "Open Company Common Allowances in Settings",
    "会社が複数ある場合は設定する会社を選ぶ":
        "If several companies are listed, select the company to configure",
    "日給・時給・月給と支給・控除を選び、画面下部の追加・登録を使う":
        "Choose daily, hourly or monthly pay and earnings or deductions, then use Add and Register at the bottom of the screen",
    "旧設定は「関連設定」の「消費税・福利厚生費・旧単価」から開く":
        "Open existing settings under Related Settings, then Consumption Tax, Welfare and Legacy Rates",
    "会社共通手当を読み込めない場合は編集・保存できません。表示された案内を確認してください":
        "If Company Common Allowances cannot be loaded, editing and saving are unavailable. Check the guidance shown on screen",
    '登録済み現場ID・正式名でも検索できます':
        'You can also search by registered site ID or formal name',
    'アカウント削除': 'Account Deletion',
    'アカウント削除の案内': 'Account Deletion Information',
    '受付状況と業務記録の保護について': 'Request status and protection of business records',
    'アカウント削除の受付は現在停止しています。':
        'Account deletion requests are currently unavailable.',
    '給与・請求・署名済み日報など会社に必要な記録の保護を確認中です。ここでは削除を実行できません。':
        'Protection of required company records, including payroll, invoices and signed daily reports, is being verified. Deletion cannot be performed here.',
    '削除申請はありません': 'No deletion request',
    '削除申請受付済み（削除未完了）': 'Deletion request received (not completed)',
    '削除処理中（削除未完了）': 'Deletion in progress (not completed)',
    '削除処理の確認が必要です': 'The deletion process needs review',
    '削除処理完了': 'Deletion completed',
    '削除申請の状態を確認できません': 'Could not check the deletion request status',
    '処理予定日は完了を保証するものではありません。':
        'The scheduled date does not guarantee completion.',
    '自分の氏名、電話番号、写真、会社SKO ID等を確認します。アカウント削除の案内では受付状況を確認できます。現在、削除受付は停止しています。':
        'Review your name, phone number, photo and company SKO ID. Account Deletion Information shows your request status. Deletion requests are currently unavailable.',
    '画面操作に迷った時は説明書の該当ページを開き、「ここを押す」表示を確認してください。プロフィールの「アカウント削除の案内」で受付状況を確認できます。現在、削除受付は停止しています。':
        'Open the relevant manual page and look for the button guide. In Profile, Account Deletion Information shows your request status. Deletion requests are currently unavailable.',
    "編集を開始": "Start editing",
    "編集を開始すると以前のサインを解除します。編集後に報告者と責任者の再サインが必要です。":
        "Starting an edit clears the earlier signatures. New reporter and supervisor signatures are required after editing.",
    "ホームへ戻る": "Return home",
    "日報の編集を完了しました。保存して確定しました。":
        "Daily report editing is complete. Your changes were saved and finalized.",
    "編集完了": "Editing completed",
    "編集を完了": "Complete editing",
    "責任者サインを確認しました。「編集を完了」で保存・確定します。":
        "Supervisor signature is ready. Select Complete editing to save and finalize.",
    "編集後に報告者・責任者のサインを登録し、「編集を完了」を押してください。画面を開き直した場合は責任者サインを再入力してください。":
        "After editing, add both signatures and select Complete editing. Re-enter the supervisor signature after reopening this screen.",
    "このサインを確認": "Confirm this signature",
    "編集申請の状態を確認できません。日報を再読み込みしてください。":
        "The edit request could not be verified. Reload the daily report.",
    '承認済みの編集を開始': 'Start approved editing',
    '編集できる状態になりました。編集後は報告者・責任者のサインを登録してください。':
        'Editing is enabled. Add new reporter and supervisor signatures after editing.',
    '保存済みトーク': 'Saved received talks',
    "閲覧のみ": "Read only",
    "単位別の支給・控除": "Earnings and deductions by unit",
    "時間単位": "Hourly",
    "日にち単位": "Daily",
    "既存の支給枠・控除枠の見出し下に、時間単位・日単位・月単位のタブがあります。初期表示は月単位です。PC・鉄骨などの手当1〜3は支給の日単位で設定し、勤怠でその手当を選択した日数に応じて支給します。「手当1〜3を登録」で保存します。家族手当・交通費は固定枠ではなく月単位の追加支給として名称変更・追加・削除できます。既存金額は月単位の同名項目へ合算して引き継ぎ、登録時に旧固定分を残して二重加算しません。時間数は対象月に明示入力するか、登録済み残業・早出・夜間時間を選びます。日単位は同じ日の複数現場を1日と数える実出勤日数で、人工数ではありません。月単位は月1回です。選んだ月から条件が有効になり、従来の直接金額は保持します。時間数の未入力は計算保留で、確定済み給与は変更しません。社員を選び、日給・時給・月給の青いタブで給与形態を選択して単価を入力します。残業・早出・夜勤・休日の単価と計算式は「詳細設定」を開いて確認します。支給・控除はタブで切り替えます。月単位の下部の「追加」「登録」は従来の月額支給・控除を扱います。時間・日単位は枠内の「追加」「登録」で対象月の条件を保存し、給与を再計算します。保存した支給額・控除額は給料明細へ反映します。タブを切り替えても入力中の内容は保持します。最終更新日はヘッダー右側で確認できます。控除の月単位は、所得税・雇用保険・健康保険・厚生年金保険・介護保険・住民税の順に固定枠を表示し、その下に追加・名称変更・削除できる控除を並べます。固定枠には給料明細と同じ自動計算結果を表示し、必要な項目だけ手入力で修正できます。「税・保険料を登録」で対象月の修正額を保存し、給料明細へ反映します。0円も手入力修正として有効です。「自動計算に戻す」で修正を解除できます。保険料の修正は所得税の計算にも反映します。「計算式・設定」から個人の加入条件・標準報酬・扶養人数や会社の登録料率を確認できます。未設定・未計算は0円とせず計算待ちです。住民税は通知書の各月額を確認して入力します。原則として毎年6月の給与から切り替わります。6月と7月以降の金額が異なる場合は開始月を分けて登録します。登録額は次の変更開始月まで継続し、「住民税だけ保存」で変更します。以前の社会保険一括額は個別条件を設定するまで保持し、推測で内訳へ分割しません。残業=基準時給×1.25、早出=基準時給×1.25、夜勤=日額換算×1.5、休日出勤=日額換算×1.35、休日夜勤=日額換算×1.6を初期式とし、倍率・1日時間を変更保存できます。日給の場合は日額÷1日時間から時給換算、時給の場合は同じ倍率体系を直接適用します。単価欄へ1円以上を直接入力すると自動値より優先し、0円は自動計算です。追加支給/控除は名称変更・追加・削除でき、0円は給与明細に非表示です。給料日・締め日・確認者は会社データの共通設定を参照します。月給では月固定給と計算用の日額基準を分けて登録します。登録済みの手動単価を確認し、保存後に再計算された給与明細を確認してください。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "Below the Payments and Deductions headings are Hour, Day and Month tabs; Month opens initially. Allowances 1–3, such as PC and steel-frame work, are configured under Payments / Day and paid for the attendance dates on which they are selected. Use Save allowances 1–3. Family and commuting allowances are editable monthly additional payments, not fixed fields. Existing amounts carry over into same-named monthly items without retaining and adding the old fixed amounts again. For hourly items, enter the month's hours explicitly or select recorded overtime, early-start or night hours. Daily items use actual attendance dates, counting multiple sites on one day once; this is separate from person-days. Monthly items apply once a month. Conditions take effect from the selected month, while existing directly entered amounts are retained. Missing hours leave the calculation pending. Finalized payroll is unchanged. Select an employee, choose the blue Daily, Hourly or Monthly pay tab and enter the rate. Open Detailed settings for overtime, early-start, night-work and holiday rates and formulas. Switch between Payments and Deductions. For Month, use Add and Register at the bottom for the existing monthly payments and deductions. For Hour and Day, use Add and Register within the section to save conditions for the selected month and recalculate payroll. Saved payments and deductions appear on payslips. Unsaved input is retained when switching tabs. The last update date appears at the right of the header. Monthly deductions show fixed fields in this order: income tax, employment insurance, health insurance, employees' pension insurance, nursing care insurance and residence tax. Editable additional deductions follow. Fixed fields show the same automatic amounts as payslips; manually correct only the items needed. Use Save taxes and insurance to save corrections for the selected month and apply them to payslips. JPY 0 is a valid manual correction. Restore automatic calculation clears corrections. Insurance corrections also update income tax. Formulas and settings shows personal enrollment conditions, standard remuneration, dependant counts and company rates. Unset or uncalculated amounts remain pending rather than becoming zero. Enter residence tax from each month's official notice. Changes normally start with June payroll. If June differs from July onward, register separate effective months. Each amount continues until the next effective month; use Save residence tax only to change it. Previous combined social-insurance amounts are retained until individual conditions are configured, without an assumed breakdown. Initial formulas are overtime = base hourly rate × 1.25, early start = base hourly rate × 1.25, night work = daily equivalent × 1.5, holiday work = daily equivalent × 1.35, and holiday night work = daily equivalent × 1.6. Multipliers and hours per day can be changed and saved. Daily pay is converted to an hourly base by dividing by hours per day; hourly pay uses the same multipliers directly. A directly entered rate of JPY 1 or more takes priority over the automatic value; JPY 0 means automatic calculation. Additional payments and deductions can be renamed, added or deleted; zero-valued items are hidden on payslips. Pay dates, closing dates and reviewers come from Company data. Monthly pay stores the fixed monthly salary separately from the daily calculation basis. Review saved manual rates, then check the recalculated payslip after saving. One day of paid leave uses the registered daily wage for daily pay; for hourly pay, the default is hourly rate × 8 hours and can be changed manually. Monthly pay uses the configured daily amount for the breakdown without adding it to the basic monthly salary or reducing salary for paid leave. Automatic calculation is unavailable while server setup is pending. Only approved paid leave that does not overlap work records is calculated, and finalized payroll stays unchanged.",
    "給料一覧の上部に左「税率設定」・右「個別給料設定」が同じ幅で並びます。管理者・閲覧者だけが開けます。税率設定はホーム・メニューの単独ボタンからは開かず、この入口に集約します。閲覧者は閲覧のみです。社員を選び、給与形態・単価・支給または控除の順に設定します。":
        "At the top of Payroll Review, Tax Rates appears on the left and Individual Payroll Settings on the right with equal widths. Only administrators and viewers can open them; viewers remain read-only. The standalone tax-rate shortcut is removed from Home and Menu. Select an employee to review their wages and earnings or deductions.",
    "個別給料設定": "Individual payroll settings",
    "日単位": "Daily",
    "円／日": "JPY/day",
    "勤怠でこの手当を選択した日数に応じて支給します。":
        "Paid for attendance dates where this allowance is selected.",
    "手当1〜3を登録": "Register Allowances 1–3",
    "月単位": "Monthly",
    "単価（円／時間）": "Rate (yen/hour)",
    "単価（円／日）": "Rate (yen/day)",
    "単価（円／月）": "Rate (yen/month)",
    "項目名を入力してください": "Enter an item name",
    "単価は0以上の整数で入力してください": "Enter a non-negative whole number for the rate",
    "同じ単位の項目名が重複しています": "Item names must be unique within the same unit",
    "登録できませんでした。入力内容を保持しています":
        "Registration failed. Your input has been retained",
    "項目はありません": "No items",
    "登録中": "Registering",
    "対象月の時間数を入力してください": "Enter the hours for the selected month",
    "時間数の取得方法": "Hours source",
    "対象月の時間数を入力": "Enter monthly hours",
    "登録済み残業時間": "Recorded overtime hours",
    "登録済み早出時間": "Recorded early-start hours",
    "登録済み夜間時間": "Recorded night hours",
    "対象月の時間数": "Hours for the selected month",
    "対象月": "Selected month",
    "月を変更しますか？未登録の入力内容は保存されません。":
        "Change month? Unsaved input will not be retained.",
    "月を変更": "Change month",
    "単位別設定を取得できません。サーバー準備状況を確認してください。":
        "Unit settings could not be loaded. Check server readiness.",
    "単位別設定を保存し、対象月の給与を再計算しました":
        "Unit settings saved and payroll recalculated for the selected month",
    "支給・控除ごとに時間・日・月の単価を登録します。時間数は対象月に明示入力するか、登録済みの残業・早出・夜間時間を選びます。日単位は実出勤日数で、同じ日の複数現場は1日です。月単位は月1回で日割りしません。選択した月から条件が有効になり、従来の直接金額は別に保持されます。未入力の時間数は計算保留になります。確定済み給与は変更しません。":
        "Register hourly, daily and monthly rates for earnings and deductions. Enter explicit hours for the selected month or choose recorded overtime, early or night hours. Daily units count actual attendance dates, with multiple sites on one date counted once. Monthly units apply once per month without prorating. Conditions start in the selected month and existing direct amounts are retained separately. Missing hours block calculation. Finalized payroll remains unchanged.",
    "請求書の読み込みに時間がかかっています。通信を確認して再試行してください。":
        "Loading the invoice is taking too long. Check your connection and retry.",
    "PDFのページ画像が空です。再試行してください。": "The PDF page image is empty. Please retry.",
    "PDFの画面表示に時間がかかっています。再試行してください。":
        "Rendering the PDF is taking too long. Please retry.",
    "PDFのページを表示できませんでした。再試行してください。":
        "No PDF pages could be displayed. Please retry.",
    "PDFのページ画像を表示できませんでした。": "The PDF page image could not be displayed.",
    "PDFを表示できませんでした": "The PDF could not be displayed",
    "請求書プレビューを生成できませんでした": "The invoice preview could not be generated",
    "PDFデータが空です。": "The PDF data is empty.",
    "下の印刷・保存共有ボタンから同じPDFを開くこともできます。":
        "You can also open the same PDF using the Print or Save and share buttons below.",
    'PDFのページを描画できませんでした。再試行してください。':
        'The PDF page could not be rendered. Please retry.',
    "請求書が0件の場合は「一覧を再読み込み」で保存済みの請求書を確認します。複数現場の請求は退勤時の正式日報のサインを根拠にします。途中の訪問日報だけでは確定しません。同じ日に同じ取引会社を複数現場で訪問しても1人工、異なる取引会社は会社ごとに1人工です。別の請求数量申請・承認は不要です。退勤署名・訪問先・登録単価を確認できない場合は請求額を未確定と表示します。請求書の承認印は別の確認操作です。退勤日報や単価を確認した後、一覧を再読み込みしてください。請求書は預け済みの「御請求書」テンプレートを基準にA4縦で表示します。明細は「作業所名 / 工事内容 / 数量 / 単価 / 請求金額」で、出勤実績がある現場ごとに正式名称を表示します。請求書用の残業単価・早出単価は現場管理で個別に登録し、給与計算用単価とは分けて管理します。手当は出勤データに登録された実際の手当名を「（手当名）」として表示し、現場管理の同名手当単価を使います。明細は35行を基本とし、外側に印刷余白を確保します。確認印は氏名を表示せず印影のみ表示し、会社角印は登録会社名から採用済み角印案Aで自動生成します。承認者は1〜3名を設定でき、1名でも承認を完了できます。プレビュー下部の「承認履歴・印影設定」で自分の承認を取り消して再承認し、印影の日付を手動指定または会社設定に戻せます。会社設定の日付は締め日・実際の承認日・日付なしから選び、実際の承認日時と履歴は変更しません。請求書の確認・承認印の名字は、承認待ちの本人が「承認印に表示する名字」で明示入力します。新しい承認時に名字を固定し、名字のみの円印を表示します。氏名・承認日時・役割と過去の承認印は変更しません。未設定・未導入の印影は従来表示を保持し、姓名を推測分割しません。設定が利用できるまで待つ必要があります。請求金額枠と確認印枠は隣り合う独立した枠とし、請求金額枠は請求先名の直下へ配置します。下部の「お支払約定日」と「金額」は同じ横幅で表示します。プレビュー・PDF・印刷・共有は同じ帳票生成を使います。PDFの画面表示に失敗した場合は「再試行」を押せます。生成済みPDFがある場合は、画面表示に失敗しても下の印刷・保存共有ボタンから同じPDFを開けます。プレビューは2本指で拡大縮小、拡大後はドラッグ移動できます。プレビューの「保存・共有」から、iPhoneでは「ファイルに保存」を選ぶと表示中のPDFを保存できます。根拠や請求設定の確認待ちは「未確定」と表示し、0円で確定した請求書と区別します。未確定の請求書を含む年間合計も未確定です。":
        "Multiple-site billing uses the signed formal checkout report. Intermediate visit reports alone do not finalize billing. Each worker/day/customer is billed for one man-day, including several sites or revisits for the same customer; different customers are billed separately. No additional billing-quantity submission or approval is required. Missing checkout signatures, visit evidence or registered rates leave the amount unconfirmed. Invoice seal approval is a separate confirmation. If no invoices are shown, Reload list reads saved invoices again.  Invoices use the supplied adopted Invoice template in A4 portrait format. Detail columns are Site / Work Description / Quantity / Rate / Amount, with the official name shown for each site with attendance. Invoice overtime and early-work rates are registered separately in Site Management from payroll rates. Allowances use the actual allowance names saved with attendance, shown in parentheses, and the matching site allowance rates. The base layout has 35 detail rows with outer print margins. Confirmation areas show stamps without a separate name label. The company seal is generated dynamically from the registered company name in the adopted seal design. Assign 1–3 approvers; one approver can complete approval. Approval History and Stamp Settings below the preview let you cancel and reapprove your own approval, specify a display date manually or return to the company policy. Company date options are closing date, actual approval date or no date; actual approval timestamps and history remain unchanged. The amount and confirmation-stamp boxes are adjacent independent boxes, with the amount directly below the client name. Payment Due Date and Amount at the bottom have equal widths. Preview, PDF, printing and sharing use the same report generator. If rendering fails, select Retry. When a PDF has been generated, the Print or Save and share buttons below can still open the same PDF even if the preview fails. Pinch to zoom and drag the zoomed preview. Pending approvers explicitly enter the surname shown on their own invoice seal. A new approval fixes the surname in a snapshot and renders a surname-only circle. Full names, actual timestamps, roles and previous seals remain unchanged. Unconfigured or unavailable seals retain their existing display; names are never guessed or split. Surname configuration requires server readiness. Choose Save / Share in the preview, then Save to Files on iPhone to save the displayed PDF. Unconfirmed sources are distinct from a genuine zero total; annual totals remain unconfirmed if any included invoice is unconfirmed.",
    "日報一覧の使い方": "Daily report list help",
    "日報一覧・保存": "Daily reports and exports",
    "現場一覧へ": "Back to sites",
    "新規日報": "New daily report",
    "日報一覧のヘルプ": "Daily report list help",
    "月まとめて共有・保存": "Share / save month",
    "日報・写真を読み込み中…": "Loading reports and photos…",
    "現場名一覧": "Sites",
    "この月の保存済み日報はありません。": "There are no saved reports for this month.",
    "保存済み日報 {count}枚": "{count} saved reports",
    "{year}年{month}月": "{year}-{month}",
    "{day}日（{weekday}）": "{weekday} {day}",
    "日報なし": "No report",
    "写真情報を再読み込み": "Reload photo information",
    "日報を確認中…": "Checking reports…",
    "写真付き {count}枚": "With photos: {count}",
    "写真無し {count}枚": "Without photos: {count}",
    "日報を選択（古い順）": "Choose a report (oldest first)",
    "{number}枚目 / {kind}": "Report {number} / {kind}",
    "作成時刻未取得": "Creation time unavailable",
    "作成 {hour}:{minute}": "Created {hour}:{minute} JST",
    "古い日報へ（左スライド）": "Older report (swipe left)",
    "次の日へ（右スライド）": "Next day (swipe right)",
    "選んだ日報を取得できませんでした。一覧を再読み込みしてください。":
        "Could not load the selected report. Reload the list.",
    "日報を取得できませんでした。": "Could not load the report.",
    "日報プレビュー": "Daily report preview",
    "日報を編集できませんでした。ログイン状態を確認してください。":
        "Could not edit the report. Check that you are signed in.",
    "日報を印刷できませんでした": "Could not print the report",
    "訪問日報": "Site visit report",
    "ルート日報": "Route report",
    "月曜日": "Monday",
    "火曜日": "Tuesday",
    "水曜日": "Wednesday",
    "木曜日": "Thursday",
    "金曜日": "Friday",
    "土曜日": "Saturday",
    "日曜日": "Sunday",
    "日報一覧を取得できません。ログイン状態を確認して再読み込みしてください。":
        "Could not load the report list. Check that you are signed in and reload.",
    "請求数量を開けませんでした。ログインを確認して再読み込みしてください。":
        "Could not open billing quantities. Check that you are signed in and reload.",
    "現場名一覧から現場を選ぶと、上下にスクロールする月の日付一覧を開きます。日付・曜日は土曜日が青文字、日曜日と日本の祝日が赤文字です。祝日が土曜日と重なる場合は赤文字を優先します。◀・▶で月を切り替え、ヘッダーの「月まとめて共有・保存」で全現場または開いている現場の保存済み日報をZIPにまとめます。各日の「写真無し」「写真付き」は実際に保存した日報の枚数です。同じ日が複数枚なら古い順に選べます。プレビューは通常表示で右スライドすると次の日報登録日、左スライドすると古い日報へ進み、矢印でも切り替えできます。ダブルタップで帳票を拡大中は横移動で帳票内を確認します。再度ダブルタップで通常表示へ戻すと日報をスライド切替できます。拡大中も下の矢印で日報を変更できます。「編集」から選択した日報を開きます。署名済み日報の変更制限はそのままです。「＋」で新規日報を作成します。訪問先ごとの日報と、退勤時のルート日報を別々に表示します。日報を選ぶと、保存済みの内容とサインでプレビューを開きます。下の印刷ボタンで1件ずつ印刷でき、共有ボタンから「ファイルに保存」を選べます。同じ日に同じ現場の日報が複数ある場合は件目の番号で区別できます。作成時刻は日本時間です。まとめて保存はZIP形式です。複数現場の請求は退勤時の正式日報のサインを根拠にします。途中の訪問日報だけでは確定しません。同じ日に同じ取引会社を複数現場で訪問しても1人工、異なる取引会社は会社ごとに1人工です。別の請求数量申請・承認は不要です。退勤署名・訪問先・登録単価を確認できない場合は請求額を未確定と表示します。請求書の承認印は別の確認操作です。給与や出勤表の人工は変更しません。":
        "Multiple-site billing uses the signed formal clock-out report. Intermediate visit reports alone do not finalize billing. Each worker/day/customer is billed for one person-day, including several sites or revisits for the same customer; different customers are billed separately. No additional billing-quantity submission or approval is required. Missing clock-out signatures, visit evidence or registered rates leave the amount unconfirmed. Invoice seal approval is a separate confirmation. Choose a site to open its vertically scrolling monthly date list. Dates and weekdays are blue on Saturdays and red on Sundays and Japanese public holidays. A holiday that falls on Saturday takes red priority. Use the month arrows and the header Share / save month button to export reports for all sites or the selected site as a ZIP. Without photos and With photos count actual saved reports once; when several reports share a date, select them in creation order, oldest first. In normal view, swipe right to the next date with a saved report or left to an older report; arrows also work. Double-tap the PDF to enter zoom mode and pan inside the document. Double-tap again to return to normal report swiping. The bottom arrows can change reports even while zoomed. Edit opens that exact saved report with existing finalized-report restrictions. Use + to create a report. Site visit and route clock-out reports remain separate. Each preview uses the saved contents and signatures and can be printed or shared to Files. Same-day reports have individual numbers, and creation times use Japan time.",
    "月別の現場名一覧へ移動します。現場を選ぶと上下スクロールの日付一覧を開けます。":
        "Opens the monthly site list. Choose a site to open its vertically scrolling date list.",
    "◀・▶で月を変更し、ヘッダーの「月まとめて共有・保存」で全現場または選択した現場の日報をZIPにまとめます。登録日には実際の保存日報を「写真無し」「写真付き」の枚数で表示し、同じ日が複数枚なら古い順に選べます。日報の文字は大きめです。プレビューは右スライドで次の日、左スライドで古い日報へ進みます。印刷と編集ボタンがあり、署名済み日報の編集制限は維持します。「＋」から新規日報を作成できます。報告者名は当日日報の出勤メンバーから選択し、手入力で修正できます。責任者名は登録された現場・ルートの責任者から初期表示し、未登録の場合は手入力します。保存済み署名の名前を優先します。移動時の日報は訪問別に保存し、責任者サイン後に次の現場へ進みます。訪問別日報は報告者サイン後、内容と数量・報告者名・手書きサインを変更できません。責任者サインで仕上げてください。途中で閉じても同じ訪問の日報を再開できます。通常退勤の日報とは別に保存し、勤怠と給与を重複登録しません。訪問別日報のサインは勤務全体の退勤ではありません。通常の退勤後に日報のサインを終え、ホームへ戻ると勤務状態を再確認します。退勤済みで未退勤の勤務がなければ「本日は退勤済」と表示し、退勤ボタンは無効になります。新しい出勤を登録できます。日報では手当金額の入力・表示は行いません。保存済みの金額は保持します。サイン一覧の独立ボタンはありません。保存済みサインは該当する日報で確認します。「保存済み一覧」から訪問先ごとの日報と退勤日報を別々に開き、1枚ずつ印刷・保存できます。複数現場の請求は退勤時の正式日報のサインを根拠にします。途中の訪問日報だけでは確定しません。同じ日に同じ取引会社を複数現場で訪問しても1人工、異なる取引会社は会社ごとに1人工です。別の請求数量申請・承認は不要です。退勤署名・訪問先・登録単価を確認できない場合は請求額を未確定と表示します。請求書の承認印は別の確認操作です。現場メンバー退勤が有効な会社では、本人の退勤を登録した後、同じ現場・勤務日の出勤メンバーを確認できます。退勤する人を選び、代理退勤を登録して日報へ進みます。早退・退勤済みの時刻は変更しません。本人のGPS・写真を他メンバーへコピーしません。通信結果が不明な場合は対象を変えず同じ内容で再確認してください。機能が無効な会社では従来の本人退勤・日報を使用します。メンバー通知が有効な会社では、全員の元出勤・退勤が連携された日報の「登録」後に、他メンバーへ確認案内を通知します。署名前の内部下書き保存では通知しません。通知結果が未確認でも日報の保存は取り消されません。「登録済み日報の通知のみ再確認」で同じ日報の通知だけを再確認できます。再確認情報は利用者・会社ごとに端末へ保存され、アプリ再起動後も残ります。日付や現場を変えても元の日報だけを照会し、通知のみ再確認します。照会失敗・機能未提供・通知0件の場合は未確認として保持します。通知を読むことと日報の確認・承認は別です。「勤怠・現場記録」では、出勤・現場到着・現場移動・退勤を実際の記録時刻順に確認します。移動は時刻のみを記録し、GPS＋写真方式の到着証跡は該当記録から確認します。既存の勤務・訪問記録を参照するため、日報を開いても二重登録しません。撮影住所は実GPS住所だけを使用し、未取得は未取得のまま表示します。写真観測時刻と実撮影時刻は別です。":
        "Multiple-site billing uses the signed formal clock-out report. Intermediate visit reports alone do not finalize billing. Each worker/day/customer is billed for one person-day, including several sites or revisits for the same customer; different customers are billed separately. No additional billing-quantity submission or approval is required. Missing clock-out signatures, visit evidence or registered rates leave the amount unconfirmed. Invoice seal approval is a separate confirmation. Change months with the arrows. Share / save month in the header exports reports for all sites or the selected site as a ZIP. Each saved date shows actual report counts with or without photos; same-day reports are selected oldest first. Report text is larger. Swipe right to the next saved day or left to an older report. Print and Edit buttons are available, with finalized-report editing restrictions preserved. Use + to create a report. Choose the reporter from the attendance members or correct the name manually. The site or route supervisor is prefilled, with manual entry when missing; saved signature names take priority. Site visit reports are saved independently, and the supervisor signature allows the next site. After the reporter signs a visit report, its content, quantities, reporter name and signature are locked. Finish it with the supervisor signature or resume the same visit later. Visit reports are separate from clock-out reports and do not duplicate attendance or payroll. Signing a visit is not clocking out for the entire shift. After clock-out and signatures, returning Home refreshes the work state; completed shifts show Clocked out today and disable clock-out, and a new clock-in remains available. Daily reports do not edit or display allowance money; saved amounts remain intact. Signatures are viewed in their report rather than through a separate button. Saved reports lists visit and clock-out reports separately for individual printing or saving.  When site member clock-out is enabled, first check out yourself, then choose members from the same site and work date for proxy clock-out. Earlier leave and existing clock-out times are preserved, and your GPS or photo is never copied to another member. If the result is uncertain, retry the same selection. Companies with the feature disabled retain normal personal clock-out and reports. When member notifications are enabled, explicit registration of a report with all source attendance records attached notifies the other members. Internal draft saves before signatures do not notify. An unknown notification result does not undo a saved report. Retry saved report notification only checks the same report without resaving it. Retry state is stored per actor and company on the device and survives restart. Date or site changes do not redirect retries to a different report. Lookup failures, unsupported publishing and zero notifications remain unconfirmed. Reading a notification is separate from confirming or approving the report. Attendance and site evidence shows actual clock-in, arrival, departure and clock-out records in timestamp order. Departures record time only; GPS and photo arrival evidence belongs to its original record. Reading existing evidence does not register it again. Captured addresses come only from real GPS locations, and missing data remains missing. Photo observation and capture timestamps are separate.",
    "経費入口の白いカードにある「開く」から、本人の申請履歴または全員の申請・振り分けへ進みます。一覧は書類登録と同じ白いカードで表示します。本人の変更可能な申請には「編集」「削除」を表示し、詳細からも操作できます。「削除」は確認後に取り下げとして保存し、履歴は保持します。精算方法が未設定の場合は「精算方法：未設定」、却下等で残っている以前の設定は「前回の精算設定」と区別します。全員一覧では申請内容・金額・利用日・申請者を確認し、承認または却下を選びます。承認は負担先、精算方法、任意メモ、最終確認の順に進み、最後の「確定」でまとめて保存します。却下は理由メモと最終確認へ進みます。負担先は自社・下請け会社・取引会社・その他から選び、外部会社は登録済みの会社を指定します。精算方法は支払済み（対象外）・現金精算・給与精算・立替精算を区別します。キャンセルでは変更しません。確定後は詳細で承認状態・負担先・精算方法・メモを確認でき、「内容を修正」「履歴を確認」「一覧に戻る」を使えます。内容修正では再承認が必要です。確定済み帳票に使われた経費は変更できません。精算対象月は申請月、取引会社などへの原額請求は利用月です。給与計算・給与明細への接続状態とは別に扱います。利用月・負担先・承認状態で絞り込み、申請者名から本人の一覧を開けます。「すべて」は全状態の履歴です。承認済み件数・金額は支払済額ではありません。通信結果が不明な場合は同じ内容で再確認してください。":
        "Use Open on the white expense entry cards to access your claims or everyone's claims and allocation. Lists use the same white cards as document registration. Editable personal claims show Edit and Delete, also available in details. After confirmation, Delete withdraws the claim and preserves its history. Unset settlement is labeled Settlement method: Not set; prior settings on rejected claims are identified as Previous settlement setting. Review the expense details, amount, incurred date and applicant, then choose approve or reject. Approval proceeds through burden, settlement method, optional memo and final review. Confirm saves the decision together. Rejection proceeds to a reason memo and final review. Choose own company, subcontractor, customer or other; external burdens require a registered company. Paid (excluded), cash, payroll and advance are distinct settlement methods. Cancel leaves the expense unchanged. The confirmed detail shows status, burden, settlement and memo, with Edit details, View history and Back to list. Editing requires approval again. Expenses used in finalized documents cannot be changed. Settlement uses the application month; original-cost recovery from another company uses the incurred month. This is separate from payroll calculation and payslip integration. Filter by incurred month, burden and status, or open an applicant's list from their name. All contains every status. Approved counts and amounts are not paid totals. If a network result is uncertain, retry the same details.",
    "経費の承認・振り分け": "Expense approval and allocation",
    "支払済み（対象外）": "Already paid (excluded)",
    "現金精算": "Cash reimbursement",
    "給与精算": "Payroll reimbursement",
    "立替精算": "Advance reimbursement",
    "その他（承認のみ）": "Other (approval only)",
    "承認・却下を選ぶ": "Choose approve or reject",
    "内容を修正する": "Edit details",
    "履歴を確認": "View history",
    "一覧へ戻る": "Back to list",
    "① 承認・却下": "1. Approve or reject",
    "② 費用の負担先": "2. Charged to",
    "精算方法：未設定": "Reimbursement method: Not set",
    "③ 精算方法": "3. Settlement method",
    "④ メモ": "4. Memo",
    "⑤ 最終確認": "5. Final review",
    "確定した承認状態・負担先・精算方法・メモを確認できます。内容を修正すると承認待ちへ戻ります。確定済み帳票に使われた経費は変更できません。履歴で過去の確定内容を確認し、「一覧へ戻る」で経費一覧へ戻ります。":
        "Review the confirmed status, burden, settlement method and memo. Editing returns the expense to pending approval. Expenses used in finalized documents cannot be changed. View history for previous confirmations, or select Back to list to return to expenses.",
    "日報の使い方": "Daily report help",
    "報告者サインの後、責任者サインで日報を確定します。保存した日報は「保存済み一覧」から閲覧・印刷できます。\n\n複数現場の請求は退勤時の正式日報のサインを根拠にします。途中の訪問日報だけでは確定しません。同じ日に同じ取引会社を複数現場で訪問しても1人工、異なる取引会社は会社ごとに1人工です。別の請求数量申請・承認は不要です。退勤署名・訪問先・登録単価を確認できない場合は請求額を未確定と表示します。\n\n給与や出勤表の人工は変更しません。請求書の承認印は別の確認操作です。":
        "Finalize the report with the supervisor signature after the reporter signs. View or print each saved report from Saved reports. Multiple-site billing uses the signed formal checkout report; intermediate visits alone do not finalize billing. Each worker/day/customer is billed for one man-day, including several sites or revisits for the same customer. Different customers are billed separately. No extra quantity submission or approval is required. Missing checkout signatures, actual visits or registered rates leave the amount unconfirmed. Payroll and attendance man-days remain unchanged. Invoice seal approval is a separate confirmation.",
    "追加する項目": "Add a shortcut",
    "対応アプリのうち、この端末で開けるものを表示します。Webサイトも登録できます。":
        "Supported apps that can open on this device are listed. You can also register a website.",
    "Googleマップ": "Google Maps",
    "Webサイトを登録": "Register a website",
    "登録を解除": "Remove shortcut",
    "長押しで編集・解除": "Hold to edit or remove",
    "追加した項目を取得できませんでした。": "Could not load your shortcut.",
    "追加した項目を保存できませんでした。": "Could not save your shortcut.",
    "登録した項目を開けませんでした。編集して選び直してください。":
        "Could not open this shortcut. Edit it to choose another destination.",
    "表示名を入力してください。": "Enter a display name.",
    "https://で始まるURLを入力してください。": "Enter a URL starting with https://.",
    "最寄駅・バス停はGoogleマップ、電車乗換はYahoo!乗換案内を開きます。現在地の確認や検索は外部サービス側で行います。4枠目の「追加」で、この端末から開ける対応アプリやWebサイトを1件登録できます。登録した項目を長押しすると編集・解除できます。設定はこの端末の自分のアカウント・会社別に保存します。端末の全アプリを一覧表示する機能ではありません。":
        "Nearest stations and bus stops open Google Maps. Train transfers open Yahoo! Transit. Location and searches are handled by the external service. Use Add in the fourth slot to register one supported app or website. Hold the saved shortcut to edit or remove it. Settings are saved on this device separately for your account and company. This does not list every app installed on the device.",
    '出勤前は登録済みの自宅周辺、出勤後は登録済みの現場周辺を表示します。自宅住所の登録前は会社周辺です。表示地域と更新日時を確認してください。選択日0〜24時の3時間ごとの天気・気温・降水確率を表示します。左右の矢印で今日・明日・明後日を切り替えられます。最高・最低気温は未取得のため「—」です。晴れはオレンジ色の太陽、雨は青色の傘で表示します。降水確率は表示時刻の予報です。時間の列は横にスクロールできます。未取得の値は「未取得」または「—」と表示します。取得に失敗した場合、表示済みの予報は更新日時とともに残ります。更新ボタンで再取得できます。':
        'Before work, the registered home area is used; during work, the registered site area. The company area is used until a home address is registered. Check the area and update time. Weather, temperature and rain probability are shown in three-hour slots from 00:00 to 24:00. Use the arrows to select today, tomorrow or the day after tomorrow. Daily high and low temperatures are unavailable and shown as —. Clear skies use an orange sun; rain uses a blue umbrella. Rain probability refers to the displayed forecast hour. Scroll the detailed hours horizontally. Missing values are shown as unavailable or —. If an update fails, the saved forecast and update time remain visible. Use Refresh to retry.',
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・天気カード・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知から対象の申請・対象月を開き、処理後に状態を再確認します。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button, Weather card or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "交通カードはアイコンの右に文字を並べた薄い横一列の4枠で表示し、4枠目の「追加」で対応アプリやWebサイトを1件登録できます。各項目は枠と背景の付いたボタンです。6個の点は表示せず、交通カード本体を約0.6秒長押しして並べ替えられます。ボタンの横幅を広く使い、メニューのスイッチでカードを表示・非表示にできます。利用できない項目は押せません。SKOでGPSを取得せず、現在地や検索は外部サービス側で操作します。LINEトークカードが追加されたら交通カードの下に配置します。":
        "Traffic uses four slim horizontal buttons with icons beside their labels. Add registers one supported app or website in the fourth slot. Each item has a border and background. The six dots are hidden; hold the card itself for about 0.6 seconds to reorder. Buttons use the freed width. Use the Menu switch to show or hide the card. Unavailable items cannot be tapped. SKO does not get GPS for these links; location and searches are handled by the external service. The LINE talk card is placed below Traffic when added.",
    "要対応は準備ガイド直下に表示し、天気カードは本日の出勤の下を初期位置にして、カード本体の長押しで並べ替えられます。6個の点は表示しません。中央の日付、地域名と独立した気温、降水確率、時間別の9枠を揃えて表示します。メニューのスイッチで表示を切り替えます。管理者は会社住所、社員は自宅住所の登録前は会社住所、登録後は出勤前に自宅住所・出勤中に登録済み現場住所を使用します。GPS現在地は使用しません。晴れはオレンジ色の太陽、雨は青色の傘で表示します。住所の未登録と取得失敗は別に表示します。現在天気、気温、降水確率、雨接近、今日・明日・明後日を矢印で切り替え、選択日0〜24時の3時間ごとの9区分を表示する構成です。提供元・住所照合・認証が設定済みの場合に予報を取得します。未取得を架空の天気に置き換えません。分単位の降水予報を取得できた場合は実予報時刻を表示します。未取得を雨なしと判断せず、到着時刻を推測しません。未来日は選択日の予報時刻を明示し、現在気温を流用しません。データの出典から提供元の情報を開けます。雨雲レーダーは日本の登録地域だけに表示し、アプリ内ブラウザーでYahoo!の公開ページを開きます。":
        "Needs attention stays below the preparation guide. Weather starts below Today attendance. Hold the weather card itself to reorder and use the Menu switch to show or hide it. The six dots are hidden. The centered date, area, separate temperature, rain probability and nine hourly slots are aligned. Administrators use their company address; employees use company until a home address is registered, then home before work and the registered active site during work. GPS is not used. Clear skies use an orange sun; rain uses a blue umbrella. Missing addresses and read failures are distinguished. Select today, tomorrow or the day after tomorrow with the arrows, with nine three-hour slots from 00:00 to 24:00. Forecasts require configured providers, address matching and authentication. Missing weather is never invented. Available minute precipitation shows its actual forecast time; missing data does not mean no rain, and arrival times are not guessed. Future summaries show their source forecast hour rather than current temperature. Attribution opens provider information. Registered Japanese regions can open Yahoo radar in the app browser.",
    "出勤前は登録済みの自宅周辺、出勤後は登録済みの現場周辺を表示します。自宅住所の登録前は会社周辺です。表示地域と更新日時を確認してください。選択日0〜24時の3時間ごとの天気・気温・降水確率を表示します。左右の矢印で今日・明日・明後日を切り替えられます。最高・最低気温は取得していないため表示しません。晴れはオレンジ色の太陽、雨は青色の傘で表示します。降水確率は表示時刻の予報です。時間の列は横にスクロールできます。未取得の値は「未取得」または「—」と表示します。取得に失敗した場合、表示済みの予報は更新日時とともに残ります。更新ボタンで再取得できます。":
        "Before work, the registered home area is used; during work, the registered site area. The company area is used until a home address is registered. Check the area and update time. Weather, temperature and rain probability are shown in three-hour slots from 00:00 to 24:00. Use the arrows to select today, tomorrow or the day after tomorrow. Daily high and low temperatures have not been obtained and are not displayed. Clear skies use an orange sun; rain uses a blue umbrella. Rain probability refers to the displayed forecast hour. Scroll detailed hours horizontally. Missing values are shown as unavailable or —. If an update fails, the saved forecast and update time remain visible. Use Refresh to retry.",
    "最寄駅・バス停はGoogleマップ、電車乗換はYahoo!乗換案内を開きます。現在地の確認や検索は外部サービス側で行います。4枠目の「追加」で、この端末から開ける対応アプリやWebサイトを1件登録できます。交通カード本体を長押しすると並べ替えできます。登録した項目を長押しすると編集・解除できます。設定はこの端末の自分のアカウント・会社別に保存します。端末の全アプリを一覧表示する機能ではありません。":
        "Nearest stations and bus stops open Google Maps. Train transfers open Yahoo Transit. Location and searches are handled by the external service. Use Add in the fourth slot to register one supported app or website. Hold the traffic card itself to reorder it. Hold a saved shortcut to edit or remove it. Settings are saved on this device separately for your account and company. This does not list every app installed on the device.",
    '最高': 'High',
    '最低': 'Low',
    '保存済み一覧': 'Saved reports',
    "要対応は準備ガイド直下に表示し、天気カードは本日の出勤の下を初期位置にして、持ち手の長押しで並べ替えられます。メニューのスイッチで表示を切り替えます。管理者は会社住所、社員は自宅住所の登録前は会社住所、登録後は出勤前に自宅住所・出勤中に登録済み現場住所を使用します。GPS現在地は使用しません。晴れはオレンジ色の太陽、雨は青色の傘で表示します。住所の未登録と取得失敗は別に表示します。現在天気、気温、降水確率、雨接近、今日・明日・明後日を矢印で切り替え、選択日0〜24時の3時間ごとの9区分を表示する構成です。提供元・住所照合・認証が設定済みの場合に予報を取得します。未取得を架空の天気に置き換えません。分単位の降水予報を取得できた場合は実予報時刻を表示します。未取得を雨なしと判断せず、到着時刻を推測しません。未来日は選択日の予報時刻を明示し、現在気温を流用しません。データの出典から提供元の情報を開けます。雨雲レーダーは日本の登録地域だけに表示し、アプリ内ブラウザーでYahoo!の公開ページを開きます。":
        "Needs attention stays below the preparation guide. Weather starts below Today attendance. Hold its handle to reorder and use the Menu switch to show or hide it. Registered company, home and active site addresses are used without GPS. Clear skies use an orange sun; rain uses a blue umbrella. Select today, tomorrow or the day after tomorrow with the arrows; nine three-hour slots cover 00:00 to 24:00. Forecasts require configured providers, address matching and authentication. Missing values are never invented. Available minute precipitation forecasts show their actual forecast time; missing data does not mean no rain and no arrival time is guessed. Future summaries show their source forecast hour and never reuse current temperature. Open provider information via attribution. Registered Japanese regions can open Yahoo! radar in the app browser.",
    "{hour}:{minute}の降水予報": "Precipitation forecast at {hour}:{minute}",
    "要対応は準備ガイド直下に表示し、天気カードは本日の出勤の下を初期位置にして、持ち手の長押しで並べ替えられます。メニューのスイッチで表示を切り替えます。管理者は会社住所、社員は自宅住所の登録前は会社住所、登録後は出勤前に自宅住所・出勤中に登録済み現場住所を使用します。GPS現在地は使用しません。住所の未登録と取得失敗は別に表示します。現在天気、気温、降水確率、雨接近、今日・明日・明後日を矢印で切り替え、選択日0〜24時の3時間ごとの9区分を表示する構成です。提供元・住所照合・認証が設定済みの場合に予報を取得します。未取得を架空の天気に置き換えません。未来日は選択日の予報時刻を明示し、現在気温を流用しません。データの出典から提供元の情報を開けます。雨雲レーダーは日本の登録地域だけに表示し、アプリ内ブラウザーでYahoo!の公開ページを開きます。":
        "Needs attention stays below the preparation guide. Weather starts below Today attendance. Hold its handle to reorder and use the Menu switch to show or hide it. Registered company, home and active site addresses are used without GPS. Missing addresses and read failures are distinguished. Select today, tomorrow or the day after tomorrow with the arrows; nine three-hour slots cover 00:00 to 24:00. Forecasts require configured providers, address matching and authentication. Missing values are never invented. Future summaries show their source forecast hour and never reuse current temperature. Open provider information via weather attribution. Registered Japanese regions can open Yahoo! rain radar in the app browser.",
    "天気予報の提供元": "Forecast provider",
    "切り替えはマスター管理者のみ。接続・認証設定が必要です。":
        "Only master administrators can switch providers. Connection and authentication must be configured.",
    "天気設定を取得・保存できませんでした。": "Could not load or save weather settings.",
    "天気データの出典": "Weather attribution",
    "{hour}時の予報": "Forecast at {hour}:00",
    "晴れ": "Sunny",
    "曇り": "Cloudy",
    "雨": "Rain",
    "雪": "Snow",
    "雷": "Thunder",
    "霧": "Fog",
    "交通案内：最寄駅": "Travel: nearest station",
    "交通案内：電車乗換": "Travel: train connections",
    "交通案内：バス停": "Travel: bus stop",
    "Googleマップの最寄駅検索への入口": "Find nearby stations in Google Maps",
    "Yahoo!乗換案内への入口": "Open Yahoo! Transit",
    "Googleマップの近くのバス停検索への入口": "Find nearby bus stops in Google Maps",
    "交通案内": "Travel",
    "電車乗換": "Train connections",
    "バス停": "Bus stop",
    "交通案内のヘルプ": "Travel help",
    "外部サービスを開けませんでした。もう一度お試しください。":
        "Could not open the external service. Please try again.",
    "最寄駅・バス停はGoogleマップ、電車乗換はYahoo!乗換案内を開きます。現在地の確認や検索は外部サービス側で行います。":
        "Nearest station and Bus stop open Google Maps. Train connections opens Yahoo! Transit. These services handle location access and searches.",
    "最寄駅・電車乗換・バス停の外部案内を開きます。":
        "Open external services for nearby stations, train connections and bus stops.",
    "最寄駅・バス停はGoogleマップ、電車乗換はYahoo!乗換案内へ移動します。":
        "Nearest station and Bus stop open Google Maps. Train connections opens Yahoo! Transit.",
    "交通カードはアイコンの右に文字を並べた薄い横一列の4枠で表示し、4枠目は将来用の空欄です。持ち手で並べ替え、メニューのスイッチでカードを表示・非表示にできます。利用できない項目は押せません。SKOでGPSを取得せず、現在地や検索は外部サービス側で操作します。LINEトークカードが追加されたら交通カードの下に配置します。":
        "The four-slot travel card starts below weather. The fourth slot is reserved. Hold its handle to reorder and use the Menu switch to show or hide it. Unavailable options cannot be opened. SKO does not read GPS. Location and searches are handled externally. A future LINE Talk card belongs below travel.",
    "要対応は準備ガイド直下に表示し、天気カードは本日の出勤の下を初期位置にして、持ち手の長押しで並べ替えられます。メニューのスイッチで表示を切り替えます。管理者は会社住所、社員は自宅住所の登録前は会社住所、登録後は出勤前に自宅住所・出勤中に登録済み現場住所を使用します。GPS現在地は使用しません。住所の未登録と取得失敗は別に表示します。現在天気、気温、降水確率、雨接近、今日・明日・明後日を矢印で切り替え、選択日0〜24時の3時間ごとの9区分を表示する構成です。実際の予報取得は認証・取得契約の準備中で、未取得を架空の天気に置き換えません。雨雲レーダーは対応地域だけに表示する別機能です。":
        "Use the Menu switch to show or hide the weather card. Hold its handle to reorder it; the initial position is between Today attendance and Needs attention. Registered company, home and active site addresses are used without GPS. Missing addresses and read failures are distinguished. Use the arrows to select today, tomorrow or the day after tomorrow and see nine three-hour slots from 00:00 to 24:00. Live weather authentication and retrieval are still being prepared. Missing forecasts are never replaced with invented values. Rain radar is a separate feature shown only in supported regions.",
    "会社周辺": "Company area",
    "自宅周辺": "Home area",
    "現場周辺": "Site area",
    "2日後": "In 2 days",
    "今日": "Today",
    "明日": "Tomorrow",
    "前の日の天気": "Previous day's weather",
    "次の日の天気": "Next day's weather",
    "明後日": "Day after tomorrow",
    "登録済み住所の周辺の天気を確認します。": "Check the weather around registered addresses.",
    "天気カードを押すと時間別の詳細を開きます。": "Tap the weather card for the hourly details.",
    "要対応は準備ガイド直下に表示し、天気カードは本日の出勤の下を初期位置にして、持ち手の長押しで並べ替えられます。メニューのスイッチで表示を切り替えます。管理者は会社住所、社員は自宅住所の登録前は会社住所、登録後は出勤前に自宅住所・出勤中に登録済み現場住所を使用します。GPS現在地は使用しません。住所の未登録と取得失敗は別に表示します。現在天気、気温、降水確率、雨接近、選択日0〜24時の3時間ごとの9区分を表示する構成です。実際の予報取得は認証・取得契約の準備中で、未取得を架空の天気に置き換えません。雨雲レーダーは対応地域だけに表示する別機能です。":
        "The initial weather card position is between Today attendance and Needs attention. Hold the handle to reorder it and use the Menu switch to show or hide it. Administrators use the company address. Employees use the company address until a home address is registered, then the home before work and the registered active site during work. GPS location is not used. Unregistered addresses and retrieval failures are distinguished. The layout supports current conditions, temperature, rain probability, approaching rain and nine three-hour slots from 00:00 to 24:00. Live forecasts await the authentication and retrieval contract; missing values are never replaced with invented weather. Rain radar is separate and available only in supported regions.",
    "天気予報": "Forecast",
    "天気予報のヘルプ": "Weather help",
    "天気予報を更新": "Refresh weather",
    "天気予報を取得中": "Loading weather forecast",
    "最新の天気予報を取得できませんでした。": "Could not retrieve the latest weather forecast.",
    "天気予報は未取得です。": "Weather forecast has not been retrieved.",
    "会社住所を設定してください": "Set the company address",
    "表示地域を取得できませんでした。": "Could not retrieve the forecast area.",
    "地域未設定": "Area not configured",
    "出勤前：自宅周辺 ／ 出勤後：現場周辺の天気を表示":
        "Weather near home before work / near the site after clock-in",
    "更新 {time}": "Updated {time}",
    "降水 {value}": "Rain {value}",
    "情報元：{source}": "Source: {source}",
    "雨雲レーダー": "Rain radar",
    "時": "h",
    "出勤前は登録済みの自宅周辺、出勤後は登録済みの現場周辺を表示します。自宅住所の登録前は会社周辺です。表示地域と更新日時を確認してください。選択日0〜24時の3時間ごとの天気・気温・降水確率を表示します。時間の列は横にスクロールできます。未取得の値は「未取得」と表示します。取得に失敗した場合、表示済みの予報は更新日時とともに残ります。更新ボタンで再取得できます。":
        "Before work, use the registered home area; during work, use the registered site area. The company area is used until a home address is registered. Check the area and update time. Use the arrows to select today, tomorrow or the day after tomorrow. Weather, temperature and rain probability are shown every three hours from 00:00 to 24:00 for the selected date. Swipe horizontally through the hours. Missing values are shown as unavailable. If an update fails, the previous forecast and its update time remain visible. Use Refresh to try again.",
    "「必要書類を追加」では全用途の登録済み一覧から選びます。他の用途の書類を選ぶと同じ項目を両方で共用します。新しい名称だけ「新しい書類を登録」から作成します。管理者・サブ管理者は「従業員データ編集」で検索・選択し、提出済みの状態と写真を確認・編集します。写真の削除は保存済み履歴を保持します。「必要書類設定」では項目の用途に「自社・取引会社で共用」を選べます。同じ項目・登録・写真を両方で参照し、本人の登録は1回です。取引会社へ自動送信はされません。既に同名の項目が二つある場合は、保存済み写真と期限を確認して使う項目を共用にし、不要な項目は一覧から外します。既存の提出済みデータ・写真・送信済み帳票は保持します。項目の追加・編集・削除ができます。項目の削除は一覧から外す操作で、提出済みデータと写真は保持します。本人は自分の書類を登録します。保存済み写真は個別にプレビューできます。写真を選択・確定しただけでは未保存です。登録画面で保存してください。":
        "Choose from existing documents across all purposes when adding a required document. Choosing a document used for the other purpose reuses its original ID for both purposes, including saved photos and expiry dates. Register a new document only for a new name. Administrators and sub-administrators can review and edit employee submissions and photos. Shared documents require one employee registration; they are not automatically sent to clients. Existing separate entries with the same name must be checked before sharing and removing an unnecessary entry from the list. Submitted data, photos and previously sent documents are retained. Removing a requirement hides it from the list. Employees register their own documents and can preview saved photos. Selecting photos alone does not save them; save from the registration screen.",
    "給料一覧の最上部の「個別給与設定」から開きます。社員を選び、給与形態・単価・支給または控除の順に設定します。":
        "Open Individual Payroll Settings at the top of the payroll list. Select an employee, pay type, wage, then earnings or deductions.",
    "「単位別の支給・控除」から、支給／控除それぞれの時間・日にち・月の条件を登録できます。時間数は対象月に明示入力するか、登録済み残業・早出・夜間時間を選びます。日にち単位は同じ日の複数現場を1日と数える実出勤日数で、人工数ではありません。月単位は月1回です。選んだ月から条件が有効になり、従来の直接金額は保持します。時間数の未入力は計算保留で、確定済み給与は変更しません。社員を選び、日給・時給・月給の青いタブで給与形態を選択して単価を入力します。残業・早出・夜勤・休日の単価と計算式は「詳細設定」を開いて確認します。支給・控除はタブで切り替えます。下部の「追加」で現在のタブに項目を追加し、入力欄へ移動します。「登録」は両方のタブの入力内容を確認して保存します。タブを切り替えても入力中の内容は保持します。最終更新日はヘッダー右側で確認できます。控除の中では税・社会保険の月額設定、住民税、その他の控除を分けて確認できます。残業=基準時給×1.25、早出=基準時給×1.25、夜勤=日額換算×1.5、休日出勤=日額換算×1.35、休日夜勤=日額換算×1.6を初期式とし、倍率・1日時間を変更保存できます。日給の場合は日額÷1日時間から時給換算、時給の場合は同じ倍率体系を直接適用します。単価欄へ1円以上を直接入力すると自動値より優先し、0円は自動計算です。追加支給/控除は名称変更・追加・削除でき、0円は給与明細に非表示です。給料日・締め日・確認者は会社データの共通設定を参照します。月給では月固定給と計算用の日額基準を分けて登録します。登録済みの手動単価を確認し、保存後に再計算された給与明細を確認してください。既存の家族手当月額と追加支給の家族手当は別項目として合算されます。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "Open Unit Earnings and Deductions to register hourly, daily and monthly conditions for both sections. Enter explicit hours for the selected month or choose recorded overtime, early or night hours. Daily units count actual attendance dates, with multiple sites on one date counted once; they are not man-days. Monthly units apply once per month. Conditions start in the selected month and existing direct amounts are retained. Missing hours block calculation; finalized payroll remains unchanged. Select an employee, choose the blue daily, hourly or monthly pay tab, and enter the wage. Open Advanced Settings to review overtime, early, night and holiday wages and formulas. Switch between earnings and deductions. Add in the fixed footer adds an item to the selected tab and moves to its input. Register confirms and saves both tabs. Switching tabs keeps unsaved input. The last update appears at the right of the header. Earnings and deductions appear in separate panels. Deductions are divided into monthly tax and social insurance amounts, resident tax, and other deductions. Initial formulas are base hourly rate × 1.25 for overtime and early work, daily equivalent × 1.5 for night work, × 1.35 for holiday work and × 1.6 for holiday night work. Save changes to multipliers and hours per day. Daily pay is divided by hours per day to obtain an hourly rate; hourly pay uses the same multipliers directly. Entering a rate of at least 1 yen overrides the automatic value; zero means automatic calculation. Additional earnings and deductions can be renamed, added or removed; zero amounts are hidden on payslips. Payday, closing date and reviewers come from company-wide settings in Company Data. For monthly pay, register the fixed monthly salary and the daily calculation base separately. Check saved manual rates and the recalculated payslip after saving. The existing monthly family allowance and an additional earning named Family Allowance are separate items and are added together. For paid leave, daily pay uses the registered daily wage; hourly pay defaults to eight hours and may be edited. Monthly pay shows the configured daily allocation without adding it to or reducing the fixed monthly salary. Automatic leave wages are unavailable while server preparation is pending. Only approved leave that does not overlap worked attendance is calculated. Finalized wages remain unchanged.",
    "既存の支給枠・控除枠の見出し下に、時間単位・日にち単位・月単位のタブがあります。初期表示は月単位で、今まで入力した支給・控除の名称と月額をそのまま残します。時間数は対象月に明示入力するか、登録済み残業・早出・夜間時間を選びます。日にち単位は同じ日の複数現場を1日と数える実出勤日数で、人工数ではありません。月単位は月1回です。選んだ月から条件が有効になり、従来の直接金額は保持します。時間数の未入力は計算保留で、確定済み給与は変更しません。社員を選び、日給・時給・月給の青いタブで給与形態を選択して単価を入力します。残業・早出・夜勤・休日の単価と計算式は「詳細設定」を開いて確認します。支給・控除はタブで切り替えます。月単位の下部の「追加」「登録」は従来の月額支給・控除を扱います。時間・日にち単位は枠内の「追加」「登録」で対象月の条件を保存し、給与を再計算します。保存した支給額・控除額は給料明細へ反映します。タブを切り替えても入力中の内容は保持します。最終更新日はヘッダー右側で確認できます。控除の中では税・社会保険の月額設定、住民税、その他の控除を分けて確認できます。残業=基準時給×1.25、早出=基準時給×1.25、夜勤=日額換算×1.5、休日出勤=日額換算×1.35、休日夜勤=日額換算×1.6を初期式とし、倍率・1日時間を変更保存できます。日給の場合は日額÷1日時間から時給換算、時給の場合は同じ倍率体系を直接適用します。単価欄へ1円以上を直接入力すると自動値より優先し、0円は自動計算です。追加支給/控除は名称変更・追加・削除でき、0円は給与明細に非表示です。給料日・締め日・確認者は会社データの共通設定を参照します。月給では月固定給と計算用の日額基準を分けて登録します。登録済みの手動単価を確認し、保存後に再計算された給与明細を確認してください。既存の家族手当月額と追加支給の家族手当は別項目として合算されます。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "Each existing Earnings and Deductions frame has Hour, Day and Month tabs directly below its heading. Month is the default and retains all existing monthly names and amounts. Month uses the existing footer Add/Register buttons; Hour and Day use the inline Add/Register buttons. Saving unit conditions recalculates the selected month's payroll and feeds earnings, deductions and net pay into the existing salary statement. Open Unit Earnings and Deductions to register hourly, daily and monthly conditions for both sections. Enter explicit hours for the selected month or choose recorded overtime, early or night hours. Daily units count actual attendance dates, with multiple sites on one date counted once; they are not man-days. Monthly units apply once per month. Conditions start in the selected month and existing direct amounts are retained. Missing hours block calculation; finalized payroll remains unchanged. Select an employee, choose the blue daily, hourly or monthly pay tab, and enter the wage. Open Advanced Settings to review overtime, early, night and holiday wages and formulas. Switch between earnings and deductions. Add in the fixed footer adds an item to the selected tab and moves to its input. Register confirms and saves both tabs. Switching tabs keeps unsaved input. The last update appears at the right of the header. Earnings and deductions appear in separate panels. Deductions are divided into monthly tax and social insurance amounts, resident tax, and other deductions. Initial formulas are base hourly rate × 1.25 for overtime and early work, daily equivalent × 1.5 for night work, × 1.35 for holiday work and × 1.6 for holiday night work. Save changes to multipliers and hours per day. Daily pay is divided by hours per day to obtain an hourly rate; hourly pay uses the same multipliers directly. Entering a rate of at least 1 yen overrides the automatic value; zero means automatic calculation. Additional earnings and deductions can be renamed, added or removed; zero amounts are hidden on payslips. Payday, closing date and reviewers come from company-wide settings in Company Data. For monthly pay, register the fixed monthly salary and the daily calculation base separately. Check saved manual rates and the recalculated payslip after saving. The existing monthly family allowance and an additional earning named Family Allowance are separate items and are added together. For paid leave, daily pay uses the registered daily wage; hourly pay defaults to eight hours and may be edited. Monthly pay shows the configured daily allocation without adding it to or reducing the fixed monthly salary. Automatic leave wages are unavailable while server preparation is pending. Only approved leave that does not overlap worked attendance is calculated. Finalized wages remain unchanged.",
    "既存の支給枠・控除枠の見出し下に、時間単位・日単位・月単位のタブがあります。初期表示は月単位です。PC・鉄骨などの手当1〜3は支給の日単位で設定し、勤怠でその手当を選択した日数に応じて支給します。「手当1〜3を登録」で保存します。家族手当・交通費は固定枠ではなく月単位の追加支給として名称変更・追加・削除できます。既存金額は月単位の同名項目へ合算して引き継ぎ、登録時に旧固定分を残して二重加算しません。時間数は対象月に明示入力するか、登録済み残業・早出・夜間時間を選びます。日単位は同じ日の複数現場を1日と数える実出勤日数で、人工数ではありません。月単位は月1回です。選んだ月から条件が有効になり、従来の直接金額は保持します。時間数の未入力は計算保留で、確定済み給与は変更しません。社員を選び、日給・時給・月給の青いタブで給与形態を選択して単価を入力します。残業・早出・夜勤・休日の単価と計算式は「詳細設定」を開いて確認します。支給・控除はタブで切り替えます。月単位の下部の「追加」「登録」は従来の月額支給・控除を扱います。時間・日単位は枠内の「追加」「登録」で対象月の条件を保存し、給与を再計算します。保存した支給額・控除額は給料明細へ反映します。タブを切り替えても入力中の内容は保持します。最終更新日はヘッダー右側で確認できます。控除の中では税・社会保険の月額設定、住民税、その他の控除を分けて確認できます。残業=基準時給×1.25、早出=基準時給×1.25、夜勤=日額換算×1.5、休日出勤=日額換算×1.35、休日夜勤=日額換算×1.6を初期式とし、倍率・1日時間を変更保存できます。日給の場合は日額÷1日時間から時給換算、時給の場合は同じ倍率体系を直接適用します。単価欄へ1円以上を直接入力すると自動値より優先し、0円は自動計算です。追加支給/控除は名称変更・追加・削除でき、0円は給与明細に非表示です。給料日・締め日・確認者は会社データの共通設定を参照します。月給では月固定給と計算用の日額基準を分けて登録します。登録済みの手動単価を確認し、保存後に再計算された給与明細を確認してください。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "Below the Payments and Deductions headings are Hour, Day and Month tabs; Month opens initially. Allowances 1–3, such as PC and steel-frame work, are configured under Payments / Day and paid for the attendance dates on which they are selected. Use Save allowances 1–3. Family and commuting allowances are editable monthly additional payments, not fixed fields. Existing amounts carry over into same-named monthly items without retaining and adding the old fixed amounts again. For hourly items, enter the month's hours explicitly or select recorded overtime, early-start or night hours. Daily items use actual attendance dates, counting multiple sites on one day once; this is separate from person-days. Monthly items apply once a month. Conditions take effect from the selected month, while existing directly entered amounts are retained. Missing hours leave the calculation pending. Finalized payroll is unchanged. Select an employee, choose the blue Daily, Hourly or Monthly pay tab and enter the rate. Open Detailed settings for overtime, early-start, night-work and holiday rates and formulas. Switch between Payments and Deductions. For Month, use Add and Register at the bottom for the existing monthly payments and deductions. For Hour and Day, use Add and Register within the section to save conditions for the selected month and recalculate payroll. Saved payments and deductions appear on payslips. Unsaved input is retained when switching tabs. The last update date appears at the right of the header. Monthly deductions show fixed fields in this order: income tax, employment insurance, health insurance, employees' pension insurance, nursing care insurance and residence tax. Editable additional deductions follow. Fixed fields show the same automatic amounts as payslips; manually correct only the items needed. Use Save taxes and insurance to save corrections for the selected month and apply them to payslips. JPY 0 is a valid manual correction. Restore automatic calculation clears corrections. Insurance corrections also update income tax. Formulas and settings shows personal enrollment conditions, standard remuneration, dependant counts and company rates. Unset or uncalculated amounts remain pending rather than becoming zero. Enter residence tax from each month's official notice. Changes normally start with June payroll. If June differs from July onward, register separate effective months. Each amount continues until the next effective month; use Save residence tax only to change it. Previous combined social-insurance amounts are retained until individual conditions are configured, without an assumed breakdown. Initial formulas are overtime = base hourly rate × 1.25, early start = base hourly rate × 1.25, night work = daily equivalent × 1.5, holiday work = daily equivalent × 1.35, and holiday night work = daily equivalent × 1.6. Multipliers and hours per day can be changed and saved. Daily pay is converted to an hourly base by dividing by hours per day; hourly pay uses the same multipliers directly. A directly entered rate of JPY 1 or more takes priority over the automatic value; JPY 0 means automatic calculation. Additional payments and deductions can be renamed, added or deleted; zero-valued items are hidden on payslips. Pay dates, closing dates and reviewers come from Company data. Monthly pay stores the fixed monthly salary separately from the daily calculation basis. Review saved manual rates, then check the recalculated payslip after saving. One day of paid leave uses the registered daily wage for daily pay; for hourly pay, the default is hourly rate × 8 hours and can be changed manually. Monthly pay uses the configured daily amount for the breakdown without adding it to the basic monthly salary or reducing salary for paid leave. Automatic calculation is unavailable while server setup is pending. Only approved paid leave that does not overlap work records is calculated, and finalized payroll stays unchanged.",
    '以前の出勤は履歴化されています': 'This clock-in is archived',
    'この出勤は削除・修正後の履歴に保存されています。同じ記録では再出勤できません。記録と写真を保持して、新しい出勤を始めます。':
        'This clock-in was removed or corrected and is preserved in history. It cannot be reused. Keep the record and photo, then begin a new clock-in.',
    '新しい出勤を始める': 'Begin a new clock-in',
    '作業する現場を選び、現場到着のボタンを押してください':
        "Select the site where you will work, then tap Arrive at site.",
    '作業終了して次の現場に向かう時に現場移動ボタン押してください':
        "When you finish work and leave for the next site, tap Leave site.",
    '次の現場に到着したら現場到着ボタンを押してください':
        "When you reach the next site, tap Arrive at site.",
    '最後の現場に到着したらホームから退勤してください。退勤後に日報とサインを登録します。':
        'After arriving at the final site, clock out from Home when work is finished, then complete the report and signatures.',
    '受信した社員・書類': 'Received employee records and documents',
    '社員資格書類': 'Employee records and documents',
    '従業員データ編集': "Edit employee data",
    '必要書類設定': 'Required document settings',
    '従業員を検索して選択してください': 'Search for and select an employee',
    '従業員を追加': 'Add employee',
    '残業・手当を編集': 'Edit overtime and allowances',
    '従業員を検索して、提出済みの書類を確認・編集':
        'Search for an employee to review and edit submitted documents',
    '社内・取引先の書類項目を追加・編集・削除':
        "Add, edit or remove internal and client document requirements",
    '必要書類を削除': 'Remove document requirement',
    '必要書類を編集': 'Edit document requirement',
    '一覧から外します。提出済みデータと写真は保持します。':
        'Remove from the list. Submitted documents and photos will be preserved.',

    "次の現場へ": "Continue to the next site",
    "この現場の日報": "Daily report for this site",
    "この現場の日報を作成しますか？": "Create a daily report for this site visit?",
    "作成しない": "Do not create",
    "作成する": "Create",
    "現場日報を再開してください": "Resume the site visit daily report",
    "時刻不明": "Time unknown",
    "現場到着・現場移動": "Site arrival and departure",
    "出勤後に到着した現場を記録し、現場を離れるときは移動の時刻を記録してください。GPS＋写真方式では到着時に撮影します。現場移動の保存後、この訪問の日報を作成するか選択します。途中で戻った場合は「現場日報を再開」から同じ訪問を仕上げてください。":
        "Record your site arrival after checking in, then record the departure time when leaving. GPS and photo mode takes a photo on arrival. After saving your departure, choose whether to create a report for this visit. If you leave before finishing, use Resume Site Report to complete the same visit.",
    "手動出勤では到着・移動の時刻のみ記録します。":
        "Manual clock-in records arrival and departure times only.",
    "勤務日": "Work date",
    "この勤務は管理変更されています。変更前の記録は保持されています。新しい開始・終了は登録できません。":
        "An administrator has changed this shift. The earlier records are retained. You cannot record a new arrival or departure for this shift.",
    "この訪問の日報が未完了です。作成または作成しないを確定してから次の現場へ進んでください。":
        "The report decision for this visit is unfinished. Complete the report or confirm that you will not create one before continuing to the next site.",
    "現場日報を再開": "Resume site report",
    "現場の終了と退勤は別です。最後の現場を終了した後、ホームから退勤してください。":
        "Finishing at a site and clocking out are separate steps. After finishing at the last site, clock out from Home.",
    "作業中": "Working",
    "報告者サインの後、責任者サインでこの訪問の日報を確定します":
        "After the reporter signs, the supervisor signs to finalize the report for this visit.",
    "責任者名": "Supervisor name",
    "責任者電話番号": "Supervisor phone number",
    "確認中": "Checking",
    "作業中の現場があります。現場移動を記録してから退勤してください。":
        "A site visit is still open. Record leaving the site before checking out.",
    "協力会社への工事代金を、出勤実績と支払設定から自動計算して確認・印刷・保存・共有します。":
        "Calculate subcontractor construction payments from attendance and payment settings, then review, print or share them.",
    "支払証明書設定の日給/時給、残業・早出・夜勤・休日系の計算式、名称自由の手当、福利厚生費率、消費税率を使って自動計算します。登録済みの協力会社は出勤がなくても当月の空欄プレビューを開けます。プレビューだけでは出勤・支払記録は保存しません。設定プレビューと本帳票は同じPDF生成ロジックです。プレビューの「保存・共有」から、iPhoneでは「ファイルに保存」を選ぶと表示中のPDFを保存できます。":
        "Calculations use the registered daily or hourly rate, overtime, early-work, night-work and holiday formulas, named allowances, welfare rate and consumption-tax rate. Registered partner companies can open a blank preview for the current month even without attendance. Previewing alone does not save attendance or payment records. Settings previews and actual certificates use the same PDF generation logic. Choose Save / Share in the preview, then Save to Files on iPhone to save the displayed PDF.",
    "請求内容を確認・作成し、拡大縮小できるPDFプレビュー、印刷、保存・共有、承認を行います。":
        "Review or create invoices, zoom PDF previews, print, share and approve them.",
    "請求書は預け済みの「御請求書」テンプレートを基準にA4縦で表示します。明細は「作業所名 / 工事内容 / 数量 / 単価 / 請求金額」で、出勤実績がある現場ごとに正式名称を表示します。請求書用の残業単価・早出単価は管理現場で個別に登録し、給与計算用単価とは分けて管理します。手当は出勤データに登録された実際の手当名を「（手当名）」として表示し、管理現場の同名手当単価を使います。明細は35行を基本とし、外側に印刷余白を確保します。確認印は氏名を表示せず印影のみ表示し、会社角印は登録会社名から採用済み角印案Aで自動生成します。承認者は1〜3名を設定でき、1名でも承認を完了できます。プレビュー下部の「承認履歴・印影設定」で自分の承認を取り消して再承認し、印影の日付を手動指定または会社設定に戻せます。会社設定の日付は締め日・実際の承認日・日付なしから選び、実際の承認日時と履歴は変更しません。請求書の確認・承認印の名字は、承認待ちの本人が「承認印に表示する名字」で明示入力します。新しい承認時に名字を固定し、名字のみの円印を表示します。氏名・承認日時・役割と過去の承認印は変更しません。未設定・未導入の印影は従来表示を保持し、姓名を推測分割しません。設定が利用できるまで待つ必要があります。請求金額枠と確認印枠は隣り合う独立した枠とし、請求金額枠は請求先名の直下へ配置します。下部の「お支払約定日」と「金額」は同じ横幅で表示します。プレビュー・PDF・印刷・共有は同じ帳票生成を使います。プレビューは2本指で拡大縮小、拡大後はドラッグ移動できます。プレビューの「保存・共有」から、iPhoneでは「ファイルに保存」を選ぶと表示中のPDFを保存できます。":
        "Invoices use the supplied adopted Invoice template in A4 portrait format. Detail columns are Site / Work Description / Quantity / Rate / Amount, with the official name shown for each site with attendance. Invoice overtime and early-work rates are registered separately in Site Management from payroll rates. Allowances use the actual allowance names saved with attendance, shown in parentheses, and the matching site allowance rates. The base layout has 35 detail rows with outer print margins. Confirmation areas show stamps without a separate name label. The company seal is generated dynamically from the registered company name in the adopted seal design. Assign 1–3 approvers; one approver can complete approval. Approval History and Stamp Settings below the preview let you cancel and reapprove your own approval, specify a display date manually or return to the company policy. Company date options are closing date, actual approval date or no date; actual approval timestamps and history remain unchanged. The amount and confirmation-stamp boxes are adjacent independent boxes, with the amount directly below the client name. Payment Due Date and Amount at the bottom have equal widths. Preview, PDF, printing and sharing use the same report generator. Pinch to zoom and drag the zoomed preview. Pending approvers explicitly enter the surname shown on their own invoice seal. A new approval fixes the surname in a snapshot and renders a surname-only circle. Full names, actual timestamps, roles and previous seals remain unchanged. Unconfigured or unavailable seals retain their existing display; names are never guessed or split. Surname configuration requires server readiness. Choose Save / Share in the preview, then Save to Files on iPhone to save the displayed PDF.",
    "保存・共有": "Save / Share",
    "iPhoneでは共有メニューの「ファイルに保存」でPDFを保存できます。":
        "On iPhone, choose Save to Files in the share menu to save the PDF.",
    "勤怠・現場記録": "Attendance and site records",
    "勤怠・現場記録一覧": "Attendance and site record list",
    "{count}件 / この日報に紐付いています": "{count} records linked to this daily report",
    "現場到着": "Arrive at site",
    "現場移動": "Leave site",
    "時刻のみの記録": "Time-only record",
    "保留記録を再確認": "Check pending record again",

    "住民税": "Resident tax",
    "税・社会保険の月額設定": "Monthly tax and social insurance amounts",
    "その他の控除": "Other deductions",
    "支給と控除は別枠で表示します。控除の中では税・社会保険の月額設定、住民税、その他の控除を分けて確認できます。残業=基準時給×1.25、早出=基準時給×1.25、夜勤=日額換算×1.5、休日出勤=日額換算×1.35、休日夜勤=日額換算×1.6を初期式とし、倍率・1日時間を変更保存できます。日給の場合は日額÷1日時間から時給換算、時給の場合は同じ倍率体系を直接適用します。単価欄へ1円以上を直接入力すると自動値より優先し、0円は自動計算です。追加支給/控除は名称変更・追加・削除でき、0円は給与明細に非表示です。給料日・締め日・確認者は会社データの共通設定を参照します。月給では月固定給と計算用の日額基準を分けて登録します。登録済みの手動単価を確認し、保存後に再計算された給与明細を確認してください。既存の家族手当月額と追加支給の家族手当は別項目として合算されます。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "Earnings and deductions appear in separate panels. Deductions are divided into monthly tax and social insurance amounts, resident tax, and other deductions. Initial formulas are base hourly rate × 1.25 for overtime and early work, daily equivalent × 1.5 for night work, × 1.35 for holiday work and × 1.6 for holiday night work. Save changes to multipliers and hours per day. Daily pay is divided by hours per day to obtain an hourly rate; hourly pay uses the same multipliers directly. Entering a rate of at least 1 yen overrides the automatic value; zero means automatic calculation. Additional earnings and deductions can be renamed, added or removed; zero amounts are hidden on payslips. Payday, closing date and reviewers come from company-wide settings in Company Data. For monthly pay, register the fixed monthly salary and the daily calculation base separately. Check saved manual rates and the recalculated payslip after saving. The existing monthly family allowance and an additional earning named Family Allowance are separate items and are added together. For paid leave, daily pay uses the registered daily wage; hourly pay defaults to eight hours and may be edited. Monthly pay shows the configured daily allocation without adding it to or reducing the fixed monthly salary. Automatic leave wages are unavailable while server preparation is pending. Only approved leave that does not overlap worked attendance is calculated. Finalized wages remain unchanged.",
    '会社角印の書体を読み込めませんでした。': "Could not load the company seal typeface.",
    '会社の選択が変わりました。再読み込みしてください。':
        'The company selection changed. Reload settings.',
    '隷書の説明を読み込めませんでした。': 'Could not load the Reisho explanation.',
    '書体の解説（作者原文）': 'Typeface explanation (original author document)',

    "締め日は末日、給料日は支払月と日付を会社共通で設定します。確認者を1〜3名選びます。個別の給与単価は個別給与設定で管理します。会社角印のON／OFFは会社共通で、請求書・給与明細・支払証明書に反映します。OFFでも確認印・承認印と承認履歴は残ります。会社角印の書体選択は試験用です。会社設定でPDFを確認して保存します。帳票保存の連携が利用可能になった後、新しく保存する帳票に書体を固定します。過去の帳票は変更しません。未対応文字や小さすぎる隷書は保存できません。5種類の完成版ではありません。":
        "Closing is at month end. Set payday and one to three reviewers company-wide. Individual wages are managed in individual payroll settings. Seal visibility applies to all three reports and preserves approvals when OFF. Typeface selection is a trial: review and save in company settings. Once document snapshot integration is available, newly saved reports retain the selected typeface. Historical report seals remain unchanged. Unsupported characters and excessively small Reisho seals cannot be saved. The five choices are not complete.",
    "角印プレビュー": "Seal preview",
    "角印プレビューを生成できませんでした。": "Could not generate the seal preview.",
    "会社角印の書体を保存しました": "Company seal typeface saved.",
    "会社角印の書体を保存できませんでした。": "Could not save the company seal typeface.",
    "隷書の利用条件": "Reisho usage terms",
    "登録会社名から角印を生成します。隷書は無償社内試験用です。PDFで確認してから保存してください。未対応文字や小さすぎる印影は保存できません。残る4種類は未完成です。":
        "Generate a seal from the registered company name. Reisho is for free internal trials. Review the PDF before saving. Unsupported characters and excessively small seals cannot be saved. The other four choices remain unfinished.",
    "会社角印の書体": "Company seal typeface",
    "既存の角印": "Existing seal",
    "隷書（無償社内試験）": "Reisho (free internal trial)",
    "篆書体・印相体・古印体・古印体別配置は未完成です。":
        "Seal script, Inso, Koin and the alternate Koin layout remain unfinished.",
    "書体の保存準備中です。PDFプレビューのみ利用できます。":
        "Typeface saving is not available yet. PDF preview is available.",
    "作者の利用条件を確認してください。有料配布への対応は未確定です。":
        "Review the author’s usage terms. Paid distribution has not been confirmed.",
    "未対応文字": "Unsupported characters",
    "登録会社名が長く、小さい帳票の印影を読み取れません。隷書はまだ保存できません。":
        "The registered name is too long for the small report seal. Reisho cannot be saved yet.",
    "書体を保存": "Save typeface",
    "試験用書体は新しく保存する帳票に反映します。過去の帳票は変更しません。":
        "The trial typeface applies to newly saved reports. Historical reports remain unchanged.",
    "書体選択は試験用です。現在の帳票の印影は変更しません。":
        "Typeface selection is for trials. Existing report seals remain unchanged.",

    "Master側に保管中です。用途は今後検討します。既存の会社設定は読み取り専用で、個人別の業務権限ではありません。設定・登録データは変更しません。":
        "Held in Master settings for future review. Existing company settings are read-only and do not assign individual permissions. Settings and registered data remain unchanged.",
    "既存のサブ管理者共通表示設定（保管中）":
        "Saved shared display settings for Sub-administrators",
    "保存済みの共通表示設定です。Aさん・Bさんなど個人別の業務権限を設定するものではありません。":
        "These are previously saved shared display settings. They do not assign individual permissions to specific people.",

    "有給{count}日：有給単価が0円です。個別給与設定の有給額を確認してください。":
        "{count} paid-leave days: the daily paid-leave amount is zero. Review the individual payroll paid-leave setting.",
    "日給は登録日給。時給は初期値が時給×8時間で変更可能。月給は設定した1日分の内訳額で、月給に重ねて加算せず有給取得で月給を減額しません。":
        "Daily pay uses the registered daily wage. Hourly pay defaults to eight hours and may be edited. Monthly pay uses the configured daily allocation without adding extra wages or reducing monthly pay for leave.",
    "有給1日分：{amount}円": "Pay per paid-leave day: ¥{amount}",
    "有給1日分（空欄は時給×8時間）": "Pay per Paid-Leave Day (blank: hourly wage × 8 hours)",
    "有給額の自動計算はサーバー準備待ちです。現在の給与条件の警告を確認してください。":
        "Automatic paid-leave wages are awaiting server preparation. Review the current payroll condition warnings.",
    "有給1日分の金額は0以上の整数で入力してください":
        "Enter a nonnegative whole-yen amount for one paid-leave day.",
    "有給支給額・通常勤務の夜間割増が未登録なら会社規定を確認します。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "Check company policies when paid-leave wages or regular-work night premiums are missing. For paid leave, daily pay uses the registered daily wage; hourly pay defaults to eight hours and may be edited. Monthly pay shows the configured daily allocation without adding it to or reducing the fixed monthly salary. Automatic leave wages are unavailable while server preparation is pending. Only approved leave that does not overlap worked attendance is calculated. Finalized wages remain unchanged.",
    "旧単価は登録済み設定の折りたたみ欄に保持します。有給支給額・通常勤務の夜間割増が未登録なら設定を確認し、計算完了と判断しないでください。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "Legacy rates remain in a collapsed saved-settings section. If paid-leave wages or regular-work night premiums are missing, review settings before treating the calculation as complete. For paid leave, daily pay uses the registered daily wage; hourly pay defaults to eight hours and may be edited. Monthly pay shows the configured daily allocation without adding it to or reducing the fixed monthly salary. Automatic leave wages are unavailable while server preparation is pending. Only approved leave that does not overlap worked attendance is calculated. Finalized wages remain unchanged.",
    "残業=基準時給×1.25、早出=基準時給×1.25、夜勤=日額換算×1.5、休日出勤=日額換算×1.35、休日夜勤=日額換算×1.6を初期式とし、倍率・1日時間を変更保存できます。日給の場合は日額÷1日時間から時給換算、時給の場合は同じ倍率体系を直接適用します。単価欄へ1円以上を直接入力すると自動値より優先し、0円は自動計算です。追加支給/控除は名称変更・追加・削除でき、0円は給与明細に非表示です。給料日・締め日・確認者は会社データの共通設定を参照します。月給では月固定給と計算用の日額基準を分けて登録します。登録済みの手動単価を確認し、保存後に再計算された給与明細を確認してください。既存の家族手当月額と追加支給の家族手当は別項目として合算されます。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "Initial formulas are base hourly rate × 1.25 for overtime and early work, daily equivalent × 1.5 for night work, × 1.35 for holiday work and × 1.6 for holiday night work. Save changes to multipliers and hours per day. Daily pay is divided by hours per day to obtain an hourly rate; hourly pay uses the same multipliers directly. Entering a rate of at least 1 yen overrides the automatic value; zero means automatic calculation. Additional earnings and deductions can be renamed, added or removed; zero amounts are hidden on payslips. Payday, closing date and reviewers come from company-wide settings in Company Data. For monthly pay, register the fixed monthly salary and the daily calculation base separately. Check saved manual rates and the recalculated payslip after saving. The existing monthly family allowance and an additional earning named Family Allowance are separate items and are added together. For paid leave, daily pay uses the registered daily wage; hourly pay defaults to eight hours and may be edited. Monthly pay shows the configured daily allocation without adding it to or reducing the fixed monthly salary. Automatic leave wages are unavailable while server preparation is pending. Only approved leave that does not overlap worked attendance is calculated. Finalized wages remain unchanged.",
    "給与明細は採用済みA4縦・青基調の帳票で表示します。勤務実績は出勤・欠勤・有給・休日出勤・残業・早出・深夜・休日残業・休日深夜・休日深夜残業を表示し、0実績は薄色にします。支給と控除は名称付きで分け、0円項目は非表示、「その他支給」「その他控除」へまとめません。月給・日給・時給で同じ帳票を使い、項目数に応じて行高をA4内で調整します。右上の支払日は会社データの給料日・支払月から表示し、保存済みの明示支払日は保持します。会社が選んだ1〜3名の確認者について、実際に確認した人だけ確認印を表示します。確認は月末から行え、未確認者へ給料日の7日前から当日まで通知します。プレビューは2本指で拡大縮小、拡大後はドラッグ移動できます。勤務実績・個別給与設定・給与調整の登録内容を反映します。プレビュー・印刷・保存・共有は同一PDFを使用します。確認印の実際の確認日時は履歴として保持します。有給支給額・通常勤務の夜間割増・月給の追加単価について警告が出た場合は、会社の条件を確認してから確定してください。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。":
        "Payslips use the adopted A4 portrait design with blue styling. Attendance shows workdays, absences, paid leave, holiday work, overtime, early work, late-night hours, holiday overtime, holiday late-night hours and holiday late-night overtime; zero figures use a lighter color. Earnings and deductions have named rows; zero amounts are hidden and items are not combined under Other Earnings or Other Deductions. Monthly, daily and hourly pay use the same report, with row heights adjusted to fit the items within A4. The payment date at the top right uses the company's payday and payment month, while saved explicit dates are retained. Only reviewers who have actually confirmed receive a confirmation stamp, from the 1–3 reviewers selected by the company. Confirmation opens at month end. Unconfirmed reviewers are notified daily from seven days before payday through payday. Pinch to zoom the preview and drag to move after zooming. Saved attendance, individual payroll settings and payroll adjustments are reflected. Previewing, printing, saving and sharing use the same PDF. Actual confirmation timestamps are retained in history. If warnings concern paid-leave pay, premiums for night hours within regular work or additional monthly-pay rates, check the company's conditions before finalizing. For paid leave, daily pay uses the registered daily wage; hourly pay defaults to eight hours and may be edited. Monthly pay shows the configured daily allocation without adding it to or reducing the fixed monthly salary. Automatic leave wages are unavailable while server preparation is pending. Only approved leave that does not overlap worked attendance is calculated. Finalized wages remain unchanged.",
    "登録済みの日報を開く": "Open the Saved Report",
    "撮影記録の登録結果が未確認です。同じ記録で再確認してください。対象・写真は変更できません。":
        "The capture registration result is unknown. Recheck the same record; its target and photo remain fixed.",
    "同じ撮影記録で再確認": "Recheck the Same Capture",
    "勤怠登録時刻": "Attendance recorded at",
    "撮影日時未取得": "Capture time unavailable",
    "GPS取得時刻": "GPS reading time",
    "撮影住所": "Capture Address",
    "未取得": "Unavailable",
    "写真の保存状態": "Photo save status",
    "GPSの取得状態": "GPS retrieval status",
    "保存済み写真を読み込めませんでした": "The saved photo could not be loaded",
    "日報の写真・GPS記録": "Report Photos and GPS Evidence",
    "出勤・退勤の写真と取得情報は添付ページに記載しています。":
        "Clock-in and clock-out photos and capture information are included in the attached pages.",
    "撮影情報の確認": "Review photo information",
    "写真が未登録です。撮り直すか、未登録の状態を残して確認してください。":
        "No photo was registered. Retake it, or confirm and keep the missing-photo status.",
    "撮影時のGPSを取得できませんでした。撮り直すか、取得失敗を残して確認してください。":
        "GPS was not obtained for this capture. Retake it, or confirm and keep the failed status.",
    "写真の送信に失敗しました。撮り直すか、送信失敗を残して確認してください。":
        "The photo upload failed. Retake it, or confirm and keep the failed-upload status.",
    "写真: {photo} / GPS: {gps}": "Photo: {photo} / GPS: {gps}",
    "写真未登録・送信失敗": "Photo missing or upload failed",
    "撮影日時未取得（表示時刻は勤怠登録時刻）":
        "Photo capture time unavailable (showing the attendance record time)",
    "撮影日時": "Photo capture time",
    "撮影住所未取得": "Capture address unavailable",
    "送信失敗": "Upload Failed",
    "取得失敗": "Retrieval failed",
    "撮り直す": "Retake",
    "運転手のメーター登録待ち": "Waiting for the driver's odometer reading",
    "車両距離は運転手の登録記録から表示します":
        "Vehicle distance is based on the readings saved by the driver.",
    "前回距離": "Previous odometer reading",
    "今回距離": "Current odometer reading",
    "当日の走行距離": "Distance travelled today",
    "運転手のメーター登録が未完了です。下書き保存後、登録を確認して日報を再読み込みしてください":
        "The driver's odometer reading has not been saved. Save a draft, check that the reading has been saved, then reload the report.",
    "車両の勤務記録を再確認してください": "Check the vehicle work record again.",
    "日報の車両距離の連携を再確認してください":
        "Recheck the vehicle distance attachment to this report.",
    "車両の勤務記録を確認できません": "Could not verify the vehicle work record.",
    "車両の勤務記録が不明です": "The vehicle work record is unavailable.",
    "車両の対象勤務・メーター記録が一致しません":
        "The vehicle shift and odometer record do not match.",
    "車両利用記録のないメーター証跡です":
        "This odometer record has no matching vehicle usage record.",
    "車両の運転手が日報メンバーと一致しません":
        "The vehicle driver is not among the report members.",
    "未退勤のメンバーがいます。下書き保存後、退勤を確認して日報を再読み込みしてください":
        "Some members have not clocked out. Save a draft, confirm their clock-out, then reload the report.",
    "退勤未登録・確定前に確認": "Clock-out missing — check before finalizing",
    "退勤済み・元勤務と連携": "Clocked out — linked to the original shift",
    "現場メンバーの勤務を再確認してください": "Recheck the site members’ shifts.",
    "対象勤務が変わりました。日報を再読み込みしてください":
        "The target shifts changed. Reload the daily report.",
    "日報は保存済みですが勤務証跡の連携が未確認です。同じ日報を再保存してください":
        "The report is saved, but attendance evidence linking is unconfirmed. Save the same report again.",
    "現場メンバー退勤が有効な会社では、本人の退勤を登録した後、同じ現場・勤務日の出勤メンバーを確認できます。退勤する人を選び、代理退勤を登録して日報へ進みます。早退・退勤済みの時刻は変更しません。本人のGPS・写真を他メンバーへコピーしません。通信結果が不明な場合は対象を変えず同じ内容で再確認してください。機能が無効な会社では従来の本人退勤・日報を使用します。メンバー通知が有効な会社では、全員の元出勤・退勤が連携された日報の「登録」後に、他メンバーへ確認案内を通知します。署名前の内部下書き保存では通知しません。通知結果が未確認でも日報の保存は取り消されません。「登録済み日報の通知のみ再確認」で同じ日報の通知だけを再確認できます。再確認情報は利用者・会社ごとに端末へ保存され、アプリ再起動後も残ります。日付や現場を変えても元の日報だけを照会し、通知のみ再確認します。照会失敗・機能未提供・通知0件の場合は未確認として保持します。通知を読むことと日報の確認・承認は別です。途中現場のGPS＋写真が有効な会社では、複数現場ルートの本人出勤に紐づく記録を日報へ連携します。撮影住所は実GPS住所だけを使用し、未取得は未取得のまま表示します。写真観測時刻と実撮影時刻は別です。":
        "When site member clock-out is enabled for your company, first save your own clock-out, then review members who clocked in at the same site and work date. Select members to clock out by proxy and continue to the daily report. Existing early-leave and clock-out times remain unchanged. Your GPS and photos are never copied to other members. If a submission result is unknown, retry the same selection. Companies with this feature disabled keep the existing personal clock-out and report flow. When member notifications are enabled, explicit registration of a report with every original clock-in and clock-out attached notifies the other members. Internal draft saves before signatures do not notify. An unconfirmed notification does not undo the saved report. Retry saved report notification only checks that same report without saving it again. Retry identifiers are saved on this device per user and company and survive app restarts. Changing the date or site does not change the original report. Lookup failures, unavailable publishing and zero notifications retain the unconfirmed record. Reading a notification and confirming or approving the report are separate. Route stop captures are available only for enabled actual personal multi-site shifts. Choose company departure or direct travel and the registered stop. Actual GPS addresses are used; missing evidence remains missing. Observation and capture times are separate. Retry pending records with the same fixed identity.",
    "現場メンバーの退勤": "Clock out site members",
    "あなたの退勤は登録済みです。同じ現場・勤務日のメンバーを集計しました。早退・退勤済みの時刻は変更しません。":
        "Your clock-out is saved. Members are collected from attendance at the same site and work date. Existing clock-out and early-leave times stay unchanged.",
    "選択したメンバーの退勤を登録しました": "Selected members have been clocked out.",
    "日報へ進みますか？": "Continue to the daily report?",
    "あなたの退勤は登録済みです。他メンバーの退勤結果が未確認です。重複を避けるため、同じ内容で再確認することをおすすめします。":
        "Your clock-out is saved. Other members’ results are unconfirmed. Retry the same selection to avoid duplicate requests.",
    "あなたの退勤は登録済みです。未選択・未処理のメンバーの退勤は登録されません。":
        "Your clock-out is saved. Unselected or unprocessed members will not be clocked out.",
    "日報へ進む": "Continue to daily report",
    "他メンバーの退勤を確認できません: {error}":
        "Could not confirm other members’ clock-out: {error}",
    "送信結果が未確認のため、対象を変えず同じ内容で再確認してください。":
        "The submission result is unconfirmed. Retry the same selection.",
    "退勤済み・時刻を保持": "Clocked out — original time retained",
    "同じ内容で再確認": "Retry Same Selection",
    "選択したメンバーを代理退勤": "Clock out selected members",
    "状態を再確認": "Check status again",
    "勤務日 {date}": "Work Date {date}",
    "現場メンバーを確認できません": "Cannot confirm site members.",
    "現場メンバーの記録を確認できません": "Cannot confirm member attendance records.",
    "勤務日または対象勤務が一致しません。再確認してください":
        "The work date or shift does not match. Please check again.",
    "対象の勤務を選択してください": "Select the target shifts.",
    "退勤結果を確認できません。同じ内容で再確認してください":
        "Cannot confirm clock-out results. Retry the same selection.",
    "退勤結果を確認できません": "Cannot confirm clock-out results.",
    "対象勤務と退勤結果が一致しません":
        "The clock-out results do not match the selected shifts.",
    '会社情報': 'Company information',
    '社員情報': 'Employee information',
    "準備率は保存済みの登録内容から計算します。通常の登録画面で保存しても更新されます。必須項目と推奨項目は別に表示し、対象外は計算に含めません。取得できない項目は未確定と表示します。初期準備の完了後はホームの準備カードを非表示にし、案内はメニューから開き直せます。案内を初めからにしても登録データは消えません。":
        "Progress is calculated from saved registrations and also updates when you save from regular pages. Required and recommended items are separate; inapplicable items are excluded. Unavailable items remain unknown. The home setup card disappears after initial completion; reopen the guide from the menu. Restarting the guide does not delete saved data.",
    "ホームの要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知から対象の申請・対象月を開き、処理後に状態を再確認します。":
        "Home action items and the notification bell open the same list. Pending items with deadlines appear first. Reading a notification and completing its confirmation or approval are separate. Items with unknown status are excluded from pending counts. Open the specific request or month and recheck its state after processing.",
    "利用権限に応じた登録項目と準備率を確認します。":
        "Review registration items and setup progress for your access permissions.",
    "会社の給与方針・確認者": "Company payroll policy and reviewers",
    "会社の必要書類指定": "Company document requirements",
    "本人の資格": "Your qualifications",
    "給与の締め日": "Payroll closing day",
    "給与の支払月": "Payroll payment month",
    "給与確認者（1〜3名）": "Payroll reviewers (1–3 people)",
    "給与の支払日整合性": "Payroll payment timing",
    "必要書類の指定（指定なしの保存証跡は未対応）":
        "Document selection (a saved no-document decision is not supported yet)",
    "本人の資格登録": "Your qualification registration",
    "初期準備ガイドへ移動します。": "Open the setup guide.",
    "通知と要対応を一つの一覧で確認します。": "Review notifications and action items in one list.",
    "通知・要対応の一覧へ移動します。": "Open notifications and action items.",
    "通知・要対応": "Notifications and action items",
    "必須項目を確認": "Review required items",
    "登録画面で保存": "Save on the registration page",
    "準備率を確認": "Check setup progress",
    "要対応を確認": "Review pending actions",
    "対象の画面を開く": "Open the relevant screen",
    "確認・承認を行う": "Confirm or approve",
    "一覧で状態を再確認": "Recheck the status in the list",
    "申請状態を確認してください": "Check the request status",
    "対象の現場共有は完了済み、または閲覧できません。":
        "The site share has already been resolved or cannot be viewed.",
    "日報修正の通知は対象の申請を直接表示します。申請の日付・現場・承認待ち／承認済み／却下済みを確認してください。承認担当者は会社で1〜3名を設定し、日報修正は設定された担当者のうち1名の承認で編集可能になります。通知の既読だけでは承認完了になりません。有給申請と現場共有も通知の対象だけを表示します。有給の承認済み・却下済みは操作できません。現場共有の対象が一覧にない場合は、完了済みまたは閲覧できない旨を表示し、別の現場へ案内しません。":
        "Daily report edit notifications open the specific request. Check its date, site and pending, approved or rejected status. The company assigns one to three approvers; one assigned approver’s approval allows editing. Reading a notification does not complete approval. Paid-leave and site-share notifications also display only their target. Resolved paid-leave requests cannot be approved or rejected again. If the site share is no longer listed, the page reports that it has been resolved or is inaccessible without showing a different site.",
    "確定済みの日報は直接変更できません。会社で設定した承認担当者（1〜3名）へ承認依頼を送ります。":
        "Finalized daily reports cannot be changed directly. An approval request is sent to the company’s assigned approvers (one to three people).",
    "承認依頼を送りました。設定された承認担当者の承認後、日報を開いて編集できます。":
        "Approval requested. Once an assigned approver approves it, open the daily report to edit.",
    "設定された承認担当者の承認が完了し、編集可能になりました":
        "An assigned approver has approved the request. The report can now be edited.",
    "承認しました。必要な承認が完了するまでお待ちください":
        "Approved. Please wait for the required approval to complete.",
    "対象の申請を表示できません。閲覧権限を確認してください。":
        "Could not display this request. Check your viewing permissions.",
    "承認済み": "Approved",
    "却下済み": "Rejected",
    "日報修正は会社で設定した承認担当者（1〜3名）のうち1人が承認します。通知から対象申請を直接開き、日付・現場・承認状態を確認できます。既読と承認完了は別に管理します。":
        "Daily report edits require approval from one of the company’s one to three assigned approvers. Notifications open the specific request, showing its date, site and approval status. Reading a notification and completing approval are tracked separately.",
    "日報修正の通知は対象の申請を直接表示します。申請の日付・現場・承認待ち／承認済み／却下済みを確認してください。承認担当者は会社で1〜3名を設定し、日報修正は設定された担当者のうち1名の承認で編集可能になります。通知の既読だけでは承認完了になりません。":
        "Daily report edit notifications open the specific request. Check its date, site and pending, approved or rejected status. The company assigns one to three approvers; one assigned approver’s approval allows editing. Reading a notification does not complete approval.",
    '取消済み': 'Cancelled',
    '状態を確認できません': 'Status unavailable',
    "初期準備ガイド": "Setup Guide",
    "SKOの初期準備": "Getting SKO ready",
    "必須の準備": "Required setup",
    "必須項目": "Required items",
    "推奨項目（任意）": "Recommended items (optional)",
    "準備項目": "Setup item",
    "準備ガイドを開く": "Open setup guide",
    "準備状況：未確定": "Setup status: unknown",
    "準備状況を確認できません。再読み込みしてください。":
        "Unable to check setup progress. Please reload.",
    "この項目を開けません。利用権限を確認してください。":
        "Unable to open this item. Check your access permissions.",
    "案内を初めから表示します。登録済みデータはそのままです。":
        "The guide will restart. Your saved data is retained.",
    "登録済みの内容で進行率が更新されます。通常の登録画面から保存しても反映されます。":
        "Progress is based on saved data. Saving from the regular registration pages also updates it.",
    "初期準備は完了しました。案内はいつでも開き直せます。":
        "Initial setup is complete. You can reopen the guide at any time.",
    "利用方法を見る": "View usage guide",
    "案内を初めから": "Restart guide",
    "登録画面を開き直す": "Reopen registration page",
    "登録画面を開く": "Open registration page",
    "準備 {ready}% / 残り {remaining}%（あと{count}項目）":
        "Ready {ready}% / Remaining {remaining}% ({count} items left)",
    "対象の準備項目はありません": "No applicable setup items",
    "登録済み {completed}/{total} 項目": "Saved: {completed}/{total} items",
    "未取得の項目を確認するまで進行率は確定しません。":
        "Progress remains unknown until unavailable items have been checked.",
    "対象外 {count} 項目は進行率に含めません。":
        "{count} inapplicable items are excluded from progress.",
    "本人情報": "Personal information",
    "社員情報の追加項目": "Additional employee information",
    "会社情報の追加項目": "Additional company information",
    "会社住所": "Company address",
    "会社電話番号": "Company phone number",
    "会社メール": "Company email",
    "緊急連絡先住所": "Emergency contact address",
    "必須書類": "Required documents",
    "対象外": "Not applicable",
    "一部のお知らせを取得できません。再読み込みしてください。":
        "Some notifications could not be loaded. Please reload.",
    "未対応の項目はありません": "No pending actions",
    "スムーズなSKOライフを！": "Enjoy a smooth SKO experience!",
    '同じPDFを印刷・共有します。登録した下請け会社は出勤なしでも支払証明書をプレビューできます。会社角印のON／OFFは会社データで設定し、3帳票へ共通反映します。確認印・承認印と履歴は保持します。':
        'Print and share the same PDF. Registered subcontractors can preview a payment certificate without attendance. Configure company seal ON / OFF in Company Data for all three reports. Confirmation and approval stamps and history are retained.',
    '初回設定の6項目を確認します。給料日・締め日・確認者は会社データ、社員の給与単価は個別給与設定で管理します。会社データの会社角印で3帳票共通の表示ON／OFFを設定します。':
        'Review the six initial setup items. Manage payday, closing date and reviewers in Company Data, and employee pay rates in Payroll Settings. In Company Data / Company Seal, configure seal visibility for all three reports.',
    '締め日は末日、給料日は支払月と日付を会社共通で設定します。確認者を1〜3名選びます。個別の給与単価は個別給与設定で管理します。会社角印のON／OFFは会社共通で、請求書・給与明細・支払証明書に反映します。OFFでも確認印・承認印と承認履歴は残ります。':
        'Closing is at month end. Configure the payday month and date company-wide and select one to three reviewers. Manage individual pay rates in Payroll Settings. Company seal ON / OFF applies company-wide to invoices, payslips and payment certificates. Confirmation and approval stamps and approval history are retained when OFF.',
    '会社角印': 'Company Seal',
    '会社角印のON／OFF': 'Company Seal ON / OFF',
    '会社角印を表示': 'Show Company Seal',
    '会社共通。請求書・給与明細・支払証明書に反映します。':
        'Applies company-wide to invoices, payslips and payment certificates.',
    'OFFでも確認印・承認印と承認履歴は残ります。':
        'Confirmation and approval stamps and approval history are retained when OFF.',
    '会社角印の設定を保存しました': 'Company seal settings saved.',
    '会社角印の設定を読み込めませんでした。': 'Could not load company seal settings.',
    '会社角印の設定を保存できませんでした。': 'Could not save company seal settings.',

    '対象の給与明細を開けません。閲覧権限と通知の対象を確認してください。':
        'Cannot open the target payslip. Check your viewing permission and the notification target.',
    "通知センターを利用できません。": "Notification Center is unavailable.",
    "お知らせを確認しました": "Notification reviewed.",
    "関連画面への案内を準備しています": "The linked screen is not available yet.",
    "お知らせ": "Notifications",
    "すべて既読": "Mark All Read",
    "新しいお知らせはありません": "No new notifications.",
    "通知を開けませんでした: {error}": "Could not open notification: {error}",
    "現場データの承認待ち": "Site Data Approvals",
    "現場情報の変更・終了申請を確認して承認":
        "Review and approve site information changes or closure requests",
    "社員個人情報の変更承認": "Employee Information Approvals",
    "社員個人情報の変更申請を確認して承認・拒否":
        "Review employee information changes and approve or reject them",

    '利用機能のON／OFF': 'Feature ON / OFF',
    '会社で使う機能（ON／OFF）': 'Company Features (ON / OFF)',
    '会社全員に共通の設定です。使う機能はON、使わない機能はOFFにしてください。OFFでも登録データは残り、ONに戻すと再び利用できます。':
        'These settings apply to everyone in the company. Turn features ON to use them or OFF to hide them. Saved data is retained and available again when turned ON.',
    '会社共通の利用機能を確認できます。ON／OFFの変更は管理者が行います。':
        'View company feature settings. Only administrators can change ON / OFF.',
    '旧単価（登録済み設定）': 'Legacy Rates (Saved Settings)',
    '旧単価': 'Legacy Rate',
    '会社設定': 'Company Settings',
    '社員設定': 'Employee Settings',
    '現場設定': 'Site Settings',
    '取引会社設定': "Client settings",
    '支払証明書設定': 'Payment Certificate Settings',
    '登録済み設定': 'Saved Settings',
    '打刻済み・日報未確定': "Clocking recorded / Report not finalized",
    '打刻と日報の確定は別の状態です。内容を確認し、報告者・責任者のサインで日報を確定してください。':
        'Clocking in and finalizing a daily report are separate steps. Review the report and finalize it with the reporter and supervisor signatures.',
    '単価の参照元': 'Rate Source',
    '単価が未登録です': 'Rate Not Registered',
    '単価の確認が必要です': 'Rate Review Required',
    'このまま続けますか？': 'Continue?',
    '設定を確認': 'Review Settings',
    '読み込みに失敗しました: {error}': 'Could not load: {error}',
    '保存できませんでした: {error}': "Could not save. {error}",
    '単価の参照元：{source}': 'Rate source: {source}',
    '未登録の単価：{items}': 'Rates not registered: {items}',
    '旧単価を使用しています：{items}': 'Using legacy rates: {items}',
    '編集内容を保存した場合は、報告者サインを再登録してから確定してください':
        'After saving changes, add the reporter signature again before finalizing.',
    'メーターを読み取れませんでした: {error}': 'Could not read the odometer: {error}',
    '報告者サインを保存できませんでした: {error}':
        'Could not save the reporter signature: {error}',
    '確定できませんでした: {error}': 'Could not finalize: {error}',
    '承認依頼を送れませんでした: {error}': 'Could not send the approval request: {error}',
    '{names} の退勤時走行距離を入力してください':
        'Enter the clock-out odometer reading for {names}.',
    '責任者サイン：{name}': 'Supervisor signature: {name}',
    'ルート：{name}': 'Route: {name}',
    '車両：{name}': 'Vehicle: {name}',
    '朝の出勤メンバー  {count}名': "Morning clock-in members: {count}",
    '{count}枚 / この日報に紐付いています': '{count} photos linked to this daily report',
    '位置を地図で確認（精度 約{accuracy}m）':
        'View location on map (accuracy approximately {accuracy} m)',
    "Supabase接続またはログイン状態を確認してください。":
        "Check your Supabase connection and login status.",
    "{day}日": "Day {day}",
    "{field}は0以上の数字で入力してください": "Enter a nonnegative number for {field}.",
    "{month}{day}払い・末締め": "Paid in {month} on {day} / Month-end closing",
    "{section}{number} 名称": "{section} {number}: Name",
    "{section}{number} 金額": "{section} {number}: Amount",
    "{section}項目{number}の名称を入力してください":
        "Enter a name for {section} item {number}.",
    "「{name}」の金額は0以上の数字で入力してください": "Enter a nonnegative amount for {name}.",
    "「{name}」は重複しています": "Duplicate name: {name}",
    "この{section}を削除": "Remove this {section}",
    "この社員の給与計算に使用する設定を更新します。":
        "Update the settings used to calculate this employee's payroll.",
    "この金額と追加支給の「家族手当」は別項目として合算されます。不要な既存分は0円に変更できます。":
        "This amount and the additional family allowance are separate items and are added together. Set an unused existing amount to 0 yen.",
    "サブ管理者に表示する機能": "Features Shown to Sub-administrators",
    "サブ管理者表示設定を保存できませんでした: {error}":
        "Could not save sub-administrator display settings: {error}",
    "モジュール設定を保存できませんでした: {error}": "Could not save feature settings: {error}",
    "一般ユーザー用・閲覧者用は自動で表示されます。下記はチェックONの項目だけサブ管理者へ表示します。":
        "Features for Standard users and Viewers appear automatically. Sub-administrators see only the checked items below.",
    "交通費・月額": "Monthly Travel Allowance",
    "以前に登録した単価です。変更する必要がある場合だけ開いて編集してください。社員ごとの給与は「個別給与設定」で設定します。":
        "Previously saved rates. Open and edit only when changes are needed. Set employee pay in Payroll Settings.",
    "任意手当（最大3つ）": "Custom Allowances (Up to 3)",
    "休日出勤単価（1日・円）": "Holiday Work Rate (JPY / Day)",
    "会社データで設定します": "Configured in Company Data",
    "会社共通の税率・福利厚生費率・手当をここで設定します。社員ごとの給与は「個別給与設定」、現場ごとの請求単価は「管理者用現場データ」で設定します。登録した値を各画面で使用するため、同じ内容の再入力は不要です。":
        "Set company tax rates, welfare rates and allowances here. Use Payroll Settings for employee pay and Admin Site Data for site billing rates. Saved values are reused across screens without duplicate entry.",
    "会社共通の給料日": "Company Payday",
    "会社単価・手当設定": "Company Rates and Allowances",
    "消費税・福利厚生費・旧単価": "Consumption Tax, Welfare and Legacy Rates",
    "消費税・福利厚生費・旧単価を保存しました": "Consumption tax, welfare and legacy rates saved",
    "消費税率・福利厚生費率と登録済みの旧単価を設定します。共通手当は給料一覧の「社内共通手当」から設定します。":
        "Set consumption tax, welfare rates and existing legacy rates here. Manage common allowances from Company Common Allowances in the payroll list.",
    "住民税一括入力": "Bulk Resident Tax Entry",
    "会社単価・手当設定を保存しました": "Company rates and allowances saved",
    "会社単価設定を利用できません。": "Company rate settings are unavailable.",
    "住民税・月額": "Monthly Resident Tax",
    "保存中...": "Saving...",
    "個別給与設定を保存": "Save individual payroll settings",
    "個別給与設定を保存しました": "Individual payroll settings saved",
    "個別給与設定を保存しますか？": "Save individual payroll settings?",
    "個別給与設定を利用できません。": "Individual payroll settings are unavailable.",
    "個別給与設定を編集する権限がありません":
        "You do not have permission to edit individual payroll settings.",
    "個別給与設定を閲覧する権限がありません。":
        "You do not have permission to view individual payroll settings.",
    "全社員共通。会社データの設定を使用します。":
        "Applies to all employees. Uses Company Data settings.",
    "円": "JPY",
    "勤務単価 自動計算": "Automatic Work Rate Calculation",
    "勤務単価の基準額を確認してください": "Check the base work rate.",
    "回・日・時間・件など": "Occurrences, days, hours, items, etc.",
    "夜勤単価（1時間・円）": "Night Work Rate (JPY / Hour)",
    "家族手当・月額（既存設定）": "Monthly Family Allowance (Existing)",
    "常に利用する基本機能": "Core Features Always Available",
    "当月": "Current Month",
    "従業員資格": "Employee Qualifications",
    "所得税・月額": "Monthly Income Tax",
    "手当{number} 単位": "Allowance {number}: Unit",
    "手当{number} 名称": "Allowance {number}: Name",
    "手当{number} 金額": "Allowance {number}: Amount",
    "手当{number} 金額（円）": "Allowance {number}: Amount (JPY)",
    "承認済みの有給申請から使用日数と残日数を自動計算します。":
        "Used and remaining leave days are calculated from approved paid-leave requests.",
    "控除": "Deductions",
    "控除項目を追加": "Add deduction item",
    "支給": "Earnings",
    "支給項目を追加": "Add earnings item",
    "早出単価（1時間・円）": "Early-start rate (JPY/hour)",
    "最終更新日：{date}": "Last updated: {date}",
    "月給の場合は月固定給を入力してください": "Enter the fixed monthly salary for monthly pay.",
    "月給の場合は計算用1日基本ベースを入力してください":
        "Enter the daily calculation base for monthly pay.",
    "有給": "Paid Leave",
    "有給付与日数": "Granted Paid Leave Days",
    "有給付与日数は0以上の数字で入力してください":
        "Enter a nonnegative number of granted leave days.",
    "末日": "Month End",
    "残業単価（1時間・円）": "Overtime Rate (JPY / Hour)",
    "消費税率（%）": "Consumption Tax Rate (%)",
    "社会保険・月額": "Monthly Social Insurance",
    "社員データ": "Employee Data",
    "福利厚生費率（%）": "Welfare Rate (%)",
    "税率・福利厚生費率": "Tax and Welfare Rates",
    "税率・福利厚生費率・各単価を0以上の数字で入力してください。":
        "Enter nonnegative numbers for tax rates, welfare rates and all unit rates.",
    "給与単価：選択した社員の個別設定／給料日・締め日：会社設定":
        "Pay rates: selected employee settings / Payday and closing date: company settings",
    "翌々月": "Two Months Later",
    "翌月": "Next Month",
    "設定を保存": "Save Settings",
    "車両ルート": "Vehicles and Routes",
    "追加支給": "Additional Earnings",
    "週間表示・カレンダー表示・月集計に反映": "Included in weekly, calendar and monthly summaries",
    "位置情報を地図で開けませんでした": "Could not open the location on a map",
    "個別の残業・早出・手当を設定":
        "Set individual overtime, early-start work and allowances",
    "出勤確認写真": "Attendance Verification Photos",
    "報告者サインの後、責任者サインで日報と出勤データを確定します":
        "After the reporter signs, the supervisor signature finalizes the report and attendance data.",
    "夜間(h)": "Night Hours",
    "承認依頼を送りました。2名の承認後、お知らせから編集できます。":
        "Approval requested. After two approvals, you can edit from Notifications.",
    "数値が合っていれば登録してください。違う場合は手入力で修正するか、再撮影できます。":
        "Save if the reading is correct. Otherwise, edit it manually or take another photo.",
    "日報を作成した報告者がサインします": "The person who created this report signs it.",
    "早出(h)": "Early-start hours",
    "朝の出勤登録が行われると、現場とメンバーが日報へ自動表示されます。":
        "Morning attendance registration automatically adds the site and members to the report.",
    "残業(h)": "Overtime Hours",
    "確定済みの日報は直接変更できません。サブ管理者2名へ承認依頼を送ります。":
        "Finalized reports cannot be edited directly. An approval request is sent to two sub-administrators.",
    "責任者サイン済み・確定": "Supervisor Signed / Finalized",
    "走行距離を数字で入力してください": "Enter the odometer reading as a number.",
    "給与条件の確認が必要です": "Payroll Conditions Need Review",
    "給与条件を確認してください": "Review Payroll Conditions",
    "支給額と会社の給与条件を確認してから、確認を登録してください。":
        "Review the payment amounts and company payroll conditions before recording your confirmation.",
    "戻って確認": "Back to review",
    "条件と金額を確認して続行": "Review conditions and amounts, then continue",
    "有給{count}日：日給・時給の有給支給額は現在の自動計算に含まれていません。会社の有給給与条件と支給額を確認してください。":
        "{count} paid-leave days: paid-leave wages for daily and hourly pay are not included in the current automatic calculation. Review the company paid-leave wage policy and payment amount.",
    "通常勤務に夜間{hours}時間が登録されています。夜間時間だけの割増は現在の自動計算に含まれません。勤務区分と会社の夜間給与条件を確認してください。":
        "{hours} night hours are registered under regular work. A premium based only on night hours is not included in the current automatic calculation. Review the work category and company night-pay policy.",
    "月給の{categories}実績に未登録の単価があります。会社の追加支給条件と給与設定を確認してください。":
        "Monthly-pay records for {categories} have missing rates. Review the company additional-pay policy and payroll settings.",
    "夜勤": "Night shift",
    "夜勤が翌朝・翌月へ続く場合も、退勤と日報は出勤した勤務日にまとめます。未退勤の勤務が複数ある場合は退勤対象を選択してください。出勤時の現場・ルート・車両を引き継ぎ、実際の出退勤時刻は保持します。週間表示は開いた時に本日を含む週を表示し、今日の勤務日は枠で確認できます。週/月を切り替え、月間集計では出勤日数・残業・早出・夜間・回数制手当を確認できます。日付・勤務修正・有給画面から戻った後も下部ナビを再表示します。勤務修正が承認された日は有給との重複を解消し、給与明細・請求書の自動計算にも反映します。同じ日の複数現場は勤務量を合算して確認してください。勤務区分と承認済み有給を確認し、重複を避けます。給与条件の警告がある場合は個別給与設定と会社の支給条件を確認してください。途中現場の記録が有効な会社では、複数現場ルートの出勤後に「途中現場のGPS＋写真」を開きます。会社出勤後に現場へ向かうか直行直帰かを選び、到着した登録済みルートの現場を選択して撮影します。取得失敗は直ちに案内し、確認で閉じても記録に残します。保留中は対象と写真を変更せず同じ記録を再確認します。":
        "For overnight shifts, clock-out and reports keep the original clock-in work date. Select the target if multiple shifts remain open. The original site, route and vehicle are retained along with actual attendance times. Weekly view opens on the current week and outlines today; monthly view summarizes days, overtime, early work, night hours and per-event allowances. Navigation returns after date, attendance correction and leave screens. Approved corrections resolve overlapping leave and update payslip and invoice calculations. Review combined work across multiple sites and the approved leave category to prevent overlap. For payroll warnings, check employee payroll settings and company policies. When route stop capture is enabled, open Route stop GPS and photo after clocking in for a multi-site route. Choose company departure or direct travel and the registered stop where you arrived. Capture failures are shown immediately and remain recorded after confirmation. Retry pending captures with the same fixed identity.",
    "休日勤務": "Holiday Work",
    "休日夜勤": "Holiday night shift",
    "給与明細を再取得できません。": "Could not reload the payslip.",
    "この給与明細を閲覧できません。": "You cannot view this payslip.",
    "給与明細を再取得できませんでした: {error}": "Could not reload the payslip: {error}",
    "確認状態を読み込めませんでした: {error}": "Could not load confirmation status: {error}",
    "確認 {confirmed}/{required}名": "Confirmed {confirmed}/{required}",
    "{name}：{status}": "{name}: {status}",
    "確認開始：{date}": "Confirmation opens: {date}",
    "月の給与を確認": "Confirm This Month's Payroll",
    "確認を取り消す": "Cancel Confirmation",
    "未確認": "Unconfirmed",
    "手当{number}の名称と0以上の金額を入力してください":
        "Enter a name and nonnegative amount for allowance {number}.",
    "手当{number} 単価": "Allowance {number}: Rate",
    "自動計算 ¥{amount}　式: {formula}":
        "Calculated JPY {amount}; formula: {formula}",
    "プレビューできませんでした: {error}": "Could not preview: {error}",
    "0なら自動計算 / 1円以上を直接入力するとその金額を使用":
        "0 uses automatic calculation; an amount of at least 1 yen overrides it.",
    "1日の時間": "Hours per Day",
    "1日単価": "Daily rate",
    "1日単価を入れると下記単価を自動計算します。各金額欄へ直接入力した場合は、その金額を優先します。":
        "Enter a daily rate to calculate the rates below. Directly entered amounts take priority.",
    "プレビュー・出勤実績なし": "Preview / No Attendance",
    "下請け会社を登録すると、出勤実績がなくても支払証明書をプレビューできます。":
        "Register a subcontractor to preview its payment certificate, even without attendance.",
    "協力会社が登録されていません": "No subcontractors registered",
    "基準単価": "Base Rate",
    "基準時給": "Base Hourly Rate",
    "手当を追加": "Add Allowance",
    "支払証明書の単価・税率・福利厚生費率は、選択した下請け会社のこの設定を使用します。社員の給与単価とは別に管理します。":
        "Payment certificate rates, tax and welfare rates use these settings for the selected subcontractor. They are separate from employee pay rates.",
    "支払証明書を利用できません。": "Payment certificates are unavailable.",
    "支払証明書設定を保存しました": "Payment certificate settings saved",
    "支払証明書設定を利用できません。": "Payment certificate settings are unavailable.",
    "時給を入れると同じ倍率体系で自動計算します。残業・早出は時給×倍率、夜勤・休日系の日額は時給×1日時間×倍率です。":
        "Enter an hourly rate to calculate using the same multipliers. Overtime and early work use hourly rate times multiplier; night and holiday daily rates use hourly rate times daily hours times multiplier.",
    "未設定でも支払証明書は0円の下書きとして生成されます。設定後は自動で再計算されます。":
        "Without settings, a zero-amount draft is generated. It is recalculated automatically after settings are saved.",
    "福利厚生費・消費税": "Welfare and Consumption Tax",
    "福利厚生費率・消費税率は0～100で入力してください": "Enter welfare and tax rates from 0 to 100.",
    "自動計算単価 / 直接入力": "Calculated Rates / Manual Entry",
    "計算式の数値は0以上、1日の時間は0より大きい数で入力してください":
        "Formula values must be nonnegative, and daily hours must be greater than 0.",
    "金額は0以上の数字で入力してください": "Enter a nonnegative amount.",
    "金額欄が0の場合は計算式の自動計算値を使用します。計算式の数字も変更して保存できます。":
        "An amount of 0 uses the calculated rate. Formula values can also be edited and saved.",
    "休日出勤倍率": "Holiday work multiplier",
    "休日出勤 1日単価": "Holiday Work Daily Rate",
    "休日出勤 1時間単価": "Holiday Work Hourly Rate",
    "休日夜勤倍率": "Holiday night shift multiplier",
    "休日夜勤 1日単価": "Holiday Night Work Daily Rate",
    "休日夜勤 1時間単価": "Holiday Night Work Hourly Rate",
    "休日夜勤残業倍率": "Holiday night shift overtime multiplier",
    "休日夜勤残業 1日単価": "Holiday Night Overtime Daily Rate",
    "休日夜勤残業 1時間単価": "Holiday Night Overtime Hourly Rate",
    "休日残業倍率": "Holiday overtime multiplier",
    "休日残業 1日単価": "Holiday Overtime Daily Rate",
    "休日残業 1時間単価": "Holiday Overtime Hourly Rate",
    "夜勤倍率": "Night shift multiplier",
    "夜勤 1日単価": "Night Work Daily Rate",
    "夜勤 1時間単価": "Night Work Hourly Rate",
    "夜勤残業倍率": "Night shift overtime multiplier",
    "夜勤残業 1日単価": "Night Overtime Daily Rate",
    "夜勤残業 1時間単価": "Night Overtime Hourly Rate",
    "早出倍率": "Early start multiplier",
    "早出 1日単価": "Early-start daily rate",
    "早出 1時間単価": "Early-start hourly rate",
    "残業倍率": "Overtime multiplier",
    "残業 1日単価": "Overtime Daily Rate",
    "残業 1時間単価": "Overtime Hourly Rate",
    "プレビュー": "Preview",
    "処理中…": "Processing…",
    "日給": "Daily pay",
    "時給": "Hourly Pay",
    "消費税率": "Consumption Tax Rate",
    "福利厚生費率": "Welfare Rate",
    "計算式": "Formula",
    "社員・協力会社": "Employees and subcontractors",
    "社員・協力会社・作業員の基本情報":
        "Basic information for employees, subcontractors and workers",
    "会社情報・共通設定": "Company information and shared settings",
    "資格管理": "Qualification Management",
    "資格マスター・保有資格・資格証":
        "Qualification catalog, held qualifications and certificates",
    "社員・作業員の必要書類チェック": "Required document checks for employees and workers",
    "勤怠・人工": "Attendance and Work Units",
    "勤怠・出退勤確認・人工": "Attendance, clock-in/out verification and work units",
    "現場管理": "Site Management",
    "現場・店舗・プロジェクト管理": "Site, store and project management",
    "会社・現場グループのチャット": "Company and site group chats",
    "会社・現場グループのノート": "Company and site group notes",
    "会社・現場グループの写真管理": "Company and site group photo management",
    "請求管理": "Invoice Management",
    "請求計算・請求書": "Billing calculations and invoices",
    "LINEトークを追加": "Add LINE Talk",
    "LINEトークを追加しますか？": "Add this LINE talk?",
    "LINEトークを追加できませんでした。権限と連携先を再確認してください。":
        "Could not add the LINE talk. Check your permissions and the linked group.",
    "このSKOグループから、LINEグループ名を押して受信トークを開けるようにします。会社への連携先を確認して追加してください。":
        "The LINE group name will open its received messages from this SKO group. Confirm the company connection before adding it.",
    "このグループの受信テキストはまだありません。": "No received text messages for this group yet.",
    "グループ名未取得": "Group Name Unavailable",
    "会社を確認できませんでした。": "Could not confirm the company.",
    "保存できませんでした。選択内容を保持して再試行できます。":
        "Could not save. Your selections are retained for retry.",
    "参加中でSKOの受信先が未設定の場合、マスターは「連携してトークを開く」から既存の通常グループを選ぶか、新しい通常グループを作成します。会社名・SKOグループ名・LINEグループ名を確認して追加してください。名前の取得だけでは連携は完了しません。参加未確認や既存の連携先を確認できない場合は変更しません。公式アカウントの参加・投稿を受信したグループが自動で追加されます。以前の受信記録があるグループは再読み込みで参加状況を確認できます。受信記録のない参加済みグループは、次の投稿を受信すると追加されます。未連携の一覧はマスターのみ確認できます。LINEへの送信や過去投稿の自動取得は行いません。":
        "For a joined group without a SKO receiving destination, the master can use Connect and Open Talk to choose or create a normal SKO group. Confirm the company, SKO group and LINE group before adding it. Fetching the name alone does not complete a link. Unverified participation or an unavailable existing link is not changed. Groups are added automatically when the official account receives join events or posts. Reload to check participation for groups with earlier received records. Groups without a received record appear after their next post is received. Only the master administrator can view unlinked groups. This feature does not send to LINE or automatically retrieve old posts.",
    "参加なし": "Not Participating",
    "参加グループを読み込めませんでした。再読み込みしてください。":
        "Could not load participating groups. Please reload.",
    "参加中": "Participating",
    "参加済みグループ一覧": "Participating Groups",
    "参加状況を更新できませんでした。保存済みの一覧を表示します。":
        "Could not update participation. Showing the saved list.",
    "参加状況未確認": "Participation Unconfirmed",
    "受信トークを読み込めませんでした。再読み込みしてください。":
        "Could not load received messages. Please reload.",
    "確認できる参加グループはまだありません。": "No participating groups are available yet.",
    "追加済み": "Added",
    "LINEトークの「参加済みグループ一覧」から参加状況を確認し、連携済みの受信トークを開きます。":
        "Open Participating Groups in LINE Talks to check participation and open linked received messages.",
    "「参加済みグループ一覧」では、公式アカウントの参加・投稿を実際に受信したLINEグループ名を確認できます。新しい参加・投稿を受信すると一覧が増えます。以前の受信記録があるグループは再読み込みで参加状況を確認します。受信記録のない過去参加グループは次の投稿の受信が必要です。未連携のグループ一覧はマスターのみ確認できます。通常のSKOグループの新規作成時・参加者画面の「LINEトークを追加」から同じ一覧を選びます。現場グループ・オープンチャットは対象外です。追加先のメンバーはLINEグループ名から元の受信トークを閲覧でき、投稿の複製やLINEへの送信・返信は行いません。追加先からの閲覧に出勤表・請求書の管理権限は付与されません。管理者はLINEグループを連携からSKOトークを選び、連携文をコピーして公式アカウントが参加したLINEグループへ15分以内に送信します。送信後に再読み込みし、投稿したテキスト・投稿者・日時を確認します。保存済みトークは連携停止後も残ります。停止中・連携前の過去投稿や画像・動画・スタンプは取得しません。LINEへの返信は行いません。マスター専用の履歴集計では保存データの対象月を確認し、実人数と延べ人工を分けて集計します。保存した履歴単価と人工・残業・手当を確認し、対象月の取引先・消費税・法定福利費を明示指定して正式請求書の下書きを作成します。過去履歴を現在の単価で自動計算せず、同じ月の重複作成を防ぎます。作成後の登録経費変更は履歴の請求書画面から金額を確認して更新できます。承認済み・確定済み・手動編集済みの下書きは変更しません。承認と発行は既存の請求書画面で行います。出勤表・請求書ボタンはマスターが個別にONにした場合だけトークの下に表示します。出勤表の一般メンバー閲覧は本人の確認済み行だけです。管理者は対象月の投稿・過去履歴から候補を抽出し、作業員・現場・人工・時間・手当を確認修正してLINEノートの集計と照合します。変わっていない投稿の修正は再取込後も保持します。出勤の登録は署名後に既存の承認待ちへ、請求書は現場設定・会社税率の金額を確認後に通常の下書きへ保存します。既存の同日出勤や同月請求書は上書きしません。OFFでも保存データは削除せず、再ONで継続します。":
        "Participating Groups lists LINE groups whose join events or posts were received by the official account. New join events and posts add groups automatically. Reload to check participation for groups with earlier received records. Groups without a received record need their next post to be received. Only the master administrator can view unlinked groups. Use Add LINE Talk when creating a normal SKO group or from its participants screen, then choose from the same list. Site groups and open chats are excluded. Members of the linked SKO group can open the original received messages using the LINE group name. Messages are not copied, and SKO does not send or reply to LINE. Linked viewing does not grant attendance or invoice management permissions. Administrators can also use the existing 15-minute connection-code flow. Saved received messages remain after stopping the connection. Earlier unreceived posts and attachments are not imported. Master-only historical aggregation separates unique people and total person-days. Review frozen historical rates, work, overtime and allowances, then explicitly choose the customer, tax and statutory welfare settings to create an invoice draft. Current rates are not automatically applied to history. Existing attendance and invoice approval permissions remain unchanged.",
    "LINE連携": "LINE Integration",
    "LINEグループ連携・出勤候補": "LINE group integration and attendance suggestions",
    "車両・保険書類・走行距離・業務ルート":
        "Vehicles, insurance documents, mileage and work routes",
    "会社共通。OFFでも登録データは残ります。":
        "Company-wide settings. Saved data remains when a feature is OFF.",
    "給与の締め日・給料日・確認者": "Payroll Closing Date, Payday and Reviewers",
    "会社共通の給与設定": "Company Payroll Settings",
    "ON": "ON",
    "作 業 者 名": "Worker Name",
    "作 業 日 報": "Daily Work Report",
    "例：鉄骨、PC": "Example: Steelwork, PC",
    "会社の給与設定": "Company Payroll Settings",
    "会社共通の給与設定を保存しました": "Company payroll settings saved",
    "会社設定を利用できません。": "Company settings are unavailable.",
    "全社員共通": "Applies to All Employees",
    "支払月": "Payment Month",
    "月末に確認開始を通知します。未確認者には給料日の7日前から当日まで毎日通知します。":
        "A notification opens reviews at month end. Unconfirmed reviewers receive daily reminders from seven days before payday through payday.",
    "末締めの当月払いは月末（31日）を選択してください":
        "For month-end closing and same-month payment, select Month End (31).",
    "確認者を1〜3名選択してください。": "Select one to three reviewers.",
    "給与の確認者（1〜3名）": "Payroll Reviewers (1–3)",
    "給料日": "Payday",
    "締め日": "Closing Date",
    "選択した順に確認印を表示します。": "Confirmation stamps appear in the selected order.",
    "メニューの表示設定": "Menu appearance settings",
    "初回だけ説明を開き、2回目以降は折りたたみます。": "Instructions open on your first visit and stay collapsed on later visits.",
    "メニュー / 表示設定": "Menu / Appearance",
    "初めてメニューを開いたらボタン列と背景の説明を確認する": "Read the button-column and background instructions on your first menu visit.",
    "初期値は4列。必要に応じて列数や背景を変更する": "The default is four columns. Adjust the columns or background as needed.",
    "説明は「詳細」から再び開く": "Open Details to read the instructions again.",
    "初期のカード順は設定、本日の勤怠報告、本日の出勤、交通、太枠、二重枠、細枠、第2パスワードが必要なカード、通常カードです。": "The default card order is Settings, Today’s attendance reports, Today’s attendance, Traffic, thick borders, double borders, thin borders, cards requiring the secondary password, then regular cards.",
    "サブIDの表示名": "Sub-ID display names",
    "発行元の名前と、自分用の表示名を分けます。": "The issuer name and your private display name are separate.",
    "サブID管理 / 表示名": "Sub-ID management / Display name",
    "サブID管理で対象の会社を確認する": "Find the company in Sub-ID management.",
    "名前の編集から自分用の表示名を保存する": "Edit the name and save your private display name.",
    "空欄で保存すると発行元の名前に戻る": "Leave it blank and save to restore the issuer name.",
    "例は仮名です。「田中先生」などの表示名は自分だけに表示され、相手側の名前・権限・パスワードは変わりません。": "Names in examples are fictional. Private labels such as Mr. Tanaka are shown only to you and do not change the other party’s name, permissions or credentials.",
    "必要書類の役割別免除": "Required-document exemptions by role",
    "書類を作る側が、提出を免除する役割を決めます。": "The requirement author chooses which roles are exempt from submitting it.",
    "必要書類 / 設定 / 追加・編集": "Required documents / Settings / Add or edit",
    "書類の追加または編集を開く": "Open Add document or Edit document.",
    "「提出を免除する役割」で管理者・サブ管理者・一般・閲覧者を選ぶ": "Under Roles exempt from submitting this document, select Administrator, Sub-administrator, General user or Viewer.",
    "保存して、もう一度編集を開き選択状態を確認する": "Save, then reopen Edit to check the selected roles.",
    "写真・証明書と倉庫から選んだ書式の両方に設定できます。キャリアアップカードや雇用保険も同じです。未選択の役割は提出対象です。役割の免除を変更しても、保存済みの書類と社員ごとの免除履歴は残ります。": "This setting applies to photos, certificates and forms selected from the warehouse, including career-up cards and employment insurance. Unselected roles must submit the document. Changing role exemptions preserves saved documents and individual exemption history.",
    '役割別免除を設定': 'Set role exemptions',
    '提出を免除する役割': 'Roles exempt from submitting this document',
    '選択した役割はこの書類の提出が不要です。未選択の役割は提出対象です。保存済みの書類は残ります。': 'Selected roles do not need to submit this document. Other roles must submit it. Existing documents are retained.',
    '役割による提出免除': 'Submission exempted by role',
    'サブ管理者': "Sub-administrator",
    '閲覧者': 'Viewer',
    "{role}用説明書": "Manual for {role}",
    "{count}ページ構成です。画面内でも読めて、A4 PDFとしてプレビュー・印刷・共有できます。":
        "{count} pages. Read on screen or preview, print and share an A4 PDF.",
    "PDFは日本語版です。": "The PDF is in Japanese.",
    "{role}用説明書 PDFを開く": "Open {role} Manual PDF",
    "SKOパンフレット 20ページを開く": "Open the 20-page SKO Brochure",
    "画面で読む": "Read on Screen",
    "⭕ ここを押す：{button}": "⭕ Tap here: {button}",
    "サポート・補足": "Support and notes",
    "一般ユーザー": "Standard user",
    "1名": "1 reviewer",
    "2名": "2 reviewers",
    "3名まで": "Up to 3 reviewers",
    "GPS": "GPS",
    "PDF": "PDF",
    "いつでも見直す": "Review Anytime",
    "アプリ内で役割別説明書とパンフレットを確認できます。":
        "Read role-specific manuals and the brochure in the app.",
    "サイン": "Signature",
    "メール/印刷": "Email / Print",
    "会社の機能ON/OFF": "Company Feature ON / OFF",
    "会社の機能ON/OFFと本人の権限を両方満たす機能を利用します。機能をONにしても給与の閲覧権限は追加されません。":
        "A feature requires both company activation and personal permission. Turning it ON does not grant payroll access.",
    "会社の決め事は会社データ、社員の情報は社員データで管理します。本人の情報はプロフィールから扱います。":
        "Company policies belong in Company Data and employee details in Employee Data. Manage your own information through Profile.",
    "会社の給料日と個別給与設定を使用します。確認印は実際に確認した担当者だけを表示し、プレビュー・印刷・共有は同じPDFです。":
        "Uses the company payday and individual payroll settings. Stamps appear only for actual reviewers; preview, print and share use the same PDF.",
    "会社の給料日と社員ごとの給与設定を使い、明細を第2認証で保護します。":
        "Uses the company payday and employee payroll settings. Payslips are protected by secondary authentication.",
    "会社データ / 給与確認・支払日": "Company Data / Payroll Review and Payday",
    "会社データで給料日を確認": "Check Payday in Company Data",
    "会社データを開く": "Open Company Data",
    "会社共通の税率・福利厚生費率・手当を設定します。社員の給与単価は個別給与設定、現場の請求単価は管理者用現場データで扱います。":
        "Set company tax rates, welfare rates and allowances. Employee pay rates belong in Payroll Settings and site billing rates in Admin Site Data.",
    "作成": "Create",
    "作業内容と責任者サインを記録します。": "Record work details and the supervisor signature.",
    "入力": "Enter Details",
    "全員の確認状態を確認": "Check Everyone's Review Status",
    "写真が必要な場合は撮影して登録": "Take and register a photo when required",
    "出勤または退勤を押す": "Tap Clock in or Clock out",
    "出勤・退勤": "Clock in / Clock out",
    "初期は管理者1名です。月末に通知し、未確認なら給料日の1週間前から当日まで毎日通知します。取消・再確認は履歴を残し、実際の確認日時を改変しません。":
        "Initially one administrator reviews. A notice is sent at month end, with daily reminders for unconfirmed reviewers from one week before payday through payday. Cancellation and renewed review retain history and actual timestamps.",
    "同じPDFで印刷・共有": "Print and Share the Same PDF",
    "同じPDFを印刷・共有します。登録した下請け会社は出勤なしでも支払証明書をプレビューできます。":
        "Print and share the same PDF. Registered subcontractors can preview payment certificates without attendance.",
    "役割・承認担当者の指定は管理者だけが行えます。同じ会社で使用中の社員番号は登録できません。給与など金銭情報の設定・変更と、閲覧者の確認は別の権限です。会社の機能ONだけで権限は増えません。":
        "Only administrators can assign roles and approvers. Employee numbers already used in the same company cannot be registered. Editing financial information and reviewer confirmation require separate permissions. Turning a company feature ON does not grant access.",
    "必要なら写真": "Photo if Required",
    "必要な人だけが必要な情報へアクセスします。":
        "Only authorized people can access the information they need.",
    "手動の打刻と日報の確定は別です。GPS自動出勤を本人が有効にした場合は、設定条件に応じて背景でも位置情報を使います。":
        "Manual clocking and daily report finalization are separate. If you enable automatic GPS attendance, location is also used in the background under the configured conditions.",
    "手動の打刻と本人が有効にするGPS自動出勤を使い分けます。":
        "Choose manual clocking or automatic GPS attendance enabled by you.",
    "手動登録か本人が設定したGPS自動出勤を使う":
        "Use manual registration or your configured automatic GPS attendance",
    "手当の名称・金額・単位を設定": "Set Allowance Names, Amounts and Units",
    "打刻と日報の確定は別です。確定後の修正は申請内容を確認して承認します。":
        "Clocking and finalizing reports are separate. Changes after finalization require review and approval of the request.",
    "打刻時刻と日報で確定した勤務内容を確認します。有給額・通常勤務の夜間割増が未設定の場合は、管理者へ会社規定の登録を依頼してください。":
        "Check clock times and work finalized in daily reports. If paid-leave wages or regular-work night premiums are missing, ask an administrator to register company policies.",
    "承認担当者": "Approvers",
    "旧単価は登録済み設定の折りたたみ欄に保持します。有給支給額・通常勤務の夜間割増が未登録なら設定を確認し、計算完了と判断しないでください。":
        "Legacy rates remain in a collapsed saved-settings section. If paid-leave wages or regular-work night premiums are missing, review settings before treating the calculation as complete.",
    "月末から対象明細を確認": "Review Applicable Payslips from Month End",
    "月末から確認でき、未確認は給料日1週間前から毎日通知します。取消・再確認でも実際の日時を保持します。":
        "Review opens at month end. Unconfirmed reviewers receive daily notices from one week before payday. Cancellation and renewed reviews retain actual timestamps.",
    "有給支給額・通常勤務の夜間割増が未登録なら会社規定を確認します。":
        "Check company policies when paid-leave wages or regular-work night premiums are missing.",
    "本人が扱う情報はプロフィールから登録します。社員番号・所属・職種・入社日は社員データで管理します。":
        "Register your own information through Profile. Employee number, department, job and joining date are managed in Employee Data.",
    "本人の役割": "Your role",
    "本人の打刻、日報確定、管理用の勤怠確認は別です。指定された給与確認者は、閲覧できる対象の明細を確認します。":
        "Personal clocking, report finalization and management attendance review are separate. Assigned payroll reviewers check payslips they are authorized to view.",
    "権限": "Permissions",
    "権限・プライバシー": "Permissions and Privacy",
    "機能ONは給与の閲覧権限を追加する操作ではありません。本人と会社の登録情報を権限に応じて扱います。":
        "Turning a feature ON does not grant payroll viewing access. Personal and company data are handled according to permissions.",
    "現場確認": "Check Site",
    "確認者を1〜3名選ぶ": "Select 1–3 Reviewers",
    "社員番号は自動追加され、未使用の番号へ変更できます。所属・職種・入社日と役割を社員データで管理します。":
        "Employee numbers are added automatically and can be changed to unused numbers. Department, job, joining date and role are managed in Employee Data.",
    "税率・福利厚生費率を確認": "Check Tax and Welfare Rates",
    "第2認証": "Secondary Authentication",
    "給与の確認者は会社データで1〜3名を選びます。初期は管理者1名です。":
        "Select one to three payroll reviewers in Company Data. Initially one administrator reviews.",
    "給与の確認者は会社データで管理者が1〜3名選びます。給与を閲覧できる管理者・サブ管理者・閲覧者が対象です。":
        "An administrator selects one to three payroll reviewers in Company Data from administrators, sub-administrators and viewers with payroll viewing access.",
    "自分の現場を確認": "Check Your Site",
    "設定と明細の確認": "Check Settings and Payslips",
    "説明書・ヘルプ": "Manuals and Help",
    "請求書・給与明細・支払証明書は同じPDFをプレビュー・印刷・共有します。下請け会社登録後は出勤なしでも支払証明書をプレビューできます。":
        "Invoices, payslips and payment certificates use the same PDF for preview, print and share. Registered subcontractors can preview payment certificates without attendance.",
    "請求書・給与明細・支払証明書を登録データから作成します。":
        "Generate invoices, payslips and payment certificates from registered data.",
    "金銭情報の閲覧・変更を区別": "Separate Financial Viewing and Editing",
    "GPS自動出勤を有効にした場合は設定条件で背景でも位置情報を使います。本人が停止できます。":
        "Automatic GPS attendance uses background location under the configured conditions when enabled. You can turn it off.",
    "2026-10-08改訂のベータ版です。公開前に実機の操作と照合して最終改訂します。":
        "Beta edition revised 2026-10-08. The final revision will be checked against actual device operation before publication.",
    "2026-10-08改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "Beta edition revised 2026-10-08. The final revision will be checked against actual device operation before publication.",
    "2026-10-08改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "Beta edition revised 2026-10-08. Internal test results will inform the final revision of every role manual and the brochure before publication.",
    "SKO v0.2.0+3 / ベータ版 / 2026-10-08": "SKO v0.2.0+3 / Beta / 2026-10-08",
    'SKO v{version} / ベータ版 / {date}': 'SKO v{version} / Beta / {date}',
    'ベータ版 改訂 2026-10-08': 'Beta revision 2026-10-08',
    "Googleマップ一覧へ移動します。": "Opens the Google Maps list.",
    "LINE連携から取り込んだ出勤候補を確認します。":
        "Review attendance suggestions imported through the LINE integration.",
    "OFFでも登録データは残り、ONに戻して再利用できます。表示設定と担当者の操作権限は別に保護します。設定は会社共通です。管理者が変更し、サブ管理者向け表示も個別に選べます。OFFの機能へ進もうとすると利用停止の案内が表示されます。":
        "Turning a feature OFF retains its registered data; turn it ON to use it again. Display settings and each person's permissions are protected separately. Settings apply to the whole company. Administrators can change them and choose which features sub-administrators see. Opening an OFF feature displays a notice that it is unavailable.",
    "SKO連携あり・なしを問わず取引会社を登録し、会社情報の確認・編集・削除と、1日・月・平米・請負の契約金額設定を行います。":
        "Register clients with or without an SKO connection. View, edit or delete company information and configure daily, monthly, per-square-meter or fixed-price contracts.",
    "SKO連携なしの協力会社も登録し、会社情報の確認・編集・削除と契約設定を行います。支払証明書の単価は支払証明書設定で管理します。":
        "Register subcontractors without an SKO connection, manage their information and configure contracts. Payment certificate rates are managed in Payment Certificate Settings.",
    "TOPページの「初回登録」から、未送信の従業員一覧へ移動します。":
        "Open Initial Registration on the home page to see employees who have not yet received their invitation.",
    "{role}用の使い方": "Instructions for {role}",
    "「すべて / 友達 / 現場 / グループ / 協力会社」のタブがあるチャット一覧へ移動します。":
        "Opens the chat list with All / Friends / Sites / Groups / Subcontractors tabs.",
    "いま開いている画面について": "About this screen",
    "ここでは名前と電話番号だけを登録します。TestFlightや初回ログイン情報の送信は、管理者がTOPページの「初回登録」から別に行います。":
        "Register only the name and phone number here. Administrators send TestFlight and first-login details separately through Initial Registration on the home page.",
    "このヘルプ画面です。": "This is the Help screen.",
    "どこへ進む？": "Where it opens",
    "アルバム一覧へ移動します。": "Opens the album list.",
    "サイン一覧へ移動します。": "Opens the signature list.",
    "ノート一覧へ移動します。": "Opens the notes list.",
    "プロフィール画面へ移動します。": "Opens your profile.",
    "ページ名・機能名・操作名から使い方を探せます。": "Search by page, feature, or action.",
    "ボタンの場所、操作手順、サポートが出るタイミングまで説明します。A4 PDFで印刷・共有もできます。":
        "Find button locations, operating steps and when support appears. You can also print or share the instructions as an A4 PDF.",
    "会社で使う機能を選び、メニューとボタンの表示をそろえます。":
        "Choose the features your company uses and align the menus and buttons shown.",
    "会社データ画面へ移動します。": "Opens Company Data.",
    "会社共通の利用機能設定へ移動します。": "Opens the company's feature settings.",
    "会社名・電話番号・郵便番号・住所・メール・法人番号・備考を確認/編集できます。1日単価・月単価・平米単価・請負金額を設定できます。削除時は確認画面を表示し、関連契約設定も削除されます。SKO未連携の協力会社でも支払証明書の計算対象にできます。後からSKO連携する場合は同一会社であることを確認して統合します。":
        "View or edit the company name, phone, postcode, address, email, corporate number and notes. Configure daily, monthly, per-square-meter and fixed-price amounts. Deletion requires confirmation and also removes related contract settings. Partner companies without an SKO connection can still be included in payment certificate calculations. To connect them later, verify that they are the same company before merging.",
    "会社名・電話番号・郵便番号・住所・メール・法人番号・備考を確認/編集できます。削除はDB上で参照がない場合だけ完了します。現場・請求書などで使用中の場合は削除せず、使用中の理由を表示します。現場側で別の取引先へ付け替え、請求書等からも参照がなくなった後に削除できます。SKO連携中の会社は先に連携解除が必要です。":
        "View or edit the company name, phone, postcode, address, email, corporate number and notes. Deletion is completed only when the database has no references to the company. If sites or invoices still use it, the company is retained and the reason is shown. Assign another client to the sites and remove remaining references before deleting. Disconnect any SKO connection first.",
    "会社情報・振込先・給与の締め日と給料日と確認者・会社提出書類を管理します。":
        "Manage company information, bank details, payroll closing dates, paydays, reviewers and company-submitted documents.",
    "会社指定の必要書類を確認し、写真/PDFを登録します。":
        "Check the documents required by your company and upload photos or PDFs.",
    "会社機能、表示、権限、単価、通知音、フローティングヘルプ等の設定を確認します。":
        "Review company features, display settings, permissions, rates, notification sounds and floating help.",
    "会社設定と参加チャットの権限に従います":
        "Subject to company settings and the permissions of chats you have joined",
    "何かお困りですか？": "How can I help?",
    "何ができる？": "What it does",
    "作業内容、勤務時間、手当、責任者サインを記録します。":
        "Record work details, working hours, allowances and the supervisor's signature.",
    "使い方・ポイント": "How to use it",
    "使い方・説明書を開く": "Open Instructions and Manuals",
    "例：給与明細、日報、現場、承認": "Example: payslip, daily report, site, approval",
    "個人用のホーム外観設定画面へ移動します。": "Opens your personal home appearance settings.",
    "個別給与設定画面へ移動します。日給/時給を選び、基準単価から各単価を自動計算できます。":
        "Opens Payroll Settings. Choose daily or hourly pay and calculate category rates from the base rate.",
    "先に「従業員登録」で名前と携帯電話番号を登録します。その後「初回登録」で未送信の従業員を選び、TestFlight URLと本人専用の初回ログインQR/初期ログイン情報を送ります。送信済みの人は一覧で判別できます。":
        "First register the employee's name and mobile number in Employee Registration. Then select employees who have not yet received an invitation in Initial Registration and send the TestFlight URL and their personal first-login QR code or initial login details. The list identifies employees who have already received an invitation.",
    "全社員が閲覧・当日選択、管理者/サブ管理者が登録・編集":
        "All employees can view and select today's entries; administrators and sub-administrators can register and edit",
    "出勤表の週間画面へ移動します。月間・A4プレビューも開けます。":
        "Opens the weekly attendance sheet. Monthly views and an A4 preview are also available.",
    "初回登録": "Initial Registration",
    "利用できる人": "Who can use it",
    "利用できる設定だけが表示されます。フローティングヘルプをONにすると、画面上の「？」からいつでも使い方を確認できます。通知音はアプリ全体とグループ単位で分けて設定できます。":
        "Only settings available to you are shown. Enable Floating Help to open instructions at any time using the question-mark button. Notification sounds can be configured for the app and for individual groups.",
    "利用権限：{access}": "Access: {access}",
    "協力会社から受信した社員・資格・必要書類・会社提出書類を会社別に確認します。":
        "View employee information, qualifications, required documents and company documents received from subcontractors, grouped by company.",
    "協力会社ごとの日給/時給、自動計算式、手当、福利厚生費、消費税を設定します。":
        "Configure each subcontractor's daily or hourly rates, calculation formulas, allowances, welfare costs and consumption tax.",
    "協力会社への工事代金を、出勤実績と支払設定から自動計算して確認・印刷・共有します。":
        "Calculate subcontractor construction payments from attendance and payment settings, then review, print or share them.",
    "協力会社を選び、日給/時給を基準に残業・早出・夜勤・休日系を自動計算し、保存前にプレビューできます。":
        "Select a subcontractor, calculate overtime, early-work, night-work and holiday rates from daily or hourly pay, and preview before saving.",
    "協力会社一覧へ移動し、会社名タップで詳細を確認できます。詳細画面から会社情報の編集、削除、契約設定、SKO連携候補の統合確認を行えます。":
        "Opens the subcontractor list. Tap a company name to view details, edit or delete information, configure contracts or review a possible SKO connection merge.",
    "協力会社一覧・受信データ画面へ移動します。": "Opens subcontractors and received data.",
    "友達の氏名をタップすると個別トークを開始できます。グループでは友達招待、承認/拒否、メンバー確認、脱退、メンバー追放ができます。グループを右スワイプするとピン留め・通知音、左スワイプすると非表示・削除を選べます。現場タブには利用権限のある現場チャットが表示されます。個別トークやグループトークを開いた後でも、上部のタブを押すとそのタブの一覧へ戻れます。":
        "Tap a friend's name to start a direct chat. Groups support invitations, acceptance or rejection, member lists, leaving and member removal. Swipe a group right for pinning or notification sounds, or left to hide or delete it. The Sites tab shows site chats you are permitted to access. After opening a direct or group chat, tap a tab at the top to return to that tab's list.",
    'グループ設定': 'Group Settings',
    '写真を変更': 'Change Photo',
    '保存できませんでした。写真を保持して再試行できます。':
        'Could not save. Your selected photo is kept so you can retry.',
    '写真は5MB以下で選択してください。': 'Choose a photo of 5 MB or less.',
    'JPEGまたはPNGの写真を選択してください。': 'Choose a JPEG or PNG photo.',
    "一覧は名前の下に最新メッセージを2行まで表示し、更新日時を右上に表示します。未読は各トークとタブの赤い数字で確認でき、表示したメッセージは既読になります。グループ作成時に写真を選べます。参加中の作成者または既存の管理権限がある利用者は「グループ設定」の「写真を変更」から変更できます。写真未設定では標準アイコンを表示します。写真の保存が失敗した場合は再試行できます。友達の氏名をタップすると個別トークを開始できます。グループでは友達招待、承認/拒否、メンバー確認、脱退、メンバー追放ができます。グループを右スワイプするとピン留め・通知音、左スワイプすると非表示・削除を選べます。現場タブには利用権限のある現場チャットが表示されます。個別トークやグループトークを開いた後でも、上部のタブを押すとそのタブの一覧へ戻れます。":
        "Names appear above a two-line latest-message preview, with the update time at the upper right. Red number badges show unread messages for conversations and tabs, and messages become read when displayed. Choose a photo when creating a group. Participants who created the group or hold existing management permission can change it in Group Settings. Groups without a photo use the standard icon. Retry if saving the photo fails. Tap a friend's name to start a direct chat. Groups support invitations, acceptance or rejection, member lists, leaving and member removal. Swipe a group right for pinning or notification sounds, or left to hide or delete it. The Sites tab shows site chats you are permitted to access. After opening a direct or group chat, tap a tab at the top to return to that tab's list.",
    "一覧は名前の下に最新メッセージを2行まで表示し、更新日時を右上に表示します。未読は各トークとタブの赤い数字で確認でき、表示したメッセージは既読になります。グループ作成時に写真を選べます。参加中の作成者または既存の管理権限がある利用者は「グループ設定」の「写真を変更」から変更できます。写真未設定では標準アイコンを表示します。写真の保存が失敗した場合は再試行できます。友達の氏名をタップすると個別トークを開始できます。グループでは友達招待、承認/拒否、メンバー確認、脱退、メンバー追放ができます。グループを右スワイプするとピン留め・通知音、左スワイプすると非表示・削除を選べます。現場タブには利用権限のある現場チャットが表示されます。個別トークやグループトークを開いた後でも、上部のタブを押すとそのタブの一覧へ戻れます。通常グループを先に作成した後でも、トーク機能（︙）またはグループ設定の「LINEトークを追加」から連携できます。グループ名・写真・メンバーはそのままです。":
        "Names appear above a two-line latest-message preview, with the update time at the upper right. Red number badges show unread messages for conversations and tabs, and messages become read when displayed. Choose a photo when creating a group. Participants who created the group or hold existing management permission can change it in Group Settings. Groups without a photo use the standard icon. Retry if saving the photo fails. Tap a friend's name to start a direct chat. Groups support invitations, acceptance or rejection, member lists, leaving and member removal. Swipe a group right for pinning or notification sounds, or left to hide or delete it. The Sites tab shows site chats you are permitted to access. After opening a direct or group chat, tap a tab at the top to return to that tab's list. After creating an ordinary group, add LINE from Talk functions (︙) or Group settings. The existing group keeps its name, photo and members.",
    "一覧は名前の下に最新メッセージを2行まで表示し、更新日時を右上に表示します。未読は各トークとタブの赤い数字で確認でき、表示したメッセージは既読になります。グループ作成時に写真を選べます。参加中の作成者または既存の管理権限がある利用者は「グループ設定」の「写真を変更」から変更できます。写真未設定では標準アイコンを表示します。写真の保存が失敗した場合は再試行できます。友達の氏名をタップすると個別トークを開始できます。グループでは友達招待、承認/拒否、メンバー確認、脱退、メンバー追放ができます。グループを右スワイプするとピン留め・通知音、左スワイプすると非表示・削除を選べます。個別トークも右スワイプでピン留め・通知音を設定できます。個別トークを左スワイプして削除を確認すると、自分のこの端末の一覧から外します。相手の一覧・友達関係・メッセージは削除せず、友達から再開すると一覧へ戻ります。これらの一覧設定はログイン利用者ごとに保存します。ホームでチャットをOFFにしても保存済みの会話や設定は削除しません。現場タブには利用権限のある現場チャットが表示されます。個別トークやグループトークを開いた後でも、上部のタブを押すとそのタブの一覧へ戻れます。通常グループを先に作成した後でも、トーク機能（︙）またはグループ設定の「LINEトークを追加」から連携できます。グループ名・写真・メンバーはそのままです。本文は古い投稿が上、新しい投稿が下です。一覧には一番新しいメッセージを表示し、送受信のあったグループだけ更新します。":
        "Names appear above a two-line latest-message preview, with the update time at the upper right. Red number badges show unread messages for conversations and tabs, and messages become read when displayed. Choose a photo when creating a group. Participants who created the group or hold existing management permission can change it in Group Settings. Groups without a photo use the standard icon. Retry if saving the photo fails. Tap a friend's name to start a direct chat. Groups support invitations, acceptance or rejection, member lists, leaving and member removal. Swipe a group right for pinning or notification sounds, or left to hide or delete it. The Sites tab shows site chats you are permitted to access. After opening a direct or group chat, tap a tab at the top to return to that tab's list. After creating an ordinary group, add LINE from Talk functions (︙) or Group settings. The existing group keeps its name, photo and members. Messages run from older at the top to newer at the bottom. Lists show the latest message and refresh only the group with a sent or received event. Direct chats also support right-swipe pinning and notification sound settings. Confirming a left-swipe removal hides only this account's conversation on this device. It does not delete messages, friendship or the other person's list. Reopen the same chat from Friends to restore it. Turning off the Home chat entry retains conversations and local settings.",
    "取引会社一覧へ移動し、会社名タップで詳細を確認できます。詳細画面から会社情報の編集、削除、契約設定、SKO連携候補の統合確認を行えます。":
        "Opens the client list. Tap a company name to view details, edit or delete information, configure contracts or review a possible SKO connection merge.",
    "従業員の名前と携帯電話番号を先に登録します。":
        "Register the employee's name and mobile number first.",
    "従業員の本人情報登録を確認して本登録を承認・拒否します。":
        "Review an employee's personal information and approve or reject their full registration.",
    "従業員登録済みの人へ、TestFlightと本人専用の初回ログイン情報を送ります。":
        "Send TestFlight and personal first-login details to employees who have already been registered.",
    "従業員登録画面へ移動します。": "Opens Employee Registration.",
    "必要書類一覧へ移動します。": "Opens the required-document list.",
    "承認待ち一覧へ移動します。": "Opens pending approvals.",
    "支払証明書一覧から会社・月を選ぶとA4縦の帳票プレビューを開きます。":
        "Select a company and month in Payment Certificates to open an A4 portrait preview.",
    "支払証明書設定の日給/時給、残業・早出・夜勤・休日系の計算式、名称自由の手当、福利厚生費率、消費税率を使って自動計算します。登録済みの協力会社は出勤がなくても当月の空欄プレビューを開けます。プレビューだけでは出勤・支払記録は保存しません。設定プレビューと本帳票は同じPDF生成ロジックです。":
        "Calculations use the registered daily or hourly rate, overtime, early-work, night-work and holiday formulas, named allowances, welfare rate and consumption-tax rate. Registered partner companies can open a blank preview for the current month even without attendance. Previewing alone does not save attendance or payment records. Settings previews and actual certificates use the same PDF generation logic.",
    "日報に保存済みの責任者・代表者・監督者サインを確認し、接続済み親会社へ送信します。":
        "Review supervisor, representative and superintendent signatures saved in daily reports and send them to the connected parent company.",
    "日報修正等の承認申請を確認して承認・却下します。":
        "Review requests such as daily-report corrections and approve or reject them.",
    "日報入力・確認画面へ移動します。": "Opens daily-report entry and review.",
    "本人のみ。ほかの利用者には影響しません": "Only you; other users are not affected",
    "本人・管理者・サブ管理者・書類閲覧権限":
        "The employee, administrators, sub-administrators and users with document-viewing permission",
    "本人・管理者・サブ管理者・資格閲覧権限":
        "The employee, administrators, sub-administrators and users with qualification-viewing permission",
    "本人・給与明細閲覧権限": "The employee and users with payslip-viewing permission",
    "本日のLINE出勤候補画面へ移動します。": "Opens today's LINE attendance suggestions.",
    "本登録承認待ち一覧へ移動します。": "Opens pending full-registration approvals.",
    "業務メモと添付ファイルをチャット単位で管理します。":
        "Manage work notes and attachments for each chat.",
    "業務写真をアルバムとしてまとめて確認します。": "View work photos organized into albums.",
    "残業=基準時給×1.25、早出=基準時給×1.25、夜勤=日額換算×1.5、休日出勤=日額換算×1.35、休日夜勤=日額換算×1.6を初期式とし、倍率・1日時間を変更保存できます。日給の場合は日額÷1日時間から時給換算、時給の場合は同じ倍率体系を直接適用します。単価欄へ1円以上を直接入力すると自動値より優先し、0円は自動計算です。追加支給/控除は名称変更・追加・削除でき、0円は給与明細に非表示です。給料日・締め日・確認者は会社データの共通設定を参照します。月給では月固定給と計算用の日額基準を分けて登録します。登録済みの手動単価を確認し、保存後に再計算された給与明細を確認してください。既存の家族手当月額と追加支給の家族手当は別項目として合算されます。":
        "Initial formulas are base hourly rate × 1.25 for overtime and early work, daily equivalent × 1.5 for night work, × 1.35 for holiday work and × 1.6 for holiday night work. Save changes to multipliers and hours per day. Daily pay is divided by hours per day to obtain an hourly rate; hourly pay uses the same multipliers directly. Entering a rate of at least 1 yen overrides the automatic value; zero means automatic calculation. Additional earnings and deductions can be renamed, added or removed; zero amounts are hidden on payslips. Payday, closing date and reviewers come from company-wide settings in Company Data. For monthly pay, register the fixed monthly salary and the daily calculation base separately. Check saved manual rates and the recalculated payslip after saving. The existing monthly family allowance and an additional earning named Family Allowance are separate items and are added together.",
    "残業・早出・夜勤・夜勤残業・休日出勤・休日残業・休日夜勤・休日夜勤残業を、日給または時給と保存した倍率から自動計算します。各単価は0円なら自動、1円以上なら直接入力を優先します。請求書用の月額・平米・請負・手当・福利厚生費率も既存どおり利用できます。":
        "Calculate overtime, early work, night work, night overtime, holiday work, holiday overtime, holiday night work and holiday night overtime from daily or hourly pay and saved multipliers. Zero means automatic calculation; direct amounts of at least 1 yen take priority. Existing monthly, per-square-meter, fixed-price, allowance and welfare-rate settings for invoicing remain available.",
    "現在利用できる各ボタンの説明と役割別説明書を確認します。":
        "View explanations for available buttons and manuals for your role.",
    "現場・友達・グループ・協力会社との連絡、写真、ファイルを扱います。":
        "Communicate with sites, friends, groups and subcontractors using messages, photos and files.",
    "現場・取引会社・下請け会社・社員の最新打刻位置をGoogleマップで確認します。":
        "View the latest recorded clock-in locations of sites, clients, subcontractors and employees on Google Maps.",
    "現場名・取引先・状態・正式名称・担当者・責任者・責任者電話番号・住所・最寄り駅・開始日・終了日・備考を登録します。":
        "Register the site name, client, status, official name, contact person, supervisor, supervisor's phone number, address, nearest station, start and end dates and notes.",
    "現場登録を許可された利用者": "Users permitted to register sites",
    "現場登録画面へ移動します。登録済み現場の詳細でも同じ項目を確認でき、編集では登録済み取引会社から取引先を付け替えられます。登録者は履歴として詳細表示のみです。":
        "Opens Site Registration. The same fields are available in saved site details. When editing, select another registered client company. The original creator is shown only as history in the detail view.",
    "現場詳細はスマホ1画面で確認しやすいコンパクトな2列配置です。未登録・空欄の項目は表示しません。登録者は履歴情報として表示しますが編集対象にはしません。現場写真と共有/編集操作も同じ詳細画面内にまとめています。":
        "Site details use a compact two-column layout designed for one phone screen. Empty or unregistered fields are hidden. The creator is shown as historical information and cannot be edited. Site photos and sharing or editing actions appear on the same detail screen.",
    "画面右側の「？」は長押しして好きな位置へ移動できます。タップすると現在画面の説明が最初に出ます。検索欄には「出勤」「日報」「チャット」「給与」「現場」などの機能名を入力して使い方を探せます。":
        "Long-press the question-mark button on the right to move it. Tap it to show help for the current screen first. Search by feature names such as attendance, daily report, chat, payroll or site.",
    "社員ごとの日給/時給、残業・早出・夜勤・休日系の計算式、追加支給、追加控除を設定します。":
        "Configure each employee's daily or hourly rates, overtime, early-work, night-work and holiday formulas, additional earnings and deductions.",
    "社員一覧へ移動します。": "Opens the employee list.",
    "社員番号は会社ごとに自動採番し、任意の番号にも変更できます。同じ会社で使用済みの番号は登録できません。所属・職種・入社日は社員データに保存し、本人プロフィールも同じ情報を参照します。登録済みの社員個人情報を変更する場合は承認申請になります。社員個人情報の承認者は管理者が1〜3名で登録でき、申請時に必要な承認人数は登録済み承認者数です。1名登録なら1名、2名登録なら2名、3名登録なら3名の承認で反映されます。申請者本人は自分の申請を承認できません。氏名と会社内の社員番号を確認してください。社員番号は同じ会社内で重複できません。社員データの登録情報を給与明細にも使用します。":
        "Employee numbers are assigned automatically within each company and can be changed to a custom number. A number already used in that company cannot be registered again. Department, occupation and joining date are saved in employee data and also used by the personal profile. Changes to saved personal information require an approval request. Administrators can assign 1–3 personal-information approvers; the required approvals are determined by the assigned approver count when the request is made. One assigned approver requires one approval, two require two and three require three. Applicants cannot approve their own requests. Check the name and company employee number. Employee numbers must be unique within the company. Saved employee information is also used on payslips.",
    "第2認証後、管理現場画面へ移動します。給与用/請求用それぞれで日給/時給、自動計算式、直接入力を設定できます。":
        "After secondary authentication, opens Site Management. Configure separate daily or hourly rates, automatic formulas and manual amounts for payroll and invoicing.",
    "第2認証後、給与明細一覧へ移動します。":
        "After secondary authentication, opens the payslip list.",
    "第2認証後、請求書画面へ移動します。月末の承認通知から対象請求書を直接開けます。":
        "After secondary authentication, opens Invoices. Month-end approval notifications can open the relevant invoice directly.",
    "管理者・サブ管理者・支払証明書閲覧権限":
        "Administrators, sub-administrators and users with payment-certificate viewing permission",
    "管理者・サブ管理者・社員閲覧権限":
        "Administrators, sub-administrators and users with employee-viewing permission",
    "管理者・勤怠管理権限":
        "Administrators and users with attendance-management permission",
    "管理者・承認担当者": "Administrators and assigned approvers",
    "管理者・現場データ閲覧権限":
        "Administrators and users with site-data viewing permission",
    "管理者・給与閲覧/編集権限":
        "Administrators and users with payroll viewing or editing permission",
    "管理者・請求書閲覧権限・設定済み承認者":
        "Administrators, users with invoice-viewing permission and assigned approvers",
    "給与の加算・控除項目を社員別・期間別に登録、修正、取消します。":
        "Register, edit or cancel payroll additions and deductions for each employee and period.",
    "給与明細は採用済みA4縦・青基調の帳票で表示します。勤務実績は出勤・欠勤・有給・休日出勤・残業・早出・深夜・休日残業・休日深夜・休日深夜残業を表示し、0実績は薄色にします。支給と控除は名称付きで分け、0円項目は非表示、「その他支給」「その他控除」へまとめません。月給・日給・時給で同じ帳票を使い、項目数に応じて行高をA4内で調整します。右上の支払日は会社データの給料日・支払月から表示し、保存済みの明示支払日は保持します。会社が選んだ1〜3名の確認者について、実際に確認した人だけ確認印を表示します。確認は月末から行え、未確認者へ給料日の7日前から当日まで通知します。プレビューは2本指で拡大縮小、拡大後はドラッグ移動できます。勤務実績・個別給与設定・給与調整の登録内容を反映します。プレビュー・印刷・保存・共有は同一PDFを使用します。確認印の実際の確認日時は履歴として保持します。有給支給額・通常勤務の夜間割増・月給の追加単価について警告が出た場合は、会社の条件を確認してから確定してください。":
        "Payslips use the adopted A4 portrait design with blue styling. Attendance shows workdays, absences, paid leave, holiday work, overtime, early work, late-night hours, holiday overtime, holiday late-night hours and holiday late-night overtime; zero figures use a lighter color. Earnings and deductions have named rows; zero amounts are hidden and items are not combined under Other Earnings or Other Deductions. Monthly, daily and hourly pay use the same report, with row heights adjusted to fit the items within A4. The payment date at the top right uses the company's payday and payment month, while saved explicit dates are retained. Only reviewers who have actually confirmed receive a confirmation stamp, from the 1–3 reviewers selected by the company. Confirmation opens at month end. Unconfirmed reviewers are notified daily from seven days before payday through payday. Pinch to zoom the preview and drag to move after zooming. Saved attendance, individual payroll settings and payroll adjustments are reflected. Previewing, printing, saving and sharing use the same PDF. Actual confirmation timestamps are retained in history. If warnings concern paid-leave pay, premiums for night hours within regular work or additional monthly-pay rates, check the company's conditions before finalizing.",
    "給与計算用と請求書用の単価・計算式・手当を現場ごとに登録します。":
        "Register separate payroll and invoice rates, formulas and allowances for each site.",
    "給与調整一覧へ移動します。": "Opens payroll adjustments.",
    "締め日は末日、給料日は支払月と日付を会社共通で設定します。確認者を1〜3名選びます。個別の給与単価は個別給与設定で管理します。":
        "The closing date is month end. Payment month and payday are configured company-wide. Select 1–3 reviewers. Individual pay rates are managed in Payroll Settings.",
    "自分のホーム壁紙と、ボタン・カード・ヘッダー・フッターの透明度を調整します。":
        "Adjust your home wallpaper and the transparency of buttons, cards, headers and footers.",
    "自分の氏名、電話番号、写真、会社SKO ID等を確認します。":
        "Check your name, phone number, photo, company SKO ID and other profile information.",
    "自分の給与明細を月別に確認し、採用済みA4縦帳票でプレビュー・印刷・共有を行います。":
        "View your payslips by month and preview, print or share the adopted A4 portrait report.",
    "自社社員の基本情報、資格、必要書類を確認・管理します。社員ごとのカードにある「詳細を見る」で開き、「電話する」は別のボタンです。":
        "View and manage your company's employee information, qualifications and required documents. Employee cards have a View details button and a separate Call button.",
    "表示項目は役割と付与権限で変わります":
        "Visible items depend on your role and assigned permissions",
    "計算式の倍率・1日時間は変更保存できます。各単価は0円なら自動計算、1円以上の直接入力を優先します。手当は名称と金額を自由に追加/削除できます。福利厚生費率と消費税率も設定し、保存後に自動下書きを再計算します。":
        "Save changes to formula multipliers and hours per day. Zero rates use automatic calculation, while direct rates of at least 1 yen take priority. Add or remove allowances with custom names and amounts. Configure welfare and consumption-tax rates; saving recalculates automatic drafts.",
    "設定画面へ移動します。": "Opens Settings.",
    "該当する説明がありません": "No matching help topics.",
    "請求内容を確認・作成し、拡大縮小できるPDFプレビュー、印刷、共有、承認を行います。":
        "Review or create invoices, zoom PDF previews, print, share and approve them.",
    "請求書は預け済みの「御請求書」テンプレートを基準にA4縦で表示します。明細は「作業所名 / 工事内容 / 数量 / 単価 / 請求金額」で、出勤実績がある現場ごとに正式名称を表示します。請求書用の残業単価・早出単価は管理現場で個別に登録し、給与計算用単価とは分けて管理します。手当は出勤データに登録された実際の手当名を「（手当名）」として表示し、管理現場の同名手当単価を使います。明細は35行を基本とし、外側に印刷余白を確保します。確認印は氏名を表示せず印影のみ表示し、会社角印は登録会社名から採用済み角印案Aで自動生成します。承認者は1〜3名を設定でき、1名でも承認を完了できます。プレビュー下部の「承認履歴・印影設定」で自分の承認を取り消して再承認し、印影の日付を手動指定または会社設定に戻せます。会社設定の日付は締め日・実際の承認日・日付なしから選び、実際の承認日時と履歴は変更しません。請求書の確認・承認印の名字は、承認待ちの本人が「承認印に表示する名字」で明示入力します。新しい承認時に名字を固定し、名字のみの円印を表示します。氏名・承認日時・役割と過去の承認印は変更しません。未設定・未導入の印影は従来表示を保持し、姓名を推測分割しません。設定が利用できるまで待つ必要があります。請求金額枠と確認印枠は隣り合う独立した枠とし、請求金額枠は請求先名の直下へ配置します。下部の「お支払約定日」と「金額」は同じ横幅で表示します。プレビュー・PDF・印刷・共有は同じ帳票生成を使います。プレビューは2本指で拡大縮小、拡大後はドラッグ移動できます。":
        "Invoices use the supplied adopted Invoice template in A4 portrait format. Detail columns are Site / Work Description / Quantity / Rate / Amount, with the official name shown for each site with attendance. Invoice overtime and early-work rates are registered separately in Site Management from payroll rates. Allowances use the actual allowance names saved with attendance, shown in parentheses, and the matching site allowance rates. The base layout has 35 detail rows with outer print margins. Confirmation areas show stamps without a separate name label. The company seal is generated dynamically from the registered company name in the adopted seal design. Assign 1–3 approvers; one approver can complete approval. Approval History and Stamp Settings below the preview let you cancel and reapprove your own approval, specify a display date manually or return to the company policy. Company date options are closing date, actual approval date or no date; actual approval timestamps and history remain unchanged. The amount and confirmation-stamp boxes are adjacent independent boxes, with the amount directly below the client name. Payment Due Date and Amount at the bottom have equal widths. Preview, PDF, printing and sharing use the same report generator. Pinch to zoom and drag the zoomed preview. Pending approvers explicitly enter the surname shown on their own invoice seal. A new approval fixes the surname in a snapshot and renders a surname-only circle. Full names, actual timestamps, roles and previous seals remain unchanged. Unconfigured or unavailable seals retain their existing display; names are never guessed or split. Surname configuration requires server readiness.",
    "資格一覧へ移動します。": "Opens the qualification list.",
    "資格情報、資格証表裏、有効期限を確認・登録します。":
        "View or register qualifications, the front and back of certificates and expiration dates.",
    "車両・ルート一覧へ移動します。": "Opens vehicles and routes.",
    "車両番号・走行距離・車両書類と、複数地点の業務ルートを確認します。当日の勤務報告では車両とルートを選択できます。":
        "View vehicle numbers, mileage, vehicle documents and work routes with multiple stops. Select a vehicle and route in today's attendance report.",
    "週間・月間の勤務実績、残業、早出、夜間、手当を確認します。":
        "Review weekly or monthly attendance, overtime, early work, night hours and allowances.",
    "週間表示は開いた時に本日を含む週を表示し、今日の勤務日は枠で確認できます。週/月を切り替え、月間集計では出勤日数・残業・早出・夜間・回数制手当を確認できます。日付・勤務修正・有給画面から戻った後も下部ナビを再表示します。勤務修正が承認された日は有給との重複を解消し、給与明細・請求書の自動計算にも反映します。同じ日の複数現場は勤務量を合算して確認してください。勤務区分と承認済み有給を確認し、重複を避けます。給与条件の警告がある場合は個別給与設定と会社の支給条件を確認してください。":
        "The weekly view opens to the week containing today, with today's work date outlined. Switch between weekly and monthly views; monthly totals show workdays, overtime, early work, night hours and per-occurrence allowances. Bottom navigation returns after leaving date, attendance-correction or paid-leave screens. Approved attendance corrections resolve overlapping paid leave and feed automatic payroll and invoice calculations. For multiple sites on one date, review the combined work quantity. Check work categories and approved paid leave to avoid overlap. If payroll-condition warnings appear, check individual payroll settings and the company's payment conditions.",
    "会社と管理者の初回登録を順番に進めます。":
        "Complete the company and administrator setup in order.",
    "会社データ / 給与の締め日・給料日・確認者":
        "Company Data / Payroll Closing Date, Payday and Reviewers",
    "個人情報と会社情報を登録": "Register Personal and Company Information",
    "個人情報・会社情報": "Personal and Company Information",
    "初回登録から本人専用のログイン情報を案内":
        "Send Personal Login Information through Initial Registration",
    "初回設定": "Initial Setup",
    "初回設定の6項目を確認します。給料日・締め日・確認者は会社データ、社員の給与単価は個別給与設定で管理します。":
        "Review the six initial setup items. Manage payday, closing date and reviewers in Company Data, and employee pay rates in Payroll Settings.",
    "従業員の名前と電話番号を登録": "Register Employee Names and Phone Numbers",
    "従業員登録QRでログイン": "Sign In with Employee Registration QR",
    "提出書類を登録し資格を設定": "Register Documents and Qualifications",
    "提出書類・資格設定": "Documents and Qualification Settings",
    "新しい会社では、個人情報・会社情報・提出書類・資格設定・従業員登録・初回登録の順で案内されます。":
        "New companies are guided through personal information, company information, documents, qualifications, employee registration and initial registration in that order.",
    "未提出などの対応事項はホームの「要対応」で確認します。登録を完了すると対応状態が更新されます。":
        "Check missing submissions and other pending items in Action Required on Home. Their status updates when registration is completed.",
    "現場 / 管理現場": "Sites / Admin Sites",
    "管理者用現場データは第2認証対象です。閲覧・変更できる範囲は会社から付与された現場データの権限に従います。":
        "Admin Site Data requires secondary authentication. Your viewing and editing access follows the site-data permissions granted by your company.",
    "請求書・管理現場は会社から付与された権限を確認":
        "Check Company-Granted Access to Invoices and Admin Sites",
    'ホーム': 'Home',
    '出勤表': 'Attendance',
    '現場': 'Sites',
    '現場データ': 'Site Data',
    '管理者用現場データ': 'Admin Site Data',
    '現場マップ': 'Site Map',
    '管理者用現場マップ': 'Admin Site Map',
    '現場登録': 'Add Site',
    'チャット': 'Chat',
    'メニュー': 'Menu',
    '設定': 'Settings',
    'ビルド番号': 'Build number',
    '取得できませんでした': "Could not load",
    '取得中…': 'Loading…',
    '車両・ルート': 'Vehicles / Routes',
    '従業員登録': 'Add Employee',
    '本登録承認': 'Registration Approval',
    '個別給与設定': "Individual payroll settings",
    '資格': 'Qualifications',
    '必要書類': 'Required Documents',
    'ノート': 'Notes',
    'アルバム': 'Albums',
    '承認待ち': "Pending approval",
    '本日のLINE出勤候補': "Today's LINE Attendance",
    '協力会社': "Subcontractor",
    '請求書': 'Invoices',
    '管理現場': 'Admin Sites',
    'サイン一覧': 'Signatures',
    'ヘルプ': 'Help',
    'ホーム表示・並び順・権限': 'Home Display / Order / Access',
    '利用権限': 'Access',
    '1列': '1 column',
    '2列': '2 columns',
    '3列': '3 columns',
    '4列': '4 columns',
    '管理者・サブ管理者・一般・閲覧権限':
        "Administrator / Sub-administrator / Standard user / Viewer",
    '管理者・サブ管理者（勤怠権限）': "Administrator / Sub-administrator (attendance access)",
    '管理者・サブ管理者・閲覧権限': "Administrator / Sub-administrator / Viewer",
    '管理者・サブ管理者': "Administrator / Sub-administrator",
    '管理者・サブ管理者（承認権限）': "Administrator / Sub-administrator (approval access)",
    '本人・閲覧権限': "You / Viewer",
    '管理者・給与編集権限': "Administrator / Payroll edit access",
    '管理者・給与閲覧権限': "Administrator / Payroll view access",
    '管理者': "Administrator",
    '管理者・請求書閲覧権限': "Administrator / Invoice view access",
    '管理者・現場閲覧権限': "Administrator / Site view access",
    '一般・閲覧権限': "Standard user / Viewer",
    '本人のみ': "Only you",
    '表示中の権限に合わせて案内': 'Help for your current access',
    'この機能は管理者のみ利用できます': 'This feature is available to administrators only.',
    '社員情報は管理者・サブ管理者のみ利用できます':
        "Employee information is available only to Administrators and Sub-administrators.",
    '再読み込み': 'Reload',
    '要対応': 'Action Required',
    '本日の勤務報告': "Today's Work Report",
    '未対応': 'Pending',
    '選択中の出勤方法': "Selected clock-in method",
    'GPS自動出勤': "Automatic GPS clock-in",
    '選択中の現場': 'Selected Site',
    '選択中の車両': 'Selected Vehicle',
    '選択中のルート': 'Selected Route',
    '現場の選択（1現場／複数現場）': 'Select Site (Single / Multiple)',
    '出勤方法と車両を選択': "Choose clock-in method and vehicle",
    '出勤状況を確認': 'View Attendance Status',
    '本日の出勤': "Today's Attendance",
    '出勤': "Clock in",
    '退勤': "Clock out",
    '退勤する勤務': 'Shift to clock out',
    '退勤対象の勤務を確認してください': 'Check the shift you are clocking out from',
    '勤務日・現場・ルートの変更は勤怠管理から修正してください':
        'Change the work date, site or route through attendance management',
    '社員': "Employee",
    '社員登録': 'Add Employee',
    '給与明細': 'Payslips',
    '給与調整': "Payroll adjustments",
    '日報': 'Daily Report',
    '作業日報': 'Daily Work Report',
    '報告者サイン': 'Reporter Signature',
    '責任者サイン': "Supervisor signature",
    '現場名': 'Site',
    '作業内容': 'Work Details',
    '作業者名': 'Workers',
    '未登録': "Not registered",
    '（記載なし）': '(No entry)',
    '出勤時の写真・位置情報はSKOアプリ内の日報から確認できます。':
        'Clock-in photos and location can be viewed in the SKO daily report.',
    '集計なし': 'No Summary',
    '日付': 'Date',
    '車両': 'Vehicle',
    'ルート': 'Route',
    '走行': 'Distance',
    '報告者サイン済み': 'Reporter Signed',
    '責任者サイン済み': 'Supervisor Signed',
    '登録': 'Save',
    '追加': 'Add',
    '編集・修正を申請': 'Request Edit / Correction',
    '残業・早出・手当はここで入力': 'Enter overtime, early-start work and allowances here',
    '名前をタップして入力': 'Tap a name to enter details.',
    '追加なしは0・手当なしのまま、確認して③へ':
        'No extras? Leave 0 and no allowances, check the details, then go to ③.',
    'メンバー別 残業・早出・手当': "Overtime, early-start work and allowances by member",
    '退勤時の走行距離': 'Odometer at Clock-out',
    'メーターを撮影して読取': 'Scan Odometer with Camera',
    '手当名': 'Allowance Name',
    '手当金額（円）': 'Allowance Amount (JPY)',
    '朝の出勤メンバー': "Morning clock-in members",
    'この日の出勤メンバーがまだありません': "No clock-in members for this date yet",
    '日付を変更': 'Change Date',
    '出勤確認写真一覧': 'Attendance Photos',
    '月の日報一覧': 'Monthly daily reports',
    '写真ページを印刷できませんでした': 'Could not print the photo pages',
    '写真ページのみ印刷': 'Print photo pages only',
    '写真の記録がありません': 'No photo records',
    '読込中...': 'Loading...',
    '位置を地図で確認': 'View Location on Map',
    '日報 A4プレビュー': 'Daily Report A4 Preview',
    '日報機能を利用できません。': 'Daily Reports are unavailable.',
    'メーター読取結果': 'Odometer Scan Result',
    '走行距離': 'Distance',
    '再撮影': 'Retake',
    'この数値を登録': "Save this reading",
    '日報を登録しました': 'Daily report saved',
    '撮影日時未取得（表示時刻は途中現場の記録時刻）':
        "Photo capture time unavailable (showing the intermediate site record time)",
    '写真を送信できませんでした。撮り直すか、送信失敗を記録してください。':
        'The photo upload was unsuccessful. Retake or record the upload failure.',
    'GPSを取得できませんでした。撮り直すか、取得失敗を記録してください。':
        'GPS was not acquired. Retake or record the failed state.',
    '写真を取得できませんでした。撮り直すか、未取得の状態を記録してください。':
        'The photo was not acquired. Retake it or record the missing state.',
    '出勤→現場→現場→退勤の行程です。会社出勤後の移動か直行直帰かを選び、実際に到着した現場を撮影します。':
        'Follow the clock-in, site stops and clock-out journey. Choose company departure or direct travel, then capture the stop where you actually arrived.',
    '保留中の対象・写真・取得状態は固定されています。新しい記録を作らず同じUUIDを照会します。':
        'The pending destination, photo and capture states are fixed. The same UUID is checked without creating another record.',
    '途中現場の記録は利用できません。機能設定または対象勤務を確認してください。':
        'Route stop capture is unavailable. Check the feature setting and selected shift.',
    '到着した現場（登録済みルート）': 'Arrived stop in the registered route',
    '同じ途中現場記録で再確認': 'Retry the same route stop record',
    'この現場を撮影して記録': 'Capture and record this route stop',
    '保留中の途中現場記録を再確認': 'Review pending route stop record',
    '登録結果は未確認です。同じ記録で再確認してください':
        'The registration result is unconfirmed. Retry the same record.',
    '途中現場の取得状態を記録しました': 'Route stop capture status recorded',
    '途中現場の撮影確認': 'Check route stop capture',
    '途中現場のGPS＋写真': 'Route stop GPS and photo',
    '直行直帰': "Direct to/from sites",
    '会社出勤後に現場へ': "Clock in at the company, then travel to sites",
    '写真観測時刻': "Photo observation time",
    '記録時刻': "Recorded at",
    '対象現場': 'Selected route stop',
    '途中現場': 'Route stop',
    '日報は登録済みです。メンバー通知の結果は未確認です。通知のみ再確認できます':
        'The daily report is saved. The member notification result is unconfirmed. You can retry only the notification.',
    '保存済み通知の再確認情報を読み込めません。保存内容は保持しています':
        'Saved notification retry information could not be loaded. The stored data has been retained.',
    '日報は登録済みです。通知結果は未確認です。同じ日報の通知のみ再確認できます':
        'The report is saved. The notification result is unconfirmed. Retry only the same saved report notification.',
    '登録済み日報の通知のみ再確認': 'Retry saved report notification only',
    '日報は登録済みです。通知機能が利用できないため、通知結果は未確認のままです':
        'The report is saved. Notifications are unavailable, so the earlier notification result remains unconfirmed.',
    '日報通知の結果を確認できません': 'The report notification result could not be confirmed',

    '報告者名': 'Reporter Name',
    'サインを確定': 'Confirm Signature',
    '報告者サインを保存': 'Save Reporter Signature',
    '報告者サインを保存しました': 'Reporter signature saved',
    '先に報告者サインを登録してください': 'Save the reporter signature first.',
    '現場責任者名': 'Site Supervisor Name',
    '責任者サインで確定': 'Finalize with Supervisor Signature',
    '責任者サインで日報を確定しました': 'Daily report finalized with supervisor signature',
    '確定済み日報を修正': 'Edit Finalized Daily Report',
    '修正理由（任意）': 'Reason for Edit (Optional)',
    '承認依頼を送る': 'Send Approval Request',
    '現場／ルート': 'Site / Route',
    '本日の作業内容を入力': "Enter today's work details",
    '氏名': 'Name',
    '早出': "Early start",
    '残業': 'Overtime',
    '夜間': 'Night',
    '手当・車両等': 'Allowance / Vehicle',
    '計': 'Total',
    '自宅（本人）': 'My Home',
    '全従業員の自宅': 'All Employee Homes',
    '最新の打刻位置': 'Latest Clock Location',
    '登録はまだありません': 'No entries yet',
    'すべて': 'All',
    '検索': 'Search',
    '保存': 'Save',
    '保存中…': 'Saving…',
    '確定して保存': "Confirm and save",
    'キャンセル': 'Cancel',
    '確認': 'Confirm',
    '削除': 'Delete',
    '編集': 'Edit',
    '送信': 'Send',
    '印刷': 'Print',
    '返信': 'Reply',
    '写真': 'Photo',
    'カメラ': 'Camera',
    'ファイル': 'File',
    '友達追加': 'Add Friend',
    'トーク機能': 'Chat Tools',
    '背景・透明度': 'Background / Opacity',
    'ブロック解除': 'Unblock',
    'ブロック': 'Block',
    '個別': 'Direct',
    'トークはまだありません': 'No chats yet',
    '現場トークはまだありません': 'No site chats yet',
    '協力会社トークはまだありません': "No subcontractor chats yet",
    'トークを選択してください': 'Select a chat',
    'まだメッセージはありません': 'No messages yet',
    '写真・ファイル': 'Photos / Files',
    'アーカイブ済み': 'Archived',
    'メッセージ': 'Message',
    '社員を検索': 'Search Employees',
    '名前を入力': 'Enter a name',
    '該当するメンバーはいません': 'No matching members',
    '参加メンバーはいません': 'No participants',
    '参加メンバー': 'Participants',
    'メンバー': 'Member',
    '自分': 'Me',
    'まだ会話はありません': 'No conversation yet',
    '送信できませんでした': 'Could not send',
    '削除できませんでした': 'Could not delete',
    '個別トークを開始できませんでした': 'Could not start direct chat',
    '写真を送信できませんでした': 'Could not send photo',
    'カメラ写真を送信できませんでした': 'Could not send camera photo',
    'ファイルを送信できませんでした': 'Could not send file',
    '参加メンバーを読み込めませんでした': 'Could not load participants',
    'トーク一覧に戻る': 'Back to Chats',
    '閉じる': 'Close',
    '戻る': 'Back',
    '次へ': 'Next',
    '完了': "Completed",
    'はい': 'Yes',
    'いいえ': 'No',
    '日本語': 'Japanese',
    '言語': 'Language',
    '表示言語': 'Display Language',
    'テーマカラー': 'Theme Color',
    '表示カラー': 'Display Color',
    '壁紙': 'Wallpaper',
    '壁紙の透明度': "Wallpaper opacity",
    '機能ボタンの透明度': "Feature button opacity",
    'カード上ボタンの透明度': "Card button opacity",
    'カードの透明度': "Card opacity",
    'ヘッダーの透明度': "Header opacity",
    'フッターの透明度': "Footer opacity",
    '背景・ヘッダー・フッター設定': 'Background / Header / Footer Settings',
    'ログアウト': "Sign out",
    '通知': 'Notifications',
    'プロフィール': 'Profile',
    '区分': 'Category',
    '血液型': 'Blood Type',
    '職種': 'Job Type',
    '緊急連絡先氏名': 'Emergency Contact Name',
    '続柄': 'Relationship',
    '緊急電話番号': 'Emergency Phone',
    '緊急住所': 'Emergency Address',
    'メールアドレス': "Email address",
    '所属会社': 'Company',
    '個人SKO ID': 'Personal SKO ID',
    'SKO会社ID': 'SKO Company ID',
    '社員個人情報': 'Employee Personal Information',
    '社員台帳の電話番号': 'Employee Record Phone',
    '緊急連絡先': 'Emergency Contact',
    '家族・扶養情報': 'Family / Dependents',
    '家族構成': 'Family Composition',
    '社員個人情報を保存': 'Save Employee Personal Information',
    '使い方・説明書': "Instructions and manuals",
    '新規登録': 'Add New',
    '社員一覧': 'Employee List',
    '送信・印刷': 'Send / Print',
    '親会社に送る': 'Send to Parent Company',
    '一式': 'Complete Set',
    '資格のみ': 'Qualifications Only',
    '書類のみ': 'Documents Only',
    '会社データ': 'Company Data',
    '取引先': "Client",
    '下請け会社': "Subcontractor",
    '住所': 'Address',
    '電話番号': "Phone number",
    '最寄駅': 'Nearest Station',
    '最寄り駅': 'Nearest Station',
    '現場責任者': 'Site Supervisor',
    '登録者': 'Registered By',
    '登録日': 'Created',
    '最終更新日': 'Last Updated',
    '現場名・取引先・担当者・住所・最寄駅で検索':
        "Search by site, client, contact, address or station",
    '現場をクラウドに登録しました': 'Site saved to cloud',
    '登録できませんでした': 'Could not save',
    '現場終了の確認': 'Confirm Site Completion',
    '現場を終了': 'Complete Site',
    '現場を終了し、チャットをアーカイブしました': 'Site completed and chat archived',
    'クラウドデータを読み込めませんでした': 'Could not load cloud data',
    '再試行': 'Retry',
    '同時に表示する項目': 'Items to Show Together',
    '登録済みの現場全部': 'All Registered Sites',
    '取引会社': "Client",
    '取引会社登録': "Register client",
    '連携会社登録': 'Connected Companies',
    '協力会社登録': "Register subcontractor",
    '協力会社情報': "Subcontractor information",
    '自社': "Your company",
    '選択地点を複数ピンで地図表示': 'Show Selected Places as Multiple Pins',
    '地点': 'Location',
    '現在地': 'Current Location',
    '表示する地点を選択してください': 'Select at least one location to display.',
    '地図を開けませんでした': 'Could not open the map.',
    '現場マップを利用できません': 'Site Map is unavailable.',
    'Googleマップで開ける位置情報がありません': 'No location data is available for Google Maps.',
    'iPhone地図機能を読み込めませんでした。アプリを更新してください。':
        'Could not load the iPhone map feature. Please update the app.',
    '複数ピン地図を開けませんでした': 'Could not open the multi-pin map',
    '月間カレンダー': 'Monthly Calendar',
    '前の月': 'Previous Month',
    '次の月': 'Next Month',
    'A4印刷プレビュー': 'A4 Print Preview',
    'A4プレビュー': 'A4 Preview',
    '出勤表を読み込めませんでした': 'Could not load attendance sheet',
    'クラウド接続を確認できません。': 'Could not verify cloud connection.',
    '週': 'Week',
    '月': "Mon",
    '休み': 'Off',
    '出勤日数': 'Days Worked',
    '手当': 'Allowance',
    '件': ' items',
    '人': ' people',
    '日': "Sun",
    '時間': ' hours',
    '回': ' times',
    'この機能は会社設定でOFFになっています': 'This feature is disabled in company settings.',
    'この機能を利用する権限がありません': 'You do not have permission to use this feature.',
    '設定の読み込みに失敗しました': 'Failed to load settings',
    '設定の保存に失敗しました': 'Failed to save settings',
    'クラウドに設定を保存しました': 'Settings saved to cloud',
    'この画面の使い方': 'How to use this screen',
    '本パスワード設定': "Set sign-in password",
    '本パスワード': "Sign-in password",
    '本パスワード（確認）': "Confirm login password",
    '本パスワードを設定して次へ': 'Set Password and Continue',
    '本パスワードは8文字以上で設定してください。':
        "Use at least 8 characters for your sign-in password.",
    '確認用の本パスワードが一致していません。': 'The confirmation password does not match.',
    '本パスワードを設定できませんでした': "Could not set your sign-in password",
    '初期パスワードはここで終了です。これから使う本パスワードを2回入力してください。':
        "You are finishing setup with your temporary password. Enter your new sign-in password twice.",
    '初期パスワードでのログイン後、これから使う本パスワードを8文字以上で2回入力します。':
        "After signing in with your temporary password, enter your new sign-in password twice. Use at least 8 characters.",
    '本人情報登録': "Register personal information",
    '本登録に必要な本人情報と写真を登録します。必須項目をすべて入力・撮影すると本登録申請を送れます。':
        'Register the personal information and photos required for full registration. Complete all required fields and photos before submitting.',
    '未入力または未撮影の項目があります。': 'Some required fields or photos are missing.',
    '本人情報を送信できませんでした': 'Could not submit personal information',
    '登録済み': 'Registered',
    '不明': 'Unknown',
    '例：妻、子供2人': 'Example: spouse, two children',
    '写真登録': 'Photo Registration',
    '本人の写真': "Your photo",
    '本人写真': "Your photo",
    'マイナンバーカード 表面': "My Number Card (front)",
    'マイナンバーカード 裏面': "My Number Card (back)",
    'マイナンバーカード表面': "My Number Card (front)",
    'マイナンバーカード裏面': "My Number Card (back)",
    '本登録を申請': "Submit registration request",
    '本登録承認待ち': "Registration awaiting approval",
    '本人情報は送信済みです。管理者または承認担当者が承認するとSKOを利用できるようになります。':
        'Your personal information has been submitted. You can use SKO after an administrator or approver approves it.',
    '管理者と承認担当者へ通知しました。どちらか1人が本登録を承認するとSKOを利用できるようになります。':
        'Administrators and approvers have been notified. SKO becomes available after one of them approves your registration.',
    '承認状況を更新': 'Refresh Approval Status',
    'この従業員登録は期限切れです': 'This employee registration has expired',
    '登録した会社のSKO利用者に、従業員登録をもう一度作成してもらってください。':
        "Ask an SKO user at your company to create a new employee invitation.",
    '従業員登録QRを読み取る': 'Scan Employee Registration QR',
    'SKO従業員登録用のQRコードではありません。':
        'This is not an SKO employee registration QR code.',
    'SKO利用者が表示した従業員登録QRコードをカメラで読み取ると、初期ログイン情報が自動入力されます。':
        'Scan the employee registration QR code shown by an SKO user to fill in the initial sign-in information automatically.',
    'SKOを利用している人が表示した従業員登録QRコードを枠内に映してください。':
        'Place the employee registration QR code shown by an SKO user inside the frame.',
    'ヘルプ表示': 'Help Display',
    'フローティングヘルプ': 'Floating Help',
    'ONにすると画面右下の？ボタンからいつでも使い方を確認できます。ボタンは長押しで好きな位置へ移動できます。':
        'When ON, use the ? button at the lower-right to get help anytime. Long-press and drag the button to move it anywhere on the screen.',
    '件数を更新': 'Refresh Counts',
    '日報の承認待ち': 'Daily Report Approvals',
    '日報修正申請の承認・却下': 'Approve or reject daily report correction requests',
    '勤務修正の承認待ち': 'Attendance Correction Approvals',
    '勤務修正・過去まとめて出勤の申請を確認して承認':
        'Review and approve attendance corrections and past bulk attendance requests',
    '有給申請の承認待ち': 'Paid Leave Approvals',
    '有給申請を確認して承認・却下': 'Review and approve or reject paid leave requests',
    '従業員の本登録承認': 'Employee Registration Approvals',
    '本登録待ちの従業員を確認して承認':
        'Review and approve employees waiting for full registration',
    '勤怠管理': 'Attendance Management',
    '一括': 'Bulk',
    '勤怠管理を利用できません。': 'Attendance management is unavailable.',
    '一括削除': 'Bulk Delete',
    '一括登録・編集を直接反映': 'Apply Bulk Registration / Edits',
    '選択範囲を一括削除': 'Delete Selected Range',
    '設定を保存しました': 'Settings saved',
    '給料一覧': 'Payroll List',
    '確認済み': "Reviewed",
    '既読': 'Read',
    '通知は既読です。必要な確認・承認が完了するまで要対応に残ります。':
        'Notification read. This remains under Action required until the required review or approval is complete.',
    '未確定': "Not finalized",
    '支払証明書': 'Payment Certificate',
    '下書き': 'Draft',
    '確定': 'Finalized',
    '登録なし': 'None Registered',
    '表面': 'Front',
    '裏面': 'Back',
    '確認・編集': 'View / Edit',
    '読込不可': 'Could Not Load',
    '詳細を確認': 'View Details',
    'PDFを表示できませんでした。': 'Could not display the PDF.',
    '画像を表示できませんでした。': 'Could not display the image.',
    '添付を表示できませんでした。': 'Could not display the attachment.',
    '書類を登録': 'Register Document',
    '資格を登録': 'Register Qualification',
    '登録する書類を選択': 'Choose a document to register',
    '書類項目': 'Document Item',
    '{count}章を機能別に読めます。PDFのページ数は内容に合わせて増えます。':
        '{count} feature chapters are available. PDF pages expand to fit the content.',
    'SKOベータ版パンフレットを開く': 'Open SKO Beta Brochure',
    '機能別目次': 'Feature Contents',
    'この機能のPDFを開く': 'Open This Feature PDF',
    '天気・交通とホームの並べ替え': 'Weather, Travel and Home Order',
    '交通・雨雲とホームの並べ替え': 'Travel, Rain Radar and Home Order',
    '日報の現場別・月別閲覧': 'Daily Reports by Site and Month',
    'チャット一覧・未読・グループ写真': 'Chat List, Unread Messages and Group Photos',
    '本人の書類・資格カード': 'Your Document and Qualification Cards',
    '社員の書類・資格カード': 'Employee Document and Qualification Cards',
    '通常請求書の下書き・プレビュー': 'Invoice Drafts and Preview',
    'LINEトークと月別請求書': 'LINE Talks and Monthly Invoices',
    'パンフレットの機能別目次': 'Brochure Feature Contents',
    '画面右側の「？」は少し長めに長押しして好きな位置へ移動できます。タップすると現在画面の説明が最初に出ます。検索欄には「出勤」「日報」「チャット」「給与」「現場」などの機能名を入力して使い方を探せます。 説明書とパンフレットは「ベータ版」の機能別目次から開けます。全体のPDFと各機能だけのPDFを選べます。内容に応じてページを増やし、新しい機能は章を追加します。画面の操作が変わった場合は、その章と「？」の説明を更新します。':
        'Press and hold the ? button on the right to move it. Tap it to see help for the current screen. Search for a feature such as attendance, daily reports, chat, payroll or sites. Open the beta manuals and brochure from their feature contents. Choose the complete PDF or a PDF for one feature. Pages expand to fit the content, and new features are added as chapters. When an operation changes, its chapter and ? help are updated.',
    "本人の経費申請と領収書": "Your expense claims and receipts",
    "車両・ルートの確認と選択": "View and Select Vehicles and Routes",
    "ルート勤務の現場到着・現場移動": "Route Work: Arrive at and Move Between Sites",
    "ルートの請求数量を申請する": "Submit Route Billing Quantities",
    "ノートの作成・検索・ピン留め": "Create, Search and Pin Notes",
    "アルバムの作成・写真の追加": "Create Albums and Add Photos",
    "ホーム外観と表示・並び順": "Home Appearance, Visibility and Order",
    "車両とルートの登録・管理": "Register and Manage Vehicles and Routes",
    "現場マップと複数地点表示": "Site Map and Multiple Locations",
    "取引会社・協力会社の登録と契約": "Client and subcontractor registration and contracts",
    "協力会社から受信した社員・書類":
        "Employee records and documents received from subcontractors",
    "支払証明書の単価・計算式設定": "Payment Certificate Rates and Formulas",
    "月別支払証明書と現場別合意帳票": "Monthly Payment Certificates and Site Agreements",
    "ホームに承認待ちボタンを置かなくても、ルート請求数量の申請は通知センターの「要対応」から対象を開いて承認できます。ホームの表示設定で保存済みの申請や承認機能は削除しません。ルート請求数量の承認では、取引会社・勤務日・従業員・訪問した現場を確認します。同じ取引会社の訪問はまとめ、異なる会社は会社ごとに1人工または0.5人工を承認します。別会社の数量の合計を1人工に制限しません。請求に使用する現場を選び、登録単価を確認・修正して承認します。承認前に確認画面が表示されます。人工以外の計算方式はこの数量承認から変更できません。勤務・給与の出勤日数を増やす操作ではありません。日報修正の通知は対象の申請を直接表示します。申請の日付・現場・承認待ち／承認済み／却下済みを確認してください。承認担当者は会社で1〜3名を設定し、日報修正は設定された担当者のうち1名の承認で編集可能になります。通知の既読だけでは承認完了になりません。有給申請と現場共有も通知の対象だけを表示します。有給の承認済み・却下済みは操作できません。現場共有の対象が一覧にない場合は、完了済みまたは閲覧できない旨を表示し、別の現場へ案内しません。":
        "Route billing quantity requests can be reviewed from Needs attention in the notification center without placing an approval button on the home screen. Home display settings do not delete saved requests or approval functionality. Review the customer, work date, worker and visited sites when approving route billing quantities. Combine visits for the same customer, and approve 1 or 0.5 man-days for each different customer. Different customers are not limited to a combined total of 1 man-day. Choose the billing site, check or adjust its registered rate, then review the confirmation before approving. This quantity approval cannot change billing methods other than man-days and does not increase payroll or attendance days. Daily report correction notices open the exact request. Check its date, site and pending, approved or rejected status. The company assigns one to three approvers, and one assigned approver can authorize a daily report correction. Reading a notification does not complete approval. Leave and site-sharing notices also open only their target. Approved or rejected leave requests cannot be processed again. If a shared site is missing, the app indicates that it is completed or inaccessible and does not open a different site.",
    "ルート請求数量の承認": "Approve Route Billing Quantities",
    "本日のLINE出勤候補を確認する": "Review Today's LINE Attendance Suggestions",
    "LINE出勤表・請求書の確認と申請":
        "Review and Submit LINE Attendance Sheets and Invoices",
    "会社データ・角印・提出書類の送信": "Company Details, Seal and Submitted Document Delivery",
    "個別給与設定と給与調整の確認": "Review Individual Payroll Settings and Adjustments",
    "現場の給与用・請求用単価": "Site Payroll and Billing Rates",
    "設定・通知音・動かせるヘルプ": "Settings, Notification Sounds and Movable Help",
    "社員データと個人情報の変更承認":
        "Employee Details and Personal Information Change Approval",
    "LINE参加グループ一覧と通常グループへの追加": "Joined LINE groups and links to regular groups",
    "個別給与設定の確認・登録": "View and Save Individual Payroll Settings",
    "給与調整の対象日と登録・修正": "Payroll Adjustment Dates, Registration and Changes",
    "業務メモを作成・検索・ピン留めして確認します。": "Create, search and pin work notes.",
    "ノートを開き、本文を入力して登録します。検索やピン留めで必要な本文を探します。削除は既存の権限で行います。":
        "Open Notes, enter the text and save it. Use search and pinning to find notes. Deletion follows existing permissions.",
    "本日の候補を確認する読み取り専用の画面です。正式な勤怠申請は、LINEトークの出勤表で候補を確認・修正・保存し、署名して承認待ちへ提出します。出勤表の表示はマスターのON設定と既存の権限に従います。":
        "This is a read-only view of today's suggestions. To submit official attendance, review, correct and save suggestions in the LINE attendance sheet, then sign and submit them for approval. The attendance sheet follows the master feature switch and existing permissions.",
    "表示できる現場・会社・社員の地点を地図で確認します。":
        "View available site, company and employee locations on a map.",
    "参加中で受信先が未設定のグループは、マスターのチャットから「連携してトークを開く」を選び、通常SKOグループを選択または作成します。会社名・SKO名・LINE名を確認して追加した後、権限付きの受信トークを開きます。参加未確認や既存の連携先を確認できない場合は変更しません。LINEトークの「マスター権限」内に「チャット」「請求書」「単価設定」をまとめています。チャットは連携済みグループの受信データ、請求書は月別の確認済み候補と保存履歴、単価設定はその過去月の履歴単価を扱います。請求書の「この月の単価設定」で同じグループ・月を開き、履歴小計を保存した後に請求書へ戻って確認できます。通常メンバーのトーク閲覧は従来どおりです。受信トークは最新の投稿位置から開き、上にスクロールして過去の投稿を確認できます。「参加済みグループ一覧」では、公式アカウントの参加・投稿を実際に受信したLINEグループ名を確認できます。新しい参加・投稿を受信すると一覧が増えます。以前の受信記録があるグループは再読み込みで参加状況を確認します。受信記録のない過去参加グループは次の投稿の受信が必要です。未連携のグループ一覧はマスターのみ確認できます。通常のSKOグループの新規作成時・参加者画面の「LINEトークを追加」から同じ一覧を選びます。現場グループ・オープンチャットは対象外です。追加先のメンバーはLINEグループ名から元の受信トークを閲覧でき、投稿の複製やLINEへの送信・返信は行いません。追加先からの閲覧に出勤表・請求書の管理権限は付与されません。管理者はLINEグループを連携からSKOトークを選び、連携文をコピーして公式アカウントが参加したLINEグループへ15分以内に送信します。送信後に再読み込みし、投稿したテキスト・投稿者・日時を確認します。保存済みトークは連携停止後も残ります。停止中・連携前の過去投稿や画像・動画・スタンプは取得しません。LINEへの返信は行いません。マスター専用の履歴集計では保存データの対象月を確認し、実人数と延べ人工を分けて集計します。保存した履歴単価と人工・残業・手当を確認し、対象月の取引先・消費税・法定福利費を明示指定して正式請求書の下書きを作成します。過去履歴を現在の単価で自動計算せず、同じ月の重複作成を防ぎます。作成後の登録経費変更は履歴の請求書画面から金額を確認して更新できます。承認済み・確定済み・手動編集済みの下書きは変更しません。承認と発行は既存の請求書画面で行います。出勤表・請求書ボタンはマスターが個別にONにした場合だけトークの下に表示します。出勤表の一般メンバー閲覧は本人の確認済み行だけです。管理者は対象月の投稿・過去履歴から候補を抽出し、作業員・現場・人工・時間・手当を確認修正してLINEノートの集計と照合します。変わっていない投稿の修正は再取込後も保持します。出勤の登録は署名後に既存の承認待ちへ、請求書は現場設定・会社税率の金額を確認後に通常の下書きへ保存します。既存の同日出勤や同月請求書は上書きしません。OFFでも保存データは削除せず、再ONで継続します。":
        "For a joined group without a receiving destination, select Connect and Open Talk in the master's Chat entry, then choose or create a normal SKO group. Confirm the company, SKO group and LINE group before adding the link and opening permission-scoped received messages. Unverified participation or an unavailable existing link is not changed. Open Master Access in LINE Talk for Chat, Invoices and Unit Rates. Chat displays received data from linked groups. Invoices shows verified monthly candidates and saved history. Unit Rates sets historical rates for the selected past month. Unit Rates for This Month opens the same group and month; save the historical subtotal and return to Invoices to review it. Members retain their existing talk access. Received talks open at the latest post; scroll up to view older posts. Participating Groups lists LINE groups whose join events or posts were received by the official account. New join events and posts add groups automatically. Reload to check participation for groups with earlier received records. Groups without a received record need their next post to be received. Only the master administrator can view unlinked groups. Use Add LINE Talk when creating a normal SKO group or from its participants screen, then choose from the same list. Site groups and open chats are excluded. Members of the linked SKO group can open the original received messages using the LINE group name. Messages are not copied, and SKO does not send or reply to LINE. Linked viewing does not grant attendance or invoice management permissions. Administrators can also use the existing 15-minute connection-code flow. Saved received messages remain after stopping the connection. Earlier unreceived posts and attachments are not imported. Master-only historical aggregation separates unique people and total person-days. Review frozen historical rates, work, overtime and allowances, then explicitly choose the customer, tax and statutory welfare settings to create an invoice draft. Current rates are not automatically applied to history. Existing attendance and invoice approval permissions remain unchanged.",
    "参加中で受信先が未設定のグループは、マスターのチャットから「連携してトークを開く」を選び、通常SKOグループを選択または作成します。会社名・SKO名・LINE名を確認して追加した後、権限付きの受信トークを開きます。参加未確認や既存の連携先を確認できない場合は変更しません。LINEトークの「マスター権限」内に「チャット」「請求書」「単価設定」をまとめています。チャットは連携済みグループの受信データ、請求書は月別の確認済み候補と保存履歴、単価設定はその過去月の履歴単価を扱います。請求書の「この月の単価設定」で同じグループ・月を開き、履歴小計を保存した後に請求書へ戻って確認できます。通常メンバーのトーク閲覧は従来どおりです。受信トークは最新の投稿位置から開き、上にスクロールして過去の投稿を確認できます。「参加済みグループ一覧」では、公式アカウントの参加・投稿を実際に受信したLINEグループ名を確認できます。新しい参加・投稿を受信すると一覧が増えます。以前の受信記録があるグループは再読み込みで参加状況を確認します。受信記録のない過去参加グループは次の投稿の受信が必要です。未連携のグループ一覧はマスターのみ確認できます。通常のSKOグループの新規作成時・参加者画面の「LINEトークを追加」から同じ一覧を選びます。現場グループ・オープンチャットは対象外です。追加先のメンバーはLINEグループ名から元の受信トークを閲覧でき、投稿の複製やLINEへの送信・返信は行いません。追加先からの閲覧に出勤表・請求書の管理権限は付与されません。管理者はLINEグループを連携からSKOトークを選び、連携文をコピーして公式アカウントが参加したLINEグループへ15分以内に送信します。送信後に再読み込みし、投稿したテキスト・投稿者・日時を確認します。保存済みトークは連携停止後も残ります。停止中・連携前の過去投稿や画像・動画・スタンプは取得しません。LINEへの返信は行いません。マスター専用の履歴集計では保存データの対象月を確認し、実人数と延べ人工を分けて集計します。保存した履歴単価と人工・残業・手当を確認し、対象月の取引先・消費税・法定福利費を明示指定して正式請求書の下書きを作成します。過去履歴を現在の単価で自動計算せず、同じ月の重複作成を防ぎます。作成後の登録経費変更は履歴の請求書画面から金額を確認して更新できます。承認済み・確定済み・手動編集済みの下書きは変更しません。承認と発行は既存の請求書画面で行います。出勤表・請求書ボタンはマスターが個別にONにした場合だけトークの下に表示します。出勤表の一般メンバー閲覧は本人の確認済み行だけです。管理者は対象月の投稿・過去履歴から候補を抽出し、作業員・現場・人工・時間・手当を確認修正してLINEノートの集計と照合します。変わっていない投稿の修正は再取込後も保持します。出勤の登録は署名後に既存の承認待ちへ、請求書は現場設定・会社税率の金額を確認後に通常の下書きへ保存します。既存の同日出勤や同月請求書は上書きしません。OFFでも保存データは削除せず、再ONで継続します。通常グループを先に作成した後でも、トーク機能（︙）またはグループ設定の「LINEトークを追加」から連携できます。グループ名・写真・メンバーはそのままです。":
        "For a joined group without a receiving destination, select Connect and Open Talk in the master's Chat entry, then choose or create a normal SKO group. Confirm the company, SKO group and LINE group before adding the link and opening permission-scoped received messages. Unverified participation or an unavailable existing link is not changed. Open Master Access in LINE Talk for Chat, Invoices and Unit Rates. Chat displays received data from linked groups. Invoices shows verified monthly candidates and saved history. Unit Rates sets historical rates for the selected past month. Unit Rates for This Month opens the same group and month; save the historical subtotal and return to Invoices to review it. Members retain their existing talk access. Received talks open at the latest post; scroll up to view older posts. Participating Groups lists LINE groups whose join events or posts were received by the official account. New join events and posts add groups automatically. Reload to check participation for groups with earlier received records. Groups without a received record need their next post to be received. Only the master administrator can view unlinked groups. Use Add LINE Talk when creating a normal SKO group or from its participants screen, then choose from the same list. Site groups and open chats are excluded. Members of the linked SKO group can open the original received messages using the LINE group name. Messages are not copied, and SKO does not send or reply to LINE. Linked viewing does not grant attendance or invoice management permissions. Administrators can also use the existing 15-minute connection-code flow. Saved received messages remain after stopping the connection. Earlier unreceived posts and attachments are not imported. Master-only historical aggregation separates unique people and total person-days. Review frozen historical rates, work, overtime and allowances, then explicitly choose the customer, tax and statutory welfare settings to create an invoice draft. Current rates are not automatically applied to history. Existing attendance and invoice approval permissions remain unchanged. After creating an ordinary group, add LINE from Talk functions (︙) or Group settings. The existing group keeps its name, photo and members.",
    "LINEトークの「トーク」は共有チャットの一覧を開きます。「LINEグループから作成」で公式窓口くんが参加中のLINEグループを選び、SKOからも入力・送信できるチャットを作成します。LINEから作成したものはLINE一覧のみ、SKOの通常グループ作成時または既存の通常グループへLINEを追加したものは両一覧から同じチャットを開きます。現場・オープン・協力会社チャットにはLINEを追加できません。一覧の名前の下は最新メッセージ、本文は古い投稿が上・新しい投稿が下です。送受信のあったグループだけ最新表示を更新します。保存済み受信トークは閲覧専用として別に残ります。共有チャットのLINE送信名は氏名・ニックネーム・会社名から選択し、from SKOを付けます。参加中で受信先が未設定のグループは、マスターのチャットから「連携してトークを開く」を選び、通常SKOグループを選択または作成します。会社名・SKO名・LINE名を確認して追加した後、権限付きの受信トークを開きます。参加未確認や既存の連携先を確認できない場合は変更しません。LINEトークの「マスター権限」内に「チャット」「請求書」「単価設定」「月別の表」をまとめています。月別の表は左右のスワイプで対象月を切り替え、行を押して手入力修正できます。未保存の入力がある場合は保存してから月を切り替えます。チャットは連携済みグループの受信データ、請求書は月別の確認済み候補と保存履歴、単価設定はその過去月の履歴単価を扱います。請求書の「この月の単価設定」で同じグループ・月を開き、履歴小計を保存した後に請求書へ戻って確認できます。通常メンバーのトーク閲覧は従来どおりです。受信トークは最新の投稿位置から開き、上にスクロールして過去の投稿を確認できます。「参加済みグループ一覧」では、公式アカウントの参加・投稿を実際に受信したLINEグループ名を確認できます。新しい参加・投稿を受信すると一覧が増えます。以前の受信記録があるグループは再読み込みで参加状況を確認します。受信記録のない過去参加グループは次の投稿の受信が必要です。未連携のグループ一覧はマスターのみ確認できます。通常のSKOグループの新規作成時・参加者画面の「LINEトークを追加」から同じ一覧を選びます。現場グループ・オープンチャット・協力会社チャットは対象外です。追加先のメンバーはLINEグループ名から元の受信トークを閲覧でき、投稿は複製せず、共有チャットの新しいテキストはLINEへ送信できます。追加先からの閲覧に出勤表・請求書の管理権限は付与されません。管理者はLINEグループを連携からSKOトークを選び、連携文をコピーして公式アカウントが参加したLINEグループへ15分以内に送信します。送信後に再読み込みし、投稿したテキスト・投稿者・日時を確認します。保存済みトークは連携停止後も残ります。停止中・連携前の過去投稿や画像・動画・スタンプは取得しません。保存済み受信トークは閲覧専用です。マスター専用の履歴集計では保存データの対象月を確認し、実人数と延べ人工を分けて集計します。保存した履歴単価と人工・残業・手当を確認し、対象月の取引先・消費税・法定福利費を明示指定して正式請求書の下書きを作成します。過去履歴を現在の単価で自動計算せず、同じ月の重複作成を防ぎます。作成後の登録経費変更は履歴の請求書画面から金額を確認して更新できます。承認済み・確定済み・手動編集済みの下書きは変更しません。承認と発行は既存の請求書画面で行います。出勤表・請求書ボタンはマスターが個別にONにした場合だけトークの下に表示します。出勤表の一般メンバー閲覧は本人の確認済み行だけです。管理者は対象月の投稿・過去履歴から候補を抽出し、作業員・現場・人工・時間・手当を確認修正してLINEノートの集計と照合します。変わっていない投稿の修正は再取込後も保持します。出勤の登録は署名後に既存の承認待ちへ、請求書は現場設定・会社税率の金額を確認後に通常の下書きへ保存します。既存の同日出勤や同月請求書は上書きしません。OFFでも保存データは削除せず、再ONで継続します。通常グループを先に作成した後でも、トーク機能（︙）またはグループ設定の「LINEトークを追加」から連携できます。グループ名・写真・メンバーはそのままです。":
        "Talk in LINE Talk opens the shared chat list. Create from LINE Group selects a group joined by the official contact bot and creates a chat where SKO users can also type and send. LINE-origin groups appear only in the LINE list. Normal SKO groups created with a LINE source or linked later open the same chat from both lists. Site, open and partner-company chats cannot add LINE. Lists show the latest message; conversation messages run from older at the top to newer at the bottom. Only groups with sent or received events refresh their previews. Saved received talks remain separately available for reading. Shared-chat LINE sender names can use the registered name, nickname or company name followed by from SKO. For a joined group without a receiving destination, select Connect and Open Talk in the master's Chat entry, then choose or create a normal SKO group. Confirm the company, SKO group and LINE group before adding the link and opening permission-scoped received messages. Unverified participation or an unavailable existing link is not changed. Open Master Access in LINE Talk for Chat, Invoices and Unit Rates. Chat displays received data from linked groups. Invoices shows verified monthly candidates and saved history. Unit Rates sets historical rates for the selected past month. Unit Rates for This Month opens the same group and month; save the historical subtotal and return to Invoices to review it. Members retain their existing talk access. Received talks open at the latest post; scroll up to view older posts. Participating Groups lists LINE groups whose join events or posts were received by the official account. New join events and posts add groups automatically. Reload to check participation for groups with earlier received records. Groups without a received record need their next post to be received. Only the master administrator can view unlinked groups. Use Add LINE Talk when creating a normal SKO group or from its participants screen, then choose from the same list. Site, open and partner-company chats are excluded. Members of the linked SKO group can open the original received messages using the LINE group name. Messages are not copied, and The saved received-talk view is read-only; new shared-chat text can be sent to LINE. Linked viewing does not grant attendance or invoice management permissions. Administrators can also use the existing 15-minute connection-code flow. Saved received messages remain after stopping the connection. Earlier unreceived posts and attachments are not imported. Master-only historical aggregation separates unique people and total person-days. Review frozen historical rates, work, overtime and allowances, then explicitly choose the customer, tax and statutory welfare settings to create an invoice draft. Current rates are not automatically applied to history. Existing attendance and invoice approval permissions remain unchanged. After creating an ordinary group, add LINE from Talk functions (︙) or Group settings. The existing group keeps its name, photo and members.",
    "LINEトークの「トーク」は共有チャットの一覧を開きます。「LINEグループから作成」で公式窓口くんが参加中のLINEグループを選び、SKOからも入力・送信できるチャットを作成します。LINEから作成したものはLINE一覧のみ、SKOの通常グループ作成時または既存の通常グループへLINEを追加したものは両一覧から同じチャットを開きます。現場・オープン・協力会社チャットにはLINEを追加できません。一覧の名前の下は最新メッセージ、本文は古い投稿が上・新しい投稿が下です。送受信のあったグループだけ最新表示を更新します。保存済み受信トークは閲覧専用として別に残ります。共有チャットのLINE送信名は氏名・ニックネーム・会社名から選択し、from SKOを付けます。参加中で受信先が未設定のグループは、マスターのチャットから「連携してトークを開く」を選び、通常SKOグループを選択または作成します。会社名・SKO名・LINE名を確認して追加した後、権限付きの受信トークを開きます。参加未確認や既存の連携先を確認できない場合は変更しません。LINEトークの「マスター権限」内に「チャット」「請求書」「単価設定」「月別の表」をまとめています。月別の表は左右のスワイプで対象月を切り替え、行を押して手入力修正できます。未保存の入力がある場合は保存してから月を切り替えます。チャットは連携済みグループの受信データ、請求書は月別の確認済み候補と保存履歴、単価設定はその過去月の履歴単価を扱います。請求書の「この月の単価設定」で同じグループ・月を開き、履歴小計を保存した後に請求書へ戻って確認できます。通常メンバーのトーク閲覧は従来どおりです。受信トークは最新の投稿位置から開き、上にスクロールして過去の投稿を確認できます。「参加済みグループ一覧」では、公式アカウントの参加・投稿を実際に受信したLINEグループ名を確認できます。新しい参加・投稿を受信すると一覧が増えます。以前の受信記録があるグループは再読み込みで参加状況を確認します。受信記録のない過去参加グループは次の投稿の受信が必要です。未連携のグループ一覧はマスターのみ確認できます。通常のSKOグループの新規作成時・参加者画面の「LINEトークを追加」から同じ一覧を選びます。現場グループ・オープンチャット・協力会社チャットは対象外です。追加先のメンバーはLINEグループ名から元の受信トークを閲覧でき、投稿は複製せず、共有チャットの新しいテキストはLINEへ送信できます。追加先からの閲覧に出勤表・請求書の管理権限は付与されません。管理者はLINEグループを連携からSKOトークを選び、連携文をコピーして公式アカウントが参加したLINEグループへ15分以内に送信します。送信後に再読み込みし、投稿したテキスト・投稿者・日時を確認します。保存済みトークは連携停止後も残ります。停止中・連携前の過去投稿や画像・動画・スタンプは取得しません。保存済み受信トークは閲覧専用です。マスター専用の履歴集計では保存データの対象月を確認し、実人数と延べ人工を分けて集計します。保存した履歴単価と人工・残業・手当を確認し、対象月の取引先・消費税・法定福利費を明示指定して正式請求書の下書きを作成します。過去履歴を現在の単価で自動計算せず、同じ月の重複作成を防ぎます。作成後の登録経費変更は履歴の請求書画面から金額を確認して更新できます。承認済み・確定済み・手動編集済みの下書きは変更しません。承認と発行は既存の請求書画面で行います。マスターの請求書・単価設定は保存履歴を確認する入口です。出勤表はマスターがONにした場合だけ通常ページに表示します。請求書と単価設定はマスター権限の中から開きます。出勤表の一般メンバー閲覧は本人の確認済み行だけです。管理者は対象月の投稿・過去履歴から候補を抽出し、作業員・現場・人工・時間・手当を確認修正してLINEノートの集計と照合します。変わっていない投稿の修正は再取込後も保持します。出勤の登録は署名後に既存の承認待ちへ、請求書は現場設定・会社税率の金額を確認後に通常の下書きへ保存します。既存の同日出勤や同月請求書は上書きしません。OFFでも保存データは削除せず、再ONで継続します。通常グループを先に作成した後でも、トーク機能（︙）またはグループ設定の「LINEトークを追加」から連携できます。グループ名・写真・メンバーはそのままです。LINEトークの入口には「請求書」「単価設定」を表示せず、マスター権限の中から開きます。「月別の表」からTXT・ZIPと受信データの再取込へ進めます。書き出しファイルを一度選び、2024年1月〜2026年9月の33ヶ月の月別候補を保存・入れ直しできます。各月の表を確認した後、正式現場名と1日・残業・早出・手当単価を同月の履歴へ保存し、既存書式の請求書下書きへ進みます。":
        "Talk in LINE Talk opens the shared chat list. Create from LINE Group selects a group joined by the official contact bot and creates a chat where SKO users can also type and send. LINE-origin groups appear only in the LINE list. Normal SKO groups created with a LINE source or linked later open the same chat from both lists. Site, open and partner-company chats cannot add LINE. Lists show the latest message; conversation messages run from older at the top to newer at the bottom. Only groups with sent or received events refresh their previews. Saved received talks remain separately available for reading. Shared-chat LINE sender names can use the registered name, nickname or company name followed by from SKO. For a joined group without a receiving destination, select Connect and Open Talk in the master's Chat entry, then choose or create a normal SKO group. Confirm the company, SKO group and LINE group before adding the link and opening permission-scoped received messages. Unverified participation or an unavailable existing link is not changed. Open Master Access in LINE Talk for Chat, Invoices and Unit Rates. Chat displays received data from linked groups. Invoices shows verified monthly candidates and saved history. Unit Rates sets historical rates for the selected past month. Unit Rates for This Month opens the same group and month; save the historical subtotal and return to Invoices to review it. Members retain their existing talk access. Received talks open at the latest post; scroll up to view older posts. Participating Groups lists LINE groups whose join events or posts were received by the official account. New join events and posts add groups automatically. Reload to check participation for groups with earlier received records. Groups without a received record need their next post to be received. Only the master administrator can view unlinked groups. Use Add LINE Talk when creating a normal SKO group or from its participants screen, then choose from the same list. Site, open and partner-company chats are excluded. Members of the linked SKO group can open the original received messages using the LINE group name. Messages are not copied, and The saved received-talk view is read-only; new shared-chat text can be sent to LINE. Linked viewing does not grant attendance or invoice management permissions. Administrators can also use the existing 15-minute connection-code flow. Saved received messages remain after stopping the connection. Earlier unreceived posts and attachments are not imported. Master-only historical aggregation separates unique people and total person-days. Review frozen historical rates, work, overtime and allowances, then explicitly choose the customer, tax and statutory welfare settings to create an invoice draft. Current rates are not automatically applied to history. Existing attendance and invoice approval permissions remain unchanged. After creating an ordinary group, add LINE from Talk functions (︙) or Group settings. The existing group keeps its name, photo and members. Invoices and Unit Rates are opened inside Master Access. Monthly Table provides month swiping, manual row corrections and reimport of received chat and TXT or ZIP data. Save input before switching months. Select one exported text file to save and reimport 33 monthly drafts from January 2024 through September 2026. Review each month's table, save official site names and daily, overtime, early-work and allowance rates with that month, then create a draft using the existing invoice form.",
    "LINEトークの「トーク」は共有チャットの一覧を開きます。「LINEグループから作成」で公式窓口くんが参加中のLINEグループを選び、SKOからも入力・送信できるチャットを作成します。LINEから作成したものはLINE一覧のみ、SKOの通常グループ作成時または既存の通常グループへLINEを追加したものは両一覧から同じチャットを開きます。現場・オープン・協力会社チャットにはLINEを追加できません。一覧の名前の下は最新メッセージ、本文は古い投稿が上・新しい投稿が下です。送受信のあったグループだけ最新表示を更新します。保存済み受信トークは閲覧専用として別に残ります。共有チャットのLINE送信名は氏名・ニックネーム・会社名から選択し、from SKOを付けます。参加中で受信先が未設定のグループは、マスターのチャットから「連携してトークを開く」を選び、通常SKOグループを選択または作成します。会社名・SKO名・LINE名を確認して追加した後、権限付きの受信トークを開きます。参加未確認や既存の連携先を確認できない場合は変更しません。LINEトークの「マスター権限」内に「チャット」「請求書」「単価設定」「月別の表」をまとめています。月別の表は左右のスワイプで対象月を切り替え、行を押して手入力修正できます。未保存の入力がある場合は保存してから月を切り替えます。チャットは連携済みグループの受信データ、請求書は月別の確認済み候補と保存履歴、単価設定はその過去月の履歴単価を扱います。請求書の「この月の単価設定」で同じグループ・月を開き、履歴小計を保存した後に請求書へ戻って確認できます。通常メンバーのトーク閲覧は従来どおりです。受信トークは最新の投稿位置から開き、上にスクロールして過去の投稿を確認できます。「参加済みグループ一覧」では、公式アカウントの参加・投稿を実際に受信したLINEグループ名を確認できます。新しい参加・投稿を受信すると一覧が増えます。以前の受信記録があるグループは再読み込みで参加状況を確認します。受信記録のない過去参加グループは次の投稿の受信が必要です。未連携のグループ一覧はマスターのみ確認できます。通常のSKOグループの新規作成時・参加者画面の「LINEトークを追加」から同じ一覧を選びます。現場グループ・オープンチャット・協力会社チャットは対象外です。追加先のメンバーはLINEグループ名から元の受信トークを閲覧でき、投稿は複製せず、共有チャットの新しいテキストはLINEへ送信できます。追加先からの閲覧に出勤表・請求書の管理権限は付与されません。管理者はLINEグループを連携からSKOトークを選び、連携文をコピーして公式アカウントが参加したLINEグループへ15分以内に送信します。送信後に再読み込みし、投稿したテキスト・投稿者・日時を確認します。保存済みトークは連携停止後も残ります。停止中・連携前の過去投稿や画像・動画・スタンプは取得しません。保存済み受信トークは閲覧専用です。マスター専用の履歴集計では保存データの対象月を確認し、実人数と延べ人工を分けて集計します。保存した履歴単価と人工・残業・手当を確認し、対象月の取引先・消費税・法定福利費を明示指定して正式請求書の下書きを作成します。過去履歴を現在の単価で自動計算せず、同じ月の重複作成を防ぎます。作成後の登録経費変更は履歴の請求書画面から金額を確認して更新できます。承認済み・確定済み・手動編集済みの下書きは変更しません。承認と発行は既存の請求書画面で行います。マスターの請求書・単価設定は保存履歴を確認する入口です。出勤表はマスターがONにした場合だけ通常ページに表示します。請求書と単価設定はマスター権限の中から開きます。出勤表の一般メンバー閲覧は本人の確認済み行だけです。管理者は対象月の投稿・過去履歴から候補を抽出し、作業員・現場・人工・時間・手当を確認修正してLINEノートの集計と照合します。変わっていない投稿の修正は再取込後も保持します。出勤の登録は署名後に既存の承認待ちへ、請求書は現場設定・会社税率の金額を確認後に通常の下書きへ保存します。既存の同日出勤や同月請求書は上書きしません。OFFでも保存データは削除せず、再ONで継続します。通常グループを先に作成した後でも、トーク機能（︙）またはグループ設定の「LINEトークを追加」から連携できます。グループ名・写真・メンバーはそのままです。LINEトークの入口には「請求書」「単価設定」を表示せず、マスター権限の中から開きます。「月別の表」からTXT・ZIPと受信データの再取込へ進めます。書き出しファイルを一度選び、2024年1月〜2026年9月の33ヶ月の月別候補を保存・入れ直しできます。各月の表を確認した後、正式現場名と1日・残業・早出・手当単価を同月の履歴へ保存し、既存書式の請求書下書きへ進みます。連携LINEの受信データも月別表を開く時に読み込みます。過去33ヶ月に加えて当月までの追加月を扱い、9月・10月の不足分をUTF-8のTXTファイル（5MB以下）で補充できます。既定は保存済み履歴を残した追加です。ファイルと受信投稿の一致が一対一なら表の行をまとめ、元の両出典と既存の修正を保持します。曖昧な重複は要確認です。今回の投稿がない月は変更しません。月内履歴の入替は明示的に切り替え、受信投稿を残します。受信データの更新と候補保存の後、各月の表を照合して請求書へ進みます。":
        "Talk in LINE Talk opens the shared chat list. Create from LINE Group selects a group joined by the official contact bot and creates a chat where SKO users can also type and send. LINE-origin groups appear only in the LINE list. Normal SKO groups created with a LINE source or linked later open the same chat from both lists. Site, open and partner-company chats cannot add LINE. Lists show the latest message; conversation messages run from older at the top to newer at the bottom. Only groups with sent or received events refresh their previews. Saved received talks remain separately available for reading. Shared-chat LINE sender names can use the registered name, nickname or company name followed by from SKO. For a joined group without a receiving destination, select Connect and Open Talk in the master's Chat entry, then choose or create a normal SKO group. Confirm the company, SKO group and LINE group before adding the link and opening permission-scoped received messages. Unverified participation or an unavailable existing link is not changed. Open Master Access in LINE Talk for Chat, Invoices and Unit Rates. Chat displays received data from linked groups. Invoices shows verified monthly candidates and saved history. Unit Rates sets historical rates for the selected past month. Unit Rates for This Month opens the same group and month; save the historical subtotal and return to Invoices to review it. Members retain their existing talk access. Received talks open at the latest post; scroll up to view older posts. Participating Groups lists LINE groups whose join events or posts were received by the official account. New join events and posts add groups automatically. Reload to check participation for groups with earlier received records. Groups without a received record need their next post to be received. Only the master administrator can view unlinked groups. Use Add LINE Talk when creating a normal SKO group or from its participants screen, then choose from the same list. Site, open and partner-company chats are excluded. Members of the linked SKO group can open the original received messages using the LINE group name. Messages are not copied, and The saved received-talk view is read-only; new shared-chat text can be sent to LINE. Linked viewing does not grant attendance or invoice management permissions. Administrators can also use the existing 15-minute connection-code flow. Saved received messages remain after stopping the connection. Earlier unreceived posts and attachments are not imported. Master-only historical aggregation separates unique people and total person-days. Review frozen historical rates, work, overtime and allowances, then explicitly choose the customer, tax and statutory welfare settings to create an invoice draft. Current rates are not automatically applied to history. Existing attendance and invoice approval permissions remain unchanged. After creating an ordinary group, add LINE from Talk functions (︙) or Group settings. The existing group keeps its name, photo and members. Invoices and Unit Rates are opened inside Master Access. Monthly Table provides month swiping, manual row corrections and reimport of received chat and TXT or ZIP data. Save input before switching months. Select one exported text file to save and reimport 33 monthly drafts from January 2024 through September 2026. Review each month's table, save official site names and daily, overtime, early-work and allowance rates with that month, then create a draft using the existing invoice form. Linked LINE posts are also read when a monthly table opens. In addition to the original 33 months, later months through the current month can be supplemented from a UTF-8 TXT file up to 5 MB. Supplement mode retains saved history. An unambiguous received/exported copy becomes one table row while retaining both sources and existing corrections. Ambiguous duplicates require review. Months without incoming posts are unchanged. Explicit month replacement retains received posts. Refresh and save candidates, then review each month before invoicing.",
    "LINEトークはサーバー側で利用可能と確認できる場合だけ表示します。利用停止中・確認失敗・ログイン状態が変わった場合は、LINE本文と最新表示を消し、通常のSKOチャットは引き続き利用できます。TestFlightと無料公開では一般利用者へ開放しません。 LINEトークの「トーク」は共有チャットの一覧を開きます。「LINEグループから作成」で公式窓口くんが参加中のLINEグループを選び、SKOからも入力・送信できるチャットを作成します。LINEから作成したものはLINE一覧のみ、SKOの通常グループ作成時または既存の通常グループへLINEを追加したものは両一覧から同じチャットを開きます。現場・オープン・協力会社チャットにはLINEを追加できません。一覧の名前の下は最新メッセージ、本文は古い投稿が上・新しい投稿が下です。送受信のあったグループだけ最新表示を更新します。保存済み受信トークは閲覧専用として別に残ります。トークの日付は吹き出しの上に小さく表示します。当日は省略し、同じ月は日、同じ年は月日、別の年は年月日を表示します。時刻はこれまでどおり確認できます。共有チャットのLINE送信名は氏名・ニックネーム・会社名から選択し、from SKOを付けます。参加中で受信先が未設定のグループは、マスターのチャットから「連携してトークを開く」を選び、通常SKOグループを選択または作成します。会社名・SKO名・LINE名を確認して追加した後、権限付きの受信トークを開きます。参加未確認や既存の連携先を確認できない場合は変更しません。LINEトークの「マスター権限」内に「チャット」「請求書」「単価設定」「月別の表」をまとめています。月別の表は左右のスワイプで対象月を切り替え、行を押して手入力修正できます。未保存の入力がある場合は保存してから月を切り替えます。チャットは連携済みグループの受信データ、請求書は月別の確認済み候補と保存履歴、単価設定はその過去月の履歴単価を扱います。請求書の「この月の単価設定」で同じグループ・月を開き、履歴小計を保存した後に請求書へ戻って確認できます。通常メンバーのトーク閲覧は従来どおりです。受信トークは最新の投稿位置から開き、上にスクロールして過去の投稿を確認できます。「参加済みグループ一覧」では、公式アカウントの参加・投稿を実際に受信したLINEグループ名を確認できます。新しい参加・投稿を受信すると一覧が増えます。以前の受信記録があるグループは再読み込みで参加状況を確認します。受信記録のない過去参加グループは次の投稿の受信が必要です。未連携のグループ一覧はマスターのみ確認できます。通常のSKOグループの新規作成時・参加者画面の「LINEトークを追加」から同じ一覧を選びます。現場グループ・オープンチャット・協力会社チャットは対象外です。追加先のメンバーはLINEグループ名から元の受信トークを閲覧でき、投稿は複製せず、共有チャットの新しいテキストはLINEへ送信できます。追加先からの閲覧に出勤表・請求書の管理権限は付与されません。管理者はLINEグループを連携からSKOトークを選び、連携文をコピーして公式アカウントが参加したLINEグループへ15分以内に送信します。送信後に再読み込みし、投稿したテキスト・投稿者・日時を確認します。保存済みトークは連携停止後も残ります。停止中・連携前の過去投稿や画像・動画・スタンプは取得しません。保存済み受信トークは閲覧専用です。マスター専用の履歴集計では保存データの対象月を確認し、実人数と延べ人工を分けて集計します。保存した履歴単価と人工・残業・手当を確認し、対象月の取引先・消費税・法定福利費を明示指定して正式請求書の下書きを作成します。過去履歴を現在の単価で自動計算せず、同じ月の重複作成を防ぎます。作成後の登録経費変更は履歴の請求書画面から金額を確認して更新できます。承認済み・確定済み・手動編集済みの下書きは変更しません。承認と発行は既存の請求書画面で行います。マスターの請求書・単価設定は保存履歴を確認する入口です。出勤表はマスターがONにした場合だけ通常ページに表示します。請求書と単価設定はマスター権限の中から開きます。出勤表の一般メンバー閲覧は本人の確認済み行だけです。管理者は対象月の投稿・過去履歴から候補を抽出し、作業員・現場・人工・時間・手当を確認修正してLINEノートの集計と照合します。変わっていない投稿の修正は再取込後も保持します。出勤の登録は署名後に既存の承認待ちへ、請求書は現場設定・会社税率の金額を確認後に通常の下書きへ保存します。既存の同日出勤や同月請求書は上書きしません。OFFでも保存データは削除せず、再ONで継続します。通常グループを先に作成した後でも、トーク機能（︙）またはグループ設定の「LINEトークを追加」から連携できます。グループ名・写真・メンバーはそのままです。LINEトークの入口には「請求書」「単価設定」を表示せず、マスター権限の中から開きます。「月別の表」からTXT・ZIPと受信データの再取込へ進めます。書き出しファイルを一度選び、2024年1月〜2026年9月の33ヶ月の月別候補を保存・入れ直しできます。各月の表を確認した後、正式現場名と1日・残業・早出・手当単価を同月の履歴へ保存し、既存書式の請求書下書きへ進みます。連携LINEの受信データも月別表を開く時に読み込みます。過去33ヶ月に加えて当月までの追加月を扱い、9月・10月の不足分をUTF-8のTXT・ZIPファイル（5MB以下）で補充できます。既定は保存済み履歴を残した追加です。ファイルと受信投稿の一致が一対一なら表の行をまとめ、元の両出典と既存の修正を保持します。曖昧な重複は要確認です。今回の投稿がない月は変更しません。月内履歴の入替は明示的に切り替え、受信投稿を残します。受信データの更新と候補保存の後、各月の表を照合して請求書へ進みます。":
        "LINE Talk is shown only after the server confirms availability. If access stops, verification fails or the account changes, LINE bodies and latest previews are cleared while ordinary SKO chat remains available. LINE Talk is not released to general users during TestFlight or the free public release. Talk in LINE Talk opens the shared chat list. Create from LINE Group selects a group joined by the official contact bot and creates a chat where SKO users can also type and send. LINE-origin groups appear only in the LINE list. Normal SKO groups created with a LINE source or linked later open the same chat from both lists. Site, open and partner-company chats cannot add LINE. Lists show the latest message; conversation messages run from older at the top to newer at the bottom. Only groups with sent or received events refresh their previews. Saved received talks remain separately available for reading. Shared-chat LINE sender names can use the registered name, nickname or company name followed by from SKO. For a joined group without a receiving destination, select Connect and Open Talk in the master's Chat entry, then choose or create a normal SKO group. Confirm the company, SKO group and LINE group before adding the link and opening permission-scoped received messages. Unverified participation or an unavailable existing link is not changed. Open Master Access in LINE Talk for Chat, Invoices and Unit Rates. Chat displays received data from linked groups. Invoices shows verified monthly candidates and saved history. Unit Rates sets historical rates for the selected past month. Unit Rates for This Month opens the same group and month; save the historical subtotal and return to Invoices to review it. Members retain their existing talk access. Received talks open at the latest post; scroll up to view older posts. Participating Groups lists LINE groups whose join events or posts were received by the official account. New join events and posts add groups automatically. Reload to check participation for groups with earlier received records. Groups without a received record need their next post to be received. Only the master administrator can view unlinked groups. Use Add LINE Talk when creating a normal SKO group or from its participants screen, then choose from the same list. Site, open and partner-company chats are excluded. Members of the linked SKO group can open the original received messages using the LINE group name. Messages are not copied, and The saved received-talk view is read-only; new shared-chat text can be sent to LINE. Linked viewing does not grant attendance or invoice management permissions. Administrators can also use the existing 15-minute connection-code flow. Saved received messages remain after stopping the connection. Earlier unreceived posts and attachments are not imported. Master-only historical aggregation separates unique people and total person-days. Review frozen historical rates, work, overtime and allowances, then explicitly choose the customer, tax and statutory welfare settings to create an invoice draft. Current rates are not automatically applied to history. Existing attendance and invoice approval permissions remain unchanged. After creating an ordinary group, add LINE from Talk functions (︙) or Group settings. The existing group keeps its name, photo and members. Invoices and Unit Rates are opened inside Master Access. Monthly Table provides month swiping, manual row corrections and reimport of received chat and TXT or ZIP data. Save input before switching months. Select one exported text file to save and reimport 33 monthly drafts from January 2024 through September 2026. Review each month's table, save official site names and daily, overtime, early-work and allowance rates with that month, then create a draft using the existing invoice form. Linked LINE posts are also read when a monthly table opens. In addition to the original 33 months, later months through the current month can be supplemented from a UTF-8 TXT file or a ZIP containing one history text, up to 5 MB. Supplement mode retains saved history. An unambiguous received/exported copy becomes one table row while retaining both sources and existing corrections. Ambiguous duplicates require review. Months without incoming posts are unchanged. Explicit month replacement retains received posts. Refresh and save candidates, then review each month before invoicing. Small dates appear above messages: today is omitted, other dates in this month show the day, dates in this year show month and day, and other years show year, month and day. Message times remain visible.",
    "マスター権限": "Master Access",
    "LINEマスター権限": "LINE Master Access",
    "マスター権限でログインしてください。": "Sign in with master access.",
    "マスター権限と接続を確認してください。": "Check master access and your connection.",
    "連携済みLINEグループの投稿者・日時・本文": "Sender, date and text from linked LINE groups",
    "月別の確認済み候補・保存履歴・正式下書き":
        "Verified monthly candidates, saved history and official drafts",
    "対象月の人工・残業・早出・手当の履歴単価":
        "Historical rates for labor, overtime, early work and allowances",
    "LINE単価設定": "LINE Unit Rates",
    "LINE月別請求書": "LINE Monthly Invoices",
    "確認済みの過去月候補へ単価を入力し、履歴小計として保存します。空欄は0円にしません。現在の現場単価・給与は変更しません。":
        "Enter rates for verified past-month candidates and save a historical subtotal. Blank rates are not treated as zero. Current site rates and payroll remain unchanged.",
    "対象月の確認済み候補と保存した履歴小計を確認します。単価は「単価設定」で入力します。正式下書きは保存履歴から開きます。":
        "Review verified monthly candidates and saved historical subtotals. Enter rates in Unit Rates. Open official drafts from saved history.",
    "LINE請求候補を確認・取込": "Review and Import LINE Invoice Candidates",
    "この月の単価設定": "Unit Rates for This Month",
    "確認済みの請求候補がありません。LINE請求候補を取り込み、照合して保存してください。":
        "No verified invoice suggestions. Import the LINE invoice suggestions, check them and save.",
    "表示できるLINEグループがありません。連携状態を確認してください。":
        "No available LINE groups. Check the link status.",
    "チャットは参加済み一覧からグループを選び、未連携の場合は通常SKOグループへ連携して受信データを開きます。未連携のグループを作成済みとして表示しません。請求書は対象月の確認済み候補と保存履歴を確認します。単価設定は過去月の人工・残業・早出・手当の単価を入力し、履歴小計として保存します。実人数と延べ人工は別です。保存は通常請求書の発行と別で、正式下書きは取引先と税・福利費を確認して作成します。現在の現場単価や給与は変更しません。月別の表は左右にスワイプして月を切り替え、行を押して手入力で修正します。書き出しTXT・ZIPと連携チャットの受信データを同じ月間表へ再取込できます。":
        "Chat opens the participating-group directory. Choose a group and link it to a normal SKO group if needed, then open received data. Unlinked groups are not shown as created. Invoices shows verified monthly candidates and saved history. Unit Rates saves past-month labor, overtime, early-work and allowance rates as a historical subtotal. Unique people and total labor days are distinct. Saving a subtotal does not issue an invoice. Confirm the customer, tax and welfare costs to create an official draft. Current site rates and payroll remain unchanged. Swipe left or right in Monthly Table to switch months, tap rows to edit them, and reimport exported TXT or ZIP history together with received chat into the same monthly draft.",
    "単価設定": "Unit Rates",
    "使い方": "Help",
    "受信トークを表示するSKOグループ": "SKO group for received messages",
    "新しい通常グループを作成": "Create a regular group",
    "連携してトークを開く": "Link and open messages",
    "既存の連携先・設定を確認してください。": "Check the existing link and its settings.",
    "LINEグループの連携・投稿者・日時・本文":
        "Link a LINE group and view its sender, date and text",
    '月別の表': 'Monthly Table',
    '月をスライド・手入力修正・チャットとTXT・ZIPの再取込':
        'Swipe months, edit rows and reimport chat, TXT or ZIP data',
    "一覧は名前の下に最新メッセージを2行まで表示し、更新日時を右上に表示します。未読は各トークとタブの赤い数字で確認でき、表示したメッセージは既読になります。グループ作成時に写真を選べます。参加中の作成者または既存の管理権限がある利用者は「グループ設定」の「写真を変更」から変更できます。写真未設定では標準アイコンを表示します。写真の保存が失敗した場合は再試行できます。友達の氏名をタップすると公開名・所属会社を確認して個別トークを開始できます。写真と会社名は承認済み友達の公開情報だけを取得し、取得不可では未確認と標準アイコンを表示します。個別トーク上部の検索は読み込み済み本文のみが対象です。結果を押すと元の発言へ移動します。ログイン利用者が変わると検索・公開プロフィール画面を閉じます。グループでは友達招待、承認/拒否、メンバー確認、脱退、メンバー追放ができます。グループを右スワイプするとピン留め・通知音、左スワイプすると非表示・削除を選べます。個別トークも右スワイプでピン留め・通知音を設定できます。個別トークを左スワイプして削除を確認すると、自分のこの端末の一覧から外します。相手の一覧・友達関係・メッセージは削除せず、友達から再開すると一覧へ戻ります。これらの一覧設定はログイン利用者ごとに保存します。ホームでチャットをOFFにしても保存済みの会話や設定は削除しません。現場タブには利用権限のある現場チャットが表示されます。個別トークやグループトークを開いた後でも、上部のタブを押すとそのタブの一覧へ戻れます。通常グループを先に作成した後でも、トーク機能（︙）またはグループ設定の「LINEトークを追加」から連携できます。グループ名・写真・メンバーはそのままです。本文は古い投稿が上、新しい投稿が下です。一覧には一番新しいメッセージを表示し、送受信のあったグループだけ更新します。":
        "Names appear above a two-line latest-message preview, with the update time at the upper right. Red number badges show unread messages for conversations and tabs, and messages become read when displayed. Choose a photo when creating a group. Participants who created the group or hold existing management permission can change it in Group Settings. Groups without a photo use the standard icon. Retry if saving the photo fails. Tap a friend's name to review their public name and company and start a direct chat. Only approved-friend public details are fetched; unavailable details use an unverified label and standard avatar. The search at the top of a direct conversation searches only loaded message bodies. Tap a result to return to its original message. Search and public-profile screens close when the signed-in user changes. Groups support invitations, acceptance or rejection, member lists, leaving and member removal. Swipe a group right for pinning or notification sounds, or left to hide or delete it. The Sites tab shows site chats you are permitted to access. After opening a direct or group chat, tap a tab at the top to return to that tab's list. After creating an ordinary group, add LINE from Talk functions (︙) or Group settings. The existing group keeps its name, photo and members. Messages run from older at the top to newer at the bottom. Lists show the latest message and refresh only the group with a sent or received event. Direct chats also support right-swipe pinning and notification sound settings. Confirming a left-swipe removal hides only this account's conversation on this device. It does not delete messages, friendship or the other person's list. Reopen the same chat from Friends to restore it. Turning off the Home chat entry retains conversations and local settings.",
    "個別トーク上部の検索で読み込み済み本文を探し、結果から元の発言へ戻る":
        "Search loaded message bodies at the top of a direct chat and tap a result to return to the original message.",
    "ホームに承認待ちボタンを置かなくても、通知センターの「要対応」から通知の説明を開き、対象の確認画面へ進めます。ホームの表示設定で保存済みの申請や承認機能は削除しません。複数現場の請求は退勤時の正式日報サインを根拠に取引会社ごとに1人工を集計し、新たな請求数量申請・承認は不要です。過去に保存された数量申請は履歴として保持します。請求書自体の承認印とは別の操作です。日報修正の通知は説明ページで流れを確認し、「開く」から対象の申請を表示します。申請の日付・現場・承認待ち／承認済み／却下済みを確認してください。承認担当者は会社で1〜3名を設定し、日報修正は設定された担当者のうち1名の承認で編集可能になります。通知の既読だけでは承認完了になりません。有給申請と現場共有も通知の対象だけを表示します。有給の承認済み・却下済みは操作できません。現場共有の対象が一覧にない場合は、完了済みまたは閲覧できない旨を表示し、別の現場へ案内しません。対象を切り替えた後は、前の対象への確認から承認・拒否を送信しません。承認・拒否の処理中はお待ちください。通信が途切れた場合は、自動で再送せず、一覧を再読み込みして状態を確認してください。":
        "Open Needs attention in the notification center to review a notice and open its target. Hiding a Home button does not remove saved requests or approval features. Billing for multiple sites uses the signed final daily report to count one man-day per customer, without a separate quantity request. Earlier quantity requests remain in history. Invoice approval stamps are a separate operation. For daily report corrections, check the date, site and pending, approved or rejected status. The company assigns one to three approvers; one assigned approver can authorize editing. Reading a notice does not approve it. Leave and site-share notices display only their target. Resolved leave requests cannot be decided again. Missing shares are shown as resolved or inaccessible without opening another site. After changing the target, an earlier confirmation cannot approve or reject the previous share. Wait while a decision is being processed. If the connection is interrupted, reload the list to check its state; decisions are not resent automatically.",
    "経費入口の白いカードにある「開く」から、本人の申請履歴または全員の申請・振り分けへ進みます。一覧は書類登録と同じ白いカードで表示します。本人の変更可能な申請には「編集」「削除」を表示し、詳細からも操作できます。「削除」は確認後に取り下げとして保存し、履歴は保持します。精算方法が未設定の場合は「精算方法：未設定」、却下等で残っている以前の設定は「前回の精算設定」と区別します。全員一覧では申請内容・金額・利用日・申請者を確認し、承認または却下を選びます。承認は負担先、精算方法、任意メモ、最終確認の順に進み、最後の「確定」でまとめて保存します。却下は理由メモと最終確認へ進みます。負担先は自社・下請け会社・取引会社・その他から選び、外部会社は登録済みの会社を指定します。精算方法は支払済み（対象外）・現金精算・給与精算・立替精算を区別します。キャンセルでは変更しません。確定後は詳細で承認状態・負担先・精算方法・メモを確認でき、「内容を修正」「履歴を確認」「一覧に戻る」を使えます。内容修正では再承認が必要です。確定済み帳票に使われた経費は変更できません。精算対象月は申請月、取引会社などへの原額請求は利用月です。給与計算・給与明細への接続状態とは別に扱います。利用月・負担先・承認状態で絞り込み、申請者名から本人の一覧を開けます。「すべて」は全状態の履歴です。承認済み件数・金額は支払済額ではありません。通信結果が不明な場合は同じ内容で再確認してください。帳票の経費申請明細には日付・申請者・内容・承認と振り分け・申請額を表示し、申請IDは表示しません。":
        "Use Open on the white expense entry cards to access your claims or everyone's claims and allocation. Lists use the same white cards as document registration. Editable personal claims show Edit and Delete, also available in details. After confirmation, Delete withdraws the claim and preserves its history. Unset settlement is labeled Settlement method: Not set; prior settings on rejected claims are identified as Previous settlement setting. Review the expense details, amount, incurred date and applicant, then choose approve or reject. Approval proceeds through burden, settlement method, optional memo and final review. Confirm saves the decision together. Rejection proceeds to a reason memo and final review. Choose own company, subcontractor, customer or other; external burdens require a registered company. Paid (excluded), cash, payroll and advance are distinct settlement methods. Cancel leaves the expense unchanged. The confirmed detail shows status, burden, settlement and memo, with Edit details, View history and Back to list. Editing requires approval again. Expenses used in finalized documents cannot be changed. Settlement uses the application month; original-cost recovery from another company uses the incurred month. This is separate from payroll calculation and payslip integration. Filter by incurred month, burden and status, or open an applicant's list from their name. All contains every status. Approved counts and amounts are not paid totals. If a network result is uncertain, retry the same details. Expense supplements show the date, applicant, description, approval and allocation, and requested amount. Application IDs are not displayed.",
    "請求書が0件の場合は「一覧を再読み込み」で保存済みの請求書を確認します。複数現場の請求は退勤時の正式日報のサインを根拠にします。途中の訪問日報だけでは確定しません。同じ日に同じ取引会社を複数現場で訪問しても1人工、異なる取引会社は会社ごとに1人工です。別の請求数量申請・承認は不要です。退勤署名・訪問先・登録単価を確認できない場合は請求額を未確定と表示します。請求書の承認印は別の確認操作です。退勤日報や単価を確認した後、一覧を再読み込みしてください。請求書は預け済みの「御請求書」テンプレートを基準にA4縦で表示します。明細は「作業所名 / 工事内容 / 数量 / 単価 / 請求金額」で、出勤実績がある現場ごとに正式名称を表示します。請求書用の残業単価・早出単価は現場管理で個別に登録し、給与計算用単価とは分けて管理します。手当は出勤データに登録された実際の手当名を「（手当名）」として表示し、現場管理の同名手当単価を使います。明細は35行を基本とし、外側に印刷余白を確保します。確認印は氏名を表示せず印影のみ表示し、会社角印は登録会社名から採用済み角印案Aで自動生成します。承認者は1〜3名を設定でき、1名でも承認を完了できます。プレビュー下部の「承認履歴・印影設定」で自分の承認を取り消して再承認し、印影の日付を手動指定または会社設定に戻せます。会社設定の日付は締め日・実際の承認日・日付なしから選び、実際の承認日時と履歴は変更しません。請求書の確認・承認印の名字は、承認待ちの本人が「承認印に表示する名字」で明示入力します。新しい承認時に名字を固定し、名字のみの円印を表示します。氏名・承認日時・役割と過去の承認印は変更しません。未設定・未導入の印影は従来表示を保持し、姓名を推測分割しません。設定が利用できるまで待つ必要があります。請求金額枠と確認印枠は隣り合う独立した枠とし、請求金額枠は請求先名の直下へ配置します。下部の「お支払約定日」と「金額」は同じ横幅で表示します。プレビュー・PDF・印刷・共有は同じ帳票生成を使います。PDFの画面表示に失敗した場合は「再試行」を押せます。生成済みPDFがある場合は、画面表示に失敗しても下の印刷・保存共有ボタンから同じPDFを開けます。プレビューは2本指で拡大縮小、拡大後はドラッグ移動できます。プレビューの「保存・共有」から、iPhoneでは「ファイルに保存」を選ぶと表示中のPDFを保存できます。根拠や請求設定の確認待ちは「未確定」と表示し、0円で確定した請求書と区別します。未確定の請求書を含む年間合計も未確定です。 未確定の月次請求書は、未保存でも注文請書を2ページ目に自動生成します。初期の承諾日は対象月の前月末、注文書日は前月15日です。「注文請書」で日付・文面を変更して保存できます。保存済み別添を優先し、別添のない確定済み帳票へは自動追加しません。請求書設定の「注文請書の設定」は新規別添の既定文面です。保存済み別添と確定済み帳票は設定変更で書き換えません。プレビューの長い説明は「表示・保存の案内」を押すと開けます。案内を閉じると請求書を広く表示できます。":
        "Multiple-site billing uses the signed formal checkout report. Intermediate visit reports alone do not finalize billing. Each worker/day/customer is billed for one man-day, including several sites or revisits for the same customer; different customers are billed separately. No additional billing-quantity submission or approval is required. Missing checkout signatures, visit evidence or registered rates leave the amount unconfirmed. Invoice seal approval is a separate confirmation. If no invoices are shown, Reload list reads saved invoices again.  Invoices use the supplied adopted Invoice template in A4 portrait format. Detail columns are Site / Work Description / Quantity / Rate / Amount, with the official name shown for each site with attendance. Invoice overtime and early-work rates are registered separately in Site Management from payroll rates. Allowances use the actual allowance names saved with attendance, shown in parentheses, and the matching site allowance rates. The base layout has 35 detail rows with outer print margins. Confirmation areas show stamps without a separate name label. The company seal is generated dynamically from the registered company name in the adopted seal design. Assign 1–3 approvers; one approver can complete approval. Approval History and Stamp Settings below the preview let you cancel and reapprove your own approval, specify a display date manually or return to the company policy. Company date options are closing date, actual approval date or no date; actual approval timestamps and history remain unchanged. The amount and confirmation-stamp boxes are adjacent independent boxes, with the amount directly below the client name. Payment Due Date and Amount at the bottom have equal widths. Preview, PDF, printing and sharing use the same report generator. If rendering fails, select Retry. When a PDF has been generated, the Print or Save and share buttons below can still open the same PDF even if the preview fails. Pinch to zoom and drag the zoomed preview. Pending approvers explicitly enter the surname shown on their own invoice seal. A new approval fixes the surname in a snapshot and renders a surname-only circle. Full names, actual timestamps, roles and previous seals remain unchanged. Unconfigured or unavailable seals retain their existing display; names are never guessed or split. Surname configuration requires server readiness. Choose Save / Share in the preview, then Save to Files on iPhone to save the displayed PDF. Unconfirmed sources are distinct from a genuine zero total; annual totals remain unconfirmed if any included invoice is unconfirmed. After checking checkout reports and rates, reload the list. Draft monthly invoices automatically include an unsaved order acknowledgement as page two. Its initial acceptance date is the last day of the previous month relative to the target month; the order date defaults to the fifteenth of the previous month. Review dates and wording in Order Acknowledgement and save any changes. Saved appendices take precedence; finalized invoices without an appendix keep their original output. Defaults do not rewrite saved attachments or finalized documents. Tap Display and saving guide to expand the longer preview instructions. Close the guide to give the invoice more screen space.",
    "経費入口の白いカードにある「開く」から、本人の申請履歴または全員の申請・振り分けへ進みます。一覧は書類登録と同じ白いカードで表示します。本人の変更可能な申請には「編集」「削除」を表示し、詳細からも操作できます。「削除」は確認後に取り下げとして保存し、履歴は保持します。精算方法が未設定の場合は「精算方法：未設定」、却下等で残っている以前の設定は「前回の精算設定」と区別します。全員一覧では申請内容・金額・利用日・申請者を確認し、承認または却下を選びます。承認は負担先、精算方法、任意メモ、最終確認の順に進み、最後の「確定」でまとめて保存します。却下は理由メモと最終確認へ進みます。負担先は自社・下請け会社・取引会社・その他から選び、外部会社は登録済みの会社を指定します。精算方法は給与精算・現金精算・支払済み（対象外）の3択です。キャンセルでは変更しません。確定後は詳細で承認状態・負担先・精算方法・メモを確認でき、「内容を修正」「履歴を確認」「一覧に戻る」を使えます。内容修正では再承認が必要です。確定済み帳票に使われた経費は変更できません。精算対象月は申請月、取引会社などへの原額請求は利用月です。給与計算・給与明細への接続状態とは別に扱います。利用月・負担先・承認状態で絞り込み、申請者名から本人の一覧を開けます。「すべて」は全状態の履歴です。承認済み件数・金額は支払済額ではありません。通信結果が不明な場合は同じ内容で再確認してください。帳票の経費申請明細には日付・申請者・内容・承認と振り分け・申請額を表示し、申請IDは表示しません。新しい経費は申請日時の新しい順に表示します。下請け会社・取引会社を選ぶと、次のポップアップで登録会社を選択します。費用の負担先に関係なく、精算方法は同じ3択から選べます。":
        "Use Open on the white expense entry cards to access your claims or everyone's claims and allocation. Lists use the same white cards as document registration. Editable personal claims show Edit and Delete, also available in details. After confirmation, Delete withdraws the claim and preserves its history. Unset settlement is labeled Settlement method: Not set; prior settings on rejected claims are identified as Previous settlement setting. Review the expense details, amount, incurred date and applicant, then choose approve or reject. Approval proceeds through burden, settlement method, optional memo and final review. Confirm saves the decision together. Rejection proceeds to a reason memo and final review. Choose own company, subcontractor, customer or other; external burdens require a registered company. Choose payroll settlement, cash settlement or already paid, independently of the allocation. Cancel leaves the expense unchanged. The confirmed detail shows status, burden, settlement and memo, with Edit details, View history and Back to list. Editing requires approval again. Expenses used in finalized documents cannot be changed. Settlement uses the application month; original-cost recovery from another company uses the incurred month. This is separate from payroll calculation and payslip integration. Filter by incurred month, burden and status, or open an applicant's list from their name. All contains every status. Approved counts and amounts are not paid totals. If a network result is uncertain, retry the same details. New applications appear first by submission time. Choosing Subcontractor or Customer opens a separate registered-company picker. For every allocation, choose exactly one of payroll settlement, cash settlement or already paid. Advance settlement remains in historical records but is not offered for new decisions.",
    "経費入口の白いカードにある「開く」から、本人の申請履歴または全員の申請・振り分けへ進みます。一覧は書類登録と同じ白いカードで表示します。本人の変更可能な申請には「編集」「削除」を表示し、詳細からも操作できます。「削除」は確認後に取り下げとして保存し、履歴は保持します。精算方法が未設定の場合は「精算方法：未設定」、却下等で残っている以前の設定は「前回の精算設定」と区別します。全員一覧では申請内容・金額・利用日・申請者を確認し、承認または却下を選びます。承認は負担先、精算方法、任意メモ、最終確認の順に進み、最後の「確定」でまとめて保存します。却下は理由メモと最終確認へ進みます。負担先は自社・下請け会社・取引会社・その他から選び、外部会社は登録済みの会社を指定します。精算方法は給与精算・現金精算・支払済み（対象外）の3択です。キャンセルでは変更しません。確定後は詳細で承認状態・負担先・精算方法・メモを確認でき、「内容を修正」「履歴を確認」「一覧に戻る」を使えます。内容修正では再承認が必要です。確定済み帳票に使われた経費は変更できません。精算対象月は申請月、取引会社などへの原額請求は利用月です。給与計算・給与明細への接続状態とは別に扱います。利用月・負担先・承認状態で絞り込み、申請者名から本人の一覧を開けます。「すべて」は全状態の履歴です。承認済み件数・金額は支払済額ではありません。通信結果が不明な場合は同じ内容で再確認してください。帳票の経費申請明細には日付・申請者・内容・承認と振り分け・申請額を表示し、申請IDは表示しません。新しい経費は申請日時の新しい順に表示します。下請け会社・取引会社を選ぶと、次のポップアップで登録会社を選択します。費用の負担先に関係なく、精算方法は同じ3択から選べます。通知が利用可能な場合は、申請時に管理者・承認担当へ、振り分けの確定後に申請者へお知らせします。通知から対象の申請内容や確定時の負担先・精算方法を確認できます。通知を開いただけでは承認や支払いを行いません。確定時の通知と現在の申請状態は区別して確認してください。":
        "Use Open on the white expense entry cards to access your claims or everyone's claims and allocation. Lists use the same white cards as document registration. Editable personal claims show Edit and Delete, also available in details. After confirmation, Delete withdraws the claim and preserves its history. Unset settlement is labeled Settlement method: Not set; prior settings on rejected claims are identified as Previous settlement setting. Review the expense details, amount, incurred date and applicant, then choose approve or reject. Approval proceeds through burden, settlement method, optional memo and final review. Confirm saves the decision together. Rejection proceeds to a reason memo and final review. Choose own company, subcontractor, customer or other; external burdens require a registered company. Choose payroll settlement, cash settlement or already paid, independently of the allocation. Cancel leaves the expense unchanged. The confirmed detail shows status, burden, settlement and memo, with Edit details, View history and Back to list. Editing requires approval again. Expenses used in finalized documents cannot be changed. Settlement uses the application month; original-cost recovery from another company uses the incurred month. This is separate from payroll calculation and payslip integration. Filter by incurred month, burden and status, or open an applicant's list from their name. All contains every status. Approved counts and amounts are not paid totals. If a network result is uncertain, retry the same details. New applications appear first by submission time. Choosing Subcontractor or Customer opens a separate registered-company picker. For every allocation, choose exactly one of payroll settlement, cash settlement or already paid. Advance settlement remains in historical records but is not offered for new decisions. Where notifications are available, a submission notifies administrators and assigned expense reviewers; final allocation confirmation notifies the applicant. Open the notice to review the exact application or confirmed allocation and settlement method. Opening it does not approve or pay an expense. Distinguish the confirmed result at notification time from the current application state.",
    "社内・取引先の書類項目を追加・編集・表示設定":
        "Add, edit, show or hide internal and client document requirements",
    "必要書類を非表示": "Hide document requirement",
    "必要書類を表示": "Show document requirement",
    "書類登録の一覧に再表示します。": "Show this item in document registration again.",
    "書類登録の一覧から外します。提出済みデータと写真は保持します。":
        "Hide this item from document registration. Submitted data and photos are retained.",
    "「必要書類を追加」では全用途の登録済み一覧から選びます。他の用途の書類を選ぶと同じ項目を両方で共用します。新しい名称だけ「新しい書類を登録」から作成します。管理者・サブ管理者は「従業員データ編集」で検索・選択し、提出済みの状態と写真を確認・編集します。写真の削除は保存済み履歴を保持します。「必要書類設定」では項目の用途に「自社・取引会社で共用」を選べます。同じ項目・登録・写真を両方で参照し、本人の登録は1回です。取引会社へ自動送信はされません。既に同名の項目が二つある場合は、保存済み写真と期限を確認して使う項目を共用にし、不要な項目は一覧から外します。既存の提出済みデータ・写真・送信済み帳票は保持します。項目の追加・編集と表示・非表示の切り替えができます。非表示の項目は本人の書類登録には表示しません。管理側の必要書類設定では非表示の項目も確認でき、「表示」で戻せます。非表示にしても提出済みデータと写真は保持します。本人は自分の書類を登録します。本人と管理側の社員書類は同じカードで表示します。画面下の「書類を登録」から項目を選んで登録できます。書類は登録済みの画像・PDFだけを表示し、0枚は「登録なし」、1枚は1枚、実際に2枚あれば2枚を表示します。サムネイルを押すとその場で拡大できます。「登録」または「確認・編集」から既存の登録画面を開きます。追加添付は詳細で確認でき、管理者の削除は詳細画面から行います。保存済み写真は個別にプレビューできます。写真を選択・確定しただけでは未保存です。登録画面で保存してください。":
        "Select an existing document when adding a requirement. Sharing a document between internal and customer purposes reuses the same item, saved photos and expiry dates. Register a new document only for a new name. In Required document settings, choose Show or Hide. Hidden items stay in these management settings and can be shown again, but are not offered in employees’ document registration. Submitted data, photos and previously sent documents are retained. Shared documents require one employee registration and are not automatically sent to customers. Employees register their own documents. Preview existing images or PDFs from their thumbnails. Selecting photos alone does not save them; save from the registration screen.",
    '表示': 'Show',
    '非表示': "Hide",
    "「必要書類を追加」では全用途の登録済み一覧から選びます。他の用途の書類を選ぶと同じ項目を両方で共用します。新しい名称だけ「新しい書類を登録」から作成します。管理者・サブ管理者は「従業員データ編集」で検索・選択し、提出済みの状態と写真を確認・編集します。写真の削除は保存済み履歴を保持します。「必要書類設定」では項目の用途に「自社・取引会社で共用」を選べます。同じ項目・登録・写真を両方で参照し、本人の登録は1回です。取引会社へ自動送信はされません。既に同名の項目が二つある場合は、保存済み写真と期限を確認して使う項目を共用にし、不要な項目は一覧から外します。既存の提出済みデータ・写真・送信済み帳票は保持します。項目の追加・編集と表示・非表示の切り替えができます。非表示の項目は本人の書類登録には表示しません。管理側の必要書類設定では非表示の項目も確認でき、「表示」で戻せます。非表示にしても提出済みデータと写真は保持します。本人は自分の書類を登録します。本人と管理側の社員書類は同じカードで表示します。画面下の「書類を登録」から項目を選んで登録できます。書類は登録済みの画像・PDFだけを表示し、0枚は「登録なし」、1枚は1枚、実際に2枚あれば2枚を表示します。サムネイルを押すとその場で拡大できます。「登録」または「確認・編集」から既存の登録画面を開きます。追加添付は詳細で確認でき、管理者の削除は詳細画面から行います。保存済み写真は個別にプレビューできます。写真を選択・確定しただけでは未保存です。登録画面で保存してください。登録後の保存済み写真の並べ替え・一覧からの削除、有効期限と備考の変更は申請として送信し、承認されるまで正式な書類は保持します。新しい写真の変更申請は準備中です。必要書類の「変更申請一覧」では社員名・書類名と変更前後を確認し、承認または理由を添えて却下します。対象情報を確認できない場合は承認できません。提出確認・原本確認は内容変更と区別します。通信結果が不明な場合は、保存した申請の結果を再確認してください。機能の準備が整っていない場合、登録済み内容を直接変更しません。":
        "Select an existing document when adding a requirement. Sharing a document between internal and customer purposes reuses the same item, saved photos and expiry dates. Register a new document only for a new name. In Required document settings, choose Show or Hide. Hidden items stay in these management settings and can be shown again, but are not offered in employees’ document registration. Submitted data, photos and previously sent documents are retained. Shared documents require one employee registration and are not automatically sent to customers. Employees register their own documents. Preview existing images or PDFs from their thumbnails. Selecting photos alone does not save them; save from the registration screen. Changes to saved photo order or removal, expiry dates and notes are submitted for approval; official documents remain unchanged until approval. New-photo change submissions are being prepared. In the change request list, verify the employee, document and before/after contents, then approve or reject with a reason. Unidentified targets cannot be approved. Submission and original-document verification are separate from content edits. If a network result is uncertain, check the retained request again. When the service is unavailable, saved content is not edited directly.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・天気カード・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。請求書の通知では対象の請求書と対象月を確認し、「請求書を開く」で帳票へ進みます。金額が未確定、または出力の準備が整っていない間は帳票を開けません。対象が見つからない場合は他の請求書を表示しません。帳票の承認情報を読み込めない場合は、帳票を表示せず再読み込みをご案内します。解消しない場合は管理者へ確認してください。アプリを離れたりログイン状態が変わったりすると、請求書のプレビューと確認画面を閉じます。戻ったら通知から対象を確認してください。既に送信した承認・保存の結果は、履歴を確認してください。すべての通知はタップすると本文と説明を開けます。リンクがない通知や、対象を開けない通知も内容を確認できます。関連画面が利用できる場合だけ「開く」を表示します。対象が不明な場合、別の申請や一覧へ置き換えません。リンクのない通常のお知らせは本文を表示すると既読になります。通知を開いただけでは承認や支払いは行いません。アプリを離れたりログイン状態が変わった場合は、通知一覧から開き直してください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button, Weather card or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "通知一覧を開き直してください。": "Reopen the notification list.",
    "通知の既読状態を保存できませんでした。": "The read status could not be saved.",
    "操作結果を確認できません。通知の内容を確認し、もう一度お試しください。":
        "The result could not be confirmed. Review the notice and try again.",
    "既存の支給枠・控除枠の見出し下に、時間単位・日単位・月単位のタブがあります。初期表示は月単位です。PC・鉄骨などの手当1〜3は支給の日単位で設定し、勤怠でその手当を選択した日数に応じて支給します。「手当1〜3を登録」で保存します。家族手当・交通費は固定枠ではなく月単位の追加支給として名称変更・追加・削除できます。既存金額は月単位の同名項目へ合算して引き継ぎ、登録時に旧固定分を残して二重加算しません。時間数は対象月に明示入力するか、登録済み残業・早出・夜間時間を選びます。日単位は同じ日の複数現場を1日と数える実出勤日数で、人工数ではありません。月単位は月1回です。選んだ月から条件が有効になり、従来の直接金額は保持します。時間数の未入力は計算保留で、確定済み給与は変更しません。社員を選び、日給・時給・月給の青いタブで給与形態を選択して単価を入力します。残業・早出・夜勤・休日の単価と計算式は「詳細設定」を開いて確認します。支給・控除はタブで切り替えます。支給・控除の時間単位・日単位・月単位は、画面下部に固定表示される「追加」「登録」で操作します。月単位は従来の月額支給・控除を扱い、時間・日単位は対象月の条件を保存して給与を再計算します。保存した支給額・控除額は給料明細へ反映します。タブを切り替えても入力中の内容は保持します。最終更新日はヘッダー右側で確認できます。控除の月単位は、所得税・雇用保険・健康保険・厚生年金保険・介護保険・住民税の順に固定枠を表示し、その下に追加・名称変更・削除できる控除を並べます。固定枠には給料明細と同じ自動計算結果を表示し、必要な項目だけ手入力で修正できます。「税・保険料を登録」で対象月の修正額を保存し、給料明細へ反映します。0円も手入力修正として有効です。「自動計算に戻す」で修正を解除できます。保険料の修正は所得税の計算にも反映します。「計算式・設定」から個人の加入条件・標準報酬・扶養人数や会社の登録料率を確認できます。未設定・未計算は0円とせず計算待ちです。住民税は通知書の各月額を確認して入力します。原則として毎年6月の給与から切り替わります。6月と7月以降の金額が異なる場合は開始月を分けて登録します。登録額は次の変更開始月まで継続し、「住民税だけ保存」で変更します。以前の社会保険一括額は個別条件を設定するまで保持し、推測で内訳へ分割しません。残業=基準時給×1.25、早出=基準時給×1.25、夜勤=日額換算×1.5、休日出勤=日額換算×1.35、休日夜勤=日額換算×1.6を初期式とし、倍率・1日時間を変更保存できます。日給の場合は日額÷1日時間から時給換算、時給の場合は同じ倍率体系を直接適用します。単価欄へ1円以上を直接入力すると自動値より優先し、0円は自動計算です。追加支給/控除は名称変更・追加・削除でき、0円は給与明細に非表示です。給料日・締め日・確認者は会社データの共通設定を参照します。月給では月固定給と計算用の日額基準を分けて登録します。登録済みの手動単価を確認し、保存後に再計算された給与明細を確認してください。有給1日分は日給では登録日給、時給では初期値が時給×8時間で手動変更可能です。月給では設定した1日分の給与額を内訳に使い、基本月給に加算せず有給取得で減額しません。サーバー準備待ちと表示された場合は自動計算を利用できません。承認済みで勤務実績と重ならない有給だけを計算し、確定済み給与は変更しません。本人の計算条件が未設定の場合は控除欄上部に表示します。保険料の空欄は0円ではありません。「本人の計算条件を確認」から加入条件・標準報酬月額を確認してください。保存済み金額は保持し、取得失敗は未設定と区別します。編集中や保存結果の確認待ちは条件画面へ移動できません。別の月の通常の月額支給は「保存済みの月額を参考に新しく追加」から名称・金額を参考入力できます。「この月に新しく追加」で編集欄へ入れ、対象月を登録するまで保存しません。対象月に同じ名前・区分・単位の項目がある場合は重ねて追加せず、その項目を編集します。基本給に含める支給や共通の0円枠はこの操作の対象ではありません。継続中の月額を終了する場合は、終了する勤務月の対象項目を0円で登録します。":
        "Below the Payments and Deductions headings are Hour, Day and Month tabs; Month opens initially. Allowances 1–3, such as PC and steel-frame work, are configured under Payments / Day and paid for the attendance dates on which they are selected. Use Save allowances 1–3. Family and commuting allowances are editable monthly additional payments, not fixed fields. Existing amounts carry over into same-named monthly items without retaining and adding the old fixed amounts again. For hourly items, enter the month's hours explicitly or select recorded overtime, early-start or night hours. Daily items use actual attendance dates, counting multiple sites on one day once; this is separate from person-days. Monthly items apply once a month. Conditions take effect from the selected month, while existing directly entered amounts are retained. Missing hours leave the calculation pending. Finalized payroll is unchanged. Select an employee, choose the blue Daily, Hourly or Monthly pay tab and enter the rate. Open Detailed settings for overtime, early-start, night-work and holiday rates and formulas. Switch between Payments and Deductions. Use the fixed Add and Register buttons at the bottom for Hour, Day and Month. Month handles the existing monthly payments and deductions; Hour and Day save conditions for the selected month and recalculate payroll. Saved payments and deductions appear on payslips. Unsaved input is retained when switching tabs. The last update date appears at the right of the header. Monthly deductions show fixed fields in this order: income tax, employment insurance, health insurance, employees' pension insurance, nursing care insurance and residence tax. Editable additional deductions follow. Fixed fields show the same automatic amounts as payslips; manually correct only the items needed. Use Save taxes and insurance to save corrections for the selected month and apply them to payslips. JPY 0 is a valid manual correction. Restore automatic calculation clears corrections. Insurance corrections also update income tax. Formulas and settings shows personal enrollment conditions, standard remuneration, dependant counts and company rates. Unset or uncalculated amounts remain pending rather than becoming zero. Enter residence tax from each month's official notice. Changes normally start with June payroll. If June differs from July onward, register separate effective months. Each amount continues until the next effective month; use Save residence tax only to change it. Previous combined social-insurance amounts are retained until individual conditions are configured, without an assumed breakdown. Initial formulas are overtime = base hourly rate × 1.25, early start = base hourly rate × 1.25, night work = daily equivalent × 1.5, holiday work = daily equivalent × 1.35, and holiday night work = daily equivalent × 1.6. Multipliers and hours per day can be changed and saved. Daily pay is converted to an hourly base by dividing by hours per day; hourly pay uses the same multipliers directly. A directly entered rate of JPY 1 or more takes priority over the automatic value; JPY 0 means automatic calculation. Additional payments and deductions can be renamed, added or deleted; zero-valued items are hidden on payslips. Pay dates, closing dates and reviewers come from Company data. Monthly pay stores the fixed monthly salary separately from the daily calculation basis. Review saved manual rates, then check the recalculated payslip after saving. One day of paid leave uses the registered daily wage for daily pay; for hourly pay, the default is hourly rate × 8 hours and can be changed manually. Monthly pay uses the configured daily amount for the breakdown without adding it to the basic monthly salary or reducing salary for paid leave. Automatic calculation is unavailable while server setup is pending. Only approved paid leave that does not overlap work records is calculated, and finalized payroll stays unchanged. Missing personal calculation conditions are shown above Deductions. A blank insurance amount does not mean JPY 0. Use Check personal calculation conditions to review enrollment and standard monthly remuneration. Saved amounts are retained, and retrieval failures are distinguished from missing settings. Finish editing and resolve uncertain save results before opening the conditions screen. For ordinary monthly earnings from another month, use Add new items using saved monthly amounts as a reference to prefill the name and amount. Add new items to this month places them in the editor; nothing is saved until you register the target month. If the same name, section and unit already exist in the target month, edit that item instead of adding it again. Earnings included in basic pay and common zero-value slots are excluded from this operation. To end an ongoing monthly amount, register zero for that item in the work month where it ends.",
    "支払証明書設定の日給/時給、残業・早出・夜勤・休日系の計算式、名称自由の手当、福利厚生費率、消費税率を使って自動計算します。登録済みの協力会社は出勤がなくても当月の空欄プレビューを開けます。プレビューだけでは出勤・支払記録は保存しません。設定プレビューと本帳票は同じPDF生成ロジックです。プレビューの「保存・共有」から、iPhoneでは「ファイルに保存」を選ぶと表示中のPDFを保存できます。 月次帳票のプレビューにある「注文書」で、当月の下請け会社向け短期工事契約を編集し、「保存して添付」で2ページ目に入れます。経費明細はその後に続きます。差引方式に対応した支払証明書は、会社・本人・帳票の対応状況を確認して経費を差し引きます。未対応の保存済み帳票を自動で反転しません。支払証明書設定の「注文書の設定」で工事名・工事場所・特記事項を保存すると、新規注文書へ反映します。空欄の工事名は元帳票の件名を使います。保存済みの別添は各帳票で確認・編集して保存してください。発行日・税額・会社情報を確認し、工事の許可要否や責任条項は自動判定しません。":
        "Calculations use registered payment rates, formulas, allowances, welfare and tax rates. Registered partner companies can preview the current month without saving attendance or payment records. Preview, printing and sharing use the same PDF generation logic. Use Save / Share and Save to Files on iPhone. Edit the monthly subcontract order and choose Save and Attach to include it before expense details. Supported payment certificates verify company, actor and document capability before deducting expenses. Existing unsupported documents are not automatically reversed. Save the work name, work location and notes in Order Settings to apply them to new orders. A blank work name uses the source subject. Review, edit and save existing attachments individually. Confirm the issue date, tax and company details; construction permissions and liability are not determined automatically. The company seal overlaps the right end of the final company-name line, with long names wrapped inside the party column. Available saved representative and company information is displayed without guessing missing details.",
    "請求書が0件の場合は「一覧を再読み込み」で保存済みの請求書を確認します。複数現場の請求は退勤時の正式日報のサインを根拠にします。途中の訪問日報だけでは確定しません。同じ日に同じ取引会社を複数現場で訪問しても1人工、異なる取引会社は会社ごとに1人工です。別の請求数量申請・承認は不要です。退勤署名・訪問先・登録単価を確認できない場合は請求額を未確定と表示します。請求書の承認印は別の確認操作です。退勤日報や単価を確認した後、一覧を再読み込みしてください。請求書は預け済みの「御請求書」テンプレートを基準にA4縦で表示します。明細は「作業所名 / 工事内容 / 数量 / 単価 / 請求金額」で、出勤実績がある現場ごとに正式名称を表示します。請求書用の残業単価・早出単価は現場管理で個別に登録し、給与計算用単価とは分けて管理します。手当は出勤データに登録された実際の手当名を「（手当名）」として表示し、現場管理の同名手当単価を使います。明細は35行を基本とし、外側に印刷余白を確保します。確認印は氏名を表示せず印影のみ表示し、会社角印は登録会社名から採用済み角印案Aで自動生成します。承認者は1〜3名を設定でき、1名でも承認を完了できます。プレビュー下部の「承認履歴・印影設定」で自分の承認を取り消して再承認し、印影の日付を手動指定または会社設定に戻せます。会社設定の日付は締め日・実際の承認日・日付なしから選び、実際の承認日時と履歴は変更しません。請求書の確認・承認印の名字は、承認待ちの本人が「承認印に表示する名字」で明示入力します。新しい承認時に名字を固定し、名字のみの円印を表示します。氏名・承認日時・役割と過去の承認印は変更しません。未設定・未導入の印影は従来表示を保持し、姓名を推測分割しません。設定が利用できるまで待つ必要があります。請求金額枠と確認印枠は隣り合う独立した枠とし、請求金額枠は請求先名の直下へ配置します。下部の「お支払約定日」と「金額」は同じ横幅で表示します。プレビュー・PDF・印刷・共有は同じ帳票生成を使います。PDFの画面表示に失敗した場合は「再試行」を押せます。生成済みPDFがある場合は、画面表示に失敗しても下の印刷・保存共有ボタンから同じPDFを開けます。プレビューは2本指で拡大縮小、拡大後はドラッグ移動できます。プレビューの「保存・共有」から、iPhoneでは「ファイルに保存」を選ぶと表示中のPDFを保存できます。根拠や請求設定の確認待ちは「未確定」と表示し、0円で確定した請求書と区別します。未確定の請求書を含む年間合計も未確定です。 自動生成がONの月次請求書は、注文請書が未保存でも2ページ目に自動生成します。請求書の印影が固定されている場合も、元の請求書と同じ角印・表示設定を使います。初期の承諾日は対象月の前月末、注文書日は前月15日です。保存済みの注文請書がある場合はその内容を優先します。自動生成は元の請求書・金額・承認履歴を変更しません。請求書設定の「注文請書の設定」は未保存の注文請書に使う既定文面です。日付・文面を変更して保存することもできます。自動生成をOFFにすると未保存の注文請書の追加を停止します。プレビューの長い説明は「表示・保存の案内」を押すと開けます。案内を閉じると請求書を広く表示できます。注文請書の会社角印は社名の最終行右端に重ね、長い社名は欄内で折り返します。発注者の住所・法人番号・代表者名は保存内容がある場合に表示します。":
        "Multiple-site billing uses the signed formal checkout report. Intermediate visit reports alone do not finalize billing. Each worker/day/customer is billed for one man-day, including several sites or revisits for the same customer; different customers are billed separately. No additional billing-quantity submission or approval is required. Missing checkout signatures, visit evidence or registered rates leave the amount unconfirmed. Invoice seal approval is a separate confirmation. If no invoices are shown, Reload list reads saved invoices again.  Invoices use the supplied adopted Invoice template in A4 portrait format. Detail columns are Site / Work Description / Quantity / Rate / Amount, with the official name shown for each site with attendance. Invoice overtime and early-work rates are registered separately in Site Management from payroll rates. Allowances use the actual allowance names saved with attendance, shown in parentheses, and the matching site allowance rates. The base layout has 35 detail rows with outer print margins. Confirmation areas show stamps without a separate name label. The company seal is generated dynamically from the registered company name in the adopted seal design. Assign 1–3 approvers; one approver can complete approval. Approval History and Stamp Settings below the preview let you cancel and reapprove your own approval, specify a display date manually or return to the company policy. Company date options are closing date, actual approval date or no date; actual approval timestamps and history remain unchanged. The amount and confirmation-stamp boxes are adjacent independent boxes, with the amount directly below the client name. Payment Due Date and Amount at the bottom have equal widths. Preview, PDF, printing and sharing use the same report generator. If rendering fails, select Retry. When a PDF has been generated, the Print or Save and share buttons below can still open the same PDF even if the preview fails. Pinch to zoom and drag the zoomed preview. Pending approvers explicitly enter the surname shown on their own invoice seal. A new approval fixes the surname in a snapshot and renders a surname-only circle. Full names, actual timestamps, roles and previous seals remain unchanged. Unconfigured or unavailable seals retain their existing display; names are never guessed or split. Surname configuration requires server readiness. Choose Save / Share in the preview, then Save to Files on iPhone to save the displayed PDF. Unconfirmed sources are distinct from a genuine zero total; annual totals remain unconfirmed if any included invoice is unconfirmed. After checking checkout reports and rates, reload the list. Draft monthly invoices automatically include an unsaved order acknowledgement as page two. Its initial acceptance date is the last day of the previous month relative to the target month; the order date defaults to the fifteenth of the previous month. Review dates and wording in Order Acknowledgement and save any changes. Saved appendices take precedence; the original invoice page and approval history remain unchanged. Defaults do not rewrite saved attachments or finalized documents. Tap Display and saving guide to expand the longer preview instructions. Close the guide to give the invoice more screen space. Monthly invoices with automatic acceptance enabled append a missing acceptance page while keeping the original invoice, approvals and saved attachments intact. The company seal overlaps the right end of the final company-name line, with long names wrapped inside the party column. Available saved representative and company information is displayed without guessing missing details.",

    // Complete English UI and manual review.
    "0.5人工": "0.5 worker-day",
    "070 / 080 / 090から始まる携帯電話番号を入力してください":
        "Enter a mobile phone number beginning with 070, 080, or 090",
    "0円の自動計算と1円以上の直接入力を確認する":
        "Check that JPY 0 means automatic calculation and JPY 1 or more means a directly entered amount",
    "0時間として保存せず、再読込してください。": "Reload the data instead of saving it as 0 hours.",
    "1. 送信先会社を選択": "1. Select the recipient company",
    "1024×1024 PNG・帳票上の角印サイズは共通設定のままです。線や余白を確認してください。":
        "1024 × 1024 PNG. The seal size on documents follows the shared settings. Check the lines and margins.",
    "10月運用 準備チェック": "October operations readiness check",
    "12文字以上、72バイト以内で入力してください。":
        "Enter at least 12 characters and no more than 72 bytes.",
    "1MB以下・32〜2048px・RGB/RGBAの静止画PNG。透過背景を推奨します。":
        "Static PNG, up to 1 MB, 32–2048 px, RGB/RGBA. A transparent background is recommended.",
    "1つの現場": "One site",
    "1人工": "1 worker-day",
    "1人工または0.5人工を選ぶ": "Select 1 or 0.5 person-days",
    "1日単価 ÷ 8 × 1.25": "Daily rate ÷ 8 × 1.25",
    "1日単価・月単価・平米・請負のどれか1方式を設定します。日給/時給は残業・早出・夜勤・休日系を自動計算し、式の数字も変更保存できます。平米は単価×平米数、請負は入力金額で計算します。平米・請負では残業などの割増は計算せず、追加項目は下の手当枠に入力できます。":
        "Choose one method: daily rate, monthly rate, square meters, or contract amount. Daily/hourly pay automatically calculates overtime, early work, night work, and holiday rates; formula values can also be edited and saved. Area-based work uses rate × square meters, and contract work uses the entered amount. Area and contract methods do not calculate overtime premiums; enter additional items in the allowance fields below.",
    "1日単価（円）": "Daily rate (yen)",
    "1枚撮影": "Take one photo",
    "1枚目：表面 / 2枚目：裏面 / 3枚目以降：追加写真":
        "Photo 1: front / Photo 2: back / Photo 3 onward: additional photos",
    "1社あたり利用者": "Users per company",
    "1行で収まる時は1行表示のままです。2行表示が必要な時だけ、この改行位置を使います。":
        "A label that fits on one line stays on one line. This break position is used only when two lines are needed.",
    "1行目": "Line 1",
    "2. 送信方法": "2. Delivery method",
    "2026-11-02改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "This beta edition was revised on 2026-11-02. It will be checked against real-device operation and updated before release.",
    "2026-11-02改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "This beta edition was revised on 2026-11-02. Internal testing will inform the final update to all role manuals and the brochure before release.",
    "2026/09/01\n08:10\t山田\tおはようございます…":
        "2026/09/01\n08:10\tYamada\tGood morning…",
    "2026/10/01\n08:10\t名前\t10月1日…": "2026/10/01\n08:10\tName\tOctober 1…",
    "2026年の一般被保険者の等級表です。平均月収の入力額は上限で書き換えません。未入力を0円として計算しません。":
        "2026 grade table for general insured persons. Entered average monthly income is not overwritten by the cap. Missing input is not calculated as 0 yen.",
    "2026年（令和8年）分の税額表PDF": "2026 (Reiwa 8) tax table PDF",
    "2027年（令和9年）分の月額表PDF": "2027 (Reiwa 9) monthly tax table PDF",
    "2系統の復旧メールを安全に登録": "Securely register two recovery email addresses",
    "2行目（不要なら空欄）": "Line 2 (leave blank if unnecessary)",
    "2行表示時の改行位置": "Line break position for two-line labels",
    "30日": "30 days",
    "3つの利用者区分": "Three user roles",
    "6月と7月以降で金額が違う場合は、開始月を分けて登録してください。":
        "If amounts differ between June and July onward, register separate starting months.",
    "7日": "7 days",
    "8文字以上で設定してください。": "Use at least 8 characters.",
    "90度回転": "Rotate 90°",
    "90日": "90 days",
    "A3横・見開き1枚（2ページを左右に配置）":
        "A3 landscape spread (two pages side by side on one sheet)",
    "A4 表裏1枚（長辺とじ推奨）": "A4 double-sided sheet (long-edge binding recommended)",
    "A4印刷にも対応します。": "A4 printing is also available.",
    "A4横プレビュー・印刷": "Landscape A4 preview and printing",
    "A4横プレビュー確認後に送信": "Send after reviewing the landscape A4 preview",
    "A4縦・2ページ（帳票＋契約条項）": "A4 portrait · 2 pages (document and contract terms)",
    "AB型": "Blood type AB",
    "Android（Google Play 内部テスト）": "Android (Google Play internal testing)",
    "App Storeで更新": "Update in the App Store",
    "Appleの本人確認と同じアカウントへの連携を確認しています。":
        "Verifying your identity with Apple and linking it to the same account.",
    "Appleの本人確認へ": "Continue to Apple verification",
    "Appleは現在のSKOアカウントへ追加します。Google・Face IDと会社の所属を保持します。追加前の提供状態と本人確認、追加後の同じアカウントへの連携を確認します。追加の本人確認が準備中の場合は開始できません。ログアウトせず、現在の方法を引き続き使えます。":
        "Apple is added to your current SKO account. Google, Face ID, and company membership are retained. Availability and identity are checked before linking, and the link to the same account is verified afterward. Linking cannot start while additional verification is unavailable. Continue using your current sign-in method without signing out.",
    "Appleを追加": "Add Apple",
    "Apple認証の検証結果": "Apple authentication verification results",
    "Apple追加の状態を再確認": "Check Apple linking status again",
    "Apple追加の確認を中止": "Cancel Apple linking verification",
    "A型": "Blood type A",
    "B型": "Blood type B",
    "FAX（任意）": "FAX (optional)",
    "Face ID / Touch IDも使う": "Also use Face ID / Touch ID",
    "Face ID / Touch IDも使用する": "Also use Face ID / Touch ID",
    "Face ID / Touch ID＋Master専用パスワードで開く":
        "Open with Face ID / Touch ID and the Master password",
    "Free / Pro等の将来設計に使う全体集計です。個別会社のプラン判定や会社名・ID表示は行いません。":
        "Overall statistics for future Free / Pro plans. Individual company plans, names, and IDs are not displayed.",
    "GPS/カメラ": "GPS / Camera",
    "GPS出勤・退勤の確認": "GPS clock-in and clock-out verification",
    "GPS出勤・退勤確認の設定": "GPS clock-in and clock-out verification settings",
    "GPS取得時間": "GPS location collection time",
    "GPS自動出勤には「常に許可」が必要です": "GPS automatic clock-in requires Always Allow",
    "GPS自動出勤の曜日と取得時間":
        "Days and location collection times for GPS automatic clock-in",
    "GPS自動出勤は、固定現場またはルートを先に選択してください":
        "Choose a fixed site or route before using GPS automatic clock-in",
    "Googleだけで登録した方はメール用パスワードがあるとは限りません。別アカウントを新規登録せず、登録済みのGoogleを使ってください。Face IDは対応端末で重要情報を開く第2パスワードの認証に利用します。Apple・電話番号認証はサーバーの提供設定も必要です。":
        "Users registered through Google alone may not have an email password. Use the registered Google account instead of creating another account. Face ID verifies the second password on supported devices when opening sensitive information. Apple and phone authentication also require server-side provider configuration.",
    "Googleでの認証完了を待っています。": "Waiting for Google authentication to finish.",
    "Googleで使っている同じSKOアカウントでも、アカウント設定の「第一パスワードを設定・変更」で保存すれば、確認済みメールでログインできます。Google用のパスワードとは別です。現在ログイン中ならログアウトせずに設定できます。次回のログインで「登録済みのメールでログインする」を選びます。メールが未確認の場合は、先にメールの所有確認が必要です。":
        "You can sign in with your verified email for the same SKO account used with Google by saving a password under Set/change first password in account settings. This is separate from your Google password. If already signed in, set it without signing out. Next time, choose Sign in with your registered email. If the email is unverified, verify ownership first.",
    "Googleで利用していた方は「登録済みのGoogleでログイン」":
        "If you used Google, choose Log in with your registered Google account",
    "Googleマップで開く": "Open in Google Maps",
    "Googleマップを開けませんでした": "Could not open Google Maps",
    "Googleログインを中止": "Cancel Google sign-in",
    "ID検索": "Search by ID",
    "LINEから書き出した履歴を貼り付け": "Paste history exported from LINE",
    "LINEのTXT・ZIPを選ぶと、専用の過去履歴分析先に保存します。LINEへの送信・グループ連携は行いません。":
        "Choose a LINE TXT or ZIP file to save it to the dedicated historical analysis area. This does not send anything to LINE or link a group.",
    "LINEの書き出しテキストを貼り付け": "Paste exported LINE text",
    "LINEの書き出しファイルを選ぶと、含まれる全期間を月別表の候補として自動保存します。正式請求書の確定・発行はしません。各月を開いて作業員・現場・数量を照合してから、単価設定と請求書へ進んでください。再取込は変わっていない投稿の修正を保持し、変わった投稿を要確認に戻します。":
        "Selecting a LINE export automatically saves all included periods as monthly table drafts. Official invoices are not finalized or issued. Open each month to verify workers, sites, and quantities before proceeding to rates and invoices. Reimporting preserves corrections to unchanged posts and marks changed posts for review.",
    "LINEへの送信・返信は行いません。マスター専用の月別請求は履歴と数量・単価を確認して下書きを作り、通常の承認・発行を行います。実投稿・実履歴での確認は社内試験で行います。":
        "SKO does not send or reply to LINE. For Master-only monthly invoicing, verify history, quantities and rates, create a draft, then follow regular approval and issue steps. Real posts and history are checked during internal testing.",
    "LINEグループ": "LINE group",
    "LINEグループから作成": "Create from a LINE group",
    "LINEグループから受信・保存したテキストをグループごとに閲覧します。":
        "Read text received and saved from LINE groups, organized by group.",
    "LINEグループで送信": "Send in a LINE group",
    "LINEグループと対象月を選び、受信トークを再取込または過去履歴を貼付する":
        "Select the LINE group and month, then re-import received messages or paste historical records",
    "LINEグループのチャット": "LINE group chat",
    "LINEグループを連携": "Link a LINE group",
    "LINEトーク": "LINE conversations",
    "LINEトーク / マスター専用": "LINE conversations / Master only",
    "LINEトーク / 出勤表 / 請求書": "LINE conversations / Attendance / Invoices",
    "LINEトークの使い方": "How to use LINE chat",
    "LINEトークは現在利用できません。": "LINE chat is currently unavailable.",
    "LINEトークを開き、参加済みグループ一覧を押す": "Open LINE conversations and tap Joined groups",
    "LINEトーク一覧に戻る": "Return to LINE chat list",
    "LINEトーク内の出勤表または請求書を開く":
        "Open Attendance or Invoices in LINE conversations",
    "LINEノートの集計と照合し、保存する": "Reconcile with the LINE note totals and save",
    "LINEノートの集計を貼り付け、差分を確認してください。":
        "Paste the LINE note summary and review the differences.",
    "LINEノートの集計・照合メモ": "LINE note summary and reconciliation notes",
    "LINE・メッセージ等で共有": "Share via LINE or messages",
    "LINE・通知": "LINE and notifications",
    "LINE出勤の自動登録は、作業員・現場・LINEグループの対応が確認できるまでは有効にしません。まず候補を安全に読み取れる状態を完成させます。":
        "Automatic registration of LINE attendance stays disabled until workers, sites, and LINE groups can be matched. First complete reliable reading of attendance suggestions.",
    "LINE出勤表": "LINE attendance sheet",
    "LINE履歴プレビュー": "LINE history preview",
    "LINE請求書": "LINE invoice",
    "LINE追加機能": "Additional LINE features",
    "LINE連携で本日受信したメッセージを読み取り、出勤候補だけを表示します。ここでは正式な勤怠データへの保存は行いません。":
        "Read messages received today through the LINE integration and display attendance suggestions. Official attendance records are not saved here.",
    "LINE連携とアプリ通知を安全に扱います。":
        "Use LINE connections and app notifications safely.",
    "LINE連携を停止": "Stop LINE integration",
    "LINE連携を停止しますか？": "Stop the LINE integration?",
    "LINE連携を停止できませんでした。": "Could not stop LINE integration.",
    "Mac/iPhone実機でSMS、Face ID、GPS、カメラ、AirPrintを最終確認します。":
        "Complete final checks for SMS, Face ID, GPS, camera and AirPrint on Mac and iPhone hardware.",
    "Master ダッシュボード": "Master dashboard",
    "Master 機能設定": "Master feature settings",
    "Master 緊急復旧": "Master emergency recovery",
    "Master 緊急復旧設定": "Master emergency recovery settings",
    "Masterのみ：機能ON／OFF・配布URL・紹介記録":
        "Master only: feature switches, distribution URLs, and referral records",
    "Master専用。保存済みの数量・単価で正式請求書の下書きを作成します。過去月の条件を入力し、金額と登録経費を確認してください。":
        "Master only. Create an official invoice draft using saved quantities and rates. Enter the conditions for the historical month, then check the amounts and recorded expenses.",
    "Master専用です。表示のたびに本人・セッション・この収集範囲に限定した再認証を行います。証明は一回だけ使い、端末へ保存しません。途中で取り消しても送信済みの読取は完了する場合がありますが、結果は表示しません。アプリが背景へ移ると表示を消します。収集・鍵・自動遮断を有効にする操作ではありません。":
        "Master only. Each view revalidates your identity, session, and the selected collection scope. Verification is single use and is not stored on the device. A read already sent may finish after cancellation, but its results will not be displayed. The view is cleared when the app moves to the background. This does not enable collection, keys, or automatic blocking.",
    "Master専用パスワード": "Master password",
    "Master専用パスワードが未設定です。最初の登録を行ってください。":
        "The Master password has not been set. Complete the initial registration.",
    "Master専用パスワードについて": "About the Master password",
    "Master専用パスワードの保存が完了しました。": "The Master password was saved.",
    "Master専用パスワードを初回設定": "Set the initial Master password",
    "Master専用パスワードを変更": "Change the Master password",
    "Master専用本人確認": "Master identity verification",
    "Master復旧用メールを更新しました": "Master recovery email addresses updated",
    "Master本人だけが登録・変更できます。通常ログイン用・第2パスワードとは別のパスワードです。":
        "Only the Master can register or change this password. It is separate from the login password and second password.",
    "Master本人の信頼済み端末でのみ使用できます。通常ログイン・第2パスワードとは別の専用パスワードです。":
        "Available only on the Master’s trusted device. This dedicated password is separate from the login password and second password.",
    "Master本人確認": "Verify Master identity",
    "Master認証を再確認": "Check Master authentication again",
    "Master認証を利用できません。": "Master authentication is unavailable.",
    "OFFにするとアプリ全体の通知音を鳴らしません。グループごとの通知音設定とは別です。":
        "When off, notification sounds are disabled throughout the app. Group notification sound settings are separate.",
    "O型": "Blood type O",
    "PC・鉄骨手当（設定を確認）": "PC/steelwork allowance (check settings)",
    "PDFのアップロードを確認できませんでした。再試行またはファイルを選び直してください。":
        "The PDF upload could not be verified. Retry or choose another file.",
    "PDFの登録と正式資料・計算ルールの検証は別です。新年度を事前登録しても未検証資料は給与に使用されません。共通公開や検証の操作はここでは行えません。\n\n旧年度PDFは保持します。適用最終日までの資料として登録します。公式資料の自動取得は準備中です。月額表による自動計算は、個別給与設定の「給与の税計算」で設定します。":
        "Registering a PDF is separate from verifying official materials and calculation rules. Unverified materials are not used for payroll even when a new year is registered in advance. Shared publication and verification are not available here.\n\nPrevious-year PDFs are retained and registered through their final applicable date. Automatic retrieval of official materials is being prepared. Configure automatic monthly-table calculations under Tax calculation in individual payroll settings.",
    "PDFの登録を確認しました": "PDF registration verified",
    "PDFは選択中の言語で作成されます。": "PDFs use your selected language.",
    "PDFを未検証資料として登録しました":
        "The PDF was registered as unverified reference material",
    "PDFを登録": "Register a PDF",
    "PDFを確認": "Review PDF",
    "PDFを表示できませんでした。戻って再度お試しください。":
        "The PDF could not be displayed. Go back and try again.",
    "PDFを選ぶ": "Choose a PDF",
    "PDFを選択": "Select a PDF",
    "PDFを開く": "Open PDF",
    "PDFを開けませんでした": "Could not open PDF",
    "PDFを開けませんでした。": "Could not open PDF.",
    "PDF・ファイルから選ぶ": "Choose from PDFs or files",
    "PDF・ファイルから選択": "Select from PDFs or files",
    "PDF保存": "Save PDF",
    "PDF印刷・共有": "Print and share the PDF",
    "PDF書類": "PDF document",
    "PDF確認": "PDF review",
    "PDF資料を追加": "Add PDF reference material",
    "PDF（写真プレビュー対象外）": "PDF (photo preview unavailable)",
    "PNGの角印を登録": "Register a PNG seal",
    "PNGファイルを選ぶ": "Choose a PNG file",
    "PNG登録の保存準備中です。既存の角印は引き続き使えます。":
        "PNG registration is being prepared. The existing seal remains available.",
    "QRが読めない時は初期パスワードを手入力できます。期限切れの場合は会社のSKO利用者へ再発行を依頼します。":
        "If the QR code cannot be scanned, enter the initial password manually. If it has expired, ask an SKO user at your company to issue a new one.",
    "QRの場合はカメラで読み取る": "Scan the QR code with the camera",
    "SKO {role}用説明書": "SKO manual for {role}",
    "SKO ベータ版 / {chapter}": "SKO Beta / {chapter}",
    "SKO ベータ版パンフレット": "SKO Beta brochure",
    "SKO 初期設定": "SKO initial setup",
    "SKOJAPAN.com運営チーム": "SKOJAPAN.com Operations Team",
    "SKOJAPAN.com運営チーム・告知用枠":
        "SKOJAPAN.com Operations Team / Announcement slot",
    "SKOからLINEへの送信・返信は行いません。月の実人数と延べ人工は別に集計します。現在の単価を過去へ自動適用しません。9月17日を履歴の最終日と決めず保存データを確認します。実LINE投稿の保存・表示と実履歴での請求書作成は社内試験で確認が必要です。参加状況と閲覧できる範囲は参加済みグループ一覧で確認します。連携先の追加はLINEへの送信や、正式な勤怠・請求書の権限を増やす操作ではありません。":
        "SKO does not send or reply to LINE. Monthly unique worker counts and total person-days are calculated separately. Current rates are not automatically applied to past work. Check saved records instead of assuming September 17 is the last date in the history. Internal testing is required to verify real LINE post storage, display and invoice creation from actual history. Check joined groups for membership and access scope. Adding a connection does not send anything to LINE or grant additional attendance or invoice permissions.",
    "SKOで使用していたGoogleアカウントを選んでください。別のアカウントを選ぶと新規登録される場合があります。":
        "Choose the Google account you previously used for SKO. Choosing another account may create a new registration.",
    "SKOの公式アカウントが参加したLINEグループに送信してください。":
        "Send to a LINE group that includes the official SKO account.",
    "SKOを安全に開始できません": "SKO cannot start securely",
    "SKOアプリからの友達追加です": "Friend request from the SKO app",
    "SKOアプリ招待": "SKO app invitation",
    "SKOアプリ招待の使い方": "How to use SKO app invitations",
    "SKOアプリ招待・紹介管理": "SKO app invitations and referral management",
    "SKOアプリ招待・自分の紹介履歴": "SKO app invitations and my referral history",
    "SKOパンフレット": "SKO brochure",
    "SKOユーザー": "SKO user",
    "SKO・ワークパス利用申請": "SKO / Workpass application",
    "SKO全体の集計値だけを表示します。車両番号・現場名・チャット本文・写真・書類内容などの個別データは表示しません。":
        "Only overall SKO statistics are displayed. Individual data such as vehicle numbers, site names, chat messages, photos, and document content is not shown.",
    "SKO全体の集計値を確認": "View overall SKO statistics",
    "SKO招待": "Invite to SKO",
    "SKO請求書の書式で参考金額を確認": "Review estimated amounts in the SKO invoice format",
    "SKO請求書の書式で読取金額を確認": "Review extracted amounts in the SKO invoice format",
    "SKO請求書の書式で金額を確認": "Review amounts in the SKO invoice format",
    "SKO通常利用": "Standard SKO use",
    "SKO通常利用・ワークパスの申請を審査する": "Review SKO and Workpass applications",
    "SKO通知案内": "SKO notices",
    "SKO通知案内の配信": "Publish an SKO notice",
    "SKO通知案内を再読み込み": "Reload SKO notices",
    "SKO通知案内を配信しました。": "The SKO notice was published.",
    "SKO連携 {value0}": "SKO link {value0}",
    "SKO連携は必須ではありません。連携なしのまま請求書・支払証明書用の会社として利用できます。":
        "Linking to SKO is optional. You can continue using this company for invoices and payment certificates without linking.",
    "SKO連携候補がある場合は統合内容を確認して選ぶ":
        "If an SKO linking candidate appears, review the merge details before selecting it",
    "SMSを再送しました": "SMS resent",
    "SMSコードを入力": "Enter the SMS code",
    "SMS作成画面を開きます。送信・配達を保証する表示ではありません。":
        "Opens the SMS composer. This does not confirm that the message was sent or delivered.",
    "SMS作成画面を開けませんでした。": "Could not open the SMS composer.",
    "SMS再送": "Resend SMS",
    "SMS確認を中止": "Cancel SMS verification",
    "SMS送信": "Send SMS",
    "Supabaseの実ログ由来の安全化済み記録です。合成のセキュリティ記録とは別に表示します。日時・対象は収集範囲内のみで、攻撃や人物の特定を意味しません。":
        "Sanitized records from actual Supabase logs, displayed separately from synthetic security records. Times and targets cover only the collected scope and do not identify attacks or individuals.",
    "Supabaseクラウド接続中": "Connected to Supabase Cloud",
    "TXT・ZIPと受信データを月間表へ入れ直す":
        "Reimport TXT, ZIP, and received data into the monthly table",
    "TestFlight URLを保存しました": "TestFlight URL saved",
    "TestFlight誘導URL": "TestFlight invitation URL",
    "WEB版 URL": "Web version URL",
    "iPhoneへ保存する場合は共有画面でファイルに保存を選ぶ":
        "To save on iPhone, choose Save to Files in the share sheet",
    "iPhone・iPad（TestFlight）": "iPhone / iPad (TestFlight)",
    "iPhone設定を開く": "Open iPhone Settings",
    "{field}を入力してください。": "Enter {field}.",
    "{label}（告知用枠）": "{label} (announcement slot)",
    "{name}さんへ承認権限を付けるには、現在登録中の3名のうち誰か1名を外してください。":
        "To assign approval permission to {name}, remove one of the three current approvers.",
    "{slot}のアカウントを作成しました。{email} でログインできます。":
        "The account for {slot} was created. Sign in with {email}.",
    "{value0}\n{value1}\n{value2}年{value3}月から\n\n相手の承認後に双方の一覧へ追加します。給与・個人情報は自動共有しません。":
        "{value0}\n{value1}\nStarting {value2}/{value3}\n\nAdded to both lists after the other party approves. Payroll and personal information are not shared automatically.",
    "{value0}\n{value1}\n単価 {value2}円／{value3}\n発注金額 {value4}円":
        "{value0}\n{value1}\nRate: {value2} yen / {value3}\nOrder amount: {value4} yen",
    "{value0}\n{value1}\n差引支給額 ¥{value2}\n\nこの明細の条件・金額・確認記録を保存します。確定後の変更には別の修正処理が必要です。":
        "{value0}\n{value1}\nNet pay ¥{value2}\n\nSave this statement’s conditions, amounts, and review records. Changes after finalization require a separate correction procedure.",
    "{value0}\nこの社員だけに適用します。登録済み書類・写真は保持します。":
        "{value0}\nApplies only to this employee. Registered documents and photos are retained.",
    "{value0}\n前回の登録経費 {value1}円 → {value2}円\n更新後の合計 {value3}円":
        "{value0}\nPreviously registered expenses: {value1} yen → {value2} yen\nUpdated total: {value3} yen",
    "{value0}\n小計 {value1}円 ／ 消費税 {value2}円 ／ 合計 {value3}円":
        "{value0}\nSubtotal: {value1} yen / Consumption tax: {value2} yen / Total: {value3} yen",
    "{value0}\n旧：{value1}\n更新候補：{value2}":
        "{value0}\nPrevious: {value1}\nProposed update: {value2}",
    "{value0}\n法人番号：{value1}": "{value0}\nCorporate number: {value1}",
    "{value0}\n現在: {value1}": "{value0}\nCurrent: {value1}",
    "{value0}\n理由：{value1}\n原本と変更履歴を残して保存します。原本確認は解除されます。":
        "{value0}\nReason: {value1}\nSave while retaining the original and change history. Original record verification will be cleared.",
    "{value0}\n退勤確認：{value1}": "{value0}\nClock-out verification: {value1}",
    "{value0}\n開始月：{value1}\n自社側：{value2}":
        "{value0}\nStarting month: {value1}\nYour company’s role: {value2}",
    "{value0}   {value1} / {value2}件": "{value0}   {value1} / {value2} items",
    "{value0}  {value1}\n請求数量 {value2}":
        "{value0}  {value1}\nBilling quantity: {value2}",
    "{value0}  {value1}  適用登録済み": "{value0}  {value1}  Application registered",
    "{value0}  人工 {value1}\n{value2}":
        "{value0}  Person-days: {value1}\n{value2}",
    "{value0}  再確認": "{value0}  Review again",
    "{value0} / {value1} 人の内容を確認済み": "Reviewed {value0} / {value1} people",
    "{value0} / {value1}の変更確認": "Review changes for {value0} / {value1}",
    "{value0} / {value1}件": "{value0} / {value1} items",
    "{value0} / {value1}円": "{value0} / {value1} yen",
    "{value0} / {value1}回": "{value0} / {value1} times",
    "{value0} / {value1}日": "{value0} / {value1} days",
    "{value0} {value1} {value2}円": "{value0} {value1} {value2} yen",
    "{value0} {value1}　{value2}円": "{value0} {value1}  {value2} yen",
    "{value0} {value1}件": "{value0} {value1} items",
    "{value0} {value1}円": "{value0} {value1} yen",
    "{value0} {value1}円（入力値は自動変更しません）":
        "{value0}: JPY {value1} (your input is not changed automatically)",
    "{value0} × {value1}円": "{value0} × {value1} yen",
    "{value0} から現場データ": "Site data from {value0}",
    "{value0} の確認・修正": "Review/edit {value0}",
    "{value0} の詳細": "Details for {value0}",
    "{value0} 直接入力": "{value0} manual entry",
    "{value0}/{value1} 勤務を確認": "Review {value0}/{value1} work records",
    "{value0}/{value1} 現場メンバー {value2}人":
        "{value0}/{value1} · {value2} site members",
    "{value0}/{value1}/{value2} の出勤記録":
        "Attendance records for {value0}/{value1}/{value2}",
    "{value0}×{value1}px・{value2}": "{value0}×{value1}px · {value2}",
    "{value0}　{value1}円": "{value0}  {value1} yen",
    "{value0}　{value1}回": "{value0}  {value1} times",
    "{value0}から {value1}円": "From {value0}: {value1} yen",
    "{value0}さんから招待": "Invited by {value0}",
    "{value0}さんだけを{value1}": "{value1} only {value0}",
    "{value0}に閲覧できる保存済み日報と写真証跡を、日報ごとのPDFを1つのZIPにまとめます。共有画面から「ファイルに保存」も選べます。":
        "Combine viewable saved daily reports and photo evidence for {value0} into one ZIP, with a PDF for each report. You can also choose Save to Files from the share menu.",
    "{value0}のトーク検索": "Search chats for {value0}",
    "{value0}の会社情報を{value1}しました。":
        "Company information for {value0} was {value1}.",
    "{value0}の住民税{value1}": "{value1} resident tax for {value0}",
    "{value0}の住民税：{value1}円": "Resident tax for {value0}: {value1} yen",
    "{value0}の保存済み共通手当を{value1}年{value2}月から適用し、自動下書きを再計算します。未保存の編集は含みません。確定済み・手入力の給与は保持します。":
        "Apply saved common allowances for {value0} starting {value1}/{value2} and recalculate automatic drafts. Unsaved edits are excluded. Finalized and manually entered payroll is retained.",
    "{value0}の保存済み日報はありません。": "No saved daily reports for {value0}.",
    "{value0}の勤務を確認してください。": "Review the work records for {value0}.",
    "{value0}の勤務区分（必須）": "Work category for {value0} (required)",
    "{value0}の現場での初期値": "Default value at the site for {value0}",
    "{value0}の計算式": "Calculation formula for {value0}",
    "{value0}は会社設定でOFFになっています": "{value0} is off in company settings",
    "{value0}への経費申請を登録しました。承認状況は、この画面の申請履歴で確認できます。":
        "Expense application to {value0} registered. Check approval status in the application history on this screen.",
    "{value0}へ再転送しました": "Forwarded again to {value0}",
    "{value0}をGoogleマップで開けませんでした": "Could not open {value0} in Google Maps",
    "{value0}を入力してください": "Enter {value0}",
    "{value0}を選択": "Select {value0}",
    "{value0}を開くため、第2パスワードで確認します。":
        "Verify with your second password to open {value0}.",
    "{value0}ページ目": "Page {value0}",
    "{value0}・{value1}": "{value0} · {value1}",
    "{value0}・{value1}\n対象：{value2}（匿名化）\nアクセス元：不明・同一元の追跡はできません。":
        "{value0} · {value1}\nTarget: {value2} (anonymized)\nAccess source: unknown; repeated access from the same source cannot be tracked.",
    "{value0}・{value1}件": "{value0} · {value1} items",
    "{value0}・世代 {value1}\n攻撃の確定ではありません。人物・接続元の特定はできません。":
        "{value0} · Generation {value1}\nThis does not confirm an attack. Individuals and connection sources cannot be identified.",
    "{value0}件": "{value0} items",
    "{value0}件の勤務修正を申請しました": "Requested {value0} work corrections",
    "{value0}件の勤怠をまとめて登録しました":
        "Registered {value0} attendance records together",
    "{value0}件の過去出勤をまとめて登録しました":
        "Registered {value0} historical attendance records together",
    "{value0}件を一括削除しますか？": "Delete all {value0} items?",
    "{value0}位　{value1}　{value2}": "#{value0}  {value1}  {value2}",
    "{value0}円": "{value0} yen",
    "{value0}分に適用される税計算条件は未登録です。表示中の登録済み条件は将来分です。":
        "Tax calculation conditions for {value0} have not been registered. The registered conditions shown apply to a future period.",
    "{value0}分・給料明細と連動": "For {value0} · Linked to payslips",
    "{value0}回": "{value0} times",
    "{value0}年": "Year {value0}",
    "{value0}年 {value1}": "{value0} {value1}",
    "{value0}年{value1}月": "{value0}/{value1}",
    "{value0}年{value1}月{value2}日": "{value0}/{value1}/{value2}",
    "{value0}年{value1}月{value2}日・1日合計":
        "{value0}/{value1}/{value2} · Daily total",
    "{value0}年{value1}月〜{value2}年{value3}月":
        "{value0}/{value1}–{value2}/{value3}",
    "{value0}年{value1}月の給与明細": "Payslip for {value0}/{value1}",
    "{value0}年{value1}月（利用月）": "{value0}/{value1} (usage month)",
    "{value0}年度": "Fiscal year {value0}",
    "{value0}年度（{value1}年6月〜{value2}年5月）":
        "Fiscal year {value0} (June {value1}–May {value2})",
    "{value0}日": "{value0} days",
    "{value0}日の有給勤務修正を申請しました":
        "Requested paid-leave work corrections for {value0} days",
    "{value0}月": "Month {value0}",
    "{value0}月{value1}日 {value2}": "{value0}/{value1} {value2}",
    "{value0}月{value1}日　{value2}": "{value0}/{value1}  {value2}",
    "{value0}枚目{value1}": "Photo {value0}{value1}",
    "{value0}状態：{value1}\n期限：{value2}\n備考：{value3}":
        "{value0} status: {value1}\nDeadline: {value2}\nRemarks: {value3}",
    "{value0}現場 / 小計 {value1} / 消費税 {value2}":
        "{value0} sites / Subtotal {value1} / Consumption tax {value2}",
    "{value0}用説明書とSKOパンフレットを閲覧・印刷できます":
        "View and print the {value0} manual and SKO brochure",
    "{value0}（この日を含む給与期間へ反映）":
        "{value0} (applies to the payroll period including this day)",
    "{value0}（本人負担月額）": "{value0} (monthly employee contribution)",
    "{value0}：{value1} / {value2}年{value3}月":
        "{value0}: {value1} / {value2}/{value3}",
    "{value0}：{value1} / 残業 {value2}h / 早出 {value3}h / 夜間 {value4}h":
        "{value0}: {value1} / Overtime {value2}h / Early work {value3}h / Night work {value4}h",
    "{value0}：{value1} {value2}円": "{value0}: {value1} JPY {value2}",
    "{value0}：{value1}円（作業・手当 {value2}円＋福利 {value3}円＋税 {value4}円）":
        "{value0}: {value1} yen (work/allowances {value2} yen + welfare {value3} yen + tax {value4} yen)",
    "{value0}：サイン済み。プレビューを開く": "{value0}: Signed. Open preview",
    "{value0}：作業・手当小計 {value1}円":
        "{value0}: Work/allowance subtotal {value1} yen",
    "{value0}：全体 {value1}% / 従業員 {value2}% / 会社 {value3}%":
        "{value0}: Total {value1}% / Employee {value2}% / Company {value3}%",
    "{value0}：本人の勤務実績の確認待ち":
        "{value0}: Awaiting the person’s review of work records",
    "{value0}：登録経費を確認・更新": "{value0}: Review/update registered expenses",
    "※ 0回の機能は上の「有効・未使用」で別表示します。":
        "Features used 0 times are shown separately above under Enabled, unused.",
    "← 左": "← Left",
    "↑ 上": "↑ Up",
    "① 作業内容（必須）\n② 早出・残業・手当（該当なしなら飛ばせます）\n③ 報告者サインで自動仮保存\n④ 責任者本人がサイン\n⑤ 保存して確定\n仮保存後は他の画面へ移動できます。{value0}":
        "① Work description (required)\n② Early-start work, overtime, and allowances (skip if not applicable)\n③ Reporter signs to save a draft automatically\n④ Supervisor signs personally\n⑤ Save and finalize\nAfter saving the draft, you can move to other screens. {value0}",
    "① 全員の実際の勤務区分・適用手当・必要な時間を確認してください。\n② 理由を入力して勤務実績を保存します。\n③ 元の日報で報告者と現場責任者の新しいサインをもらいます。":
        "① Check everyone’s actual work category, applicable allowances, and required hours.\n② Enter a reason and save the work records.\n③ Obtain new signatures from the reporter and site supervisor on the original daily report.",
    "① 初回ログインパスワードをコピー": "① Copy the initial login password",
    "① 夜勤として入力する出勤時刻": "① Clock-in time entered as night work",
    "① 月を選ぶ  →  ② 修正したい日を選ぶ  →  ③「修正」から内容を直す  →  ④ 最後にまとめてサイン":
        "① Choose a month → ② Choose the day to correct → ③ Select Edit and make changes → ④ Sign all changes together at the end",
    "①の作業内容を入力してから手当を選んでください。":
        "Enter the work description in ① before choosing allowances.",
    "② 会社の休日": "② Company holidays",
    "②の勤務区分（日勤・夜勤など）を選んでください。":
        "Choose the work category in ② (day shift, night shift, etc.).",
    "③ 初回パスワードを貼り付け": "③ Paste the initial password",
    "④ 承認して連携する": "④ Approve and link",
    "⑤ 完了して進む": "⑤ Finish and continue",
    "「{name}」さんの役割と利用権限を変更します。内容を確認してから確定してください。":
        "Change the role and permissions for {name}. Review the changes before confirming.",
    "「{name}」の口座を初回登録します。管理者本人のログイン用本パスワードで確認してください。":
        "Register the bank account for {name}. Verify your identity with your administrator login password.",
    "「{value0}」の変更を行います。ログイン用の本パスワードで本人確認してください。":
        "Change {value0}. Verify your identity with your main login password.",
    "「{value0}」の振り分け": "Allocation for {value0}",
    "「{value0}」はマスター管理に使えなくなります。通常の画面ロックとは異なります。別の信頼済み端末からの操作または登録済み復旧メール2件での復旧が必要です。":
        "{value0} will no longer be available for Master administration. This differs from the ordinary screen lock. You will need another trusted device or recovery using both registered recovery email addresses.",
    "「{value0}」を登録しました。現場一覧から詳細・写真を確認できます。":
        "{value0} registered. Review details and photos from the site list.",
    "「{value0}」を終了します。現場チャットは削除せず、履歴を残したままアーカイブします。":
        "Close {value0}. The site chat is archived with its history retained.",
    "「従業員登録」から従業員一覧・初回案内へ移動します。":
        "Open Employee registration for the employee list and first-login guidance.",
    "「従業員登録」の「従業員を追加」で名前と携帯電話番号を登録します。同じ画面の一覧から従業員を選び、端末別の利用案内と本人専用の初回ログインQR・初回ログイン情報を送ります。受け取った人はSMSの案内で端末を選び、初回ログイン後に所属を確認します。既にSKOを利用している場合は、いつもの方法でログインします。送信済みの人は一覧で判別できます。":
        "In Employee registration, use Add employee to register a name and mobile phone number. Select the employee in the same screen's list to send device guidance and their personal first-login QR code and details. The recipient chooses their device from the SMS guidance and checks company membership after the first login. Existing SKO users log in with their usual method. The list indicates who has already been sent guidance.",
    "「必要書類を追加」では全用途の登録済み一覧から選びます。他の用途の書類を選ぶと同じ項目を両方で共用します。新しい名称だけ「新しい書類を登録」から作成します。管理者・サブ管理者は「従業員データ編集」で検索・選択し、提出済みの状態と写真を確認・編集します。写真の削除は保存済み履歴を保持します。「必要書類設定」では項目の用途に「自社・取引会社で共用」を選べます。同じ項目・登録・写真を両方で参照し、本人の登録は1回です。取引会社へ自動送信はされません。既に同名の項目が二つある場合は、保存済み写真と期限を確認して使う項目を共用にし、不要な項目は一覧から外します。既存の提出済みデータ・写真・送信済み帳票は保持します。項目の追加・編集と表示・非表示の切り替えができます。不要な重複項目はごみ箱の「書類項目を削除」で、管理一覧と選択候補から削除できます。「自社・取引会社で共用」の項目は両方から外れます。提出済みの登録・添付写真・履歴・送信済みデータは保持します。「削除済みの項目」から元の登録IDで復元できます。復元直後は非表示なので、必要なら表示チェックを入れます。書類選択と新規登録のポップアップは画面幅に合わせて表示し、入力欄をスクロールできます。非表示の項目は本人の書類登録には表示しません。管理側の必要書類設定では非表示の項目も確認でき、「表示」で戻せます。非表示にしても提出済みデータと写真は保持します。本人は自分の書類を登録します。本人と管理側の社員書類は同じカードで表示します。画面下の「書類を登録」から項目を選んで登録できます。書類は登録済みの画像・PDFだけを表示し、0枚は「登録なし」、1枚は1枚、実際に2枚あれば2枚を表示します。サムネイルを押すとその場で拡大できます。「登録」または「確認・編集」から既存の登録画面を開きます。追加添付は詳細で確認でき、管理者の削除は詳細画面から行います。保存済み写真は個別にプレビューできます。写真を選択・確定しただけでは未保存です。登録画面で保存してください。登録後の保存済み写真の並べ替え・一覧からの削除、有効期限と備考の変更は申請として送信し、承認されるまで正式な書類は保持します。新しい写真の変更申請は準備中です。必要書類の「変更申請一覧」では社員名・書類名と変更前後を確認し、承認または理由を添えて却下します。対象情報を確認できない場合は承認できません。提出確認・原本確認は内容変更と区別します。通信結果が不明な場合は、保存した申請の結果を再確認してください。機能の準備が整っていない場合、登録済み内容を直接変更しません。":
        "Add required document lets you choose from saved documents for all purposes. Selecting a document from another purpose shares the same item across both. Use Register new document only for a new name. Administrators and Sub-administrators can search and select in Edit employee data to review or edit submission status and photos. Photo deletion retains saved history. In Required document settings, an item can be Shared by our company and Clients. Both reference the same item, registration and photos, so the employee registers once. Nothing is sent automatically to Clients. If duplicate names exist, check saved photos and expiry dates, share the item to keep and remove the unnecessary item from the list. Existing submissions, photos and sent documents are retained. Items can be added, edited, shown or hidden. Delete document item in the trash removes unnecessary duplicates from management and selection lists. Shared items are removed from both purposes. Submitted registrations, attached photos, history and sent data are retained. Deleted items can be restored with their original registration ID. Restored items start hidden; enable Show if needed. Document selection and registration dialogs fit the screen and allow scrolling. Hidden items are absent from personal document registration but remain visible in management settings, where Show restores them. Hiding retains submissions and photos. Employees register their own documents. Personal and management lists use the same cards. Use Register document at the bottom to choose an item. Only saved images and PDFs appear: zero pages shows Not registered, one page shows one, and two appear only if actually saved. Tap a thumbnail to enlarge it. Register or Review and edit opens the existing registration screen. View additional attachments in Details; Administrators delete through Details. Saved photos can be previewed separately. Selecting and confirming photos does not save them; save on the registration screen. Reordering or removing saved photos from the list, or changing expiry dates and notes, submits a change request. The official document stays unchanged until approval. Change requests for new photos are being prepared. In Document change requests, review the employee, document and before-and-after details, then approve or reject with a reason. Approval is unavailable if the target information cannot be verified. Submission and original-document checks are separate from content changes. If a communication result is unclear, check the saved request again. Where a feature is not ready, registered contents are not changed directly.",
    "「招待と利用案内をコピー」で、代表者に渡す招待リンクと端末別案内をまとめてコピーできます。受け取った代表者は招待元・区分・開始月を確認し、「承認して連携する」を押します。双方が「連携会社登録」で連携済みを確認してください。会社名・会社電話番号・代表者氏名・代表者電話番号・郵便番号・住所・メール・法人番号・備考を確認/編集できます。住所を押すと地図、会社・代表者の電話番号や備考内の電話番号を押すと電話発信画面が開きます。削除はDB上で参照がない場合だけ完了します。現場・請求書などで使用中の場合は削除せず、使用中の理由を表示します。現場側で別の取引先へ付け替え、請求書等からも参照がなくなった後に削除できます。SKO連携中の会社は先に連携解除が必要です。":
        "Copy invitation and guidance copies the invitation link and device instructions together for the representative. The recipient checks the inviter, category and starting month, then taps Approve and link. Both parties should verify Linked in Linked companies. Review or edit the company name and phone, representative name and phone, postal code, address, email, corporate number and notes. Tap an address for maps, or a company, representative or note phone number for dialing. Deletion succeeds only when there are no database references. If sites or invoices use the company, the reason is shown and deletion is stopped. Reassign sites to another Client and remove all other references before deleting. An SKO-linked company must be unlinked first.",
    "「権限付与」で対象者を選ぶ": "Select a person in Permissions",
    "「確定」を押すまで保存されません。": "Changes are saved when you select Confirm.",
    "「第一パスワードを設定・変更」で保存した後、次回のログイン画面で「登録済みのメールでログインする」を選び、この確認済みメールと保存した第一パスワードを使います。電話番号の登録は不要です。現在のGoogleログインをログアウトする必要はありません。":
        "After saving under Set/change first password, choose Sign in with your registered email on the next login screen and use this verified email with the saved first password. A phone number is not required. You do not need to sign out of your current Google session.",
    "「自宅」「会社」で現在地から登録住所までの経路を開く":
        "Use Home or Company for directions from your current location to the saved address",
    "あとで": "Later",
    "いつ・どこで・何のために・何を購入／利用したかを具体的に記入してください。":
        "Describe specifically when, where, why, and what you purchased or used.",
    "おまとめサイン: {value0}": "Group signature: {value0}",
    "おまとめ出勤": "Group clock-in",
    "けんぽ": "Health insurance",
    "ここでは名前と電話番号だけを登録します。管理者は同じ入口の従業員一覧から端末別の利用案内と初回ログイン情報を作成します。サブ管理者の追加権限は従来のままです。":
        "Register only the name and phone number here. Administrators use the employee list at the same entry point to create device guidance and first-login details. Existing Sub-administrator employee-adding permissions remain unchanged.",
    "ここでは従業員の名前と携帯電話番号だけを先に登録します。登録後、従業員登録の一覧からTestFlightと初回ログイン情報の案内を作成します。":
        "First register only the employee’s name and mobile phone number here. After registration, create the TestFlight and initial login guide from the employee registration list.",
    "ここでは解析結果を表示するだけです。SKOのデータベースには保存・変更・削除しません。":
        "This screen only displays analysis results. SKO database records are not saved, changed, or deleted.",
    "ここに表示した保存済みの作業内容と勤務実績を確認します。サイン中に記録が変わった場合は保存せず、再確認します。":
        "Review the saved work description and work records shown here. If records change during signing, they will be reviewed again instead of saved.",
    "ここを押す：": "Tap: ",
    "ここを長押しして並べ替え": "Press and hold here to reorder",
    "このPNGを追加保存（使用中の印影は変更しない）":
        "Save this PNG as an additional seal (keep the active seal)",
    "このPNGを追加候補にする（まだ保存しない）":
        "Use this PNG as an additional candidate (not saved yet)",
    "このほかにも過去の履歴があります（表示は最新100件まで）。":
        "More historical records are available (only the latest 100 are displayed).",
    "このままWebで使う": "Continue on the Web",
    "このアカウントにAppleを追加": "Add Apple to this account",
    "このグループの受信テキストはまだありません。\nLINEで投稿後、再読み込みしてください。":
        "No received text for this group yet.\nPost in LINE and reload.",
    "このページの元画像に戻す": "Restore the original image on this page",
    "このページは右上のベルマークから何度も見れます！":
        "You can return to this page anytime using the bell in the top right.",
    "このメンバーの変更履歴はまだありません。": "This member has no change history yet.",
    "このメンバーを追放しますか？": "Remove this member?",
    "このメールアドレスはすでに登録されています。": "This email address is already registered.",
    "この人を外す": "Remove this person",
    "この会社への振込先です。社員本人の給与口座ではありません。変更前の登録版は保持され、既発行の注文書は変更しません。":
        "This is the payment account for this company, separate from an employee’s salary account. The previous version is retained, and issued purchase orders remain unchanged.",
    "この会社・金額で送る": "Send to this company for this amount",
    "この会社印を確認": "Check this company seal",
    "この個別トークで読み込み済みのメッセージが対象です。":
        "Applies to messages already loaded in this direct chat.",
    "この内容で再転送": "Forward again with these details",
    "この内容で登録へ進む": "Continue to registration with these details",
    "この内容で責任者サインへ": "Continue to supervisor signature with these details",
    "この内容で送信": "Send these details",
    "この内訳を確認": "Review this breakdown",
    "この協力会社の口座を保存": "Save this Subcontractor’s account",
    "この対象月の変更履歴はありません。": "No change history is available for this month.",
    "この年度は全員更新済みです。": "Everyone has been updated for this year.",
    "この従業員へSMSを作成": "Compose an SMS for this employee",
    "この手当を削除": "Delete this allowance",
    "この手続きでは追加のパスワード確認を行えません。管理者に確認してください。":
        "Additional password verification is unavailable in this procedure. Contact an Administrator.",
    "この投稿から行を追加・振り分け": "Add and categorize rows from this post",
    "この操作では給与の計算・確定は行いません。":
        "This action does not calculate or finalize payroll.",
    "この操作は元に戻せません。": "This action cannot be undone.",
    "この数値を採用": "Use this value",
    "この方の給与対象を確認できません。": "This person’s payroll target could not be verified.",
    "この日のデータを削除しますか？": "Delete this day’s data?",
    "この日の勤怠・有給・日報を削除":
        "Delete this day’s attendance, paid leave, and daily reports",
    "この日の日報・共通手当・サインを開く":
        "Open this day’s daily report, common allowances, and signatures",
    "この月から毎月": "Every month starting this month",
    "この月だけ": "This month only",
    "この月に作成・再開できる本人の退勤記録がありません。出勤表で勤務日を確認してください。":
        "No clock-out record belonging to you can be created or resumed for this month. Check the workday in the attendance sheet.",
    "この月の勤怠データはありません": "No attendance data for this month",
    "この月の本人の計算条件が未設定です。":
        "This person’s calculation conditions have not been set for this month.",
    "この月の短期工事契約の別添です。下書きのPDF出力時に注文書・注文請書を自動生成して添付します。この画面では内容を確認・編集し、保存した内容を優先します。確定済み帳票に別添がない場合は、内容を確認して保存してください。元の帳票の承認・再発行は行いません。":
        "Attachment to this month’s short-term construction contract. Purchase orders and acknowledgments are generated and attached automatically when a draft PDF is exported. Review and edit the content here; saved content takes priority. If a finalized document has no attachment, review and save the content. This does not approve or reissue the original document.",
    "この月の請求書": "Invoice for this month",
    "この条件に該当する申請はありません": "No applications match these conditions",
    "この機能は準備中です。": "This feature is being prepared.",
    "この注文の準備を停止": "Stop preparing this order",
    "この注文を辞退しますか？": "Decline this order?",
    "この現場の共有先がありません。": "This site has no sharing recipients.",
    "この現場の基準位置を現在地で登録":
        "Set the current location as this site’s reference location",
    "この現場の日報を作成または再開し、内容とサインを確認する":
        "Create or resume this site's daily report and check its contents and signature",
    "この現場の注文書と、相手会社から返送された請書を取引ごとに確認・PDF保存・印刷できます。":
        "Review, save as PDF, and print this site’s purchase orders and acknowledgments returned by the other company for each transaction.",
    "この現場は終了済みです。履歴は閲覧できますが、新しいメッセージは送信できません。":
        "This site is closed. History is available, but new messages cannot be sent.",
    "この申請の変更履歴はまだありません。": "This application has no change history yet.",
    "この申請を取り下げます。申請・承認の履歴と確定済み帳票は残ります。":
        "Withdraw this application. Application and approval history and finalized documents are retained.",
    "この画面について": "About this screen",
    "この画面は候補表示だけで、正式な勤怠保存を行いません。名前が曖昧な候補や投稿の意味を推測して確定しません。正式な出勤申請は別のLINE出勤表の確認・署名・承認手順を使います。":
        "This screen only shows candidates and does not save official attendance. Ambiguous names and post meanings are not inferred or finalized. Official attendance requests use the separate LINE attendance review, signature and approval process.",
    "この登録を取消しますか？": "Cancel this registration?",
    "この登録会社印で操作します": "Use this registered company seal",
    "この確認について": "About this verification",
    "この社員の銀行口座を登録": "Register this employee’s bank account",
    "この社員の顔写真を保存": "Save this employee’s face photo",
    "この端末かどうかは現在の情報だけでは判定できません。端末名を確認してください。":
        "Current information cannot determine whether this is the current device. Check the device name.",
    "この端末の鍵を準備": "Prepare a key for this device",
    "この端末を信頼済みMaster端末として登録しました":
        "This device is registered as a trusted Master device",
    "この端末を停止するとマスター管理に入れなくなります。別の信頼済み端末を準備してください。復旧用メール2件の設定も確認してください。":
        "Disabling this device prevents access to Master administration. Prepare another trusted device and check both recovery email addresses.",
    "この給与下書きを再計算": "Recalculate this payroll draft",
    "この設定はMaster緊急復旧に使います。2つの別メールへ別々の確認コードを送る方式の土台です。変更は監査ログへ記録されます。":
        "Used for Master emergency recovery. This provides the basis for sending separate verification codes to two different email addresses. Changes are recorded in the audit log.",
    "この設定はこのユーザーだけに保存され、他ユーザーへ影響しません。":
        "This setting is saved only for this user and does not affect other users.",
    "この設定は会社のクラウドデータに保存されます":
        "This setting is saved in the company’s cloud data",
    "この車両の書類を確認してください。": "Check the documents for this vehicle.",
    "この追加機能はマスター設定でOFFです。保存データは残っています。":
        "This additional feature is off in Master settings. Saved data is retained.",
    "この項目を採用": "Use this item",
    "これからの受信を停止します。保存済みのトークは残ります。":
        "Stop receiving new messages. Saved chats are retained.",
    "ご自身の承認を解除しました。": "Your approval was removed.",
    "ご自身の承認印を解除して未承認に戻します。ほかの承認者の承認と、これまでの承認履歴は保持されます。":
        "Remove your approval seal and return to unapproved status. Other approvers’ approvals and the existing approval history are retained.",
    "すべてのSKO利用者のホームと通知に表示されます。":
        "This will appear on the home screen and in notifications for all SKO users.",
    "すべての添付を確認": "Review all attachments",
    "すべての項目": "All items",
    "すべて・友達・現場・グループ・協力会社のタブを選ぶ":
        "Choose All, Friends, Sites, Groups or Subcontractors",
    "すべて選択": "Select all",
    "その他": "Other",
    "その日の作業内容を入力し、責任者の手書きサインで確定します。":
        "Enter the day's work and finalize the report with the supervisor's handwritten signature.",
    "はじめての自動計算設定": "First automatic calculation setup",
    "はじめに・SKOの基本": "Getting started with SKO",
    "ほか {value0} 人": "{value0} other people",
    "ほか {value0} 件あります。": "{value0} more items.",
    "ほか {value0} 件あります。現段階では確認用のため先頭20件だけ表示します。":
        "{value0} more items. Only the first 20 are currently displayed for review.",
    "まず申請内容を確認し、承認または却下します。":
        "First review the application, then approve or reject it.",
    "またはQRを相手に見せる": "Or show the QR code to the recipient",
    "まだ勤務中・30分後に再通知": "Still working · Remind me in 30 minutes",
    "まだ集計データがありません": "No summary data yet",
    "まとめ先へ追加する": "Add to the grouping destination",
    "まとめ先：{value0}": "Grouping destination: {value0}",
    "もう一度確認": "Check again",
    "アカウント設定": "Account settings",
    "アカウント設定について": "About account settings",
    "アップロード結果を確認できません。再試行または別のPDFを選択できます。":
        "The upload result could not be verified. Retry or choose another PDF.",
    "アプリの通知音設定": "App notification sounds",
    "アプリの通知音設定と必要なグループの通知設定を確認する":
        "Check app notification sounds and the settings for the groups you need",
    "アプリを入れる": "Install the app",
    "アプリ全体の通知音とグループごとの設定は別です。会社共通の設定と本人の表示設定も区別します。表示される管理・マスター専用項目は既存の役割と権限に従います。説明書・パンフレットはベータ版で、機能ごとに更新します。":
        "App notification sounds and per-group settings are separate. Company-wide settings are also separate from personal display preferences. Management and Master-only items follow existing roles and permissions. Manuals and the brochure are beta documents updated by feature.",
    "アプリ利用者の権限": "User permissions",
    "アプリ案内": "App guide",
    "アルバム / 新規アルバム / 写真を追加": "Albums / New album / Add photos",
    "アルバムはまだありません。": "No albums yet.",
    "アルバムを作成できませんでした: {value0}": "Could not create the album. {value0}",
    "アルバムを削除": "Delete album",
    "アルバムを削除しますか？": "Delete this album?",
    "アルバムを削除する場合は含まれる写真も対象であることを確認する":
        "Before deleting an album, check that its photos can also be deleted",
    "アルバムを削除できませんでした: {value0}": "Could not delete the album. {value0}",
    "アルバムを開いて写真を追加する": "Open the album and add photos",
    "アルバム内の写真もすべて削除されます。": "All photos in the album will also be deleted.",
    "アルバム名": "Album name",
    "イベント": "Events",
    "イベント 前期間比 {value0}": "Events · Change from previous period {value0}",
    "カメラで撮影": "Take a photo",
    "カメラを開いただけでは添付・保存は完了しません。保存結果を確認できない時は同じ申請を再確認し、新しい申請を重ねないでください。取り下げ後も申請・承認の履歴と確定済み帳票は残ります。承認・振り分けは担当者の別操作です。":
        "Opening the camera alone does not attach or save a receipt. If the save result is unclear, check the same claim again instead of submitting another one. Withdrawal preserves the claim and approval history and finalized documents. Approval and cost allocation are separate actions performed by the responsible person.",
    "カードの権限を読み込めませんでした。": "Card permissions could not be loaded.",
    "キーボードを閉じる": "Hide keyboard",
    "クラウドに登録しました": "Registered in the cloud",
    "グループ / 現場": "Group / Site",
    "グループから脱退しますか？": "Leave this group?",
    "グループを削除": "Delete group",
    "グループを削除できませんでした: {value0}": "Could not delete the group. {value0}",
    "グループチャット作成": "Create group chat",
    "グループ・現場を選ぶ": "Choose a group or site",
    "グループ・現場を選択する": "Select a group or site",
    "グループ名": "Group name",
    "グループ招待": "Group invitation",
    "グループ招待の承認通知を送りました": "Sent group invitation approval notification",
    "グループ招待を処理できませんでした: {value0}":
        "Could not process the group invitation. {value0}",
    "コードを送り直す": "Resend the code",
    "コード再発行": "Reissue code",
    "サインが残る間は変更できません。日報を再読み込みし、保存済みの内容とサインを確認してください。":
        "Changes are unavailable while signatures remain. Reload the daily report and review the saved details and signatures.",
    "サインする日報": "Daily reports to sign",
    "サインする日報を確認": "Review daily reports to sign",
    "サインを入力してください": "Enter a signature",
    "サインを表示": "Show signatures",
    "サイン一覧を送信": "Send signatures",
    "サブ管理者の役割": "The Sub-administrator role",
    "サブ管理者は請求書・管理者用現場データ（現場単価）・給与管理を利用できません。本人の給与明細は一般ユーザーと同じように第2認証で確認できます。":
        "Sub-administrators cannot access invoices, administrator site data (site rates), or payroll management. They can view their own payslips using second-password verification, just like Standard users.",
    "サブ管理者も会社メンバーとして、名前と電話番号から従業員招待を作れます。":
        "As company members, Sub-administrators can also create employee invitations using a name and phone number.",
    "サーバーで本人の下書きと確認できた場合だけ取り消します。承認待ち・承認済みの申請と登録済み写真は変更しません。写真ファイルは削除しません。":
        "Cancel only after the server verifies that this draft belongs to you. Pending or approved applications and registered photos remain unchanged. Photo files are retained.",
    "シフトの下書き": "Shift draft",
    "シフトを確認できません。": "The shift could not be verified.",
    "シフトを確認できません。もう一度開いてください。":
        "The shift could not be verified. Open it again.",
    "シフト予定": "Planned shifts",
    "スキャナー登録": "Scanner registration",
    "ストレージ": "Storage",
    "セキュリティ記録": "Security records",
    "セキュリティ設定が完了しました": "Security setup complete",
    "ソースの衝突があります。追加せず、元データを確認してください。":
        "Source records conflict. Check the original data before adding anything.",
    "タイトル": "Title",
    "タップして全画面でサイン": "Tap to sign in full screen",
    "タップして出勤表を表示": "Tap to show the attendance sheet",
    "チェックは本人の書類登録への表示・非表示です。不要な重複項目は、ごみ箱から管理一覧と選択候補から削除できます。社内・取引先共用の項目は両方から外れます。\n\n提出済みデータ・添付写真・履歴・送信済みデータは保持します。削除済み項目は元の登録IDで復元でき、非表示で戻ります。表示する場合はチェックを入れてください。":
        "Checkboxes control visibility in the person’s document registration screen. Use the trash icon to remove unnecessary duplicate items from the management list and available choices. Items shared internally and with Clients are removed from both.\n\nSubmitted data, attached photos, history, and sent data are retained. Deleted items can be restored using their original registration IDs and are initially hidden. Select the checkbox to display them.",
    "チャット / グループ設定": "Chat / Group settings",
    "チャット / ベル": "Chat / Notification bell",
    "チャットの利用設定を確認できません。再度お試しください。":
        "Chat availability could not be verified. Try again.",
    "チャットの友達一覧へ移動します。": "Open the Friends list in Chat.",
    "チャットを始める": "Start chatting",
    "チャット・お知らせ": "Chat and notifications",
    "テキスト": "Text",
    "トーク": "Chats",
    "トークは利用が許可されている場合に開けます。請求書・単価設定・チャット・月別の表は「マスター権限」から開きます。出勤表はマスター設定に応じて表示します。":
        "Chats open when access is permitted. Open invoices, rate settings, chat, and monthly tables from Master permissions. Attendance sheets are displayed according to Master settings.",
    "トークを開いて新しいメッセージを読む": "Open the conversation to read new messages",
    "トーク・受信は常時利用できます。出勤表・請求書は初期OFFです。OFFでも保存データは残り、再ONで継続できます。":
        "Chat and message reception are always available. Attendance sheets and invoices are initially off. Data is retained while off and is available again when enabled.",
    "トーク内容を検索": "Search chat messages",
    "ノート / 新規ノート": "Notes / New note",
    "ノートはまだありません。": "No notes yet.",
    "ノートを保存できませんでした: {value0}": "Could not save the note. {value0}",
    "ノートを検索": "Search notes",
    "ファイルを選び直す": "Choose another file",
    "ファイル・受信データの対象月を保存・未確認分を再送":
        "Save target months from files and received data; resend unverified records",
    "フローティングヘルプをONにする": "Turn on Floating help",
    "プラットフォーム監視": "Platform monitoring",
    "プレビューで文字やボタンの見やすさを確認する":
        "Use the preview to check that text and buttons are readable",
    "プレビューを左右にスライドして登録順の日報を確認する":
        "Swipe left or right in the preview to view reports in saved order",
    "プレビューを編集": "Edit preview",
    "プレビューを開き、白紙や欠落がないか確認する":
        "Open the preview and check for blank or missing content",
    "プレビュー・印刷・保存・共有で同じPDFを確認する":
        "Verify that preview, printing, saving and sharing use the same PDF",
    "プロフィールから変更できます。SKO-に続けて英数字4〜20文字。":
        "Change this in your profile. Use SKO- followed by 4–20 letters or numbers.",
    "プロフィール写真を更新しました": "Profile photo updated",
    "ヘッダー {value0}%": "Header {value0}%",
    "ヘッダー透明度プレビュー": "Header transparency preview",
    "ヘルプ検索に機能名を入力して説明を探す": "Search for a feature name in Help",
    "ベルのお知らせを開き、要対応の数量申請から取引会社と勤務日・従業員を確認する":
        "Open the notification bell, then use the quantity request under Action required to check the Client, working date and employee",
    "ベータ版 改訂 2026-11-02": "Beta edition / Revised 2026-11-02",
    "ベータ版として実機検証を続けます。": "Real-device testing continues during the beta.",
    "ベータ版と実機確認": "Beta and real-device testing",
    "ページ名を変更": "Rename page",
    "ページ名を変更できませんでした: {value0}": "Could not rename the page. {value0}",
    "ホームでの表示（初期準備の上）": "Home display (above initial setup)",
    "ホームとメニューの「友達一覧」から開けます。ホーム表示はログイン利用者ごとにメニューの表示スイッチで切り替えます。並び順は既存の端末共通設定で、長押しで並べ替えます。表示をOFFにしても友達・会話は削除しません。会社のチャット機能がOFFの場合は利用できません。名前・公開会社名・SKO IDで友達を探し、友達を押して「チャットを始める」を選びます。新しい権限を追加せず、既存の友達とトークの利用範囲に従います。":
        "Open Friends from Home or the menu. Each logged-in user can switch Home visibility in the menu. Order uses existing device-wide settings; press and hold to reorder. Hiding Friends does not delete friends or conversations. It is unavailable when company Chat is off. Search by name, public company name or SKO ID, select a friend and choose Start chat. This follows existing friend and conversation access without granting new permissions.",
    "ホームの承認ボタンがなくても、通知センターの要対応から対象の申請を開けます。未承認の数量申請はベルの件数に含め、同じ申請の既存通知と重複させません。保存済み申請や承認機能はホームの表示設定で消しません。現場単価が違う場合は自動で決めません。人工以外の計算方式はこの数量承認で変更できません。異なる取引会社の合計を1人工へ制限せず、給与・出勤表の出勤日数は増やしません。元の出退勤根拠が不足する日報を推測で承認候補にしません。":
        "Even without an approval button on Home, you can open requests from Action required in the notification center. Pending quantity requests count toward the bell badge without duplicating existing notifications for the same request. Home visibility settings do not remove saved requests or approval functions. SKO does not choose automatically between differing site rates. This quantity approval cannot change calculation methods other than person-days. Totals across different Clients are not capped at one person-day, and payroll and attendance days are not increased. Reports lacking original clock-in or clock-out evidence are not inferred into approval candidates.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知から対象の申請・対象月を開き、処理後に状態を再確認します。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。請求書の通知では対象の請求書と対象月を確認し、「請求書を開く」で帳票へ進みます。金額が未確定、または出力の準備が整っていない間は帳票を開けません。対象が見つからない場合は他の請求書を表示しません。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。請求書の通知では対象の請求書と対象月を確認し、「請求書を開く」で帳票へ進みます。金額が未確定、または出力の準備が整っていない間は帳票を開けません。対象が見つからない場合は他の請求書を表示しません。帳票の承認情報を読み込めない場合は、帳票を表示せず再読み込みをご案内します。解消しない場合は管理者へ確認してください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。請求書の通知では対象の請求書と対象月を確認し、「請求書を開く」で帳票へ進みます。金額が未確定、または出力の準備が整っていない間は帳票を開けません。対象が見つからない場合は他の請求書を表示しません。帳票の承認情報を読み込めない場合は、帳票を表示せず再読み込みをご案内します。解消しない場合は管理者へ確認してください。アプリを離れたりログイン状態が変わったりすると、請求書のプレビューと確認画面を閉じます。戻ったら通知から対象を確認してください。既に送信した承認・保存の結果は、履歴を確認してください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "ホームの承認ボタンを表示しなくても、通知センターの「要対応」から対象の確認画面を開けます。ベルは未読通知と本人が対応できる項目を重複しないよう数えます。複数現場の請求は退勤日報のサインを根拠とし、別の請求数量申請・承認は不要です。ホームは上下スワイプでスクロールし、通常ボタン・交通カードは本体を約0.6秒長押しして移動します。6個の点は表示しません。それ以外の情報カードは持ち手を長押しします。短い上下スワイプではスクロールできます。要対応は準備ガイドの直下に表示します。ホームの要対応は見出しを大きく、通知内容を小さめの文字で3行まで表示します。要対応と通知ベルは同じ一覧を開きます。期限のある未対応を優先して表示します。通知の既読と業務の確認・承認完了は別に管理し、状態が確認できない項目を未対応件数へ加えません。通知を押すと通知の説明ページを開き、操作の流れを確認できます。「開く」から対象の申請・対象月へ進み、戻ると説明へ戻ります。説明は既読後もベルの履歴から何度も確認できます。説明を見ただけで承認・押印・送信は行いません。停止中の機能は説明を残し、対象を開くリンクを表示しません。処理後に状態を再確認します。地図の通知は、通知当時の打刻位置と日時を表示します。「Google マップで開く」を押すまで外部の地図へ移動せず、現在地は取得しません。招待の通知は該当する招待を確認し、「承認」「拒否」を選びます。対象が見つからない場合やログイン状態が変わった場合は、通知一覧から開き直してください。現場情報・社員情報・過去勤怠の変更申請は、通知に対応する申請だけを表示します。対象が見つからない場合は別の申請へ切り替えません。通常の承認待ち一覧はメニューから開いてください。請求書の通知では対象の請求書と対象月を確認し、「請求書を開く」で帳票へ進みます。金額が未確定、または出力の準備が整っていない間は帳票を開けません。対象が見つからない場合は他の請求書を表示しません。帳票の承認情報を読み込めない場合は、帳票を表示せず再読み込みをご案内します。解消しない場合は管理者へ確認してください。アプリを離れたりログイン状態が変わったりすると、請求書のプレビューと確認画面を閉じます。戻ったら通知から対象を確認してください。既に送信した承認・保存の結果は、履歴を確認してください。すべての通知はタップすると本文と説明を開けます。リンクがない通知や、対象を開けない通知も内容を確認できます。関連画面が利用できる場合だけ「開く」を表示します。対象が不明な場合、別の申請や一覧へ置き換えません。リンクのない通常のお知らせは本文を表示すると既読になります。通知を開いただけでは承認や支払いは行いません。アプリを離れたりログイン状態が変わった場合は、通知一覧から開き直してください。":
        "Even when the approval button is hidden on Home, open the relevant review screen from Action required in the notification center. The bell counts unread notifications and items you can act on without duplicates. Multi-site billing uses the clock-out report signature and requires no separate billing quantity request or approval. Swipe vertically to scroll Home. Press and hold a regular button or Travel card for about 0.6 seconds to move it; their six-dot handles are hidden. Use drag handles for other information cards. Short vertical swipes scroll normally. Action required appears directly below the setup guide, with a large heading and up to three lines of smaller notification text. The card and bell open the same list, prioritizing pending items with deadlines. Reading a notification is separate from completing a review or approval. Items whose status cannot be verified are excluded from pending counts. Open the target request or month from a notification and recheck its status after processing.",
    "ホームの要対応・通知ベルから対象の承認申請を開きます。旧リンクからの承認待ち一覧も引き続き利用できます。":
        "Open the relevant approval request from Action required on Home or the notification bell. The pending-approval list remains available through older links.",
    "ホームまたはメニューの「友達一覧」から友達を開く。表示はホーム設定で切り替える":
        "Open Friends from the Friends list on Home or in the menu. Change its visibility in Home settings",
    "ホーム外観設定": "Home appearance settings",
    "ホーム外観設定 / 確定して保存": "Home appearance / Confirm and save",
    "ホーム表示設定のスイッチで表示を変更する":
        "Use the switches in Home display settings to change visibility",
    "マイナンバー（個人番号）やマイナンバーカード裏面は登録・添付しないでください。個人番号を含む画像を通常の書類欄へ代わりに送らないでください。承認待ちの案内が出た場合は、会社の管理者または承認担当者へ確認します。":
        "Do not register or attach your Japanese individual number (My Number) or the back of your My Number card. Do not submit an image containing that number through a regular document field. If approval is pending, contact your company Administrator or designated approver.",
    "マスターの第2パスワード": "Master second password",
    "マスターデバイス管理": "Master device management",
    "マスター専用の履歴画面で対象会社・グループ・月を選ぶ":
        "Select the company, group and month in the Master-only history screen",
    "マスター操作と本人の認証記録・各最新100件":
        "Master actions and your authentication records · Latest 100 each",
    "マスター本人確認": "Verify Master identity",
    "マスター権限を確認できませんでした。": "Master permission could not be verified.",
    "マスター設定で請求書取込を有効にする": "Enable invoice import in Master settings",
    "メッセージを入力してください。": "Enter a message.",
    "メッセージを解析できませんでした。LINEの書き出し形式を確認してください。":
        "The messages could not be analyzed. Check the LINE export format.",
    "メモ": "Notes",
    "メモ：{value0}": "Note: {value0}",
    "メンバーを追放できませんでした: {value0}": "Could not remove the member. {value0}",
    "メール": "Email",
    "メール: {value0}": "Email: {value0}",
    "メールでログインするには": "How to sign in with email",
    "メールと本パスワードを登録済みの方は「登録済みのメールでログインする」":
        "If you registered an email and password, choose Log in with your registered email",
    "メールアドレスを入力してください。": "Enter an email address.",
    "メールアドレスを登録": "Register an email address",
    "メールログインは提供準備中です。": "Email sign-in is being prepared.",
    "ユーザー・会社情報登録へ": "Continue to user and company details",
    "ユーザー・会社登録": "User and company registration",
    "ユーザー・会社登録を続ける": "Continue user and company registration",
    "ライブラリから追加": "Add from library",
    "ルートの日報サインに初期表示します。未登録の場合は日報で入力できます。":
        "Shown initially for route daily report signatures. If unregistered, enter it in the daily report.",
    "ルートの請求数量": "Route billing quantity",
    "ルートを使わない": "Do not use a route",
    "ルートを登録": "Register a route",
    "ルートを選択して通常の出勤を行う": "Select a route and clock in normally",
    "ルート勤務では請求候補の不足案内を確認する":
        "For route work, check any warnings about incomplete billing candidates",
    "ルート名": "Route name",
    "ルート名と、現場・登録車両の駐車場・住所を必要な数だけ順番に登録できます。":
        "Register a route name and as many sites, registered vehicle parking locations, and addresses as needed, in sequence.",
    "ルート名と地点を1件以上登録してください": "Enter a route name and at least one location",
    "ルート名と責任者名・電話番号を入力する":
        "Enter the route name and responsible person's name and phone number",
    "ルート地点": "Route locations",
    "ルート表示ではなく、選択した地点を📍で同時表示します。iPhoneでは標準MapKitを使用します。":
        "Displays the selected locations together with pins instead of showing a route. Uses standard MapKit on iPhone.",
    "ルート請求数量": "Route billing quantity",
    "ルート請求数量 / 申請": "Route billing quantities / Submit",
    "ルート請求数量の承認待ち": "Route billing quantity awaiting approval",
    "ルールを削除": "Delete rule",
    "ログアウトを再試行": "Retry sign-out",
    "ログイン": "Log in",
    "ログインIDの電話番号は空にできません": "The login ID phone number cannot be blank",
    "ログインし直す": "Sign in again",
    "ログインと連絡先、重要情報を開く本人確認、ログイン方法の追加を分けて表示します。登録済みのログイン方法と本人の認証設定を確認します。連携済みの方法と、今回のログインに使った方法は別です。第一パスワードの登録有無は本人専用の状態確認から表示します。取得できない場合は未設定と判断しません。第一パスワードを設定・変更から保存できます。既にある場合は変更します。この画面で保存に成功した場合だけ、同じログイン状態の間は保存確認を表示します。他のログイン状態や次回起動での登録有無を示すものではありません。利用可能な確認済みメールまたは確認済み電話番号があれば設定できます。電話番号の登録は必須ではありません。第二パスワードは変更しません。電話番号の新規登録はSMS認証の準備中です。準備が完了するまでは登録できません。連絡先の電話番号と、ログイン用に所有確認した電話番号は別です。メール未登録の場合はメール確認後に第一パスワードを設定します。確認済みメールに第一パスワードを保存した後は、次回のログイン画面で「登録済みのメールでログインする」を選べます。Google用のパスワードとは別です。現在のGoogleログインをログアウトする必要はありません。提供準備中の方法は登録できません。サーバーが本人再確認を求める場合は、登録済みの連絡先へ確認コードを送って保存します。第二パスワードは重要情報用で、ログイン用とは別です。第二パスワードの設定済み表示は、マスター管理の権限や専用パスワードの設定状況を示しません。Face ID / Touch IDは端末内の本人確認で、Apple / Googleとの連携や電話番号の所有確認とは異なります。Apple追加は提供設定が整った場合だけ、登録済みGoogleで直近にログインした本人が行えます。Appleの本人確認後、同じアカウントへの連携を確認します。会社・権限・パスワードは変更しません。マスター専用設定は従来のマスター本人確認の中で管理します。":
        "This screen distinguishes login and contact information, identity verification for sensitive information, and adding sign-in methods. Review your registered sign-in methods and authentication settings. Linked methods differ from the method used for the current session. First-password registration is shown using a status check available only to you. If retrieval fails, the password is not treated as unset. Save under Set/change first password to register it or change an existing password. A successful save on this screen is shown as confirmed only during the same login session; it does not indicate the registration status in another session or after restarting. An available verified email or verified phone number is required, but phone registration is optional. The second password is retained. New phone registration is awaiting SMS verification setup and remains unavailable until setup is complete. A contact phone number differs from a phone number whose ownership has been verified for login. If no email is registered, verify an email before setting the first password. After saving a first password for a verified email, choose Sign in with your registered email on the next login screen. This password is separate from your Google password. You can keep your current Google session. Sign-in methods still being prepared cannot be registered. If the server requires identity verification again, a verification code is sent to a registered contact before saving. The second password protects sensitive information and is separate from login. A second-password configured indicator does not show Master permissions or Master password status. Face ID / Touch ID verifies identity locally on the device; it does not link Apple or Google or verify ownership of a phone number. Adding Apple is available only when the provider configuration is ready and you recently signed in with your registered Google account. After Apple verification, the link to the same account is checked. Company membership, permissions, and passwords are retained. Master-specific settings continue to use the existing Master identity verification.",
    "ログインは完了しています": "You are already signed in",
    "ログインパスワード（表示のたびに再認証）":
        "Login password (reauthenticate each time you view)",
    "ログイン・会社の状態が変わりました。閉じて開き直してください。":
        "Your login session or company state has changed. Close and reopen this screen.",
    "ログイン・会社の状態が変わりました。開き直してください。":
        "Your login session or company state has changed. Reopen this screen.",
    "ログイン・会社・現場の状態が変わりました。開き直してください。":
        "Your login session, company, or site state has changed. Reopen this screen.",
    "ログイン中の本人の書類だけを表示します":
        "Only documents belonging to the signed-in user are displayed",
    "ログイン中の本人の給与振込先を登録します。会社の請求書用口座とは別の情報です。":
        "Register the signed-in user’s salary payment account. This is separate from the company’s invoice payment account.",
    "ログイン中の本人の資格だけを表示します":
        "Only qualifications belonging to the signed-in user are displayed",
    "ログイン後、本パスワードを2回設定": "After login, enter your new password twice",
    "ログイン情報が変わりました。画面を閉じて開き直してください。":
        "Your login information has changed. Close and reopen this screen.",
    "ログイン情報が変わりました。開き直してください。":
        "Your login information has changed. Reopen this screen.",
    "ログイン情報が変更されました。再読み込みしてください。":
        "Your login information has changed. Reload.",
    "ログイン情報が変更されました。通知一覧から開き直してください。":
        "Your login information has changed. Reopen from the notification list.",
    "ログイン情報を確認できません。友達一覧を開き直してください。":
        "Your login information could not be verified. Reopen the friends list.",
    "ログイン方法を登録": "Register a sign-in method",
    "ログイン方法・パスワードの設定状況。使い方は右上の？へ":
        "Sign-in methods and password setup status. Select ? in the top right for instructions.",
    "ログイン状態が変わりました。": "Your login session has changed.",
    "ログイン状態が変わりました。画面を閉じて開き直してください。":
        "Your login session has changed. Close and reopen this screen.",
    "ログイン状態が変わりました。社員情報を開き直してください。":
        "Your login session has changed. Reopen the employee details.",
    "ログイン状態や画面の状態が変わりました。設定を開き直してください。":
        "Your session or screen state has changed. Reopen settings.",
    "ログイン状態を確認": "Check login session",
    "ログイン用パスワード": "Login password",
    "ログイン用メールアドレス": "Login email address",
    "ロゴ未登録": "No logo registered",
    "ロゴ画像は2MB以下にしてください": "The logo image must be 2 MB or smaller",
    "ロゴ画像を登録": "Register a logo image",
    "ワークパス": "Workpass",
    "一括保存": "Save all",
    "一致する重複と内容の相違は二重計上せず、原文を残します。相違のある記録は既存内容を上書きせず除外し、月別表で確認できます。":
        "Matching duplicates and differing content are not counted twice, and original text is retained. Conflicting records are excluded without overwriting existing content and can be reviewed in the monthly table.",
    "一般ユーザー、サブ管理者、管理者で必要な機能だけを表示します。":
        "Show the functions needed by Standard users, Sub-administrators and Administrators.",
    "一般ユーザーとサブ管理者は、給与明細を開く時に第2パスワードを使います。":
        "Standard users and Sub-administrators use the second password to open their payslips.",
    "一般ユーザーに変更すると、追加の利用権限は解除されます。":
        "Changing to Standard user removes additional permissions.",
    "一般ユーザー・サブ管理者・管理者の全員が、自分自身の出勤と退勤を登録できます。":
        "Standard users, Sub-administrators and Administrators can all clock in and out for themselves.",
    "一般ユーザー同士で他人の書類や資格証を直接見ることはできません。":
        "Standard users cannot directly view other employees' documents or qualification certificates.",
    "一般用と管理者用の地図で表示範囲は異なります。全従業員の自宅は管理者用かつ取得権限がある場合のみです。本人の自宅と他の社員の自宅を混同しません。現在地を地図に追加する操作では位置情報の許可が必要です。地図に位置がない場合に推測しません。":
        "Standard-user and Administrator maps have different access scopes. All employees' home addresses are available only on the Administrator map with retrieval permission. Distinguish your own home from other employees' homes. Adding your current location requires location permission. Missing map locations are not inferred.",
    "一覧から削除": "Remove from list",
    "一覧で保存した内容を確認できます。": "Review the saved content in the list.",
    "一覧で確認": "Review in list",
    "一覧の「履歴小計を保存」で、この月の各現場の設定を保存します。":
        "Select Save historical subtotals in the list to save each site’s settings for this month.",
    "一覧のノートを開いて本文を確認する": "Open a note from the list to read it",
    "一覧の会社名を押して詳細を確認する": "Tap a company name in the list to open its details",
    "一覧の住所や地点を確認する": "Check the addresses and locations in the list",
    "一覧を縦にスクロールして項目を探す": "Scroll through the list to find an item",
    "上へ": "Move up",
    "上位会社の受取コード": "Upstream company receipt code",
    "上位会社へ再転送": "Forward again to upstream company",
    "下へ": "Move down",
    "下書きを作成": "Create draft",
    "下書きを保存": "Save draft",
    "下書きを再読み込み": "Reload draft",
    "下書きを取り消す": "Cancel draft",
    "下記の通り、御請求申し上げますので、お支払約定日までに、\n下記の口座宛にお振り込み頂きますよう宜しくお願い申し上げます。":
        "Please pay the invoice amount shown below by the agreed payment date\nby transferring funds to the bank account listed below.",
    "下部の「チャット」を押す": "Tap Chat in the bottom navigation",
    "下部の「出勤表」を押す": "Tap Attendance in the bottom navigation",
    "不足中はホームの要対応を確認します。 個人番号やマイナンバーカード裏面は、通常の書類・資格欄へ登録しないでください。会社が必要とする資料と共有範囲を確認します。":
        "Check Action required on Home for missing items. Do not upload your Japanese individual number (My Number) or the back of your My Number card in regular document or qualification fields. Check which documents your company needs and who can access them.",
    "不足根拠や取引会社未設定の案内がある場合は元の登録を確認する":
        "If evidence is missing or a Client is unassigned, check the original record",
    "不足確認": "Check missing items",
    "予約・履歴・従来設定": "Reservations, history, and existing settings",
    "交通のショートカットと雨雲レーダーを開きます。": "Open travel shortcuts and the rain radar.",
    "交通カードには横4列・縦2行で8つのボタンを表示します。自宅と会社は、現在地と登録住所を使って公共交通・徒歩の経路をGoogleマップに表示します。最寄り駅、電車乗換、バス停、雨雲レーダーも開けます。その他①・その他②は管理者がこの端末で表示名とURLを設定できます。登録済みの項目は長押しして編集できます。交通カード本体を長押しすると並べ替えられます。":
        "The Travel card has eight buttons in four columns and two rows. Home and Company open public transport or walking directions in Google Maps using your current location and the saved address. You can also open nearest stations, train transfers, bus stops and rain radar. Administrators can set the display names and URLs for Other 1 and Other 2 on this device. Press and hold a saved item to edit it. Press and hold the Travel card itself to reorder it.",
    "交通カードの「雨雲」で雨雲レーダーを開く": "Tap Rain radar on the Travel card",
    "交通費": "Transport allowance",
    "人員管理": "Staff management",
    "人工（1 または 0.5）": "Worker-days (1 or 0.5)",
    "今回は更新しない": "Skip this update",
    "今回追加しようとした原文": "Original text being added",
    "今後の毎月登録を停止": "Stop future monthly registration",
    "今日の勤務先を「1つの現場」か「複数現場を回るルート」のどちらか一方で選びます。":
        "For today’s workplace, choose either one site or a route visiting multiple sites.",
    "他人の資格証は一般ユーザーから見えません。":
        "Standard users cannot view other people's qualification certificates.",
    "付与された権限の範囲で、現場とメンバーの運用を支えます。":
        "Support site and member operations within your assigned permissions.",
    "付与された管理権限で、車両書類・走行距離とルートの地点を管理します。":
        "Use assigned management permissions to manage vehicle documents, mileage and route stops.",
    "代表者の役職を入力": "Enter the representative’s job title",
    "代表者の携帯電話番号": "Representative’s mobile phone number",
    "代表者を登録する会社": "Company for representative registration",
    "代表者を設定できる会社がありません。":
        "No company is available for representative registration.",
    "代表者名を保存": "Save representative’s name",
    "代表者名（80文字以内）": "Representative’s name (up to 80 characters)",
    "代表者氏名": "Representative’s full name",
    "代表者電話番号": "Representative’s phone number",
    "以前の角印を表示": "Show previous seal",
    "以後は第2パスワードまたはFace IDで開く":
        "Afterward, open with your second password or Face ID",
    "仮登録して表示を確認": "Save draft and preview",
    "仮登録を保存できませんでした。もう一度お試しください。": "The draft could not be saved. Try again.",
    "仮登録を読み込めませんでした。再読み込みしてください。":
        "The draft could not be loaded. Reload the page.",
    "仮登録済み・未配信": "Draft saved · Not published",
    "件名": "Subject",
    "件名 ／ 工期": "Subject / Construction period",
    "休み → 有給": "Day off → Paid leave",
    "休み→有給": "Day off → Paid leave",
    "休憩を除いた実際の時間を入力します。該当なしなら空欄で進めます。":
        "Enter actual hours excluding breaks. Leave blank when not applicable.",
    "休憩を除く実勤務時間": "Actual hours excluding breaks",
    "休日": "Holiday",
    "会社": "Company",
    "会社からの利用申請": "Company access applications",
    "会社から指定された必要書類と、自分の免許・資格証を登録します。":
        "Register the documents your company requires, along with your own licenses and qualification certificates.",
    "会社から申請する": "Apply as a company",
    "会社から申請する・申請状況を確認する": "Apply as a company and check application status",
    "会社が未登録の相手にも招待できます":
        "You can also invite a company that has not registered yet",
    "会社で承認担当者に設定された場合、確定済み日報の修正申請を承認できます。":
        "If your company designates you as an approver, you can approve requests to change finalized daily reports.",
    "会社に登録した3枠を一元管理します。改名は同じ手当、廃止後の登録は新しい手当として履歴を残します。保存結果が不明な時は再送せず再確認してください。日報の回数と給与への自動反映はまだ準備中です。":
        "Manage the company’s three registered allowance slots together. Renaming preserves the same allowance; registering after discontinuation records a new allowance in the history. If a save result is uncertain, check it again instead of resending. Daily report counts and automatic payroll updates are being prepared.",
    "会社のSKO利用者から受け取った初期パスワード、またはQRコードで最初のログインを行います。":
        "Log in for the first time with the initial password or QR code provided by an SKO user at your company.",
    "会社の代表者を招待する": "Invite a company representative",
    "会社の保険者・都道府県・事業区分などの適用条件を確認しました":
        "I have checked the company’s insurer, prefecture, business category, and other applicable conditions",
    "会社の保険者・都道府県・事業区分を確認して保存してください。既存料率は変更されません。登録済み確認値は会社条件が変わると再確認が必要になります。":
        "Check and save the company’s insurer, prefecture, and business category. Existing rates are retained. Previously confirmed values require another review when company conditions change.",
    "会社の所属なし": "No company affiliation",
    "会社の承認状態を確認": "Check the company's approval status",
    "会社の料率": "Company rates",
    "会社の料率・適用月・情報元と年度PDF資料を確認できます。設定の変更・適用は管理者が行います。確認値は登録済み資料の値です。公式資料の取得・設定への適用は会社管理者が行います。給与への適用は個別給与設定で管理します。「住民税一括入力」から前・現在の通知額と年度、最終更新日を閲覧できます。変更は会社管理者が行います。":
        "Review company rates, applicable months, sources, and annual PDF reference materials. An Administrator changes and applies the settings. Confirmed values come from registered materials. The company Administrator obtains official materials and applies them to settings. Payroll application is managed in individual payroll settings. Open Bulk resident tax entry to view previous and current notified amounts, years, and last update dates. The company Administrator makes changes.",
    "会社の申請を審査するには、2つのパスワードを入力してください。":
        "Enter both passwords to review company applications.",
    "会社の適用条件": "Applicable company conditions",
    "会社の適用条件と資料を確認して料率を設定します。未設定項目の編集には利用者指定の初期入力値を表示します。既存値は保持し、適用月・情報元の入力と確認後に保存します。支援金の負担内訳は資料確認が必要です。新規編集では被用者保険の標準折半値を選んで入力できます。会社条件と適用月を確認して「最新の公式料率を取得」を押すと、対応する公式資料の値を比較できます。取得だけでは設定を変更しません。\n\n適用月・資料の詳細から情報元と給与対象月・支払月を確認できます。変更履歴は画面下で開けます。\n\n保存結果が不明な場合は再送せず、再読み込みで保存値を確認してください。確認できるまで変更操作を停止します。\n\n「住民税一括入力」では通知額を従業員ごとに確認し、同額でも更新できます。前・現在の額と年度は表示専用で、記入枠と更新ボタンだけで操作します。元に戻す操作は直前の自分の更新を確認して実行します。個別の住民税入力も引き続き使えます。個別給与設定の「給与の税計算」で加入条件・標準報酬・適用開始月を確認して自動計算へ切り替えます。介護保険は登録した生年月日と保険適用月から判定します。":
        "Review applicable company conditions and reference materials before setting rates. Unset fields show the initial input values specified by the user. Existing values are retained; enter and verify the applicable month and source before saving. Check the reference materials for the support contribution split. For new entries, the standard equal employer/employee split for employee insurance can be selected. Confirm company conditions and the applicable month, then select Get latest official rates to compare supported official values. Retrieving values does not change settings.\n\nReview the source, payroll month, and payment month in the applicable month and reference details. Open change history at the bottom of the screen.\n\nIf a save result is uncertain, reload to check the saved values instead of resending. Further changes are paused until the result is verified.\n\nBulk resident tax entry lets you check notified amounts for each employee and update even unchanged amounts. Previous and current amounts and years are display-only; use the input fields and update buttons. Undo verifies your own most recent update before applying it. Individual resident tax entry remains available. Under Tax calculation in individual payroll settings, verify coverage conditions, standard remuneration, and the starting month before switching to automatic calculation. Long-term care insurance is determined from the registered date of birth and insurance application month.",
    "会社の適用条件を保存": "Save applicable company conditions",
    "会社の適用条件を編集": "Edit applicable company conditions",
    "会社をSKOに招待": "Invite a company to SKO",
    "会社を削除しますか？": "Delete this company?",
    "会社を検索・連携": "Search and link companies",
    "会社を登録する": "Register a company",
    "会社データ / 写真を管理 / 内容を確認して送信":
        "Company data / Manage photos / Review and send",
    "会社データを保存": "Save company data",
    "会社データを反映": "Apply company data",
    "会社メンバーなら従業員登録を作れます。": "Company members can create employee registrations.",
    "会社ロゴ": "Company logo",
    "会社・月を選び、表示したPDFをプレビュー・印刷・保存・共有します。":
        "Select a company and month to preview, print, save and share the displayed PDF.",
    "会社・本人の基本情報を登録します。登録後も設定画面から修正できます。":
        "Register company and personal information. You can edit it later in settings.",
    "会社・現場に設定している名称": "Name configured for the company or site",
    "会社住所から地図、電話番号から電話発信画面を開けます。使用中の会社は削除せず理由を確認します。協力会社の支払証明書単価は支払証明書設定です。契約金額、現場請求単価、社員給与単価は別の設定です。":
        "Tap the company address for a map or a phone number for the dialing screen. If a company is in use, review the reason it cannot be deleted. Subcontractor payment certificate rates are set in Payment certificate settings. Contract amounts, site billing rates and employee pay rates are separate settings.",
    "会社共通の料率を管理します。給与への適用は個別給与設定の「給与の税計算」で確認します。":
        "Manage company-wide rates. Check payroll application under Tax calculation in individual payroll settings.",
    "会社共通の税率・保険料率": "Company-wide tax and insurance rates",
    "会社共通手当": "Company-wide allowances",
    "会社共通手当の使い方": "How to use company-wide allowances",
    "会社共通手当は準備中です。既存の会社設定をご利用ください。":
        "Company-wide allowances are being prepared. Use the existing company settings.",
    "会社共通手当を保存しました。選択中の給与形態・時間／日／月の区分を保持しています。":
        "Company-wide allowances saved. The selected pay type and hourly/daily/monthly categories are retained.",
    "会社内のPDF資料を管理します。給与の自動計算は「個別給与設定」→「給与の税計算」で設定します。":
        "Manage the company’s PDF reference materials. Configure automatic payroll calculation under Individual payroll settings → Tax calculation.",
    "会社単位で一括保存": "Save all for this company",
    "会社単位の一括保存では未保存の対象を確認してから実行する":
        "Before a company-wide bulk save, check which items remain unsaved",
    "会社印を拡大して確認": "Enlarge and review company seal",
    "会社名": "Company name",
    "会社名 *": "Company name *",
    "会社名 または SKO会社ID": "Company name or SKO company ID",
    "会社名と自分の名前を確認": "Check the company name and your name",
    "会社名・会社電話番号・代表者氏名・代表者電話番号・郵便番号・住所・メール・法人番号・備考を確認/編集できます。住所を押すと地図、会社・代表者の電話番号や備考内の電話番号を押すと電話発信画面が開きます。1日単価・月単価・平米単価・請負金額を設定できます。削除時は確認画面を表示し、関連契約設定も削除されます。SKO未連携の協力会社でも支払証明書の計算対象にできます。後からSKO連携する場合は同一会社であることを確認して統合します。":
        "Review or edit the company name and phone, representative name and phone, postal code, address, email, corporate number and notes. Tap addresses for maps and company, representative or note phone numbers for dialing. Set daily, monthly, per-square-meter and fixed contract amounts. Deletion requires confirmation and also removes related contract settings. Subcontractors without an SKO link can still be included in payment certificate calculations. If linking later, verify that it is the same company before merging.",
    "会社名・法人番号で検索 → 申請 → 相手が承認 → 双方の一覧へ反映":
        "Search by company name or corporate number → Apply → Other company approves → Added to both lists",
    "会社名・法人番号（2文字以上）":
        "Company name or corporate number (at least 2 characters)",
    "会社名（屋号）": "Company name (trade name)",
    "会社専用のPNGを選び、プレビューして保存します。過去の帳票の印影は変わりません。":
        "Choose a company-specific PNG, preview it, and save. Seals on historical documents are retained.",
    "会社情報と契約金額を登録し、現場や帳票の参照先を確認します。":
        "Register company details and contract amounts, then check their use by sites and documents.",
    "会社情報と帳票設定、会社提出書類の写真を管理し、指定した上位会社へ送信します。":
        "Manage company information, document settings and company submission photos, then send them to the designated upstream company.",
    "会社情報の変更通知・更新確認":
        "Company information change notifications and update review",
    "会社情報の画面を開く": "Open company information",
    "会社情報は後で登録する": "Register company information later",
    "会社情報を変更しますか？": "Change company information?",
    "会社情報を登録すると、現場・出勤・請求書などの会社機能を利用できます。":
        "Registering company information enables company features such as sites, attendance, and invoices.",
    "会社情報を編集": "Edit company information",
    "会社情報を編集して変更内容を保存する": "Edit company details and save the changes",
    "会社情報・振込先などを確認して会社データを保存する":
        "Check company information and bank transfer details, then save Company data",
    "会社情報更新の使い方": "How to update company information",
    "会社情報登録": "Register company information",
    "会社指定書類を一覧で管理します。": "Manage company-required documents in one list.",
    "会社接続申請がある場合は対象会社を確認して承認または拒否する":
        "For a company connection request, verify the company before approving or rejecting",
    "会社接続申請が届いています": "A company connection request has arrived",
    "会社提出書類として、出所会社を保持したまま上位会社へ送信します。":
        "Send to the upstream company as company submission documents while retaining the originating company.",
    "会社提出書類に表・裏・追加写真を選び、順序と個別プレビューを確認する":
        "Select front, back and additional photos for company submission documents, then check their order and individual previews",
    "会社提出書類を一覧から削除": "Remove company submission documents from the list",
    "会社条件が変更されています。再確認が必要": "Company conditions have changed. Review required",
    "会社条件の変更履歴": "Company condition change history",
    "会社条件は未登録です": "Company conditions have not been registered",
    "会社条件を確認": "Review company conditions",
    "会社検索・連携の使い方": "How to search and link companies",
    "会社検索・連携申請を利用する": "Enable company search and link requests",
    "会社検索・連携設定": "Company search and linking settings",
    "会社管理者のみ変更できます": "Only a company Administrator can change this",
    "会社管理者は「設定」→「会社検索・連携設定」から利用を切り替えます。初期状態はOFFです。検索・申請・承認には自社と相手の両方をONにしてください。OFFでも履歴は削除しません。\n\n会社名・法人番号で検索し、開始月を選んで申請します。取引会社から申請すると自社は相手の協力会社、協力会社から申請すると自社は相手の取引会社になります。相手の管理者が承認した時だけ双方の一覧へ追加します。\n\n送信済み申請は承認前なら取り消せます。受信した申請は開始月・会社情報を確認して承認または却下してください。社員情報・給与・契約単価は自動共有しません。":
        "A company Administrator can enable this under Settings → Company search and linking settings. It is initially off. Both your company and the other company must enable it for search, requests, and approvals. Turning it off retains history.\n\nSearch by company name or corporate number, choose a starting month, and apply. Applying from a Client makes your company their Subcontractor; applying from a Subcontractor makes your company their Client. Both lists are updated only after the other company’s Administrator approves.\n\nYou can cancel a sent request before approval. Review the starting month and company information before approving or rejecting received requests. Employee information, payroll, and contract rates are not shared automatically.",
    "会社管理者は「設定」→「連携会社情報の更新確認」から変更通知を切り替えます。初期状態はOFFです。新しい変更通知を受け取るには変更元・受信側の両方をONにしてください。OFFでは更新承認を停止し、保存済み履歴は削除しません。\n\n旧登録情報と、会社本人が変更した更新候補を比較してください。「更新する」を確認した場合だけ自社の登録内容へ反映します。旧情報と更新日時は履歴に残ります。「今回は更新しない」では登録内容を維持します。\n\n契約単価・従業員の手当・過去帳票は変更されません。通知は右上のベルから繰り返し確認できます。":
        "A company Administrator can change notifications under Settings → Review linked company updates. It is initially off. Both the source and recipient must enable it to receive new change notifications. Turning it off pauses update approvals and retains saved history.\n\nCompare the old registered details with updates made by the company itself. Your registered details are updated only after you confirm Update. Previous details and update dates remain in history. Skip this update retains the current details.\n\nContract rates, employee allowances, and historical documents remain unchanged. Review notifications anytime from the bell in the top right.",
    "会社角印の表示ON・OFFと保存した印影を確認する":
        "Check whether the company seal is enabled and review the saved seal image",
    "会社設定と権限を必要に応じて変更": "Update company settings and permissions as needed",
    "会社設定に戻す": "Restore company settings",
    "位置情報がない地点や地図を開けない場合は登録住所と取得状態を確認する":
        "If a location is missing or the map cannot open, check the saved address and location retrieval status",
    "住所、緊急連絡先、本人写真など、画面に案内される本人情報を確認して本登録を申請します。":
        "Review the requested information, such as your address, emergency contact and profile photo, then submit your registration for approval.",
    "住所など": "Address and other details",
    "住民税だけ保存": "Save resident tax only",
    "住民税の一覧を再読み込み": "Reload resident tax list",
    "住民税の切替通知（会社共通）": "Resident tax change notifications (company-wide)",
    "住民税の設定方式を確認できません。住民税は変更せず、他の給与設定を保存できます。":
        "The resident tax setup method could not be verified. You can save other payroll settings without changing resident tax.",
    "住民税は「住民税だけ保存」で保存してください。":
        "Use Save resident tax only to save resident tax.",
    "住民税は専用の住民税だけ保存を使い、保存後の状態を確認する":
        "Use Save residence tax only for residence tax, then check the saved result",
    "住民税は確認できないため、この保存では変更しません。":
        "Resident tax could not be verified and will not be changed by this save.",
    "住民税を再読み込み": "Reload resident tax",
    "住民税更新の使い方": "How to update resident tax",
    "作成について": "About creation",
    "作成中…": "Creating…",
    "作成結果を確認できませんでした。": "The creation result could not be verified.",
    "作成結果を確認できませんでした。入力内容を確認してください。":
        "The creation result could not be verified. Check the details you entered.",
    "作業する現場を選び、青い現場到着を押す":
        "Choose the site where you will work and tap the blue Arrive at site button",
    "作業内容・時間・手当を入力": "Enter the work details, hours and allowances",
    "作業員": "Worker",
    "作業員・現場の一致した候補と要確認の候補を分けて見る":
        "Distinguish matched workers and sites from candidates needing review",
    "作業報告の報告者サインを保存してから、本人の勤務実績を確認します。":
        "Save the reporter’s signature on the work report before reviewing the person’s work records.",
    "使い方・説明書の機能別目次から必要な章またはPDFを開く":
        "Open a chapter or PDF from the feature contents in Help and manuals",
    "使用する明細": "Statement to use",
    "例：7.5": "Example: 7.5",
    "例：とび工　安全設備・足場組立解体作業":
        "Example: Scaffolder · Safety equipment and scaffolding assembly/dismantling",
    "例：前借り": "Example: Advance payment",
    "例：前借り、道具代、交通費": "Examples: Advance payment, tools, transport",
    "例：建設業許可証": "Example: Construction business license",
    "例：東京都墨田区○○1-2-3": "Example: 1-2-3, Sumida-ku, Tokyo",
    "例：翌月10日 / 令和8年11月10日":
        "Example: 10th of the following month / November 10, 2026",
    "保存された原本の形式を保持します。過去書類に新しい条項は追加しません。":
        "Preserve the format of the saved original. New clauses are not added to historical documents.",
    "保存したシフトを確定": "Finalize saved shifts",
    "保存したデータを開く": "Open saved data",
    "保存した人工・単価・消費税・法定福利費は変わりません。":
        "Saved worker-days, rates, consumption tax, and statutory welfare costs remain unchanged.",
    "保存した写真は履歴に保持されます。変更は確定後に反映します。":
        "Saved photos are retained in history. Changes take effect after confirmation.",
    "保存した集計から請求書の下書きを作る": "Create an invoice draft from the saved totals",
    "保存して確定": "Save and confirm",
    "保存して通知": "Save and notify",
    "保存しました": "Saved",
    "保存し直さず、保存済みの設定を読み直します。表示中の未保存入力は置き換わります。":
        "Reload saved settings without saving again. Current unsaved input will be replaced.",
    "保存する": "Save",
    "保存すると承認待ちに戻ります。承認済みの振り分けは解除され、再承認が必要です。確定済み帳票は変更されません。":
        "Saving returns this item to awaiting approval. Approved allocations are cleared and require reapproval. Finalized documents remain unchanged.",
    "保存するを押し、保存したデータを開く": "Tap Save, then open the saved data",
    "保存データを再読み込み": "Reload saved data",
    "保存・共有結果を照会": "Check save and sharing results",
    "保存先は協力会社・出所会社・データ種別です。保存済みの項目と未保存の項目を区別します。再転送は保存した出所を保持し、送信先と対象を最終確認します。表示・承認・保存・再転送は付与された既存権限に従います。":
        "The save destination is organized by Subcontractor, source company and data type. Distinguish saved from unsaved items. Forwarding preserves the saved source; verify the recipient and selected items before confirming. Viewing, approval, saving and forwarding follow existing assigned permissions.",
    "保存先：協力会社 → 出所会社 → データ種別":
        "Save location: Subcontractor → Originating company → Data type",
    "保存前のプレビューを確認し、設定を保存する": "Review the preview before saving the settings",
    "保存原本・共有状態を再照会": "Check saved originals and sharing status again",
    "保存原本・共有状態を確認": "Check saved originals and sharing status",
    "保存対象の記録はありません。攻撃がなかったことや安全性を証明しません。":
        "No records are available to save. This does not prove the absence of attacks or establish safety.",
    "保存小計に対する率。空欄を0%にしません。":
        "Rate applied to the saved subtotal. A blank value is not converted to 0%.",
    "保存後に新しい下書きの計算元と金額を確認する":
        "After saving, check the calculation source and amount in new drafts",
    "保存後の写真一覧を確認する": "Check the photo list after saving",
    "保存後の状態と対象となる給与期間を確認する":
        "Check the saved status and affected payroll period",
    "保存時の会社条件を資料の適用条件の記録へ反映します":
        "Record the company conditions at saving in the reference material’s applicability details",
    "保存時の数量と単価を使用します。過去の取引先・現場名・税福利条件を明示し、登録済み対象月経費を含む金額を確認してから下書きを作成します。作成後の登録経費変更は、この画面から金額を確認して更新できます。承認済み・確定済み・手動編集済みの下書きは変更しません。承認と発行は既存の請求書画面で行います。":
        "Use quantities and rates recorded at saving. Specify the historical Client, site name, and tax/welfare conditions, then review the amount including registered expenses for the target month before creating a draft. Expense changes made afterward can be reviewed and applied here. Approved, finalized, and manually edited drafts are retained. Approve and issue using the existing invoice screen.",
    "保存書類と現在の閲覧権限を確認して開きます。":
        "Check the saved document and your current viewing permission before opening.",
    "保存済みの共通手当を同じ項目IDで引き継ぎます。空の固定枠は追加しません。今回の編集・削除内容を確認して保存します。":
        "Carry forward saved common allowances with the same item IDs. Empty fixed slots are not added. Review this edit’s changes and deletions before saving.",
    "保存済みの共通手当を確認できません。勤務日を選び直して再読み込みしてください。":
        "Saved common allowances could not be verified. Select the workday again and reload.",
    "保存済みの単位を引き継ぎます。": "The saved unit is carried forward.",
    "保存済みの原文": "Saved original text",
    "保存済みの受信者を選択候補として確認できません":
        "Saved recipients could not be verified as available choices",
    "保存済みの対象期間・料率・本人負担額":
        "Saved applicable period, rates, and employee contribution",
    "保存済みの承認結果を確認": "Review saved approval result",
    "保存済みの状態を確認": "Check saved state",
    "保存済みの追加手当を給与へ反映": "Apply saved additional allowances to payroll",
    "保存済みの選択は保持しています。利用できる項目を選び直すか、使わないを選択してください。":
        "Saved choices are retained. Choose an available item again, or select Do not use.",
    "保存済みデータを追加": "Add saved data",
    "保存済み共通手当を給与へ適用": "Apply saved common allowances to payroll",
    "保存済み履歴の確認": "Review saved history",
    "保存済み履歴（現在単価で再計算しません）": "Saved history (not recalculated at current rates)",
    "保存済み手当を適用": "Apply saved allowances",
    "保存済み明細の計算結果を表示しています。現在の条件での再計算は行っていません。":
        "Showing calculation results from the saved statement. These have not been recalculated using current conditions.",
    "保存済み未確認行へ語句ルールを再適用": "Reapply phrase rules to saved unverified rows",
    "保存済み状態を再確認": "Check saved state again",
    "保存状態を再確認": "Check save status again",
    "保存状態を再読み込み": "Reload save status",
    "保存状態を確認": "Check save status",
    "保存結果が不明です。設定を再読み込みして確認するまで、変更操作を停止しています。":
        "The save result is unknown. Further changes are paused until you reload the settings and verify the saved values.",
    "保存結果の確認が必要です。住民税を再読み込みしてください。":
        "The save result needs verification. Reload resident tax.",
    "保存結果の確認中です。再送せず、再読み込みしてください。":
        "The save result is being checked. Reload instead of resending.",
    "保存結果を照会": "Check save result",
    "保存結果を照合": "Reconcile save result",
    "保存結果を確認できません。社員情報に戻り登録状態を再確認してください。":
        "The save result could not be verified. Return to employee details and check the registration status.",
    "保有者": "Holder",
    "保留・登録済み対象を選び直す": "Choose a pending or registered target again",
    "保留中の写真申請を再確認": "Check pending photo applications again",
    "保管場所（駐車場の住所）": "Storage location (parking address)",
    "保険の未選択は未加入として保存されます。保存までは従来の固定月額を使用します。登録済みの条件は、再インストールしても引き継ぎます。":
        "Unselected insurance is saved as not enrolled. Existing fixed monthly amounts remain in use until saving. Registered conditions are retained after reinstalling.",
    "保険別の月額を手入力": "Enter monthly amounts for each insurance type",
    "保険料": "Insurance premiums",
    "保険料の基準・適用月": "Insurance basis and applicable month",
    "保険料の計算根拠": "Insurance calculation basis",
    "保険料の設定": "Insurance settings",
    "保険料を設定": "Set insurance premiums",
    "保険料・税の変更履歴": "Insurance and tax change history",
    "保険料・税の手動調整を確認できます。": "Review manual insurance and tax adjustments.",
    "保険者": "Insurer",
    "信頼済み端末の確認・ロック・登録解除": "Review, lock, or unregister trusted devices",
    "信頼済み端末を使えない場合は緊急復旧":
        "Use emergency recovery if a trusted device is unavailable",
    "修正": "Edit",
    "修正では変更する項目・金額・反映対象日を確認して修正を保存する":
        "For a correction, check the changed item, amount and effective date, then save",
    "修正を保存": "Save corrections",
    "修正内容を保存": "Save changes",
    "個人の経費一覧を開く": "Open personal expenses",
    "個人別表示": "Individual view",
    "個人情報は必要な範囲だけ扱う":
        "Access only the personal information needed for the task",
    "個人番号やマイナンバーカード裏面を添付しないでください。利用開始は表示される承認状態と会社の案内を確認します。":
        "Do not attach your Japanese individual number (My Number) or the back of your My Number card. Check the displayed approval status and your company's instructions before starting.",
    "個人番号やマイナンバーカード裏面を通常の書類・資格欄へ登録・送付するよう求めないでください。申請内容に不要な個人番号資料が含まれる場合は、その資料を共有・再転送せず会社の担当者へ対応を確認してください。承認は付与された権限と画面の案内に従います。":
        "Do not ask users to upload or send their Japanese individual number (My Number) or the back of their My Number card through regular document or qualification fields. If an application contains unnecessary individual-number documents, do not share or forward them. Ask the responsible company contact how to handle them. Follow your assigned permissions and the on-screen guidance when approving.",
    "個人銀行口座": "Personal bank account",
    "個別の計算条件": "Individual calculation conditions",
    "個別トークを一覧から削除しますか？": "Remove this direct chat from the list?",
    "個別画面は項目を表で表示し、必要書類の顔写真を参照します。家族構成・扶養家族の氏名・生年月日・続柄は、プロフィールと同じ保存済み情報を表示します。管理者・閲覧者・サブ管理者が閲覧できます。閲覧者には編集・送信・印刷を表示しません。社員番号は会社ごとに自動採番し、任意の番号にも変更できます。同じ会社で使用済みの番号は登録できません。所属・職種・入社日は社員データに保存し、本人プロフィールも同じ情報を参照します。登録済みの社員個人情報を変更する場合は承認申請になります。社員個人情報の承認者は管理者が1〜3名で登録でき、申請時に必要な承認人数は登録済み承認者数です。1名登録なら1名、2名登録なら2名、3名登録なら3名の承認で反映されます。申請者本人は自分の申請を承認できません。氏名と会社内の社員番号を確認してください。社員番号は同じ会社内で重複できません。社員データの登録情報を給与明細にも使用します。":
        "Individual screens show fields in a table and use the profile photo from required documents. Family composition, dependants' names, dates of birth and relationships use the same saved information as the profile. Administrators, Viewers and Sub-administrators can view it. Viewers are not shown Edit, Send or Print here. Employee numbers are assigned per company and can be changed to a custom number, but duplicates within a company are not allowed. Department, job type and joining date are saved in employee data and referenced by the personal profile. Changes to registered personal information require approval. Administrators designate one to three approvers; the number registered for a request is the required approval count. One, two or three registered approvers require one, two or three approvals respectively. Applicants cannot approve their own requests. Check the person's name and company employee number. Employee numbers must be unique within the company. Saved employee details are also used on payslips.",
    "個別給与設定で保存した手入力修正を保持します。解除は控除の月単位で「自動計算に戻す」を選んでください。":
        "Manual changes saved in individual payroll settings are retained. To remove an override, select Return to automatic calculation for the deduction’s month.",
    "個別給与設定で適用するため、勤務日ごとには選択しません。":
        "Applied in individual payroll settings, so it is not selected for each workday.",
    "候補がない場合は読み取り結果を修正して入力":
        "If no suggestion is available, correct and enter the extracted result",
    "候補総額：{value0}": "Proposed total: {value0}",
    "停止する": "Disable",
    "停止を確認": "Confirm disabling",
    "健康保険の標準報酬月額：{value0}円":
        "Standard monthly remuneration for health insurance: JPY {value0}",
    "健康保険：{value0}・厚生年金：{value1}":
        "Health insurance: {value0} · Employees' pension: {value1}",
    "健康保険：平均月収63,000円未満は58,000円、1,355,000円以上は上限の1,390,000円を計算基準にします。":
        "Health insurance: use JPY 58,000 when average monthly income is below JPY 63,000, and the upper limit of JPY 1,390,000 when it is JPY 1,355,000 or more.",
    "備考": "Remarks",
    "備考: {value0}": "Notes: {value0}",
    "備考・フッター": "Remarks and footer",
    "備考（任意）": "Remarks (optional)",
    "備考（変更前）：{value0}": "Notes before change: {value0}",
    "備考（変更後）：{value0}": "Notes after change: {value0}",
    "備考：{value0}": "Notes: {value0}",
    "元に戻す": "Undo",
    "元のLINE投稿と登録済み社員・現場を照合する":
        "Compare the original LINE post with registered employees and sites",
    "元の出勤・退勤記録を確認できない日報：{value0}件。日報は保存されていますが、この画面から数量を申請できません。管理者に日付・現場・保存済み日報の確認を依頼してください。":
        "Daily reports with unavailable original clock-in/out records: {value0}. The reports are saved, but quantities cannot be submitted from this screen. Ask an Administrator to check the dates, sites and saved reports.",
    "元の出所会社と転送経路を保持したまま送信します。":
        "Send while retaining the originating company and forwarding path.",
    "元の帳票が更新されています。旧版の別添は保持しています。新しい当月の内容を確認して保存し直してください。":
        "The original document has been updated. The previous attachment is retained. Review and save the new content for the current month.",
    "元の手続きを照合": "Reconcile the original procedure",
    "元の投稿は変更しません。曖昧な読み取りは月別表で確認します。":
        "Original posts remain unchanged. Review ambiguous extraction in the monthly table.",
    "元の書類に登録された金額です。この入力画面では変更しません。":
        "This amount is registered in the original document and will not be changed on this input screen.",
    "元データを取り込むと語句が表示されます": "Terms appear after source data is imported",
    "元データ取込": "Import source data",
    "元データ取込へ": "Go to source data import",
    "元帳票の計算条件が未確定です。先に元帳票を確認してください。":
        "Calculation conditions for the original document are unconfirmed. Review the original first.",
    "元本文を確認して手入力できます。1つの投稿から複数行を追加する場合も、投稿を開いて振り分けます。":
        "Review the original message and enter details manually. To add multiple rows from one post, open the post and allocate them.",
    "先にチャットでグループを作成してください。": "Create a group in Chat first.",
    "先に会社の適用条件を保存してください。": "Save the applicable company conditions first.",
    "先に会社一覧に招待先を登録してください。":
        "Register the invitation recipient in the company list first.",
    "先に作業内容を保存し、報告者サインを登録してください。":
        "Save the work details and the reporter's signature first.",
    "先に別の管理者またはサブ管理者を承認担当者へ追加してから、この担当者を外してください。":
        "Add another Administrator or Sub-administrator as an approver before removing this person.",
    "先に利用可能なメール・電話番号の確認を完了してください。":
        "First verify an available email address or phone number.",
    "先に社員・作業員を登録してください": "Register employees and workers first",
    "先に資格マスターを追加してください": "Add qualifications to the master list first",
    "先に通信グループが必要です。会社設定と参加グループの権限に従います。写真やアルバムの削除は元に戻せません。アルバム削除では中の写真も対象になるため、必要な写真がないか先に確認してください。":
        "A communication group must exist first. Access follows company settings and group permissions. Photo and album deletion cannot be undone. Deleting an album also deletes its photos, so check for any photos you need first.",
    "先に通信グループが必要です。表示できる範囲は会社設定と参加グループの権限に従います。ノートには本文を保存します。添付写真はアルバム、ファイルのやり取りはチャットで確認してください。":
        "A communication group must exist first. Visibility follows company settings and group permissions. Notes store text. Use Albums for photos and Chat for shared files.",
    "先頭20件": "First 20 items",
    "先頭の0も含めて7桁入力してください。": "Enter all 7 digits, including leading zeros.",
    "免除を保存できませんでした。書類を再読み込みして確認してください。":
        "Could not save the exemption. Reload the document to check.",
    "入れ替えできませんでした: {error}": "Could not replace the approver. {error}",
    "入力に戻る": "Back to input",
    "入力の流れ・サインの説明": "Input steps and signature guide",
    "入力を保持": "Keep input",
    "入力を停止しました。元の画面から開き直してください。":
        "Input has been stopped. Reopen from the original screen.",
    "入力を反映して現場一覧へ": "Apply input and return to site list",
    "入力を変更する": "Change input",
    "入力を破棄": "Discard input",
    "入力を破棄して再読み込み": "Discard input and reload",
    "入力を破棄して再読み込みしますか？": "Discard input and reload?",
    "入力を確定": "Confirm input",
    "入力・プレビューを閉じて、作成済み下書きと履歴を再読み込みします。":
        "Close input and preview, then reload created drafts and history.",
    "入力中の修正を保存してから設定を開いてください。":
        "Save your current corrections before opening settings.",
    "入力中の単価を閉じて、保存済みの元データと履歴を確認します。":
        "Close the rates being entered and review saved source data and history.",
    "入力候補を作成できなかったため、保存済み日報の値を表示しています。勤務区分を選び、各項目を確認して保存してください。":
        "Input suggestions could not be created, so saved daily report values are shown. Choose the work category, check each item, and save.",
    "入力候補を再読み込み": "Reload input suggestions",
    "入力内容を確認": "Review input",
    "入力内容を確認してください": "Check your input",
    "入力単価による参考請求額 {value0}円":
        "Reference invoice amount using entered rates: JPY {value0}",
    "入力完了": "Input complete",
    "入力対象と必須項目を確認する": "Check the requested and required fields",
    "入力画面に戻る": "Return to input screen",
    "入力画面を開く": "Open input screen",
    "入力途中を保存": "Save progress",
    "入力途中を保存しました。まだ確定していません。":
        "Your progress has been saved. It is not finalized yet.",
    "入社日": "Employment start date",
    "入社日を未登録に戻す": "Clear joining date",
    "全体": "Overall",
    "全体 {value0}%": "Overall {value0}%",
    "全体を見る": "View all",
    "全体料率は従業員負担率＋会社負担率と一致させてください":
        "The total rate must equal the employee contribution rate plus the employer contribution rate",
    "全体表示に戻す": "Return to overall view",
    "全利用者に配信": "Publish to all users",
    "全員": "Everyone",
    "全員に適用できる共通手当だけ選択できます。選択を変更した場合、対象の勤務をその選択内容に置き換えます。":
        "Only common allowances applicable to everyone can be selected. Changing the selection replaces the choices for the affected work records.",
    "全員の住民税を更新": "Update everyone’s resident tax",
    "全員選択": "Select everyone",
    "全従業員を確認できないため、更新はできません。":
        "The update is unavailable because all employees could not be verified.",
    "全社員の出勤表をまとめて印刷": "Print all employee attendance sheets together",
    "全社員をA4横向きでプレビュー": "Preview all employees on landscape A4",
    "全部送る": "Send all",
    "公式アカウントの参加が確認できるLINEグループを、一覧から受信トークの入口として選びます。":
        "Select a LINE group where the official account's membership is verified as an entry point to received conversations.",
    "公式料率の施行年月 {value0}": "Official rate effective month: {value0}",
    "公式表の全等級とアプリの計算表の一致を確認済み":
        "All grades in the official table have been verified against the app’s calculation table",
    "公式表の標準報酬月額：{value0}〜{value1}":
        "Standard monthly remuneration in official table: {value0}–{value1}",
    "公開されたシフトはありません。": "No published shifts.",
    "公開案内はApp Store・Google Play・WEB版の公開済み経路をまとめたページです。":
        "The public guide brings together the published App Store, Google Play, and Web distribution links.",
    "公開版の案内ページ URL": "Public guide page URL",
    "共有": "Share",
    "共有された現場情報": "Shared site information",
    "共有先に使える連携済み協力会社はありません。":
        "No linked Subcontractor is available as a sharing recipient.",
    "共有先：{value0}": "Shared with: {value0}",
    "共有内容を最終確認": "Final review of shared content",
    "共有結果の保管記録（相手の承認は未確認）":
        "Saved sharing result (other party's approval unverified)",
    "共有結果を保管して閉じる": "Save sharing result and close",
    "共通手当を再読み込み": "Reload shared allowances",
    "内容": "Content",
    "内容: {value0}": "Content: {value0}",
    "内容と提出先を確認して本登録を申請する":
        "Check the details and recipient, then submit your registration",
    "内容と自社の角印を確認し、この内容での押印に同意します。":
        "I have reviewed the content and our company seal and agree to apply the seal to this content.",
    "内容と自社印を確認して承認": "Review content and company seal, then approve",
    "内容と自社印を確認して返信を再開": "Review content and company seal, then resume reply",
    "内容を修正": "Edit content",
    "内容を変更": "Change content",
    "内容を確認": "Review the details",
    "内容を確認して{value0}": "Review content and {value0}",
    "内容を確認して再転送（{value0}件）": "Review and forward again ({value0} items)",
    "内容を確認して既存の承認・発行を行う":
        "Review the details, then follow the existing approval and issue process",
    "内容を確認して申請": "Review and submit",
    "内容を確認して登録する": "Review the details and register",
    "内容を確認して送信": "Review and send",
    "再取得": "Retrieve again",
    "再確認": "Check again",
    "再計算": "Recalculate",
    "再設定する": "Set again",
    "再認証して収集記録を表示": "Verify identity again and view collected records",
    "再読み込みできませんでした: {value0}": "Could not reload: {value0}",
    "再読込": "Reload",
    "再転送できませんでした: {value0}": "Could not forward again: {value0}",
    "再転送の最終確認": "Final review before forwarding again",
    "再適用できる変更候補はありません。": "No changes are available to reapply.",
    "再適用プレビューは変更を保存してから開けます。":
        "Save the changes before opening the reapplication preview.",
    "再開する勤務を選択": "Select the shift to resume",
    "写真あり・写真なしの日報を個別に押す":
        "Tap an individual report marked With photos or Without photos",
    "写真あり・写真なしは保存済み日報に写真の記載があるかを示します。カレンダーの日付文字は土曜日が青、日曜日と日本の祝日が赤です。土曜日が祝日の場合は赤を優先します。同じ日の複数枚も個別に開けます。月まとめて共有保存は選択した月・現場の範囲を確認してから行います。確定後の修正には既存の承認ルールが適用されます。":
        "With photos and Without photos indicate whether a saved report contains photos. Saturdays are blue; Sundays and Japanese public holidays are red. A holiday on Saturday is red. Multiple reports for the same date can be opened separately. Before saving and sharing a month, check the selected month and site. Existing approval rules apply to changes after finalization.",
    "写真から選ぶ": "Choose from photos",
    "写真から金額候補を読み取り中です。金額は手入力もできます。":
        "Reading possible amounts from the photo. You can also enter the amount manually.",
    "写真のプレビュー": "Photo preview",
    "写真はまだありません。": "No photos yet.",
    "写真またはファイルを登録": "Add a photo or file",
    "写真を一覧から削除": "Remove photo from list",
    "写真を保存して登録後の表示を確認する":
        "Save the photos and check their appearance afterward",
    "写真を保存できませんでした: {value0}": "Could not save photo: {value0}",
    "写真を削除": "Delete photo",
    "写真を削除しますか？": "Delete this photo?",
    "写真を削除できませんでした: {value0}": "Could not delete photo: {value0}",
    "写真を取得できません。一覧から開き直してください。":
        "Could not retrieve the photo. Open it again from the list.",
    "写真を外す": "Remove photo",
    "写真を撮る": "Take photo",
    "写真を撮る、または写真を選ぶから領収書を選ぶ":
        "Choose Take photo or Select photo to attach the receipt",
    "写真を撮影して追加": "Take and add photo",
    "写真を添付する": "Attach photo",
    "写真を登録できませんでした: {value0}": "Could not register photo: {value0}",
    "写真を確定": "Confirm photo",
    "写真を確認できません。選び直してください。": "Could not verify the photo. Select it again.",
    "写真を表示できません。": "Cannot display the photo.",
    "写真を表示できませんでした: {value0}": "Could not display photo: {value0}",
    "写真を表示できませんでした。": "Could not display the photo.",
    "写真を読み込めません。": "Cannot load the photo.",
    "写真を追加できませんでした: {value0}": "Could not add photo: {value0}",
    "写真を選ぶ": "Choose photo",
    "写真を選択できませんでした: {value0}": "Could not select photo: {value0}",
    "写真を閉じるだけでは変更を保存しません。一覧から削除しても履歴と送信済みデータは残ります。送信した書類は出所会社を保持します。確定済み帳票の会社情報や印影を、現在の会社設定変更で書き換えません。社員給与単価は個別給与設定で扱います。":
        "Closing the photo screen alone does not save changes. Removing an item from the list retains its history and sent data. Sent documents retain their source company. Changes to current company settings do not rewrite company information or seals on finalized documents. Employee pay rates are managed in Individual payroll settings.",
    "写真ライブラリから選ぶ": "Choose from photo library",
    "写真ライブラリから選択": "Select from photo library",
    "写真・所属会社の公開情報は現在取得できません。":
        "Photo and public company information are currently unavailable.",
    "写真・期限・備考は変更しません。内容の変更には承認が必要です。":
        "Photos, expiry dates and notes will remain unchanged. Changes to the content require approval.",
    "写真撮影をキャンセルしたため、確認は登録していません。":
        "Photo capture was cancelled, so the confirmation was not registered.",
    "写真申請を確認してください: {value0}": "Check the photo request: {value0}",
    "写真申請を確認できませんでした。写真を再送せず同じ申請を再確認してください。":
        "Could not verify the photo request. Check the same request again without resending the photo.",
    "写真：{value0}枚 → {value1}枚": "Photos: {value0} → {value1}",
    "処理できませんでした: {value0}": "Could not complete the operation: {value0}",
    "処理後の承認状態を確認する": "Check the resulting approval status",
    "処理済み：{value0}": "Processed: {value0}",
    "出力を確認できません。A4原本を選ぶか、原本を開き直してください。":
        "Could not verify the output. Select an A4 original or reopen the original.",
    "出力内容のPDFプレビュー": "PDF output preview",
    "出勤 {value0}　退勤 {value1}": "Clock in: {value0} · Clock out: {value1}",
    "出勤と退勤が同じ年月日・時・分の場合は、秒が違っても退勤できません。翌分になってから再度お試しください。日付が違う同じ時・分は、この制限の対象外です。勤怠管理で同じ出退勤時刻を入力した場合も保存できません。週間表示は日付・曜日を大きめに同じ行へ表示し、祝日名は小さく細い文字で表示します。休みの日は右側だけに「休み」を表示します。小さい画面や文字拡大時は週間一覧を上下にスクロールできます。手当が多い日は横にスワイプして確認します。月間カレンダーは祝日を赤い日付で表示し、祝日名は表示しません。A4印刷プレビューはカレンダー右上の印刷ボタン、または画面下から開けます。プレビューを閉じるとフッター表示を戻します。出勤表一覧のフッターから、権限のある管理者・サブ管理者が勤怠管理を開けます。勤怠管理で出退勤の打刻だけがあり給与用の勤務記録がない日は「未確定」と表示します。保存済み打刻を確認し、出勤を選んで現場・人工・作業内容を登録してください。保存するまでは給与の日数へ加算しません。以前の出勤が履歴化済みと表示された場合は、記録と写真を保持して「新しい出勤を始める」で保留を解除し、新しく撮影・出勤してください。通信結果が未確認の場合は同じ記録で再確認します。GPSの小数表示がDBで丸められても同じ撮影記録として照合します。本人・会社・勤務・写真・時刻が違う記録は再利用しません。夜勤が翌朝・翌月へ続く場合も、退勤と日報は出勤した勤務日にまとめます。未退勤の勤務が複数ある場合は退勤対象を選択してください。日報からホームへ戻ると勤務状態を再確認します。退勤済みで未退勤の勤務がなければ「本日は退勤済」と表示し、退勤ボタンは無効になります。新しい出勤を登録できます。選択中の車両・ルートが停止中の場合は、通常出勤へ変更してください。出勤時の現場・ルート・車両を引き継ぎ、実際の出退勤時刻は保持します。週間表示は開いた時に本日を含む週を表示し、今日の勤務日は枠で確認できます。週/月を切り替え、月間集計では出勤日数・残業・早出・夜間・回数制手当を確認できます。日付・勤務修正・有給画面から戻った後も下部ナビを再表示します。勤務修正が承認された日は有給との重複を解消し、給与明細・請求書の自動計算にも反映します。同じ日の複数現場は勤務量を合算して確認してください。勤務区分と承認済み有給を確認し、重複を避けます。給与条件の警告がある場合は個別給与設定と会社の支給条件を確認してください。途中現場の記録が有効な会社では、複数現場ルートの出勤後、ホームの本日の勤怠報告にある「現場到着」「現場移動」から記録画面を開きます。青いボタンだけ操作でき、到着後は移動、移動後は次の到着が青になります。未出勤・退勤済み・記録を確認できない場合は無効です。GPS＋写真方式は到着時に位置と写真を記録し、移動時は時刻のみ記録します。手動方式は到着・移動とも時刻のみ記録します。作業する登録済みルートの現場を選び、「現場到着」を押します。途中現場は保存後の案内を確認してホームへ戻り、作業終了時に「現場移動」を押します。移動の保存と日報・サイン（または作成しない）の完了後、次の現場到着の案内を確認してホームへ戻ります。最後の現場に到着すると到着・移動ボタンは無効になり、退勤だけ操作できます。退勤保存時に最後の現場を同時に終了し、日報・サインを登録します。取得失敗は直ちに案内し、確認で閉じても記録に残します。保留中はホームの「保留記録を再確認」から対象と写真を変更せず同じ記録を再確認します。現場移動の保存後、この訪問の日報を作成するか選びます。日報を途中で閉じた場合はホームの「現場別日報を再開」で続けられます。退勤後・機能OFF・勤務報告を非表示にした場合も再開できます。署名完了または作成しないの確定後に次の現場へ進みます。同日の同じ現場も訪問ごとに分かれます。":
        "You cannot clock out in the same calendar minute as clock-in, even if the seconds differ. Try again in the next minute. Matching times on different dates are allowed. Attendance management also prevents saving identical clock-in and clock-out times. Weekly view shows the date and weekday together in larger text, with holiday names in smaller, lighter text. Days off show Day off on the right only. On small screens or with enlarged text, scroll the weekly list vertically. Swipe horizontally to review multiple allowances. The monthly calendar shows holiday dates in red without holiday names. Open A4 print preview from the calendar's upper-right print button or the bottom of the screen. Closing the preview restores the footer. Authorized Administrators and Sub-administrators can open Attendance management from the attendance list footer. A day with clock entries but no payroll work record shows Unconfirmed. Review the saved clock entries, choose Attendance and register the site, person-days and work details. It is excluded from payroll day counts until saved. If an earlier attendance is already archived, retain the record and photo, choose Start new attendance to clear the pending state, then take a new photo and clock in. If a communication result is unclear, check the same record again. GPS decimal rounding in the database still matches the same captured record. Records with a different person, company, shift, photo or time are not reused. Night work continuing into the next morning or month keeps clock-out and daily reports under the original working date. If multiple shifts remain open, choose the shift to clock out. Returning Home from a daily report rechecks the shift status. If you have clocked out and no shifts remain open, Already clocked out today appears and Clock out is disabled. You can start a new shift. If the selected vehicle or route is suspended, switch to regular attendance. The site, route and vehicle from clock-in are retained, as are the actual clock-in and clock-out times. Weekly view opens on the current week and outlines today's working date. Switch between week and month; monthly totals show attendance days, overtime, early starts, night work and count-based allowances. Bottom navigation reappears after returning from date, work-correction and paid-leave screens. Approved work corrections resolve overlap with paid leave and update automatic payslip and invoice calculations. For multiple sites on the same date, review the combined workload. Check work categories and approved paid leave to avoid duplicates. For pay-condition warnings, check Individual payroll settings and company payment conditions. Where intermediate site records are enabled, after clocking in on a multi-site route, open Arrive at site or Leave site in Today's attendance report on Home. Only blue buttons are enabled: arrival enables departure, and departure enables the next arrival. They are disabled before clock-in, after clock-out or when records cannot be verified. GPS and photo entry records location and a photo on arrival, and only the time on departure. Manual entry records only times for both. Select the registered route site where you will work and tap Arrive at site. After saving an intermediate arrival, read the guidance and return Home; tap Leave site when work ends. After saving departure and finishing the daily report and signature, or choosing not to create one, read the next-arrival guidance and return Home. On arrival at the final site, arrival and departure buttons are disabled and only Clock out remains available. Saving clock-out also ends the final site visit and proceeds to the daily report and signature. Retrieval failures are reported immediately and remain recorded after dismissal. For pending records, use Recheck pending record on Home without changing the target or photo. After saving a site departure, choose whether to create that visit's daily report. If you close it partway through, use Resume site daily report on Home. Resuming remains available after clock-out, with the feature off or with the attendance report hidden. Complete the signature or confirm that no report is needed before proceeding to the next site. Separate visits to the same site on the same day remain separate.",
    "出勤は既存の承認待ちへ、請求書は下書きとして保存します。同じ日の出勤や同じ月の請求書がある場合は、既存データの確認へ進んでください。":
        "Attendance will be added to the existing pending approval, and invoices will be saved as drafts. If attendance for the same day or an invoice for the same month already exists, review the existing data.",
    "出勤データに同じ手当名が登録されている回数×この単価を請求書へ追加します。":
        "The invoice adds this rate multiplied by the number of occurrences of the same allowance name in attendance data.",
    "出勤メンバーから選択": "Select from clocked-in members",
    "出勤・人区管理": "Attendance and staffing",
    "出勤・有給・対象従業員の日報行を直接削除します。承認待ちは通りません。":
        "Directly delete attendance, paid leave and daily report rows for the selected employees. This bypasses pending approval.",
    "出勤・社員管理": "Attendance and employees",
    "出勤・社員管理 / 承認待ち": "Attendance and employees / Pending approvals",
    "出勤候補（確認用）": "Attendance suggestions (for review)",
    "出勤先": "Clock-in location",
    "出勤前に選択した勤務先と利用車両を確認する":
        "Before clocking in, check the selected workplace and vehicle",
    "出勤方法": "Clock-in method",
    "出勤方法を選択してください": "Select a clock-in method",
    "出勤時刻": "Clock-in time",
    "出勤時刻と退勤確認時刻を別の時刻にしてください。":
        "Set different times for clock-in and clock-out confirmation.",
    "出勤時刻の前後に現場付近へいることを確認して出勤を記録します。退勤確認時刻には通知し、本人が退勤を確定して日報・報告者サインへ進みます。まだ勤務中なら30分後に再通知できます。時刻だけで自動退勤やサイン保存は行いません。通知の表示にはiPhoneの許可が必要です。":
        "Clock-in is recorded after checking that you are near the site around the clock-in time. At the clock-out confirmation time, you are notified to confirm clock-out yourself and continue to the daily report and reporter's signature. If you are still working, you can receive another reminder in 30 minutes. Time alone does not trigger automatic clock-out or save a signature. iPhone notification permission is required.",
    "出勤時間": "Clock-in time",
    "出勤表は署名して出勤を申請、請求書は金額を確認して下書きを作成する":
        "For attendance, sign and submit the attendance request; for invoices, verify the amount and create a draft",
    "出勤表一覧": "Attendance list",
    "出勤表一覧を印刷できませんでした: {value0}": "Could not print attendance sheets: {value0}",
    "出勤表一覧・まとめ印刷": "Attendance sheets and bulk printing",
    "出所: {value0}": "Source: {value0}",
    "出所会社ごとに整理しています。受け取った情報は出所を保持したまま上位会社へ再転送できます。":
        "Organized by source company. Received information can be forwarded to an upstream company while retaining its source.",
    "出所会社と社員・資格・必要書類・会社提出書類を確認する":
        "Review the source company, employees, qualifications, required documents and company submission documents",
    "出退勤の差から推測せず、実際に働いた時間を確認します。":
        "Check actual hours worked rather than estimating from the difference between clock-in and clock-out times.",
    "出退勤の打刻がありますが、給与用の勤務記録が未確定です。日付を選び、現場・人工・作業内容を確認してください。":
        "Clock-in/out records exist, but work records for payroll are not finalized. Select the date and check the site, person-days and work details.",
    "出退勤時刻の設定を確認できません: {value0}":
        "Could not verify clock-in/out time settings: {value0}",
    "出退勤時刻を確認できません: {value0}": "Could not verify clock-in/out times: {value0}",
    "出退勤設定を保存しました。通知が使えない場合は、アプリを開いた時に退勤を確認してください。":
        "Clock-in/out settings saved. If notifications are unavailable, check clock-out when you open the app.",
    "出面入力": "Enter workforce attendance",
    "分類: {value0}": "Classification: {value0}",
    "切替通知を受け取る（会社共通）": "Receive change notifications (company-wide)",
    "初めてでも順番に進めれば利用開始できます。":
        "Follow the steps in order to start using SKO, even for the first time.",
    "初回だけ第2パスワードを2回設定":
        "When prompted for the first time, enter your second password twice",
    "初回ログインパスワード": "First sign-in password",
    "初回口座登録の本人確認": "Verify initial bank account registration",
    "初期パスワード": "Initial password",
    "初期パスワードを共有": "Share the initial password",
    "初期パスワード・QRログイン": "Initial password and QR login",
    "初期値の保存を中断しました。保存済み項目は保持されています。再読み込みして保存結果を確認してください。":
        "Saving initial values was interrupted. Saved items are retained. Reload to check the save results.",
    "初期入力値は利用者指定です。適用月と情報元を確認して保存してください。保存するまで現在設定値は変わりません。":
        "Initial values are user-specified. Check the applicable month and source before saving. Current settings will not change until you save.",
    "初期参考値を使用しています（最新未確認）。最新の料率がある可能性があります。「最新の公式料率を取得」で比較し、確認して適用してください。":
        "Initial reference values are in use (latest rates unverified). Newer rates may be available. Use Retrieve latest official rates to compare, review and apply them.",
    "初期設定は自動計算です。次の内容を確認して保存すると、給与へ反映されます。\n① 所得税の甲欄・乙欄と扶養人数を確認\n② けんぽ／国保を選び、平均月収を1か所に入力\n③ 適用開始月と会社の登録料率を確認して保存":
        "Automatic calculation is the default. Review and save the following to apply the settings to payroll:\n1. Check the income tax category (Ko/Otsu) and number of dependants.\n2. Select employee or national health insurance and enter average monthly income once.\n3. Check the effective month and the rates registered by your company, then save.",
    "初期設定を読み込めませんでした": "Could not load initial settings",
    "初期設定・読み取りルール": "Initial settings and reading rules",
    "判定について": "About the assessment",
    "別のスマホに渡すときは、下の「配布リンクとログイン案内をコピー」を押し、本人へのメッセージに貼り付けます。":
        "To share with another phone, tap Copy distribution link and sign-in instructions below and paste them into a message to the recipient.",
    "別の変更を行う前に、同じ操作の結果を確認してください。":
        "Check the result of the same operation before making another change.",
    "別グループの保存済みデータを追加します。元グループの原文・データと既存の手直しを残します。正式請求書は発行・送信しません。":
        "Add saved data from another group. The original group's source text and data, along with existing corrections, will be retained. No official invoice will be issued or sent.",
    "利用できる機能を選びます。会社の機能ON/OFFとサブ管理者の利用設定に従います。":
        "Choose an available function. Access follows company feature switches and Sub-administrator settings.",
    "利用できる設定だけが表示されます。会社名・住所などの会社情報は「会社データ」で確認・編集します。設定には会社情報の入力欄を表示しません。新規帳票は保存済みの会社データを参照し、確定済み帳票の会社情報は保持します。マスターで車両またはルートをOFFにすると、その機能の新しい選択・登録と、選択したままの新しい出勤を停止します。勤務中の現場到着・現場移動・退勤と履歴確認は継続できます。車両だけがOFFでルートがONの場合は、車両なしのルート出勤を利用できます。フローティングヘルプをONにすると、画面上の「？」からいつでも使い方を確認できます。通知音はアプリ全体とグループ単位で分けて設定できます。":
        "Only available settings are shown. Review or edit company details such as name and address in Company data; Settings does not contain those fields. New documents use saved company data; finalized documents retain their existing company details. If Master settings turn off vehicles or routes, new selections, registration and clock-ins using that feature are stopped. Ongoing site arrivals, departures, clock-out and history remain available. If vehicles are off but routes are on, route attendance can use No vehicle. Enable Floating help to read guidance anytime from ?. Notification sounds can be set separately for the whole app and individual groups.",
    "利用のON／OFF・開始月付き申請・承認履歴。相手の承認後に双方の会社一覧へ登録します。操作方法は右上の？から確認できます。":
        "Enable or disable use, submit requests with a start month, and view approval history. Both company lists are updated after the other party approves. Tap ? at the top right for instructions.",
    "利用会社": "Companies using the service",
    "利用会社 前期間比 {value0}": "Companies: change from previous period {value0}",
    "利用可能な共有現場はありません。双方の会社で機能が有効な承認済み現場が対象です。":
        "No shared sites are available. Only approved sites with this feature enabled by both companies are eligible.",
    "利用日 {value0}/{value1}/{value2}": "Date of use: {value0}/{value1}/{value2}",
    "利用日　{value0}": "Date of use: {value0}",
    "利用日と内容・金額を入力する": "Enter the date of use, details and amount",
    "利用日・内容・金額と任意の領収書写真を、自分の所属で申請します。":
        "Submit the date of use, details, amount and an optional receipt photo under your own company membership.",
    "利用日：{value0}/{value1}/{value2}": "Date of use: {value0}/{value1}/{value2}",
    "利用月　{value0}年{value1}月": "Month of use: {value0}-{value1}",
    "利用機能のON／OFFはMaster側に保管しています":
        "Feature on/off settings are retained on the Master side",
    "利用機能のON／OFF（保管中）": "Feature on/off settings (saved)",
    "利用状態を再確認": "Check usage status again",
    "利用状況": "Usage",
    "利用目的": "Purpose of use",
    "利用継続・成長": "Retention and growth",
    "利用者": "Users",
    "利用者 前期間比 {value0}": "Users: change from previous period {value0}",
    "利用者の権限設定": "User permissions",
    "利用者またはグループが変更されました。開き直してください。":
        "The user or group has changed. Reopen this screen.",
    "到着と移動は状態に応じて交互に操作できます。手動出勤の到着・移動は時刻のみで、位置情報や写真を要求しません。位置・写真を使う方式の到着では、保存した写真と位置を確認します。結果が未確認なら同じ記録を再確認してください。過去の時刻を推測して補いません。":
        "Arrival and departure actions alternate according to the current status. Manual arrival and departure require only the time, without location or photos. For a method using location and photos, check the saved image and location. If the result is unclear, check the same record again. Do not invent missing past times.",
    "制御対象機能": "Controlled features",
    "削除しました": "Deleted",
    "削除する": "Delete",
    "削除する場合は現場・帳票で使用中でないか確認する":
        "Before deleting, check that no sites or documents use the company",
    "削除できませんでした: {value0}": "Could not delete: {value0}",
    "削除は未保存です。「登録」で保存します。":
        "The deletion is not saved. Tap Register to save it.",
    "削除は準備中": "Deletion is not available yet",
    "削除を取り消す": "Undo deletion",
    "削除済みの書類項目": "Deleted document requirements",
    "削除済みの項目（{value0}件）": "Deleted items ({value0})",
    "前のサインは履歴に残します。承認済みの編集を再開し、報告者・責任者の新しいサインを登録します。":
        "Previous signatures will remain in history. Resume approved editing and collect new signatures from the reporter and supervisor.",
    "前の変更は反映されていません。書類を開き直してください。":
        "The previous change was not applied. Reopen the document.",
    "前の変更結果を確認": "Check the previous change result",
    "前の履歴を表示": "View earlier history",
    "前へ": "Previous",
    "前住民税": "Previous resident tax",
    "前年": "Previous year",
    "前月": "Previous month",
    "加入保険": "Insurance coverage",
    "加入条件の詳細": "Eligibility details",
    "加入条件・平均月収・適用開始月を設定します。":
        "Set eligibility, average monthly income and the effective month.",
    "加減算：{value0}円": "Adjustment: JPY {value0}",
    "加算": "Addition",
    "勤務が終わったら通常の退勤を行う": "Clock out normally when work is finished",
    "勤務の設定で利用車両を選ぶか、車両を使わないを選ぶ":
        "In Work settings, select a vehicle or choose No vehicle",
    "勤務修正": "Correct work records",
    "勤務修正の進め方": "How to correct work records",
    "勤務修正入力": "Enter work record corrections",
    "勤務先": "Work location",
    "勤務先はどちらか一方です。\n・固定の1現場へ出勤 → 現場を選択\n・外回りで複数現場へ出勤 → ルートを選択\n車両を使うかどうかは別画面で選択します。":
        "Choose one work location option:\n• Clock in at one fixed site → Select a site\n• Visit multiple sites → Select a route\nVehicle use is selected on a separate screen.",
    "勤務先を保存できませんでした: {value0}": "Could not save work location: {value0}",
    "勤務区分": "Work category",
    "勤務区分の自動入力": "Automatic work category entry",
    "勤務原本と日報作成の状態を確認できません。再読み込みしてください。":
        "Could not verify the original work record and daily report status. Reload and try again.",
    "勤務原本を確認できません。未確認のまま進めません。":
        "Could not verify the original work record. You cannot continue until it is verified.",
    "勤務実績を保存しました。報告者、現場責任者の順に新しいサインをもらってください。":
        "Work results saved. Obtain new signatures from the reporter, then the site supervisor.",
    "勤務実績を確認して再サイン": "Review work records and sign again",
    "勤務実績を確認して給与・請求へ進む":
        "Review work records and continue to payroll and billing",
    "勤務実績を週・月で確認できます。": "Review work records by week or month.",
    "勤務実績・手当（給与・請求への反映は別途確認）":
        "Work records and allowances (payroll and billing updates require separate checks)",
    "勤務実績・金額・会社情報と印影を確認する":
        "Check work records, amounts, company details and seals",
    "勤務日の目印を再読み込み": "Reload workday markers",
    "勤務日の目印を取得できません。日付は選択できます。":
        "Could not retrieve workday markers. You can still select dates.",
    "勤務日の目印を取得できません。未取得のため日付選択と一括削除はできません。":
        "Could not retrieve workday markers. Date selection and bulk deletion are unavailable until they are retrieved.",
    "勤務日を選択": "Select workday",
    "勤務時間・会社共通手当の変更は「勤怠管理」で行います。日報の編集承認では変更できません。":
        "Change working hours and company-wide allowances in Attendance management. Daily report edit approval cannot change them.",
    "勤務状況プレビュー": "Work status preview",
    "勤務記録が変わりました。実勤務時間を確認し直してください。":
        "The work record has changed. Check actual working hours again.",
    "勤怠をクラウドに登録しました": "Attendance saved to the cloud",
    "勤怠を削除しました": "Attendance deleted",
    "勤怠データはまだありません": "No attendance data yet",
    "勤怠・人工 - 入力": "Attendance and person-days - Entry",
    "勤怠・日報の管理": "Attendance and daily report management",
    "勤怠共有": "Attendance sharing",
    "勤怠共有の設定を開けませんでした。管理者権限と接続状況を確認してください。":
        "Could not open attendance sharing settings. Check Administrator permissions and your connection.",
    "勤怠共有を変更できませんでした。": "Could not change attendance sharing.",
    "勤怠状況の確認": "Checking attendance status",
    "勤怠管理での確認が必要です": "Review in Attendance management is required",
    "勤怠管理を開く": "Open Attendance management",
    "区分: {value0}": "Category: {value0}",
    "区分を変更": "Change category",
    "区分を追加": "Add category",
    "区分名": "Category name",
    "協力会社から受信したデータを確認します。": "Review data received from Subcontractors.",
    "協力会社ごとの支払単価・手当・福利厚生費率・税率を設定します。":
        "Set payment rates, allowances, welfare expense rates and tax rates for each Subcontractor.",
    "協力会社の銀行口座": "Subcontractor bank account",
    "協力会社の銀行口座登録は準備中です。":
        "Subcontractor bank account registration is not available yet.",
    "協力会社への工事代金を確認・印刷・保存・共有します。帳票は小計→福利厚生費→消費税→支払金額の4段で、福利厚生費・税を明細途中に重複表示しません。控除は別記し保存済みの支払金額を維持します。":
        "Review, print, save and share construction payments to Subcontractors. Documents show four totals in order: subtotal, welfare expenses, consumption tax and payment amount. Welfare expenses and tax are not repeated within the detail rows. Deductions are separate, and saved payment amounts are retained.",
    "協力会社チャット": "Subcontractor chat",
    "単位": "Unit",
    "単価 ¥{value0}／{value1}": "Unit rate: JPY {value0} / {value1}",
    "単価・単位・数量を確認できないため共有できません。正規の修正・再確認が必要です。":
        "Sharing is unavailable because the unit rate, unit and quantity cannot be verified. Correct them through the regular process and verify again.",
    "単価・単位：原本で確認してください。": "Unit rate and unit: check the original document.",
    "単価（円）": "Unit rate (JPY)",
    "単価：{value0}円 ／ {value1}　数量：{value2}":
        "Unit rate (JPY): {value0} / {value1} · Quantity: {value2}",
    "印は選択した{value0}人の記録です。色付きの選択枠とは別です。":
        "Markers indicate records for the {value0} selected people. They are separate from the coloured selection border.",
    "印刷できませんでした。もう一度お試しください。": "Could not print. Try again.",
    "印刷の結果を確認してください。": "Check the print result.",
    "印刷または編集を選ぶ": "Select Print or Edit",
    "印刷プレビュー": "Print preview",
    "印刷プレビューで受信内容を確認する": "Check the received content in print preview",
    "印刷・PDF保存": "Print / Save PDF",
    "印刷・保存": "Print / Save",
    "印刷内容を確認してから印刷画面を開きます":
        "Review the content before opening the print dialog",
    "印影だけをドラッグして囲んでください。元の写真は変更されません。この画面では保存しません。":
        "Drag around only the seal impression. The original photo will remain unchanged. Nothing is saved on this screen.",
    "印影の日付": "Seal date",
    "印影の日付設定は帳票機能の更新後に利用できます。":
        "Seal date settings will be available after the document feature is updated.",
    "印影の表示日付": "Date displayed on the seal",
    "却下": "Rejected",
    "却下する場合は内容を確認して処理": "If rejecting, review the details before proceeding",
    "却下済みです。管理者に確認するか、数量を変更して再申請してください。":
        "Rejected. Check with an Administrator or change the quantity and resubmit.",
    "却下理由（却下時必須）": "Rejection reason (required when rejecting)",
    "却下理由（必須）": "Rejection reason (required)",
    "厚生年金の標準報酬月額：{value0}円":
        "Standard monthly remuneration for employees' pension: JPY {value0}",
    "厚生年金：平均月収93,000円未満は88,000円、635,000円以上は上限の650,000円を計算基準にします。":
        "Employees' pension: use JPY 88,000 when average monthly income is below JPY 93,000, and the upper limit of JPY 650,000 when it is JPY 635,000 or more.",
    "原則、毎年6月の給与から切り替えます。通知書の各月額を確認してください。":
        "Normally changes from June payroll each year. Check each monthly amount on the notice.",
    "原則、毎年6月の給与から切替。通知書の各月額を確認してください。":
        "Normally changes from June payroll each year. Check each monthly amount on the notice.",
    "原文 {value0} {value1}": "Source text {value0} {value1}",
    "原本の確認に戻る": "Back to original document review",
    "原本を左右にめくる": "Swipe through original pages",
    "原本保存・共有の確認": "Confirm original document storage and sharing",
    "原本確認済み": "Original document reviewed",
    "参加している通信グループ・現場ごとに業務メモを確認します。":
        "Read work notes for the communication groups and sites you belong to.",
    "参加するグループ・現場の写真をアルバムにまとめます。":
        "Organize photos into albums for your groups and sites.",
    "参加メンバー内のLINEグループ名を押し、元の受信トークで投稿者・日時・本文を確認する":
        "Tap the LINE group name in the member list to check the sender, date, time and message in the original received conversation",
    "参加中・参加状況未確認・参加なしなどの状態とグループ名を確認する":
        "Check group names and statuses such as Joined, Membership unverified or Not joined",
    "参加済みグループ一覧 / LINEトークを追加": "Joined groups / Add LINE conversation",
    "友達": "Friends",
    "友達の情報": "Friend information",
    "友達を招待": "Invite a friend",
    "友達を招待できませんでした: {value0}": "Could not invite friend: {value0}",
    "友達一覧": "Friends",
    "友達一覧の使い方": "How to use the friends list",
    "友達一覧を更新": "Refresh friends list",
    "友達招待": "Friend invitation",
    "友達検索": "Find friends",
    "双方の「連携会社登録」に反映されました。自社では招待元が「{value0}」、相手側では自社が「{value1}」と表示されます。":
        "Added to Linked companies for both parties. Your company sees the inviter as “{value0}”; the other party sees your company as “{value1}”.",
    "双方の共有提案の照合": "Compare both parties' shared proposals",
    "双方の押印記録が揃った現行の合意はありません。":
        "There is no current agreement with seal records from both parties.",
    "双方の提案が揃うまで差異は判定しません。":
        "Differences will not be assessed until both parties have submitted proposals.",
    "反映": "Apply",
    "収集されたアクセス記録": "Collected access records",
    "収集範囲の保存記録がありません。監視が動作した証拠はまだありません。":
        "There is no saved collection scope record. There is no evidence yet that monitoring has run.",
    "収集範囲内の観測記録です。不正アクセスや攻撃の確定、常時監視や安全性の証明ではありません。":
        "These are observations within the collection scope. They do not confirm unauthorized access or attacks, continuous monitoring, or safety.",
    "収集記録について": "About collected records",
    "取り込んだデータはまだありません。元データ取込から新規ファイルを選んでください。":
        "No data has been imported yet. Select a new file from Import source data.",
    "取引会社が未設定の現場があります。現場の登録を確認してから再読み込みしてください。":
        "Some sites have no client set. Check site registration, then reload.",
    "取引会社ごとに、請求する数量を選んでください。": "Select the quantity to bill for each client.",
    "取引会社ごとに請求数量を承認します。同じ会社の複数訪問はまとめて確認できます。":
        "Approve billing quantities for each client. Multiple visits for the same company can be reviewed together.",
    "取引会社ごとの1人工・0.5人工と請求単価を確認":
        "Check each client's full and half person-days and billing rates",
    "取引会社ごとの訪問現場を確認する": "Check the sites visited for each Client",
    "取引会社・協力会社を登録し、会社情報や1日・月・平米・請負の契約設定を管理します。":
        "Register Clients and Subcontractors and manage company details and daily, monthly, per-square-meter and fixed contract settings.",
    "取引先: {value0}": "Client: {value0}",
    "取引先・現場名・税福利条件を対象月の契約と照合済み":
        "Client, site name, and tax and statutory benefit conditions checked against the contract for the selected month",
    "取引先提出": "Submit to client",
    "取得した値を現在値と比較し、確認した項目だけ適用します。所得税は別の税額表で計算します。":
        "Compare retrieved values with current values and apply only the items you have checked. Income tax is calculated using a separate tax table.",
    "取得日: {value0}": "Retrieved on: {value0}",
    "取消": "Cancel",
    "取消する": "Cancel",
    "取消する場合は対象と履歴を確認する":
        "For cancellation, check the target adjustment and history",
    "取消理由（任意）": "Cancellation reason (optional)",
    "取込済みの未確認数量でも指定初期単価の参考金額を表示し、既存SKO請求書の書式で確認できます。残業・早出だけの報告は1人工を仮置きと明示し、確認済みにはしません。現場別単価は確認済みの表から編集でき、保存済み帳票の金額は変更しません。過去33ヶ月と当月までの追加月を、書き出しファイルと連携LINEの受信データから同じ月別候補へ取り込めます。通常は既存履歴を残して不足分を追加し、一致するコピーをまとめます。各月の確認済み表から単価設定へ進み、正式現場名・1日単価・残業・手当を保存して、正式下書きへ引き継ぎます。同月の直近保存単価を表示し、変更して別の履歴として保存できます。実人数は重複を除いた人数、延べ人工は各日の人工の合計です。過去月の確認済み候補へ単価を入力して保存します。空欄は未取得、0円は明示入力として扱います。保存は通常請求書の発行とは別です。":
        "Even unverified imported quantities show reference amounts using the specified initial rates in the existing SKO invoice format. Reports containing only overtime or early-start work are explicitly marked as provisionally using one person-day and are not marked verified. Site rates can be edited from verified tables without changing amounts on saved documents. Data for the previous 33 months and additional months up to the current month can be imported from exported files and received messages in linked LINE groups into the same monthly suggestions. Normally, existing history is retained, missing data is added and identical copies are merged. From each month's verified table, open rate settings and save the official site name, daily rate, overtime and allowances to carry them into an official invoice draft. The most recently saved rates for the same month are displayed and can be changed and saved as a separate history entry. Actual headcount excludes duplicates; total person-days sums person-days across dates. Enter and save rates for verified suggestions from past months. A blank means not retrieved; JPY 0 means explicitly entered. Saving here is separate from issuing a regular invoice.",
    "受け取る": "Receive",
    "受け渡し後も出所情報を保持し、上位会社へ転送できる前提で扱います。":
        "Retain source information after handover, allowing forwarding to an upstream company.",
    "受信したLINEトークはまだありません。\n連携後、LINEグループでテキストを投稿してください。":
        "No LINE messages received yet.\nAfter linking, post text in the LINE group.",
    "受信したLINE投稿と保存済み履歴から、確認した数量・単価で月別の請求書下書きを作ります。":
        "Create monthly invoice drafts from received LINE posts and saved history using verified quantities and rates.",
    "受信した出所会社とデータ種別を確認し、既存の保存先へ保存します。":
        "Check the source company and data type, then save the received data to its existing destination.",
    "受信した社員・書類 / 保存する": "Received employees and documents / Save",
    "受信データはまだありません": "No received data yet",
    "受信トークは最新の投稿が見える位置から開き、上へスクロールして過去の投稿を確認します。新しく参加・投稿を受信したLINEグループは一覧に増えます。受信記録がない以前からの参加グループは、次の投稿の受信が必要です。過去投稿を逆取得しません。未連携の一覧はマスターだけが確認でき、新規の会社連携は当該会社の管理者でもあるマスターが明示確認します。通常グループへの追加は既存の管理権限に従います。現場・オープン・個別トークは対象外です。連携先は実ユーザーの友達ではなく、LINE名付きの受信トーク入口です。投稿の複製・LINEへの送信・返信は行わず、出勤や請求書の権限を増やしません。":
        "Received conversations open at the latest post; scroll up for older messages. Newly joined groups appear after a post is received. Existing groups without received messages need a new post to appear. Old posts are not retrieved retroactively. Only the Master can view unlinked groups, and a new company connection requires explicit confirmation by a Master who is also that company's Administrator. Adding to regular groups follows existing management permissions; site, open and direct conversations are excluded. The connection is a named entry point to received LINE messages, not an actual user's friend. It does not duplicate posts, send or reply to LINE, or grant attendance or invoice permissions.",
    "受信トークを再取込": "Reimport received messages",
    "受信・送信履歴": "Received and sent history",
    "受信日と元の投稿日時を確認する": "Check the received date and original post time",
    "受信済みの投稿も同じ月別表に含めます。ファイルと一致する投稿はまとめ、曖昧な重複は要確認にします。":
        "Received posts are also included in the same monthly table. Posts matching files are merged; uncertain duplicates are marked for review.",
    "受信記録のあるグループは再読み込みで参加状況を確認する":
        "Reload groups with received messages to verify membership",
    "口座を再確認": "Recheck bank account",
    "口座を確認するまで、この下書きのプレビュー・印刷・PDF共有を停止しています。確定済み明細には影響しません。":
        "Preview, printing and PDF sharing for this draft are paused until the bank account is verified. Finalized payslips are unaffected.",
    "口座名義（カナ）": "Account holder (kana)",
    "口座名義：{value0}": "Account holder: {value0}",
    "口座番号": "Account number",
    "口座番号は7桁で入力してください。": "Enter a 7-digit account number.",
    "古いサインは履歴に残っています。勤務区分を推測したり、選択済み手当を自動で消すことはありません。車両・既存調整額はこの手順では変更できません。":
        "Previous signatures remain in history. Work categories will not be inferred, and selected allowances will not be removed automatically. Vehicles and existing adjustment amounts cannot be changed in this process.",
    "右 →": "Right →",
    "右上の更新ボタンで申請・承認の最新状態を取得できます。アプリへ戻った時も自動更新します。\n\n登録済み友達の氏名・公開会社名・SKO IDを検索できます。検索を消すと一覧へ戻ります。\n\n友達を押すと公開名とSKO IDを確認し、「チャットを始める」で既存の個別チャットを開きます。写真・所属会社は承認済み友達の公開情報だけを表示します。写真は短時間の閲覧URLを使用し、取得できない場合は標準アイコンになります。\n\n左から右へスワイプするとピン留め／解除できます。この端末のログイン中ユーザーごとに保存し、友達や会話は削除しません。並びはピン留め、既存の個別チャット相手、その他の登録順です。登録日時が無い行は取得順を保ちます。\n\n右上の「SKO招待」から名前・電話番号を入力する招待画面を開けます。下の「追加」→「ID検索」で申請・承認を管理します。「電話番号通知」も同じ招待画面を開きます。招待機能ONと利用権限が必要です。正式な配布URL未登録ではSMSを作成できません。送信を押すとSMS作成画面が開き、実際の送信はそこで行います。トーク本文や全履歴の検索はこの画面では行いません。":
        "Use the refresh button at the top right to retrieve the latest request and approval status. This also updates automatically when you return to the app.\n\nSearch registered friends by name, public company name or SKO ID. Clear the search to return to the list.\n\nTap a friend to view their public name and SKO ID. Tap Start chat to open the existing direct chat. Photos and company details show only public information for approved friends. Photos use short-lived viewing URLs; a standard icon appears if retrieval fails.\n\nSwipe left to right to pin or unpin a friend. Pins are saved per signed-in user on this device and do not delete friends or conversations. Pinned friends appear first, followed by existing direct-chat contacts, then other friends in registration order. Rows without a registration date retain their retrieval order.\n\nTap SKO invitation at the top right to open the name and phone number invitation form. Use Add > ID search below to manage requests and approvals. Phone number notification opens the same invitation form. The invitation feature must be enabled and you must have permission. An SMS cannot be created without a registered official distribution URL. Tapping Send opens the SMS composer, where you send the message. This screen does not search message contents or the full history.",
    "右上の更新日時と右側の赤い未読件数を見る":
        "Check the update time at the top right and the red unread count on the right",
    "各取引会社に1人工または0.5人工を選ぶ": "Select 1 or 0.5 person-days for each Client",
    "各社が実際に共有した最新提案を比較します。未共有の元登録額は取得していません。提案の一致だけでは合意になりません。双方が同じ最新版を確認してください。":
        "Compare the latest proposals actually shared by each company. Unshared original amounts have not been retrieved. Matching proposals alone do not establish an agreement. Both parties must review the same latest version.",
    "各給与形態の未保存入力を破棄して、保存済みの設定を読み直します。":
        "Discard unsaved input for each pay type and reload the saved settings.",
    "各行の日付・作業員・現場・人工・残業・早出・区分・手当を確認して修正する":
        "Review and correct each row's date, worker, site, person-days, overtime, early starts, category and allowances",
    "各項目の登録ボタンから、状態と写真をまとめて登録できます。":
        "Use each item's Register button to save its status and photos together.",
    "合意額の支払証明書": "Payment certificate for agreed amount",
    "合算のみ": "Total only",
    "同じカード配置で登録・確認・編集と添付の拡大を行います。":
        "Use a consistent card layout to register, review and edit items and enlarge attachments.",
    "同じ作業員が同日に複数現場へ入っている候補があります。正式登録前に確認してください。":
        "Some suggestions place the same worker at multiple sites on the same day. Check before official registration.",
    "同じ内容で保存を再試行": "Retry saving the same content",
    "同じ参加一覧から対象を選び、会社とLINEグループ名を確認して追加する":
        "Choose from the same joined-group list, verify the company and LINE group name, then add it",
    "同じ操作を再確認": "Check the same operation again",
    "同じ月に未申請・未承認の日報が残る場合、請求書の確定は停止します。出勤表に勤務が表示されていることだけでは、請求数量の申請・承認が完了したことにはなりません。":
        "Invoice finalization is blocked if any daily reports for the same month remain unsubmitted or unapproved. A shift appearing on the attendance sheet does not mean the billing quantity has been submitted and approved.",
    "同じ資格を持つ全員の区分に反映されます。":
        "Applies to the category of everyone with the same qualification.",
    "同時に表示する現場・会社などの項目を選ぶ":
        "Select the sites, companies and other items to show together",
    "名前": "Name",
    "名前 *": "Name *",
    "名前、最新メッセージ、日時、未読件数を一覧で確認します。":
        "View names, latest messages, dates, times and unread counts in one list.",
    "名前と電話番号だけで初期登録を開始できます。":
        "Start initial registration with only a name and phone number.",
    "名前と電話番号を入力": "Enter the name and phone number",
    "名前の下の最新メッセージを最大2行で確認する":
        "Read up to two lines of the latest message below each name",
    "名前を入力してください": "Enter a name",
    "名前・電話番号を入力してSMS作成画面を開く":
        "Enter name and phone number to open SMS composer",
    "名前入力を完了": "Finish entering name",
    "告知専用アカウントの作成": "Create an announcement account",
    "告知用枠": "Announcement slot",
    "問題なければ承認": "Approve if the details are correct",
    "四捨五入": "Round to nearest",
    "回る順番（{value0}地点）": "Visit order ({value0} locations)",
    "固定の1現場": "One fixed site",
    "固定現場とルートは同時に選べません。徒歩・電車のルートでは車両なしを選べます。マスター設定で新しい利用が停止中なら使わないへ変更できます。保存済みの履歴や勤務中の記録は残ります。選択の保存は出勤・退勤そのものではありません。":
        "A fixed site and a route cannot be selected together. Walking or train routes can use No vehicle. If Master settings suspend new use, change the selection to None. Saved history and ongoing work records are retained. Saving a selection does not clock you in or out.",
    "国保へ切り替えると健康保険・厚生年金を外します。その他の項目は個別に確認してください。":
        "Switching to national health insurance removes employee health insurance and employees' pension insurance. Check the other items individually.",
    "国保・社会保険未加入":
        "National health insurance / Not enrolled in social insurance",
    "国家資格": "National qualification",
    "国税庁の公式資料": "Official National Tax Agency documents",
    "国税庁の資料を表示できませんでした。時間をおいて再度お試しください。":
        "Could not display the National Tax Agency document. Wait and try again.",
    "地点が未登録です。ルート管理で登録してください。":
        "No locations are registered. Add them in Route management.",
    "地点を削除": "Delete location",
    "地点を追加": "Add location",
    "地点を追加し、登録済みの現場・会社・駐車場または住所を指定する":
        "Add stops using saved sites, companies, parking locations or an address",
    "基本情報": "Basic information",
    "基本情報＋資格＋元請向け書類":
        "Basic information + Qualifications + Documents for main contractor",
    "基本給の一部を指定した手当へ振り替えます。総支給額は変わりません。":
        "Transfer part of the base pay to the specified allowance. Total gross pay remains unchanged.",
    "基本額 {value0}円／確認 {value1}/2社":
        "Base amount: JPY {value0} / Confirmed by {value1}/2 companies",
    "基本額・追加額は税込（消費税を加算しない）":
        "Base and additional amounts include tax (no consumption tax added)",
    "基本額：{value0}": "Base amount: {value0}",
    "壁紙を外す": "Remove wallpaper",
    "壁紙を選ぶ": "Choose wallpaper",
    "壁紙を選ぶ、または壁紙を外すを選ぶ": "Select a wallpaper or choose Remove wallpaper",
    "壁紙・機能ボタン・カード・ヘッダー・フッターの透明度を調整する":
        "Adjust the transparency of the wallpaper, function buttons, cards, header and footer",
    "変更あり": "Changes present",
    "変更した平均月収は計算に未適用です。":
        "The changed average monthly income has not been applied to the calculation.",
    "変更して再申請": "Change and resubmit",
    "変更しない": "Keep unchanged",
    "変更する": "Change",
    "変更する範囲": "Scope of changes",
    "変更できませんでした: {value0}": "Could not change: {value0}",
    "変更できませんでした。本人確認・権限・接続を確認してください。":
        "Could not make the change. Check identity verification, permissions and your connection.",
    "変更できる現場の請求書・給与の計算元がありません。":
        "No source records are available for invoice or payroll calculations at sites you can edit.",
    "変更を保存": "Save changes",
    "変更を確定": "Confirm changes",
    "変更候補は相手の押印承認まで現行条件に置き換えません。":
        "Proposed changes will not replace current terms until the other party approves with their seal.",
    "変更内容": "Changes",
    "変更前": "Before change",
    "変更前の合計：{value0}円": "Total before change: JPY {value0}",
    "変更対象月：{value0}": "Month to change: {value0}",
    "変更履歴": "Change history",
    "変更履歴はありません": "No change history",
    "変更履歴はまだ利用できません。接続設定を確認してください。":
        "Change history is not available yet. Check the connection settings.",
    "変更差分なし": "No changes",
    "変更後": "After change",
    "変更後 {value0}枚目：変更前の{value1}枚目":
        "Page {value0} after change: page {value1} before change",
    "変更後の合計：{value0}円": "Total after change: JPY {value0}",
    "変更日時 {value0}": "Changed at: {value0}",
    "変更理由（必須）": "Reason for change (required)",
    "変更申請を開けません。接続とログイン状態を確認してください。":
        "Could not open the change request. Check your connection and sign-in status.",
    "変更者 {value0}": "Changed by: {value0}",
    "変更者 {value0}\n変更日時 {value1}": "Changed by: {value0}\nChanged at: {value1}",
    "変更通知のON／OFF・旧情報と更新候補の比較。確認した場合だけ登録内容を更新します。操作方法は右上の？から確認できます。":
        "Enable or disable change notifications and compare old information with proposed updates. Registered details change only after you confirm. Tap ? at the top right for instructions.",
    "外す": "Remove",
    "外観はこのユーザーだけに保存され、他の利用者には影響しません。透明度は1〜100％で、スライダー変更はその場で保存されます。それ以外の情報カードは既存の持ち手を長押しします。表示を消しても登録データは消えません。":
        "Appearance settings are saved for your user only and do not affect others. Transparency ranges from 1 to 100%, and slider changes save immediately. Use the existing drag handles for other information cards. Hiding an item does not delete its saved data.",
    "夜間: {value0}h": "Night work: {value0} h",
    "契約会社に変更を通知します。相手の旧登録情報は記録に残り、相手が確認して更新します。契約単価は変更しません。":
        "Notify contracted companies of the changes. Their old registered information will remain in history, and they will review and update it. Contract rates will not change.",
    "契約候補の確認": "Review proposed contracts",
    "契約候補はありません。": "No proposed contracts.",
    "契約候補を確認": "Review proposed contracts",
    "契約当事者を確認できません。": "Could not verify the contracting parties.",
    "契約方式": "Contract method",
    "契約書入力": "Enter contract details",
    "契約設定": "Contract settings",
    "契約設定で1日・月・平米・請負の金額を確認する":
        "Check daily, monthly, per-square-meter and fixed contract amounts in Contract settings",
    "契約設定を保存しました": "Contract settings saved",
    "契約設定を保存できませんでした: {value0}": "Could not save contract settings: {value0}",
    "安全のため、未登録名・同名重複・表記ゆれを自動確定しません。正式な勤怠登録は、候補と登録済みデータの対応を確認できるようになってから追加します。":
        "For safety, unregistered names, duplicate names and spelling variations are not confirmed automatically. Official attendance registration will be added once suggested records can be matched to registered data.",
    "安全のため書類を閉じました。画面を開き直してください。":
        "The document was closed for safety. Reopen the screen.",
    "安全教育": "Safety training",
    "完了して戻る": "Finish and return",
    "定時・残業・早出・夜勤・鉄骨の表記は読み取り専用プレビューです。正式な勤怠・請求計算にはまだ自動反映しません。":
        "Regular hours, overtime, early-start work, night shifts and steel-frame work are shown in a read-only preview. They are not yet applied automatically to official attendance or invoice calculations.",
    "実SMS": "Actual SMS",
    "実人数 {value0}人 ／ 延べ {value1}人工":
        "Headcount: {value0} / Total: {value1} person-days",
    "実人数 {value0}人 ／ 延べ {value1}人工\n残業 {value2}時間 ／ 早出 {value3}時間\n作業・手当小計 {value4}円":
        "Headcount: {value0} / Total: {value1} person-days\nOvertime: {value2} h / Early start: {value3} h\nWork and allowance subtotal (JPY): {value4}",
    "実勤務時間の設定状況を確認できません。":
        "Could not verify the actual working hours settings.",
    "実勤務時間（休憩を除く）": "Actual working hours (excluding breaks)",
    "実勤務時間（時間単位の給与・手当がある場合）":
        "Actual working hours (for hourly pay or allowances)",
    "実勤務時間：{value0}時間": "Actual working hours: {value0} h",
    "実技講習": "Practical training",
    "実機結果を次の更新へ反映します。": "Real-device results will inform the next update.",
    "実績平均候補を使う": "Use average based on actual records",
    "実際の承認履歴": "Actual approval history",
    "実際の承認日": "Actual approval date",
    "実際の移動と各現場での作業を、到着・移動の順に記録します。":
        "Record actual travel and work at each site in arrival and departure order.",
    "家族・扶養家族の登録はありません": "No family members or dependants registered",
    "家族情報を削除": "Delete family information",
    "家族構成：{value0}": "Family composition: {value0}",
    "対象: {value0}件": "Selected: {value0} items",
    "対象: {value0}名": "Selected: {value0} people",
    "対象と内容を確認してから確定します。一発で送信・印刷はしません。":
        "Review the recipient and content before confirming. Nothing is sent or printed immediately.",
    "対象と管理権限を再確認してください。":
        "Recheck the selected record and your management permissions.",
    "対象の会社と申請者を確認する": "Check the company and applicant",
    "対象の勤務日と完了訪問日報を確認する": "Check the working date and completed visit reports",
    "対象の協力会社を選ぶ": "Select the Subcontractor",
    "対象の協力会社・月の月次証明書を選ぶ":
        "Select the monthly certificate for the Subcontractor and month",
    "対象の年分を確認してください。資料を開くだけでは会社への登録や給与への反映は行われません。":
        "Check the applicable year. Opening a reference alone does not register it for your company or apply it to payroll.",
    "対象の更新情報が見つかりません。権限・所属会社を確認してください。":
        "Could not find the update. Check your permissions and company membership.",
    "対象の社員情報を再確認してください。": "Recheck the selected employee information.",
    "対象の社員情報を表示できません。": "Could not display the selected employee information.",
    "対象の連携申請が見つかりません。所属会社や閲覧権限が変更された可能性があります。":
        "Could not find the linking request. Your company membership or viewing permissions may have changed.",
    "対象または管理権限を確認できません。":
        "Could not verify the selected record or your management permissions.",
    "対象を確認し、退職として登録します":
        "Check the person and record their departure from the company",
    "対象メンバーの退勤・本人の勤務実績・必要な時間の確認をそろえてから、責任者本人にサインしてもらってください。":
        "Before the supervisor signs personally, verify clock-out for the selected members, their work results and any required working hours.",
    "対象メンバー：{value0}": "Selected members: {value0}",
    "対象日": "Selected date",
    "対象日は最新明細の期間末日が初期値です。":
        "The date defaults to the period end date of the latest payslip.",
    "対象日・件数・重複・相違を確認しました":
        "I have checked the dates, counts, duplicates and differences",
    "対象日：{value0}": "Selected date: {value0}",
    "対象月 {value0} ／ 実人数 {value1}人 ／ 延べ {value2}人工\n保存時の小計 {value3}円":
        "Month: {value0} / Headcount: {value1} / Total: {value2} person-days\nSubtotal at time of saving: JPY {value3}",
    "対象月 {value0} ／ 実人数 {value1}人 ／ 延べ {value2}人工\n通常請求書は未発行":
        "Month: {value0} / Headcount: {value1} / Total: {value2} person-days\nRegular invoice not issued",
    "対象月と取引会社を確認する": "Check the month and Client",
    "対象月の候補を表で確認・修正し、照合保存の後に正式登録の確認へ進みます。":
        "Review and correct the month's candidates in a table, reconcile and save them, then proceed to official registration review.",
    "対象月の法定福利費率（%）": "Statutory benefit cost rate for selected month (%)",
    "対象月の消費税率（%）": "Consumption tax rate for selected month (%)",
    "対象月の過去履歴を入れ替える": "Replace past history for selected month",
    "対象月外 {value0}件 ／ 除外 {value1}件 ／ 要確認 {value2}件":
        "Outside selected month: {value0} / Excluded: {value1} / Needs review: {value2}",
    "対象月：{value0}": "Month: {value0}",
    "対象月：{value0}  ／ {value1}": "Month: {value0} / {value1}",
    "対象期間 {value0}〜{value1}・平均月収 {value2}円":
        "Period: {value0}–{value1} · Average monthly income: JPY {value2}",
    "対象期間 {value0}～{value1}": "Period: {value0}–{value1}",
    "対象期間: {value0}": "Period: {value0}",
    "対象期間の実績を確認": "Review actual records for selected period",
    "対象期間・実績から選ぶ": "Select from period and actual records",
    "対象期間・平均月収はこのサーバーでは未保存です。標準報酬月額・適用開始月は従来どおり保存できます。":
        "The period and average monthly income are not saved on this server. You can still save standard monthly remuneration and the effective month as before.",
    "対象期間・平均月収・標準報酬月額":
        "Period, average monthly income and standard monthly remuneration",
    "対象期間：{value0} ～ {value1}": "Period: {value0}–{value1}",
    "対象機能がありません": "No applicable features",
    "対象版・条件・適用日を確認しました":
        "I have checked the version, conditions and effective date",
    "対象社員の給与形態・勤務単価・支給・控除を、付与された既存権限で確認します。":
        "Review the employee's pay type, work rates, payments and deductions within your existing assigned permissions.",
    "対象社員の給与振込先を初回登録します。内容を確認して、本パスワードで本人確認してください。":
        "Register the employee’s salary payment account. Review the details and verify your identity with your main password.",
    "対象社員の銀行口座情報は登録済みです。": "The employee’s bank account is already registered.",
    "対象社員の銀行口座情報を登録しました": "The employee’s bank account was registered.",
    "対象社員：{name}": "Employee: {name}",
    "対象範囲の保存記録はありません。攻撃がなかったことを示しません。":
        "There is no saved record for this scope. This does not show that no attacks occurred.",
    "対象者": "Person",
    "対象者: {value0}名": "Selected people: {value0}",
    "対象者がありません": "No eligible people",
    "対象行・相違の内容と原文を確認": "Review the selected row, differences and source text",
    "対象：{value0}年{value1}月": "Period: {value0}-{value1}",
    "対面でQRを読み取る": "Scan QR code in person",
    "専用アカウントのパスワード": "Announcement account password",
    "専用アカウントを作成": "Create announcement account",
    "専用パスワード": "Dedicated password",
    "将来プラン分析指標": "Future plan analysis metrics",
    "小計": "Subtotal",
    "小計 {value0}円": "Subtotal: JPY {value0}",
    "小計 {value0}円（福利 {value1}円含む）\n税 {value2}円 ／ 登録経費 {value3}円":
        "Subtotal: JPY {value0} (including statutory benefit costs of JPY {value1})\nTax: JPY {value2} / Registered expenses: JPY {value3}",
    "履歴から正式請求の下書き": "Create official invoice draft from history",
    "履歴と正式下書き": "History and official invoice drafts",
    "履歴に残して確認を始める": "Keep in history and start review",
    "履歴を取得できません。再度確認してください。": "Could not retrieve history. Check again.",
    "履歴小計": "History subtotal",
    "履歴小計を保存しました。通常請求書は発行していません。":
        "History subtotal saved. No regular invoice was issued.",
    "履歴現場名（正式下書きへ表示）": "Historical site name (shown on official invoice draft)",
    "工事名称と工期を確認して、保存済みの原本を選択します。":
        "Check the project name and construction period, then select the saved original document.",
    "工事名称：{value0}": "Project name: {value0}",
    "工期：{value0} ～ {value1}": "Construction period: {value0}–{value1}",
    "左右にスワイプして月を切り替え": "Swipe left or right to change month",
    "左右矢印で対象月を変更する": "Use the left and right arrows to change the month",
    "差し戻し": "Return for correction",
    "差し戻し理由": "Reason for return",
    "差し戻す": "Return for correction",
    "差し替え": "Replace",
    "差分を確認": "Review differences",
    "帳票": "Documents",
    "帳票をタップして工事内容・日付・明細を入力してください。会社の不足情報は会社登録から修正してください。":
        "Tap a document to enter project details, dates and line items. Add missing company information in Company registration.",
    "帳票を確認": "Review document",
    "常時監視の証明ではありません。各最新100件・保存対象7日以内。収集が止まった時間や保存上限の欠落は、下の収集範囲と合わせて確認してください。":
        "This does not prove continuous monitoring. Each list contains up to 100 recent records within the seven-day retention period. Check gaps in collection or retention limits against the collection scope below.",
    "平均月収{value0}以上 → {value1}で計算":
        "Average monthly income of {value0} or more → Calculate using {value1}",
    "平均月収{value0}未満 → {value1}で計算":
        "Average monthly income below {value0} → Calculate using {value1}",
    "平均月収について": "About average monthly income",
    "平均月収の対象期間": "Period for average monthly income",
    "平均月収を計算に使う": "Use average monthly income in calculation",
    "平均月収（初回はここに入力）": "Average monthly income (enter here initially)",
    "平米単価": "Rate per square meter",
    "平米単価と平米数は両方入力してください": "Enter both the rate per m² and the area",
    "平米単価と平米数を入力してください": "Enter the rate per m² and the area",
    "平米数": "Area (m²)",
    "平米計算": "Area-based calculation",
    "年度・PDF資料管理": "Year and PDF reference management",
    "年度・適用期間・情報元とPDFを確認して登録してください。登録後は未検証資料として保存され、給与には使用されません。":
        "Check the year, applicable period, source and PDF before registering. Uploaded documents are saved as unverified references and are not used for payroll.",
    "年度・適用期間・情報元とPDFを閲覧できます。未検証資料は給与に使用されません。月額表の自動計算は個別給与設定で設定します。":
        "View the year, applicable period, source and PDF. Unverified references are not used for payroll. Configure monthly tax table calculations in Individual payroll settings.",
    "年度別の税額表・関連資料": "Tax tables and references by year",
    "年度別の資料を登録します。月払い給与の自動計算は個別給与設定で選択します。アップロード資料は自動的に計算用税額表にはなりません。":
        "Register reference documents by year. Select automatic monthly payroll calculation in Individual payroll settings. Uploaded references do not automatically become calculation tax tables.",
    "年度（暦年）": "Year (calendar year)",
    "年月を選択": "Select year and month",
    "廃止": "Discontinued",
    "役割": "Roles",
    "役割・職種": "Role and job type",
    "役割・職種: {value0}": "Role and job type: {value0}",
    "役割別説明書を確認": "Read the manual for your role",
    "役職手当振替": "Transfer to position allowance",
    "従来の固定月額 {value0}円": "Previous fixed monthly amount: JPY {value0}",
    "従来の固定額に戻す": "Restore previous fixed amount",
    "従業員": "Employee",
    "従業員のメールログインへの切り替えは準備中です。":
        "Switching employees to email sign-in is not available yet.",
    "従業員の初回ログインは会社から届いた登録QR":
        "For an employee's first login, use the registration QR code from the company",
    "従業員の招待を受け取る": "Receive employee invitation",
    "従業員の招待案内": "Employee invitation instructions",
    "従業員の登録手順": "Employee registration steps",
    "従業員は一般ユーザーとして招待します。本登録の承認は管理者または承認担当者が行います。サブ管理者への変更と閲覧者の招待は、管理者が「権限付与」から行います。":
        "Employees are invited as Standard users. An Administrator or designated approver approves their registration. Administrators use Permissions to promote employees to Sub-administrators and invite Viewers.",
    "従業員へ送る初回登録案内に入るURLです。TestFlightの招待URLを貼り付けて保存してください。":
        "This URL is included in the initial registration instructions sent to employees. Paste and save the TestFlight invitation URL.",
    "従業員を一般ユーザーとして登録": "Register employees as Standard users",
    "従業員を選ぶと、登録済みの共通手当を表示します。":
        "Select an employee to display registered shared allowances.",
    "従業員を選ぶと勤務日の印を表示します。": "Select an employee to display workday markers.",
    "従業員・権限管理": "Employees and permissions",
    "従業員・項目・期間を指定して一覧を確認する": "Filter the list by employee, item and period",
    "従業員区分": "Employee category",
    "従業員区分を追加": "Add employee category",
    "従業員名で検索": "Search by employee name",
    "従業員招待": "Employee invitations",
    "従業員検索": "Search employees",
    "従業員登録を手伝う": "Helping register employees",
    "従業員登録済みの人へ、端末別の利用案内と本人専用の初回ログイン情報を送ります。":
        "Send device-specific guidance and personal first-login details to registered employees.",
    "従業員負担 {value0}%": "Employee contribution: {value0}%",
    "従業員（複数選択）": "Employees (select multiple)",
    "御　請　求　書": "INVOICE",
    "御中": "To",
    "御請求金額": "Invoice total",
    "復元": "Restore",
    "復旧コードを送信しました": "Recovery code sent",
    "復旧用メール 1": "Recovery email 1",
    "復旧用メール 2": "Recovery email 2",
    "復旧用メール1の6桁コード": "6-digit code for recovery email 1",
    "復旧用メール2の6桁コード": "6-digit code for recovery email 2",
    "復旧用メールは未設定です": "No recovery email set",
    "復旧用メールを変更しますか？": "Change your recovery email?",
    "必要ならA4プレビューを開く": "Open the A4 preview if needed",
    "必要ならA4印刷": "Print on A4 if needed",
    "必要なら申請の編集・削除から変更や取り下げを行う":
        "Use Edit or Delete on the claim if you need to change or withdraw it",
    "必要なら直接金額を入力し、自由な名称の手当を追加する":
        "Enter an amount directly if needed and add custom-named allowances",
    "必要なら重要ノートとしてピン留めを選び、保存する": "Pin as an important note if needed, then save",
    "必要なら電話・住所から発信画面や地図を開く":
        "Use the phone number or address to open dialing or maps if needed",
    "必要なカードの権限を設定して保存": "Set permissions for the required cards and save",
    "必要なメンバーを配置": "Assign the required members",
    "必要な場合は写真の削除を確認して実行する":
        "If deleting a photo, review the confirmation before proceeding",
    "必要な場合は計算元を確認・変更する": "Review or change the calculation source if needed",
    "必要な場合は詳細のピン留め・ピンを外す、または削除を使う":
        "Use Pin, Unpin or Delete in the details when needed",
    "必要な本人情報と本人写真を確認する": "Review the required personal information and photo",
    "必要な管理操作は既存の詳細画面で行う":
        "Use the existing detail screens for management actions",
    "必要に応じてメモを入力する": "Add a note if needed",
    "必要書類 / 資格": "Required documents / Qualifications",
    "必要書類の表示と削除": "View and delete required documents",
    "必要書類の設定がまだありません": "No required documents configured yet",
    "必要書類の項目を追加": "Add required document item",
    "必要書類を選択": "Select required documents",
    "必要書類・資格証": "Required documents and qualifications",
    "必要書類設定で顔写真項目を登録":
        "Register a portrait photo item in Required document settings",
    "必要書類設定のヘルプ": "Required document settings help",
    "必要書類：{value0}": "Required documents: {value0}",
    "必須": "Required",
    "情報が更新されたみたいなので、更新しますか？旧登録情報はそのまま記録に残ります。契約単価や過去の帳票は変更しません。":
        "Information appears to have changed. Update it? The old registered information will remain in history. Contract rates and past documents will not change.",
    "情報元 {value0}": "Source: {value0}",
    "情報元を開く": "Open source",
    "情報元を開けませんでした": "Could not open source",
    "情報元：利用者指定の初期値。会社条件・負担内訳・年月を確認して保存してください。給与の計算・確定は行いません。":
        "Source: user-specified initial values. Check company conditions, cost breakdown and date before saving. Payroll is not calculated or finalized here.",
    "所属会社とログイン状態を確認してください。":
        "Check your company membership and sign-in status.",
    "所属会社：{value0}": "Company: {value0}",
    "所得税": "Income tax",
    "所得税の税額表": "Income tax tables",
    "所得税の詳細": "Income tax details",
    "手入力または選択した実績平均を、保険料の計算基準に使います。給与対象月の控除前支給総額の平均で、法定の算定基礎届の平均を自動判定するものではありません。手当や現物給与の対象範囲・支払基礎日数を確認してください。保存済みの記録や計算用の額は、空欄にしただけでは削除しません。":
        "Use a manually entered amount or the selected average from actual records as the insurance premium calculation basis. This is the average gross pay before deductions for the selected payroll months; it does not automatically determine the statutory remuneration assessment average. Check which allowances and benefits in kind are included and the number of qualifying paid days. Clearing the field alone does not delete saved records or the amount used for calculation.",
    "手動": "Manual",
    "手動で調整": "Adjust manually",
    "手動は実際の到着時刻、GPS写真方式は位置と写真を確認して保存する":
        "For manual entry, enter the actual arrival time; for GPS and photo entry, check the location and photo before saving",
    "手動設定を保存しました": "Manual settings saved",
    "手動調整": "Manual adjustment",
    "手動調整を利用できません。管理者に確認してください。":
        "Manual adjustment is unavailable. Check with an Administrator.",
    "手動調整中": "Manual adjustment in progress",
    "手当1 名称": "Allowance 1 name",
    "手当2 名称": "Allowance 2 name",
    "手当3 名称": "Allowance 3 name",
    "手当: ¥{value0}": "Allowance: JPY {value0}",
    "手当{value0}": "Allowance {value0}",
    "手当なし": "No allowance",
    "手当の保存結果を確認するまで、保存し直せません。":
        "You cannot save again until the allowance save result is verified.",
    "手当の保存結果を確認するまで、保存し直せません。入力を保持しています。":
        "You cannot save again until the allowance save result is verified. Your input is retained.",
    "手当の変更手順を確認してください": "Check the allowance change procedure",
    "手当の登録": "Register allowances",
    "手当を選ぶ": "Choose allowances",
    "手当名（登録名を「、」区切り）":
        "Allowance names (separate registered names with Japanese commas: 、)",
    "手当（円）": "Allowance (JPY)",
    "手当：{value0}": "Allowance: {value0}",
    "手直し": "Corrections",
    "手直しを始める": "Start corrections",
    "扶養家族として登録": "Register as dependant",
    "承認": "Approve",
    "承認 {value0}/{value1} 名": "Approved by {value0}/{value1} people",
    "承認して保存": "Approve and save",
    "承認して反映": "Approve and apply",
    "承認して追加": "Approve and add",
    "承認する": "Approve",
    "承認する1人工の単価（円）": "Approved rate per person-day (JPY)",
    "承認する、または却下するを選ぶ": "Choose Approve or Reject",
    "承認すると申請内容が現場データへ反映されます。": "Approval applies the request to the site data.",
    "承認できる申請はありません。": "No requests available to approve.",
    "承認と精算方法": "Approval and settlement method",
    "承認の場合は負担先と精算方法を選ぶ":
        "For approval, choose the cost bearer and settlement method",
    "承認は担当者が行います。": "The person in charge will approve.",
    "承認は通知から請求書を開いて行います。":
        "Open the invoice from the notification to approve it.",
    "承認または却下": "Approve or reject",
    "承認または却下の内容を確認して処理する": "Review and process approval or rejection",
    "承認または却下を選び、負担先・精算方法・メモを順に確認します。":
        "Choose approval or rejection, then review the cost bearer, settlement method and note in order.",
    "承認または拒否の最終確認後、正式反映された状態を確認する":
        "Confirm approval or rejection, then check the officially applied result",
    "承認を解除": "Revoke approval",
    "承認を解除しますか？": "Revoke approval?",
    "承認コード": "Approval code",
    "承認・却下メモ（任意）": "Approval or rejection note (optional)",
    "承認・振り分け機能の更新後に利用できます。":
        "Available after the approval and allocation feature is updated.",
    "承認内容を確認": "Review approval details",
    "承認履歴はありません": "No approval history",
    "承認履歴・印影設定": "Approval history and seal settings",
    "承認待ちはありません": "No pending approvals",
    "承認情報を更新できませんでした。帳票機能の更新状況と権限を確認してください。\n{value0}":
        "Could not update approval information. Check the document feature update status and your permissions.\n{value0}",
    "承認担当者1〜3名の設定": "Designate one to three approvers",
    "承認担当者は1名以上必要です": "At least one approver is required",
    "承認担当者は最大3名です": "Up to three approvers are allowed",
    "承認担当者は管理者が1〜3名で設定します。固定2名承認ではありません。":
        "The Administrator designates one to three approvers. Approval is not always fixed at two people.",
    "承認担当者を変更できませんでした: {error}": "Could not change the approver. {error}",
    "承認担当者を設定": "Set approvers",
    "承認担当者を設定してください": "Set the approvers",
    "承認担当者（1〜3名）": "Approvers (1–3 people)",
    "承認方式を確認できません。再読み込みしてから確認してください。":
        "Could not verify the approval method. Reload before checking again.",
    "承認時に正式な書類へ反映されます。": "Applied to the official documents upon approval.",
    "承認済みの上位会社との現場共有がありません。":
        "No approved shared sites with an upstream company.",
    "承認済みの方向　{value0}": "Approved direction: {value0}",
    "承認済みの編集を再開": "Resume approved editing",
    "承認済みの編集を再開してください": "Resume the approved editing process",
    "承認済みの親会社・下請け会社の共有現場が対象です。「契約候補を確認」では、保存済みの押印記録をもとに現在の合意・変更候補・適用開始待ちを分けて確認できます。契約確認画面を見るだけでは送信・押印・承認しません。従来の「この内訳を確認」は双方押印の契約承認とは区別します。押印方式へ移行した現場では「押印承認内容を確認」へ切り替えます。承認方式を確認できない時は操作を停止し、再読み込みしてください。金額提案は履歴に保存し、双方が最新版を確認します。照合には各社が共有した最新提案を使い、未共有の元登録額は推測しません。内訳・追加項目・福利厚生費・税条件・最終額の不一致を表示します。相手の内容は上書きせず、新しい提案で調整してください。平米・請負では残業などを計算しません。追加項目は必要な数だけ増やし、名称・金額・加算／控除を登録できます。消費税は課税対象・税率・端数処理から計算し、手動変更するときは理由を添えて双方で確認します。会社固有の率や条件は自動設定しません。合意済みの最新版のみ同じPDFをプレビュー・印刷・共有できます。":
        "Applies to approved shared sites between main contractors and subcontractors. Review proposed contracts uses saved seal records to distinguish current agreements, proposed changes and terms awaiting their effective date. Viewing the contract review screen does not send, seal or approve anything. The previous Review this breakdown action is separate from contract approval sealed by both parties. Sites using seal-based approval switch to Review sealed approval. If the approval method cannot be verified, operations stop; reload and try again. Amount proposals are saved in history and both parties review the latest version. Comparison uses the latest proposals actually shared by each company and does not infer unshared original amounts. Differences in breakdowns, additional items, statutory benefit costs, tax conditions and final amounts are shown. Do not overwrite the other party's proposal; make a new proposal to adjust it. Overtime is not calculated for area-based or fixed-contract pricing. Add as many additional items as needed, with names, amounts and addition or deduction settings. Consumption tax is calculated from taxable items, rates and rounding rules. Manual changes require a reason and review by both parties. Company-specific rates and conditions are not set automatically. Only the latest agreed version can be previewed, printed and shared as the same PDF.",
    "承認済み金額は支払済額ではありません。": "Approved amounts are not amounts paid.",
    "承認済み：{value0}人工": "Approved: {value0} person-days",
    "承認状態": "Approval status",
    "承認結果を確認できません。再送せず、請求書を開き直して保存状態を確認してください。":
        "Could not verify the approval result. Do not resubmit. Reopen the invoice to check its saved status.",
    "承認者は1〜3名で選択してください": "Select one to three approvers",
    "承認者は1～3名で設定してください": "Set one to three approvers",
    "承認者は最大3名です": "Up to three approvers",
    "承認者は申請内容・変更前後と現在の承認人数を確認する":
        "Approvers review the request, before-and-after details and current required approval count",
    "承認者設定": "Approver settings",
    "技能講習": "Skills training",
    "投稿後は再読み込みして候補を確認する": "Reload after posts arrive to check new candidates",
    "投稿者・日時・本文": "Sender / Date and time / Message",
    "投稿者・日時・本文を確認する": "Review the sender, date, time and message",
    "押印内容を確定": "Confirm content to seal",
    "押印前の内容を確認": "Review content before sealing",
    "押印前の確認": "Review before sealing",
    "押印原本、工期、単価・単位、共有先を確認しました。":
        "I have checked the original document to be sealed, construction period, unit rate, unit and sharing recipients.",
    "押印承認内容を確認": "Review sealed approval",
    "押印操作は準備中です。現在は確認だけで、送信・承認は実行できません。":
        "Sealing is not available yet. You can review only; sending and approval are unavailable.",
    "押印確認の保存結果を照会": "Check seal confirmation save result",
    "押印記録を確認": "Review seal records",
    "抽出する": "Extract",
    "担当ID：{value0}\n記録日時：{value1}":
        "Person in charge ID: {value0}\nRecorded at: {value1}",
    "担当者": "Person in charge",
    "担当者: {value0}": "Person in charge: {value0}",
    "担当：{value0}": "Assigned to: {value0}",
    "拒否": "Decline",
    "招待を閉じる": "Close invitation",
    "招待コード": "Invitation code",
    "招待コードは48時間有効です。従業員本人に共有してください。":
        "The invitation code is valid for 48 hours. Share it with the employee.",
    "招待メッセージからパスワードだけをコピーするか、パスワード欄を長押しして貼り付けてください。":
        "Copy only the password from the invitation message, or press and hold the password field to paste it.",
    "招待リンクをコピー": "Copy invitation link",
    "招待リンクをコピーしました。": "Invitation link copied.",
    "招待リンクを発行": "Create invitation link",
    "招待リンクを確認済みの連絡先から代表者本人に渡してください。有効期限は24時間です。":
        "Share the invitation link directly with the representative through a verified contact method. It expires in 24 hours.",
    "招待元　{value0}": "Invited by: {value0}",
    "招待履歴": "Invitation history",
    "招待履歴はありません。": "No invitation history.",
    "招待案内": "Invitation instructions",
    "拡大": "Zoom in",
    "指定した月額を基本給から差し引き、指定項目に表示します。":
        "Deduct the specified monthly amount from base pay and display it under the specified item.",
    "指定初期単価での参考計算・月全体。通常日32800円／通常残業・早出5125円／PC・鉄骨各3000円／福利15%／税10%。現場別に変更・保存した単価と登録経費は、正式下書きの金額プレビューで反映します。":
        "Reference calculation for the whole month using specified initial rates: regular day JPY 32,800; regular overtime and early-start work JPY 5,125; PC and steel-frame work JPY 3,000 each; statutory benefit costs 15%; tax 10%. Saved site-specific rates and registered expenses appear in the official invoice draft amount preview.",
    "指定時刻の前後にアプリが画面に出ていない状態でも現在地を確認するため、iPhoneの位置情報を「常に」に設定してください。GPS自動出勤を使わない時はバックグラウンド位置取得を行いません。":
        "Set iPhone location access to Always so your location can be checked around the scheduled time even when the app is not on screen. No background location is collected when automatic GPS clock-in is not in use.",
    "振り分け": "Allocation",
    "振替項目を削除": "Delete transfer item",
    "接続済み会社": "Linked companies",
    "接続済み親会社": "Linked main contractors",
    "接続状態を確認": "Check connection status",
    "控除前の支給総額（給与調整を含む）の平均です。1円単位で四捨五入します。":
        "Average gross pay before deductions, including payroll adjustments. Rounded to the nearest yen.",
    "提出": "Submit",
    "提出免除 {value0}件": "Submission exemptions: {value0}",
    "提出済み": "Submitted",
    "提出状態・原本の確認": "Review submission status and originals",
    "提案を保存": "Save proposal",
    "携帯電話番号 *": "Mobile phone number *",
    "撮影して切り抜く": "Take photo and crop",
    "操作": "Actions",
    "操作の目印（画面イメージ）": "Screen guide (illustration)",
    "操作手順": "Steps",
    "操作結果が不明です。再操作せず管理者へ確認してください。":
        "The operation result is unknown. Do not repeat it; check with an Administrator.",
    "操作者ID {value0}": "Operator ID: {value0}",
    "支払年月 {value0}": "Payment month: {value0}",
    "支払約定日": "Agreed payment date",
    "支払証明書 / 保存・共有": "Payment certificates / Save and share",
    "支払証明書のフッターから、協力会社ごとの日給/時給、自動計算式、手当、福利厚生費、消費税を設定します。":
        "Use the Payment certificates footer to set each Subcontractor's daily or hourly rates, formulas, allowances, welfare expenses and consumption tax.",
    "支払証明書のフッターから設定を開く": "Open Settings from the Payment certificates footer",
    "支払証明書設定 / 設定を保存": "Payment certificate settings / Save settings",
    "支払証明書設定の日給/時給、残業・早出・夜勤・休日系の計算式、名称自由の手当、福利厚生費率、消費税率を使って自動計算します。登録済みの協力会社は出勤がなくても当月の空欄プレビューを開けます。プレビューだけでは出勤・支払記録は保存しません。設定プレビューと本帳票は同じPDF生成ロジックです。プレビューの「保存・共有」から、iPhoneでは「ファイルに保存」を選ぶと表示中のPDFを保存できます。 月次帳票のプレビューにある「注文書」で、当月の下請け会社向け短期工事契約を編集し、「保存して添付」で2ページ目に入れます。経費明細はその後に続きます。差引方式に対応した支払証明書は、会社・本人・帳票の対応状況を確認して経費を差し引きます。未対応の保存済み帳票を自動で反転しません。支払証明書設定の「注文書の設定」で工事名・工事場所・特記事項を保存すると、新規注文書へ反映します。空欄の工事名は元帳票の件名を使います。保存済みの別添は各帳票で確認・編集して保存してください。発行日・税額・会社情報を確認し、工事の許可要否や責任条項は自動判定しません。注文書の会社角印は社名の最終行右端に重ね、長い社名は欄内で折り返します。代表者名は登録済み・保存済みの情報を表示します。":
        "Automatic calculations use Payment certificate settings: daily or hourly rates, overtime, early-start, night-work and holiday formulas, custom-named allowances, welfare expense rates and consumption tax rates. Registered Subcontractors can open the current month's blank preview even without attendance. A preview alone does not save attendance or payment records. Settings previews and final documents use the same PDF generation logic. In preview, choose Save and share and, on iPhone, Save to Files to save the displayed PDF. Use Purchase order in a monthly preview to edit the month's short-term construction contract for the Subcontractor; Save and attach adds it as page two, followed by expense details. Certificates supporting expense deductions apply them after checking company, person and document compatibility. Unsupported saved documents are not automatically reversed. In Purchase order settings, save the project name, location and special terms for new orders. An empty project name uses the source document's subject. Review, edit and save existing attachments in each document. Check the issue date, tax and company information; permit requirements and liability terms are not determined automatically. The purchase order's company seal overlaps the right end of the company name's last line; long names wrap within the field. Representative names use registered or saved information.",
    "支給・控除のタブを切り替えて項目を確認する":
        "Switch between Payments and Deductions to review items",
    "支給・控除カードの外にある共通の入口です。時間・日・月単位の切替に関係なく、加入条件・平均月収・適用開始月を設定できます。入力中の控除修正は先に保存してください。適用月・保存済み平均月収もこの入口で確認できます。保険料は月額で、時間単位・日単位へ切り替えても追加計上しません。設定画面から戻ると同じ対象月の控除を読み直します。":
        "This is a shared entry point outside the earnings and deductions cards. Set eligibility, average monthly income and the effective month regardless of the hourly, daily or monthly unit selected. Save any deduction changes first. You can also check the effective month and saved average monthly income here. Insurance premiums are monthly and are not added again when switching to hourly or daily units. Returning from settings reloads deductions for the same selected month.",
    "支給日 {value0}・{value1}": "Payday: {value0} · {value1}",
    "支給額 {value0}円 / 控除額 {value1}円 / 差引支給額 {value2}円":
        "Earnings: JPY {value0} / Deductions: JPY {value1} / Net pay: JPY {value2}",
    "数値は公式資料と照合して入力してください。手動設定は正式資料の検証済みデータとして扱いません。":
        "Enter values after checking official documents. Manual settings are not treated as verified data from official documents.",
    "数量・正式現場名は月別表で修正できます。現場別変更単価と登録経費は確認後の正式下書きプレビューへ反映します。":
        "Correct quantities and official site names in the monthly table. Reviewed site-specific rates and registered expenses appear in the official invoice draft preview.",
    "文字・アイコン・ボタン・背景などへ一括で反映します。":
        "Apply to text, icons, buttons, backgrounds and more at once.",
    "料率 {value0}件・会社条件 {value1}件":
        "Rates: {value0} / Company conditions: {value1}",
    "料率の手動設定": "Set rates manually",
    "料率を出力できませんでした。": "Could not export rates.",
    "料率項目を追加": "Add rate item",
    "新しいMaster専用パスワード": "New Master-only password",
    "新しいMaster専用パスワード（確認）": "Confirm new Master-only password",
    "新しいルートの利用は一時停止中です。出勤中の勤務記録は継続できます。":
        "Starting new routes is temporarily paused. Work records for active shifts can continue.",
    "新しいルートの利用は一時停止中です。固定現場への出勤と出勤中の勤務記録は継続できます。":
        "Starting new routes is temporarily paused. You can still clock in at fixed sites and continue records for active shifts.",
    "新しい利用は一時停止中です。保存済みの履歴と出勤中の記録は保持します。使わないへ変更できます。":
        "New use is temporarily paused. Saved history and active shift records are retained. You can switch to Do not use.",
    "新しい帳票には登録PNGを使用中です。下のデザインへ戻す場合はPNGをOFFにしてください。":
        "The registered PNG is used for new documents. Turn PNG off to return to the design below.",
    "新しい書類を登録": "Register new document",
    "新しい第2パスワード（8文字以上）": "New second password (at least 8 characters)",
    "新しい第2パスワード（確認）": "Confirm new second password",
    "新しい論理スキャナーの登録を開始する": "Start registering a new logical scanner",
    "新しい車両の利用は一時停止中です。車両を使わない現場・ルート出勤は利用できます。出勤中の勤務記録は継続できます。":
        "New vehicle use is temporarily paused. Clock-in at sites and on routes without a vehicle remains available. Records for active shifts can continue.",
    "新しい金額を提案": "Propose new amount",
    "新しい電話番号 {value0} に届いた6桁コードを入力してください。":
        "Enter the 6-digit code sent to your new phone number, {value0}.",
    "新端末の登録フローは次の実装で追加します。": "New device registration is not available yet.",
    "新規アルバム": "New album",
    "新規アルバムで名前と任意の説明を入力して作成する":
        "In New album, enter a name and optional description, then create it",
    "新規ノート": "New note",
    "新規ノートでタイトルと本文を入力する": "Enter a title and body in New note",
    "新規ファイル": "New file",
    "新規帳票に自動生成する": "Generate automatically for new documents",
    "新規登録者の本人確認・紹介元確定・ポイント付与・登録完了通知は未接続です。登録済みとは表示しません。":
        "Identity verification, referral confirmation, points and registration completion notifications for new users are not connected yet. Registration will not be shown as complete.",
    "新規設定は登録日の月・支払月は翌月を初期表示します。適用する年月を確認し、カレンダーから変更してください。":
        "New settings default to the registration month, with payment in the following month. Check the applicable year and month and change them using the calendar.",
    "新額": "New amount",
    "方式 {value0}／平米単価 {value1}／平米数 {value2}":
        "Method: {value0} / Rate per m²: {value1} / Area: {value2}",
    "既に作成した画面をMaster側に保管しています。用途は今後検討します。現在は所属会社の既存設定を読み取り専用で確認し、会社所属がない場合や取得権限がない場合は表示できません。アプリ全体の機能や公開範囲は変更しません。担当者ごとの業務権限設定とは別です。保存済みの設定・登録データ・履歴は変更しません。":
        "Previously created screens are retained on the Master side for future consideration. For now, you can view your company's existing settings in read-only mode. Nothing can be displayed without company membership or retrieval permission. This does not change app-wide features or visibility and is separate from each person's work permissions. Saved settings, registered data and history remain unchanged.",
    "既存の会社データを選択": "Select existing company data",
    "既存の承認待ちまたは通常請求書で結果を確認する":
        "Check the result in existing pending approvals or regular Invoices",
    "既存の調整額：{value0}円": "Existing adjustment: JPY {value0}",
    "既存の調整額：{value0}円（この画面では変更しません）":
        "Existing adjustment: JPY {value0} (unchanged on this screen)",
    "既存の請求書を上書きせず、新しい下書きを作成します。請求書の承認手順は通常どおりです。":
        "Create a new draft without overwriting the existing invoice. The normal invoice approval process applies.",
    "既存アカウント用の案内をコピー": "Copy instructions for existing account",
    "既存チャットで閲覧できるメンバー。連携・停止は管理者のみ。":
        "Members with access to the existing chat. Only Administrators can link or stop connections.",
    "既存手当を引き継いで保存": "Carry over existing allowances and save",
    "既読の記録を確認できません。": "Could not verify the read receipt.",
    "日ごとの入力": "Daily entry",
    "日付: {value0}": "Date: {value0}",
    "日付なし": "No date",
    "日付を指定": "Specify date",
    "日付を空欄に戻す": "Clear date",
    "日付・作業員・現場で検索": "Search by date, worker or site",
    "日付・曜日は土曜日が青文字、日曜日と日本の祝日が赤文字です。祝日が土曜日と重なる場合は赤文字を優先します。◀・▶で月を変更し、ヘッダーの「月まとめて共有・保存」で全現場または選択した現場の日報をZIPにまとめます。登録日には実際の保存日報を「写真無し」「写真付き」の枚数で表示し、同じ日が複数枚なら古い順に選べます。日報の文字は大きめです。プレビューは2本指で拡大縮小できます。サイン画面ではiPhoneを横向きにすると大きく記入でき、終了後は通常の縦向きへ戻ります。新しく記入するサインは最初の一筆の縦横比を保ち、回転後やPDFでも引き伸ばしません。元の記入寸法がない旧サインは、従来PDFの比率で表示します。プレビューは右スライドで次の日、左スライドで古い日報へ進みます。印刷と編集ボタンがあり、署名済み日報の編集制限は維持します。「＋」から新規日報を作成できます。報告者名は当日日報の出勤メンバーから選択し、手入力で修正できます。責任者名は登録された現場・ルートの責任者から初期表示し、未登録の場合は手入力します。保存済み署名の名前を優先します。移動時の日報は訪問別に保存し、責任者サイン後に次の現場へ進みます。訪問別日報は報告者サイン後、内容と数量・報告者名・手書きサインを変更できません。責任者サインで仕上げてください。途中で閉じても同じ訪問の日報を再開できます。通常退勤の日報とは別に保存し、勤怠と給与を重複登録しません。訪問別日報のサインは勤務全体の退勤ではありません。通常の退勤後に日報のサインを終え、ホームへ戻ると勤務状態を再確認します。退勤済みで未退勤の勤務がなければ「本日は退勤済」と表示し、退勤ボタンは無効になります。新しい出勤を登録できます。日報では手当金額の入力・表示は行いません。保存済みの金額は保持します。サイン一覧の独立ボタンはありません。保存済みサインは該当する日報で確認します。「保存済み一覧」から訪問先ごとの日報と退勤日報を別々に開き、1枚ずつ印刷・保存できます。複数現場の請求は退勤時の正式日報のサインを根拠にします。途中の訪問日報だけでは確定しません。同じ日に同じ取引会社を複数現場で訪問しても1人工、異なる取引会社は会社ごとに1人工です。別の請求数量申請・承認は不要です。退勤署名・訪問先・登録単価を確認できない場合は請求額を未確定と表示します。請求書の承認印は別の確認操作です。保存済みの訪問日報は、自分が作成した対象日の完了件数と、元の出勤・退勤記録の確認状況を表示します。根拠を確認できない日報は、管理者に日付・現場・保存済み日報の確認を依頼してください。過去の退勤日時や人工を推測して登録しません。同じ月に未署名の退勤日報や確認できない訪問先・単価が残る間は、請求書の確定を停止します。現場メンバー退勤が有効な会社では、本人の退勤を登録した後、同じ現場・勤務日の出勤メンバーを確認できます。退勤する人を選び、代理退勤を登録して日報へ進みます。早退・退勤済みの時刻は変更しません。本人のGPS・写真を他メンバーへコピーしません。通信結果が不明な場合は対象を変えず同じ内容で再確認してください。機能が無効な会社では従来の本人退勤・日報を使用します。メンバー通知が有効な会社では、全員の元出勤・退勤が連携された日報の「登録」後に、他メンバーへ確認案内を通知します。署名前の内部下書き保存では通知しません。通知結果が未確認でも日報の保存は取り消されません。「登録済み日報の通知のみ再確認」で同じ日報の通知だけを再確認できます。再確認情報は利用者・会社ごとに端末へ保存され、アプリ再起動後も残ります。日付や現場を変えても元の日報だけを照会し、通知のみ再確認します。照会失敗・機能未提供・通知0件の場合は未確認として保持します。通知を読むことと日報の確認・承認は別です。「勤怠・現場記録」では、出勤・現場到着・現場移動・退勤を実際の記録時刻順に確認します。移動は時刻のみを記録し、GPS＋写真方式の到着証跡は該当記録から確認します。既存の勤務・訪問記録を参照するため、日報を開いても二重登録しません。撮影住所は実GPS住所だけを使用し、未取得は未取得のまま表示します。写真観測時刻と実撮影時刻は別です。":
        "Saturdays are blue; Sundays and Japanese public holidays are red. A holiday on Saturday is red. Use the arrows to change months, and Save and share the month in the header to ZIP reports for all or selected sites. Dates show actual saved report counts as With photos or Without photos. Multiple reports on a date can be selected oldest first. Reports use larger text, and previews support two-finger zoom. Rotate iPhone horizontally for a larger signature area; it returns to portrait afterward. New signatures preserve the aspect ratio of the first stroke through rotation and PDF output. Older signatures without original dimensions retain their existing PDF proportions. Swipe right to the next day or left to older reports. Print and Edit are available subject to existing signed-report restrictions. Use + to create a report. The reporter initially comes from that day's attendance members and can be corrected manually. The supervisor initially comes from the registered site or route contact; enter it manually if missing. A saved signature name takes priority. Reports at site departure are saved per visit; proceed after the supervisor signs. After the reporter signs a visit report, its contents, quantities, reporter name and handwritten signature cannot be changed. Complete it with the supervisor's signature. A partially closed report can be resumed for the same visit. Visit reports are stored separately from ordinary clock-out reports and do not duplicate attendance or payroll. Signing a visit report does not clock out the whole shift. After completing the ordinary clock-out report signature and returning Home, the shift status is rechecked. If no shifts remain open, Already clocked out today appears and Clock out is disabled. You can start a new shift. Daily reports do not accept or display allowance amounts; saved amounts are retained. There is no separate signature-list button. View saved signatures in their reports. In Saved reports, open visit reports and clock-out reports separately to print or save each one. Multi-site billing is based on the signed official clock-out report; intermediate visit reports alone do not finalize billing. Multiple sites for the same Client on one date count as one person-day, while different Clients each count as one. Separate billing quantity requests and approvals are unnecessary. If the clock-out signature, visited sites or saved rates cannot be verified, the billing amount remains unconfirmed. Invoice approval seals require a separate review action. Saved visit reports show your completed count for the date and the verification status of original clock-in and clock-out records. Ask an Administrator to review the date, site and saved report when evidence cannot be verified. Past clock-out times and person-days are not inferred. Invoice finalization is blocked while the month has unsigned clock-out reports or unverified visited sites or rates. Where site-member clock-out is enabled, after clocking yourself out, review attendance members for the same site and working date. Select people to clock out on their behalf, then proceed to the daily report. Existing early-leave and clock-out times remain unchanged. Your GPS and photo are not copied to other members. If a communication result is unclear, recheck the same target and contents. Companies without this feature use the existing individual clock-out and report flow. Where member notifications are enabled, registering a daily report linked to every member's original clock-in and clock-out sends the other members a review notice. Internal draft saves before signature do not notify them. An unconfirmed notification result does not undo the saved report. Use Recheck notifications for saved report to check only notifications for that same report. Recheck information is stored locally by user and company and survives app restarts. Changing the selected date or site still checks the original report's notifications only. Query failures, an unavailable feature or zero notifications remain unconfirmed. Reading a notification is separate from reviewing or approving a report. Attendance and site records shows clock-in, site arrival, site departure and clock-out in actual recorded time order. Departure records only the time; GPS and photo arrival evidence is available from its record. Opening a report refers to existing shift and visit records without registering them again. Captured addresses use actual GPS addresses only; unavailable addresses remain unavailable. The photo observation time is separate from its actual capture time.",
    "日付・現場・作業員が明確な記載だけを候補表示します。ここから出勤実績を自動確定することはありません。":
        "Only entries with a clear date, site and worker are shown as suggestions. Attendance records are not finalized automatically here.",
    "日付（1〜31日）": "Day (1–31)",
    "日付（YYYY-MM-DD）": "Date (YYYY-MM-DD)",
    "日勤": "Day shift",
    "日勤・夜勤の出勤時刻と会社の休日":
        "Day and night shift clock-in times and company holidays",
    "日単位 支給": "Daily earnings",
    "日単位の金額（円）": "Daily amount (JPY)",
    "日単位・{value0}　{value1}円": "Daily · {value0} · JPY {value1}",
    "日報 / 月まとめて共有保存": "Daily reports / Save and share the month",
    "日報 {value0}件": "Daily reports: {value0}",
    "日報のサインは保存済みです。給与・請求への反映には、勤務実績の確認と新しいサインが必要です。":
        "The daily report signature is saved. Work results must be verified and new signatures obtained before applying them to payroll or billing.",
    "日報または保存済み写真を取得できませんでした。一部だけの保存は行いません。一覧を再読み込みしてください。":
        "Could not retrieve the daily report or saved photos. Nothing will be saved partially. Reload the list.",
    "日報を作成する": "Create daily report",
    "日報を再読み込み": "Reload daily report",
    "日報を手直し": "Correct daily report",
    "日報を手直しできます。保存後にサインを取り直してください。":
        "You can correct the daily report. Obtain new signatures after saving.",
    "日報を開いて現場名一覧を確認する": "Open Daily reports to view the list of sites",
    "日報を開く": "Open Daily reports",
    "日報を開けませんでした。再読み込みしてください。":
        "Could not open the daily report. Reload and try again.",
    "日報・作業内容": "Daily report and work details",
    "日報・責任者サイン": "Daily reports and supervisor signatures",
    "日報修正の承認": "Approving daily report changes",
    "日報修正申請を確認": "Review daily report change requests",
    "日本の祝日も休日にする": "Also treat Japanese public holidays as days off",
    "日本時間の出勤時刻で判定します。開始を含み、終了は含みません。":
        "Determined by the clock-in time in Japan Standard Time. The start time is included; the end time is excluded.",
    "日給・時給の基準と残業・早出・夜勤・休日系の倍率を確認する":
        "Check daily and hourly bases and multipliers for overtime, early starts, night work and holidays",
    "日給・時給の基準と残業・早出・夜勤・休日系の計算式を確認する":
        "Check daily and hourly base rates and formulas for overtime, early starts, night work and holidays",
    "日給・時給・月給ごとに共通支給と共通控除を分けます。給与形態と、手当の時間・日・月単位は別の設定です。追加手当を保存した後、「給与への適用月」で給与形態と月を選ぶと、保存済みの条件を自動下書きへ反映します。登録済みの手当は日単位・支給の一覧から編集・削除できます。削除は「登録」で保存し、空の固定枠は表示しません。この登録操作では過去の給与や承認済み履歴を変更しません。確定済み・手入力給与は適用操作で上書きしません。給与側の接続と会社の適用開始月が有効な場合に利用できます。":
        "Shared earnings and deductions are separated for daily, hourly and monthly pay. Pay type and the hourly, daily or monthly allowance unit are separate settings. After saving additional allowances, select the pay type and month in Payroll effective month to apply saved conditions to automatic drafts. Edit or delete registered allowances from the daily earnings list. Tap Register to save deletions; empty fixed fields are hidden. This registration does not change past payroll or approved history. Applying settings does not overwrite finalized or manually entered payroll. Available when the payroll connection and the company's effective month are enabled.",
    "日給・時給・月給と勤務単価の基準を確認する":
        "Check the daily, hourly or monthly pay type and base work rates",
    "早出: {value0}h": "Early start: {value0} h",
    "早出の仮値を確認して採用": "Review and use provisional early-start value",
    "早出時間": "Early-start hours",
    "早退を確認": "Check early departure",
    "明確な出勤候補は検出されませんでした。": "No clear attendance suggestions were detected.",
    "明細 {value0}件": "Line items: {value0}",
    "明細あり {value0}/{value1}か月・不足 {value2}か月":
        "Payslips available: {value0}/{value1} months · Missing: {value2} months",
    "明細とLINEノートの集計を照合しました":
        "I have compared the line items with the LINE note totals",
    "明細方式": "Itemization method",
    "明細方式: {value0}": "Itemization method: {value0}",
    "時刻": "Time",
    "時間手当の実勤務時間": "Actual working hours for hourly allowances",
    "曜日と出勤・退勤確認の時刻を設定します。現場は前の画面で選択した場所を使います。":
        "Set the weekdays, clock-in time and clock-out confirmation time. The site selected on the previous screen will be used.",
    "曜日・出勤・退勤確認時刻": "Weekdays, clock-in and clock-out confirmation times",
    "更新": "Update",
    "更新する": "Update",
    "更新日時：{value0}": "Updated at: {value0}",
    "書き出したLINEトークを確認": "Review exported LINE messages",
    "書き出したトークを取込": "Import exported messages",
    "書類": "Documents",
    "書類が0枚なら登録なしです。1枚の書類に空の2枚目は作りません。資格の表面・裏面の登録位置は未登録でも表示されます。旧データが片面だけの場合も消しません。期限・提出状態などの既存情報は確認・編集で確認できます。 個人番号やマイナンバーカード裏面は、通常の書類・資格欄へ登録しないでください。会社が必要とする資料と共有範囲を確認します。":
        "Documents with no pages show Not registered. A one-page document does not get an empty second page. Front and back placeholders are shown for qualifications even before registration. Existing one-sided records are preserved. Use Review and edit to check expiry dates and submission status. Do not upload your Japanese individual number (My Number) or the back of your My Number card in regular document or qualification fields. Check the required documents and who can access them.",
    "書類の写真（表・裏）: {value0}": "Document photos (front/back): {value0}",
    "書類の変更申請": "Document change request",
    "書類の変更申請一覧": "Document change requests",
    "書類の表示を終了しました。": "Document display ended.",
    "書類は実際に登録した1枚または2枚を確認する":
        "Check the one or two pages actually saved for a document",
    "書類は車両登録後に追加しても大丈夫です。未登録がある場合は管理者・サブ管理者へ通知します。":
        "Documents can be added after vehicle registration. Administrators and Sub-administrators are notified if any are missing.",
    "書類または資格を開く": "Open documents or qualifications",
    "書類をプレビュー": "Preview document",
    "書類を登録できませんでした: {value0}": "Could not register document: {value0}",
    "書類を開けませんでした。通信とログイン状態を確認して再試行してください。":
        "Could not open the document. Check your connection and sign-in status, then try again.",
    "書類・請求を一元化": "Manage documents and billing in one place",
    "書類・資格のフォロー": "Helping with documents and qualifications",
    "書類一覧を確認できませんでした。": "Could not verify the document list.",
    "書類保管倉庫": "Document storage",
    "書類入力": "Enter document information",
    "書類名 *": "Document name *",
    "書類変更申請は準備中です。": "Document change requests are not available yet.",
    "書類登録": "Register document",
    "書類登録のヘルプ": "Document registration help",
    "書類種類": "Document type",
    "書類種類 *": "Document type *",
    "書類種類で検索": "Search by document type",
    "書類種類を追加": "Add document type",
    "書類訂正 {value0}": "Document correction {value0}",
    "書類訂正の結果を確認": "Check document correction result",
    "書類訂正の結果を確認できません。変更IDは保持しています。":
        "Could not verify the document correction result. The change ID is retained.",
    "最寄りの駅": "Nearest station",
    "最寄駅: {value0}": "Nearest station: {value0}",
    "最後の1名が脱退した場合、このグループは削除されます。":
        "If the last member leaves, this group will be deleted.",
    "最後の信頼済み端末は停止できません": "The last trusted device cannot be disabled",
    "最新100件・受信から7日以内の記録です。記録の欠落や収集の停止は、この表示だけでは判定できません。":
        "Up to 100 recent records received within the last seven days. This display alone cannot identify missing records or collection interruptions.",
    "最新の公式料率を取得": "Retrieve latest official rates",
    "最新の公式料率を確認します。会社で採用する開始月を入力してください。資料の納付月と給与支払月は別です。この操作だけでは現在の設定を変更しません。":
        "Check the latest official rates and enter the month your company will start using them. The payment month in the reference and the payroll payment month are different. This action alone does not change current settings.",
    "最新の状態を確認": "Check latest status",
    "最新版の条件と登録済みの会社印を確認してチェックしてください。金額は現在の候補をそのまま使います。送信時に適用開始日が未登録の場合は、対象期間内の日付を入力してください。実行直前に条件と会社印を再確認します。変更があれば処理を止めるので、再読み込みして確認し直してください。結果が確認できない場合は、保存記録を確認してから操作してください。相手の承認は自動では行われません。双方の承認と適用日までは現在の合意を保持します。この画面の承認だけでは請求金額は変わりません。":
        "Review the latest terms and registered company seal, then check the box. The current proposed amounts will be used unchanged. If no effective start date is registered when sending, enter a date within the applicable period. The terms and company seal are checked again immediately before execution. If anything has changed, processing stops; reload and review again. If the result cannot be verified, check the saved record before trying another operation. The other party's approval is not automatic. The current agreement remains in effect until both parties approve and the effective date is reached. Approval on this screen alone does not change invoice amounts.",
    "最終利用: {value0}": "Last used: {value0}",
    "最終更新日：{value0}": "Last updated: {value0}",
    "最終確認 — {value0}": "Last checked — {value0}",
    "最終確認を見て確定する": "Review the final confirmation and confirm",
    "最終額は0円以上の有限の金額にしてください。加算・控除と消費税額を確認してください。":
        "The final amount must be a finite value of JPY 0 or more. Check additions, deductions and consumption tax.",
    "最近の確認": "Recent checks",
    "月を切り替える前に修正額の保存・読込の完了を確認してください。":
        "Wait for the adjusted amount to finish saving or loading before changing months.",
    "月別表は各月を選んで確認・入れ直しできます。残業・早出の時間が書かれていない場合は1時間を仮置きし、数値に「（仮）」を表示します。仮の数値を押し、時間を入力して「この数値を採用」を押すと、その欄の仮状態だけ解除します。他の数値・仮状態は残り、行全体は自動で確認済みになりません。行を開いて「確認済みにする」場合も、残っている仮値の採用チェックが必要です。仮状態が残る行は確認済み集計・正式確認へ進めません。参考額には未確認の値も含まれるため、正式額と分けて確認してください。全行確認・LINEノート照合・保存の後、現場別単価と正式下書きプレビューを確認して正式請求へ進みます。\n\n保存済み未確認行への再適用は、変更を保存してから「保存済み未確認行へ語句ルールを再適用」を開きます。変更前後を見て必要な項目だけ採用し、採用した項目だけ保存します。自動生成の由来が確認できる行だけが対象で、由来不明の旧行・手修正・確認済み行は個別編集してください。数量・他の仮状態・原文は変わらず、自動で確認済みにはなりません。\n\n語句の区分はLINEマスター権限の「単価設定」→「初期設定・読み取りルール」で履歴を選び、回数順の語句を押して変更し、「読み取りルールを保存」を押します。次回の新規候補へ反映し、保存済みの修正・原文は変更しません。\n\n指定初期単価の参考請求額を表示し、数量を修正すると再計算します。数量不明・不明手当・重複疑いは対象外件数を表示します。正式な金額は現場別単価を保存し、請求書の正式下書きプレビューで確認します。受信済みの投稿、またはLINEから書き出した履歴から対象月の候補を抽出します。作業員・現場・数量を確認して修正し、重複行は除外してください。\n\nLINEノートの集計を貼り付けて人数・人工・残業・早出と照合します。確認後に保存してください。再取込では変わっていない投稿の修正を保持し、変わった投稿は要確認へ戻します。一般メンバーは本人の確認済み出勤だけ閲覧できます。\n\nマスターのOFFでも保存データは消しません。正式な勤怠・請求書の登録は別の確認・承認手順を通します。":
        "Select each month to review or reimport its monthly table. When overtime or early-start hours are not stated, one hour is used provisionally and the value is marked (provisional). Tap the provisional value, enter the hours and tap Use this value to clear only that field's provisional status. Other values and provisional statuses remain; the whole row is not marked verified automatically. When opening a row and choosing Mark as verified, you must also confirm acceptance of any remaining provisional values. Rows with provisional values cannot proceed to verified totals or official review. Reference amounts include unverified values, so review them separately from official amounts. After verifying all rows, comparing LINE note totals and saving, check site-specific rates and the official invoice draft preview before proceeding to official billing.\n\nTo reapply rules to saved unverified rows, save changes first, then open Reapply term rules to saved unverified rows. Compare before and after, accept only the needed items and save only those items. Only rows with a verifiable automatically generated origin are eligible. Edit older rows of unknown origin, manually corrected rows and verified rows individually. Quantities, other provisional statuses and source text remain unchanged, and rows are not marked verified automatically.\n\nTo change term categories, use LINE Master permissions, open Rate settings > Initial settings and reading rules, select a history entry, tap a term listed by occurrence count, change it and tap Save reading rules. This applies to new suggestions created next time and does not change saved corrections or source text.\n\nReference invoice amounts use the specified initial rates and are recalculated when quantities change. Counts of excluded records are shown for unknown quantities, unknown allowances and suspected duplicates. Save site-specific rates and review official amounts in the invoice draft preview. Suggestions for the selected month are extracted from received posts or exported LINE history. Check and correct workers, sites and quantities, and exclude duplicate rows.\n\nPaste LINE note totals to compare headcount, person-days, overtime and early-start hours, then save after review. Reimporting retains corrections to unchanged posts; changed posts return to Needs review. Standard users can view only their own verified attendance.\n\nTurning the Master setting off does not delete saved data. Official attendance and invoice registration follow separate review and approval procedures.",
    "月別表・ファイル取込と受信データ": "Monthly tables, file imports and received data",
    "月別表（行を押して確認・修正）": "Monthly table (tap a row to review or correct)",
    "月単位の共通手当": "Monthly shared allowances",
    "月単価": "Monthly rate",
    "月固定給": "Fixed monthly pay",
    "月払い給与の所得税と保険料を設定します。住民税は個別の月額設定を使います。":
        "Set income tax and insurance premiums for monthly payroll. Resident tax uses individual monthly amount settings.",
    "月給": "Monthly pay",
    "月額": "Monthly amount",
    "月額（円）": "Monthly amount (JPY)",
    "有効期限": "Expiry date",
    "有効期限: {value0}": "Expiry date: {value0}",
    "有効期限あり": "Has expiry date",
    "有効期限がある場合は期限も確認": "Check the expiry date where applicable",
    "有効期限：{value0} → {value1}": "Expiry date: {value0} → {value1}",
    "有給への勤務修正を申請できませんでした: {value0}":
        "Could not request a work record change to paid leave: {value0}",
    "有給残日数が不足しています。個別給与設定の有給付与日数を確認してください。":
        "Insufficient paid leave balance. Check the days granted in Individual payroll settings.",
    "有給申請": "Paid leave request",
    "有給申請を送信しました": "Paid leave request sent",
    "有給申請を送信できませんでした: {value0}": "Could not send paid leave request: {value0}",
    "期間": "Period",
    "期間の定めあり": "Fixed term",
    "期間平均候補を使う": "Use period average suggestion",
    "期間指定を解除": "Clear period selection",
    "期間比較（7日・30日・90日）": "Period comparison (7, 30 and 90 days)",
    "期限": "Expiry date",
    "期限切れ": "Expired",
    "期限切れ・90日以内": "Expired or due within 90 days",
    "期限確認": "Check expiry dates",
    "期限（YYYY-MM-DD／空欄可）": "Expiry date (YYYY-MM-DD / optional)",
    "未保存の入力があります": "You have unsaved input",
    "未入力なら自動採番します。同じ会社内で重複する番号は使えません。":
        "A number is assigned automatically if blank. Duplicate numbers within the same company are not allowed.",
    "未完了項目を確認": "Check incomplete items",
    "未打刻を確認": "Check missing clock entries",
    "未接続または提供準備中です。記録なし・安全確認済みという意味ではありません。":
        "Not connected or not available yet. This does not mean there are no records or that safety has been verified.",
    "未提出": "Not submitted",
    "未提出などの対応事項はホームの「要対応」で確認します。登録を完了すると対応状態が更新されます。 個人番号やマイナンバーカード裏面は、通常の書類・資格欄へ登録しないでください。会社が必要とする資料と共有範囲を確認します。":
        "Check Action required on Home for missing submissions and other tasks. Completing registration updates the task status. Do not upload your Japanese individual number (My Number) or the back of your My Number card in regular document or qualification fields. Check which documents your company needs and who can access them.",
    "未提出の項目を確認": "Check items not yet submitted",
    "未提出や期限切れを確認": "Check missing submissions and expired items",
    "未登録です。初期候補は操作中の管理者1名です。保存するまで登録されません。":
        "Not registered. The Administrator performing this operation is the initial suggested approver. Nothing is registered until you save.",
    "未登録です。管理者を1〜3名選択してください。保存するまで登録されません。":
        "Not registered. Select one to three Administrators. Nothing is registered until you save.",
    "未登録の個人情報はそのまま登録されます。登録済み情報の変更は1〜3名で登録した承認者の承認後に反映されます。":
        "New personal information is registered directly. Changes to existing information take effect after approval by the one to three registered approvers.",
    "未登録は登録、登録済みは確認・編集を押す":
        "Tap Register for a new item or Review and edit for a saved item",
    "未登録は直接保存できます。登録済み情報の変更は1〜3名で登録した承認者の承認後に反映されます。":
        "New information can be saved directly. Changes to existing information take effect after approval by the one to three registered approvers.",
    "未登録・保留などで取得できない月を0円として平均に含めません。":
        "Months unavailable because they are unregistered or pending are excluded from the average, rather than treated as JPY 0.",
    "未登録（ルートで出勤）": "Not registered (route clock-in)",
    "未確定の準備を停止して入力に戻ります。入力内容は引き継ぎます。送信済みの注文の取消ではありません。":
        "Stop the unfinalized preparation and return to input. Your input is retained. This does not cancel an order already sent.",
    "未確定の給与が含まれます。確定後に実績が変わる場合があります。":
        "Includes payroll that is not finalized. Actual figures may change after finalization.",
    "未確定日報の残業・手当を取得できませんでした。再読込してください。確定済み記録のみ表示しています。":
        "Could not load overtime and allowances from draft reports. Reload. Only finalized records are shown.",
    "未確認 {value0}行 ／ 数量・手当・重複などの要確認で計算対象外 {value1}行。未振り分けの原文・訂正は別途照合してください。":
        "Unverified: {value0} rows / Excluded pending checks for quantities, allowances, duplicates, etc.: {value1} rows. Check unassigned source text and corrections separately.",
    "未確認 {value0}行 ／ 計算対象外 {value1}行。指定初期単価・福利15%・消費税10%。全件確定額ではありません。":
        "Unverified: {value0} rows / Excluded: {value1} rows. Uses specified initial rates, 15% benefits and 10% consumption tax. These are not finalized totals.",
    "未確認の出勤更新{value0}件": "{value0} attendance updates awaiting confirmation",
    "未確認の書類訂正": "Unreviewed document corrections",
    "未確認を0として扱わず、再読み込みしてください。":
        "Do not treat unverified values as zero. Reload and check again.",
    "未確認更新を確認できません。再読み込みしてください。":
        "Could not check unreviewed updates. Reload and try again.",
    "未設定": "Not set",
    "未設定の初期値を保存": "Save initial values for unset items",
    "未設定の初期値を保存しました": "Saved unset initial values",
    "未送信の下書きを取り消す": "Cancel unsent draft",
    "未送信の写真申請を取り消しました。新しい申請を作成できます。":
        "The unsent photo request was canceled. You can create a new request.",
    "未送信の写真申請を取り消す": "Cancel unsent photo request",
    "未選択": "Not selected",
    "末日の設定は、会社の書類設定を更新後に利用できます。":
        "Month-end settings will be available after the company document settings are updated.",
    "本パスワードで確認して登録": "Verify with main password and register",
    "本人から届いた資格写真の確認・承認・却下":
        "Review, approve or reject qualification photos submitted by the person",
    "本人と管理側の社員資格は同じカードで表示します。画面下の「資格を登録」から初回の資格情報を登録できます。登録済み資格の表面・裏面・追加写真は確認できます。管理側の登録済み内容・写真の直接変更と資格削除は停止中です。登録後の変更には承認が必要です。変更申請の準備が整うまで編集できません。写真が空の場合の追加も登録後の変更に含みます。本人の既存変更申請、資格マスター、原本確認・提出状態の確認、既存の権限は維持します。資格登録と資格マスター追加のポップアップは画面幅に合わせて表示し、キーボード表示中も入力欄をスクロールできます。":
        "Personal and management qualification lists use the same cards. Use Register qualification at the bottom for initial details. Saved front, back and additional photos can be viewed. Management-side direct changes to registered details or photos and qualification deletion are currently disabled. Post-registration changes require approval and cannot be edited until change requests are ready. Adding a missing photo also counts as a change. Existing personal change requests, qualification master data, original-document and submission checks, and permissions remain available. Qualification registration and master-data dialogs fit the screen width, and fields can be scrolled while the keyboard is open.",
    "本人に代わって勤務実績を確認する理由":
        "Reason for verifying work records on the person's behalf",
    "本人のアカウント情報を確認できませんでした。":
        "Could not verify the person's account information.",
    "本人のスマホで「従業員登録QRでログイン」を押して読み取ります。":
        "On the employee's phone, tap Sign in with employee registration QR and scan the code.",
    "本人の下書きの取消結果を確認できませんでした。保留を解除せず同じ申請を再確認してください。":
        "Could not confirm cancellation of your draft. Keep it pending and check the same request again.",
    "本人の保管書類です。元の会社の正式記録は元の会社に残ります。":
        "The person's archived documents. The original company's official records remain with that company.",
    "本人の出退勤は全役割で利用できます。": "All roles can clock in and out for themselves.",
    "本人の勤務実績を確認": "Review your work records",
    "本人の勤務実績を確認できません。": "Could not verify the person's work records.",
    "本人の勤怠操作と会社全体の管理機能は分かれています。個人事業主・一人親方でも同じ管理者アカウントで両方使えます。":
        "Personal attendance and company management are separate functions. Sole proprietors can use both with the same Administrator account.",
    "本人の実監査ログ": "The person's actual audit log",
    "本人の提出は「自分の書類を登録」から開けます。":
        "Open your submissions from Register my documents.",
    "本人の書類を管理訂正": "Administratively correct the person's documents",
    "本人の書類保管倉庫": "The person's document storage",
    "本人の経費申請と担当者による承認・費用の振り分けを行います。":
        "Submit your own expense claims; designated staff approve them and allocate costs.",
    "本人の退勤と勤務原本を確認してから、実績を保存してください。":
        "Check the person's clock-out and original work record before saving actual work results.",
    "本人の銀行口座を登録": "Register my bank account",
    "本人へ案内": "Tell the employee what is needed",
    "本人または対象が変わりました。保存していません。":
        "The signed-in person or target has changed. Nothing was saved.",
    "本人プロフィールの誕生日連携は準備中です。料率による介護保険の設定は保存できません。":
        "Linking the profile birth date is not available yet. Rate-based long-term care insurance settings cannot be saved.",
    "本人情報と必要な本人写真を登録": "Register your personal information and required photo",
    "本人情報の登録完了通知を受け取り、内容を確認して本登録します。":
        "Receive a notification when personal information is submitted, review it and approve registration.",
    "本人情報を入力し、必要な本人写真を選ぶ":
        "Enter your information and select the required photo of yourself",
    "本人情報・本登録": "Personal information and registration",
    "本人書類の管理訂正": "Administrative corrections to personal documents",
    "本人書類・本人資格・社員書類・社員資格の4一覧を統一しています。資格マスターなど既存の管理機能・権限は維持します。基本情報・給与・勤怠の画面や登録データを、この見た目の統一で変更することはありません。管理側の資格は初回の資格情報登録と写真の確認を利用できます。登録済み資格の内容・写真の変更と削除には承認が必要なため、変更申請の準備が整うまで直接編集できません。未登録の表面・裏面への写真追加も登録後の変更です。本人の既存申請、原本確認・提出状態の確認は維持します。 個人番号やマイナンバーカード裏面は、通常の書類・資格欄へ登録しないでください。会社が必要とする資料と共有範囲を確認します。":
        "The four lists for personal documents, personal qualifications, employee documents and employee qualifications use the same layout. Existing management functions and permissions, including qualification master data, are preserved. This layout change does not alter basic information, payroll or attendance data. Management users can register initial qualification details and view photos. Changes and deletion of registered qualifications require approval; direct editing is unavailable until change requests are ready. Adding a missing front or back photo also counts as a change. Existing employee requests and original-document and submission checks remain available. Do not upload your Japanese individual number (My Number) or the back of your My Number card in regular document or qualification fields. Check the required documents and who can access them.",
    "本人氏名": "Full name",
    "本人申請は所属者、全員一覧は管理者・経費の承認担当":
        "Company members can submit their own claims; Administrators and expense approvers can view all claims",
    "本人確認が失効しました。画面を閉じて開き直してください。":
        "Identity verification has expired. Close and reopen this screen.",
    "本人確認が必要です。領収書を開き直してください。":
        "Identity verification is required. Reopen the receipt.",
    "本人確認してAppleを追加": "Verify identity and add Apple sign-in",
    "本人確認して登録": "Verify identity and register",
    "本人確認する": "Verify identity",
    "本人負担の保険料 ＝ 標準報酬月額 × 会社に登録した本人負担料率（端数処理後）":
        "Employee insurance contribution = standard monthly remuneration × registered employee contribution rate (after rounding)",
    "本文": "Body",
    "本文と印影を表示できません": "Cannot display the body and seal impression",
    "本文の出勤日で対象月を判定します。月末で受信を打ち切らず、後日分も同じ月別表へ追加できます。正式請求書は自動発行・送信しません。":
        "The work date in the message determines the month. Receipt is not cut off at month-end; later messages can be added to the same monthly table. Official invoices are not issued or sent automatically.",
    "本日、SKOに取り込まれたLINEメッセージはまだありません。LINE連携が有効か、グループからメッセージが届いているか確認してください。":
        "No LINE messages have been imported into SKO today. Check whether LINE integration is enabled and whether group messages are arriving.",
    "本日のLINEメッセージは届いていますが、今日の日付・現場・作業員を明確に読み取れる出勤候補はまだありません。":
        "Today's LINE messages have arrived, but there are no attendance candidates with a clearly identified date, site and worker yet.",
    "本日のLINE出勤候補 / 再読み込み": "Today's LINE attendance candidates / Reload",
    "本日のLINE出勤候補を開く": "Open Today's LINE attendance candidates",
    "本日の出勤 / 本日の退勤": "Today's clock-in / Today's clock-out",
    "本日受信したテキストから抽出された候補と、作業員・現場の照合状態を読みます。":
        "Read candidates extracted from today's received text and check worker and site matching.",
    "本番Supabaseの現在状態を読み取り専用で確認します。ここからデータの追加・変更・削除は行いません。":
        "View the current production Supabase state in read-only mode. Data cannot be added, changed or deleted here.",
    "本登録": "Registration",
    "本登録が完了しました": "Registration finalized",
    "本登録しますか？": "Complete registration?",
    "本登録できませんでした: {value0}": "Could not finalize registration: {value0}",
    "本登録内容の確認": "Review registration details",
    "本登録待ちはありません": "No registrations awaiting finalization",
    "条件の詳細": "Condition details",
    "枠をタップして入力・指で拡大縮小できます": "Tap a field to enter text. Pinch to zoom.",
    "枠名": "Slot name",
    "枠名を入力してください。": "Enter a slot name.",
    "案内URLだけのSMSを作成": "Create SMS with instructions URL only",
    "案内・メモ（任意）": "Instructions and notes (optional)",
    "案内・備考メモ": "Instructions and remarks",
    "案内・備考（任意）": "Instructions and remarks (optional)",
    "検知・収集状態・調査記録を確認":
        "Review detection, collection status and investigation records",
    "検索欄でタイトルまたは本文を探す": "Search by title or body text",
    "業務メニュー": "Work menu",
    "様式画像を差し替え": "Replace form image",
    "様式画像を開けませんでした。": "Could not open the form image.",
    "様式編集": "Edit form",
    "標準 法定福利費率（%）": "Default statutory benefit cost rate (%)",
    "標準に戻す": "Reset to default",
    "標準の必要書類候補を追加しました": "Added standard required document suggestions",
    "標準の折半値を入力": "Enter standard equal-share values",
    "標準様式に戻す": "Restore standard form",
    "標準項目を追加": "Add standard item",
    "権限がある場合、必要書類や資格の不足・期限を確認して本人を支援します。":
        "With the appropriate permission, check for missing or expired documents and qualifications and help the employee resolve them.",
    "権限がある場合、現場の出勤・退勤・未打刻を確認します。":
        "With the appropriate permission, check who has clocked in, clocked out or missed a clock entry at each site.",
    "権限のある管理者に対象日の修正を依頼してください。":
        "Ask an authorized Administrator to correct the selected date.",
    "権限を再確認": "Recheck permissions",
    "権限付与": "Permissions",
    "権限変更の確認": "Confirm permission changes",
    "権限設定を保存しました": "Permissions saved",
    "権限設定を利用できません。": "Permission settings are unavailable.",
    "横向きでサインしてください": "Sign in landscape orientation",
    "横向きにしてサインしてください": "Rotate to landscape to sign",
    "機能を一時停止してもデータは削除しません。出勤中の到着・移動・退勤は続行できます。再びONにすると、保存済みの履歴をそのまま利用できます。":
        "Pausing this feature does not delete data. Arrival, travel and clock-out during ongoing work can continue. When reenabled, saved history remains available.",
    "機能別目次へ戻る": "Back to contents",
    "機能利用グラフ": "Feature usage chart",
    "機能利用状態": "Feature availability",
    "次の現場で現場到着と現場移動を繰り返す":
        "Repeat Arrive at site and Leave site at each subsequent site",
    "正式PDFの確認": "Review official PDF",
    "正式な配布URLが未登録です。仮URLでは送信しません。":
        "No official distribution URL is registered. A temporary URL will not be used to send.",
    "正式下書きの金額をプレビュー": "Preview official invoice draft amounts",
    "正式名称・読み取り値": "Official name and extracted value",
    "正式現場名": "Official site name",
    "正式現場名・1日単価・残業自動計算・手当単価":
        "Official site name, daily rate, automatic overtime calculation and allowance rates",
    "正式現場名（請求書へ反映）": "Official site name (used on invoice)",
    "正式現場名（請求書へ表示）": "Official site name (shown on invoice)",
    "正式請求の下書きへ": "Continue to official invoice draft",
    "正式請求の確定額ではありません。表を修正すると再計算します。":
        "These are not finalized official invoice amounts. They are recalculated when you correct the table.",
    "正式請求書への作成記録。請求書画面で状態を確認してください。":
        "Record of official invoice creation. Check the status on the invoice screen.",
    "正式資料と会社の加入先・事業内容を確認してください。未設定は空欄のまま保存できます。":
        "Check official documents, your company's insurer and business activities. Unset items can be left blank when saving.",
    "残り {value0}日": "{value0} days remaining",
    "残り{value0}日": "{value0} days remaining",
    "残業: {value0}h": "Overtime: {value0} h",
    "残業の仮値を確認して採用": "Review and use provisional overtime value",
    "残業・早出・夜勤・手当を日ごとに設定":
        "Set overtime, early starts, night work and allowances by day",
    "残業・早出報告から1人工を仮置き {value0}行。半日・訂正・未振り分けの原文も月別表で確認してください。":
        "{value0} rows use a provisional 1 worker-day from overtime or early-start reports. Check half-days, corrections and unassigned source text in the monthly table too.",
    "残業・早出報告から1人工を仮置きした行 {value0}件：表で確認・修正してください。":
        "{value0} rows use a provisional 1 worker-day from overtime or early-start reports. Review and correct them in the table.",
    "残業単価（円／時間・自動計算）": "Overtime rate (JPY/hour, calculated automatically)",
    "残業時間": "Overtime hours",
    "残業等": "Overtime and more",
    "氏名を入力してください": "Enter a name",
    "氏名・会社名・電話番号などで検索": "Search by name, company or phone number",
    "氏名・所属会社・SKO ID": "Name, company and SKO ID",
    "法人番号": "Corporate number",
    "法定福利費率（%）": "Statutory employee benefit rate (%)",
    "注文の準備結果": "Order preparation result",
    "注文を辞退": "Decline order",
    "注文・請書": "Document creation",
    "注文・請書の接続を準備中です。保存済み書類は既存の一覧から確認できます。":
        "Order integration is being prepared. You can view saved documents in the existing list.",
    "注文元の会社へ辞退したことを通知します。現場の追加や請書の作成は行いません。":
        "Notify the ordering company that you have declined. No site or order acknowledgment will be created.",
    "注文内容の確認": "Review order details",
    "注文内容を確認": "Review order",
    "注文書の作成": "Create purchase order",
    "注文書の入力": "Enter purchase order details",
    "注文書の発注者代表者名": "Ordering representative on purchase orders",
    "注文書を作る": "Create purchase order",
    "注文書を確認": "Review purchase order",
    "注文書を見る": "View purchase order",
    "注文書・請書の保存・印刷形式": "Save and print format for orders and acknowledgments",
    "注文書保存・印刷": "Save or print purchase order",
    "注文書入力": "Purchase order details",
    "注文書生成": "Generate purchase order",
    "注文条件と自社印を確認しました": "I have checked the order terms and company seal",
    "注文請書と登録印影": "Order acknowledgment and registered seal",
    "注文請書と登録印影を確認": "Review acknowledgment and registered seal",
    "注文請書生成": "Generate order acknowledgment",
    "消去": "Clear",
    "消費税": "Consumption tax",
    "消費税・福利厚生費・旧単価の使い方":
        "Consumption tax, employee benefits and previous rates",
    "消費税率・福利厚生費率と登録済みの旧単価を設定します。共通手当は給料一覧の「社内共通手当」にまとめています。この保存では手当の名称・金額・単位を変更しません。":
        "Set consumption tax and employee benefit rates and review previous rates. Shared allowances are managed under Company-wide allowances in Payroll. Saving here does not change allowance names, amounts or units.",
    "消費税額の手動変更理由：{value0}": "Reason for consumption tax override: {value0}",
    "消費税額を変更する理由を入力してください。":
        "Enter a reason for changing the consumption tax amount.",
    "消費税額を変更する理由（必須）":
        "Reason for changing the consumption tax amount (required)",
    "消費税額を手動変更する": "Override consumption tax amount",
    "消費税：{value0}": "Consumption tax: {value0}",
    "添付PDF": "Attached PDF",
    "添付を開く": "Open attachment",
    "源泉徴収税額表・年度別の資料": "Withholding tax tables and annual reference documents",
    "準備を停止": "Stop preparation",
    "準備を停止して入力へ": "Stop preparation and return to entry",
    "準備中です。": "Not available yet.",
    "準備中：この会社では料率設定をまだ利用できません。":
        "Not available yet: this company cannot use rate settings.",
    "準備結果を照会": "Check preparation result",
    "無の場合は、この行の支払時期と金額を空欄にします。":
        "If None is selected, leave this row's payment timing and amount blank.",
    "照合済みの表に過去月の単価を設定し、保存した履歴から請求書の下書きを作成します。":
        "Set rates for previous months in the verified table, then create invoice drafts from the saved history.",
    "版 {value0}：{value1}": "Revision {value0}: {value1}",
    "特別教育": "Special safety training",
    "特記事項は実際の合意内容に合わせて編集できます。":
        "Edit special terms to reflect the actual agreement.",
    "状態": "Status",
    "状態: {value0}": "Status: {value0}",
    "状態が変わりました。閉じて開き直してください。":
        "The status has changed. Close this screen and open it again.",
    "状態を照会": "Check status",
    "現在 {count} / 3名": "Currently {count} / 3 people",
    "現在 {value0}/3 名選択": "{value0} of 3 selected",
    "現在、招待機能は利用できません。": "Invitations are currently unavailable.",
    "現在の合意と変更候補を分けて表示します。相手の押印承認が揃うまで現行条件は変わりません。双方承認済みでも適用開始日前なら次回の合意として表示します。押印日時・担当者は保存済み記録だけを表示し、従来の確認操作を押印済みとは扱いません。この画面を見るだけでは送信・押印・承認・金額変更は行いません。右上のメニューから操作前の確認へ進めます。実会社印と最新版が確認できない場合や提供前は準備中のまま操作できません。利用設定がOFFまたは提供前の場合は契約内容を表示しません。":
        "The current agreement and proposed changes are shown separately. Current terms remain in effect until both parties approve with their seals. An approved future agreement is shown separately until its effective date. Seal times and signatories come only from saved records; earlier confirmation actions do not count as sealing. Viewing this screen does not send, seal, approve or change amounts. Use the top-right menu to review an action before proceeding. Actions remain unavailable until the actual company seals and latest revision can be verified and the feature is available. Contract details are hidden when the feature is disabled or unavailable.",
    "現在の復旧用メール": "Current recovery email",
    "現在の日報とサインは履歴に残します。手直し後は報告者と責任者のサインを取り直します。":
        "Keep the current report and signatures in history. After revision, the reporter and supervisor must sign again.",
    "現在の日報とサインを履歴に残し、今回のサインを解除します。実際の勤務区分・適用手当・必要な時間を確認した後、報告者と現場責任者に改めてサインしてもらいます。":
        "Keep the current report and signatures in history and clear the current signatures. Check the actual work category, applicable allowances and required hours, then ask the reporter and site supervisor to sign again.",
    "現在の登録を再読み込み": "Reload current registration",
    "現在住民税": "Current resident tax",
    "現在地を登録": "Save current location",
    "現在設定値": "Current setting",
    "現場 - 新規登録": "New site",
    "現場 / 現場管理": "Sites / Site management",
    "現場/個別を選ぶ": "Select a site or direct conversation",
    "現場: {value0}": "Site: {value0}",
    "現場、個別、会社からの重要な連絡を確認します。":
        "Check important messages from your site, individual contacts and company.",
    "現場、請求先、住所、最寄駅、メンバーを管理します。":
        "Manage sites, billing recipients, addresses, nearest stations and members.",
    "現場での初期値": "Default site settings",
    "現場での初期値を保存しました。": "Site defaults saved.",
    "現場での初期値を確認できませんでした。\n{value0}":
        "Could not verify site defaults.\n{value0}",
    "現場での役割を選ぶ": "Choose your site role",
    "現場と会社をつなぐ業務アプリです。": "A work app connecting sites and companies.",
    "現場の出勤共有方向": "Site attendance sharing direction",
    "現場の基準位置を登録しました": "Site reference location saved",
    "現場の注文・請書機能は準備中です。":
        "Site orders and acknowledgments are not available yet.",
    "現場の注文書": "Site purchase order",
    "現場の登録が完了しました": "Site registered",
    "現場の選択": "Select site",
    "現場を登録": "Register a site",
    "現場を選び、縦カレンダーから登録済みの日報を個別に開きます。":
        "Choose a site and open saved daily reports from the vertical calendar.",
    "現場を開き、上下スクロールで日にちを選ぶ":
        "Open a site and scroll vertically to select a date",
    "現場を離れる時に現場移動を押す": "Tap Leave site when leaving the site",
    "現場チャット": "Site chat",
    "現場データ承認": "Approve site data",
    "現場マップ / 選択地点を複数ピンで地図表示":
        "Site map / Show selected locations as multiple pins",
    "現場・個別の連絡をまとめます。": "Keep site and direct conversations together.",
    "現場・取引会社・下請け会社・駐車場を選ぶか、住所を直接入力できます。":
        "Select a site, client, subcontractor or parking location, or enter an address directly.",
    "現場・日報と人工・残業・手当を確認する":
        "Review sites, daily reports, person-days, overtime and allowances",
    "現場・現場単価の管理": "Sites and site rates",
    "現場位置を登録できませんでした: {value0}": "Could not save site location: {value0}",
    "現場住所": "Site address",
    "現場共有の承認待ち": "Awaiting site sharing approval",
    "現場別の入力単価＋福利15%＋消費税10%。登録経費は含みません。正式下書きの金額プレビューで対象月の条件と経費を確認してください。":
        "Entered site rates plus 15% employee benefits and 10% consumption tax. Registered expenses are excluded. Check the month's terms and expenses in the formal draft preview.",
    "現場別の出勤状況を確認": "Check attendance by site",
    "現場別の支払金額調整": "Adjust payments by site",
    "現場別の金額提案": "Propose amounts by site",
    "現場別・双方確認済みの項目は月次証明書と区別して確認する":
        "Review site-specific items confirmed by both parties separately from monthly certificates",
    "現場別人数を確認": "Check the headcount at each site",
    "現場別単価設定": "Site rates",
    "現場別明細を別紙添付": "Attach site breakdown on a separate sheet",
    "現場到着 / 現場移動": "Arrive at site / Leave site",
    "現場単価を管理": "Manage site rates",
    "現場名、請求先会社、住所、最寄り駅、配置と管理者用の現場単価を管理します。":
        "Manage site names, billing companies, addresses, nearest stations, assignments and site rates used by Administrators.",
    "現場名・取引先・担当者・住所で検索": "Search by site, client, contact or address",
    "現場変更申請を差し戻しますか？": "Return this site change request for correction?",
    "現場変更申請を承認しますか？": "Approve this site change request?",
    "現場契約の通知": "Site contract notices",
    "現場小計 {value0}": "Site subtotal {value0}",
    "現場正式名称": "Official site name",
    "現場管理 / 給与用 / 請求用": "Site management / Payroll / Billing",
    "現場管理のフッターにある現場マップから地図一覧を開きます。":
        "Open the map list using Site map in the Site management footer.",
    "現場管理のフッター等から現場マップを開く":
        "Open Site map from the Site management footer or another available entry",
    "現場計算": "Site calculation",
    "現場訪問の日報を保存して確定しました。": "Site visit report saved and finalized.",
    "現場詳細はスマホ1画面で確認しやすいコンパクトな2列配置です。未登録・空欄の項目は表示しません。登録者は履歴情報として表示しますが編集対象にはしません。現場写真と共有/編集操作も同じ詳細画面内にまとめています。現場一覧では登録済み現場ID・正式名でも検索できます。検索対象はこの一覧に取得済みの現場だけです。":
        "Site details use a compact two-column layout for easier viewing on one phone screen. Empty fields are hidden. The registrant is shown as historical information and cannot be edited here. Site photos and Share/Edit actions are in the same details screen. The site list can also be searched by saved site ID or official name. Search covers only sites already loaded into this list.",
    "現場（LINE表記）": "Site (LINE wording)",
    "理由・メモ（任意）": "Reason or note (optional)",
    "理由（必須）": "Reason (required)",
    "理由：{value0}": "Reason: {value0}",
    "生年月日": "Date of birth",
    "生年月日を未登録に戻す": "Clear date of birth",
    "生年月日（YYYY-MM-DD）": "Date of birth (YYYY-MM-DD)",
    "用途": "Purpose",
    "用途は検討中。既存設定の確認のみ":
        "Purpose under review. Existing settings are view-only.",
    "申請": "Request",
    "申請された取引会社別の訪問根拠・数量・現場単価を確認します。":
        "Review the visit evidence, quantities and site rates submitted for each Client.",
    "申請するを押し、利用月の一覧で保存結果を確認する":
        "Tap Submit claim and check the saved result in the list for the month of use",
    "申請する本人の所属": "Applicant's company",
    "申請する本人の所属を確認する": "Check the company membership used for your claim",
    "申請できる本人の従業員登録がありません。":
        "No employee record is available for you to submit a request.",
    "申請を取り消す": "Cancel request",
    "申請を押し、承認状態を確認する": "Tap Submit and check the approval status",
    "申請元の会社": "Requesting company",
    "申請内容と会社の確認事項を照合する":
        "Compare the application with your company's requirements",
    "申請内容と理由を確認": "Review the requested change and reason",
    "申請写真をすべて確認": "Review all submitted photos",
    "申請前の領収書プレビュー": "Receipt preview before submission",
    "申請前の領収書プレビューで写真を確認する":
        "Check the receipt in the preview before submitting",
    "申請取消": "Cancel request",
    "申請履歴": "Request history",
    "申請履歴はありません": "No request history",
    "申請履歴を確認": "View request history",
    "申請後の承認状態を確認する": "Check the approval status after submission",
    "申請数量": "Requested quantity",
    "申請者：{value0}": "Applicant: {value0}",
    "画像から読み取った内容は候補です。登録前に必ず資格名・氏名・期限等を確認してください。":
        "Extracted image content is only a suggestion. Always check the qualification name, person's name and expiry date before registering.",
    "画像なし": "No image",
    "画像を表示できませんでした": "Could not display image",
    "画像・PDFのプレビューを押して大きく見る": "Tap an image or PDF preview to enlarge it",
    "画像・PDFを切り抜く": "Crop image or PDF",
    "画像化したPNGは追加保存してから、使う印影を選びます。以前の印影・確定帳票は変更しません。":
        "Save the converted PNG as an additional image, then select the seal to use. Existing seals and finalized documents remain unchanged.",
    "画面に案内される本人情報と本人写真を確認し、本登録を申請します。":
        "Review the requested personal information and photo, then submit registration for approval.",
    "画面の入力を保存し直さず、保存済みの手当を読み直します。表示中の未保存入力は置き換わります。":
        "Reload saved allowances without resaving the entries on this screen. Unsaved changes will be replaced.",
    "画面の？をタップして現在の画面の説明を開く": "Tap ? to read help for the current screen",
    "画面を閉じて開き直してください。": "Close and reopen this screen.",
    "画面を開き直してください。": "Close this screen and open it again.",
    "異なる2つのメールアドレスを登録してください。": "Register two different email addresses.",
    "異なる取引会社の数量を合計1人工へ制限しません。退勤記録を確認できない日報は申請候補にしません。日報保存、数量申請、管理者承認、請求書確定は別の状態です。この申請で給与や出勤表の人工は変えません。過去の出退勤や数量は推測しません。":
        "Quantities across different Clients are not capped at a total of one person-day. Reports without a verified clock-out record are excluded. Saving a daily report, submitting quantities, Administrator approval and finalizing an invoice are separate states. This request does not change payroll or attendance person-days. Past clock times and quantities are not inferred.",
    "異常があれば本人へ確認": "Contact the person if something looks incorrect",
    "発注者の代表者名": "Ordering company's representative",
    "発行・講習区分: {value0}": "Issuer or course category: {value0}",
    "発行元": "Issuer",
    "発行元: {value0}": "Issuer: {value0}",
    "発行元・実施機関": "Issuer or administering organization",
    "登録 / 確認・編集": "Register / Review and edit",
    "登録 {value0}人／ポイント {value1}": "Registrations: {value0} / Points: {value1}",
    "登録PNGの使用をOFF": "Stop using registered PNG",
    "登録PNGの角印プレビュー": "Registered square seal preview",
    "登録PNGをプレビュー": "Preview registered PNG",
    "登録から会社名と電話・住所などを入力する":
        "Use Register to enter the company name, phone number, address and other details",
    "登録が完了しました": "Registration complete",
    "登録されたルートはありません": "No registered routes",
    "登録された車両はありません": "No registered vehicles",
    "登録した月額は、次の変更開始月まで継続します。":
        "The registered monthly amount continues until the next effective change month.",
    "登録する": "Register",
    "登録する会社を選び、代表者名だけを保存します。会社名・住所・電話などの保存とは別です。\n新規注文書の発注者代表者名に使用します。保存済み注文書や手入力した帳票は変更しません。\n結果を確認できない場合は再保存せず、設定を再読込してください。":
        "Select a company and save its representative's name separately from the company's name, address and phone details.\nThis name is used for the ordering representative on new purchase orders. Saved orders and manually entered documents remain unchanged.\nIf the result is unclear, reload settings instead of saving again.",
    "登録する方の携帯電話番号": "Registrant's mobile phone number",
    "登録する方の氏名": "Registrant's name",
    "登録できませんでした: {value0}": "Could not register: {value0}",
    "登録で両タブの内容を最終確認して保存する": "Use Register to review both tabs and save",
    "登録で対象社員と項目・金額を入力する": "Use Register to enter the employee, item and amount",
    "登録・編集する権限がありません。": "You do not have permission to register or edit.",
    "登録・編集を直接反映": "Apply registration and edits directly",
    "登録中の電話・FAX・代表者名をこの下書きに反映します。現在の表示内容を置き換えますが、保存するまでは書類へ登録しません。":
        "Copy the registered phone, fax and representative into this draft, replacing the current entries. The document is not updated until you save.",
    "登録会社の情報です。この書類の入力欄では変更しません。":
        "Registered company information. It cannot be changed in this document's entry fields.",
    "登録会社名は変更できません。文面の初期値を必要に応じて編集し、帳票を確認してください。\nこの画面では請求書・支払証明書・金融データを保存しません。\n自社で内容を確認する単体帳票です。相手会社の承認・印影はまだ付いていません。双方の承認済み共有帳票としては利用できません。\n注文書の請負代金・消費税額は実額を手入力してください。日付はYYYY-MM-DDで入力します。\n入力を変えた場合は帳票を作り直してください。画面を離れたり認証が変わった場合は会社詳細から開き直してください。":
        "The registered company name cannot be changed. Edit the default wording as needed and review the document.\nThis screen does not save invoices, payment certificates or financial data.\nThis is a standalone document for your company's review. It does not yet include the other company's approval or seal and cannot be used as a jointly approved shared document.\nEnter the actual contract amount and consumption tax manually. Enter dates as YYYY-MM-DD.\nRegenerate the document after changing entries. If you leave this screen or authentication changes, reopen it from Company details.",
    "登録写真 {value0}枚": "{value0} registered photos",
    "登録写真と追加写真をまとめて保存します。矢印で表・裏・追加写真の順序を変更できます。差し替えボタンでその位置の写真を変更できます。「写真を削除」で選択から外し、「写真を保存」で反映します。閉じるだけでは変更されません。":
        "Save registered and additional photos together. Use the arrows to reorder front, back and additional photos. Replace changes the photo at that position. Remove photo excludes it from the selection; Save photos applies your changes. Closing alone does not save.",
    "登録可能な作業員がいません。": "No workers are available to register.",
    "登録完了": "Registration complete",
    "登録後に使う機能": "Features to use after registration",
    "登録後の合計：{value0}円": "Total after registration: JPY {value0}",
    "登録手続きを開始": "Start registration",
    "登録承認コード": "Registration approval code",
    "登録方法を再読み込み": "Reload registration options",
    "登録日時 {value0}": "Registered at {value0}",
    "登録日時: {value0}": "Registered at: {value0}",
    "登録権限を確認できません。": "Could not verify registration permission.",
    "登録済みの3枠を確認してから利用を開始します。":
        "Check the three registered slots before starting.",
    "登録済みのGoogle、電話番号、メールアドレスから利用していた方法を選びます。":
        "Choose the Google account, phone number or email login method you previously used.",
    "登録済みのGoogleでログイン": "Sign in with your linked Google account",
    "登録済みのGoogleとの連携と、直近5分以内の外部アカウント認証を確認します。Appleの本人確認後も同じSKOアカウントと会社を使います。別アカウントの新規登録は行いません。":
        "Check the linked Google account and external authentication completed within the last five minutes. After Apple verification, you will keep the same SKO account and company. No new account will be created.",
    "登録済みの友達を探して、公開情報を確認し個別トークを開きます。":
        "Find saved friends, review their public information and open direct conversations.",
    "登録済みの口座情報は保持しています。この画面から変更・削除は行いません。":
        "Your registered bank details are retained. This screen does not change or delete them.",
    "登録済みの名称・単価は翌月以降も継続します。毎月の再登録は不要です。変更は今月の設定で行います。":
        "Registered names and rates continue into subsequent months; you do not need to register them each month. Make changes in this month's settings.",
    "登録済みの対象を選ぶ": "Select a registered item",
    "登録済みの書類を選ぶと、同じ写真・有効期限を使えます。両方で必要な書類は共用します。":
        "Select a registered document to reuse its photos and expiry date. Documents needed in both places are shared.",
    "登録済みの消費税率・福利厚生費率・残業・早出・夜勤・休日":
        "Registered consumption tax and benefit rates, overtime, early starts, night work and holidays",
    "登録済みの現場単価・手当・福利厚生費・会社の税率で計算しました。":
        "Calculated using registered site rates, allowances, employee benefits and company tax settings.",
    "登録済みの確認値": "Saved verification values",
    "登録済みの設定は自動削除していません。変更する場合は選択を外してください。":
        "Saved settings have not been deleted automatically. Deselect any settings you want to change.",
    "登録済みの資格がありません。\n先に「資格管理」で資格を登録してください。":
        "No qualifications registered.\nRegister a qualification in Qualification management first.",
    "登録済みの資格はありません": "No qualifications registered",
    "登録済みの資格写真をすべて削除する申請です。":
        "Request removal of all registered qualification photos.",
    "登録済みの適用月": "Registered effective month",
    "登録済みの銀行口座情報は保持しています。":
        "The registered bank account information is retained.",
    "登録済みアカウントでログイン": "Log in with an existing account",
    "登録済みユーザーから1～3名を選択します。1名の設定でも承認を完了できます。選択順が印影の表示順になります。":
        "Select one to three registered users. A single approver can complete approval. Selection order determines seal display order.",
    "登録済みルートの予定順です。": "Planned order of the registered route.",
    "登録済み写真 {value0}": "Registered photos {value0}",
    "登録済み協力会社": "Registered partner companies",
    "登録済み協力会社は出勤なしの空欄プレビューも開けます。月次のプレビューだけでは出勤・支払記録を作りません。一方、双方が最新版を確認した現場別合意は、未作成なら開いた時に合意帳票を初めて確定保存します。保存済みの金額と会社情報は保持し、月次合計へ加算しません。":
        "Registered Subcontractors can open a blank preview even with no attendance. A monthly preview does not create attendance or payment records. A site-specific agreement whose latest version is confirmed by both parties is finalized and saved on first opening if not already created. Saved amounts and company details are retained and are not added to monthly totals.",
    "登録済み地点から選択": "Choose a registered location",
    "登録済み手当の確認・編集・廃止": "Review, edit or discontinue allowances",
    "登録済み手当を確認": "Review saved allowances",
    "登録済み書類の変更には承認が必要です。新しい写真の追加は準備中です。":
        "Changes to registered documents require approval. Adding new photos is not available yet.",
    "登録済み資料はありません": "No registered documents",
    "登録済み項目管理": "Manage registered items",
    "登録版：{value0}": "Saved revision: {value0}",
    "登録状態を再確認": "Check registration status again",
    "登録画面を開けません。社員情報を再確認してください。":
        "The registration screen could not be opened. Check the employee details again.",
    "登録経費 {value0}": "Registered expenses {value0}",
    "登録経費の更新を確認": "Check expense update",
    "登録結果の確認が必要です。再読み込みで確認してください。重複登録を防ぐため追加登録は停止しています。":
        "Registration needs verification. Reload to check. Additional registration is paused to prevent duplicates.",
    "登録者 {value0}": "Registered by {value0}",
    "登録者：{value0}": "Registered by: {value0}",
    "登録解除": "Remove registration",
    "登録解除できませんでした: {value0}": "Could not remove registration: {value0}",
    "白い背景を透明にする": "Make white background transparent",
    "白背景の調整（薄い印影を確認しながら調整してください）":
        "Adjust white background removal (check faint parts of the seal)",
    "監視未開始：収集または再認証の準備が完了していません。安全確認済み・記録なしという意味ではありません。":
        "Monitoring has not started: collection or reauthentication is not ready. This does not mean the system has verified safety or found no records.",
    "相手に申請する": "Send request to the other party",
    "相手の承認・適用日までは現行条件を変更しません。":
        "Current terms remain unchanged until the other party approves and the effective date arrives.",
    "相手の登録額は変更しません。双方が同じ最新版を確認すると合意済みになります。残業等の割増は計算しません。消費税は課税対象・税率・端数処理から計算します。手動変更には理由を入力し、相手にもその内容を確認してもらいます。":
        "The other party's registered amount stays unchanged. The agreement is complete when both parties confirm the same latest revision. Overtime premiums are not calculated. Consumption tax follows taxable items, rates and rounding rules. Manual changes require a reason, which the other party must also review.",
    "破棄して再読み込み": "Discard and reload",
    "確定した負担先・精算方法と履歴を確認する":
        "Check the confirmed cost bearer, settlement method and history",
    "確定して保存を押して選択結果を確認する": "Tap Confirm and save, then check your selections",
    "確定して保存を押す": "Tap Confirm and save",
    "確定して送信": "Confirm and send",
    "確定する": "Finalize",
    "確定シフト（予定）": "Confirmed shift schedule",
    "確定後の修正は、会社で設定された承認担当者への修正申請が必要です。":
        "Changes to a finalized report require a change request to the approver designated by your company.",
    "確定後も元の資格証画像・読み取り結果は別データとして扱い、資格マスター名を勝手に上書きしません。":
        "After confirmation, the original certificate image and extracted data remain separate. The qualification master name is not overwritten automatically.",
    "確定済みの帳票は変更できません。": "Finalized documents cannot be changed.",
    "確定済み日報の修正": "Revise finalized daily report",
    "確認が必要な資格候補はありません": "No qualification suggestions need review",
    "確認して登録": "Review and register",
    "確認して確定": "Review and finalize",
    "確認して経費を更新": "Review and update expenses",
    "確認して適用": "Review and apply",
    "確認しました": "I have reviewed this",
    "確認する日報": "Daily report to review",
    "確認のためもう一度": "Enter again to confirm",
    "確認を登録できませんでした: {value0}": "Could not save verification: {value0}",
    "確認メモ": "Review note",
    "確認メモを入力し、承認または却下の最終確認を行う":
        "Enter a review note and confirm approval or rejection",
    "確認・承認と印影": "Review, approval and seals",
    "確認中の変更を再確認": "Recheck pending changes",
    "確認中の申請\n{value0}　{value1}円\n{value2}":
        "Request under review\n{value0}  JPY {value1}\n{value2}",
    "確認値はまだ登録されていません": "No verification values have been saved",
    "確認値を再読み込み": "Reload verification values",
    "確認内容": "Review details",
    "確認履歴はまだありません。": "No verification history yet.",
    "確認待ちの保存があります。新しい保存は送信できません。":
        "A save is awaiting confirmation. You cannot send another save yet.",
    "確認待ちの押印内容": "Seal details awaiting confirmation",
    "確認待ちの注文": "Order awaiting confirmation",
    "確認待ちの準備記録はありません。": "No preparation records awaiting verification.",
    "確認日時 {value0}": "Verified at {value0}",
    "確認日時：{value0}/{value1}/{value2} {value3}:{value4}":
        "Verified at: {value0}/{value1}/{value2} {value3}:{value4}",
    "確認日（YYYY-MM-DD）": "Review date (YYYY-MM-DD)",
    "確認済み {value0} / {value1}名": "Verified: {value0} of {value1} people",
    "確認済みにする": "Mark as reviewed",
    "確認済みの候補はありません。": "No verified candidates.",
    "確認済みの連絡先から招待する本人にリンクを渡してください。有効期限は24時間です。":
        "Give the invitation link to the intended person through a verified contact method. It expires after 24 hours.",
    "確認済みメールと、SKOに保存した第一パスワードでログインします。電話番号の登録は不要です。":
        "Sign in with your verified email and SKO sign-in password. No phone number registration is required.",
    "確認済み内容の原本を保存": "Save original verified content",
    "確認済み集計": "Verified totals",
    "確認状態を保存できませんでした。もう一度お試しください。":
        "The review status could not be saved. Try again.",
    "確認用の本文と印影を表示できません。承認は送信していません。":
        "Cannot display the content and seal for review. Approval has not been sent.",
    "確認結果を保存": "Save review result",
    "社会保険手続き用・プロフィールの登録内容を表示":
        "Show profile details for social insurance procedures",
    "社会保険等で扶養対象として扱う場合にON":
        "Enable if this person qualifies as a dependent for social insurance",
    "社内": "Internal",
    "社内共通手当": "Company allowances",
    "社内共通手当は登録済み一覧から選択します。自由入力の手当とは別に保存されます。変更前の内容とサインは履歴に保存され、変更後は再サインが必要です。":
        "Choose company-wide allowances from the registered list. These are saved separately from manually entered allowances. Previous details and signatures are kept in history; changes require new signatures.",
    "社内手続き": "Internal procedures",
    "社員 / 編集 / 社員個人情報の変更承認":
        "Employees / Edit / Approve personal information changes",
    "社員が登録されていません": "No employees registered",
    "社員の基本情報・家族情報と、登録済み個人情報の変更申請を確認します。":
        "Review employee basic and family information and requests to change registered personal information.",
    "社員の銀行口座を初回登録": "Register an employee’s bank account",
    "社員の顔写真": "Employee portrait",
    "社員を1名選んでA4横向きでプレビュー": "Select an employee for an A4 landscape preview",
    "社員を選び、本人側と同じカード・プレビューで必要書類と資格を確認します。":
        "Select an employee and review documents and qualifications using the same cards and previews available to that employee.",
    "社員データ・従業員資格・必要書類を一つの入口から管理します。":
        "Manage employee data, qualifications and required documents from one entry point.",
    "社員・協力会社 - 新規登録": "New employee or partner company",
    "社員一覧の対象カードで、名前と「詳細を見る」のボタンを押す":
        "On the employee card, press the button with the name and View details.",
    "社員一覧には表示しません。社会保険等の手続き用の個別情報です。":
        "Not shown in the employee list. These individual details are used for social insurance and related procedures.",
    "社員一覧には表示しません。社会保険等の本人手続きで使う個別情報です。":
        "Not shown in the employee list. These personal details are used for the person's social insurance procedures.",
    "社員一覧を{value0}": "{value0} employee list",
    "社員個人情報 承認者設定": "Employee personal information approvers",
    "社員個人情報の変更を承認する人を1〜3名登録します。登録人数がその申請に必要な承認人数になります。申請者本人は自分の申請を承認できません。":
        "Register one to three approvers for employee personal information changes. Every registered approver must approve each request. Applicants cannot approve their own requests.",
    "社員個人情報の承認者を{value0}名で保存しました":
        "Saved {value0} employee information approvers",
    "社員個人情報の承認者設定": "Employee information approver settings",
    "社員個人情報を保存しますか？": "Save employee personal information?",
    "社員個人情報を保存できませんでした: {value0}":
        "Could not save employee personal information: {value0}",
    "社員個人情報を編集": "Edit employee personal information",
    "社員情報の権限を再確認できません。開き直してください。":
        "Could not recheck employee information permissions. Reopen this screen.",
    "社員情報を確認できません": "Could not verify employee information",
    "社員情報を表示できません。画面を閉じて再確認してください。":
        "Could not display employee information. Close and reopen to check.",
    "社員番号": "Employee number",
    "社員番号・所属・入社日は社員データに登録された情報です。変更は社員データから行います。":
        "Employee number, company and joining date come from Employee data. Make changes there.",
    "社員番号・所属・職種・入社日と本人登録情報を確認する":
        "Check the employee number, department, job type, joining date and registered personal information",
    "社員資格書類 / 確認・編集": "Employee qualifications and documents / Review and edit",
    "社員資格書類から対象社員を選ぶ":
        "Select an employee in Employee qualifications and documents",
    "社員資格書類の「必要書類」から、従業員データ編集または必要書類設定を選びます。":
        "From Required documents in Employee qualifications and documents, choose Edit employee data or Required document settings.",
    "福利厚生費": "Employee benefits",
    "福利厚生費率と消費税率を確認する": "Check the welfare expense and consumption tax rates",
    "福利厚生：{value0}円": "Employee benefits: JPY {value0}",
    "税・保険料の修正を保存": "Save tax and insurance corrections",
    "税・保険料を再読み込み": "Reload taxes and insurance",
    "税・保険料を登録": "Register taxes and insurance",
    "税率・法定福利費率を確認してください": "Check tax and statutory employee benefit rates",
    "税率設定": "Tax rates",
    "税率設定の使い方": "How to use tax rate settings",
    "税率設定を確認": "Review tax rate settings",
    "税理士・会計士が内容を確認するため、いつ・どこで・何のために・何を購入／利用したかを具体的に記入してください。説明が不足すると、再度確認をお願いする場合があります。\n例：○○現場で使用する養生テープ3巻を、○○店で購入。":
        "Provide specific details of when, where, why and what you purchased or used so your tax accountant or accountant can review the expense. Missing details may require follow-up.\nExample: bought three rolls of protective tape at [store] for use at [site].",
    "税計算の条件を確認してください。\n{value0}": "Check tax calculation conditions.\n{value0}",
    "税込 {value0}／消費税 {value1}円／税率 {value2}%／課税対象 {value3}円／端数 {value4}":
        "Tax-inclusive {value0} / Consumption tax JPY {value1} / Rate {value2}% / Taxable amount JPY {value3} / Rounding {value4}",
    "税込合計 {value0}円": "Tax-inclusive total: JPY {value0}",
    "税額表の使い方": "How to use tax tables",
    "税：{value0}円": "Tax: JPY {value0}",
    "種類": "Type",
    "空欄は保険料0円を意味しません。保存済みの金額は保持しています。":
        "A blank field does not mean the premium is JPY 0. Saved amounts are retained.",
    "空欄は未設定。0%も明示入力してください。":
        "Blank means not set. Enter 0% explicitly if needed.",
    "端数切り上げ": "Round up",
    "端数切り捨て": "Round down",
    "端末で本人確認して開始": "Verify on this device to start",
    "端末に保存": "Save to device",
    "端末に合わせた開き方は案内ページをご確認ください。\n初めて使う方には、登録電話番号と初回ログインパスワードをお渡しください。":
        "See the guide page for device-specific opening instructions.\nGive first-time users their registered phone number and initial sign-in password.",
    "端末の通知許可を確認し、SKOのOS通知設定を開きます。アプリの通知音設定とは別です。":
        "Check device notification permission and open the system notification settings for SKO. Notification sounds are configured separately in the app.",
    "端末を{value0}しますか？": "{value0} this device?",
    "端末側の生体認証を重要情報のロック解除に利用します。":
        "Use this device's biometric authentication to unlock sensitive information.",
    "端末登録を解除しました": "Device registration removed",
    "第2パスワード": "Second password",
    "第2パスワードで開く": "Unlock with second password",
    "第2パスワードを入力してください。": "Enter your second password.",
    "第2パスワードを再設定": "Reset second password",
    "第2パスワードを登録": "Set second password",
    "第2パスワードを確認してください。": "Check your second password.",
    "第2パスワードを設定": "Set second password",
    "第2パスワード（確認）": "Confirm second password",
    "第2認証が必要です": "Additional verification required",
    "第2認証を行う": "Complete second authentication",
    "第2認証後、現場管理画面へ移動します。給与用/請求用それぞれで日給/時給、自動計算式、直接入力を設定できます。":
        "After second authentication, open Site management. Payroll and billing each support daily or hourly rates, automatic formulas and directly entered amounts.",
    "第2認証後に対象の現場を選ぶ": "After second authentication, select the site",
    "第{value0}版　{value1}円": "Revision {value0}  JPY {value1}",
    "第{value0}版の内訳": "Revision {value0} breakdown",
    "第{value0}版・{value1}": "Revision {value0} / {value1}",
    "第一パスワード": "Sign-in password",
    "第一パスワードで本人確認": "Verify with sign-in password",
    "第一パスワードの確認コードを送信": "Send sign-in password verification code",
    "第一パスワードを設定・変更": "Set or change sign-in password",
    "第二パスワード": "Second password",
    "第二パスワードを設定しました。": "Second password set.",
    "等級表の適用開始：{value0}": "Grade table effective from: {value0}",
    "管理倉庫（注文書・請書）": "Document archive (orders and acknowledgments)",
    "管理機能は付与権限だけ表示": "Only assigned management functions are shown",
    "管理機能は管理者メニューから開く": "Open management functions from the Administrator menu",
    "管理現場にも金額設定がある場合は、保存後にどちらを計算へ使うか選択画面を表示します。":
        "If the managed site also has amount settings, you will be asked which settings to use after saving.",
    "管理現場の設定を使う": "Use managed site settings",
    "管理用出勤画面を開く": "Open the attendance management screen",
    "管理番号: {value0}": "Reference number: {value0}",
    "管理者が、サブ管理者以上から1〜3名を設定します。日報修正などの承認通知は設定された担当者へ届きます。1名設定にも対応するため、個人事業主・一人親方でも利用できます。":
        "An Administrator selects one to three Administrators or Sub-administrators. Approval notifications, including daily report corrections, are sent to them. A single approver is supported for sole traders and independent contractors.",
    "管理者が実績を確認・手直しする理由（必須）":
        "Reason for the administrator's review or correction (required)",
    "管理者が本人に代わって確認する理由": "Reason for verifying on the employee's behalf",
    "管理者による初回登録は導入準備中です。":
        "Initial registration by an Administrator is being prepared.",
    "管理者のみ変更できます。": "Only administrators can change this.",
    "管理者の初回設定": "Initial Administrator setup",
    "管理者の初回設定はこの順番で進めます。現場登録や単価設定は初回必須ではなく、SKO開始後に通常メニューから設定できます。":
        "Complete administrator setup in this order. Site registration and rate settings are optional during initial setup and can be completed later from the regular menu.",
    "管理者の勤怠管理で確認": "Check in administrator attendance management",
    "管理者の役割": "The Administrator role",
    "管理者の給与調整で、社員・項目・金額・対象日と履歴を確認します。":
        "In Administrator payroll adjustments, check the employee, item, amount, effective date and history.",
    "管理者は「その他①」「その他②」を長押ししてリンクを設定する":
        "Administrators can press and hold Other 1 or Other 2 to configure a link",
    "管理者は現場単価も設定します。": "Administrators also set site rates.",
    "管理者は請求書を開く時に第2パスワードまたはFace IDで本人確認します。":
        "Administrators verify their identity with the second password or Face ID when opening invoices.",
    "管理者・サブ管理者・閲覧者など、自社の選択候補から通知先を指定します。一般の会社管理権限は付与しません。外部メール送信の設定ではありません。通知停止中は登録できません。":
        "Select notification recipients from eligible administrators, sub-administrators and viewers in your company. This does not grant general company administration permissions or configure external email sending. Recipients cannot be registered while notifications are paused.",
    "管理者・サブ管理者用の直接管理です。承認待ちを通さず、勤怠・有給・日報へ即時反映します。":
        "Direct management for administrators and sub-administrators. Changes apply immediately to attendance, paid leave and daily reports without waiting for approval.",
    "管理者・給与閲覧権限のある方／5月1日・25日":
        "Administrators and users with payroll viewing permission / May 1 and 25",
    "管理者・閲覧者・サブ管理者": "Administrator / Viewer / Sub-administrator",
    "管理者・閲覧者（閲覧のみ）": "Administrator / Viewer (view only)",
    "管理者初期設定": "Administrator setup",
    "管理者用現場データの給与用・請求用設定を区別して確認します。":
        "Distinguish payroll and billing settings in Administrator site data.",
    "管理者用現場データを保存しました": "Administrator site data saved",
    "管理者（初回登録）": "Administrator (initial registration)",
    "管理訂正は現在利用できません。原本は変更していません。":
        "Administrative corrections are unavailable. The original has not been changed.",
    "精算対象月（申請月）": "Settlement month (request month)",
    "精算対象月（申請月）：{value0}年{value1}月":
        "Settlement month (request month): {value0}-{value1}",
    "精算方法": "Settlement method",
    "精算方法：{value0}": "Settlement method: {value0}",
    "紹介ランキング（ポイント利用方法・付与数は未設定）":
        "Referral ranking (point use and award amounts are not configured)",
    "紹介元確定・登録完了通知・ポイント付与は未接続です。使い方は開いた画面の？から確認できます。":
        "Referral confirmation, registration notifications and point awards are not connected yet. Use the ? button on the opened screen for instructions.",
    "紹介設定・全体履歴": "Referral settings and full history",
    "終了 {value0}": "End {value0}",
    "終了年月": "End month",
    "終了日 (YYYY/MM/DD)": "End date (YYYY/MM/DD)",
    "終了日: {value0}": "End date: {value0}",
    "経費": "Expenses",
    "経費の履歴": "Expense history",
    "経費の承認・振り分けのヘルプ": "Expense approval and assignment help",
    "経費の承認担当": "Expense approvers",
    "経費の申請が完了しました": "Expense request submitted",
    "経費ページだけの担当です。1〜3名を選択してください。":
        "These approvers apply only to Expenses. Select one to three people.",
    "経費入口の白いカードにある「開く」から、本人の申請履歴または全員の申請・振り分けへ進みます。白いカードで領収書・申請内容と確定した振り分けを確認します。精算方法の未設定と、前回の精算設定は区別して表示します。途中の選択だけでは確定しません。却下時は理由をメモに記載できます。領収書はカメラを開くだけで完了ではなく、添付と保存後の表示まで確認します。修正は内容修正から行います。":
        "Tap Open on the white Expense claims card to view your claim history or all claims and allocations. Review receipts, claim details and confirmed allocations on the white cards. An unset settlement method is distinguished from a previous setting. Intermediate selections do not finalize the claim. A rejection may include a reason. Opening the camera alone does not attach a receipt: check the attachment and its appearance after saving. Use Revise details to make changes.",
    "経費明細の表示先：支払証明書": "Expense details destination: payment certificate",
    "経費明細の表示先：請求書": "Expense details destination: invoice",
    "経費申請": "Expense claims",
    "経費申請 / 申請する": "Expense claims / Submit claim",
    "経費申請を削除": "Delete expense request",
    "経費申請を編集": "Edit expense request",
    "経費申請一覧": "Expense requests",
    "結果不明の注文は自動で再送しません。状態を照会するか、未署名の準備を停止できます。":
        "Orders with an unknown result are not resent automatically. Check their status or stop unsigned preparation.",
    "結果不明の準備も照合し、未署名なら今後の準備を停止します。送信済みの注文は取り消しません。":
        "Check preparation with an unknown result too, and stop further preparation if it is unsigned. Orders already sent are not canceled.",
    "結果確認が必要な書類訂正はありません。": "No document corrections need result verification.",
    "結果確認待ちの操作があります": "An action is awaiting result confirmation",
    "給与の税計算を保存": "Save payroll tax calculation",
    "給与の締め日・給料日・確認者を会社共通で確認する":
        "Check the company-wide payroll closing date, pay date and reviewers",
    "給与への適用月": "Payroll effective month",
    "給与を確定": "Finalize payroll",
    "給与下書きを再計算": "Recalculate payroll draft",
    "給与対象を確認できませんでした。": "Could not verify the payroll target.",
    "給与対象年月 {value0}": "Payroll month {value0}",
    "給与対象月 {value0}・支給総額 {value1}円":
        "Payroll month {value0} / Gross pay JPY {value1}",
    "給与明細と第2パスワード": "Payslips and the second password",
    "給与明細に添付": "Attach to payslip",
    "給与明細への反映対象日": "Dates included in payslip",
    "給与明細への反映対象日と任意の備考を確認する":
        "Check the effective date for payslips and optional notes",
    "給与明細を押す": "Tap Payslips",
    "給与明細を確定して保存しました": "Payslip finalized and saved",
    "給与明細を確定すると、この契約書が2ページ目に付きます。":
        "When you finalize the payslip, this agreement is attached as page 2.",
    "給与明細・出勤表・資格証画像": "Payslips, attendance sheets and qualification images",
    "給与確定の使い方": "How to finalize payroll",
    "給与精算・現金精算・支払済み（対象外）から選択します。費用の負担先と精算方法は別に設定します。":
        "Choose payroll reimbursement, cash reimbursement or already paid (excluded). Set who bears the expense separately from its settlement method.",
    "給与計算用と請求書用の設定欄を区別する":
        "Distinguish the payroll fields from the invoice fields",
    "給与調整 / 登録": "Payroll adjustments / Register",
    "給与調整の対象日は、その日を含む給与期間への反映に使います。管理・編集権限がある場合だけ登録・修正・取消を行います。ページの表示名を変えることと、実際の金額の変更は別です。確定済み給与への反映は既存の制約に従います。":
        "An adjustment's effective date determines the payroll period it affects. Registration, correction and cancellation require management or editing permission. Changing a display label is separate from changing an actual amount. Existing restrictions apply to finalized payroll.",
    "給与調整の登録はまだありません": "No payroll adjustments registered yet",
    "給与調整を修正": "Revise payroll adjustment",
    "給与調整を出力できませんでした。": "Could not export payroll adjustment.",
    "給料一覧 / 個別給与設定": "Payroll list / Individual payroll settings",
    "給料一覧の個別給与設定から対象社員を選ぶ":
        "Select an employee through Individual payroll settings in the payroll list",
    "給料明細の基本給として毎月固定で反映します。":
        "Applied each month as fixed basic pay on the payslip.",
    "給料明細・PDFには、その明細に保存された計算基準額・本人負担料率・控除額で実際の計算式を表示します。通知書などの手入力額・手動修正額は自動計算と区別します。":
        "Payslips and PDFs show the actual formula using the calculation base, employee contribution rate and deduction saved in that payslip. Amounts entered from notices or manually corrected are distinguished from automatic calculations.",
    "統合後の対象日：{value0}": "Dates after merge: {value0}",
    "継続中の手当": "Continuing allowances",
    "続柄（夫・妻・子・扶養家族など）": "Relationship (spouse, child, dependent, etc.)",
    "総支給額・残業代・控除額・差引額は変わりません。":
        "Gross pay, overtime pay, deductions and net pay remain unchanged.",
    "締め日は末日、給料日は支払月と日付を会社共通で設定します。確認者を1〜3名選びます。個別の給与単価は個別給与設定で管理します。会社提出書類は「写真を管理」で表面・裏面・追加写真を選び、個別プレビューと順序を確認してまとめて保存します。保存後も登録写真を再表示し、追加・差し替えができます。「プレビュー」で保存済み・保存前の写真を拡大して確認できます。「写真を削除」で選択から外し、「写真を保存」で反映します。「閉じる」では変更を保存しません。書類全体は「一覧から削除」で確認後に一覧から外します。履歴・送信済み書類と元のファイルは保持します。保存結果が不明な場合は再読み込みして確認してください。会社角印のON／OFFは会社共通で、請求書・給与明細・支払証明書に反映します。OFFでも確認印・承認印と承認履歴は残ります。会社角印の書体選択は試験用です。会社設定でPDFを確認して保存します。帳票保存の連携が利用可能になった後、新しく保存する帳票に書体を固定します。過去の帳票は変更しません。未対応文字や小さすぎる隷書は保存できません。5種類の完成版ではありません。":
        "The closing date is month-end. Set the pay month and day company-wide, and choose one to three reviewers. Individual pay rates are managed in Individual payroll settings. For company submission documents, use Manage photos to select front, back and additional photos, check previews and order, then save together. Saved photos can be shown again, added to or replaced. Preview enlarges both saved and unsaved photos. Remove photo removes a selection; Save photos applies it. Close does not save changes. Remove from list removes a whole document after confirmation while retaining history, sent documents and original files. If the save result is unclear, reload and check. The company seal switch is company-wide and applies to invoices, payslips and payment certificates. Disabling it preserves review seals, approval seals and approval history. Company seal font selection is experimental. Check the PDF in Company settings before saving. Once document-save integration is available, the font is fixed for newly saved documents. Past documents are unchanged. Unsupported characters and excessively small clerical-script seals cannot be saved. The five font styles are not a finished feature.",
    "編集OK": "Can edit",
    "編集をやめる": "Stop editing",
    "編集を再開": "Resume editing",
    "編集を再開しました。報告者、責任者の順にサインを登録してください。":
        "Editing resumed. Obtain the reporter's signature, then the supervisor's.",
    "編集完了を確認できませんでした。サインを保持しています: {value0}":
        "Could not confirm editing is complete. Signatures are retained: {value0}",
    "編集権限がある場合は編集し、登録済み情報の変更申請を行う":
        "With editing permission, edit the information and submit a change request",
    "編集権限がある場合は追加で現在のタブへ項目を追加する":
        "With editing permission, use Add to add an item to the current tab",
    "編集権限を確認できません。": "Could not verify editing permission.",
    "編集開始を確認できません": "Could not confirm editing has started",
    "縮小": "Zoom out",
    "繰り返し使う語句を選んで、現場・氏名・手当などに振り分けます。原文と出典は保持します。既存の手修正・確定データを自動で上書きしません。現場・氏名の登録名は次回の新規読取へ反映します。手当・勤務区分・残業・早出・対象外も語句単位で読み取ります。時間がない残業・早出は仮1時間とし、月別表でその数値だけ直せます。":
        "Select recurring phrases and assign them to sites, names, allowances and other fields. Source text and provenance are retained. Existing manual corrections and finalized data are not overwritten automatically. Registered site and person names apply to future imports. Allowances, work categories, overtime, early starts and exclusions are also extracted by phrase. Overtime or early starts without hours are provisionally set to one hour; edit that value in the monthly table.",
    "翌年": "Next year",
    "脱退": "Leave",
    "自分が作成した対象日の、署名まで完了した訪問日報が見つかりません。日報の登録・サインを確認してください。":
        "No signed visit report created by you was found for the selected date. Check that the report and signatures are complete.",
    "自分が作成した対象日の完了訪問日報：{value0}件／申請候補：{value1}件":
        "Completed visit reports you created for the selected date: {value0} / Request candidates: {value1}",
    "自分のこの端末の一覧から外します。相手の一覧・友達関係・メッセージは削除しません。友達から再開できます。":
        "Remove from this device's list only. The other person's list, friendship and messages remain. You can resume from Friends.",
    "自分の出退勤は一般ユーザーと同じ":
        "Clock in and out for yourself just like a Standard user",
    "自分の勤務日、現場、出退勤時刻、残業、早出、夜間、手当を確認します。":
        "Check your working dates, sites, clock-in and clock-out times, overtime, early starts, night work and allowances.",
    "自分の勤怠とは別に、権限のある管理画面から会社全体の出勤状況と日報承認を確認します。":
        "Use authorized management screens to review company attendance and daily report approvals separately from your own attendance.",
    "自分の壁紙・透明度と、ホームの表示・並び順を調整します。":
        "Adjust your wallpaper, transparency and Home visibility and order.",
    "自分の完了訪問日報を取引会社ごとに確認し、請求する人工を申請します。":
        "Review your completed visit reports by Client and request the person-days to be billed.",
    "自分の書類を登録": "Register my documents",
    "自分の書類を登録しました": "Your document has been registered",
    "自分の登録済み書類・書類登録": "My registered documents and document registration",
    "自分の経費申請、または全員の経費一覧へ移動します。":
        "Open your own expense claims or the list of everyone's claims.",
    "自分の表示言語・通知音・画面のヘルプを、利用できる設定から調整します。":
        "Use the available settings to adjust your language, notification sounds and on-screen help.",
    "自分の資格を登録": "Register my qualifications",
    "自分の資格一覧・資格登録": "My qualifications and qualification registration",
    "自分自身の出勤・退勤・日報を使いながら、会社全体の現場・社員・請求・権限を管理します。":
        "Manage sites, employees, billing and permissions across the company while also using your own clock-in, clock-out and daily reports.",
    "自動 ¥{value0}　式: {value1}（0なら自動 / 1円以上なら直接入力優先）":
        "Automatic JPY {value0}  Formula: {value1} (0 uses automatic calculation; an entered amount of JPY 1 or more takes priority)",
    "自動生成の切替と注文請書の工事初期文は、設定機能の更新後に利用できます。":
        "Automatic generation settings and the default construction text for order acknowledgments will be available after the settings update.",
    "自動生成の由来が確認できる未確認行だけを提案します。旧行・確認済み・手修正・除外行は保護し、月別表の個別編集を使います。変更前後を見て、必要な項目だけ「この項目を採用」を押し、最後に「採用した項目だけ保存」を押します。保留の候補は登録済みの一意な対象を選び直せます。同名対象を解消できない場合は個別編集してください。数量・原文・他の仮状態は変更せず、確認済みや正式請求には自動で進みません。":
        "Suggestions apply only to unverified rows with a confirmed automatic source. Previous, verified, manually edited and excluded rows are protected; edit them individually in the monthly table. Review before and after values, select Use this item for the changes you want, then Save selected items only. For held candidates, reselect a unique registered target. If duplicate names cannot be resolved, edit individually. Quantities, source text and other draft states remain unchanged. Nothing is automatically verified or converted into a formal invoice.",
    "自動計算では給与の支給年に対応する国税庁月額表を使います。日払い・賞与は対象外です。":
        "Automatic calculation uses the National Tax Agency monthly table for the payment year. Daily pay and bonuses are excluded.",
    "自動計算に戻す": "Return to automatic calculation",
    "自動計算に戻す場合も理由を記録します。":
        "A reason is recorded when returning to automatic calculation too.",
    "自動計算へ切り替える税・保険料を自由控除にも登録している場合は、二重控除にならないよう確認してください。":
        "If the taxes or premiums you are switching to automatic calculation also appear in custom deductions, check for duplicate deductions.",
    "自動計算・月額表乙欄": "Automatic calculation / monthly table column B (otsu)",
    "自動計算・月額表甲欄": "Automatic calculation / monthly table column A (kō)",
    "自動計算専用": "Automatic calculation only",
    "自宅 / 最寄り駅 / 電車乗換 / バス停 / 会社 / 雨雲 / その他① / その他②":
        "Home / Nearest station / Train transfers / Bus stops / Company / Rain radar / Other 1 / Other 2",
    "自由入力の手当": "Manually entered allowance",
    "自由入力の手当{value0}": "Manually entered allowance {value0}",
    "自由入力の手当なし": "No manually entered allowances",
    "自社　{value0}": "Your company  {value0}",
    "自社から見た関係　{value0}":
        "Relationship from your company's perspective  {value0}",
    "自社・取引会社で共用": "Shared by your company and client",
    "自社登録角印のプレビュー・相手の承認印ではありません":
        "Preview of your company's registered seal, not the other party's approval seal",
    "薄い赤の線を残す": "Keep faint red lines",
    "表で人工・残業・手当と過去の単価を確認・修正する":
        "Review and correct person-days, overtime, allowances and historical rates in the table",
    "表示された取引先・金額・登録経費を確認しました":
        "I have checked the client, amount and registered expenses shown",
    "表示したページだけを画像化します。最大20ページ目まで。":
        "Convert only the displayed page to an image, up to page 20.",
    "表示した未設定項目だけを順に保存します。保存済みの料率は保持します。初期値は利用者指定で、最新の公式料率として扱いません。":
        "Save only the displayed unset items in order. Existing rates are retained. Initial values are user-specified and are not treated as the latest official rates.",
    "表示しない": "Hidden",
    "表示できませんでした": "Could not display",
    "表示できる全員": "Everyone you can view",
    "表示できる変更申請はありません。": "No change requests are available to view.",
    "表示できる現場・会社・自宅・打刻位置を選択して地図で確認します。":
        "Select accessible sites, companies, home addresses and clock-entry locations to view on a map.",
    "表示は未確認の入力候補です。0の項目も含めて内容を確認し、確認ボタンで保存してください。":
        "These are unverified suggested entries. Review all values, including zeros, then use Confirm to save.",
    "表示を停止しました。会社詳細から開き直してください。":
        "Display stopped. Reopen from Company details.",
    "表示を取り消す": "Cancel display",
    "表示を閉じています。会社・ログイン状態を確認してください。":
        "Display is closed. Check the company and sign-in status.",
    "表示を閉じました": "Display closed",
    "表示・並び順はホーム表示設定で変更する":
        "Change visibility and order in Home display settings",
    "表示・保存の案内": "Viewing and saving instructions",
    "表示内容と印影を確認しました": "I have checked the content and seal shown",
    "表示単位": "Display unit",
    "表示名": "Display name",
    "表示名・車両番号・走行距離を確認してください":
        "Check the display name, vehicle number and mileage",
    "表示名・車両番号・走行距離・保管場所（駐車場住所）と、車検証・自賠責保険・任意保険証書を管理します。":
        "Manage display name, vehicle registration number, mileage, parking address, inspection certificate and compulsory and optional insurance documents.",
    "表示日付を変更しても実際の承認日時と履歴は変わりません。":
        "Changing the displayed date does not change the actual approval time or history.",
    "表示権限を確認できません。": "Could not verify viewing permission.",
    "表示：{value0}件 / この負担先の承認済み：{value1}件・{value2}円":
        "Shown: {value0} / Approved for this cost bearer: {value1}, JPY {value2}",
    "表面・裏面や登録済みの書類を拡大して確認する":
        "Enlarge the front, back and saved document pages",
    "表題": "Title",
    "被用者保険の2026年度は全体0.23%、基本は労使折半です。加入条件を確認してから入力してください。":
        "For fiscal 2026, the total employee insurance contribution rate is 0.23%, normally shared equally by employer and employee. Check eligibility before entering it.",
    "複数写真の保存準備中です。保存済みの写真は確認できます。":
        "Saving multiple photos is not available yet. Saved photos can be viewed.",
    "複数写真は準備中です。会社で写真の送信が許可された書類のみ、写真未登録なら1枚を初回登録できます。保存済みの写真は保持します。":
        "Multiple photos are not available yet. If your company permits photo submissions for a document and no photo exists, you can register one initial photo. Existing photos are retained.",
    "複数写真は準備中です。会社で写真の送信が許可された書類のみ、写真未登録なら1枚を初回登録できます。現在の試験登録は会社が許可した運転免許証に限られます。":
        "Multiple photos are not available yet. For documents your company permits, you can register one initial photo if none exists. Trial registration is currently limited to company-approved driver's licenses.",
    "複数地点を回る場合はルートを選ぶか、ルートを使わないを選ぶ":
        "For multiple stops, select a route or choose No route",
    "複数地点を回る日の勤務先です。車を使わない徒歩・電車等のルートでも登録できます。固定現場とルートは同時選択できません。":
        "Workplace for days with multiple stops. Walking and train routes can also be registered. A fixed site and a route cannot be selected together.",
    "複数現場": "Multiple sites",
    "複数現場のルート": "Multi-site route",
    "複数選択": "Select multiple",
    "要確認": "Review required",
    "要確認 {value0}件 ／ 計算対象外 {value1}件":
        "Needs review: {value0} / Excluded: {value1}",
    "要確認・未振り分け": "Needs review or unassigned",
    "見出し・一覧・登録フォームの文字を小さめに揃えています。iPhoneの文字サイズ設定による拡大は利用できます。\n\n写真は表面・裏面・追加写真をまとめて保存できます。写真をタップすると拡大表示できます。自社・取引会社で共用の書類は、一度の登録を両方で使います。再撮影は不要です。保存済み書類は一覧から変更申請に進み、期限・備考と保存済み写真の並べ替え・一覧からの除外を申請できます。承認されるまで正式な書類は変わりません。保存済み書類への新しい写真の追加・差し替えは準備中です。小さい画像・PDFを押すと、その場で拡大できます。下の「書類を登録」から既存の書類を登録します。写真の選択や撮影をキャンセルした場合は保存しません。\n\n写真の送信や登録に失敗した場合は、登録成功として扱いません。送信結果が不明な場合は、書類一覧を再読み込みして確認してください。すでに保存した写真は、この画面の差し替えで削除しません。\n\n新しい写真の送信は、会社が試験登録を許可した運転免許証に限られます。その他の書類は写真の送信停止中です。保存済み写真の確認はできます。失敗表示が出た場合は登録完了ではありません。":
        "Headings, lists and registration forms use a consistent smaller text size. You can still enlarge text with iPhone text size settings.\n\nFront, back and additional photos can be saved together. Tap a photo to enlarge it. Documents shared by your company and a client reuse one registration; no new photo is needed. From a saved document's list entry, request changes to expiry dates, notes, photo order or removal from the list. The official record remains unchanged until approval. Adding or replacing photos on saved documents is not available yet. Tap a small image or PDF to enlarge it. Use Register document below to register an existing document. Canceling photo selection or capture does not save anything.\n\nA failed photo upload or registration is not a successful registration. If the result is unclear, reload the document list to check. Replacing a photo on this screen does not delete previously saved photos.\n\nNew photo uploads are limited to driver's licenses enabled for trial registration by your company. Uploading photos for other documents is paused. Saved photos remain viewable. An error message means registration is incomplete.",
    "見本の特記事項を入れる": "Insert sample special terms",
    "親会社 第{value0}版／下請け会社 第{value1}版":
        "Upstream company revision {value0} / Subcontractor revision {value1}",
    "親会社との金額調整": "Adjust amounts with parent company",
    "角印 {value0}": "Square seal {value0}",
    "角印は会社で設定済みの印影・表示設定を保存します。":
        "Save the company's registered square seal and display settings.",
    "角印を切り抜いてPNG化": "Crop square seal and convert to PNG",
    "角印を追加保存しました。使用中の印影は変わりません。「この印影を使用」で切り替えます。":
        "Additional square seal saved. The active seal is unchanged. Select Use this seal to switch.",
    "解析して確認": "Analyze and review",
    "計算して作成": "Calculate and create",
    "計算に使う標準報酬月額：健康保険 {value0}円・厚生年金 {value1}円":
        "Standard monthly remuneration used: health insurance JPY {value0} / employees' pension JPY {value1}",
    "計算元を変更できませんでした: {value0}": "Could not change calculation source: {value0}",
    "計算元を確認・変更": "Review or change calculation source",
    "計算対象 {value0}件 ／ 除外 {value1}件": "Included: {value0} / Excluded: {value1}",
    "計算式・上限と下限": "Formulas, upper and lower limits",
    "計算式・設定": "Formulas and settings",
    "計算方法": "Calculation method",
    "計算条件の変更を記録しています。": "Recording changes to calculation conditions.",
    "記入枠": "Entry field",
    "記録日時（UTC）：{value0}": "Recorded at (UTC): {value0}",
    "記録者ID：{value0}\n保存版：{value1}":
        "Recorder ID: {value0}\nSaved revision: {value1}",
    "訪問した現場を確認し、同じ会社の訪問をまとめて見る":
        "Check the visited sites and review visits to the same company together",
    "訪問日報の根拠確認情報は未取得です。候補に出ない日報がある場合は、再読み込みするか、管理者に元の出勤・退勤記録の確認を依頼してください。":
        "Supporting visit report information has not been loaded. If a report is missing from the candidates, reload or ask an administrator to check the original clock-in and clock-out records.",
    "設定 / フローティングヘルプ": "Settings / Floating help",
    "設定して開く": "Set up and open",
    "設定する会社を選択してください。": "Select a company to configure.",
    "設定する条件について": "About these conditions",
    "設定で日本語・Englishなど表示されている言語を選ぶ":
        "In Settings, choose an available language such as Japanese or English",
    "設定を保存できませんでした。既存の配布URL・利用権限を確認し、再読み込みしてください。":
        "Could not save settings. Check the existing distribution URL and permissions, then reload.",
    "設定を再読込": "Reload settings",
    "設定を読み込めませんでした": "Could not load settings",
    "設定ヘルプ": "Settings help",
    "証明書画像: 登録済み": "Certificate image: registered",
    "証明書番号": "Certificate number",
    "証明書番号: {value0}": "Certificate number: {value0}",
    "該当するデータがありません": "No matching data",
    "該当する会社はありません": "No matching companies",
    "該当する勤怠データはありません": "No matching attendance data",
    "該当する書類種類がありません": "No matching document types",
    "該当する現場はありません": "No matching sites",
    "該当する登録はありません": "No matching registrations",
    "該当する資格登録はありません": "No matching qualification registrations",
    "該当する資格種類がありません": "No matching qualification types",
    "該当メッセージは削除または更新されました。再検索してください。":
        "This message has been deleted or updated. Search again.",
    "詳細・履歴": "Details and history",
    "詳細設定の単価・計算式を確認する": "Check rates and formulas in Detailed settings",
    "誕生日": "Birthday",
    "語句ルールの再適用": "Reapply wording rules",
    "説明（任意）": "Description (optional)",
    "読み取りルールを設定する履歴": "History for extraction rule setup",
    "読み取り元テキストを確認": "Review extracted source text",
    "読み取り結果を自動登録はしません。同一資格・表記揺れを確認し、既存資格の別名にするか、新しい資格マスターとして作成するかを選んでください。":
        "Extracted results are not registered automatically. Check for the same qualification or naming variations, then choose whether to add an alias to an existing qualification or create a new master entry.",
    "読み取り表記:": "Extracted wording:",
    "読み取れない投稿 {value0} 件：元の投稿を確認してください。":
        "Could not interpret {value0} posts. Check the original posts.",
    "読み込み済みトーク内検索": "Search loaded conversations",
    "読んだメッセージの未読件数は更新されます。写真未設定では従来の標準アイコンです。写真を変更できるのは既存のグループ管理権限を持つ利用者です。":
        "Unread counts update as messages are read. Groups without a photo use the default icon. Only users with group management permission can change the photo.",
    "読取参考額の計算対象を確認": "Review items included in the extracted reference amount",
    "調整をキャンセル": "Cancel adjustment",
    "調整理由（必須）": "Adjustment reason (required)",
    "請け負い": "Contract work",
    "請書を見る": "View order acknowledgment",
    "請書・自社印の確認": "Review acknowledgment and company seal",
    "請書保存・印刷": "Save or print acknowledgment",
    "請書入力": "Acknowledgment details",
    "請書生成": "Generate acknowledgment",
    "請求 - 新規作成": "Create invoice",
    "請求に使用する現場": "Site used for invoicing",
    "請求に使用する現場と1人工の単価を確認・修正する":
        "Review or correct the billing site and rate per person-day",
    "請求に使用する現場と単価を選択してください。現場ごとに単価が異なる場合も、自動で決めません。":
        "Select the site and rate for invoicing. Different site rates are not selected automatically.",
    "請求作成": "Create invoice",
    "請求元（会社データから自動反映）": "Issuer (filled from Company data)",
    "請求先と勤務・日報の根拠を確認し、下書きからプレビュー・承認・発行へ進めます。":
        "Check the billing recipient and supporting work and daily reports, then proceed from draft to preview, approval and issue.",
    "請求先・住所・最寄り駅を確認": "Check the billing company, address and nearest station",
    "請求内容を確認・作成し、PDFプレビュー・印刷・保存共有・承認を行います。SKO・LINEの請求書は小計→福利厚生費→消費税→請求金額の4段表示で、福利・税を明細途中に重複表示しません。保存済みの現場別料率と金額は維持します。":
        "Review and create invoices, then preview PDFs, print, save, share and approve. SKO and LINE invoices show four totals in order: subtotal, welfare expenses, consumption tax and invoice amount. Welfare expenses and tax are not repeated within detail rows. Saved per-site rates and amounts are retained.",
    "請求合計": "Invoice total",
    "請求数量": "Invoice quantity",
    "請求数量を申請しました。管理者が確認・承認します。":
        "Invoice quantity requested. An administrator will review and approve it.",
    "請求方式 {value0}": "Billing method {value0}",
    "請求方式は1日単価・月単価・平米・請負のどれか1つにしてください":
        "Choose exactly one billing method: daily rate, monthly rate, area or contract amount",
    "請求書 / プレビュー": "Invoices / Preview",
    "請求書が0件なら一覧を再読み込みし、通常勤務は日報の保存・サイン、ルート勤務は数量・単価の承認を確認します。本人が承認できる申請がある時は請求書画面の「ルート請求数量の承認」から対象を開き、戻ると一覧を更新します。自動下書きの取引先未設定と、登録済みの正式な取引会社は別です。ルート勤務の終了根拠が欠けている場合は終了時刻や人工を推測しません。実機で白紙が解消したかは社内試験で確認します。印刷・共有するPDFの内容も確認してください。":
        "If no invoices appear, reload the list. For regular work, check that daily reports are saved and signed. For route work, check quantity and rate approvals. If you have requests to approve, open Route billing quantity approvals on the invoice screen; the list refreshes when you return. An unassigned customer on an automatic draft is different from a registered Client. When the route work end record is missing, SKO does not infer the end time or person-days. Internal testing must verify that real-device previews are not blank. Check the PDF that will be printed or shared as well.",
    "請求書では会社名の左隣に表示します。プレビュー・PDF・印刷・共有で同じ画像を使用します。":
        "Displayed to the left of the company name on invoices. Preview, PDF, printing and sharing use the same image.",
    "請求書に現場別内訳": "Include site breakdown on invoice",
    "請求書の下書きを作成": "Create invoice draft",
    "請求書の月額・平米・請負・手当・福利厚生費率を確認する":
        "Review monthly, per-square-meter and fixed contract billing, allowances and welfare expense rates",
    "請求書を再読み込みしてから注文請書を開いてください。":
        "Reload the invoice before opening the order acknowledgment.",
    "請求書を確認": "Review invoice",
    "請求書を開く": "Open Invoices",
    "請求書・現場管理は会社から付与された権限を確認":
        "Check your assigned permissions for invoices and site management",
    "請求書・第2認証": "Invoices and second authentication",
    "請求書・管理者用現場データなどの重要情報を開くときは、通常ログインとは別の追加認証を使用します。":
        "Use additional verification, separate from normal sign-in, to open sensitive information such as invoices and administrator site data.",
    "請求書・給与・管理者用現場データなどを守るため、通常ログインとは別のパスワードを設定します。":
        "Set a separate password to protect invoices, payroll and administrator site data.",
    "請求書用": "For invoices",
    "請求書用 手当": "Invoice allowance",
    "請求書番号：{value0}": "Invoice number: {value0}",
    "請求書設定": "Invoice settings",
    "請求書設定を保存しました": "Invoice settings saved",
    "請求用と給与用を混同しません。会社や取引先に重複設定がある場合は計算元を確認して選択します。社員別の設定と現場別の設定を確認してください。確定済み帳票の金額を推測で更新しません。":
        "Keep billing and payroll settings distinct. If company or Client settings overlap, review and select the calculation source. Check employee-specific and site-specific settings. Do not update finalized document amounts based on assumptions.",
    "請負": "Contract work",
    "識別番号 {value0}": "Reference number {value0}",
    "負担先": "Cost bearer",
    "負担先の区分": "Cost bearer category",
    "負担先：{value0}{value1}": "Cost bearer: {value0}{value1}",
    "責任者が指でサイン": "Have the supervisor sign with a finger",
    "責任者サイン待ち {value0}件": "{value0} reports awaiting supervisor signature",
    "責任者サイン待ちの日報はありません。": "No reports awaiting supervisor signature.",
    "費用の負担先を選択": "Choose who bears the expense",
    "貼り付けました。電話番号を確認して「④ ログイン」を押してください。":
        "Pasted. Check the phone number and press ④ Sign in.",
    "資格と期限を管理します。": "Manage qualifications and expiry dates.",
    "資格は表面・裏面を横並びで確認する":
        "View the front and back of a qualification side by side",
    "資格をクラウドに登録しました": "Qualification registered in the cloud",
    "資格を登録できませんでした: {value0}": "Could not register qualification: {value0}",
    "資格マスターから選択して作業員へ登録するフォームを次段階で接続します":
        "A form for selecting a master qualification and assigning it to a worker will be connected in the next phase.",
    "資格マスターの削除は準備中です。":
        "Deleting qualification master entries is not available yet.",
    "資格マスターを追加しました": "Qualification master entry added",
    "資格マスター候補": "Qualification master candidates",
    "資格マスター候補を反映しました": "Qualification master suggestions applied",
    "資格マスター候補を確認": "Review qualification master candidates",
    "資格マスター管理": "Manage qualification master",
    "資格マスター追加": "Add qualification master entry",
    "資格・免許・講習": "Qualifications, licenses and courses",
    "資格・免許・講習名 *": "Qualification, license or course name *",
    "資格写真の承認待ち": "Awaiting qualification photo approval",
    "資格区分を変更": "Change qualification category",
    "資格区分を更新しました": "Qualification category updated",
    "資格区分を更新できませんでした": "Could not update qualification category",
    "資格名": "Qualification name",
    "資格名 *": "Qualification name *",
    "資格名を確認してください": "Check the qualification name",
    "資格名・保有者・証明書番号で検索": "Search by qualification, holder or certificate number",
    "資格情報、資格証の表面・裏面・追加写真、有効期限を確認・登録します。":
        "Review and register qualification details, certificate front, back and additional photos, and expiry dates.",
    "資格情報の登録後、資格証を変更申請として送信します。承認後に反映されます。送信が停止中の場合は登録後に追加できます。":
        "After registering qualification details, submit the certificate as a change request. It is applied after approval. If submissions are paused, you can add it later.",
    "資格情報は登録済みです。資格証の申請結果を一覧で確認してください。":
        "Qualification details are registered. Check the certificate request result in the list.",
    "資格申請のPDF": "Qualification request PDF",
    "資格申請の写真": "Qualification request photos",
    "資格登録": "Register qualification",
    "資格登録について": "About qualification registration",
    "資格登録の説明": "Qualification registration instructions",
    "資格登録はまだありません": "No qualifications registered yet",
    "資格種類": "Qualification type",
    "資格種類・証明書番号で検索": "Search by qualification type or certificate number",
    "資格証": "Qualification certificates",
    "資格証の読み取り内容を確認": "Review extracted certificate details",
    "資格証を選択（{value0}件）": "Select certificates ({value0})",
    "資格証写真": "Qualification certificate photo",
    "資格証写真はまだ登録されていません。": "No certificate photos registered yet.",
    "資格証写真を表示できませんでした。": "Could not display the certificate photo.",
    "資格証写真を表示できませんでした。資格一覧へ戻って再度開いてください。":
        "Could not display the certificate photo. Return to the qualifications list and open it again.",
    "資格証画像を表示できませんでした。": "Could not display the certificate image.",
    "車両の表示名・番号・走行距離・保管場所と必要書類を確認する":
        "Check the vehicle display name, number, mileage, storage location and required documents",
    "車両の選択 / ルートの選択": "Select vehicle / Select route",
    "車両は利用車両、ルートは複数地点を回る日の勤務先として別に選択します。":
        "Select the vehicle you will use separately from the route for a day with multiple stops.",
    "車両は勤務先とは別です。現場1か所でもルートでも、日報へ利用車両を記録するために選択します。":
        "A vehicle is separate from the workplace. Select it to record the vehicle used in the daily report, whether working at one site or following a route.",
    "車両は勤務先とは別の任意登録です。固定現場でもルートでも、使う場合だけ選択してください。":
        "Vehicle registration is optional and separate from the workplace. Select a vehicle only when using one, for either a fixed site or a route.",
    "車両を使わない": "No vehicle",
    "車両を登録": "Register vehicle",
    "車両を登録 / ルートを登録": "Register vehicle / Register route",
    "車両・ルートを開き、登録・変更できる権限を確認する":
        "Open Vehicles or Routes and check your registration and editing permissions",
    "車両・ルート一覧で登録済みの内容を確認する":
        "Check the saved vehicles and routes in their lists",
    "車両一覧へ": "Go to vehicle list",
    "車両書類": "Vehicle documents",
    "車両書類を開く": "Open vehicle documents",
    "車両番号": "Vehicle registration number",
    "車両管理とルート管理の権限は別です。現在地を登録する操作には位置情報の許可が必要です。メーターの基準値が不明なら管理者へ確認し、数値が減った場合は当日の走行距離を入力します。登録済みメーターの変更は修正申請を使います。":
        "Vehicle management and route management have separate permissions. Saving the current location requires location permission. If the baseline odometer value is unknown, ask an Administrator. If the reading decreases, enter that day's distance traveled. Use a change request to correct a saved reading.",
    "車両管理・ルート配車を安全にON / OFF":
        "Safely enable or disable vehicle management and route dispatch",
    "車両管理者": "Vehicle manager",
    "車両管理者の設定について": "About vehicle manager settings",
    "車両管理者は3名までです。": "Up to three vehicle managers are allowed.",
    "車両管理者を保存しました。": "Vehicle managers saved.",
    "車両管理者（通知先）": "Vehicle managers (notification recipients)",
    "車両通知は現在利用停止中です。管理者の変更・保存はできません。":
        "Vehicle notifications are paused. Managers cannot be changed or saved.",
    "車両（任意）": "Vehicle (optional)",
    "辞退を送信": "Send decline",
    "追加 {value0}件 ／ 一致する重複 {value1}件 ／ 内容の相違 {value2}件":
        "Added: {value0} / Matching duplicates: {value1} / Conflicting content: {value2}",
    "追加できませんでした: {value0}": "Could not add: {value0}",
    "追加の休日": "Additional days off",
    "追加ボタンはマスター設定と既存権限に従って表示します。OFFでも保存データは消えません。未保存や要確認の行があるまま正式登録を完了扱いにしません。同じ日の出勤・同じ月の請求書がある場合は既存データを確認します。過去の単価を明示して作るマスター専用の履歴請求とは、使用する単価の決め方が異なります。":
        "Additional buttons follow Master settings and existing permissions. Turning a function off retains saved data. Unsaved rows or rows needing review do not count as completed official registration. If attendance already exists for the date or an invoice for the month, check the existing record. Rate selection differs from Master-only historical invoicing, where historical rates are specified explicitly.",
    "追加保存した角印はありません。画像を追加保存すると、ここで選べます。":
        "No additional square seals have been saved. Save an additional image to select it here.",
    "追加保存した角印を選ぶ": "Select an additional square seal",
    "追加元として選べる別グループはありません。": "No other groups are available as a source.",
    "追加元のグループ": "Source group",
    "追加内容を確認": "Review additions",
    "追加手当": "Additional allowances",
    "追加済み、または追加対象がありません。保存は不要です。":
        "Already added, or nothing to add. No save is needed.",
    "追加項目{value0} 名称（福利厚生費等）":
        "Additional item {value0} name (employee benefits, etc.)",
    "追加項目{value0}を削除": "Delete additional item {value0}",
    "追加項目を増やす": "Add more items",
    "追放": "Remove from group",
    "退勤して日報へ": "Clock out and create daily report",
    "退勤のみ": "Clock out only",
    "退勤のみを選んでも、出勤表から後で日報を作成できます。":
        "If you choose Clock out only, you can create a daily report later from the attendance sheet.",
    "退勤の確認": "Confirm clock-out",
    "退勤の確認待ち：{value0}": "Awaiting clock-out confirmation: {value0}",
    "退勤は記録済みです。日報を作成しますか？":
        "Clock-out has been recorded. Create a daily report?",
    "退勤予定を確認できません。接続とログイン状態を確認してください。":
        "Could not check your scheduled clock-out. Check your connection and sign-in status.",
    "退勤予定時刻です。": "It is your scheduled clock-out time.",
    "退勤後の日報": "Daily report after clock-out",
    "退勤時の走行距離：{value0}km": "Mileage at clock-out: {value0} km",
    "退勤時刻が出勤時刻より前の場合は翌日として扱います。":
        "If clock-out is earlier than clock-in, it is treated as the following day.",
    "退勤時間": "Clock-out time",
    "退勤済みの訪問日報を取引会社ごとにまとめています。各社について1人工または0.5人工を選び、申請してください。別々の取引会社の合計を1人工に制限しません。管理者が根拠現場・数量・単価を確認して承認した後、請求書の下書きへ反映します。給与や出勤表の人工は変更しません。戻るだけでは申請しません。\n\n自分が作成した対象日の完了訪問日報を確認しています。日報が保存されていても、退勤記録を確認できない場合は数量の申請候補に表示しません。「日報なし」や「取引会社未設定」とは別の状態です。過去の記録は管理者に日付・現場・保存済み日報の確認を依頼してください。実際に勤務中なら通常の退勤操作後に再読み込みしてください。\n\nこの画面で表示した候補を申請しても、同じ月の別の日報に根拠不足や承認待ちがあれば、請求書の確定は完了しません。過去の退勤日時や人工を推測して登録せず、請求数量の承認ページと保存済み記録を確認してください。":
        "Completed visit reports are grouped by client after clock-out. Select 1 or 0.5 worker-days for each company and submit. Totals across different clients are not capped at 1 worker-day. After an administrator checks supporting sites, quantities and rates and approves, the result is applied to an invoice draft. Payroll and attendance worker-days remain unchanged. Going back alone does not submit.\n\nThe screen checks completed visit reports you created for the selected date. Even if a report is saved, it is excluded from quantity request candidates when clock-out cannot be verified. This differs from No report or Client not set. For past records, ask an administrator to check dates, sites and saved reports. If currently working, clock out normally and reload.\n\nSubmitting the candidates shown here does not finalize the invoice if other reports in the same month lack supporting evidence or await approval. Do not guess past clock-out times or worker-days. Check the invoice quantity approval page and saved records.",
    "退勤確認時刻": "Clock-out confirmation time",
    "退勤記録を確認できない日報：{value0}件。実際に勤務中なら通常の退勤操作後に再読み込みしてください。過去の記録は管理者に確認してください。":
        "Reports without verified clock-out: {value0}. If currently working, clock out normally and reload. Ask an administrator to check past records.",
    "退職に関する事項": "Employment termination terms",
    "退職後は退職者一覧に表示します。社員情報・給与・日報・署名・資格書類は削除しません。":
        "The employee will appear in Former employees. Employee information, payroll, reports, signatures and qualification documents will not be deleted.",
    "退職手続き": "Employment termination",
    "退職手続きを受け付けました。本人の倉庫への保存を確認するまで在籍状態です。":
        "Termination request received. Employment remains active until storage in the person's archive is confirmed.",
    "退職者": "Former employees",
    "送る協力会社と金額があっていればこのまま送ります。\n現場情報と保存済みの押印注文書をセットで送ります。":
        "Send if the partner company and amount are correct.\nSite details and the saved sealed purchase order will be sent together.",
    "送信する案内": "Invitation to send",
    "送信する案内文を確認": "Review invitation message",
    "送信できる接続済み親会社がありません。":
        "No linked parent company is available as a recipient.",
    "送信・印刷が利用できる場合は社員一覧と個別の範囲を確認する":
        "If sending or printing is available, check whether it applies to the employee list or an individual",
    "送信・承認の確認": "Review sending and approval",
    "送信先": "Recipient",
    "送信先: {value0}": "Recipient: {value0}",
    "送信先の親会社": "Recipient parent company",
    "送信先会社を確認": "Review recipient company",
    "送信先会社を確認し、対象書類とメモを最終確認して送信する":
        "Verify the receiving company, selected documents and note, then send",
    "送信内容の最終確認": "Final review before sending",
    "送信内容を確認": "Review message",
    "送信内容を選び、送信先を確認してから確定します":
        "Select what to send, check the recipient, then confirm",
    "送信権限を確認できません。": "Could not verify sending permission.",
    "送信結果が未確認の写真申請があります。写真を再送せず同じ申請を確認してください。":
        "A photo request has an unconfirmed result. Check the same request instead of uploading the photos again.",
    "送信者別メッセージ数": "Message count by sender",
    "透明度は1〜100%です。変更値はその場で保存されます。0%にはできません。":
        "Opacity must be 1–100%. Changes are saved immediately. 0% is not allowed.",
    "途中の現場を含め、その日全体の実勤務時間を1回入力します。休憩を除いてください。出退勤の経過時間から自動計算しません。会社で設定した時間手当の単価に、両者が署名した実勤務時間を掛けて給与へ反映します。空欄と0時間は別の状態です。":
        "Enter the whole day's actual working time once, including intermediate sites and excluding breaks. It is not calculated automatically from elapsed clock-in and clock-out time. Payroll uses the company's hourly allowance rate multiplied by actual hours signed by both parties. A blank field and 0 hours are different states.",
    "通常SKOグループを作成する時、または既存グループの参加メンバー画面でLINEトークを追加を押す":
        "Tap Add LINE conversation when creating a regular SKO group or viewing an existing group's members",
    "通常の請求書でプレビュー・承認・発行を確認する":
        "Review the preview, approval and issue status in regular Invoices",
    "通常は既存の履歴を残して不足分を追加します。入れ替えはファイルに投稿がある月だけ。受信トークは残します。":
        "Normally, existing history is retained and missing entries are added. Replacement applies only to months with posts in the file. Received conversations are retained.",
    "通常グループの作成時または設定で写真を選ぶ":
        "Select a photo when creating a regular group or in its settings",
    "通常ボタン・交通は本体を約0.6秒長押しして移動する":
        "Press and hold a regular button or Travel card for about 0.6 seconds to move it",
    "通常ボタン・天気・交通は本体を約0.6秒長押しして移動する":
        "Press and hold a regular button, Weather or Travel for about 0.6 seconds to move it",
    "通常ログイン・会社情報・第2パスワードは変更していません。":
        "Your normal sign-in, company information and second password remain unchanged.",
    "通常勤務": "Normal work",
    "通常勤務日として扱う例外日": "Exception dates treated as normal workdays",
    "通常請求書の下書きへの反映と残りの承認待ちを確認する":
        "Check the regular invoice draft and remaining pending approvals",
    "通知 OFF": "Notifications off",
    "通知 ON": "Notifications on",
    "通知 未許可": "Notifications not allowed",
    "通知 確認不可": "Notification status unavailable",
    "通知 確認中": "Checking notifications",
    "通知と退勤する勤務が一致しません。退勤確認へ戻ってください。":
        "The notification and shift being ended do not match. Return to clock-out confirmation.",
    "通知の出勤記録": "Attendance record from notification",
    "通知の対象を先頭に表示しています。以下は同じ会社・同じ日の記録です。":
        "The notification's record is shown first. The following records are for the same company and date.",
    "通知の注文書": "Purchase order from notification",
    "通知の車両書類": "Vehicle documents from notification",
    "通知を受け取る車両管理者を1〜3名選択します。会社の管理権限は変更しません。":
        "Select one to three vehicle managers to receive notifications. This does not change company administration permissions.",
    "通知予定を同期できませんでした。アプリを開いた時に退勤状態を再確認します。":
        "Could not synchronize the notification schedule. Clock-out status will be checked when the app opens.",
    "通知書が届いたら、全員の住民税を一括更新・確認してください。全員の年度確認が完了すると、要対応の通知は更新確認済みになり、1週間前の再通知は止まります。通知書が未着でもエラーではありません。":
        "When the notice arrives, update and verify all employees' resident tax amounts together. Once the annual check is complete for everyone, the action-required notice is marked verified and the reminder one week beforehand stops. A notice that has not arrived is not an error.",
    "通知書などに記載された本人負担の月額を入力してください。会社負担分は含めません。該当しない項目も0円を入力します。加入条件や標準報酬からは推測しません。":
        "Enter the employee's monthly share shown on the notice. Exclude the employer's share. Enter JPY 0 for non-applicable items too. Do not infer amounts from eligibility or standard remuneration.",
    "通知書の金額で手動修正": "Manually correct using the notice amount",
    "通知書の金額を記入して、その従業員の「更新」を押します。同額の確認は未入力でも更新できますが、未確認の税額は明示入力が必要です。新額は6月〜翌5月へ適用します。月別の金額が異なる場合は個別給料設定で確認してください。前・現在の金額や年度は表示専用です。最終更新日はサーバーで確認できた日時です。保存前の「元に戻す」は記入を戻し、保存後は直前の自分の更新を確認して戻します。保存結果が不明な場合は再送せず再読み込みしてください。":
        "Enter the amount on the notice and press Update for that employee. To confirm an unchanged amount, you can update without entering it again; an unverified amount must be entered explicitly. New amounts apply from June through the following May. If monthly amounts differ, check individual payroll settings. Previous and current amounts and years are view-only. Last updated shows the time confirmed by the server. Before saving, Undo restores your entry; after saving, it checks and reverses your own immediately preceding update. If the save result is unclear, reload instead of resending.",
    "通知機能は準備中です。通知はOFFのままです。住民税の入力・保存は続けられます。":
        "Notifications are not available yet and remain off. You can continue entering and saving resident tax.",
    "通知設定": "Notification settings",
    "通知設定を開けませんでした。iPhoneの「設定」からSKOの通知許可を確認してください。":
        "Notification settings could not be opened. Check notification permission for SKO in iPhone Settings.",
    "連携LINEの受信データを更新": "Refresh received data from linked LINE",
    "連携するSKOトーク": "SKO conversation to link",
    "連携は会社間の関係登録です。社員情報や給与の公開にはなりません。":
        "Linking records a relationship between companies. It does not make employee information or payroll public.",
    "連携コードを発行できませんでした。再読み込みしてお試しください。":
        "Could not issue a linking code. Reload and try again.",
    "連携チャットと書き出しデータをまとめた月間表です。行を押して手入力で修正できます。（仮）の時間はその数値を押して個別修正し、仮値を採用する場合も確認操作が必要です。":
        "Monthly table combining linked conversations and exported data. Tap a row to edit manually. Tap a provisional time to edit that field; accepting a provisional value also requires confirmation.",
    "連携会社の一覧から会社名を押して詳細を開きます。初回SKO招待では役割を選び、相手の承認後に「連携済み」になります。":
        "Tap a company name in Linked companies to open its details. Choose a role for an initial SKO invitation; the status becomes Linked after the other party approves.",
    "連携会社情報の更新確認": "Check linked company information updates",
    "連携会社登録 / 契約設定": "Linked companies / Contract settings",
    "連携会社登録から協力会社の詳細を開きます。「受信した社員・書類」から受信データと承認・保存を確認できます。":
        "Open the Subcontractor's details from Linked companies. Use Received employees and documents to review, approve and save received data.",
    "連携会社登録から受信した社員・書類を開く":
        "Open Received employees and documents from Linked companies",
    "連携会社登録の「受信した社員・書類」から開きます。":
        "Open Received employees and documents from Linked companies.",
    "連携会社登録へ移動します。「受信した社員・書類」から受信データ・承認・保存を確認できます。":
        "Open Linked companies. Received employees and documents provides received data, approval and saving.",
    "連携会社登録を開く": "Open linked company registration",
    "連携会社登録・受信データ": "Linked companies and received data",
    "連携会社登録（協力会社）": "Linked companies (Subcontractors)",
    "連携後にLINEグループへ投稿されたテキストを、グループごとに閲覧します。受信した文章・投稿者・日時を表示します。\n\n管理者は「LINEグループを連携」からSKOのトークを選び、連携文をコピーしてください。SKOの公式アカウントが参加したLINEグループに、期限内に連携文を送信します。送信後は再読み込みし、続けて投稿したテキストが表示されるか確認してください。\n\n停止中や連携前の過去投稿は自動では取得されません。画像・動画・スタンプとLINEへの返信はこの画面では扱いません。出勤表・請求書への取込はまだ行いません。":
        "View text posted to linked LINE groups after linking, grouped by conversation. Received text, author and time are shown.\n\nAdministrators should select an SKO conversation from Link LINE group and copy the linking message. Send it before expiry to the LINE group containing SKO's official account. Reload after sending and check whether subsequent text posts appear.\n\nPosts from before linking or while paused are not imported automatically. This screen does not handle images, videos, stickers or replies to LINE. Import into attendance sheets and invoices is not connected yet.",
    "連携文をコピー": "Copy linking message",
    "連携文をコピーしました。": "Linking message copied.",
    "連携状態": "Connection status",
    "連携状態と受信済みトークを確認する":
        "Check the connection status and received conversations",
    "連携申請": "Company link request",
    "連携申請を送信しました": "Company link request sent",
    "連携申請を送信しますか？": "Send company link request?",
    "連携開始月　{value0}": "Link effective month  {value0}",
    "連携開始月　{value0}年{value1}月": "Link effective month  {value0}-{value1}",
    "週または月を選ぶ": "Select a week or month",
    "進捗": "Progress",
    "遅刻を確認": "Review lateness",
    "運用準備 {value0} / {value1}": "Setup readiness {value0} / {value1}",
    "運用準備チェック": "Readiness checklist",
    "運用準備チェック / 使い方・説明書": "Readiness checklist / Help and manuals",
    "運用準備チェックと役割別説明書を使い、設定漏れがないか確認します。":
        "Use the readiness checklist and role-specific manuals to check for missing settings.",
    "運用準備チェックを開く": "Open the readiness checklist",
    "運用準備・説明書更新": "Readiness checks and manual updates",
    "運転手は退勤後にメーター登録で今回値と写真読取結果を確認する":
        "After clocking out, the driver checks the current odometer reading and photo recognition result in Record odometer",
    "過去の出勤をまとめて登録する": "Register past attendance in bulk",
    "過去の取引先（明示指定）": "Previous client (explicit selection)",
    "過去の注文書": "Previous purchase orders",
    "過去勤怠の修正承認": "Approve past attendance corrections",
    "過去履歴を貼付": "Paste past history",
    "適用": "Apply",
    "適用する": "Apply",
    "適用最終日 {value0}": "Last effective date {value0}",
    "適用月 {value0}": "Effective month {value0}",
    "適用月・平均月収・所得税・保険料のカードごとに確認し、最後に保存します。対象期間・実績、所得税、加入条件、非課税額などの詳細と、通知書の金額で手動修正する欄は必要な場合だけ開いてください。\n\n平均月収は、指定した給与対象月の控除前支給総額を確認する参考額です。未登録月を0円として平均しません。支給日は明細の記録を表示し、記録が無い場合は勤務月で代用しません。\n\n平均月収を入力すると、2026年の一般被保険者の等級表で健康保険・厚生年金それぞれの標準報酬月額を設定します。保険料率は会社の税率設定を使います。任意継続・日雇特例・国保の換算には対応しません。通知書と異なる場合は手動修正してください。届出や定時・随時改定を自動で決定する機能ではありません。\n\n適用開始月から対象の未確定給与へ既存計算で反映します。確定済み給与は変更しません。":
        "Review the effective month, average monthly income, income tax and insurance cards, then save. Open detailed periods, earnings, tax, eligibility, non-taxable amounts and manual notice-based corrections only when needed.\n\nAverage monthly income is a reference based on gross earnings before deductions for the selected payroll months. Months without records are not averaged as JPY 0. Payment dates come from payslip records; missing dates are not replaced with work months.\n\nEntering average monthly income sets separate standard monthly remuneration amounts for health insurance and employees' pension using the 2026 general employee grade table. Premium rates come from company tax settings. Voluntary continuation, special daily employee coverage and National Health Insurance conversions are unsupported. Correct amounts manually if they differ from the notice. This does not automatically determine filings or regular or ad hoc revisions.\n\nExisting calculations apply from the effective month to eligible draft payroll. Finalized payroll remains unchanged.",
    "適用月・資料の詳細": "Effective month and document details",
    "適用期間・情報元": "Effective period and source",
    "適用条件の確認にチェックしてください": "Confirm that you have reviewed the conditions",
    "適用結果を確認": "Check application result",
    "適用結果を確認できません。再読み込みして設定を確認してください。":
        "Could not verify the result. Reload and check settings.",
    "適用開始 {value0}": "Effective from {value0}",
    "適用開始日（YYYY-MM-DD・必須）": "Effective date (YYYY-MM-DD, required)",
    "適用開始月（YYYY-MM）": "Effective month (YYYY-MM)",
    "適用開始月：{value0}": "Effective month: {value0}",
    "適用開始：{value0}": "Effective from: {value0}",
    "選べる会社がありません。連携会社登録で会社と区分を確認してください。":
        "No companies available. Check companies and categories in Linked company registration.",
    "選んだ形式をPDF確認・保存・共有・印刷に使用します。両面はプリンター側でも設定してください。":
        "The selected format is used for PDF preview, saving, sharing and printing. Set duplex printing on your printer too.",
    "選んだ形式を確認できません。A4原本を選ぶか、原本を開き直してください。":
        "Could not verify the selected format. Select the A4 original or reopen the original.",
    "選んだ範囲をPNG化": "Convert selected area to PNG",
    "選んで送る": "Choose and send",
    "選択": "Select",
    "選択: {value0}人 × {value1}日 = {value2}件":
        "Selected: {value0} people × {value1} days = {value2} entries",
    "選択: {value0}日 × {value1}人 = {value2}件":
        "Selected: {value0} days × {value1} people = {value2} entries",
    "選択した会社の代表者名を保存しました。":
        "The selected company's representative name has been saved.",
    "選択した写真を表示できません。": "Cannot display the selected photo.",
    "選択した地点の住所、または任意住所": "Selected location address or a custom address",
    "選択した従業員のこの月の出勤・打刻・承認済み有給の記録はありません。":
        "No attendance, clock records or approved paid leave were found for this employee and month.",
    "選択した日付・作業員を1回のまとめてサインで申請します。承認完了後に正式な出勤データへ反映します。":
        "Submit the selected dates and workers with one bulk signature. Records become official attendance data after approval.",
    "選択した曜日の指定時刻前後に位置情報を確認し、選択中の現場付近にいる場合だけ自動で出勤を記録します。":
        "Location is checked around the selected time on the selected weekdays. Attendance is recorded automatically only if you are near the selected site.",
    "選択した社員の顔写真を登録します。以前の写真は削除せず保持します。登録後、原本確認は別途必要です。":
        "Register the selected employee's portrait. Previous photos are retained. Original document verification is still required separately.",
    "選択した項目を適用しました": "Selected items applied",
    "選択できるユーザーがいません": "No users available to select",
    "選択をすべて解除": "Clear all selections",
    "選択中: {value0}枚（保存前） / 表裏: {value1}":
        "Selected: {value0} photos (unsaved) / Front and back: {value1}",
    "選択中のルート：{value0}": "Selected route: {value0}",
    "選択中の出勤方法：{value0}": "Selected attendance method: {value0}",
    "選択中の現場：{value0}": "Selected site: {value0}",
    "選択中の車両：{value0}": "Selected vehicle: {value0}",
    "選択地点を複数ピンで地図表示を押す": "Tap Show selected locations as multiple pins",
    "選択済みのルートは現在利用できません": "The selected route is currently unavailable",
    "選択済みの車両は現在利用できません": "The selected vehicle is currently unavailable",
    "選択済み対象": "Selected items",
    "選択結果を確認できません。同じボタンでもう一度確認してください。":
        "Could not confirm your selection. Press the same button to check again.",
    "郵便番号": "Postal code",
    "都道府県": "Prefecture",
    "都道府県 {value0}": "Prefecture {value0}",
    "配信内容を確認": "Review notice",
    "配信枠": "Publishing slot",
    "配信結果を確認できませんでした。この画面から再試行できます。":
        "The publication result could not be verified. You can retry from this screen.",
    "配偶者・子供・扶養家族を追加": "Add spouse, child or dependent",
    "配布URLが未登録、または公開前です。管理者へURL・公開設定の確認を依頼してください。":
        "The distribution URL is missing or not published yet. Ask your administrator to check the URL and publication settings.",
    "配布URL（TestFlight／公開後のストア）":
        "Distribution URL (TestFlight or published store listing)",
    "配布ページを開けませんでした。もう一度お試しください。":
        "Could not open the distribution page. Try again.",
    "配布リンクとログイン案内をコピー": "Copy distribution link and sign-in instructions",
    "配布先URLを保存": "Save distribution URL",
    "配布先URLを保存できませんでした。URL・利用権限を確認してください。":
        "Could not save the distribution URL. Check the URL and your permissions.",
    "配布先の案内を確認できないため、友達招待は送信できません。配布設定の更新をお待ちください。":
        "Cannot send a friend invitation because the distribution instructions could not be verified. Wait for the distribution settings to be updated.",
    "配布先の種類を選び、後からWEB版URLだけ追加送信できます。友達招待も利用可能なTestFlight・WEB版・公開版から選べます。URL追加送信ではログイン情報を再発行しません。ホーム・メニューの「SKO招待」から名前・電話番号を入力できます。取引会社登録・協力会社登録の一覧上部の「招待」では登録会社を選ぶか電話番号を直接入力します。代表者の電話番号を引き継ぎ、送信前に変更できます。招待の送信だけで社員所属・友達承認・会社連携が成立することはありません。本人の招待と紹介履歴は「設定」→「SKOアプリ招待・自分の紹介履歴」から開きます。会社owner/adminは招待機能ON、一般利用者は一般公開もONの場合に利用できます。OFFや権限不足は入口に表示し、開く直前にも利用状態を再確認します。配布URL未登録でも自分の履歴は確認できますが、SMS作成はできません。Masterは「設定」→「Master 機能設定」→「SKOアプリ招待・紹介管理」から設定・全体履歴を確認できます。機能と一般公開は初期OFFです。正式な配布URLを登録し、機能ONでMasterの招待入口が表示されます。名前・電話番号を入力して送信を押すとSMS作成画面が開きます。送信・配達は確認できません。社員の初回登録とは別の紹介機能です。紹介元確定とポイント付与はまだ接続されていません。SMS起動失敗は同じ入力で再試行でき、起動後の記録失敗は「履歴を更新」で記録だけを再試行します。画面を閉じると再試行状態は引き継ぎません。ポイント数・使い道は未定です。履歴はこの画面で確認できます。ログイン状態が変わった場合は履歴と入力を消し、SMS準備や設定保存を停止します。画面を開き直してください。":
        "Choose a distribution type; you can send just the web URL later. Friend invitations can use available TestFlight, web or public release links. Sending an additional URL does not reissue sign-in details. Open Invite to SKO from Home or Menu to enter a name and phone number. The Invite button above Client registration and Partner company registration lets you choose a registered company or enter a phone number. The representative's number is copied and can be changed before sending. Sending an invitation alone does not establish employment, approve a friendship or link companies. View your invitations and referral history under Settings > SKO invitations and my referral history. Company owners and administrators can use invitations when the feature is enabled; standard users also need public access enabled. Disabled or unauthorized states appear at entry, and availability is checked again before opening. You can view your history without a distribution URL, but cannot prepare SMS. Master users can review settings and all history under Settings > Master feature settings > SKO invitations and referral management. The feature and public access are off by default. Register an official distribution URL and enable the feature to show the Master's invitation entry. Enter a name and number and press Send to open the SMS composer. Sending and delivery cannot be verified. This referral feature is separate from initial employee registration. Referrer confirmation and point awards are not connected yet. If the SMS app fails to open, retry with the same input. If recording fails after opening it, use Refresh history to retry only the record. Retry state is lost when the screen closes. Point amounts and uses are undecided. History is available here. If sign-in status changes, history and input are cleared and SMS preparation and settings saves stop. Close and reopen the screen.",
    "配置": "Assignments",
    "重複や対象外の行を除外し、確認済みにする":
        "Exclude duplicates and out-of-scope rows, then mark the remaining rows as reviewed",
    "重要ノートとしてピン留め": "Pin as important note",
    "重要情報用パスワード": "Password for sensitive information",
    "重要通知はベルから確認できます。": "Check important notifications from the bell.",
    "重要通知は右上のベルを確認":
        "Check the bell at the top right for important notifications",
    "金額": "Amount",
    "金額0円は計算式による自動計算、1円以上は直接入力した金額を使用します。倍率や1日の時間も確認します。この単価は選択した協力会社用で、社員給与の単価とは別です。保存後の自動下書きの内容を確認してください。":
        "An amount of JPY 0 uses the formula for automatic calculation; JPY 1 or more uses the entered amount. Check multipliers and hours per day as well. These rates apply to the selected Subcontractor and are separate from employee pay rates. Review automatic drafts after saving.",
    "金額は数値で入力してください。": "Enter the amount as a number.",
    "金額を入力した追加項目には名称も入力してください。":
        "Enter a name for each additional item with an amount.",
    "金額・加入条件を確認してから保存してください。":
        "Check the amounts and eligibility before saving.",
    "金額設定": "Amount settings",
    "金額調整の使い方": "How to adjust amounts",
    "金額（円）": "Amount (JPY)",
    "銀行・郵便局名": "Bank or post office name",
    "銀行口座の登録状態を確認できません。":
        "Bank account registration status could not be verified.",
    "銀行口座の登録状態を確認できません。権限と対象社員を確認してください。":
        "Bank account registration status could not be verified. Check your permissions and the selected employee.",
    "銀行口座情報": "Bank account information",
    "銀行口座情報は未登録です。": "No bank account is registered.",
    "銀行口座情報は登録済みです。": "Bank account details are registered.",
    "銀行口座情報を登録": "Register bank account details",
    "銀行口座情報を登録しました": "Bank account details registered",
    "開く": "Open",
    "開始 {value0}": "Start {value0}",
    "開始年月": "Start month",
    "開始年月の設定はまだ登録されていません": "No start month has been registered yet",
    "開始年月（YYYY-MM）": "Start month (YYYY-MM)",
    "開始日 (YYYY/MM/DD)": "Start date (YYYY/MM/DD)",
    "開始日: {value0}": "Start date: {value0}",
    "開始月：{value0}\n自社側：{value1}\n{value2}":
        "Start month: {value0}\nYour company: {value1}\n{value2}",
    "関連設定": "Related settings",
    "閲覧": "View",
    "閲覧と編集の権限は別です。会社機能をONにしても編集権限は増えません。入力中の両タブを確認し、社員や所属が変わった場合は読み直します。最終更新日はヘッダーで確認できます。保存済みの設定と対象社員を確認し、確定済み給与への反映は既存の制約に従います。別の月の通常の月額支給は「保存済みの月額を参考に新しく追加」から名称・金額を参考入力できます。「この月に新しく追加」で編集欄へ入れ、対象月を登録するまで保存しません。対象月に同じ名前・区分・単位の項目がある場合は重ねて追加せず、その項目を編集します。基本給に含める支給や共通の0円枠はこの操作の対象ではありません。継続中の月額を終了する場合は、終了する勤務月の対象項目を0円で登録します。":
        "Viewing and editing are separate permissions. Enabling a company feature does not grant editing rights. Review both tabs before saving, and reload if the employee or membership changes. The header shows the last update date. Check the saved settings and selected employee. Existing restrictions apply to finalized payroll. For ordinary monthly earnings from another month, use Add new items using saved monthly amounts as a reference to prefill the name and amount. Add new items to this month places them in the editor; nothing is saved until you register the target month. If the same name, section and unit already exist in the target month, edit that item instead of adding it again. Earnings included in basic pay and common zero-value slots are excluded from this operation. To end an ongoing monthly amount, register zero for that item in the work month where it ends.",
    "閲覧のみ（内容は変更できません）": "View only (changes are not allowed)",
    "閲覧のみ（確定済みの別添は変更できません）":
        "View only (finalized attachments cannot be changed)",
    "閲覧のみ：住民税の更新は会社管理者が行います。":
        "View only: company administrators update resident tax.",
    "閲覧のみ：年度・適用期間・情報元とPDFを確認できます。":
        "View only: review the year, effective period, source and PDF.",
    "閲覧のみ：料率・適用月・情報元を確認できます。":
        "View only: review rates, effective months and sources.",
    "閲覧・保存・印刷": "View, save and print",
    "閲覧専用": "Read only",
    "閲覧専用です。承認・振り分けは担当者の一覧で行います。":
        "View only. Approvers handle approval and assignment in their own list.",
    "閲覧者には編集・送信・印刷を表示しません。管理者が個人情報の承認者を1〜3名登録し、その申請の登録人数が必要承認人数になります。申請者本人は自分の申請を承認できません。日報修正の1名承認や従業員の初回本登録承認とは別の手順です。":
        "Viewers are not shown Edit, Send or Print on this screen. The Administrator registers one to three personal-information approvers; the number registered for a request determines the required approvals. Applicants cannot approve their own requests. This process is separate from single-approver daily report changes and initial employee registration approval.",
    "閲覧者を追加する場合は「閲覧者招待」を開く": "To add a Viewer, open Invite a Viewer",
    "閲覧者を登録": "Register viewer",
    "閲覧者招待": "Invite a Viewer",
    "雇用保険の事業区分": "Employment insurance business category",
    "雇用保険の事業区分 {value0}": "Employment insurance business category {value0}",
    "雇用保険：{value0}・介護保険：{value1}・支援金：{value2}":
        "Employment insurance: {value0} / Nursing care insurance: {value1} / Support contribution: {value2}",
    "雇用契約": "Employment agreement",
    "雇用契約書のプレビュー": "Employment agreement preview",
    "雨雲レーダーの地域はYahoo!の画面で選べます。自宅や会社への経路には位置情報の許可と住所登録が必要です。":
        "Select the rain radar region on Yahoo!'s page. Directions to your home or company require location permission and a saved address.",
    "電話: {value0}": "Phone: {value0}",
    "電話を開始できませんでした": "Could not start the phone call",
    "電話・地図を開けませんでした": "Could not open phone or map",
    "電話番号で利用していた方は電話番号と本パスワード":
        "If you used a phone number, enter it with your password",
    "電話番号と初期パスワードを入力": "Enter your phone number and initial password",
    "電話番号のSMS確認": "Verify phone number by SMS",
    "電話番号の新規登録は準備中です。SMS認証の準備が完了するまで、新しい電話番号は登録できません。":
        "New phone registration is not available yet. A new number cannot be registered until SMS verification is ready.",
    "電話番号の登録状況と、SMSを送れる提供状態は別です。新規登録はSMS認証の準備が完了するまで利用できません。連絡先として保存した電話番号だけでは、ログイン用の番号所有確認にはなりません。SMS送信後はコードの確認が完了するまで登録確認済みになりません。電話番号が未登録でも、利用可能な確認済みメールがあれば第一パスワードを設定できます。取得に失敗した場合は登録状況を推測せず、再読み込みしてください。エラー案内で、ログイン状態・本人情報・提供状態のどこを確認できなかったかを表示します。":
        "Phone registration status and SMS service availability are separate. New registration is unavailable until SMS verification is ready. A number saved as a contact is not proof of ownership for sign-in. After SMS is sent, verification remains incomplete until the code is confirmed. Even without a registered phone number, you can set a sign-in password if an available verified email exists. If loading fails, reload instead of guessing the registration status. Error messages identify whether sign-in, personal information or service availability could not be checked.",
    "電話番号の登録確認は未完了です。": "Phone number verification is incomplete.",
    "電話番号はSMSの確認待ちです。": "Phone number is awaiting SMS verification.",
    "電話番号は未登録です。": "No phone number registered.",
    "電話番号は登録確認済みです。": "Phone number verified.",
    "電話番号を直接入力": "Enter phone number directly",
    "電話番号通知": "Phone number notification",
    "青● 出勤　橙● 打刻のみ　緑● 承認済み有給":
        "Blue ● Attendance   Orange ● Clock record only   Green ● Approved paid leave",
    "非課税・控除済み額の詳細": "Non-taxable and already deducted amount details",
    "項目": "Item",
    "項目 {value0}": "Item {value0}",
    "項目と金額を確認してください": "Check the items and amounts",
    "項目の加減算を開けませんでした。ログイン状態をご確認ください。":
        "Could not open item adjustments. Check your sign-in status.",
    "項目の加減算を開けませんでした。会社とログイン状態をご確認ください。":
        "Could not open item adjustments. Check the company and sign-in status.",
    "項目を押すと該当する機能の説明へ移動します。必要な説明は機能ごとに追加します。":
        "Select a feature to jump to its instructions. Guidance is added by feature.",
    "項目を追加": "Add item",
    "項目を追加できませんでした: {value0}": "Could not add item: {value0}",
    "項目を追加（＋／−）": "Add item (+/−)",
    "項目名": "Item name",
    "順序と備考を確認し、確定して保存する": "Check the order and notes, then confirm and save",
    "預金種別": "Account type",
    "領収書の写真を取得できません。開き直して確認してください。":
        "Could not retrieve the receipt photo. Close and reopen to check.",
    "領収書の写真を表示できません。": "Cannot display the receipt photo.",
    "領収書の写真（任意）": "Receipt photo (optional)",
    "領収書・利用日・金額と申請者を確認する":
        "Check the receipt, date of use, amount and applicant",
    "顔写真を登録・変更": "Register or change portrait",
    "顔写真を選択": "Select portrait",
    "🔔 通知での表示": "🔔 Notification display",
    "（仮）の時間は未確認です。仮の数値を押すとその欄だけ修正できます。確認済み集計・正式請求へは含めません。":
        "Provisional hours are unverified. Tap a provisional value to edit that field only. They are excluded from verified totals and formal invoices.",
    "（振込手数料は御社にて御負担願います）": "(Please cover the bank transfer fee.)",
    "？ Apple追加について": "? About adding Apple sign-in",
    "？ メールでログインするには": "? Signing in with email",
    "？ 保存された本人負担額を表示します。端数処理後の金額です。現在の設定で過去の明細を再計算しません。":
        "? Shows the saved employee contribution after rounding. Current settings do not recalculate previous payslips.",
    "？ 実勤務時間について": "? About actual working hours",
    "？ 登録状況の見方": "? Understanding registration status",
    "？ 設定の反映範囲": "? Scope of settings",
    "？を少し長めに長押しして好きな位置へ移動する": "Press and hold ? a little longer to move it",

    // Complete English UI and manual review.
    "LINEには送信名の後ろに from SKO が付きます。":
        "LINE appends “from SKO” to the sender name.",
    "LINE再試行": "Retry LINE",
    "LINE送信名": "LINE sender name",
    "LINE送信名を保存できませんでした。": "Could not save the LINE sender name.",
    "「自宅」「会社」は現在地と登録住所をGoogleマップに渡して、公共交通・徒歩の経路を開きます。最寄り駅・電車乗換・バス停の検索は外部サービス側で行います。「その他①」「その他②」は管理者が長押しして表示名とURLを変更できます。設定はこの端末のアカウント・会社別に保存します。交通カード本体を長押しすると並べ替えできます。":
        "Home and Company pass your current location and registered address to Google Maps to open public transit or walking directions. Nearby stations, transfers and bus stops are searched by the external service. Administrators can hold Other 1 or Other 2 to change its label and URL. Settings are stored on this device for each account and company. Hold the transport card itself to reorder it.",
    "このページを見ただけで、承認・押印・送信・設定変更は行われません。":
        "Viewing this page does not approve, seal, send or change settings.",
    "この会社専用の印影です。別の会社名には自動変換されません。":
        "This seal belongs to this company only. It is not automatically converted to another company name.",
    "この機能は管理者・サブ管理者のみ利用できます":
        "Only administrators and sub-administrators can use this feature",
    "グループ": "Group",
    "チェックした項目を本人の「書類登録」に表示します。":
        "Checked items appear in the person's Document registration.",
    "チャットを利用できません。": "Chat is unavailable.",
    "ニックネーム": "Nickname",
    "・{value0}": "• {value0}",
    "一括カレンダーの前の月": "Previous month in bulk calendar",
    "一括カレンダーの次の月": "Next month in bulk calendar",
    "一覧を印刷": "Print list",
    "一覧を更新": "Refresh list",
    "上の「従業員を追加」から名前と電話番号を登録してください。":
        "Use Add employee above to register a name and phone number.",
    "下 ↓": "Down ↓",
    "不足": "Missing",
    "予定時刻だけで自動退勤はしません。本人が退勤を確定してから、日報・報告者サインの保存まで進みます。同じ現場の日報に自分が登録済みなら、重複入力は求めません。現場責任者のサイン待ちは別の通知で確認します。":
        "The scheduled time alone does not clock you out automatically. After you confirm clock-out, complete the daily report and reporter's signature. If you are already registered on the same site's report, duplicate entry is not required. A separate notice tracks the site supervisor's signature.",
    "人工": "Worker-days",
    "人工 {value0} ／ 残業 {value1}時間 ／ 早出 {value2}時間":
        "Worker-days {value0} / Overtime {value1} h / Early start {value2} h",
    "人工: {value0}": "Worker-days: {value0}",
    "今回の表示から除外（原本保持）": "Exclude from this view (keep original)",
    "今日または過去の「休み」を有給へ変更申請します。すでに出勤データがある日は、先に通常の勤務修正を行ってください。":
        "Request changing today's or a past day off to paid leave. If attendance already exists for that date, first use the normal work correction process.",
    "付与 {value0}日": "Granted: {value0} days",
    "代表者名のヘルプ": "Representative name help",
    "休日は保存された勤務日で判定します。例外日は曜日・祝日より優先します。同じ日を追加休日と例外日の両方には登録できません。既存の日報・サイン・確定給与・請求書をこの設定で変更しません。":
        "Days off are determined using the saved work date. Exception dates take priority over weekdays and holidays. The same date cannot be both an additional day off and an exception. These settings do not change existing reports, signatures, finalized payroll or invoices.",
    "休日出勤": "Holiday work",
    "会社: {value0}": "Company: {value0}",
    "会社での適用年月 {value0}": "Company effective month {value0}",
    "会社の料率に加えて、本人の加入条件・標準報酬月額を確認してください。介護保険では生年月日も必要です。正しい月額を個別入力する方法もあります。":
        "In addition to company rates, check the person's eligibility and standard monthly remuneration. Nursing care insurance also requires a date of birth. You can enter the correct monthly amount individually instead.",
    "会社の登録料率で自動計算": "Calculate automatically using company rates",
    "会社の登録項目から選択します。保存済みの入力は保持します。":
        "Choose from company-registered items. Existing saved entries are retained.",
    "会社の適用条件を保存しました": "Company eligibility conditions saved",
    "会社を削除しました": "Company deleted",
    "会社を削除できませんでした。参照中のデータを確認してください。":
        "Could not delete the company. Check data that references it.",
    "会社を検索・連携申請": "Search companies and request linking",
    "会社ストレージ分布": "Storage distribution by company",
    "会社データを保存しました": "Company data saved",
    "会社共通の登録名を確認できません。登録済みの個別設定は保持しています。":
        "Could not verify company-wide registered names. Saved individual settings are retained.",
    "会社共通手当の候補を確認できません。保存済みの手当名は保持しています。":
        "Could not verify company-wide allowance options. Saved allowance names are retained.",
    "会社印：{value0}": "Company seal: {value0}",
    "会社専用のPNG印影は背景を透過して帳票に重ねます。新しく保存する帳票に反映し、過去の帳票は変更しません。会社名を自動で書き換える機能ではありません。隷書は無償社内試験用です。PDFで確認してから保存してください。":
        "The company's PNG seal uses a transparent background over documents. It applies to newly saved documents without changing previous ones. It does not automatically rewrite company names. The clerical script is for free internal testing. Review the PDF before saving.",
    "会社情報は登録データを使用します。入力の確定はこの画面の下書きだけに反映されます。":
        "Company information uses registered data. Confirming input updates only this screen's draft.",
    "会社手当を保存しました": "Company allowances saved",
    "会社提出書類はまだ登録されていません": "No company-submitted documents registered yet",
    "会社提出書類を送信": "Send company documents",
    "会社条件の保存結果を確認できません。再読み込みしてください。":
        "Could not verify the company condition save result. Reload.",
    "会社角印のデザイン": "Company square seal design",
    "会社角印の印影を保存しました": "Company square seal saved",
    "会社負担 {value0}%": "Employer contribution: {value0}%",
    "会社間連携": "Company linking",
    "位置情報の許可が必要です": "Location permission required",
    "位置情報＋写真（確定時のみ）": "Location and photo (only on confirmation)",
    "住所: {value0}": "Address: {value0}",
    "住所を直接入力": "Enter address directly",
    "住民税の通知額を入力": "Enter resident tax from the notice",
    "作成・再開する勤務を選択": "Select a shift to create or resume",
    "作業内容を入力してから報告者サインへ進んでください。":
        "Enter work details before proceeding to the reporter's signature.",
    "作業員（複数選択）": "Workers (select multiple)",
    "使用 {value0}日": "Used: {value0} days",
    "例：PC、職長、夜間作業": "Example: PC, supervisor, night work",
    "保存 {value0}": "Saved {value0}",
    "保存された注文・請書はありません。": "No saved orders or acknowledgments.",
    "保存して確定しました。": "Saved and finalized.",
    "保存しました。登録した語句は次回の新規読取へ反映します。保存済みの行は保持します。":
        "Saved. Registered phrases apply to new imports. Existing saved rows are retained.",
    "保存する設定・{value0}": "Settings to save: {value0}",
    "保存できませんでした: {value0}": "Could not save: {value0}",
    "保存できませんでした。他の更新がある場合は再読込してください。":
        "Could not save. Reload if another update has occurred.",
    "保存は拒否されました。最新設定を読み込み、入力内容を確認してください。":
        "Save rejected. Load the latest settings and review your entries.",
    "保存先：{value0}": "Save destination: {value0}",
    "保存済み": "Saved",
    "保存済みのサインはありません": "No saved signatures",
    "保存済み写真（{value0}枚）": "Saved photos ({value0})",
    "保存済み打刻　出勤：{value0}　退勤：{value1}":
        "Saved clock records  In: {value0}  Out: {value1}",
    "保存結果の確認情報を更新できません。再読み込みして確認してください。":
        "Could not refresh save verification information. Reload to check.",
    "保存結果を確認できません。再読み込みして設定を確認してください。":
        "Could not verify the save result. Reload and check settings.",
    "保存結果を確認できません。再読込して設定を確認してください。":
        "Could not verify the save result. Reload and check settings.",
    "保有者: {value0}": "Holder: {value0}",
    "保留中の勤務 {value0}": "Pending shift {value0}",
    "保管済みの本人書類はありません。": "No archived personal documents.",
    "保護する行 {value0}件。旧行・確認済み・手修正は月別表で個別編集してください。":
        "Protected rows: {value0}. Edit previous, verified and manually corrected rows individually in the monthly table.",
    "保険料の個別計算条件を設定してください。以前の一括設定{value0}円は保持されています。":
        "Set individual premium calculation conditions. The previous combined amount of JPY {value0} is retained.",
    "保険料設定のヘルプ": "Insurance settings help",
    "保険者 {value0}": "Insurer {value0}",
    "保険適用年月 {value0}": "Insurance effective month {value0}",
    "信頼済みMaster端末を使えない場合の復旧です。生体認証と第2パスワードを確認後、登録済みの2つの復旧メールへ別々の6桁コードを送ります。両方のコードが正しい場合だけ、この端末を新しい信頼済み端末として登録します。":
        "Use recovery when a trusted Master device is unavailable. After biometric and second password checks, separate six-digit codes are sent to your two registered recovery email addresses. This device is registered as trusted only when both codes are correct.",
    "信頼済みMaster端末・生体認証・第2パスワードを通過した後だけ変更できます。復旧時は2つの別メールへ別々のワンタイムコードを送る方式を使用します。":
        "Changes require a trusted Master device, biometric authentication and the second password. Recovery uses separate one-time codes sent to two different email addresses.",
    "信頼済みのMaster端末で、Master本人だけが登録・変更できます。\n\n初回登録は、現在の第2パスワードで本人確認します。設定後の変更は、現在のMaster専用パスワードで確認します。\n\n通常ログイン用パスワード・会社情報・第2パスワードは変更しません。\n\n通信結果が不明な場合は再送せず、「保存結果を照合」で確認してください。\n\n安全のため入力は消去しました。閉じた後は再読み込みしてください。":
        "Only the Master can register or change this on a trusted Master device.\n\nInitial setup verifies your current second password. Later changes verify the current Master password.\n\nYour normal sign-in password, company information and second password remain unchanged.\n\nIf the result is unclear, use Check save result instead of resending.\n\nInput has been cleared for safety. Reload after closing.",
    "信頼済みマスターデバイスはまだありません": "No trusted Master devices yet",
    "修正できませんでした: {value0}": "Could not correct: {value0}",
    "個人SKO IDを変更": "Change personal SKO ID",
    "個人ホーム": "Personal home",
    "個別に選択": "Select individually",
    "個別設定の固定月額": "Fixed monthly amount in individual settings",
    "候補一覧": "Candidates",
    "共通手当の時間数を保存し、対象月の給与を再計算しました":
        "Shared allowance hours saved and payroll for the selected month recalculated",
    "出勤表の日付を押すと、保存済みの退勤から日報を作成・再開できます。もう一度出勤・退勤する必要はありません。報告者サインを保存し、現場責任者のサインは後から取得できます。給与・請求への反映には正規の日報確定が必要です。確定済み日報や給与をこの操作で書き換えません。":
        "Tap a date in the attendance sheet to create or resume a report from saved clock-out. You do not need to clock in or out again. Save the reporter's signature and obtain the site supervisor's later. Proper finalization is required before payroll and invoicing can use the report. This action does not overwrite finalized reports or payroll.",
    "印影を保存": "Save seal",
    "友達とのトークはまだありません": "No conversations with friends yet",
    "必要書類を変更する権限がありません。":
        "You do not have permission to change required documents.",
    "必要書類を追加": "Add required document",
    "所属会社の担当者に、従業員招待の状況を確認してください。":
        "Ask your company's contact to check your employee invitation status.",
    "手当の適用対象を確認できないため選択できません。再読み込みしてください。":
        "Cannot select because allowance eligibility could not be verified. Reload.",
    "操作の流れ": "Steps",
    "日報の作成状況を確認できません": "Could not check daily report progress",
    "日報を保存すると、各メンバーに適用できる手当を選択できます。":
        "After saving the report, select allowances applicable to each member.",
    "日報を再開": "Resume daily report",
    "書類の確認状況": "Document review status",
    "有効な従業員登録を確認できません": "Could not verify an active employee registration",
    "本人": "Account holder",
    "本人の書類登録に表示": "Show in the person's document registration",
    "本日の勤怠報告": "Today's attendance report",
    "準備ガイド": "Setup guide",
    "現在この機能は利用できません。通知の履歴は引き続き確認できます。":
        "This feature is currently unavailable. Notification history remains accessible.",
    "現在の会社共通手当": "Current company-wide allowances",
    "現場を選ぶと、上下にスクロールする月の日付一覧を開きます。日付・曜日は土曜日が青文字、日曜日と日本の祝日が赤文字です。祝日が土曜日と重なる場合は赤文字を優先します。◀・▶で月を切り替え、ヘッダーの「月まとめて共有・保存」で全現場または開いている現場の保存済み日報をZIPにまとめます。日報は面表紙のある帳票を1件と数え、添付写真の枚数は含みません。「写真無し」「写真付き」は日報の区分です。同じ日に複数の日報があれば古い順に選べます。プレビューは通常表示で右スライドすると次の日報登録日、左スライドすると古い日報へ進み、矢印でも切り替えできます。ダブルタップで帳票を拡大中は横移動で帳票内を確認します。再度ダブルタップで通常表示へ戻すと日報をスライド切替できます。拡大中も下の矢印で日報を変更できます。「編集」から選択した日報を開きます。署名済み日報の変更制限はそのままです。「＋」で新規日報を作成します。訪問先ごとの日報と、退勤時のルート日報を別々に表示します。日報を選ぶと、保存済みの内容とサインでプレビューを開きます。下の印刷ボタンで1件ずつ印刷でき、共有ボタンから「ファイルに保存」を選べます。同じ日に同じ現場の日報が複数ある場合は件目の番号で区別できます。作成時刻は日本時間です。まとめて保存はZIP形式です。ルートの日別一覧では「請求数量を申請」から、退勤済みの訪問日報を取引会社ごとにまとめて数量を申請できます。管理者の承認後に請求書の下書きへ反映し、給与や出勤表の人工は変更しません。":
        "Select a site to open a vertically scrolling list of dates for the month. Saturdays are blue; Sundays and Japanese public holidays are red. Red takes priority when a holiday falls on Saturday. Use ◀ and ▶ to change months. Share or save month in the header creates a ZIP of saved reports for all sites or the current site. Each report with a cover form counts as one document; attached photos are not counted. With photos and Without photos are report categories. When a date has multiple reports, select them oldest first. In normal preview, swipe right to the next report date or left to an older report; arrows also switch reports. Double-tap to zoom; while zoomed, horizontal movement pans within the document. Double-tap again to return to normal and resume swipe navigation. Bottom arrows still switch reports while zoomed. Edit opens the selected report; signed-report editing restrictions still apply. Use + to create a report. Individual visit reports and clock-out route reports are listed separately. Select a report to preview its saved contents and signatures. Print one report with the bottom print button, or choose Save to Files from Share. Multiple reports for the same site and date are distinguished by sequence number. Creation times are in Japan time. Bulk saving uses ZIP. In the route daily list, Request invoice quantity groups completed visit reports by client. After administrator approval, they apply to invoice drafts without changing payroll or attendance worker-days.",
    "現場記録の状態を確認": "Check site record status",
    "現場責任者のサインがないため、給与に未反映です。":
        "Not included in payroll because the site supervisor has not signed.",
    "登録内容が更新された項目は、現在の内容を確認して選び直してください。":
        "For updated items, review the current details and select again.",
    "社員情報は管理者・閲覧者・サブ管理者が閲覧できます":
        "Administrators, viewers and sub-administrators can view employee information",
    "第{revision}版": "Revision {revision}",
    "管理者のみ": "Administrators only",
    "背景": "Background",
    "表示・印刷・保存": "View, print and save",
    "請求数量を申請": "Request invoice quantity",
    "退勤で選択する会社共通手当はありません。":
        "No company-wide allowances are available at clock-out.",
    "退勤は記録済みです。日報の登録と報告者サインを完了してください。出勤し直す必要はありません。":
        "Clock-out is recorded. Complete the daily report and reporter's signature. You do not need to clock in again.",
    "退勤後の日報を作成・再開": "Create or resume report after clock-out",
    "退勤後も記録・サインを仕上げられます": "Complete records and signatures after clock-out too",
    "通知の説明": "About notifications",
    "適用を確認できた項目だけ選択できます。保存済みの選択は明示的に解除できます。":
        "Only items with verified eligibility can be selected. Saved selections can be explicitly cleared.",
    "選択した手当名": "Selected allowance name",
    "選択できない登録項目があります。会社の登録状態を確認してください。":
        "Some registered items cannot be selected. Check company registration status.",
    "選択中の角印をプレビュー": "Preview selected square seal",
    "銀行口座": "Bank account",
    "閲覧者以上": "Viewer level or higher",
    "降水確率": "Chance of rain",

    // Complete English UI and manual review.
    "0以上の数値を入力してください": "Enter a number greater than or equal to 0",
    "0以上の整数を入力してください": "Enter an integer of zero or more",
    "1 / 2 帳票": "1 / 2 Document",
    "2 / 2 契約条項": "2 / 2 Contract terms",
    "2つのコードを確認してこの端末を登録": "Verify both codes and register this device",
    "2つの復旧メールを確認してください。": "Check both recovery email addresses.",
    "2つの復旧メールを確認して保存": "Verify both recovery emails and save",
    "2本の指で広げると拡大できます。": "Spread two fingers to zoom in.",
    "2本指で拡大・縮小／拡大後はドラッグで移動": "Pinch to zoom; drag to move after zooming",
    "2本指で拡大・縮小／拡大後はドラッグで移動できます。\n\niPhoneでは共有メニューの「ファイルに保存」でPDFを保存できます。":
        "Pinch to zoom; drag to move after zooming.\n\nOn iPhone, use Save to Files in the share menu to save the PDF.",
    "Face ID / Touch ID＋第2パスで開く":
        "Open with Face ID / Touch ID and second password",
    "Master専用パスワードを初回登録": "Set up Master-only password",
    "PDFを選択（10MB以下）": "Select PDF (up to 10 MB)",
    "PNG角印を保存しました。新しく保存する帳票に反映します。":
        "PNG company seal saved. It will be used on newly saved documents.",
    "SKO招待リンク": "SKO invitation link",
    "SKO未連携の従業員は会社が登録した生年月日で判定します。個人プロフィールには転用しません。":
        "For employees not linked to SKO, use the birth date registered by the company. It is not copied to their personal profile.",
    "SKO連携済み": "Connected to SKO",
    "SMSの送信回数が多いため、少し待ってから再度お試しください。":
        "Too many SMS messages have been requested. Please wait a while and try again.",
    "SMS作成画面は開きましたが履歴を更新できませんでした。「履歴を更新」で記録だけ再試行できます。送信・配達は未確認です。":
        "The SMS composer opened, but the history could not be updated. Use “Refresh history” to retry recording it. Sending and delivery have not been confirmed.",
    "SMS作成画面を開けませんでした。同じ入力で再試行すると準備済みの招待を使います。":
        "Could not open the SMS composer. Retrying with the same details will use the invitation already prepared.",
    "SMS送信設定を確認できません。管理者にSMSプロバイダ設定の確認を依頼してください。":
        "Could not verify the SMS settings. Ask your administrator to check the SMS provider settings.",
    "YYYY-MMで入力してください": "Enter in YYYY-MM format",
    "httpsの情報元URLを入力してください": "Enter an HTTPS source URL",
    "{role}（{name}さんと入れ替え）": "{role} (replacing {name})",
    "{value0} ・ {value1}": "{value0} · {value1}",
    "{value0}からの月額を適用中": "Monthly amount effective from {value0}",
    "{value0}からの給料": "Pay effective from {value0}",
    "{value0}から月額{value1}円を設定します。\n月額設定の開始は{value2}です。それより前は従来の固定額を使用します。\n\n住民税はこの操作で個別に保存されます。過去の確定給与は変更しません。":
        "Set JPY {value1} per month from {value0}.\nMonthly settings start in {value2}. The previous fixed amount applies before that.\n\nResident tax is saved separately by this operation. Past finalized payroll is unchanged.",
    "{value0}を一時停止する": "Pause {value0}",
    "{value0}を再び利用できる状態にします。既存データや履歴はそのまま残ります。":
        "Allow new use of {value0} again. Existing data and history will be retained.",
    "{value0}を新しく利用できない状態にします。既存データや履歴は削除しません。":
        "Prevent new use of {value0}. Existing data and history will not be deleted.",
    "{value0}を有効にする": "Enable {value0}",
    "{value0}人": "{value0} people",
    "{value0}件選択中 / {value1}件変更済み。下の「まとめてサイン」へ進めます":
        "{value0} selected / {value1} changed. Continue to Sign all below.",
    "{value0}件選択中です。「修正」ボタンから内容を入力してください":
        "{value0} selected. Tap Correct to enter the changes.",
    "{value0}週": "{value0} weeks",
    "{value0}：押印記録あり": "{value0}: seal record available",
    "{value0}：押印記録未確認": "{value0}: seal record unverified",
    "{weekdays} / 出勤 {clockIn} / 退勤確認 {checkout}{nextDay}":
        "{weekdays} / Clock in {clockIn} / Clock-out check {checkout}{nextDay}",
    "④ 修正内容を入力するとサインへ進めます": "4. Enter corrections to continue to signing",
    "④ 最後にまとめてサイン（変更 {value0}件）": "4. Sign all at the end ({value0} changes)",
    "「{value0}」の勤怠を「{value1}」と共有します。相手が同じ現場の共有を許可した場合、上位の取引会社にも作業者名・日付・勤務実績が表示されます。":
        "Share attendance for “{value0}” with “{value1}”. If the other party allows sharing for the same site, upstream clients can also see worker names, dates and work records.",
    "「{value0}」の勤怠共有を停止します。": "Stop attendance sharing for “{value0}”.",
    "うち消費税等（円・必須）": "Consumption tax included (JPY, required)",
    "このPNGを保存して使用": "Save and use this PNG",
    "この印影を使用": "Use this seal impression",
    "この携帯電話番号はすでに登録されています。ログインをお試しください。":
        "This mobile phone number is already registered. Please try signing in.",
    "この日の出勤記録はありません": "No clock-in records for this date",
    "この月の明細がない在籍社員": "Current employees without a payslip this month",
    "この月の未確定項目を取り消します。変更履歴は保持されます。":
        "Cancel unfinalized items for this month. Change history will be retained.",
    "この月の給与明細がありません": "No payslips for this month",
    "この月の給与明細はまだありません": "No payslips for this month yet",
    "この月の項目を削除しますか？": "Delete this month's item?",
    "この画面で第一パスワードの保存を確認しました。現在のログイン状態での保存確認です。最新の登録有無は取得できていません。":
        "This screen confirmed that your first password was saved in the current login session. The latest registration status could not be retrieved.",
    "この端末を最初の信頼済みMaster端末として登録します。":
        "Register this device as the first trusted Master device.",
    "この給与明細の閲覧状態を確認できません。再読み込みしてください。":
        "Could not verify access to this payslip. Reload and try again.",
    "この計算結果で登録": "Register with this calculation",
    "その他の連携方法": "Other sign-in methods",
    "まず下の一覧から修正したい日を選んでください":
        "First select the dates to correct from the list below",
    "まとめてサインして申請": "Sign all and submit",
    "アップロードを再試行": "Retry upload",
    "アップロード中": "Uploading",
    "アプリの更新が必要です": "App update required",
    "オーナー": "Owner",
    "サブ管理者に見せない従業員": "Employees hidden from Sub-administrators",
    "サブ管理者・承認担当者": "Sub-administrator / Approver",
    "セキュリティPDFプレビュー": "Security PDF preview",
    "セキュリティ記録の出力": "Export security records",
    "パスワード認証": "Password authentication",
    "ピンを外す": "Unpin",
    "ピン留め": "Pin",
    "プレビューの使い方": "How to use the preview",
    "ホームとメニューを同じ一覧で管理します。管理者メニューに表示される全項目をホームボタンにできます。スイッチで表示ON/OFF、項目を長押しして上下へドラッグ、1〜4列を選択できます。カードの枠はホームと共通で、管理者は太枠、閲覧権限は二重枠、サブ管理者は一本枠です。":
        "Manage Home and Menu in the same list. Every administrator menu item can become a home button. Use switches to show or hide items, hold and drag items to reorder, and select one to four columns. Card borders match Home: thick for administrators, double for viewing permission and single for sub-administrators.",
    "マスター設定：OFF": "Master setting: OFF",
    "マスター設定：ON": "Master setting: ON",
    "メモ（任意）": "Note (optional)",
    "メールアドレスの確認が完了していません。登録時の確認メールをご確認ください。":
        "Your email address has not been verified. Check the verification email sent when you registered.",
    "ルートを選択中です。固定現場に変更する場合は、先にルートを未登録にしてください。":
        "A route is selected. Clear the route before switching to a fixed site.",
    "ログインの試行回数が多いため、少し待ってから再度お試しください。":
        "Too many login attempts. Please wait a while and try again.",
    "ロック": "Lock",
    "ロック解除": "Unlock",
    "ワンタイムコード認証": "One-time code authentication",
    "ワークパス登録リンク": "WorkPass registration link",
    "一括固定額設定（個別計算なし）": "Shared fixed amount (no individual calculation)",
    "一時停止する": "Pause",
    "一般の事業": "General business",
    "下書きに変更はありませんでした。": "No changes to the draft.",
    "下書きを再計算しました。新しい内容を確認してください。":
        "Draft recalculated. Review the new content.",
    "下請け {value0}": "Subcontractor {value0}",
    "介護保険": "Long-term care insurance",
    "介護保険料率": "Long-term care insurance rate",
    "介護保険（40〜64歳を自動判定）":
        "Long-term care insurance (age 40–64 determined automatically)",
    "以前の検知対象への接触を観測": "Observed contact with a previous monitored target",
    "仮登録": "Draft registration",
    "休": "Off",
    "会社の加入条件と適用月をご確認ください。子ども・子育て支援金は初期設定に含めていません。":
        "Check company eligibility and the effective month. The child and childcare support contribution is not included in initial setup.",
    "会社の登録名：{value0}": "Registered company name: {value0}",
    "会社の管理者が申請できます。": "A company Administrator can submit a request.",
    "会社を選択してください": "Select a company",
    "会社を選択してください。": "Select a company.",
    "会社・権限を確認しています。": "Checking company and permissions.",
    "会社情報を読み込めませんでした。": "Could not load company information.",
    "会社手当を確認して登録": "Review company allowances and register",
    "会社管理の精算情報として登録した生年月日で判定します。本人の現在の個人プロフィールは取得しません。":
        "Use the birth date registered in company-managed settlement information. The person's current personal profile is not retrieved.",
    "住民税を保存": "Save resident tax",
    "保存した書類を確認します。": "Review the saved document.",
    "保存して添付": "Save and attach",
    "保存・個別給料設定への反映は接続準備中です。現在の給与設定は変更されません。":
        "Saving and applying to Individual payroll settings is not available yet. Current payroll settings remain unchanged.",
    "保存・共有を開けませんでした: {value0}": "Could not open save/share: {value0}",
    "保存済みの計算結果（現在の設定とは未照合）":
        "Saved calculation (not compared with current settings)",
    "保存結果を元の画面で確認してください。": "Check the save result on the original screen.",
    "保険料：会社の登録料率で計算": "Insurance: calculated using company rates",
    "保険料：保険別の本人負担月額を使用":
        "Insurance: use monthly employee contributions for each insurance type",
    "保険料：個別設定の固定月額を使用": "Insurance: use individually set fixed monthly amounts",
    "信頼済み端末・生体認証・第2パスワードをすべて確認します。":
        "Check the trusted device, biometrics and second password.",
    "個人の経費申請": "My expense requests",
    "個人口座を確認しています。": "Checking personal bank account.",
    "個別手入力（月額）": "Individual manual amount (monthly)",
    "個別給与設定と当月の明細は対象が異なります。対象月・給与設定・勤務実績を確認してください。":
        "Individual payroll settings and this month's payslips cover different records. Check the month, payroll settings and work records.",
    "停止": "Stop",
    "健康保険": "Health insurance",
    "健康保険料率": "Health insurance rate",
    "健康保険組合": "Health insurance society",
    "先に管理者・サブ管理者が精算方法を設定してください。":
        "An administrator or sub-administrator must set the settlement method first.",
    "入力してください": "Enter a value",
    "全従業員の給与明細を確認してから登録してください":
        "Review payslips for all employees before registering",
    "公式料率で初期設定しました": "Initial setup completed with official rates",
    "公式確認値を反映した設定": "Settings using officially verified values",
    "共通控除": "Shared deductions",
    "共通支給": "Shared earnings",
    "再計算結果を確認できませんでした。保存済みの明細を確認してください。":
        "Could not verify the recalculation result. Check the saved payslip.",
    "再認証して記録を表示": "Reauthenticate to view records",
    "写真を追加": "Add photo",
    "処理中": "Processing",
    "出 {value0}": "In {value0}",
    "出力できません。画面を閉じて開き直してください。": "Cannot export. Close and reopen this screen.",
    "出力できません。記録を更新して開き直してください。":
        "Cannot export. Refresh the records and reopen.",
    "出力できませんでした。": "Could not export.",
    "出勤 {value0}日": "Attendance: {value0} days",
    "出勤を確定": "Confirm clock-in",
    "出勤を確認しました": "Clock-in confirmed",
    "出勤表  {value0}  {value1}年{value2}月":
        "Attendance sheet: {value0} · {value1}-{value2}",
    "出来高締切日（毎月）": "Monthly work progress closing day",
    "初回登録して保存": "Register for the first time and save",
    "初期OFF。サーバー側の接続が完了するまで変更できません。":
        "OFF by default. Cannot be changed until the server connection is ready.",
    "初期参考値で設定しました（最新未確認）":
        "Set using initial reference values (latest rates unverified)",
    "初期文・自動生成設定を保存": "Save default text and automatic generation settings",
    "初期料率の保存結果を確認できません": "Could not verify the initial rate save result",
    "初期料率を確認しています": "Checking initial rates",
    "利用設定を確認できません（新規生成は停止）":
        "Could not verify usage settings (new generation paused)",
    "加入している保険の標準報酬月額を入力してください":
        "Enter the standard monthly remuneration for the insurance you are enrolled in",
    "勤務先は「固定の1つの現場」か「複数の現場を回るルート」のどちらか一方です。ルートを選ぶと、今日の固定現場選択は解除されます。車両は別の任意選択なので、徒歩や電車でもルート勤務できます。":
        "Choose either one fixed site or a route visiting multiple sites. Selecting a route clears today's fixed site selection. Vehicle use is optional and selected separately, so route work is also available on foot or by train.",
    "勤務先は「固定の1つの現場」か「複数の現場を回るルート」のどちらか一方です。固定現場を選ぶと、今日のルート選択は解除されます。":
        "Choose either one fixed site or a route visiting multiple sites. Selecting a fixed site clears today's route selection.",
    "勤務原本を確認できないため日報を登録できません。管理者へ確認してください。":
        "Cannot register the daily report because the original work record could not be verified. Check with an Administrator.",
    "勤怠メモ": "Attendance note",
    "勤怠共有を停止": "Stop attendance sharing",
    "勤怠共有を許可": "Allow attendance sharing",
    "区分を読み込めません。再読み込みしてください。": "Could not load the categories. Please reload.",
    "協会けんぽ": "Japan Health Insurance Association (Kyokai Kenpo)",
    "協力会社への招待": "Subcontractor invitation",
    "協力会社を選択": "Select subcontractor",
    "協力会社従業員": "Subcontractor employee",
    "単独作成を制御。現場送信は対応確認後に利用可能。保存済み書類は保持\n現在: {value0}":
        "Controls standalone creation. Site sending becomes available after compatibility is verified. Saved documents are retained.\nCurrent: {value0}",
    "却下する": "Reject",
    "却下理由・メモ": "Rejection reason or note",
    "厚生年金保険": "Employees' pension insurance",
    "厚生年金保険料率": "Employees' pension insurance rate",
    "双方が最新版を確認した現場別の提案のみ表示します。開くと未作成の合意帳票を初めて確定保存します。保存済み帳票は元の金額・会社情報を保持します。月次証明書とは別項目で、月次の金額へ加算しません。プレビュー・印刷・共有は同じPDFを使用します。":
        "Only site-specific proposals whose latest versions have been verified by both parties are shown. Opening one finalizes and saves its agreement document for the first time if it has not yet been created. Saved documents retain their original amounts and company information. This is separate from monthly certificates and is not added to monthly amounts. Preview, printing and sharing use the same PDF.",
    "取引会社を選択": "Select Client",
    "取引会社提出": "Submit to client",
    "同じ申請を再確認": "Recheck the same request",
    "固定の1現場へ出勤": "Clock in at one fixed site",
    "在籍社員の明細あり {value0}名 ／ 明細なし {value1}名。当月明細には現在の在籍社員以外の明細も含む場合があります。":
        "Current employees with payslips: {value0} / Without: {value1}. This month's payslips may also include people who are no longer current employees.",
    "変更して保存": "Change and save",
    "変更して再申請しました。承認待ちです。": "Changes resubmitted. Awaiting approval.",
    "変更内容を確認してください": "Review the changes",
    "外部アカウント認証（提供元は特定できません）":
        "External account authentication (provider unknown)",
    "夜間 {value0}時間": "Night work: {value0} h",
    "契約期間": "Contract period",
    "契約未設定": "Contract not set",
    "子ども・子育て支援金": "Child and childcare support contribution",
    "子ども・子育て支援金率": "Child and childcare support contribution rate",
    "完成日": "Completion date",
    "実勤務時間は保存済みです。現場責任者の最終確認を待ちます。":
        "Actual working hours are saved. Waiting for the site supervisor's final confirmation.",
    "実勤務時間を保存": "Save actual working hours",
    "実勤務時間を確認して保存": "Review and save actual working hours",
    "実監査ログの出力": "Export actual audit logs",
    "対象メンバー本人の実勤務時間の確認を待っています。":
        "Waiting for the selected members to verify their actual working hours.",
    "対象月以降の継続を停止します。過去の確定済み帳票は変更しません。":
        "Stop recurring registration from the selected month onward. Past finalized documents remain unchanged.",
    "工事内容": "Work details",
    "工事名・工事場所は新規注文書の初期文です。自動生成OFFでも保存済みの注文書は保持します。設定変更で保存済み・確定済み帳票を上書きしません。単体生成は連携会社登録の協力会社の詳細から利用できます。":
        "Project name and location are default text for new purchase orders. Saved purchase orders are retained when automatic generation is OFF. Changing settings does not overwrite saved or finalized documents. Standalone generation is available from subcontractor details in Linked companies.",
    "工事名・工事場所は新規注文請書の初期文です。初回は注文書の同じ初期文を引き継ぎます。保存後は注文請書の設定を使用します。自動生成OFFでも保存済みの注文請書は保持します。各帳票の確認・編集はプレビュー内から行います。":
        "Project name and location are default text for new order acknowledgements. Initially, the same default text as the purchase order is carried over. After saving, the order acknowledgement settings are used. Saved acknowledgements are retained when automatic generation is OFF. Review and edit each document from its preview.",
    "工事名称（必須）": "Project name (required)",
    "工事場所（必須）": "Project location (required)",
    "差引支給額": "Net pay",
    "平均月収は0〜2,147,483,647円の整数で入力してください":
        "Enter average monthly income as an integer from JPY 0 to JPY 2,147,483,647",
    "年度を入力してください": "Enter a year",
    "年度・PDF資料を管理": "Manage yearly PDF references",
    "年度・PDF資料を閲覧": "View yearly PDF references",
    "建設の事業": "Construction business",
    "式の数字は保存できます。0円の単価は自動計算を使用します。":
        "Formula numbers can be saved. A rate of JPY 0 uses automatic calculation.",
    "当日の最後の退勤に対応した日報で入力します。勤務記録を確認してください。":
        "Enter this on the daily report corresponding to the day's final clock-out. Check the work record.",
    "役職（この書類の表示）": "Job title (shown on this document)",
    "従来の固定額を適用中": "Previous fixed amount in use",
    "従業員区分は現在利用できません。社員情報は引き続き編集できます。":
        "Employee categories are currently unavailable. You can still edit employee information.",
    "従業員名": "Employee name",
    "手入力修正": "Manually adjusted",
    "手動設定・初期参考値": "Manual settings / Initial reference values",
    "手当のみ": "Allowances only",
    "手当の変更はありません": "No allowance changes",
    "手当を保存しました": "Allowances saved",
    "手当を登録": "Register allowance",
    "手当を編集": "Edit allowance",
    "手形比率（%）": "Promissory note share (%)",
    "手形決済までの月数": "Months until promissory note settlement",
    "扶養人数・保険の加入／未加入・標準報酬月額を確認しました":
        "I have checked dependants, insurance enrolment and standard monthly remuneration",
    "承認コードが無効または期限切れです。SMSを再送して新しいコードを入力してください。":
        "The verification code is invalid or has expired. Resend the SMS and enter the new code.",
    "承認対象：第{value0}版": "Version for approval: {value0}",
    "承認待ちの過去勤怠修正はありません": "No pending past attendance corrections",
    "承諾の文面（必須）": "Acceptance wording (required)",
    "招待を準備できません。名前・電話番号・配布URL・利用権限を確認してください。":
        "Could not prepare the invitation. Check the name, phone number, distribution URL, and access permissions.",
    "携帯電話番号またはパスワードを確認してください。": "Check your mobile phone number or password.",
    "支払日": "Payment day",
    "支払時期": "Payment timing",
    "支払条件": "Payment terms",
    "支払額（円）": "Payment amount (JPY)",
    "支給品": "Supplied items",
    "数量": "Quantity",
    "料率・適用月・情報元の閲覧": "View rates, effective month and sources",
    "新しいバージョンがあります": "New version available",
    "日付を選択してください": "Select a date",
    "日報の登録状況を確認しています": "Checking daily report registration status",
    "日報の登録状況を確認できません。保存内容は保持しています。":
        "Could not verify daily report registration status. Saved content is retained.",
    "早出 {value0}時間": "Early start: {value0} h",
    "昨日を先頭に、下へ向かって古い日付順です。最初の1週間分から、そのまま1か月分までスクロールできます。":
        "Yesterday appears first, followed by earlier dates below. Starting with the first week, scroll down to view up to one month.",
    "更新中...": "Updating...",
    "書類に保存": "Save to document",
    "最新の料率がある可能性があります。税率設定で「最新の公式料率を取得」を押して確認してください。":
        "Newer rates may be available. Select Fetch latest official rates in Tax rate settings to check.",
    "月固定給とは別です。残業・早出・夜勤・休日系の自動計算だけに使います。":
        "Separate from fixed monthly pay. Used only to calculate overtime, early-start, night-work and holiday premiums.",
    "月次 注文書": "Monthly purchase order",
    "月次 注文請書": "Monthly order acknowledgement",
    "有": "Yes",
    "有効にする": "Enable",
    "有無": "Yes / No",
    "有給 {value0}日目": "Paid leave day {value0}",
    "有給メモ": "Paid leave note",
    "期間を指定": "Specify period",
    "未検証": "Unverified",
    "未確定の勤務 {value0}日": "Unfinalized work: {value0} days",
    "未設定です。下の「第一パスワードを設定・変更」から保存できます。電話番号が未登録でも、利用可能な確認済みメールがあれば設定できます。":
        "Not configured. Use “Set or change first password” below to save one. You can set it without a registered phone number if you have an accessible, verified email address.",
    "未設定です。下の候補は、保存するまで日報に適用されません。":
        "Not set. The suggestions below will not apply to daily reports until saved.",
    "未設定（この月に適用する設定なし）": "Not set (no settings applicable this month)",
    "本人の退勤後に、休憩を除く実勤務時間を確認してください。":
        "After the person clocks out, check their actual working hours excluding breaks.",
    "本人プロフィールの誕生日で判定します。ここでは誕生日を表示・変更しません。":
        "Use the birth date in the person's profile. It is not displayed or changed here.",
    "本人確認して2通の復旧コードを送る": "Verify identity and send two recovery codes",
    "本人確認してこの端末を登録": "Verify identity and register this device",
    "本人確認して開く": "Verify identity and open",
    "本人確認を再確認しています": "Rechecking identity verification",
    "本人確認中...": "Verifying identity...",
    "本人負担の各月額・該当なしの0円・適用月を確認しました":
        "I have checked each monthly employee contribution, explicit zero amounts where not applicable, and the effective month",
    "本文なし": "No content",
    "本日の出勤を読み込めませんでした": "Could not load today's attendance",
    "本日の出勤記録はまだありません": "No attendance records for today yet",
    "検証記録": "Verification records",
    "次の100件を読み込む": "Load next 100",
    "残業 {value0}時間": "Overtime: {value0} h",
    "残業・早出・夜勤・休日の単価と計算式":
        "Overtime, early-start, night-work and holiday rates and formulas",
    "毎月の登録を停止しますか？": "Stop monthly registration?",
    "注文の文面": "Order wording",
    "注文書の入力・設定": "Purchase order entry and settings",
    "注文書の日付": "Purchase order date",
    "注文書の自動生成・初期文": "Purchase order automatic generation and default text",
    "注文書の設定": "Purchase order settings",
    "注文書を保存・印刷": "Save / Print purchase order",
    "注文請書の自動生成・初期文":
        "Order acknowledgement automatic generation and default text",
    "注文請書の設定": "Order acknowledgement settings",
    "無": "No",
    "特記事項": "Special notes",
    "現在のMaster専用パスワード": "Current Master-only password",
    "現在の検知対象への接触を観測": "Observed contact with a current monitored target",
    "現在の第2パスワード（初回本人確認）":
        "Current second password (initial identity verification)",
    "現場別の合意帳票": "Site-specific agreement documents",
    "現場別・双方確認済み": "Site-specific / Verified by both parties",
    "現場別合意を取得できませんでした": "Could not retrieve site-specific agreements",
    "現場責任者の最終確認まで保存されています。変更する場合は承認付き訂正が必要です。":
        "Saved through the site supervisor's final confirmation. Changes require an approved correction.",
    "現金比率（%）": "Cash share (%)",
    "生年月日をYYYY-MM-DDの正しい日付で入力してください":
        "Enter a valid birth date in YYYY-MM-DD format",
    "生年月日を入力してください": "Enter a birth date",
    "申請する": "Submit request",
    "申請はありません。": "No requests.",
    "申請を取り下げました": "Request withdrawn",
    "申請中…": "Submitting…",
    "発注金額の文面": "Order amount wording",
    "発注金額（円・必須）": "Order amount (JPY, required)",
    "登録PNGの使用をOFFにしました。": "Registered PNG disabled.",
    "登録の有無は取得できません（未設定・登録失敗を示すものではありません）。下の「第一パスワードを設定・変更」から保存できます。電話番号が未登録でも、利用可能な確認済みメールがあれば設定できます。":
        "Registration status could not be retrieved. This does not mean the password is unset or that registration failed. Use “Set or change first password” below to save one. You can set it without a registered phone number if you have an accessible, verified email address.",
    "登録会社": "Registered company",
    "登録内容を確認できませんでした。": "Could not verify registered details.",
    "登録済みのメールアドレスまたは本パスワードを確認してください。":
        "Check your registered email address or login password.",
    "登録済みの会社設定です。日報では候補を必要に応じて修正できます。":
        "These are saved company settings. Suggestions can be adjusted in the daily report as needed.",
    "登録結果を確認できません。再読み込みして確認してください。":
        "Could not verify registration result. Reload and check again.",
    "登録記録": "Registration records",
    "着手日": "Start date",
    "確認した会社印で承認": "Approve with the verified company seal",
    "確認した会社印で送信": "Send with the verified company seal",
    "確認しています…": "Checking…",
    "確認して元に戻す": "Review and restore",
    "確認して更新": "Review and update",
    "確認中...": "Checking...",
    "確認中…": "Checking…",
    "確認日の適用候補はありません": "No applicable suggestions for the review date",
    "確認日の適用候補：{value0}年 {value1}":
        "Applicable suggestions on review date: {value0} · {value1}",
    "社会保険・雇用保険・所得税資料":
        "Social insurance, employment insurance and income tax references",
    "祝日": "Public holiday",
    "端末のロックを解除": "Unlock device",
    "端末のロックを解除しました": "Device unlocked",
    "端末をロック": "Lock device",
    "端末をロックしました": "Device locked",
    "精算方法を設定": "Set settlement method",
    "組織アカウント認証": "Organization account authentication",
    "経費の管理者・承認担当として利用できる会社はありません。":
        "No companies are available to you as an expense administrator or approver.",
    "給与の版が変わっています。再読み込みして内容を確認してください。":
        "The payroll version has changed. Reload and review the content.",
    "給与下書きの事前確認ができませんでした。": "Could not complete the payroll draft pre-check.",
    "給与明細はまだ発行されていません": "No payslips have been issued yet",
    "給与明細書": "Payslip",
    "統合確認待ち": "Merge confirmation pending",
    "締結日": "Agreement date",
    "署名済みです。変更する場合は、日報の訂正と再署名が必要です。":
        "Signed. Changes require correction and new signatures on the daily report.",
    "自分の確認を登録しました。全確認者の確認後に完了します":
        "Your confirmation is saved. The process completes after all reviewers confirm.",
    "自社 {value0}": "Our company {value0}",
    "自社と下請けを分けて、現場ごとの出勤人数を確認できます。":
        "Check attendance counts by site, separating your company and subcontractors.",
    "自社・取引会社で共用（登録は1回）": "Shared with your company and client (register once)",
    "自社用": "For your company",
    "表示できる参加グループがありません。": "No joined groups are available to view.",
    "複数現場を回るルートへ出勤": "Clock in on a route visiting multiple sites",
    "角印を確認できません": "Could not verify company seal",
    "角印確認中": "Checking company seal",
    "計算式を変更": "Change formula",
    "計算用 1日基本ベース": "Daily base for calculation",
    "計算結果を確認": "Review calculation",
    "計算結果を確認中": "Checking calculation result",
    "計算結果未確認": "Calculation result unverified",
    "設定を確認できません": "Could not verify settings",
    "設定済み": "Configured",
    "設定済みです。ログインには保存した第一パスワードを使います。":
        "Configured. Use your saved first password to sign in.",
    "設定済み（{value0}に適用）": "Configured (applies to {value0})",
    "設定状況を確認できません": "Could not verify configuration status",
    "設定状況を確認中": "Checking configuration status",
    "許可": "Allow",
    "詳細設定": "Advanced settings",
    "認証アプリ": "Authenticator app",
    "認証サーバーの設定を読み込めないため、ログインや管理機能は開いていません。Macの実機準備スクリプトでSupabase設定を確認してから再起動してください。":
        "The authentication server settings could not be loaded, so sign-in and administration are unavailable. Check the connection settings in the device preparation script on the Mac, then restart.",
    "認証サーバーの設定を読み込めないため、ログインや管理機能は開いていません。管理者にWEB版の接続設定の確認を依頼し、設定が完了してからページを再読み込みしてください。":
        "The authentication server settings could not be loaded, so sign-in and administration are unavailable. Ask your administrator to check the web connection settings, then reload this page after setup is complete.",
    "認証・取得中…": "Authenticating and loading…",
    "認証処理に失敗しました。": "Authentication failed.",
    "誕生日の参照元：会社の未連携従業員登録":
        "Birth date source: company registration for an unlinked employee",
    "誕生日の参照元：会社管理の精算情報":
        "Birth date source: company-managed settlement information",
    "読み込み中…": "Loading…",
    "請書の入力": "Enter order acknowledgement",
    "請書の入力・設定": "Order acknowledgement entry and settings",
    "請書を保存・印刷": "Save / Print order acknowledgement",
    "請求の更新方式を確認できませんでした。保存済み数量の画面を表示します。退勤記録は保存済みです。":
        "Could not verify the billing update method. Showing saved quantities instead. Clock-out is already saved.",
    "請求数量を却下": "Reject invoice quantity",
    "請求数量を承認": "Approve invoice quantity",
    "請求書締切日（毎月）": "Monthly invoice closing day",
    "請負金額": "Contract amount",
    "費用の負担先を変える場合は「振り分け」を押します。":
        "Select Assign to change who bears the expense.",
    "資料・計算ルール確認済み": "References and calculation rules verified",
    "資料確認済み・計算ルール未確認": "References verified / Calculation rules unverified",
    "農林水産・清酒製造の事業": "Agriculture, forestry, fisheries and sake manufacturing",
    "退 {value0}": "Out {value0}",
    "退勤は記録済みです。日報を開けませんでした: {value0}":
        "Clock-out recorded. Could not open the daily report: {value0}",
    "退勤を確定": "Confirm clock-out",
    "退勤を確認しました": "Clock-out confirmed",
    "送信候補：第{value0}版（元の条件：第{value1}版）":
        "Version to send: {value0} (original terms: version {value1})",
    "通信状態と会社の適用条件を確認してください。税率設定で保存済みの値を確認できます。":
        "Check the connection and company eligibility. You can review saved values in Tax rate settings.",
    "連携なし": "Not connected",
    "連携済み": "Connected",
    "過去1か月": "Past month",
    "選択した{value0}日を有給へ勤務修正申請":
        "Request correction to paid leave for {value0} selected days",
    "選択した{value0}日を申請": "Submit {value0} selected days",
    "重要情報用パスワード（確認）": "Confirm password for sensitive information",
    "金額（円・手入力）": "Amount (JPY, manually entered)",
    "開き直してください。": "Reopen this screen.",
    "開始年月の設定を解除し、従来の月額{value0}円を使用します。確認対象年月は{value1}です。未確定給与は従来の固定額で再計算されます。過去の確定給与は変更しません。":
        "Clear the start month and use the previous monthly amount of JPY {value0}. The month under review is {value1}. Unfinalized payroll will be recalculated using the previous fixed amount. Past finalized payroll remains unchanged.",
    "雇用保険": "Employment insurance",
    "雇用保険料率": "Employment insurance rate",
    "非表示にする従業員だけチェックしてください": "Check only employees to hide",
    "（翌日）": " (next day)",

    // Complete English UI and manual review.
    "1日時間": "Hours per day",
    "90日以内に期限": "Expires within 90 days",
    "GPS基準位置 未登録": "GPS reference location not registered",
    "GPS基準位置 登録済み": "GPS reference location registered",
    "Masterダッシュボードを利用できません。": "The Master dashboard is unavailable.",
    "Master緊急復旧設定を利用できません。":
        "Master emergency recovery settings are unavailable.",
    "SKOへのログインが必要です。": "Log in to SKO to continue.",
    "Supabaseに接続されていません。": "Not connected to Supabase.",
    "Supabase接続が利用できません。": "The service connection is unavailable.",
    "{status}: {method} / {year}/{month}":
        "{status}: {method} / {year}/{month}",
    "{value0}\n\n金額は給料明細と同じ給与計算結果です。保存済みの計算結果は、現在の条件と照合できなくても読取専用で表示します。表示のための再登録・再計算は行わず、PDF・印刷・共有も同じ保存済み金額を使います。支給・控除カードの外にある「保険料を設定」から、加入条件・初回の平均月収・適用開始月を設定できます。入力した平均月収は2026年の一般被保険者の等級表で標準報酬月額へ換算します。既存設定を開いただけでは変更しません。{value1}{value2}":
        "{value0}\n\nAmounts use the same payroll calculation results as payslips. Saved results are shown read-only even when they cannot be checked against current conditions. Opening this display does not register or recalculate them. PDF, printing and sharing use the same saved amounts. Use Set insurance premiums outside the earnings and deductions cards to set eligibility, initial average monthly income and the effective month. The entered average is converted to standard monthly remuneration using the 2026 table for general insured persons. Opening existing settings does not change them.\n\n{value1}{value2}",
    "{value0} / {value1}件{value2}": "{value0} / {value1} items{value2}",
    "{value0} ・ {value1}\n{value2}": "{value0} · {value1}\n{value2}",
    "{value0} ・ {value1} ・ revision {value2}":
        "{value0} · {value1} · revision {value2}",
    "{value0} ／ {value1}年{value2}月{value3}":
        "{value0} / {value1}/{value2}{value3}",
    "{value0} ／ 合計 {value1}円": "{value0} / Total JPY {value1}",
    "{value0}　{value1}\n現在の総支給 {value2}\n現在の控除 {value3}\n現在の差引支給 {value4}\n\n保存済みの勤怠と対象月の料率で、この下書きだけを更新します。金額や版が変わった場合は内容を再確認してください。":
        "{value0} · {value1}\nCurrent gross pay: {value2}\nCurrent deductions: {value3}\nCurrent net pay: {value4}\n\nUpdate only this draft using saved attendance and the rates for the selected month. If amounts or the version have changed, review the content again.",
    "{value0}をまとめて保存・共有 ({value1}件)":
        "Save and share reports for {value0} ({value1} items)",
    "{value0}分から適用します。\n{value1}所得税：{value2}\n社会保険：{value3}\n扶養人数：{value4}人\n{value5}\n非課税支給額：{value6}円\n{value7}他項目で控除済みの社会保険料等：{value8}円\n\n対象の未確定給与を再計算します。{value9}を確認してください。確定済み給与は変更しません。":
        "Applies from {value0}.\n{value1}Income tax: {value2}\nSocial insurance: {value3}\nDependants: {value4}\n{value5}\nNon-taxable earnings: JPY {value6}\n{value7}Social insurance contributions already deducted elsewhere: JPY {value8}\n\nRecalculate the applicable unfinalized payroll. Check {value9}. Finalized payroll remains unchanged.",
    "{value0}分の修正を保存して給料明細へ反映します。{value1}確定済みの給料明細は変更しません。":
        "Save corrections for {value0} and apply them to payslips.{value1}\nFinalized payslips remain unchanged.",
    "{value0}回 / {value1}社 / {value2}人":
        "{value0} times / {value1} companies / {value2} people",
    "{value0}年度（6月〜翌5月）。\n{value1}\n\n{value2}\n確定給与・年度外の登録額は変更しません。":
        "Year {value0} (June to the following May).\n{value1}\n\n{value2}\nFinalized payroll and amounts registered outside this year remain unchanged.",
    "{value0}日 / {value1}{value2} / {value3}":
        "{value0} days / {value1}{value2} / {value3}",
    "{value0}月{value1}日": "{value0}/{value1}",
    "{value0}社へ現場データを送信しました": "Site data sent to {value0} companies",
    "「{value0}」は自社の現場データへ追加されません。":
        "“{value0}” will not be added to your company's site data.",
    "「{value0}」を参加者全員の一覧から削除します。メッセージ・ノート・アルバム・LINE取込の月別表などの関連データも削除されます。この操作は元に戻せません。{value1}":
        "Delete “{value0}” from every participant's list. Related messages, notes, albums and imported LINE monthly tables will also be deleted. This cannot be undone.{value1}",
    "「{value0}」を自社の現場データへ追加します。": "Add “{value0}” to your company's site data.",
    "この勤務実績を確認して保存": "Review and save this work record",
    "この期間の請求書はありません": "No invoices for this period",
    "この注文書を閲覧する権限がありません。":
        "You do not have permission to view this purchase order.",
    "この画面を閉じて、現在のアカウントから開き直してください。":
        "Close this screen and reopen it from your current account.",
    "この相手をブロックしますか？": "Block this person?",
    "さらに読み込む": "Load more",
    "すべての会社": "All companies",
    "すべての月": "All months",
    "すべての月・現場別": "All months, by site",
    "すべての月・選択した現場": "All months, selected site",
    "グループを削除しますか？": "Delete this group?",
    "サイン待ち": "Awaiting signature",
    "ピン留めを解除": "Unpin",
    "ブロックする": "Block",
    "ブロックを解除しますか？": "Unblock this person?",
    "ブロック中はこの相手とのやり取りを制限します。":
        "Blocking restricts communication with this person.",
    "マスターデバイス管理を利用できません。": "Master device management is unavailable.",
    "マスター機能設定を利用できません。": "Master feature settings are unavailable.",
    "メッセージを削除しますか？": "Delete this message?",
    "メール：{value0}": "Email: {value0}",
    "ルートの選択": "Select route",
    "ルートを変更": "Edit route",
    "ルートを更新しますか？": "Update this route?",
    "ルートを登録しますか？": "Register this route?",
    "ログインが必要です。": "Sign-in is required.",
    "ログイン状態が変わりました": "Login status has changed",
    "ログイン状態が変わりました。この画面を開き直してください。":
        "Your sign-in status has changed. Reopen this screen.",
    "ログイン状態を確認してください。": "Check your login status.",
    "一致する友達はいません。検索を消すと一覧へ戻ります。":
        "No matching friends. Clear the search to return to the list.",
    "一覧": "List",
    "一覧を再読み込み": "Reload list",
    "上位にピン留め": "Pin to top",
    "下請け・協力会社": "Subcontractor",
    "人工 {value0}・残業 {value1}・早出 {value2}・手当 {value3}\n{value4} {value5}":
        "Person-days {value0} / Overtime {value1} / Early start {value2} / Allowances {value3}\n{value4} {value5}",
    "人工合計": "Total person-days",
    "今回登録: {filename}": "Selected: {filename}",
    "任意保険証書": "Voluntary vehicle insurance certificate",
    "休日夜勤残業": "Holiday night shift overtime",
    "休日残業": "Holiday overtime",
    "休止する": "Pause",
    "会社別": "By company",
    "会社手当：{value0}": "Company allowances: {value0}",
    "会社手当：選択なし": "Company allowances: None selected",
    "作成記録": "Creation record",
    "作業報告のサインとは別に、各自の退勤後の実績を確認します。本人の確認・必要な時間がそろってから、責任者本人にサインしてもらいます。":
        "Review each person's final work record after clock-out, separately from the work-report signature. Once the employee has confirmed and the required times are available, ask the supervisor to sign in person.",
    "保存済": "Saved",
    "保存済みの請書・印影を再確認": "Recheck saved acknowledgement and seals",
    "保存済みグループ": "Saved groups",
    "保存版 {value0}": "Saved revision {value0}",
    "保存状態を確認中…": "Checking saved status…",
    "保留・一意な登録先が必要です": "Pending: a unique registration target is required",
    "候補あり・追加や訂正を確認": "Candidates found: review additions and corrections",
    "候補・まだ反映していません": "Candidate: not yet applied",
    "入力した内容を保存し、会社の角印を含む内容を確認します。":
        "Save your input and review the contents, including the company seal.",
    "入力待ち": "Awaiting input",
    "全件": "All",
    "全員の申請・振り分け": "All expense requests and allocations",
    "内容と金額（1円以上の整数）を確認してください。":
        "Check the details and amount (a whole number of at least 1 yen).",
    "内容を確認して登録": "Review and register",
    "内容変更による再承認": "Reapproval after changes",
    "再開する": "Resume",
    "写真{value0}": "Photo {value0}",
    "写真の変更は承認済みです。": "The photo change has been approved.",
    "写真変更：却下（登録内容は保持）": "Photo change: Rejected (registered details retained)",
    "写真変更：承認待ち": "Photo change: Pending approval",
    "写真変更：承認済み": "Photo change: Approved",
    "写真変更：状態を確認してください": "Photo change: Check status",
    "写真申請を送信しました。会社の管理者・承認担当者が「承認待ち」→「資格写真の承認待ち」で確認します。承認後に反映します。":
        "Photo request submitted. Your company's Administrator or approver can review it under Pending approvals > Qualification photo approvals. Changes apply after approval.",
    "写真申請：下書き取消済み": "Photo request: Draft cancelled",
    "出勤・退勤時間を確認してください。": "Check the clock-in and clock-out times.",
    "出勤先を選択してください。": "Select a work site.",
    "出勤方法を確認": "Check clock-in method",
    "出勤方法・車両選択を利用できません。":
        "Clock-in method and vehicle selection are unavailable.",
    "出勤時間と退勤時間を変えてください。": "Clock-in and clock-out times must be different.",
    "別名として登録": "Register as an alternative name",
    "利用者が変更されました。アルバムを開き直してください。":
        "The user has changed. Please reopen the album.",
    "削除対象の手当：{value0}。署名済みの会社共通手当の場合、この申請では削除できません。日報の修正・再署名が必要です。":
        "Allowance to delete: {value0}. A signed company-wide allowance cannot be deleted through this request. Correct and re-sign the daily report first.",
    "前のサインが残っています。再申請せず、編集を再開して新しいサインを登録します。":
        "The previous signature remains. Resume editing and register a new signature without submitting another request.",
    "前回の精算設定": "Previous reimbursement settings",
    "勤務先を確認": "Check work location",
    "勤務先選択を利用できません。": "Work location selection is unavailable.",
    "勤務区分を選んでください": "Select a work category",
    "勤務実績を確認済み": "Work record reviewed",
    "勤務実績・手当の確認は日報のサインと別に行います。未確認を0とせず、本人が内容を確認して保存してください。":
        "Review work records and allowances separately from the daily report signature. Unreviewed values do not mean zero; review and save your own details.",
    "勤務日を確認してください。": "Check the work date.",
    "勤怠から下書きを作成": "Create draft from attendance",
    "勤怠管理での確認が必要です。": "Review in Attendance management is required.",
    "区分未設定": "Category not set",
    "協力会社（相手の出勤を受け取る）": "Subcontractor (receive their attendance)",
    "印影日付：{value0}": "Seal date: {value0}",
    "印影表示日付の変更": "Change displayed seal date",
    "原文なし": "No original text",
    "参考請求額：数量の確認が必要です": "Estimated invoice amount: quantity review required",
    "収集記録の接続・再認証・提供状態が未準備か失効しています。安全確認済みや記録なしという意味ではありません。":
        "The connection, reauthentication, or availability of collection records is not ready or has expired. This does not mean a safety check passed or that there are no records.",
    "取り下げ": "Withdrawn",
    "取り下げ（削除済み）": "Withdrawn (deleted)",
    "取引会社（自社の出勤を送る）": "Client (send our attendance)",
    "取引先を入力してください": "Enter a Client",
    "取引先を選択": "Select Client",
    "受信中": "Receiving",
    "古い": "Older",
    "同じ作成を再送": "Retry the same creation",
    "同じ保存を再送": "Retry the same save",
    "同じ内容を再送": "Resend the same contents",
    "同じ写真申請の送信を確認しました。承認待ちです。":
        "Submission of the same photo request is confirmed. Approval is pending.",
    "同じ登録を再送": "Retry the same registration",
    "名前未登録": "Name not registered",
    "名字": "Surname",
    "名字は本人が入力し、承認時に固定します。過去の印影と承認履歴は変更しません。未設定の印影は従来の表示を保持します。":
        "Enter your own surname; it is fixed when you approve. Past seals and approval history remain unchanged. Unconfigured seals keep their existing display.",
    "名字を明示入力してください。プロフィールの氏名と過去の承認印は変更しません。":
        "Enter your surname explicitly. Your profile name and past approval seals are unchanged.",
    "土": "Sat",
    "変更結果を確認できません。同じ変更の再確認か、履歴の再読み込みをしてください。":
        "Could not verify the change result. Verify the same change again or reload the history.",
    "夜勤残業": "Night shift overtime",
    "夜間時間": "Night work hours",
    "実勤務時間を確認": "Check actual working hours",
    "対象の会社または従業員を確認してください。": "Check the company or employee.",
    "対象の日報を取得できませんでした。再読み込みしてください。":
        "Could not retrieve the daily report. Please reload.",
    "対象期間": "Billing period",
    "履歴小計を保存": "Save historical subtotal",
    "工事内容を入力し、登録済み協力会社を選んでください。":
        "Enter the work details and select a registered Subcontractor.",
    "工事名称未設定": "Project name not set",
    "差し戻し済み": "Returned for correction",
    "年": "Year",
    "年間プレビュー": "Annual preview",
    "年間メール送信": "Email annual documents",
    "年間保存": "Save annual documents",
    "年間印刷": "Print annual documents",
    "役割・職種：{value0}": "Role / Job type: {value0}",
    "手動設定済み": "Manually configured",
    "手動調整（円）": "Manual adjustment (JPY)",
    "承認して請書を送る": "Approve and send acknowledgement",
    "承認中…": "Approving…",
    "承認印に表示する名字": "Surname shown on approval seal",
    "承認取消": "Cancel approval",
    "承認待ちの現場変更申請はありません": "No site change requests awaiting approval",
    "承認後に振り分け": "Allocate after approval",
    "承認機能を利用できません。": "Approvals are unavailable.",
    "承認済み・請書の処理を確認": "Approved: check acknowledgement processing",
    "担当設定の保存結果を再読み込みで確認してください。":
        "Reload to verify whether the assignee settings were saved.",
    "担当設定を取得できません。再読み込みしてください。":
        "Could not retrieve the assignee settings. Please reload.",
    "拒否する": "Decline",
    "指定されたグループを表示できません。参加権限を確認してください。":
        "Cannot display the specified group. Check your membership permissions.",
    "振り分け先": "Allocation destination",
    "採用した項目だけ保存": "Save selected items only",
    "採用予定・保存で反映": "Selected: apply on save",
    "接続・権限を確認できません。再度開いてください。":
        "Could not verify the connection or permissions. Please reopen this screen.",
    "接続・権限を確認できません。表示できない状態です。":
        "Could not verify the connection or permissions. The information cannot be displayed.",
    "支払済みの設定には承認・振り分け機能の更新が必要です。管理者へ確認してください。":
        "The approval and allocation features must be updated before marking items as paid. Check with your administrator.",
    "数量 / 人工": "Quantity / Person-days",
    "整数を入力してください": "Enter a whole number",
    "新しい": "Newer",
    "新しい日報へ（右スライド）": "Next report (swipe right)",
    "新しい資格を作りますか？": "Create a new qualification?",
    "新規資格として確認": "Review as a new qualification",
    "新規資格を作成": "Create new qualification",
    "既存資格にまとめますか？": "Merge into an existing qualification?",
    "既存資格の別名候補として確認":
        "Review as an alternative name for an existing qualification",
    "日付 (YYYY/MM/DD)": "Date (YYYY/MM/DD)",
    "日報の登録や承認後は、一覧を再読み込みしてください。":
        "Reload the list after registering or approving daily reports.",
    "日報の確定処理は準備中です。管理者に確認してください。":
        "Daily report finalization is not ready. Contact an Administrator.",
    "日報修正申請": "Daily report change request",
    "早出時間（仮）を確認": "Review provisional early-start hours",
    "明細名": "Line item",
    "更新結果を確認してください。保留操作があれば同じ操作を再確認できます。":
        "Check the update result. If an operation is pending, you can verify the same operation again.",
    "更新結果を確認できませんでした。保存先の状態を確認してください。":
        "Could not verify the update result. Check the state at the save destination.",
    "最も古い日報": "Oldest report",
    "最も新しい日報": "Newest report",
    "最初に資格マスターを追加してください。": "Add qualification master data first.",
    "最新の一覧を確認できません。再読み込みしてください。":
        "Could not retrieve the latest list. Please reload.",
    "月間表を保存": "Save monthly table",
    "有効期限は発行から15分です。": "Valid for 15 minutes after issue.",
    "有効期限：{value0}": "Expires: {value0}",
    "有給申請の承認を利用できません。": "Paid leave request approval is unavailable.",
    "有給申請を利用できません。": "Paid leave requests are unavailable.",
    "期限 {value0}": "Expires {value0}",
    "期限 {value0}/{value1}/{value2}": "Expires {value0}/{value1}/{value2}",
    "期限なし": "No expiry date",
    "木": "Thu",
    "未保存の変更があります": "Unsaved changes",
    "未保存の変更があります・保存して月を切り替え": "Unsaved changes: save before changing month",
    "未入力": "Not entered",
    "未承認": "Not approved",
    "未承認の印影は表示されません": "Unapproved seals are not shown",
    "未振り分け": "Unallocated",
    "未振り分け・内容を確認": "Not allocated: review details",
    "本人の勤務実績は未確認です": "Your work record has not been reviewed",
    "正式請求書の下書きを作成": "Create official invoice draft",
    "残業合計": "Total overtime",
    "残業時間（仮）を確認": "Review provisional overtime hours",
    "氏名未登録": "Name not registered",
    "氏名：{value0}": "Name: {value0}",
    "水": "Wed",
    "法定福利費相当（%）": "Statutory welfare expenses (%)",
    "注文書": "Purchase order",
    "注文書の保存状態を確認できません。通知一覧から確認してください。":
        "Cannot verify the purchase order's saved status. Check the notification list.",
    "注文書の原本・共有確認": "Purchase order original and sharing review",
    "注文書を入力": "Enter purchase order",
    "注文請書を確認・添付": "Review and attach order acknowledgement",
    "準備中": "Not yet available",
    "火": "Tue",
    "照合して保存した月間表から、その月の単価設定と請求書へ進みます。":
        "From the reconciled and saved monthly table, proceed to that month's rate settings and invoices.",
    "現在: {value0}\n最新: {value1}\n\n{value2}":
        "Current: {value0}\nLatest: {value1}\n\n{value2}",
    "現在の読取数量による参考請求額 {value0}円":
        "Estimated invoice amount from current recognized quantities: JPY {value0}",
    "現場データを承認しますか？": "Approve this site data?",
    "現場データを拒否しました": "Site data rejected",
    "現場データを拒否しますか？": "Reject this site data?",
    "現場データを追加しました": "Site data added",
    "現場共有の承認画面を利用できません。": "Site sharing approvals are unavailable.",
    "現場写真{value0}": "Site photo {value0}",
    "現場写真{value0}を登録しますか？": "Register site photo {value0}?",
    "現場名を入力してください": "Enter the site name",
    "現場変更の承認画面を利用できません。": "Site change approvals are unavailable.",
    "現場変更を差し戻しました": "Site change returned for correction",
    "現場変更を承認しました": "Site change approved",
    "理由を記録して勤務実績を確認": "Record a reason and review work records",
    "申請できませんでした。申請や日報が更新された場合は再読み込みしてください。":
        "Could not submit the request. Reload if the request or daily report has been updated.",
    "申請は登録済みですが、履歴を再読み込みできませんでした。再申請せず、この画面を再読み込みしてください。":
        "The request is registered, but the history could not be reloaded. Reload this screen without submitting again.",
    "申請・利用月ごとの履歴": "History by submission and usage month",
    "申請先を確認できません。再読み込みしてください。":
        "Could not verify the recipient of the request. Please reload.",
    "申請履歴を確認できません。再読み込みしてください。":
        "Could not retrieve the request history. Please reload.",
    "発注金額（総額）：{value0}円": "Total order amount: JPY {value0}",
    "発注金額（総額）：未設定（送信できません）": "Total order amount: Not set (cannot send)",
    "登録済みの資格写真へ申請内容を反映します。":
        "Apply the request to the registered qualification photos.",
    "登録済みの資格写真をすべて削除する申請を承認します。":
        "Approve the request to delete all registered qualification photos.",
    "監視記録を取得できません。認証・権限・接続を確認してください。":
        "Could not retrieve monitoring records. Check authentication, permissions, and the connection.",
    "確認した勤務実績を保存してサインへ": "Save reviewed work records and continue to signature",
    "確認して返信を再開": "Confirm and resume the reply",
    "確認済み勤務実績の状態を確認できません。サインせず管理者に確認してください。":
        "Cannot verify the reviewed work records. Do not sign; contact an Administrator.",
    "確認用・未承認": "For review: not approved",
    "確認者 {value0} ・ {value1}": "Reviewer {value0} / {value1}",
    "社員・作業員を登録すると資格を紐づけられます。":
        "Register employees or workers to link qualifications.",
    "管理者を保存": "Save Administrators",
    "管理者・経費の承認担当": "Administrators and expense approvers",
    "管理者用現場データを利用できません。": "Administrator site data is unavailable.",
    "範囲未確認": "Scope not verified",
    "精算予定": "Scheduled reimbursement",
    "経費一覧を取得できません。再読み込みしてください。":
        "Could not retrieve the expense list. Please reload.",
    "経費申請に接続できません。": "Could not connect to expense requests.",
    "給与調整を利用できません。": "Payroll adjustments are unavailable.",
    "編集を開始してサインを取り直す": "Start editing and collect new signatures",
    "編集開始の結果を確認します。再申請せず、編集を再開してください。":
        "Check the result of starting editing. Resume editing without submitting another request.",
    "署名して出勤を申請": "Sign and submit attendance",
    "自分が送信したメッセージだけ削除できます。": "You can delete only messages you sent.",
    "自分の経費申請": "My expense requests",
    "自分の資格を登録しました": "Your qualification was registered",
    "自動 ¥{value0}　式: {value1}　（0なら自動 / 1円以上なら直接入力優先）":
        "Automatic: JPY {value0} / Formula: {value1} (0: automatic; JPY 1 or more: entered amount takes priority)",
    "自動候補・確認してください": "Automatic candidate: review required",
    "自宅": "Home address",
    "自賠責保険": "Compulsory vehicle liability insurance",
    "要確認・未設定": "Review required: not set",
    "解除する": "Unblock",
    "解除後は再びメッセージを送受信できます。":
        "After unblocking, messages can be sent and received again.",
    "計算対象日なし": "No eligible calculation dates",
    "記録を取得できません。権限・認証・接続を確認してください。再表示には新しい再認証が必要です。":
        "Could not retrieve the records. Check permissions, authentication, and the connection. Reauthenticate again to display them.",
    "証明書 {number}": "Certificate {number}",
    "読み取りなし / 設定なし": "No recognized data / No settings",
    "読み取りルールを保存": "Save reading rules",
    "読取数量の参考請求額 {value0}円":
        "Estimated invoice amount from recognized quantities: JPY {value0}",
    "請書を相手先に保管済み": "Acknowledgement stored with the other party",
    "請求先": "Bill to",
    "請求対象の勤務・経費がありません。": "No work or expenses to invoice.",
    "請求数量の承認を利用できません": "Billing quantity approval is unavailable",
    "請求数量を確認": "Review billing quantities",
    "請求書PDFプレビュー": "Invoice PDF preview",
    "請求書はこの月の確認済み全員分を作成します。":
        "Invoices include all reviewed people for this month.",
    "請求書を確認できません。作成記録は保持しています。":
        "Cannot verify the invoice. The creation record is retained.",
    "請求書を読み込めませんでした": "Could not load invoices",
    "請求書設定を利用できません。": "Invoice settings are unavailable.",
    "請求金額：数量の確認が必要です": "Invoice amount: quantity review required",
    "請求額は未確定です": "Invoice amount unconfirmed",
    "責任者サインで確認する内容": "Details to confirm with the supervisor's signature",
    "責任者サインの前に確認が必要です": "Review required before the supervisor signs",
    "資格情報を登録し、資格証を申請しました。":
        "Qualification details registered and certificate submitted for approval.",
    "資格申請を却下しますか？": "Reject this qualification request?",
    "資格申請を承認しますか？": "Approve this qualification request?",
    "資格登録ボタンから保有資格を追加できます。":
        "Use Register qualification to add qualifications you hold.",
    "車両の選択": "Select vehicle",
    "車両を変更": "Edit vehicle",
    "車両を更新しますか？": "Update this vehicle?",
    "車両を登録しますか？": "Register this vehicle?",
    "車両・ルート情報を利用できません。": "Vehicle and route information is unavailable.",
    "車検証": "Vehicle registration certificate",
    "辞退済み": "Declined",
    "退勤原本の確認が必要です": "Clock-out source record review required",
    "退勤日報からの請求更新を確認できませんでした。保存済み請求書を表示します。再読み込みしてください。":
        "Could not verify the invoice update from the clock-out report. Showing the saved invoice. Please reload.",
    "通常勤務は、日報の保存・サインと現場の取引会社を確認してください。ルート勤務は、取引会社ごとの請求数量を申請し、数量・単価の承認を確認してください。出勤・退勤の確定だけでは、これらの手続きは完了しません。":
        "For regular work, check the saved and signed daily report and the site's Client. For route work, submit billing quantities per Client and check quantity and rate approval. Finalizing clock-in and clock-out alone does not complete these steps.",
    "通知の車両": "Vehicle from notification",
    "通知音をOFF": "Turn notification sounds off",
    "通知音をON": "Turn notification sounds on",
    "進行中": "In progress",
    "過去の注文書・請書": "Past purchase orders and acknowledgements",
    "過去勤怠の修正を利用できません。": "Past attendance corrections are unavailable.",
    "過去勤怠の修正承認を利用できません。":
        "Approval of past attendance corrections is unavailable.",
    "選択した{value0}人×{value1}日の出勤、有給、日報行を直接削除します。\n出勤印のない人も選択日の削除範囲に含まれます。\n従業員：{value2}\n日付：{value3}":
        "Directly delete attendance, paid leave and daily report rows for {value0} selected people across {value1} days.\nPeople without attendance markers are also included for the selected dates.\nEmployees: {value2}\nDates: {value3}",
    "選択した{value0}社へ送信": "Send to {value0} selected companies",
    "金": "Fri",
    "金額を確認して請求書を作成": "Review amounts and create invoices",
    "金額候補": "Suggested amount",
    "長押しで追放": "Press and hold to remove from group",
    "電話：{value0}": "Phone: {value0}",
    "領収書を取得できません。カメラ・写真の許可と画像（10MB以内のJPEG／PNG）を確認してください。":
        "Could not retrieve the receipt. Check camera and photo permissions and ensure the image is JPEG or PNG, no larger than 10 MB.",

    // Complete English UI and manual review.
    "070 / 080 / 090から始まる携帯電話番号を入力してください。":
        "Enter a mobile phone number starting with 070, 080, or 090.",
    "3 MB以下の様式画像を選んでください。": "Choose a form image no larger than 3 MB.",
    "5MB以下のUTF-8 LINE書き出しテキストを選択してください。":
        "Select a UTF-8 LINE text export of 5 MB or less.",
    "6MiB以内の顔写真画像を1枚選択してください。":
        "Select one portrait photo no larger than 6 MiB.",
    "6MiB以内の顔写真画像を1枚選択してください。PDFは登録できません。":
        "Select one portrait photo no larger than 6 MiB. PDF files cannot be registered.",
    "8文字以上のパスワードを入力してください。": "Enter a password with at least 8 characters.",
    "Appleでログイン（準備中）": "Sign in with Apple (coming soon)",
    "Appleによるログインは準備中です。": "Sign in with Apple is coming soon.",
    "Appleの本人確認が時間切れになりました。もう一度お試しください。":
        "Apple identity verification timed out. Please try again.",
    "Appleの本人確認を完了できませんでした。": "Could not complete Apple identity verification.",
    "Appleの本人確認を進めています。": "Apple identity verification is in progress.",
    "Appleの本人確認を開始できませんでした。": "Could not start Apple identity verification.",
    "Appleログインは準備中です。": "Sign in with Apple is coming soon.",
    "Appleログインを確認できませんでした。": "Could not verify Apple sign-in.",
    "Apple追加を完了できませんでした。現在のログイン方法を保持して、提供状態を再確認してください。":
        "Could not finish adding Apple. Your current sign-in method has been kept. Check availability again.",
    "Apple連携の応答を確認できませんでした。再送せずログイン状態を確認してください。":
        "Could not verify the Apple connection response. Do not resend; check your login status.",
    "Apple連携を確認できませんでした。連携状況を再確認してください。":
        "Could not verify the Apple connection. Check its status again.",
    "Face ID / Touch IDで開く": "Open with Face ID / Touch ID",
    "Face ID / Touch IDを使って開く": "Open using Face ID / Touch ID",
    "Googleログインを完了できませんでした。もう一度お試しください。":
        "Could not complete Google sign-in. Please try again.",
    "Googleログインを開けませんでした。": "Could not open Google sign-in.",
    "JPEG・PNG・GIF・WebP・HEIC・HEIFの写真を選択してください。":
        "Choose a JPEG, PNG, GIF, WebP, HEIC, or HEIF photo.",
    "LINEのグループを読み込めませんでした。": "Could not load LINE groups.",
    "LINEトークを読み込めませんでした。再読み込みしてください。":
        "Could not load LINE conversations. Please reload.",
    "LINE追加機能の設定を読み込めませんでした。":
        "Could not load settings for additional LINE features.",
    "Masterでログインしてください。": "Log in with a Master account.",
    "Master権限と接続を確認してください。": "Check Master permissions and the connection.",
    "PDFを選択できませんでした。ファイルを確認してください。":
        "Could not select the PDF. Check the file.",
    "PDFを開けませんでした。再度お試しください。": "Could not open the PDF. Please try again.",
    "SKO IDはSKO-に続けて英数字4〜20文字で入力してください。":
        "Enter an SKO ID beginning with SKO- followed by 4 to 20 letters or numbers.",
    "SKO IDを変更できませんでした。": "Could not change the SKO ID.",
    "SKO ID管理・紹介記録": "SKO ID management and referral records",
    "SKO管理者から届いた登録承認コードを入力してください。":
        "Enter the registration approval code sent by the SKO administrator.",
    "SKO連携なし": "Not connected to SKO",
    "SMSの6桁コードを確認してください。": "Check the six-digit SMS code.",
    "SMS作成画面を開けませんでした。共有ボタンをご利用ください。":
        "Could not open the SMS composer. Please use the share button.",
    "SMS確認を中止しました。電話番号は未確認のままです。":
        "SMS verification was cancelled. Your phone number remains unverified.",
    "SMS送信済み": "SMS sent",
    "URLを保存": "Save URL",
    "{value0} の {value1} について、現在の選択：{value2}\n管理現場：{value3} / 会社契約：{value4}\n\n計算に使う設定を選んでください。":
        "Current selection for {value1} at {value0}: {value2}\nManaged site: {value3} / Company contract: {value4}\n\nChoose the settings to use for calculations.",
    "{value0} は取引会社・協力会社の両方に登録されています。削除すると両方の一覧から消え、契約設定も削除されます。":
        "{value0} is registered as both a client and a subcontractor. Deleting it removes it from both lists and deletes its contract settings.",
    "{value0} を削除します。関連する契約設定も削除されます。":
        "Delete {value0}. Related contract settings will also be deleted.",
    "{value0}さん、初期ログインできました": "{value0}, your initial sign-in was successful",
    "{value0}さんの本人情報を送信しました":
        "Personal information for {value0} has been submitted",
    "{value0}さんの本登録に必要な情報を入力してください。入力完了後、管理者と承認担当者へ本登録通知が届きます。":
        "Enter the information required to complete registration for {value0}. Once completed, the administrator and approvers will receive a registration notification.",
    "{value0}さんを{value1}として本登録します。":
        "Complete registration for {value0} as {value1}.",
    "{value0}をカメラで撮影": "Take a photo of {value0}",
    "{value0}を元の登録IDで復元します。提出済みデータと履歴を引き継ぎ、本人への表示はオフで戻します。":
        "Restore {value0} using the original registration ID. Submitted data and history will be retained, and visibility to the person will be turned off.",
    "{value0}を写真から選ぶ": "Choose {value0} from photos",
    "{value0}を管理一覧と選択候補から削除します。提出済みデータ・添付・履歴・送信済みデータは保持します。{value1}":
        "Remove {value0} from the management list and selection options. Submitted data, attachments, history, and previously sent data will be kept. {value1}",
    "{value0}を開くための第2パスワードを初回だけ設定します。通常ログイン用の本パスワードとは別にしてください。":
        "Set a second password for opening {value0}. You only need to set it once. Use a different password from your normal login password.",
    "{value0}名の承認が完了し、社員個人情報へ反映しました。":
        "Approval completed for {value0} people and reflected in employee personal information.",
    "{value0}（使用停止）": "{value0} (disabled)",
    "{value0}（現在）": "{value0} (current)",
    "④ ログイン": "④ Sign in",
    "④ 会社の関係を確認": "④ Confirm company relationship",
    "このアカウントの既存の会社登録を確認できません。登録済みのGoogleアカウントか確認してください。":
        "Could not verify the existing company registration for this account. Check that you are using the registered Google account.",
    "このアプリでは従業員の初回ログインを利用できません。配布された最新版を確認してください。":
        "This app does not support initial employee sign-in. Check the latest distributed version.",
    "このデータは保存済みです。": "This data has already been saved.",
    "この変更を承認しますか？": "Approve this change?",
    "この変更を拒否しますか？": "Reject this change?",
    "この書類変更は承認できません。": "This document change cannot be approved.",
    "この社員の提出を免除": "Exempt this employee from submission",
    "この電話番号の従業員はすでに登録されています。":
        "An employee with this phone number is already registered.",
    "カメラ・写真・ファイル": "Camera, photos, and files",
    "サイン一覧と他データは分けて送信してください。":
        "Send signature lists separately from other data.",
    "サイン一覧を利用できません。": "Signature lists are unavailable.",
    "サイン待ちの日報を取得できません。再読み込みしてください。":
        "Could not retrieve reports awaiting signature. Please reload.",
    "パスワードを入力して本人確認してください。": "Enter your password to verify your identity.",
    "ピンチ操作で拡大・縮小できます": "Pinch to zoom in or out",
    "プロフィールを保存しました": "Profile saved",
    "プロフィールを利用できません。": "The profile is unavailable.",
    "プロフィールを取得できません。ログイン状態を確認して再読み込みしてください。":
        "Could not retrieve your profile. Check your login status and reload.",
    "プロフィール写真は10MB以内にしてください。":
        "Your profile photo must be no larger than 10 MB.",
    "マスター権限と取込設定を確認してください。": "Check Master permissions and import settings.",
    "メールアドレスでログイン": "Sign in with email",
    "メールアドレスを確認してください。": "Check your email address.",
    "メールログインは現在準備中です。": "Email sign-in is currently coming soon.",
    "ユーザー": "User",
    "ログアウト状態を確認しています。": "Checking logout status.",
    "ログアウト状態を確認できません。": "Could not verify logout status.",
    "ログインが変更されました。書類の画面を開き直してください。":
        "The login has changed. Reopen the document screen.",
    "ログインが変更されました。書類一覧を開き直してください。":
        "The login has changed. Reopen the document list.",
    "ログインへ戻る": "Back to sign-in",
    "ログインを確認してください。": "Check your login.",
    "ログイン・会社の状態が変わりました。": "The login or company status has changed.",
    "ログイン・会社・書類の状態が変わりました。":
        "The login, company, or document status has changed.",
    "ログイン・会社・現場の状態が変わりました。保存状態から確認してください。":
        "The login, company or site has changed. Check saved status first.",
    "ログイン・会社・現場を確認して開き直してください。":
        "Check your login, company and site, then reopen this screen.",
    "ログイン中の本人の情報を確認できません。":
        "Could not verify the information of the signed-in user.",
    "ログイン切替の状態を確認してください。自動再送や元の資格情報への復元は行いません。":
        "Check the status of the login switch. It will not be resent automatically, and the original credentials will not be restored.",
    "ログイン情報が変わりました。再読み込みしてください。":
        "Login information has changed. Please reload.",
    "ログイン情報が変わりました。友達一覧を開き直してください。":
        "Login information has changed. Reopen Friends.",
    "ログイン情報が変更されました": "Login information has changed",
    "ログイン情報が変更されました。": "Login information has changed.",
    "ログイン情報が変更されました。同じ項目を再確認してください。":
        "Login information has changed. Check the same item again.",
    "ログイン情報が変更されました。画面を開き直してください。":
        "Login information has changed. Reopen this screen.",
    "ログイン情報を確認できません。画面を開き直してください。":
        "Could not verify login information. Reopen this screen.",
    "ログイン方法の提供状態を確認できません。": "Could not verify sign-in method availability.",
    "ログイン状態が変わったため送信を中断しました。入力内容は保持しています。":
        "Sending was stopped because the login status changed. Your input has been kept.",
    "ログイン状態が変わりました。もう一度確認してください。":
        "Login status has changed. Please check again.",
    "ログイン状態が変わりました。会社データを開き直してください。":
        "Login status has changed. Reopen the company data.",
    "ログイン状態が変わりました。再読み込みしてください。": "Login status has changed. Please reload.",
    "ログイン状態が変わりました。初回登録を開き直してください。":
        "Login status has changed. Reopen initial registration.",
    "ログイン状態が変わりました。設定を開き直してください。": "Login status has changed. Reopen settings.",
    "ログイン状態が残っています。会社登録を確認できない場合は、新規登録をせずサポートへ確認してください。":
        "You are still signed in. If your company registration cannot be verified, contact support without registering again.",
    "ログイン状態と追加機能の設定を確認してください。":
        "Check login status and additional-feature settings.",
    "ログイン状態の確認を完了できませんでした。再ログインして確認してください。":
        "Could not finish checking login status. Sign in again and check.",
    "ログイン状態または画面の状態が変わりました。入力内容を確認して再度お試しください。":
        "The login or screen state has changed. Check your input and try again.",
    "ログイン状態を確認しています。": "Checking login status.",
    "ログイン状態を確認できません。アプリを開き直してください。":
        "Could not verify login status. Reopen the app.",
    "ログイン状態を確認できません。ログイン後に再読み込みしてください。":
        "Could not verify login status. Sign in and reload.",
    "ログイン状態を確認できません。画面を開き直してください。":
        "Cannot verify login status. Reopen this screen.",
    "ログイン状態を確認できませんでした。": "Could not verify login status.",
    "ログイン用の本パスワードで本人確認した後、2分以内に新しい第2パスワードを設定してください。":
        "After verifying your identity with your login password, set a new second password within two minutes.",
    "ログイン用パスワードを忘れた場合": "Forgot your login password?",
    "一般公開：OFF": "Public access: OFF",
    "一般公開：ON": "Public access: ON",
    "下書きを保存できませんでした。": "Could not save the draft.",
    "今回は更新しませんか？": "Skip this update?",
    "他の操作で写真が変更されました。再読み込みしてください。":
        "The photo was changed by another operation. Please reload.",
    "代表者の設定を利用できません。時間をおいて開き直してください。":
        "Representative settings are unavailable. Wait a while and reopen this screen.",
    "代表者の電話番号が未登録です。次の画面で入力できます。":
        "The representative’s phone number is not registered. You can enter it on the next screen.",
    "代表者を登録する会社を選択してください。":
        "Select the company for which to register a representative.",
    "代表者名は80文字以内で入力してください。":
        "Enter the representative’s name in no more than 80 characters.",
    "会社への所属を確認できません。": "Could not verify company membership.",
    "会社への所属状態が変わりました。": "Company membership status has changed.",
    "会社またはログイン情報が変更されました。再読み込みしてください。":
        "Company or login information has changed. Please reload.",
    "会社を確認してください。": "Check the company.",
    "会社データを利用できません。": "Company data is unavailable.",
    "会社データを取得できません。ログイン状態を確認してください。":
        "Could not retrieve company data. Check your login status.",
    "会社データを読み込めませんでした。": "Could not load company data.",
    "会社データを開き直してください。": "Reopen the company data.",
    "会社・本人情報を登録して次へ":
        "Register company and personal information, then continue",
    "会社代表者の設定を確認できません。": "Could not verify company representative settings.",
    "会社名を入力してください。": "Enter a company name.",
    "会社情報が更新されました。入力内容を確認して読み込み直してください。":
        "Company information has been updated. Check your input and reload.",
    "会社情報が見つかりません。": "Company information was not found.",
    "会社情報を更新しますか？": "Update company information?",
    "会社接続を承認しますか？": "Approve the company connection?",
    "会社接続を拒否しますか？": "Reject the company connection?",
    "会社提出書類": "Company submission documents",
    "会社提出書類は管理者のみ操作できます。":
        "Only administrators can manage company submission documents.",
    "会社提出書類を編集": "Edit company submission documents",
    "会社提出書類を追加": "Add company submission documents",
    "会社間データ受渡しを利用できません。": "Company-to-company data transfer is unavailable.",
    "会社間送信を利用できません。": "Company-to-company sending is unavailable.",
    "作成できませんでした。連携先と権限を確認してください。":
        "Could not create the item. Check the connection target and permissions.",
    "作成結果を確認できませんでした。同じ作成を再送するか、再読み込みしてください。設定・経費変更時はプレビューをやり直してください。":
        "Could not verify creation. Retry the same creation or reload. If settings or expenses change, generate a new preview.",
    "保存された申請が変わりました。": "The saved request has changed.",
    "保存しますか": "Save?",
    "保存を確認できません。再送せず変更結果を確認してください。":
        "Could not verify the save. Do not resend; check the change result.",
    "保存を確認できませんでした。同じ内容で再送するか、再読み込みして元データを確認してください。":
        "Could not verify the save. Retry with the same contents, or reload and check the source data.",
    "保存中": "Saving",
    "保存条件を確認してください。": "Check the save conditions.",
    "保存済みの写真は保持します。複数写真の準備後に追加してください。":
        "Saved photos will be kept. Prepare multiple photos, then add them.",
    "保存済みの取込データを確認できません。権限・接続を確認して再読み込みしてください。":
        "Cannot verify saved imported data. Check permissions and the connection, then reload.",
    "保存済みグループを確認できません。画面を開き直してください。":
        "Cannot verify saved groups. Reopen this screen.",
    "保存済みデータを取得できません。対象グループの権限と接続を確認してください。":
        "Could not retrieve saved data. Check group permissions and the connection.",
    "保存済み写真の情報が変更されています。再読み込みしてください。":
        "Saved photo information has changed. Please reload.",
    "保存済み写真は変更しません。": "Saved photos will not be changed.",
    "保存済み履歴・Master権限・接続を確認してください。":
        "Check saved history, Master permissions and the connection.",
    "保存状態が変わりました。一覧へ戻って再読み込みしてください。":
        "Saved status has changed. Return to the list and reload.",
    "保存状態はまだ確定できません。再送せず、もう一度確認してください。":
        "Saved status is not yet confirmed. Check again without resending.",
    "保存状態を確認しています。": "Checking saved status.",
    "保存状態を確認できません。再実行せず記録を保持しています。":
        "Cannot verify saved status. The record is retained without repeating the operation.",
    "保存状態を確認できません。再送せず照会してください。":
        "Cannot verify saved status. Check it without resending.",
    "保存状態を確認できません。画面を開き直してください。":
        "Cannot verify saved status. Reopen this screen.",
    "保存状態を確認できません。記録は保持しています。":
        "Cannot verify saved status. The record is retained.",
    "保存結果の確認が必要です。": "The save result needs to be verified.",
    "保存結果を照会できません。接続を確認してから、もう一度照会してください。":
        "Could not check the save result. Check the connection, then query it again.",
    "保存結果を特定できません。元データと操作内容を保持し、自動再送はしません。":
        "Cannot identify the save result. Source data and operation details are retained; no automatic resend will occur.",
    "保存結果を確認してください。": "Check the save result.",
    "保存結果を確認できません。": "Could not verify the save result.",
    "保存結果を確認できません。入力内容を控え、設定を再読込して確認してください。":
        "Could not verify the save result. Keep a copy of your input, then reload settings to check.",
    "保存結果を確認できません。再実行せず記録を保持しています。":
        "Cannot verify the save result. The record is retained without repeating the operation.",
    "保存結果を確認できません。再読み込みして登録状態を確認してください。":
        "Could not verify the save result. Reload and check the registration status.",
    "保存結果を確認できません。再送せず「保存状態を確認」を押してください。":
        "Cannot verify the save result. Tap Check saved status without resending.",
    "保存結果を確認できません。同じ送信を繰り返さず、再読み込みで現在の登録を確認してください。":
        "Could not verify the save result. Do not repeat the same submission; reload to check the current registration.",
    "保存結果を確認できません。新しい第2パスワードで認証をお試しください。再設定する場合は本人確認からやり直してください。":
        "Could not verify the save result. Try authenticating with your new second password. To reset it again, start over with identity verification.",
    "保存結果を確認できませんでした。新しい第2パスワードで認証をお試しください。再設定する場合は本人確認からやり直してください。":
        "Could not verify the save result. Try authenticating with your new second password. To reset it again, start over with identity verification.",
    "個人SKO IDを変更しました": "Personal SKO ID changed",
    "個人情報を完全に再取得できないため保存を中止しました。":
        "Saving was stopped because your personal information could not be fully retrieved again.",
    "元の写真を保持するため追加できません。管理者が登録履歴を確認してください。":
        "Cannot add photos while preserving the original. An administrator should check the registration history.",
    "元の登録が更新されています。再読み込みしてください。":
        "The original registration has been updated. Please reload.",
    "元の顔写真登録を確認できません。":
        "Could not verify the original portrait photo registration.",
    "先にメールまたは電話番号の所有確認を完了してください。":
        "Verify ownership of your email address or phone number first.",
    "先にメールまたは電話番号の確認を完了してください。":
        "Verify your email address or phone number first.",
    "免除の保存結果を確認できません。再読み込みしてください。":
        "Could not verify the exemption save result. Reload and try again.",
    "免除を保存": "Save exemption",
    "免除を解除": "Remove exemption",
    "入力内容を確認できません。画面を開き直してください。":
        "Cannot verify the input. Reopen this screen.",
    "入力回数が多いため、5分後にもう一度お試しください。":
        "Too many attempts. Try again in five minutes.",
    "入社日を正しい日付で選択してください。": "Select a valid joining date.",
    "全解除": "Clear all",
    "共有結果が未確認です。再送せず状態を照会してください。":
        "Sharing is unconfirmed. Check the status without resending.",
    "共有結果の保管が未確認です。原記録を保持し、状態を再照会してください。":
        "Saving the sharing result is unconfirmed. Keep the original record and check the status again.",
    "写真の保存結果が確認できません。再読み込みしてください。":
        "Could not verify the photo save result. Reload and try again.",
    "写真の保存結果を確認できません。再読み込みしてください。":
        "Could not verify the photo save result. Reload and try again.",
    "写真の新規送信は停止中です。写真の選択なしで本人情報を申請できます。選択中の写真は送信されません。":
        "New photo uploads are paused. You can submit personal information without selecting photos. Selected photos will not be sent.",
    "写真の新規送信は停止中です。登録済み写真を保持し、本人情報のみ申請します。選択中の写真は送信されません。":
        "New photo uploads are paused. Existing photos will be retained and only personal information will be submitted. Selected photos will not be sent.",
    "写真の順序を確認できません。": "Could not verify photo order.",
    "写真は20枚以内で選択してください。": "Select up to 20 photos.",
    "写真を保存": "Save photo",
    "写真を登録・編集{value0}": "Register / Edit photo{value0}",
    "写真を確認": "Review photo",
    "写真を管理": "Manage photos",
    "写真申請の利用状況を確認できません。保存済み写真と資格情報登録は利用できます。":
        "Cannot verify photo-request availability. Saved photos and qualification registration remain available.",
    "写真登録の状態が変わりました。入力内容を確認して再度お試しください。":
        "Photo registration status has changed. Review your input and try again.",
    "写真登録の状態を確認できませんでした。入力内容を保持しています。送信時に再確認します。":
        "Could not verify photo registration status. Your input is retained. It will be checked again when you submit.",
    "処理中です。": "Processing.",
    "処理状況を確認": "Check processing status",
    "初回ログイン情報を作成できませんでした。": "Could not create first sign-in details.",
    "初回登録の期限が切れています。管理者に再発行を依頼してください。":
        "Initial registration has expired. Ask an Administrator to reissue it.",
    "初回登録を作成しました": "Initial registration created",
    "初回登録を作成できませんでした。": "Could not create initial registration.",
    "初回登録を利用できません。": "Initial registration is unavailable.",
    "別の保存処理を確認してください。": "Check the other save operation.",
    "別の画面で更新されています。入力内容を控えてから開き直してください。":
        "Updated on another screen. Keep a copy of your input, then reopen this screen.",
    "利用状態を確認できません。保存状態を確認して開き直してください。":
        "Cannot verify availability. Check saved status and reopen this screen.",
    "利用状態を確認できません。開き直してください。":
        "Cannot verify availability. Reopen this screen.",
    "利用状態を確認中です。": "Checking availability.",
    "削除結果を確認できませんでした。再読み込みしてグループと権限を確認してください。":
        "Could not verify deletion. Reload and check the group and permissions.",
    "前の変更結果だけを確認します。新しい変更は送信しません。":
        "Check only the previous change result. No new change will be sent.",
    "前の変更結果を先に確認してください。": "Check the previous change result first.",
    "前の申請の結果を確認": "Check previous request result",
    "前の申請結果を先に確認してください。": "Check the previous request result first.",
    "勤務区分（日勤・夜勤など）を選んでください。":
        "Select a work category, such as day or night shift.",
    "勤怠操作の本人確認対象を確認できませんでした。":
        "Could not verify the person requiring identity verification for this attendance operation.",
    "勤怠操作の結果を確認できませんでした。": "Could not verify the attendance operation result.",
    "勤怠管理の入口認証を完了できませんでした。":
        "Could not complete entry authentication for Attendance management.",
    "勤怠管理を開くため、もう一度本人確認してください。":
        "Verify your identity again to open Attendance management.",
    "区分を確認できません": "Could not verify category",
    "協力会社の口座保存版を確認できません。":
        "Could not verify the subcontractor bank account's saved version.",
    "協力会社の口座登録状態を確認できません。":
        "Could not verify subcontractor bank account registration status.",
    "協力会社の契約を使う": "Use subcontractor contract",
    "協力会社はまだ登録されていません\nSKO連携なしでも登録できます":
        "No subcontractors registered yet\nYou can register them without linking to SKO",
    "協力会社作業員は所属会社を入力してください。": "Enter the company for the subcontractor worker.",
    "印刷する": "Print",
    "却下理由を入力してください。": "Enter a rejection reason.",
    "原本の保存情報を確認できません。履歴を開き直してください。":
        "Cannot verify the original document's saved information. Reopen history.",
    "原本保存の結果を照会してください。同じ処理は再実行しません。":
        "Check the original document save result. The operation will not be repeated.",
    "友達機能を利用できません。": "Friends are unavailable.",
    "友達追加からSKOへ招待": "Invite to SKO from Add friend",
    "取引会社の契約を使う": "Use client contract",
    "取引会社はまだ登録されていません\nSKO連携なしでも登録できます":
        "No clients registered yet\nYou can register them without linking to SKO",
    "取込データを読み込めませんでした。権限と接続を確認してください。":
        "Could not load imported data. Check permissions and the connection.",
    "取込設定とログイン状態を確認してください。": "Check import settings and login status.",
    "受付時のログインが終了しました。対象を確認して再開してください。":
        "The session used when this operation started has ended. Check the selected record and resume.",
    "口座の保存結果を確認できません。": "Could not verify the bank account save result.",
    "口座の保存結果を確認できません。再読み込みしてください。":
        "Could not verify the bank account save result. Reload and try again.",
    "口座の登録状態を再確認してください。": "Recheck bank account registration status.",
    "口座の登録状態を確認できません。": "Could not verify bank account registration status.",
    "口座の登録状態を確認できません。再読み込みしてください。":
        "Could not verify bank account registration status. Reload and try again.",
    "口座情報を利用できません。ログイン状態を確認してください。":
        "Bank account information is unavailable. Check your sign-in status.",
    "口座情報を確認してください。": "Check bank account information.",
    "同じSKOアカウントへのApple連携を確認しました。":
        "Apple sign-in is linked to the same SKO account.",
    "同じ法人番号の会社が複数あります。登録済みの会社を確認してください。":
        "Multiple companies have the same corporate number. Check the registered companies.",
    "同じ申請の結果を先に確認してください。": "Check the result of the same request first.",
    "名前と電話番号を入力してください。": "Enter a name and phone number.",
    "回復する変更IDがありません。": "No change ID is available for recovery.",
    "在籍中の対象社員を確認してください。":
        "Check that the selected employee is currently employed.",
    "在籍中の社員の書類へ写真を登録してください。":
        "Register photos on a current employee's documents.",
    "基本データは送信済みですが、個人情報の追加を完了できませんでした。再送せず送信履歴を確認してください。":
        "Basic data was sent, but adding personal information could not be completed. Do not resend; check the sent history.",
    "変更IDの解除を確認できません。": "Could not verify that the change ID was cleared.",
    "変更IDを保存できません。送信していません。": "Could not save the change ID. Nothing was sent.",
    "変更を申請": "Request change",
    "変更承認待ちはありません": "No changes awaiting approval",
    "変更理由と期限（年-月-日）を確認してください。":
        "Check the reason for change and expiry date (YYYY-MM-DD).",
    "変更申請を拒否しました。": "Change request rejected.",
    "変更申請を読み込めません。接続と利用状況を確認してください。":
        "Could not load change requests. Check your connection and availability.",
    "変更申請を送る": "Send change request",
    "変更申請を送信しました。{value0}名の承認後に反映されます。":
        "Change request sent. It takes effect after approval by {value0} approvers.",
    "変更申請を送信しました。登録済み承認者の承認後に反映されます。":
        "Change request sent. It takes effect after the registered approvers approve it.",
    "変更画面を開き直してください。": "Reopen the change screen.",
    "変更結果が不明です。再送せず、結果確認をやり直してください。":
        "The change result is unknown. Do not resend; check the result again.",
    "変更結果の端末保存を確認できません。":
        "Could not verify local storage of the change result.",
    "変更結果を確認できません。変更IDを保持しています。":
        "Could not verify the change result. The change ID is retained.",
    "変更結果を確認中です。": "Checking change result.",
    "完了 {value0}/{value1}": "Complete: {value0}/{value1}",
    "完了 {value0}/{value1} / 要確認 {value2}":
        "Complete: {value0}/{value1} / Needs review: {value2}",
    "対象の会社を確認できません。": "Could not verify the selected company.",
    "対象の本人を確認できません。": "Could not verify the selected person's identity.",
    "対象の社員と会社を確認してください。": "Check the selected employee and company.",
    "対象の社員を確認できません。": "Could not verify the selected employee.",
    "対象の社員情報を再確認してください": "Recheck the selected employee information",
    "対象を確認してください。": "Check the selected record.",
    "対象月の給与明細に添付する契約書を登録しました。":
        "Contract registered for attachment to the selected month's payslip.",
    "対象社員が変更されました。再読み込みしてください。":
        "The selected employee has changed. Reload and try again.",
    "対象社員の初回登録を利用できません。":
        "Initial registration is unavailable for this employee.",
    "対象社員の口座状態を確認できません。":
        "Could not verify this employee's bank account status.",
    "対象社員の登録状態が変わりました。": "This employee's registration status has changed.",
    "対象社員を確認できません。": "Could not verify the selected employee.",
    "届いたSMSの電話番号と初回パスワードを使います。":
        "Use the phone number and initial password from the SMS you received.",
    "履歴を更新": "Refresh history",
    "履歴を確認できません。画面を開き直してください。": "Cannot verify history. Reopen this screen.",
    "従業員の初回パスワードは、ログインから入力してください。":
        "Enter the employee's initial password on the sign-in screen.",
    "従業員の初回ログイン": "Employee first sign-in",
    "従業員の初回ログインを確認できませんでした。": "Could not verify the employee's first sign-in.",
    "従業員を登録": "Register employee",
    "従業員を登録しました。続けて次の従業員を登録できます。":
        "Employee registered. You can continue registering the next employee.",
    "従業員名の横にある「招待案内」から、本人専用の初回ログイン情報を作成・共有できます。\n招待未作成 {value0}人 / 登録済み {value1}人":
        "Use Invitation instructions beside the employee's name to create and share their personal first sign-in details.\nInvitations not created: {value0} / Registered: {value1}",
    "従業員登録QRを読み取りました。「ログイン」を押してください。":
        "Employee registration QR scanned. Tap Sign in.",
    "応答を確認できません。": "Could not verify the response.",
    "所属会社が複数あるため処理できません。":
        "Cannot proceed because there are multiple company memberships.",
    "所属会社と権限を確認できません。": "Could not verify company membership and permissions.",
    "所属会社の書類情報を確認できません。":
        "Could not verify your company's document information.",
    "所属会社の社員と必要書類を確認してください。":
        "Check your company's employees and required documents.",
    "所属会社または権限が変更されました。再読み込みしてください。":
        "Your company membership or permissions have changed. Reload and try again.",
    "所属会社を確認できません。": "Could not verify company membership.",
    "承認しました。現在 {value0}/{value1} 名です。":
        "Approved. Currently {value0}/{value1} approvers.",
    "承認を確認できません。閉じて保存状態を確認してください。":
        "Cannot verify approval. Close this screen and check saved status.",
    "承認コードで登録する": "Register with approval code",
    "承認内容を確認できません。取引会社の登録と保存状態を確認してください。":
        "Cannot verify approval details. Check the Client registration and saved status.",
    "承認者を保存": "Save approvers",
    "承認者設定を利用できません。": "Approver settings are unavailable.",
    "押印確認の保存結果が不明です。再実行せず状態を照会してください。":
        "The seal confirmation save result is unknown. Check its status without repeating the operation.",
    "押印確認の結果を確認できません。再実行せず記録を保持しています。":
        "Cannot verify the seal confirmation result. The record is retained without repeating the operation.",
    "拒否するとこの変更申請は終了します。": "Declining ends this change request.",
    "招待する代表者の携帯電話番号を確認してください。":
        "Check the mobile phone number of the representative you are inviting.",
    "招待に紐づくプロフィールの保存を確認できません。":
        "Could not verify that the profile linked to this invitation was saved.",
    "招待の利用権限・ログイン情報・接続状態を確認できません。":
        "Could not verify invitation permissions, sign-in details or connection status.",
    "招待の受領を確認できませんでした。": "Could not verify receipt of the invitation.",
    "招待を受け取れませんでした。招待コードとアカウントを確認してください。":
        "Could not accept the invitation. Check the invitation code and account.",
    "招待を発行できませんでした。": "Could not create invitation.",
    "招待を発行できませんでした。連携設定と登録状況をご確認ください。":
        "Could not create invitation. Check linking settings and registration status.",
    "招待を確認できません。招待された番号のアカウントと有効期限をご確認ください。":
        "Could not verify the invitation. Check that the account uses the invited phone number and that the invitation has not expired.",
    "招待を確認できませんでした。": "Could not verify invitation.",
    "招待コードを再発行": "Reissue invitation code",
    "招待コードを発行できませんでした。従業員の登録状況を確認してください。":
        "Could not issue the invitation code. Check employee registration status.",
    "招待コードを確認してください。": "Check the invitation code.",
    "招待コードを確認できませんでした。": "Could not verify invitation code.",
    "招待機能を読み込めません。サーバー設定・利用権限を確認してください。":
        "Could not load the invitation feature. Check server settings and permissions.",
    "招待機能：OFF（初期状態）": "Invitation feature: OFF (default)",
    "招待機能：ON": "Invitation feature: ON",
    "接続とログイン状態を確認してください。": "Check the connection and login status.",
    "接続済み会社への送信準備に失敗しました。": "Could not prepare sending to the linked company.",
    "提出免除を解除": "Remove submission exemption",
    "携帯電話番号と、SKO管理者から届いた登録承認コードで登録します。":
        "Register using your mobile phone number and the registration approval code received from an SKO Administrator.",
    "携帯電話番号を確認してください。": "Check the mobile phone number.",
    "携帯電話番号（ID）": "Mobile phone number (ID)",
    "新しい写真の送信は、会社が試験登録を許可した運転免許証に限られます。その他の書類は送信停止中です。保存済み写真は確認できます。":
        "New photo uploads are limited to driving licences for which the company has enabled trial registration. Other document uploads are paused. Saved photos remain viewable.",
    "既存のSKOアカウントを確認できませんでした。": "Could not verify the existing SKO account.",
    "既存のログイン方法を確認できません。": "Could not verify existing sign-in methods.",
    "既存の会社登録を確認できませんでした。ログイン状態は残る場合があります。新規登録をせず、サポートへ確認してください。":
        "Could not verify existing company registration. Your session may still be active. Do not register again; contact support.",
    "既存アカウント用の招待コードを発行": "Issue invitation code for existing account",
    "書類が更新されています。再読み込みしてください。":
        "The document has been updated. Reload and try again.",
    "書類の写真情報を確認できません。": "Could not verify document photo information.",
    "書類の更新時刻を確認できません。再読み込みしてください。":
        "Could not verify when the document was updated. Reload and try again.",
    "書類の閲覧権限を確認できません。": "Could not verify document viewing permissions.",
    "書類は20件以内で選択してください。": "Select up to 20 documents.",
    "書類を再読み込みしてください。": "Reload the documents.",
    "書類を差替": "Replace document",
    "書類を更新できません。再読み込みしてください。":
        "Could not update the document. Reload and try again.",
    "書類免除の情報と理由を確認してください。": "Check document exemption information and reason.",
    "書類免除の情報を確認できません。": "Could not verify document exemption information.",
    "書類免除の情報を確認できません。再読み込みしてください。":
        "Could not verify document exemption information. Reload and try again.",
    "書類変更申請は準備中です。正式な書類は変更していません。":
        "Document change requests are not available yet. The official documents have not been changed.",
    "書類情報が不足しています。": "Document information is incomplete.",
    "書類項目が更新されています。再読み込みしてください。":
        "Document requirements have been updated. Reload and try again.",
    "書類項目を削除": "Delete document requirement",
    "書類項目を復元": "Restore document requirement",
    "書類項目を更新できませんでした。再読み込みしてください。":
        "Could not update the document requirement. Reload and try again.",
    "書類項目を確認できません。再読み込みしてください。": "Could not verify document items. Reload.",
    "有効な初回登録がありません。管理者に確認してください。":
        "No valid initial registration exists. Contact your administrator.",
    "有効期限（準備完了に必要）": "Expiry date (required for setup completion)",
    "期限・備考・登録済み写真の並び順や除外を変更します。新しい写真の追加には対応していません。":
        "Change the expiry date, notes, saved photo order or exclusions. Adding new photos is not supported.",
    "未登録なら直接保存されます。登録済み情報の変更は、1〜3名で登録した承認者の承認後に反映されます。":
        "New information is saved directly. Changes to existing information apply after approval by the one to three registered approvers.",
    "未確定の準備を停止しました。入力内容を引き継いで編集できます。":
        "Unconfirmed preparation stopped. You can resume editing with your input retained.",
    "本パスワードを入力してください。": "Enter your sign-in password.",
    "本パスワードを忘れた方": "Forgot sign-in password?",
    "本人と会社の情報を確認してください。": "Check your personal and company information.",
    "本人と所属会社の情報を再読み込みしてください":
        "Reload your personal and company employee information",
    "本人と所属会社の社員情報を確認できません。":
        "Could not verify your company employee information.",
    "本人のアカウントとの連携を確認できませんでした。": "Could not verify the link to your account.",
    "本人のアカウントを確認できません。": "Could not verify your account.",
    "本人の保存済み書類を確認できません。": "Could not verify your saved documents.",
    "本人の在籍状態が変更されました。再読み込みしてください。":
        "Your employment status has changed. Reload.",
    "本人の必要書類項目を確認できません。": "Could not verify your required document items.",
    "本人の書類免除を確認できません。": "Could not verify your document exemption.",
    "本人の書類情報を確認できません。": "Could not verify your document information.",
    "本人の社員情報を確認できません。": "Could not verify your employee information.",
    "本人を確認できません。": "Could not verify your identity.",
    "本人専用の招待を作成": "Create a personal invitation",
    "本人情報を送信できませんでした。入力内容は保持しています。ログイン状態と写真登録の状態を確認して再度お試しください。":
        "Could not submit your information. Entries are retained. Check your sign-in and photo registration status, then try again.",
    "本人氏名と会社名（屋号）は入力してください。": "Enter your name and company or trading name.",
    "本人確認した後、新しい第2パスワードを設定します。":
        "After verifying your identity, set a new second password.",
    "本人確認の設定を確認できませんでした。": "Could not verify identity verification settings.",
    "本人確認の設定を確認できませんでした。再読み込みしてください。":
        "Could not verify identity verification settings. Reload.",
    "本人確認をキャンセルしました。": "Identity verification canceled.",
    "本人確認を完了できませんでした。もう一度お試しください。":
        "Could not complete identity verification. Try again.",
    "本人確認先を確認できません。": "Could not verify the verification destination.",
    "本登録を承認する権限がありません。":
        "You do not have permission to approve final registration.",
    "本登録承認を利用できません。": "Final registration approval is unavailable.",
    "氏名・締結日・契約期間・日給を入力してください。":
        "Enter the name, agreement date, contract period and daily pay.",
    "今回の対象3事業者を準備します。本人確認と会社の受領はご本人が行います。":
        "Prepare the three businesses. Each owner verifies their identity and receives their company.",
    "給与・支払の下書きを再計算": "Recalculate salary and payment drafts",
    "2026年{month}月の対象3社を、保存済みの出勤と登録単価・保険料率で再計算します。承認済み原本は変更せず、送金は行いません。":
        "Recalculate the three businesses for month {month} of 2026 using saved attendance and registered rates. Approved originals are preserved; no money is transferred.",
    "下書きを再計算": "Recalculate drafts",
    "{company}：別給与 {salary}円／支払下書き {payment}円":
        "{company}: separate salary JPY {salary} / payment draft JPY {payment}",
    "2026年{month}月の再計算を保存しました。":
        "Saved the recalculation for month {month} of 2026.",
    "2026年{month}月の給与・支払下書きを再計算":
        "Recalculate salary and payment drafts for month {month} of 2026",
    "本人確認と給与・支払の管理権限を確認し、もう一度お試しください。":
        "Verify your identity and salary/payment management permissions, then try again.",
    "再計算できませんでした。給与・保険・契約設定を確認してください。":
        "Recalculation failed. Check salary, insurance and contract settings.",
    "結果を確認できません。再読み込みして確認してください。":
        "The result could not be confirmed. Reload to check.",
    "法人番号（任意・13桁、個人事業主は空欄）":
        "Corporate number (optional, 13 digits; leave blank for sole proprietors)",
    "法人番号は13桁で入力してください。": "Enter a 13-digit corporate number.",
    "注文を辞退し、注文元の要通知へ保存しました。":
        "Order declined and saved to Action required for the ordering company.",
    "注文書の利用状態を確認できません。保存状態から確認してください。":
        "Cannot verify purchase order availability. Check saved status first.",
    "注文書を確認できません。現場から開き直してください。":
        "Cannot verify the purchase order. Reopen it from the site.",
    "注文書を表示できません。一覧から開き直してください。":
        "Cannot display the purchase order. Reopen it from the list.",
    "添付ファイルを開けませんでした。": "Could not open the attachment.",
    "準備停止を確認できません。入力へ戻らず記録を保持しています。":
        "Cannot confirm that preparation stopped. The record is retained without returning to input.",
    "準備結果を確認できません。再実行せず保存状態を照会してください。":
        "Cannot verify the preparation result. Check saved status without running it again.",
    "現在 {value0} / 3名{value1}": "Currently {value0} / 3 people {value1}",
    "現在 {value0}/{value1} 名承認済みです。登録済み承認者が必要人数に達すると正式反映されます。":
        "Approved by {value0} of {value1} people. Changes apply when the required registered approvers have approved.",
    "現在、押印内容の新規確定は利用できません。":
        "Finalizing new seal details is currently unavailable.",
    "現在、注文書の新規作成は利用できません。":
        "Creating new purchase orders is currently unavailable.",
    "現在、注文書の新規作成は利用できません。履歴と保存状態は確認できます。":
        "Creating new purchase orders is currently unavailable. You can review history and saved status.",
    "現在のGoogleアカウントを確認できませんでした。":
        "Could not verify the current Google account.",
    "現在のログインを使用してください。": "Use your current signed-in session.",
    "現在の第2パスワード": "Current second password",
    "現在の第2パスワードで変更する": "Change using current second password",
    "現在の第2パスワードで本人確認した後、2分以内に新しい第2パスワードを設定してください。":
        "After verifying your current second password, set a new second password within two minutes.",
    "現場が変わりました。一覧から開き直してください。":
        "The site has changed. Reopen it from the list.",
    "現場が変わりました。開き直してください。": "The site has changed. Reopen this screen.",
    "現場の正式名称と実数量のある項目の単価を入力してください。空欄を0円として保存しません。":
        "Enter the official site name and rates for items with actual quantities. Blank amounts are not saved as zero.",
    "生体認証を利用できません。もう一度お試しください。":
        "Biometric authentication is unavailable. Try again.",
    "生体認証を確認できませんでした。": "Could not verify biometric authentication.",
    "生年月日の登録は準備中です": "Date of birth registration is not available yet",
    "生年月日の登録は準備中です。保存は行いません。":
        "Date of birth registration is not available yet. Nothing will be saved.",
    "生年月日を正しい日付で入力してください。": "Enter a valid date of birth.",
    "申請を却下しますか？": "Reject this request?",
    "申請を取り消しますか？": "Cancel this request?",
    "申請を確認できません。画面を開き直してください。":
        "Could not verify the request. Reopen this screen.",
    "申請を端末に保存できませんでした。送信していません。":
        "Could not save the request on this device. It has not been sent.",
    "申請結果の端末保存を確認できませんでした。":
        "Could not confirm the request result was saved on this device.",
    "申請結果を確認できません。": "Could not verify the request result.",
    "画面での待機を中止しました。開いているGoogle認証画面も閉じてください。":
        "Stopped waiting on this screen. Close the Google authentication window too.",
    "番号の確認結果を取得できません。再読み込みしてください。":
        "Could not retrieve phone verification results. Reload.",
    "発行元の会社情報を確認できません。": "Could not verify the issuing company's information.",
    "登録した電話番号と初期パスワードを本人に共有してください。初回ログインにSMSコードは不要です。":
        "Share the registered phone number and initial password with the intended person. An SMS code is not needed for initial sign-in.",
    "登録を完了できませんでした。再読み込みして確認してください。":
        "Could not complete registration. Reload to check.",
    "登録を完了できませんでした。設定と入力内容を確認してください。":
        "Could not complete registration. Check settings and your entries.",
    "登録中...": "Registering…",
    "登録中…": "Registering…",
    "登録写真が更新されています。再読み込みしてください。": "Registered photos have changed. Reload.",
    "登録済みのメールでログインする": "Sign in with registered email",
    "登録済みのメールアドレスを保持します。": "Your registered email address will be retained.",
    "登録済みのメールアドレスを入力してください。": "Enter your registered email address.",
    "登録済みの口座情報は保持しました。": "Registered bank account details have been retained.",
    "登録済みの社員個人情報は直接変更せず、登録済みの承認者へ変更申請を送ります。":
        "Existing employee personal information is not changed directly. A change request is sent to the registered approvers.",
    "登録済みの連絡先への確認コードが必要です。確認コードを送信してから保存してください。":
        "A verification code sent to your registered contact is required. Send a code before saving.",
    "登録済みメールアドレス": "Registered email address",
    "登録済み写真を確認できません。再読み込みしてください。":
        "Could not verify registered photos. Reload.",
    "登録済み電話番号は保持します。変更はプロフィールから行ってください。":
        "Your registered phone number will be retained. Change it from Profile.",
    "登録状態の確認・未登録口座の登録": "Check registration or register an unset bank account",
    "登録結果を確認できません。": "Could not verify the registration result.",
    "相手を協力会社として招待します。相手側では自社が取引会社になります。":
        "Invite the other party as a partner company. Your company will appear as their client.",
    "相手を取引会社として招待します。相手側では自社が協力会社になります。":
        "Invite the other party as a client. Your company will appear as their partner company.",
    "確認へ": "Review",
    "確認待ちの注文があります。先に保存状態を確認してください。":
        "An order is awaiting confirmation. Check its saved status first.",
    "確認済み過去月データを取得できませんでした。権限・接続・元データを確認してください。":
        "Could not retrieve reviewed historical monthly data. Check permissions, the connection and source data.",
    "確認用の第2パスワードが一致していません。": "The second password confirmation does not match.",
    "確認用パスワードが一致していません。": "Password confirmation does not match.",
    "確認結果を保存しました。画面を開き直してください。":
        "Verification result saved. Reopen this screen.",
    "確認結果を保存できません。再読み込みしてください。":
        "Could not save the verification result. Reload.",
    "社員の顔写真を変更する権限がありません。":
        "You do not have permission to change this employee's portrait.",
    "社員一覧の閲覧権限がありません": "You do not have permission to view the employee list",
    "社員一覧を確認できません。再読み込みしてください。": "Could not verify the employee list. Reload.",
    "社員個人情報の変更承認を利用できません。":
        "Employee information change approval is unavailable.",
    "社員個人情報を保存しました": "Employee personal information saved",
    "社員個人情報を変更しますか？": "Change employee personal information?",
    "社員区分を確認できません。": "Could not verify employee category.",
    "社員情報の取得結果を確認できません": "Could not verify the employee information response",
    "社員情報の権限を再確認してください。画面を閉じて開き直してください。":
        "Recheck employee information permissions. Close and reopen this screen.",
    "社員情報は管理者・サブ管理者のみ利用できます。":
        "Employee information is available only to administrators and sub-administrators.",
    "社員情報を出力する権限がありません":
        "You do not have permission to export employee information",
    "社員情報を確認しています…": "Checking employee information…",
    "社員情報を確認できません。": "Could not verify employee information.",
    "社員番号は改行なしの40文字以内で入力してください。":
        "Enter an employee number of up to 40 characters without line breaks.",
    "空の写真は保存できません。": "An empty photo cannot be saved.",
    "第2パスワードが違います。": "Incorrect second password.",
    "第2パスワードの再設定は準備中です。GoogleやFace IDによるログインは引き続き利用できます。":
        "Second password reset is not available yet. You can continue signing in with Google or Face ID.",
    "第2パスワードの変更には現在のパスワードで本人確認してください。":
        "Verify with your current password to change the second password.",
    "第2パスワードは8文字以上で設定してください。":
        "The second password must contain at least eight characters.",
    "第2パスワードを再設定しました。新しいパスワードで認証してください。":
        "Second password reset. Verify using the new password.",
    "第2パスワードを忘れた場合": "Forgot second password?",
    "第2パスワードを忘れた場合の再設定は準備中です。GoogleやFace IDによるログインは引き続き利用できます。":
        "Resetting a forgotten second password is not available yet. You can continue signing in with Google or Face ID.",
    "管理できる会社を選択してください。": "Select a company you can manage.",
    "管理者として初めて登録する": "Register as a new administrator",
    "管理者の初回登録": "Initial administrator registration",
    "管理者は承認者設定なしで社員個人情報を直接登録・保存できます。":
        "Administrators can register and save employee personal information directly without configuring approvers.",
    "管理者は社員個人情報を直接登録・保存できます。承認者の設定は不要です。":
        "Administrators can register and save employee personal information directly. Approver setup is not required.",
    "管理訂正の利用状態を確認できません。開き直してください。":
        "Could not verify administrative correction availability. Reopen this screen.",
    "紹介管理の権限または利用状態を確認できません。":
        "Could not verify referral management permissions or availability.",
    "紹介管理を利用できません。Master権限と接続状態を確認してください。":
        "Referral management is unavailable. Check Master permissions and your connection.",
    "経費を更新できませんでした。承認済み・確定済み・手動編集済みの請求書は変更しません。再読み込みして内容を確認してください。":
        "Could not update expenses. Approved, finalized and manually edited invoices remain unchanged. Reload and review the details.",
    "結果はまだ確定できません。再実行せず記録を保持しています。":
        "The result is not yet confirmed. The record is retained without repeating the operation.",
    "結果を確認できません。再読み込みして申請状態を確認してください。":
        "Could not verify the result. Reload and check request status.",
    "結果を確認できません。再送せず、記録を保持しています。":
        "Cannot verify the result. The record is retained without resending.",
    "結果を確認できません。前の申請の結果を再確認してください。":
        "Could not verify the result. Recheck the previous request.",
    "給与対象を確認できません。": "Could not verify the payroll target.",
    "続きの履歴を確認できません。": "Cannot verify additional history.",
    "編集権限・会社・接続を確認してください。":
        "Check editing permissions, the company and connection.",
    "複数写真の保存機能は準備中です。登録済み書類は引き続き確認できます。":
        "Saving multiple photos is not available yet. Registered documents remain viewable.",
    "複数写真は準備中": "Multiple photos are not available yet",
    "計算設定が重複しています": "Duplicate calculation settings",
    "設定なし": "Not configured",
    "設定を再確認できません。会社データを開き直してください。":
        "Could not recheck settings. Reopen Company data.",
    "設定を変更できませんでした。マスター権限と接続を確認してください。":
        "Could not change settings. Check Master permissions and the connection.",
    "設定済みの第2パスワードを入力してください。": "Enter your registered second password.",
    "詳細・保存": "Details and save",
    "読み取りルール用の元データを取得できませんでした。":
        "Could not retrieve source data for reading rules.",
    "請書の保管先を更新しました。": "Acknowledgement storage destination updated.",
    "請書の処理を再開できません。保存状態を確認してください。":
        "Cannot resume acknowledgement processing. Check saved status.",
    "車両管理者の設定を利用できません。設定機能の準備状況を確認してください。":
        "Vehicle Administrator settings are unavailable. Check whether the settings feature is ready.",
    "辞退の保存結果を確認できません。再送せず、保存状態を確認してください。":
        "Cannot verify that the decline was saved. Check saved status without resending.",
    "辞退の結果を確認できません。保存状態を確認してください。":
        "Cannot verify the decline result. Check saved status.",
    "退職として登録": "Register employment termination",
    "退職処理の受付を確認できません。": "Could not confirm receipt of the termination request.",
    "退職処理の状態を取得できませんでした。": "Could not retrieve termination status.",
    "退職処理の状態を確認できません。": "Could not verify termination status.",
    "退職処理を確認できません。一覧を再読み込みして状態を確認してください。再実行は自動で行いません。":
        "Could not verify termination processing. Reload the list and check status. It will not be repeated automatically.",
    "送信内容を確定": "Confirm content to send",
    "送信結果を確認できません。保存状態を確認してください。":
        "Cannot verify the send result. Check saved status.",
    "通常ログインへ戻る": "Return to regular sign-in",
    "連携LINEの受信データを取得できませんでした。接続と権限を確認してください。":
        "Could not retrieve connected LINE messages. Check the connection and permissions.",
    "連携が完了しました": "Link complete",
    "連携を承認しますか？": "Approve this link?",
    "連携会社はまだ登録されていません": "No linked companies registered yet",
    "連携済みのAppleアカウントでログインできませんでした。":
        "Could not sign in with the linked Apple account.",
    "過去の取引先・現場名・税率・福利率を明示し、対象月の契約と照合してください。":
        "Specify the historical Client, site name, tax rate and welfare expense rate, then compare them with the target month's contract.",
    "選択した会社が変わりました。読み込み直してください。": "The selected company has changed. Reload.",
    "選択した会社の代表者設定を取得できません。":
        "Could not retrieve the selected company's representative settings.",
    "選択した会社の設定を読み込み直してください。": "Reload the selected company's settings.",
    "選択した協力会社と保存版を再確認してください。":
        "Recheck the selected partner company and saved revision.",
    "重要情報用パスワードは8文字以上で設定してください。":
        "The sensitive information password must contain at least eight characters.",
    "金額を確認できませんでした。元履歴・取引先・登録経費を再確認してください。":
        "Could not verify the amount. Recheck the original history, Client and registered expenses.",
    "銀行口座情報を確認できません。権限・登録状態を確認してください。":
        "Could not verify bank account details. Check permissions and registration status.",
    "銀行名・支店名・口座名義と7桁の口座番号を確認してください。":
        "Check the bank name, branch, account holder and seven-digit account number.",
    "雇用契約の下書きを保存しました。": "Employment agreement draft saved.",
    "電話をかける": "Call",
    "電話番号でログインする": "Sign in with phone number",
    "電話番号でログインするには、確認済みの番号と第一パスワードを使います。":
        "To sign in by phone, use a verified number and your sign-in password.",
    "電話番号の新規登録は準備中です。": "New phone number registration is not available yet.",
    "電話番号を登録": "Register phone number",
    "電話番号ログインは提供準備中です。": "Phone sign-in is not available yet.",
    "電話番号ログインは現在準備中です。": "Phone sign-in is currently unavailable.",
    "電話番号登録（準備中）": "Phone number registration (not available yet)",
    "項目削除は準備中です": "Deleting items is not available yet",
    "顔写真の所属が一致しません": "Portrait company membership does not match",

    // Complete English UI and manual review.
    "{screen}の第2認証にFace ID / Touch IDを使用します":
        "Use Face ID or Touch ID for additional verification to open {screen}.",
    "{screen}を開くため本人確認します": "Verify your identity to open {screen}.",
    "{subject}を検索": "Search {subject}",
    "{target}へ{subject}データを送信します": "Send {subject} data to {target}",
    "日報に保存済みの責任者・代表者・監督者サインから、全部または必要なサインだけを選択して送信します。":
        "Select all or specific supervisor, representative or manager signatures saved in daily reports to send.",

    // Complete English UI and manual review.
    "TXT・ZIPをアップロードして月別表へ自動入力": "Upload TXT or ZIP to populate monthly tables",
    "{value0}の注文履歴": "Order history: {value0}",
    "{value0}現場": "{value0} sites",
    "この人の勤務実績を確認": "Review this person's work record",
    "この内容を確認済み": "Details reviewed",
    "写真申請は却下されています。": "The photo request was rejected.",
    "勤務実績は保存済みです。報告者と現場責任者の新しいサインをもらってください。":
        "Work records are saved. Collect new signatures from the reporter and site supervisor.",
    "報告者の新しいサインは保存済みです。現場責任者のサインをもらってください。":
        "The reporter's new signature is saved. Collect the site supervisor's signature.",
    "報告者・責任者のサインと勤務実績がそろったら保存できます。成功後に給与・請求へ反映されます。":
        "Save once the reporter and supervisor signatures and work records are complete. Payroll and billing update after a successful save.",
    "年間 {value0}件 / 合計 {value1}": "Year: {value0} invoices / Total {value1}",
    "年間 {value0}件 / 合計未確定": "Year: {value0} invoices / Total unconfirmed",
    "承認や印影固定の履歴があるため、自動追加していません。各請求書を個別に開いて内容を確認してください。":
        "Not added automatically because approval or fixed-seal history exists. Open each invoice to review its contents.",
    "承認や印影固定の履歴があるため、自動追加していません。管理者が元の請求書を保持して内容を確認できます。":
        "Not added automatically because approval or fixed-seal history exists. An Administrator can review the contents while preserving the original invoice.",
    "新規ファイルを選ぶ（TXT・ZIP）": "Choose a new TXT or ZIP file",
    "未送信の写真申請の取消を確認しました。":
        "Cancellation of the unsent photo request is confirmed.",
    "注文請書が未添付です。": "Order acknowledgement not attached.",
    "現場訪問の日報を保存して確定します。給与・請求は、退勤後の日報を確定したときに反映します。":
        "Save and finalize this site visit report. Payroll and billing update when the clock-out daily report is finalized.",
    "請求対象なし": "Nothing to invoice",
    "請求数量の承認待ち": "Billing quantity approval pending",
    "請求書{value0}件に注文請書が未添付です。":
        "Order acknowledgements are missing from {value0} invoices.",
    "退勤日報・請求設定の確認待ち": "Clock-out report and billing settings review pending",

    // Persistent employee common-allowance workflow.
    "共通手当の個別金額は適用開始月を選び、置き換える金額を入力する（0円も有効）":
        "For an individual common-allowance amount, choose the effective month and enter the replacement amount; zero is valid.",
    "既存の個別手当を関連付ける場合は名前と金額を確認し、二重加算しない欄を選ぶ":
        "When linking an existing individual allowance, check its name and amount and select the field that must not be added again.",
    "共通額へ戻すまで指定月以降の給与全体に継続し、確定済み給与は変わらないことを確認する":
        "Confirm that the amount applies to the whole selected month and later months until restored to the company rate, and finalized payroll remains unchanged.",
    "保存結果が不明な場合は再送せず「保存状態を確認」で照合する":
        "If the save result is unknown, use Check saved state instead of resending.",

    // Manual revision included by the frozen 58 baseline.
    "2026-11-21改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "This beta edition was revised on 2026-11-21. It will be checked against real-device operation and updated before release.",
    "2026-11-21改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "This beta edition was revised on 2026-11-21. Internal testing will inform the final update to all role manuals and the brochure before release.",
    // Complete English UI and manual review.
    "2026-11-19改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "This beta edition was revised on 2026-11-19. It will be checked against real-device operation and updated before release.",
    "2026-11-19改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "This beta edition was revised on 2026-11-19. Internal testing will inform the final update to all role manuals and the brochure before release.",
    "{value0}を登録": "Register {value0}",
    "{value0}を編集": "Edit {value0}",
    "このA4プレビュー内容で送信へ進む": "Continue with this A4 preview",
    "このA4プレビュー内容を印刷": "Print this A4 preview",
    "プロフィールを保存": "Save profile",
    "ベータ版 改訂 2026-11-19": "Beta edition / Revised 2026-11-19",
    "名前・電話番号を入力しSMS作成画面を開く／自分の履歴を確認":
        "Enter a name and phone number to prepare an SMS, or view your history",
    "名称を入力してください": "Enter a name",
    "招待機能はOFFです（初期状態）。": "Invitations are off by default.",
    "更新しました": "Updated",
    "更新中…": "Updating…",
    "未連携Appleの登録拒否を検証": "Check rejection of an unlinked Apple account",
    "現在のアカウントには招待を公開していません。": "Invitations are not enabled for this account.",
    "登録しました": "Registered",
    "登録済みのAppleでログイン": "Sign in with linked Apple account",
    "社員データ A4横プレビュー": "Employee data: A4 landscape preview",
    "社員一覧 A4横プレビュー": "Employee list: A4 landscape preview",
    "送信中…": "Sending…",
    "配布URL未登録：履歴の確認のみ可能です。":
        "No distribution URL registered. You can view history only.",

    // Complete English UI and manual review.
    "Master本人の専用認証を確認します": "Verify your identity as the Master account holder.",
    "Master緊急復旧を開始するため生体認証を確認します":
        "Verify your identity with biometrics to start Master emergency recovery.",
    "SKOブルー": "SKO Blue",
    "{title}を開くため生体認証を確認します":
        "Verify your identity with biometrics to open {title}.",
    "{value0}を入力してください。": "Enter {value0}.",
    "オレンジ": "Orange",
    "グリーン": "Green",
    "チャコール": "Charcoal",
    "ネイビー": "Navy",
    "パープル": "Purple",
    "口座名義を入力してください。": "Enter the account holder name.",

    // Complete English UI and manual review.
    "A4を画面幅に合わせて表示します。プレビュー上で拡大・縮小できます。":
        "Fit the A4 page to the screen width. Pinch to zoom in or out in the preview.",
    "GPS自動出勤：{value0} {value1}": "Automatic GPS clock-in: {value0} {value1}",
    "{value0}\n{value1}  {value2}\n請求数量：{value3}人工{value4}":
        "{value0}\n{value1}  {value2}\nBilling quantity: {value3} person-days{value4}",
    "{value0}一覧では利用月と申請者・内容・金額を確認します。\n\n{value1}3. 「すべて」は全状態の履歴です。負担先と承認状態を組み合わせて絞り込めます。申請者名を押すと、その人の申請一覧を閲覧できます。\n\n承認済みの表示金額は経費の合計で、支払済額ではありません。{value2}確定済み帳票は変更しません。\n\n通信結果が不明なときは、別の操作をせず「同じ操作を再確認」を使ってください。":
        "{value0}The list shows the usage month, applicant, description and amount.\n\n{value1}3. All shows the complete history across statuses. Combine cost bearer and approval status filters. Select an applicant's name to view their claims.\n\nApproved amounts shown are expense totals, not amounts already paid.\n\n{value2}\n\nFinalized documents remain unchanged.\n\nIf a result is unclear, use Recheck the same action before taking another action.",
    "タイトルを入力してください": "Enter a title",
    "メーターと走行距離を登録しました。": "Odometer reading and distance saved.",
    "乙・受注者（下請け会社）": "Party B: contractor (subcontractor)",
    "乙・受注者（自社）": "Party B: contractor (your company)",
    "件名未設定": "No subject",
    "会社手当を保存": "Save company allowance",
    "会社手当を廃止": "Discontinue company allowance",
    "個人口座の確認が必要です。未登録とは判断していません。":
        "Your personal bank account needs verification. It has not been treated as unregistered.",
    "公式料率と標準報酬月額の上限・下限を取得しました。現在値と比較して、項目ごとに適用してください。":
        "Official rates and standard monthly remuneration limits retrieved. Compare with current values and apply each item individually.",
    "公式料率を取得しました。現在値と比較して、項目ごとに適用してください。":
        "Official rates retrieved. Compare with current values and apply each item individually.",
    "却下しました。": "Rejected.",
    "変更後：{value0}{value1}": "After change: {value0}{value1}",
    "年月を入力してください": "Enter a year and month",
    "承認しました。": "Approved.",
    "承認印の名字未設定・未確認：既存の印影を保持しています。設定が利用可能な場合は、新しい承認前に本人の名字を入力してください。":
        "Approval seal surname is missing or unverified. The existing seal is retained. If settings are available, enter your surname before a new approval.",
    "承認済": "Approved",
    "振込先：{value0}": "Bank account: {value0}",
    "振込先：請求書設定の口座情報": "Bank account: details from invoice settings",
    "月額を入力してください。該当なしは0円":
        "Enter a monthly amount. Enter JPY 0 if not applicable.",
    "氏名を入力してください。": "Enter a name.",
    "注文・請書のお知らせ": "Order and acknowledgment notices",
    "甲・発注者（自社）": "Party A: ordering party (your company)",
    "甲・発注者（請求先）": "Party A: ordering party (invoice recipient)",
    "申請の状態を確認しました：{value0}": "Request status checked: {value0}",
    "申請元の会社を選択してください。": "Select the requesting company.",
    "登録しました。基準値変更の管理者への連絡は処理待ちです。":
        "Saved. Notification of the reference value change to an administrator is pending.",
    "費用の負担先：{value0}{value1}": "Cost bearer: {value0}{value1}",

    // Complete English UI and manual review.
    "\nSKOチャットとLINEトークで共有している同じグループが削除されます。LINE本体のグループや履歴は削除されません。":
        "\nThe same group shared by SKO Chat and LINE conversations will be deleted. The group and history in LINE itself are not deleted.",
    "\n保険料は登録した本人負担月額を使います。所得税は設定した計算条件に従います。":
        "\nInsurance uses the registered employee monthly contribution. Income tax follows the configured calculation conditions.",
    "\n健康保険・介護保険・支援金は給与計算側の共通の端数処理を使います。":
        "\nHealth insurance, long-term care insurance and support contributions use the payroll engine's shared rounding rules.",
    "\n手入力の項目以外は自動計算します。":
        "\nItems not entered manually are calculated automatically.",
    "\n請求現場：{value0}\n1人工の単価：{value1}円\n請求額：{value2}円":
        "\nInvoice site: {value0}\nRate per person-day: JPY {value1}\nInvoice amount: JPY {value2}",
    " ({value0}枚・保存前)": " ({value0} photos, unsaved)",
    "App Storeから最新版へ更新できます。":
        "Update to the latest version from the App Store.",
    "この日": "this day",
    "この月": "this month",
    "この欄は個別手入力の月額です。登録した月額を使います。":
        "This field is a manually entered monthly amount. The registered amount will be used.",
    "この欄は読取専用です。金額・加入条件の変更は「個別の計算条件」で行います。":
        "This field is read-only. Change amounts and eligibility in Individual calculation conditions.",
    "この現場の日報を確定します。給与・請求は最終退勤の日報で反映します。":
        "Finalize this site's report. Payroll and invoicing are updated from the final clock-out report.",
    "なし": "None",
    "を元に戻す": "Restore",
    "を更新": "Update",
    "・月別表で現場・数量を確認": "• Check sites and quantities in the monthly table",
    "一時停止中": "Paused",
    "会社の登録料率": "Rates registered by your company",
    "会社契約": "Company agreement",
    "保存済み 第{value0}版": "Saved revision {value0}",
    "保険別の個別手入力月額": "Individually entered monthly amounts by insurance type",
    "健康保険の標準報酬月額：{value0}円\n厚生年金の標準報酬月額：{value1}円":
        "Health insurance standard monthly remuneration: JPY {value0}\nEmployees' pension standard monthly remuneration: JPY {value1}",
    "利用可能": "Available",
    "加入": "Enrolled",
    "加入条件・標準報酬・扶養申告・非課税額":
        "Eligibility, standard remuneration, dependent declaration and non-taxable amounts",
    "勤務記録なし": "No work records",
    "勤務記録未取得": "Work records not loaded",
    "単価を確認": "Review rate",
    "参考期間：{value0}〜{value1}\n入力した平均月収：{value2}円\n保険料は下記の標準報酬月額と会社の登録料率で計算します。\n":
        "Reference period: {value0}–{value1}\nEntered average monthly income: JPY {value2}\nPremiums are calculated using the standard monthly remuneration below and the company's registered rates.\n\n",
    "取引会社・下請け会社へ確認して振り分けた経費は、利用月の請求書・支払証明書へ原額で別途加算します。税・福利厚生費は加算しません。内訳は2ページ目で確認できます。給料精算の給与支給への接続は準備中です。":
        "Expenses assigned after checking with clients or subcontractors are added separately at their original amounts to the usage month's invoices or payment certificates. Consumption tax and benefit costs are not added. See the breakdown on page 2. Adding payroll reimbursements to payroll payments is not available yet.",
    "安全にSKOを利用するため、App Storeから更新してください。":
        "Update from the App Store to keep using SKO safely.",
    "実績平均候補": "Average from earnings records",
    "対象": "Applicable",
    "対象を確認": "Check eligibility",
    "対象情報を確認できません。再読み込みしてください。\n":
        "Could not verify target information. Reload.\n\n",
    "対象期間・平均月収は未保存です。この保存では標準報酬月額など既存条件だけを保存します。\n":
        "The reference period and average monthly income are not saved. This save updates only existing conditions such as standard monthly remuneration.\n\n",
    "承認状態・負担先は一覧上部の選択欄で絞り込めます。承認済みでも精算方法が未設定なら「精算方法を設定」から確認して設定します。承認・却下→負担先→精算方法→メモ→最終確認の順に進みます。却下はメモから最終確認へ進みます。「確定」まで保存しません。精算対象月は申請月です。支払済み・現金精算・給与精算・立替精算を区別して保存します。\n\n":
        "Filter approval status and cost bearer using the controls above the list. If an approved request has no settlement method, open Set settlement method to check and set it. Follow approval or rejection, cost bearer, settlement method, note and final review. Rejection goes from the note to final review. Nothing is saved until Confirm. The settlement month is the request month. Already paid, cash, payroll and out-of-pocket reimbursement are recorded separately.\n\n",
    "月額表・乙欄": "Monthly tax table (Otsu)",
    "月額表・甲欄": "Monthly tax table (Ko)",
    "期間平均候補": "Average for reference period",
    "未共有": "Not shared",
    "未加入": "Not enrolled",
    "未完了": "Incomplete",
    "未添付": "Not attached",
    "未記載": "Not specified",
    "未記録": "Not recorded",
    "未選択（管理現場）": "Not selected (managed site)",
    "本人負担月額・適用月・所得税の方式":
        "Employee monthly contribution, effective month and income tax method",
    "現在の帳票連携は経費明細の表示です。支給・請求・支払額への追加は準備中です。":
        "Document integration currently displays expense details only. Adding them to payment, invoice and payout amounts is not available yet.",
    "直前の自分の更新前へ戻します。別の変更があれば上書きせず停止します。":
        "Restore the state before your immediately preceding update. Stop without overwriting if another change has occurred.",
    "相手会社": "Other company",
    "確定済み": "Finalized",
    "確認できません": "Cannot verify",
    "社内・取引先の両方から外れます。":
        "Removed from both internal and client-submission categories.",
    "管理者・サブ管理者は承認時に現金精算／給料精算を選び、「承認して保存」を押します。精算対象月は申請月です。承認済みで未設定の申請は「精算方法を設定」から選択します。承認後に「振り分け」で負担先と会社を選びます。\n\n":
        "When approving, administrators and sub-administrators choose cash or payroll reimbursement and select Approve and save. The settlement month is the request month. For approved requests with no method, use Set settlement method. After approval, use Assign to choose the cost bearer and company.\n\n",
    "経費承認担当": "Expense approver",
    "給与・請求への反映は⑤の成功後です。":
        "Payroll and invoicing are updated only after step 5 succeeds.",
    "記録なし": "No record",
    "設定変更": "Settings changed",
    "通常は読取専用です。「手動で調整」を選ぶと、この項目だけ入力できます。手入力した項目は修正額を優先し、「自動計算に戻す」で解除できます。":
        "Normally read-only. Select Adjust manually to edit this item only. Manual amounts take priority until you select Return to automatic calculation.",
    "適用開始は6月分です。この従業員だけを保存します。":
        "Effective from June. Save this employee only.",
    "選択なし": "No selection",
    "選択済み": "Selected",
    "金額変更なし・通知書の確認状態を更新します。":
        "No amount change. Update the notice verification status.",
    "除外": "Excluded",
    "雇用保険対象外額：{value0}円\n":
        "Amount excluded from employment insurance: JPY {value0}\n\n",
    "（取得済み）": " (loaded so far)",
    "（未保存）": " (unsaved)",

    // Complete English UI and manual review.
    "\n保存済みサインの筆跡を確認できません。編集・修正を申請してください。":
        "\nCould not verify the saved handwriting. Request an edit or correction.",
    "\n招待者: {value0}／{value1}": "\nInvited by: {value0} / {value1}",
    " {value0}件": " {value0} items",
    "0円で確定した請求書ではありません。": "This is not an invoice finalized at JPY 0.",
    "この内容で会社の手当設定を保存します。別手当への置換は廃止後に再登録してください。":
        "Save these company allowance settings. To replace an allowance, discontinue it and register a new one.",
    "この申請を却下しますか？": "Reject this request?",
    "事業区分未設定": "Business category not set",
    "件数上限に到達・不足の可能性": "Item limit reached; some records may be missing",
    "共有なし": "Not shared",
    "再発行すると前のコードは失効します。": "Reissuing invalidates the previous code.",
    "出": "In",
    "勤務記録": "Work records",
    "取引会社・協力会社": "Clients and partner companies",
    "受信": "Received",
    "打": "Clock",
    "承認時押印": "Seal on approval",
    "招待作成済み": "Invitation created",
    "招待未作成": "No invitation yet",
    "指定範囲の取得（連続収集は未保証）":
        "Retrieve selected range (continuous collection is not guaranteed)",
    "更新済み": "Updated",
    "本人と電話番号を個別に確認した場合に承認してください。":
        "Approve only after verifying the person and phone number individually.",
    "注文元": "Ordering company",
    "現在の3枠をそのまま採用します。既存金額・過去給与は変更しません。":
        "Keep the current three slots. Existing amounts and past payroll remain unchanged.",
    "現場を確認できません": "Could not verify site",
    "現場日報": "Site report",
    "現場未設定": "Site not set",
    "相手からの申請": "Incoming request",
    "相手の承認待ち": "Awaiting the other party's approval",
    "確認待ち": "Awaiting verification",
    "終了なし": "No end date",
    "見送り": "Defer",
    "送付先": "Recipient",
    "送信時押印": "Seal on sending",
    "通知の対象：": "Notification target:",
    "都道府県未設定": "Prefecture not set",
    "開始なし": "No start date",
    "（仮）": "(Provisional)",
    "（継続停止済み）": "(Discontinued)",
    "（要確認）": "(Needs review)",
    "：一致": ": match",
    "：不一致": ": mismatch",

    // Complete English UI and manual review.
    "SKO利用開始": "Getting started with SKO",
    "{company}の会社情報を更新しました。":
        "Company information for {company} has been updated.",
    "{company}の会社情報を登録しました。":
        "Company information for {company} has been registered.",
    "{label}：{amount}円": "{label}: JPY {amount}",
    "{sender}から{kind}のご案内です": "Invitation from {sender}: {kind}",
    "サブ管理者としての従業員登録": "Employee registration as a sub-administrator",
    "ワークパス登録": "Workpass registration",
    "健康保険の標準報酬月額 × 会社に登録した本人負担料率":
        "Standard monthly remuneration for health insurance × Employee contribution rate registered by your company",
    "加入条件・対象月の年齢条件を確認し、健康保険の標準報酬月額 × 会社に登録した本人負担料率":
        "Check insurance eligibility and the age conditions for the selected month, then multiply the standard monthly remuneration for health insurance by the employee contribution rate registered by your company.",
    "厚生年金の標準報酬月額 × 会社に登録した本人負担料率":
        "Standard monthly remuneration for employees' pension × Employee contribution rate registered by your company",
    "支給額から非課税額・社会保険料等を差し引き、適用する所得税月額表・甲欄／乙欄・扶養人数で計算します。":
        "Subtract non-taxable amounts, social insurance contributions and other applicable deductions from earnings, then calculate using the applicable monthly income tax table, Ko/Otsu category and number of dependants.",
    "本人の加入条件と健康保険の標準報酬月額、会社に登録した支援金の本人負担料率から計算します。金額・加入条件の変更は「個別の計算条件」で行います。":
        "Calculate using the person's insurance eligibility, standard monthly remuneration for health insurance and employee support contribution rate registered by your company. Change amounts and eligibility in Individual calculation conditions.",
    "表示言語を切り替えました。この端末に保存できなかったため、次回はもう一度選んでください。":
        "Display language changed. It could not be saved on this device, so choose it again next time.",
    "通知書に基づいて登録した月額と適用開始月を使います。対象月以前の最新設定を適用します。":
        "Use the monthly amount and effective month registered from the notice. The most recent settings effective on or before the selected month apply.",
    "雇用保険の対象支給額 × 会社に登録した本人負担料率":
        "Earnings subject to employment insurance × Employee contribution rate registered by your company",

    // Complete English UI and manual review.
    "SKO登録": "SKO registration",
    "Appleログインを完了できませんでした。もう一度お試しください。":
        "Could not complete Apple sign-in. Try again.",
    "Appleログインを開けませんでした。": "Could not open Apple sign-in.",
    "このアカウントの既存の会社登録を確認できません。連携済みのAppleアカウントか確認してください。":
        "Could not verify this account's existing company membership. Check that you selected your linked Apple account.",
    "Appleでの認証完了を待っています。": "Waiting for Apple sign-in to complete.",
    "Appleログインを中止": "Cancel Apple sign-in",
    "請求・支払": "Invoices & payments",
    "請求・支払から請求書を選ぶ": "Open Invoices & payments and select Invoices",
    "請求書と支払証明書を、利用できる権限に応じて選びます。":
        "Choose Invoices or Payment certificates according to your permissions.",
    "ホームまたはメニューの「請求・支払」から、請求書または支払証明書を選びます。":
        "Open Invoices & payments from Home or Menu, then select Invoices or Payment certificates.",
    "各帳票の閲覧権限": "View permission for each document",
    "このカードを開いても権限は変わりません。利用できる帳票だけ表示し、開く時の第2認証や印刷・PDF保存の条件は各画面で確認します。":
        "Opening this card does not change your permissions. Only available documents are shown. Each destination retains its second authentication, printing and PDF saving requirements.",
    "「請求・支払」から「請求書」を選び、第2認証後、請求書画面へ移動します。月末の承認通知では対象の請求書を確認し、「請求書を開く」から帳票へ進みます。":
        "Select Invoices in Invoices & payments. After second authentication, the invoice screen opens. For month-end approval notifications, check the relevant invoice and choose Open invoice to view it.",
    "「請求・支払」から「支払証明書」を選び、会社・月を選ぶとA4縦の帳票プレビューを開きます。":
        "Select Payment certificates in Invoices & payments, then choose the company and month to open an A4 portrait document preview.",

    // Complete English UI and manual review.
    "ホームとメニューを同じ一覧で管理します。管理者メニューに表示される全項目をホームボタンにできます。スイッチで表示ON/OFF、項目を長押しして上下へドラッグ、1〜4列を選択できます。カードの枠はホームと共通で、管理者は太枠、閲覧権限は二重枠、サブ管理者は一本枠です。請求・支払も二重枠です。枠は区分の目安で、実際に利用できる機能は付与された権限で決まります。":
        "Manage Home and Menu in one list. Any item in the Administrator menu can be shown as a Home button. Toggle visibility, press and hold to drag items up or down, and choose 1–4 columns. Borders match Home: thick for Administrators, double for Viewers and single for Sub-administrators. Invoices & payments also has a double border. Borders indicate categories; the features you can actually use depend on your granted permissions.",

    // Complete English UI and manual review.
    "6桁の確認コード": "6-digit verification code",
    "LINEグループ連携": "LINE group links",
    "SMSの確認コードを送信しました。まだ電話番号の登録は完了していません。":
        "An SMS verification code has been sent. Phone number registration is not complete yet.",
    "SMSコードを確認": "Verify SMS code",
    "勤怠実績": "Recorded attendance",
    "携帯電話番号": "Mobile phone number",
    "登録済みの連絡先へ確認コードを送信しました。第一パスワードをもう一度入力して保存してください。":
        "A verification code has been sent to your registered contact. Enter your sign-in password again and save it.",
    "確認メールを送信しました。メールの確認後に最新の状態を確認してください。":
        "A verification email has been sent. After verifying your email, check the latest status.",
    "第一パスワードの保存と同じアカウントを確認しました。第二パスワードは変更していません。":
        "Your sign-in password was saved and the same account was verified. Your second password has not changed.",
    "通信グループ": "Communication groups",
    "電話番号の所有確認と登録を確認しました。":
        "Phone ownership and registration have been verified.",

    // Complete English UI and manual review.
    "SKO ID検索": "Search by SKO ID",
    "SKO招待を開けませんでした。もう一度お試しください。":
        "Could not open the SKO invitation. Try again.",
    "このチャットだけの個人設定です。他のユーザーには反映されません。":
        "These personal settings apply only to this chat. Other users are not affected.",
    "このチャットに保存": "Save for this chat",
    "チャット背景・透明度": "Chat background and opacity",
    "ヘッダー・タブの透明度": "Header and tab opacity",
    "メッセージ背景の透明度": "Message background opacity",
    "ログイン状態が変わった場合は、検索結果と確認中の操作を破棄します。友達一覧を開き直してください。":
        "If your sign-in session changes, search results and pending confirmations are discarded. Reopen the friends list.",
    "会社共通で登録した手当": "Company-wide allowances",
    "会社共通手当は給与への適用前です。登録済みの個別手当はこの一覧で保持しています。":
        "Company-wide allowances have not yet been applied to payroll. Existing individual allowances remain in this list.",
    "共通手当の計算を保留しています。設定を確認して再計算してください。":
        "Company-wide allowance calculations are on hold. Check the settings and recalculate.",
    "共通設定": "Shared settings",
    "友達から削除": "Remove friend",
    "友達から削除しますか？": "Remove this friend?",
    "友達はまだいません": "No friends yet",
    "友達申請を承認しますか？": "Accept this friend request?",
    "友達申請を拒否しますか？": "Decline this friend request?",
    "友達申請を送りますか？": "Send a friend request?",
    "友達申請を送信しました": "Friend request sent",
    "壁紙なし": "No wallpaper",
    "壁紙を解除": "Remove wallpaper",
    "壁紙を読み込めません": "Could not load the wallpaper",
    "届いた申請": "Incoming requests",
    "形式を選んで保存・印刷": "Choose a format to save or print",
    "支給・控除ごとに時間・日・月の単価を登録します。時間数は対象月に明示入力するか、登録済みの残業・早出・夜間時間を選びます。日単位は実出勤日数で、同じ日の複数現場は1日です。月単位は月1回で日割りしません。名称・単価は変更するまで翌月以降も継続し、毎月の再登録は不要です。追加した単位別条件は選択した月から有効です。元からある個別手当は今月の設定で編集し、翌月以降は継続中の手当として確認します。月別の時間数は翌月へ複製しません。元の保存先は保持し、同じ手当を重複計上しません。未入力の時間数は計算保留になります。確定済み給与は変更しません。会社共通手当は「現在の会社共通手当」、この社員だけの設定は「個別手当」で区別します。共通の変更は「共通設定」から行います。同名でも元のIDと保存先を保ち、共通項目を個別へコピーして重複加算しません。現在の会社共通手当は会社の最新登録名を表示し、給与用の適用条件とは別です。登録変更前の給与用手当は折りたたんで保持します。共通の時間単位手当は対象月の時間数を入力して保存すると給与を再計算します。会社で適用開始月を設定する前は共通項目を給与に加えません。適用対象の会社で適用月の履歴が未登録の場合は給与計算を保留します。会社の編集値と、適用月を登録した給与用の条件は別に管理されます。個別設定の社内共通手当に適用開始月の未登録や開始前の表示がある場合は、その対象月にはまだ加算・控除していません。社内共通手当で給与形態と適用月を確認します。":
        "Register hourly, daily or monthly rates for each earning and deduction. Enter hours explicitly for the target month, or select recorded overtime, early-start or night-work hours. Daily rates use actual attendance days; multiple sites on the same day count as one day. Monthly rates apply once a month and are not prorated. Names and rates continue in later months until changed, so you do not need to register them every month. Added unit-based conditions take effect from the selected month. Edit existing individual allowances in this month's settings; in later months, they appear as continuing allowances. Monthly hours are not copied to the next month. Original storage locations are retained and the same allowance is not counted twice. Calculations remain pending when hours are missing. Finalized payroll is not changed. Company-wide allowances appear under Current company-wide allowances, while employee-specific settings appear under Individual allowances. Use Shared settings to change common settings. Original IDs and storage locations are retained even when names match; common items are not copied into individual settings and added twice. Current company-wide allowances show the company's latest registered names, separately from their payroll application conditions. Payroll allowances from before registration changes are retained in a collapsed section. Entering and saving the target month's hours for a common hourly allowance recalculates payroll. Common items are not added to payroll before the company sets an effective start month. For companies using these items, payroll calculations remain pending if the applicable month's history has not been registered. Company editing values and payroll conditions with registered application months are managed separately. If an individual-settings entry for an internal common allowance shows that its start month is missing or has not yet arrived, it is not added or deducted for that target month. Check the pay type and application month in Internal common allowances.",
    "日報に表示": "Show in daily reports",
    "申請中": "Request pending",
    "確認が必要な理由": "Why a review is needed",
    "社内共通手当の適用月が未登録のため、給与計算を保留しています。社内共通手当の適用月を確認してください。":
        "Payroll calculation is on hold because the application month for internal common allowances has not been registered. Check the application month in Internal common allowances.",
    "給与の確認月": "Payroll month to review",
    "自分のSKO ID": "My SKO ID",
    "該当するSKO IDが見つかりません": "No matching SKO ID found",
    "退勤の実勤務時間との連動は準備中です。登録名の表示だけでは給与へ反映されません。":
        "Linking to actual working hours recorded at clock-out is not yet available. Displaying a registered name alone does not apply it to payroll.",

    // Complete English UI and manual review.
    "LINE受付済み（配信確認はLINE側で）": "Accepted by LINE (check delivery in LINE)",
    "SKO保存済み・LINE送信未確認": "Saved in SKO; LINE delivery unconfirmed",
    "⑤ 保存して確定": "⑤ Save and finalize",
    "この区分の会社共通手当は未登録です。":
        "No company-wide allowances are registered in this category.",
    "この対象月は社内共通手当の適用開始前です。":
        "This target month is before the effective start month for internal common allowances.",
    "この月の入力待ちの日報はありません。": "No daily reports are awaiting entry this month.",
    "この月の給与計算に使う条件": "Conditions used for this month's payroll",
    "この給与形態の適用開始月は未登録です。社内共通手当で対象を確認して反映してください。":
        "The effective start month for this pay type has not been registered. Check the applicable items in Internal common allowances and apply them.",
    "会社に登録された共通の項目です。給与への適用状況は別に確認できます。":
        "These common items are registered for the company. You can check their payroll application status separately.",
    "会社共通の登録名を確認しています。": "Checking company-wide registered names.",
    "会社共通の登録名を確認できません。": "Could not check company-wide registered names.",
    "作業する現場（登録済みルート）": "Work site (registered route)",
    "保存済みの写真・位置情報です。アプリでは写真を押して拡大できます。":
        "These are saved photos and location details. In the app, tap a photo to enlarge it.",
    "保存済み給与の共通手当": "Company-wide allowances in saved payroll",
    "保存結果を確認できません。入力を保持し、再送を停止しています。":
        "Could not confirm the save result. Your input is retained and resubmission is paused.",
    "共通手当の設定を確認してください": "Check the company-wide allowance settings",
    "到着した現場を選んで記録してください。":
        "Select the site you have arrived at and save the record.",
    "報告者サインまで仮保存済みです。他の画面へ移動できます。当日の現場メンバーが責任者本人のサインをもらい、⑤「保存して確定」で完了します。確定前の変更は「手直し」から行います。":
        "The draft is saved with the reporter's signature. You can move to another screen. A site member working that day obtains the responsible person's own signature, then completes the report with ⑤ Save and finalize. Use Revise to make changes before finalizing.",
    "承認待ちの有給申請はありません": "No paid leave requests are awaiting approval",
    "承認待ちの現場データはありません": "No site data is awaiting approval",
    "日単位給与": "Daily pay",
    "時間単位給与": "Hourly pay",
    "時間数を保存して再計算": "Save hours and recalculate",
    "月単位給与": "Monthly pay",
    "未読": "Unread",
    "注文請書": "Order acknowledgment",
    "現在の現場から移動する時刻を記録します。": "Record the time you leave the current site.",
    "現場別日報を再開": "Resume site daily reports",
    "管理変更前の記録を確認しました":
        "The record from before the management change was confirmed",
    "自分の最新の打刻位置": "My latest clock-in/out location",
    "責任者サインを保存し、日報が完了しました":
        "The responsible person's signature was saved and the daily report is complete",
    "責任者サインを保存しました。⑤「保存して確定」で完了します。":
        "The responsible person's signature was saved. Complete the report with ⑤ Save and finalize.",
    "選んだ印影は新しく保存する帳票に反映します。過去の帳票は変更しません。":
        "The selected seal impression applies to newly saved documents. Previous documents are unchanged.",

    // Complete English UI and manual review.
    "未登録書類の通知": "missing-document notification",
    "車両の保存結果を確認できませんでした。入力は残っています。再保存前に車両一覧で登録状態を確認してください。":
        "The vehicle save result could not be confirmed. Your input is retained. Check the vehicle list before saving again.",
    "車両本体": "Vehicle details",
    "車両本体は保存済みです。{value0}の処理を完了できませんでした。同じ車両に再試行します。":
        "The vehicle details have been saved, but {value0} could not be completed. Retry for the same vehicle.",

    // Complete English UI and manual review.
    "LINE月別の表": "Monthly LINE tables",
    "− 減算": "− Subtract",
    "下請け": "Subcontractor",
    "今回だけ": "This time only",
    "入力途中": "In progress",
    "入力額をそのまま加減算（追加税なし・最終額調整）":
        "Add or subtract the entered amount (no extra tax; final-total adjustment)",
    "基本情報＋資格＋書類": "Basic information + qualifications + documents",
    "契約中": "Active contract",
    "契約中・変更承認待ち": "Active contract; change awaiting approval",
    "契約中・変更適用待ち": "Active contract; change awaiting application",
    "手入力された勤務原本の対象・重複・既存日報との関連を勤怠管理で確認してください。":
        "In Attendance management, check the scope and duplicates of the manually entered original work records, and their links to existing daily reports.",
    "手入力済み勤怠・給与との差異があるため、サインの保存を保留しています。勤怠管理で確認してください。":
        "Saving the signature is on hold because it differs from manually entered attendance or payroll. Check Attendance management.",
    "手動入力": "Manual entry",
    "既存の税・福利厚生を適用（計算前）":
        "Apply existing tax and welfare rules (before calculation)",
    "月単位の一覧表": "Monthly tables",
    "月単位の請求書一覧": "Monthly invoice list",
    "未契約": "No contract",
    "毎月": "Every month",
    "注文書を作成": "Create a purchase order",
    "注文請書を作成": "Create an order acknowledgment",
    "現場別の単価設定": "Rates by site",
    "確定待ち": "Awaiting finalization",
    "給料明細": "Payslip",
    "読み取り対象外": "Excluded from import",
    "退勤時刻": "Clock-out time",
    "退勤時刻（翌日）": "Clock-out time (next day)",
    "適用開始待ち": "Awaiting effective date",
    "＋ 加算": "+ Add",

    // Complete English UI and manual review.
    "{pageLabel}を登録": "Register {pageLabel}",

    // Complete English UI and manual review.
    "{ordinal}／{count}件目": "Item {ordinal} of {count}",
    "実績平均候補を選択（{months}か月）": "Actual-income average selected ({months} months)",
    "期間平均候補を選択（{months}か月）": "Period average selected ({months} months)",
    "出勤した日を勤務日として、位置情報＋写真で登録します。翌朝の退勤もこの夜勤に紐づきます。":
        "The work date is the date you start. Use location and photo; the following morning’s checkout stays with this shift.",
    "勤務区分の設定を確認できません / Shift settings unavailable":
        "Shift settings unavailable.",
    "日勤を退勤後、位置情報＋写真で夜勤を開始してください / Finish the current shift, then start night work with location and photo":
        "Finish the current shift, then start night work with location and photo.",
    "夜勤の設定を確認できません / Night shift unavailable": "Night shift unavailable.",
    "同日に夜勤扱いの既存記録があります。管理者に確認してください。":
        "A night shift is already recorded for this date. Ask your administrator to check it.",
    "2026-11-24改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "This beta edition was revised on 2026-11-24. Internal testing results will inform the final revision of every role manual and brochure before publication.",
    "2026-11-22改訂のベータ版です。社内試験の結果を反映し、公開前に全役割の説明書とパンフレットを最終改訂します。":
        "This beta edition was revised on 2026-11-22. Internal testing results will inform the final revision of every role manual and brochure before publication.",
    "2026-11-24改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "This beta edition was revised on 2026-11-24. It will be checked against real-device operation and updated before release.",
    "2026-11-22改訂のベータ版です。公開前に実機操作と照合して最終改訂します。":
        "This beta edition was revised on 2026-11-22. It will be checked against real-device operation and updated before release.",
    "帳票に載せる自由連絡先（任意・2件）": "Document contact details (optional, up to 2)",
    "請求書・支払証明書・注文書・請書・給与明細に表示します。個人プロフィールとは別です。":
        "Shown on invoices, payment certificates, orders, acceptances and payslips. These are separate from your personal profile.",
    "自由連絡先1・項目名": "Contact 1: label",
    "自由連絡先1・内容": "Contact 1: value",
    "自由連絡先2・項目名": "Contact 2: label",
    "自由連絡先2・内容": "Contact 2: value",
    "会社の自由連絡先は2件までです。": "You can enter up to two company contact details.",
    "会社の自由連絡先を確認してください。": "Check the company contact details.",
    "連絡先の項目名と内容を入力してください（項目名24文字・内容160文字まで）。":
        "Enter both the label and value (up to 24 and 160 characters).",
    "この書類の形式に対応していません。SKOを最新版に更新してください。":
        "This document format is not supported. Update SKO to the latest version.",
    "発行会社の連絡先を確認できません。":
        "Could not verify the issuing company's contact details.",
    "会社の連絡先を確認できません。": "Could not verify the company contact details.",
    "分": "min",
    "15分単位": "15-minute increments",
    "退勤内容を確認": "Review checkout details",
    "{value0}さんの{value1}時間": "{value0} — {value1} hours",
    "この時間にする": "Use this time",
    "現在: {value0}時間（変更しなければ保持）":
        "Current: {value0} hours (kept unless changed)",
    "24時間以内を選んでください。": "Choose a duration within 24 hours.",
  },
);

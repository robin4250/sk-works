import 'dart:math';

enum LineAutoReplyKind { dailyAttendance, monthlyNote }

class LineAutoReplyRule {
  const LineAutoReplyRule({
    this.id,
    this.revision = 0,
    this.kind = LineAutoReplyKind.dailyAttendance,
    required this.name,
    required this.sourceGroupId,
    required this.targetGroupId,
    required this.startDate,
    required this.instructions,
    required this.messageFormat,
  });

  final String? id;
  final int revision;
  final LineAutoReplyKind kind;
  final String name, sourceGroupId, targetGroupId, startDate;
  final String instructions, messageFormat;

  static const attendanceInstructions =
      'LINEに届いた朝の出勤報告から、その日の現場と出勤者を拾う。\n'
      '朝の出勤者全員について、定時・残業・早出などの〆報告がそろったら、1日分をまとめる。\n'
      '「第1現場定時」など現場全体の報告は、その現場の出勤者全員に適用する。'
      '残業時間などの対象者が不明な場合は保留する。\n'
      '報告がない人を定時・欠勤扱いにしない。日付・現場・名前が不明、または報告が矛盾する場合も保留する。\n'
      '本文に日付がある場合はその日付を使い、ない場合は日本時間の受信日を使う。'
      '別日の報告を混ぜない。\n'
      'SKOに登録済みの出勤データで補完しない。\n'
      '現場別に名前・定時・残業・早出を短くまとめ、同じ日の内容を重複投稿しない。'
      '\n訂正・変更・取り消しの報告も継続して拾う。'
      '「訂正」と書かれていなくても、元の報告を変更する追記は訂正候補として照合する。\n'
      '対象の日付・現場・人・訂正項目と元のLINE報告を特定し、'
      '出勤者の追加・取り消し・現場移動、定時・残業・早出・手当・夜勤の変更を拾う。'
      '訂正前後と根拠の報告を残し、同じ報告を二重に加算しない。\n'
      '日付を省略した訂正は元の報告の対象日に結び付ける。'
      '訂正対象を特定できない場合は受信日の出勤にせず保留する。'
      '単なる矛盾や別の人の報告を、自動で訂正と決めつけない。\n'
      '投稿前なら訂正を反映して出勤者・〆状況・合計を再確認し、全員分がそろうまで待つ。'
      '投稿後の訂正は、元のまとめと訂正内容を示して確認待ちにし、確定後の内容を月次集計に使う。';

  static const attendanceFormat =
      '{日付}　{人数}名\n'
      '{現場別の名前・定時・残業・早出}\n'
      '合計：{人数}名／残業{残業合計}h';

  static const monthlyInstructions =
      'その1と同じLINEの出勤・〆報告から、確定した1か月分を現場別に集計する。\n'
      '日本時間でその月の最終日を過ぎ、対象月の全日分の〆がそろったら、投稿先チャットのノートに載せる。'
      '未確定・未報告・矛盾が残る間は待つ。休みの日を出勤に数えない。\n'
      '見出しを「○年○月分の集計」にする。対象月以外の出勤は混ぜない。\n'
      '現場ごとに、出勤の合計・残業の合計・早出の合計・手当の合計・夜勤の合計を載せる。\n'
      '最後に全現場の総合計として、出勤・早出・残業・手当を載せる。\n'
      '手当は回数で集計し、金額は載せない。時間・出勤・回数を足し合わせた数値は作らない。\n'
      'SKOの登録済み出勤で補完しない。同じ対象月のノートを重複作成しない。'
      '掲載後の訂正は確認待ちにする。';

  static const monthlyFormat =
      '{年}年{月}月分の集計\n\n'
      '【{現場名}】\n'
      '出勤：{現場の出勤合計}\n'
      '残業：{現場の残業合計}\n'
      '早出：{現場の早出合計}\n'
      '手当：{現場の手当回数}回\n'
      '夜勤：{現場の夜勤合計}\n'
      '{現場ごとに繰り返す}\n\n'
      '【総合計】\n'
      '出勤：{全現場の出勤合計}\n'
      '早出：{全現場の早出合計}\n'
      '残業：{全現場の残業合計}\n'
      '手当：{全現場の手当回数}回';

  static String _newId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  factory LineAutoReplyRule.attendance({
    String sourceGroupId = '',
    String targetGroupId = '',
  }) => LineAutoReplyRule(
    id: _newId(),
    name: 'その1：日ごとの出勤まとめ',
    sourceGroupId: sourceGroupId,
    targetGroupId: targetGroupId,
    startDate: '2026-12-01',
    instructions: attendanceInstructions,
    messageFormat: attendanceFormat,
  );

  factory LineAutoReplyRule.monthlyNote({
    String sourceGroupId = '',
    String targetGroupId = '',
  }) => LineAutoReplyRule(
    id: _newId(),
    kind: LineAutoReplyKind.monthlyNote,
    name: 'その2：月の現場別集計をノートへ',
    sourceGroupId: sourceGroupId,
    targetGroupId: targetGroupId,
    startDate: '2026-12-01',
    instructions: monthlyInstructions,
    messageFormat: monthlyFormat,
  );

  factory LineAutoReplyRule.fromJson(Map<String, dynamic> row) {
    final config = Map<String, dynamic>.from(row['config'] as Map);
    if (row['state'] != 'draft' ||
        (config['version'] != 1 && config['version'] != 2) ||
        (config['version'] == 2 &&
            !['daily_attendance', 'monthly_note'].contains(config['kind']))) {
      throw const FormatException('未対応のルールです。');
    }
    return LineAutoReplyRule(
      id: row['id'] as String,
      revision: row['revision'] as int,
      kind: config['kind'] == 'monthly_note'
          ? LineAutoReplyKind.monthlyNote
          : LineAutoReplyKind.dailyAttendance,
      name: config['name'] as String,
      sourceGroupId: config['source_group_id'] as String,
      targetGroupId: config['target_group_id'] as String,
      startDate: config['start_date'] as String,
      instructions: config['instructions'] as String,
      messageFormat: config['message_format'] as String,
    );
  }

  String? validate() {
    if (name.trim().isEmpty || name.trim().length > 80) {
      return 'ルール名を80文字以内で入力してください。';
    }
    if (sourceGroupId.isEmpty || targetGroupId.isEmpty) {
      return '拾うトークと投稿先を選んでください。';
    }
    if (sourceGroupId == targetGroupId) return '投稿先は別のトークを選んでください。';
    final date = DateTime.tryParse(startDate);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(startDate) ||
        date == null ||
        date.toIso8601String().substring(0, 10) != startDate) {
      return '開始日を確認してください。';
    }
    if (instructions.trim().isEmpty || instructions.trim().length > 4000) {
      return '投稿条件を4000文字以内で入力してください。';
    }
    if (messageFormat.trim().isEmpty || messageFormat.trim().length > 2000) {
      return '文章の形式を2000文字以内で入力してください。';
    }
    return null;
  }

  Map<String, dynamic> toConfig() => {
    'version': 2,
    'kind': kind == LineAutoReplyKind.monthlyNote
        ? 'monthly_note'
        : 'daily_attendance',
    'name': name.trim(),
    'source_group_id': sourceGroupId,
    'target_group_id': targetGroupId,
    'start_date': startDate,
    'instructions': instructions.trim(),
    'message_format': messageFormat.trim(),
  };
}

class LineAutoReplyWorkspace {
  const LineAutoReplyWorkspace({required this.groups, required this.rules});
  final List<Map<String, dynamic>> groups;
  final List<LineAutoReplyRule> rules;

  factory LineAutoReplyWorkspace.fromJson(Map<String, dynamic> value) {
    if (value['version'] != 1 ||
        value['can_edit'] != true ||
        value['runtime_enabled'] != false) {
      throw const FormatException('設定の権限または状態を確認できません。');
    }
    return LineAutoReplyWorkspace(
      groups: [
        for (final row in value['groups'] as List)
          Map<String, dynamic>.from(row as Map),
      ],
      rules: [
        for (final row in value['rules'] as List)
          LineAutoReplyRule.fromJson(Map<String, dynamic>.from(row as Map)),
      ],
    );
  }

  LineAutoReplyRule initialRule({
    LineAutoReplyKind kind = LineAutoReplyKind.dailyAttendance,
  }) {
    // Never fall back to a different company, old LINE source or production destination.
    String match(String name, {bool source = false}) {
      final rows = groups
          .where(
            (g) =>
                g['name'] == name && (!source || g['is_line_source'] == true),
          )
          .toList();
      return rows.length == 1 ? rows.single['id'] as String : '';
    }

    final create = kind == LineAutoReplyKind.monthlyNote
        ? LineAutoReplyRule.monthlyNote
        : LineAutoReplyRule.attendance;
    return create(
      sourceGroupId: match('すみだ建設（株）', source: true).isNotEmpty
          ? match('すみだ建設（株）', source: true)
          : match('すみだ建設(株)', source: true),
      targetGroupId:
          groups.any((g) => g['name'] == '出勤まとめ（テスト）' && g['can_post'] == true)
          ? match('出勤まとめ（テスト）')
          : '',
    );
  }
}

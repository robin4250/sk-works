import 'dart:convert';

/// A private, user-selected review file. It never authorizes a write or replaces
/// current server identity/source checks, and contains no signature or password.
class PreparedPastAttendance {
  PreparedPastAttendance._(this.companyId, this.groupId, this.rows);
  final String companyId, groupId;
  final List<Map<String, dynamic>> rows;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
  );
  factory PreparedPastAttendance.decode(String text, {DateTime? now}) {
    if (utf8.encode(text).length > 1024 * 1024) {
      throw const FormatException('入力候補ファイルが大きすぎます。');
    }
    final raw = jsonDecode(text);
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['company_id'] is! String ||
        !_uuid.hasMatch(raw['company_id']) ||
        raw['group_id'] is! String ||
        !_uuid.hasMatch(raw['group_id']) ||
        raw['rows'] is! List ||
        (raw['rows'] as List).isEmpty ||
        (raw['rows'] as List).length > 100) {
      throw const FormatException('入力候補の形式を確認してください。');
    }
    final todayUtc = (now ?? DateTime.now()).toUtc().add(
      const Duration(hours: 9),
    );
    final today = DateTime(todayUtc.year, todayUtc.month, todayUtc.day);
    final result = <Map<String, dynamic>>[];
    final keys = <String>{};
    for (final value in raw['rows'] as List) {
      if (value is! Map) throw const FormatException('入力候補の行を確認してください。');
      final row = Map<String, dynamic>.from(value);
      for (final key in [
        'worker_id',
        'site_id',
        'source_message_id',
        'completion_source_message_id',
      ]) {
        if (row[key] is! String || !_uuid.hasMatch(row[key])) {
          throw const FormatException('作業員・現場・元投稿の対応を確認してください。');
        }
      }
      for (final key in ['worker_name', 'site_name', 'source_worker_label']) {
        if (row[key] is! String || (row[key] as String).trim().isEmpty) {
          throw const FormatException('作業員名と現場名を確認してください。');
        }
      }
      if (!(row['worker_name'] as String)
              .replaceAll(' ', '')
              .replaceAll('　', '')
              .contains(row['source_worker_label'] as String) ||
          (row['source_worker_label'] as String).length < 2) {
        throw const FormatException('投稿の作業員名と登録名が一致しません。');
      }
      final dateText = row['work_date'];
      final date = DateTime.tryParse('$dateText');
      if (dateText is! String ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateText) ||
          date == null ||
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}' !=
              dateText ||
          !date.isBefore(today)) {
        throw const FormatException('昨日以前の正しい勤務日を確認してください。');
      }
      if (!const {'day', 'night'}.contains(row['work_category']) ||
          row['man_days'] is! num ||
          !const [.5, 1].contains(row['man_days'])) {
        throw const FormatException('日勤・夜勤と人工を確認してください。');
      }
      for (final field in ['overtime_hours', 'early_hours', 'night_hours']) {
        final n = row[field];
        if (n is! num || !n.isFinite || n < 0 || n > 24) {
          throw const FormatException('残業・早出・夜間時間を確認してください。');
        }
      }
      if (row['allowance_names'] is! List ||
          (row['allowance_names'] as List).any(
            (v) => v is! String || v.trim().isEmpty,
          ) ||
          row['evidence'] is! Map ||
          row['evidence']['roster'] is! String ||
          row['evidence']['completion'] is! String ||
          row['review_flags'] is! List ||
          (row['review_flags'] as List).any((v) => v is! String)) {
        throw const FormatException('元投稿・手当・確認事項を確認してください。');
      }
      final roster = row['evidence']['roster'] as String;
      final completion = row['evidence']['completion'] as String;
      final normalized = _digits(roster);
      final expectedHeader = RegExp('^${date.month}月${date.day}日(?:[^0-9]|\$)');
      if (!expectedHeader.hasMatch(normalized) ||
          !roster.contains(row['source_worker_label']) ||
          !roster.contains(row['site_name']) ||
          !completion.contains(row['site_name']) ||
          normalized.split('\n').first.contains('夜勤') !=
              (row['work_category'] == 'night')) {
        throw const FormatException('勤務日・作業員・現場と元投稿が一致しません。');
      }
      if (row['man_days'] == .5 &&
          !RegExp(r'半人[工区]|0[.．]5').hasMatch(completion)) {
        throw const FormatException('半人工の根拠を確認してください。');
      }
      final key = jsonEncode([
        row['worker_id'],
        dateText,
        row['site_id'],
        row['work_category'],
      ]);
      if (!keys.add(key)) throw const FormatException('同じ勤務が入力候補に重複しています。');
      result.add(Map.unmodifiable(row));
    }
    return PreparedPastAttendance._(
      raw['company_id'],
      raw['group_id'],
      List.unmodifiable(result),
    );
  }
  static String _digits(String v) {
    const f = '０１２３４５６７８９';
    for (var i = 0; i < f.length; i++) {
      v = v.replaceAll(f[i], '$i');
    }
    return v;
  }

  List<Map<String, dynamic>> get days =>
      rows.where((r) => r['work_category'] == 'day').toList();
  List<Map<String, dynamic>> get nights =>
      rows.where((r) => r['work_category'] == 'night').toList();
  static String recordKey(Map row) => jsonEncode([
    row['worker_id'],
    row['work_date'],
    row['site_id'],
    row['work_category'],
  ]);
  static Map<String, dynamic> requestItem(Map<String, dynamic> r) => {
    'date': r['work_date'],
    'workerName': r['worker_name'],
    'siteName': r['site_name'],
    'manDays': r['man_days'],
    'workCategory': r['work_category'],
    'overtimeHours': r['overtime_hours'],
    'earlyHours': r['early_hours'],
    'nightHours': r['night_hours'],
    'allowanceYen': 0,
    'allowanceNames': r['allowance_names'],
    'notes':
        '管理者確認入力 / roster:${r['source_message_id']} / completion:${r['completion_source_message_id']}',
  };
}

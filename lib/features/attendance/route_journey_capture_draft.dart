import 'dart:convert';
import 'dart:math';

/// Fixed command identity and raw evidence; server work_date is never provided.
class RouteJourneyCaptureDraft {
  RouteJourneyCaptureDraft({
    required this.userId,
    required this.companyId,
    required this.sourceId,
    required this.stopId,
    required this.originKind,
    this.visitKind,
    this.startCaptureId,
    required Map<String, Object?> payload,
    DateTime? preparedAt,
  }) : id = _uuid(),
       preparedAt = (preparedAt ?? DateTime.now()).toUtc(),
       payload = _freeze(payload) as Map<String, Object?> {
    if ((visitKind != null && !['start', 'end'].contains(visitKind)) ||
        (visitKind == null && startCaptureId != null) ||
        (visitKind == 'end' && (startCaptureId?.trim().isEmpty ?? true)) ||
        (visitKind == 'start' && startCaptureId != null)) {
      throw ArgumentError('訪問の開始・終了対象を確認してください');
    }
  }
  RouteJourneyCaptureDraft._({
    required this.id,
    required this.userId,
    required this.companyId,
    required this.sourceId,
    required this.stopId,
    required this.originKind,
    required this.preparedAt,
    required this.payload,
    this.visitKind,
    this.startCaptureId,
  });
  factory RouteJourneyCaptureDraft.restore(String encoded) {
    final data = jsonDecode(encoded) as Map;
    final payload = Map<String, Object?>.from(data['payload'] as Map);
    final prepared = DateTime.tryParse(data['prepared_at']?.toString() ?? '');
    if (![1, 2].contains(data['version']) ||
        prepared == null ||
        (data['version'] == 1 &&
            (data.containsKey('visit_kind') ||
                data.containsKey('start_capture_id'))) ||
        (data['version'] == 2 &&
            (!['start', 'end'].contains(data['visit_kind']) ||
                data['start_capture_id'] is! String ||
                (data['start_capture_id'] as String).isEmpty ||
                (data['visit_kind'] == 'start' &&
                    data['start_capture_id'] != data['id']) ||
                (data['visit_kind'] == 'end' &&
                    data['start_capture_id'] == data['id']))) ||
        [
          'id',
          'user_id',
          'company_id',
          'source_id',
          'stop_id',
        ].any((key) => data[key] is! String || (data[key] as String).isEmpty) ||
        !['company', 'direct'].contains(data['origin_kind']) ||
        payload['capture_contract_version'] != 1 ||
        payload.containsKey('work_date') ||
        payload.containsKey('confirmed_at')) {
      throw StateError('保留中の途中現場記録を確認できません');
    }
    return RouteJourneyCaptureDraft._(
      id: data['id'],
      userId: data['user_id'],
      companyId: data['company_id'],
      sourceId: data['source_id'],
      stopId: data['stop_id'],
      originKind: data['origin_kind'],
      visitKind: data['version'] == 2 ? data['visit_kind'] : null,
      startCaptureId: data['version'] == 2 ? data['start_capture_id'] : null,
      preparedAt: prepared.toUtc(),
      payload: _freeze(payload) as Map<String, Object?>,
    );
  }
  final String id, userId, companyId, sourceId, stopId, originKind;
  final String? visitKind, startCaptureId;
  String? get visitStartId => visitKind == 'start' ? id : startCaptureId;
  final DateTime preparedAt;
  final Map<String, Object?> payload;
  String get encoded => jsonEncode({
    'version': visitKind == null ? 1 : 2,
    if (visitKind != null) 'visit_kind': visitKind,
    if (visitKind != null) 'start_capture_id': visitStartId,
    'id': id,
    'user_id': userId,
    'company_id': companyId,
    'source_id': sourceId,
    'stop_id': stopId,
    'origin_kind': originKind,
    'prepared_at': preparedAt.toIso8601String(),
    'payload': payload,
  });
  bool canInsertOn(DateTime now) {
    String day(DateTime value) => value
        .toUtc()
        .add(const Duration(hours: 9))
        .toIso8601String()
        .substring(0, 10);
    return day(preparedAt) == day(now);
  }

  bool matchesRow(Map<String, dynamic> row) {
    final raw = row['payload'];
    return (visitKind == null ||
            (row['visit_kind'] == visitKind &&
                row['start_capture_id'] == visitStartId)) &&
        row['id'] == id &&
        row['company_id'] == companyId &&
        row['created_by'] == userId &&
        row['source_clock_in_id'] == sourceId &&
        row['route_stop_id'] == stopId &&
        row['origin_kind'] == originKind &&
        row['work_date'] is String &&
        row['recorded_at'] is String &&
        raw is Map &&
        raw.length == payload.length &&
        payload.entries.every(
          (entry) => _sameJson(raw[entry.key], entry.value),
        );
  }

  static Object? _freeze(Object? value) {
    if (value is Map) {
      return Map<String, Object?>.unmodifiable({
        for (final entry in value.entries)
          entry.key.toString(): _freeze(entry.value),
      });
    }
    if (value is List) {
      return List<Object?>.unmodifiable(value.map(_freeze));
    }
    return value;
  }

  static bool _sameJson(Object? a, Object? b) {
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every(
            (key) => b.containsKey(key) && _sameJson(a[key], b[key]),
          );
    }
    if (a is List && b is List) {
      return a.length == b.length &&
          List.generate(
            a.length,
            (index) => index,
          ).every((index) => _sameJson(a[index], b[index]));
    }
    return a == b;
  }

  static String _uuid() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final h = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}

Future<Map<String, dynamic>> recoverRouteJourneyCapture(
  RouteJourneyCaptureDraft draft, {
  required Future<Map<String, dynamic>?> Function() readExact,
  required Future<Map<String, dynamic>> Function() insert,
}) async {
  Map<String, dynamic> check(Map<String, dynamic> row) {
    if (!draft.matchesRow(row)) throw StateError('保留中の途中現場記録が一致しません');
    return row;
  }

  final existing =
      await readExact(); // Failure MUST NOT fall through to insert.
  if (existing != null) return check(existing);
  try {
    return check(await insert());
  } catch (_) {
    final recovered = await readExact();
    if (recovered == null) rethrow;
    return check(recovered);
  }
}

/// A saved move awaiting an explicit report choice. It is never a new visit.
class RouteVisitReportPending {
  RouteVisitReportPending._({
    required this.move,
    required this.workDate,
    required this.choice,
  });
  factory RouteVisitReportPending.fromSaved(
    RouteJourneyCaptureDraft move,
    Map<String, dynamic> saved,
  ) {
    if (move.visitKind != 'end' ||
        !move.matchesRow(saved) ||
        !RegExp(
          r'^\d{4}-\d{2}-\d{2}$',
        ).hasMatch(saved['work_date']?.toString() ?? '') ||
        DateTime.tryParse(saved['work_date'] as String) == null) {
      throw StateError('日報対象の保存済み現場移動を確認できません');
    }
    return RouteVisitReportPending._(
      move: move,
      workDate: saved['work_date'] as String,
      choice: 'undecided',
    );
  }
  factory RouteVisitReportPending.restore(String encoded) {
    final data = jsonDecode(encoded);
    if (data is! Map ||
        data['version'] != 1 ||
        data['move'] is! String ||
        !['undecided', 'create', 'skip'].contains(data['choice']) ||
        data['work_date'] is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(data['work_date'] as String) ||
        DateTime.tryParse(data['work_date'] as String) == null) {
      throw StateError('保留中の現場日報を確認できません');
    }
    final move = RouteJourneyCaptureDraft.restore(data['move'] as String);
    if (move.visitKind != 'end') throw StateError('保存済み移動の対象を確認してください');
    return RouteVisitReportPending._(
      move: move,
      workDate: data['work_date'] as String,
      choice: data['choice'] as String,
    );
  }
  final RouteJourneyCaptureDraft move;
  final String workDate, choice;
  String get userId => move.userId;
  String get companyId => move.companyId;
  String get sourceId => move.sourceId;
  String get stopId => move.stopId;
  String get startCaptureId => move.visitStartId!;
  String get endCaptureId => move.id;
  String get encoded => jsonEncode({
    'version': 1,
    'move': move.encoded,
    'work_date': workDate,
    'choice': choice,
  });
  RouteVisitReportPending withChoice(String value) {
    if (!['create', 'skip'].contains(value)) {
      throw ArgumentError.value(value, 'choice');
    }
    return RouteVisitReportPending._(
      move: move,
      workDate: workDate,
      choice: value,
    );
  }
}

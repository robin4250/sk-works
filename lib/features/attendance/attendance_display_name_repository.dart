import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/language_controller.dart';

typedef AttendanceDisplayNameParts = ({String surname, String givenName});

String _text(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

/// Company-specific display overrides, never edits to the formal worker name.
/// The month is an authorization scope, not a historical-name snapshot.
class AttendanceDisplayNameRepository {
  AttendanceDisplayNameRepository(this._client, {this.expectedCompanyId}) {
    if (expectedCompanyId != null && !_uuid(expectedCompanyId)) {
      throw const FormatException('Invalid attendance company.');
    }
  }

  final SupabaseClient _client;
  final String? expectedCompanyId;
  int _epoch = 0;
  String? _loadedActor, _loadedCompany, _loadedMonth;
  bool _editable = false;

  bool get canEdit {
    try {
      return _editable && _loadedActor == _identity();
    } catch (_) {
      return false;
    }
  }

  String? get companyId => canReadCurrent ? _loadedCompany : null;

  bool get canReadCurrent {
    try {
      return _loadedActor != null && _loadedActor == _identity();
    } catch (_) {
      return false;
    }
  }

  void clear() {
    _epoch++;
    _loadedActor = _loadedCompany = _loadedMonth = null;
    _editable = false;
  }

  static bool _uuid(Object? value) =>
      value is String &&
      RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(value);

  static String _month(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-01';

  String _identity() {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired) {
      throw StateError(
        _text('ログイン状態を確認してください。', 'Check your sign-in session.'),
      );
    }
    try {
      final parts = session.accessToken.split('.');
      if (parts.length != 3) {
        throw const FormatException();
      }
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (claims is! Map ||
          claims['sub'] != session.user.id ||
          !_uuid(claims['sub']) ||
          !_uuid(claims['session_id']) ||
          claims['exp'] is! int ||
          (claims['exp'] as int) <=
              DateTime.now().millisecondsSinceEpoch ~/ 1000) {
        throw const FormatException();
      }
      return '${claims['sub']}/${claims['session_id']}';
    } catch (_) {
      throw StateError(
        _text('ログイン状態を確認してください。', 'Check your sign-in session.'),
      );
    }
  }

  Future<T> _withActor<T>(
    Future<T> Function(String key, String actor, String bearer) operation,
  ) async {
    final key = _identity();
    final actor = _client.auth.currentUser!.id;
    final bearer = _client.auth.currentSession!.accessToken;
    var invalidated = false;
    final subscription = _client.auth.onAuthStateChange.listen((_) {
      try {
        if (_identity() != key) {
          invalidated = true;
        }
      } catch (_) {
        invalidated = true;
      }
    });
    try {
      final result = await operation(key, actor, bearer);
      if (invalidated || _identity() != key) {
        throw StateError(
          _text('ログイン状態が変わりました。', 'Your sign-in session changed.'),
        );
      }
      return result;
    } finally {
      await subscription.cancel();
    }
  }

  ({
    String companyId,
    bool canEdit,
    Map<String, AttendanceDisplayNameParts> names,
  })
  _decode(Object? raw, String actor, String month, {String? expectedCompany}) {
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        !_uuid(raw['company_id']) ||
        raw['user_id'] != actor ||
        raw['month'] != month ||
        raw['can_edit'] is! bool ||
        raw['names'] is! List ||
        (raw['names'] as List).length > 10000 ||
        (expectedCompany != null && raw['company_id'] != expectedCompany) ||
        raw.keys.any(
          (key) => !const {
            'contract_version',
            'company_id',
            'user_id',
            'month',
            'can_edit',
            'names',
          }.contains(key),
        )) {
      throw FormatException(
        _text(
          '表示用の姓名設定を確認できませんでした。',
          'Invalid attendance display-name response.',
        ),
      );
    }
    final names = <String, AttendanceDisplayNameParts>{};
    for (final item in raw['names'] as List) {
      if (item is! Map ||
          !_uuid(item['worker_id']) ||
          item['surname'] is! String ||
          item['given_name'] is! String ||
          item.keys.any(
            (key) =>
                !const {'worker_id', 'surname', 'given_name'}.contains(key),
          )) {
        throw const FormatException('Invalid attendance display-name item.');
      }
      final id = item['worker_id'] as String;
      final family = item['surname'] as String,
          given = item['given_name'] as String;
      _validate(family, given, allowClear: false);
      if (names.containsKey(id) ||
          family != family.trim() ||
          given != given.trim()) {
        throw const FormatException(
          'Duplicate or invalid attendance display name.',
        );
      }
      names[id] = (surname: family, givenName: given);
    }
    return (
      companyId: raw['company_id'] as String,
      canEdit: raw['can_edit'] as bool,
      names: Map.unmodifiable(names),
    );
  }

  static void _validate(String family, String given, {bool allowClear = true}) {
    if (family.runes.length > 64 ||
        given.runes.length > 64 ||
        RegExp(r'[\u0000-\u001f\u007f-\u009f]').hasMatch('$family$given') ||
        (family.isEmpty && (given.isNotEmpty || !allowClear))) {
      throw FormatException(
        _text(
          '姓を確認し、各欄を64文字以内で入力してください。',
          'Set a surname and use at most 64 characters per field.',
        ),
      );
    }
  }

  Future<Map<String, AttendanceDisplayNameParts>> load(DateTime month) async {
    final epoch = ++_epoch, period = _month(month);
    _editable = false;
    _loadedActor = _loadedCompany = _loadedMonth = null;
    final result = await _withActor((key, actor, bearer) async {
      final raw = await _client
          .rpc(
            'attendance_display_name_workspace78',
            params: {'p_month': period},
          )
          .setHeader('Authorization', 'Bearer $bearer');
      final decoded = _decode(
        raw,
        actor,
        period,
        expectedCompany: expectedCompanyId,
      );
      if (epoch != _epoch || _identity() != key) {
        throw StateError(
          _text('表示する月が変わりました。', 'The attendance view changed.'),
        );
      }
      return (key: key, workspace: decoded);
    });
    if (epoch != _epoch || _identity() != result.key) {
      throw StateError(_text('表示する月が変わりました。', 'The attendance view changed.'));
    }
    _loadedActor = result.key;
    _loadedCompany = result.workspace.companyId;
    _loadedMonth = period;
    _editable = result.workspace.canEdit;
    return result.workspace.names;
  }

  Future<Map<String, AttendanceDisplayNameParts>> save(
    String workerId,
    DateTime month, {
    required String surname,
    required String givenName,
  }) async {
    final family = surname.trim(), given = givenName.trim();
    _validate(family, given);
    final period = _month(month), company = _loadedCompany, epoch = _epoch;
    if (!_uuid(workerId) ||
        !canEdit ||
        _loadedMonth != period ||
        company == null) {
      throw StateError(
        _text(
          '編集権限を確認してから設定を開き直してください。',
          'Reload the editable attendance view first.',
        ),
      );
    }
    try {
      final decoded = await _withActor((key, actor, bearer) async {
        if (key != _loadedActor) {
          throw StateError('Attendance session changed.');
        }
        final raw = await _client
            .rpc(
              'save_attendance_display_name78',
              params: {
                'p_worker_id': workerId,
                'p_month': period,
                'p_surname': family,
                'p_given_name': given,
              },
            )
            .setHeader('Authorization', 'Bearer $bearer');
        final decoded = _decode(raw, actor, period, expectedCompany: company);
        final saved = decoded.names[workerId];
        if (epoch != _epoch ||
            _identity() != key ||
            !decoded.canEdit ||
            (family.isEmpty
                ? saved != null
                : saved != (surname: family, givenName: given))) {
          throw StateError(
            _text(
              '設定結果を確認できません。再読み込みしてください。',
              'Reload to verify the saved display name.',
            ),
          );
        }
        return decoded;
      });
      if (epoch != _epoch) {
        throw StateError(
          _text('表示する月が変わりました。', 'The attendance view changed.'),
        );
      }
      _editable = decoded.canEdit;
      return decoded.names;
    } catch (_) {
      if (epoch == _epoch) {
        _editable = false;
      }
      rethrow;
    }
  }
}

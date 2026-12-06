import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'site_order_journal_serial.dart';

bool _id(Object? value) =>
    value is String &&
    RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$').hasMatch(value);

String _markerPrefix(String actor, String company, String site) {
  if (![actor, company, site].every(_id)) throw StateError('会社・現場を確認してください。');
  return 'sko.site_order.lifecycle_retired.v1.$actor.$company.$site.';
}

/// Separate cancellation evidence; never relabels a deleted/edited order as sent.
/// The server still rejects every retired reference; this only filters local UI.
Set<String> siteOrderRetiredDocuments64(
  SharedPreferences prefs,
  String actor,
  String company,
  String site,
) {
  final prefix = _markerPrefix(actor, company, site);
  final result = <String>{};
  for (final key in prefs.getKeys().where((key) => key.startsWith(prefix))) {
    final raw = jsonDecode(prefs.getString(key)!);
    const keys = {
      'document_id',
      'order_id',
      'request_id',
      'new_revision',
      'operation_state',
      'old_reference_retired',
    };
    if (raw is! Map ||
        raw.length != keys.length ||
        !raw.keys.every(keys.contains) ||
        !['document_id', 'order_id', 'request_id'].every((k) => _id(raw[k])) ||
        key != '$prefix${raw['document_id']}' ||
        raw['new_revision'] is! int ||
        (raw['new_revision'] as int) < 2 ||
        raw['old_reference_retired'] != true ||
        !const {
          'revision_prepared',
          'issuer_listing_hidden',
        }.contains(raw['operation_state'])) {
      throw StateError('注文書の変更履歴を確認してください。');
    }
    result.add(raw['document_id'] as String);
  }
  return result;
}

Set<String> siteOrderSharedLifecycleDocuments64(
  SharedPreferences prefs,
  String actor,
  String company,
  String site,
) {
  final prefix = _markerPrefix(
    actor,
    company,
    site,
  ).replaceFirst('lifecycle_retired', 'lifecycle_shared_change');
  final result = <String>{};
  for (final key in prefs.getKeys().where((k) => k.startsWith(prefix))) {
    final raw = jsonDecode(prefs.getString(key)!);
    const keys = {
      'document_id',
      'order_id',
      'request_id',
      'new_revision',
      'operation_state',
      'recipient_stored',
    };
    if (raw is! Map ||
        raw.length != keys.length ||
        !raw.keys.every(keys.contains) ||
        !const [
          'document_id',
          'order_id',
          'request_id',
        ].every((k) => _id(raw[k])) ||
        key != '$prefix${raw['document_id']}' ||
        raw['new_revision'] is! int ||
        (raw['new_revision'] as int) < 2 ||
        raw['recipient_stored'] != true ||
        !const {
          'revision_prepared',
          'issuer_listing_hidden',
        }.contains(raw['operation_state'])) {
      throw StateError('注文書の変更履歴を確認してください。');
    }
    result.add(raw['document_id'] as String);
  }
  return result;
}

class SiteOrderLifecycleJournal64 {
  SiteOrderLifecycleJournal64({
    Future<SharedPreferences> Function()? preferences,
  }) : _preferences = preferences ?? SharedPreferences.getInstance;
  final Future<SharedPreferences> Function() _preferences;

  String _key(String actor, String company, String order) {
    if (![actor, company, order].every(_id)) {
      throw StateError('注文書の識別情報を確認してください。');
    }
    return 'sko.site_order.lifecycle_pending.v1.$actor.$company.$order';
  }

  Map<String, dynamic> _decode(Object? raw, String order) {
    const keys = {
      'order_id',
      'request_id',
      'kind',
      'expected_revision',
      'session_id',
      'prepare',
      'connection_fingerprint',
    };
    if (raw is! Map ||
        (raw.length != keys.length && raw.length != keys.length + 1) ||
        !raw.keys.every((k) => keys.contains(k) || k == 'old_reference') ||
        !keys.every(raw.containsKey) ||
        raw['order_id'] != order ||
        !['order_id', 'request_id', 'session_id'].every((k) => _id(raw[k])) ||
        !const {'revise', 'delete'}.contains(raw['kind']) ||
        raw['expected_revision'] is! int ||
        (raw['expected_revision'] as int) < 1) {
      throw StateError('注文書の変更状態を確認してください。');
    }
    // A previous seven-field record remains quarantined and readable. Never
    // infer its old reference from the already-changed current server context.
    if (raw.containsKey('old_reference')) {
      final old = raw['old_reference'];
      const oldKeys = {'site_id', 'document_id', 'operation_id', 'shared'};
      if (old is! Map ||
          old.length != oldKeys.length ||
          !old.keys.every(oldKeys.contains) ||
          !const [
            'site_id',
            'document_id',
            'operation_id',
          ].every((k) => _id(old[k])) ||
          old['shared'] is! bool ||
          old['document_id'] == old['operation_id']) {
        throw StateError('変更前の注文書を確認してください。');
      }
    }
    final prepare = raw['prepare'];
    if (raw['kind'] == 'delete') {
      if (prepare != null || raw['connection_fingerprint'] != null) {
        throw StateError('注文書の変更状態を確認してください。');
      }
    } else {
      const ids = {
        'site_id',
        'trade_id',
        'document_id',
        'local_id',
        'request_id',
        'session_id',
      };
      if (raw['connection_fingerprint'] is! String ||
          !RegExp(
            r'^[a-f0-9]{64}$',
          ).hasMatch(raw['connection_fingerprint'] as String) ||
          prepare is! Map ||
          prepare.length != ids.length ||
          !prepare.keys.every(ids.contains) ||
          !prepare.values.every(_id) ||
          prepare['session_id'] != raw['session_id'] ||
          (raw.containsKey('old_reference') &&
              ((raw['old_reference'] as Map)['site_id'] != prepare['site_id'] ||
                  (raw['old_reference'] as Map)['document_id'] ==
                      prepare['document_id'])) ||
          {
                prepare['document_id'],
                prepare['local_id'],
                prepare['request_id'],
                raw['request_id'],
              }.length !=
              4) {
        throw StateError('訂正版の識別情報を確認してください。');
      }
    }
    return Map<String, dynamic>.from(jsonDecode(jsonEncode(raw)) as Map);
  }

  Future<Map<String, dynamic>?> read(
    String actor,
    String company,
    String order,
  ) => siteOrderJournalSerial(() async {
    final prefs = await _preferences();
    await prefs.reload();
    final raw = prefs.getString(_key(actor, company, order));
    return raw == null ? null : _decode(jsonDecode(raw), order);
  });

  /// Store IDs and a source digest before mutation; never body, prices or secrets.
  Future<void> begin(
    String actor,
    String company,
    Map<String, dynamic> pending,
  ) => siteOrderJournalSerial(() async {
    final order = pending['order_id'];
    if (order is! String) throw StateError('注文書を確認してください。');
    if (!pending.containsKey('old_reference')) {
      throw StateError('変更前の注文書を確認してください。');
    }
    final value = _decode(pending, order);
    final prefs = await _preferences();
    await prefs.reload();
    final key = _key(actor, company, order);
    if (prefs.containsKey(key)) throw StateError('前の変更結果を確認してください。');
    if (!await prefs.setString(key, jsonEncode(value))) {
      throw StateError('変更前の状態を保持できません。');
    }
  });

  /// Call only AFTER strict server status validation of an atomic committed
  /// lifecycle receipt. Keep the pending entry until successor quarantine saves.
  Future<void> observeRetiredReference({
    required String actor,
    required String company,
    required String site,
    required String document,
    required String order,
    required String request,
    required int newRevision,
    required String operationState,
  }) => siteOrderJournalSerial(() async {
    if (![document, order, request].every(_id) ||
        newRevision < 2 ||
        !const {
          'revision_prepared',
          'issuer_listing_hidden',
        }.contains(operationState)) {
      throw StateError('変更の保存結果を確認してください。');
    }
    final prefs = await _preferences();
    await prefs.reload();
    siteOrderRetiredDocuments64(prefs, actor, company, site);
    final key = '${_markerPrefix(actor, company, site)}$document';
    final value = jsonEncode({
      'document_id': document,
      'order_id': order,
      'request_id': request,
      'new_revision': newRevision,
      'operation_state': operationState,
      'old_reference_retired': true,
    });
    final existing = prefs.getString(key);
    if (existing != null && existing != value) throw StateError('変更履歴が変わりました。');
    if (existing == null && !await prefs.setString(key, value)) {
      throw StateError('変更履歴を保持できません。');
    }
  });

  Future<void> resolve(
    String actor,
    String company,
    String order,
    String request,
  ) => siteOrderJournalSerial(() async {
    final prefs = await _preferences();
    await prefs.reload();
    final key = _key(actor, company, order), raw = prefs.getString(key);
    if (raw == null) return;
    if (_decode(jsonDecode(raw), order)['request_id'] != request) {
      throw StateError('変更状態が変わりました。');
    }
    if (!await prefs.remove(key)) throw StateError('変更結果を保持できません。');
  });

  /// A separately verified committed lifecycle receipt and recipient-stored
  /// original observation stop showing that old draft as pending. This does
  /// NOT retire/cancel the shared server order or claim a device push receipt.
  Future<void> observeSharedChange({
    required String actor,
    required String company,
    required String site,
    required String document,
    required String order,
    required String request,
    required int newRevision,
    required String operationState,
  }) => siteOrderJournalSerial(() async {
    if (![document, order, request].every(_id) ||
        newRevision < 2 ||
        !const {
          'revision_prepared',
          'issuer_listing_hidden',
        }.contains(operationState)) {
      throw StateError('変更の保存結果を確認してください。');
    }
    final prefs = await _preferences();
    await prefs.reload();
    siteOrderSharedLifecycleDocuments64(prefs, actor, company, site);
    final prefix = _markerPrefix(
      actor,
      company,
      site,
    ).replaceFirst('lifecycle_retired', 'lifecycle_shared_change');
    final key = '$prefix$document';
    final value = jsonEncode({
      'document_id': document,
      'order_id': order,
      'request_id': request,
      'new_revision': newRevision,
      'operation_state': operationState,
      'recipient_stored': true,
    });
    final existing = prefs.getString(key);
    if (existing != null) {
      final prior = jsonDecode(existing) as Map;
      if (prior['order_id'] != order) throw StateError('変更履歴が変わりました。');
      return; // Keep the first verified proof for this already-shared draft.
    }
    if (existing == null && !await prefs.setString(key, value)) {
      throw StateError('変更履歴を保持できません。');
    }
  });
}

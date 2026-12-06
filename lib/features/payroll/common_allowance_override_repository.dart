import 'common_allowance_entry_access.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/app_auth_mutation_gateway.dart';

bool _uuid(Object? value) =>
    value is String &&
    RegExp(
      r'^[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
    ).hasMatch(value);
bool _version(Object? value) =>
    value is int && value >= 0 && value <= 9007199254740990;
bool _month(Object? value) {
  if (value is! String ||
      !RegExp(r'^[0-9]{4}-(0[1-9]|1[0-2])-01$').hasMatch(value) ||
      value.startsWith('0000')) {
    return false;
  }
  final parsed = DateTime.tryParse(value);
  return parsed != null &&
      parsed.day == 1 &&
      parsed.year == int.parse(value.substring(0, 4));
}

Map<String, dynamic> _object(Object? value) {
  if (value is! Map) throw const FormatException('Invalid allowance response');
  return Map<String, dynamic>.from(value);
}

dynamic _freeze(dynamic value) => value is Map
    ? Map<String, dynamic>.unmodifiable(
        value.map((k, v) => MapEntry(k as String, _freeze(v))),
      )
    : value is List
    ? List<dynamic>.unmodifiable(value.map(_freeze))
    : value;

class CommonAllowanceBinding {
  CommonAllowanceBinding._(
    this.mode,
    this.rateYen,
    this.legacySlot,
    this.startsOn,
    this.revision,
  );
  final String mode, startsOn;
  final int? rateYen, legacySlot;
  final int revision;
  factory CommonAllowanceBinding.parse(Object? raw) {
    final x = _object(raw);
    if (!['override', 'inherit'].contains(x['mode']) ||
        !_month(x['starts_on']) ||
        !_version(x['revision']) ||
        x['revision'] == 0 ||
        (x['mode'] == 'override' &&
            (x['rate_yen'] is! int ||
                x['rate_yen'] < 0 ||
                x['rate_yen'] > 2147483647)) ||
        (x['mode'] == 'inherit' && x['rate_yen'] != null) ||
        (x['legacy_slot'] != null && ![1, 2, 3].contains(x['legacy_slot']))) {
      throw const FormatException('Invalid allowance binding');
    }
    return CommonAllowanceBinding._(
      x['mode'],
      x['rate_yen'] as int?,
      x['legacy_slot'] as int?,
      x['starts_on'],
      x['revision'],
    );
  }
}

class CommonAllowanceSource {
  CommonAllowanceSource._(
    this.id,
    this.origin,
    this.section,
    this.unit,
    this.name,
    this.companyRates,
    this.active,
    this.available,
  );
  final String id, origin, section, unit, name;
  final List<int> companyRates;
  final CommonAllowanceBinding? active;
  final bool available;
  String get key => '$origin/$id/$section/$unit';
  factory CommonAllowanceSource.parse(Object? raw) {
    final x = _object(raw);
    if (!_uuid(x['source_id']) ||
        !['company_legacy', 'company_common'].contains(x['source_origin']) ||
        !['earning', 'deduction'].contains(x['section']) ||
        !['hour', 'day', 'month'].contains(x['unit']) ||
        x['name'] is! String ||
        (x['name'] as String).trim().isEmpty ||
        (x['name'] as String).length > 160 ||
        x['available'] is! bool ||
        x['company_rates'] is! List ||
        (x['company_rates'] as List).isEmpty ||
        (x['company_rates'] as List).any(
          (v) => v is! int || v < 0 || v > 2147483647,
        )) {
      throw const FormatException('Invalid company allowance identity');
    }
    final active = x['active'] == null
        ? null
        : CommonAllowanceBinding.parse(x['active']);
    if (active?.legacySlot != null &&
        !(x['source_origin'] == 'company_legacy' &&
            x['section'] == 'earning' &&
            x['unit'] == 'day')) {
      throw const FormatException('Invalid legacy binding');
    }
    return CommonAllowanceSource._(
      x['source_id'],
      x['source_origin'],
      x['section'],
      x['unit'],
      x['name'],
      List<int>.unmodifiable(x['company_rates'] as List),
      active,
      x['available'] as bool,
    );
  }
}

class CommonAllowanceOverrideWorkspace {
  CommonAllowanceOverrideWorkspace._(
    this.companyId,
    this.workerId,
    this.month,
    this.revision,
    this.canEdit,
    this.frozen,
    this.sources,
    this.legacySlots,
    this.history,
    this.sourceSnapshot,
  );
  final String companyId, workerId, month;
  final int revision;
  final bool canEdit, frozen;
  final List<CommonAllowanceSource> sources;
  final List<Map<String, dynamic>> legacySlots, history;
  final Map<String, dynamic> sourceSnapshot;
  factory CommonAllowanceOverrideWorkspace.parse(
    Object? raw, {
    required String companyId,
    required String workerId,
    required String month,
  }) {
    final x = _object(raw);
    if (x['contract_version'] != 1 ||
        x['company_id'] != companyId ||
        x['worker_id'] != workerId ||
        x['month'] != month ||
        !_uuid(companyId) ||
        !_uuid(workerId) ||
        !_month(month) ||
        !_version(x['revision']) ||
        x['can_edit'] is! bool ||
        x['frozen'] is! bool ||
        (x['frozen'] == true && x['can_edit'] == true) ||
        x['sources'] is! List ||
        (x['sources'] as List).length > 200 ||
        x['legacy_slots'] is! List ||
        (x['legacy_slots'] as List).length != 3 ||
        x['history'] is! List ||
        (x['history'] as List).length > 100) {
      throw const FormatException('Allowance scope unavailable');
    }
    final sources = (x['sources'] as List)
        .map(CommonAllowanceSource.parse)
        .toList();
    if (sources.map((s) => s.key).toSet().length != sources.length ||
        sources.any(
          (s) =>
              s.active != null &&
              (s.active!.startsOn.compareTo(month) > 0 ||
                  s.active!.revision > x['revision']),
        )) {
      throw const FormatException('Allowance source version differs');
    }
    final slots = (x['legacy_slots'] as List).map(_object).toList();
    if (slots.map((s) => s['slot']).toSet().length != 3 ||
        slots.any(
          (s) =>
              ![1, 2, 3].contains(s['slot']) ||
              (s['name'] != null && s['name'] is! String) ||
              s['rate_yen'] is! num ||
              !(s['rate_yen'] as num).isFinite ||
              s['rate_yen'] < 0 ||
              s['rate_yen'] > 2147483647,
        )) {
      throw const FormatException('Legacy slot unavailable');
    }
    final snapshot = _object(x['source_snapshot']);
    for (final field in [
      'company_id',
      'worker_id',
      'month',
      'revision',
      'sources',
      'legacy_slots',
      'frozen',
    ]) {
      if (jsonEncode(snapshot[field]) != jsonEncode(x[field])) {
        throw const FormatException('Allowance source receipt differs');
      }
    }
    final history = (x['history'] as List).map(_object).toList();
    for (final row in history) {
      if (row['company_id'] != companyId ||
          row['worker_id'] != workerId ||
          !_uuid(row['source_id']) ||
          !_uuid(row['operation_id']) ||
          !_version(row['revision']) ||
          row['revision'] == 0 ||
          row['revision'] > x['revision'] ||
          !_month(row['starts_on']) ||
          ![
            'company_common',
            'company_legacy',
          ].contains(row['source_origin']) ||
          !['earning', 'deduction'].contains(row['section']) ||
          !['day', 'hour', 'month'].contains(row['unit'])) {
        throw const FormatException('Allowance history scope differs');
      }
      CommonAllowanceBinding.parse(row);
    }
    return CommonAllowanceOverrideWorkspace._(
      companyId,
      workerId,
      month,
      x['revision'],
      x['can_edit'],
      x['frozen'],
      List.unmodifiable(sources),
      List<Map<String, dynamic>>.unmodifiable(
        slots.map((s) => _freeze(s) as Map<String, dynamic>),
      ),
      List<Map<String, dynamic>>.unmodifiable(
        history.map((s) => _freeze(s) as Map<String, dynamic>),
      ),
      _freeze(snapshot),
    );
  }
}

class CommonAllowanceOverrideCommand {
  CommonAllowanceOverrideCommand({
    required this.workspace,
    required this.source,
    required this.mode,
    required this.rateYen,
    required this.legacySlot,
    String? operationId,
  }) : operationId = operationId ?? _newOperation() {
    if (!workspace.canEdit ||
        workspace.frozen ||
        (!source.available && (mode != 'inherit' || legacySlot != null)) ||
        !workspace.sources.any((s) => identical(s, source)) ||
        !['override', 'inherit'].contains(mode) ||
        (mode == 'override' &&
            (rateYen == null || rateYen! < 0 || rateYen! > 2147483647)) ||
        (mode == 'inherit' && rateYen != null) ||
        (legacySlot != null &&
            (![1, 2, 3].contains(legacySlot) ||
                source.origin != 'company_legacy' ||
                source.section != 'earning' ||
                source.unit != 'day')) ||
        !RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-4[0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
        ).hasMatch(this.operationId)) {
      throw const FormatException('Allowance command unavailable');
    }
  }
  final CommonAllowanceOverrideWorkspace workspace;
  final CommonAllowanceSource source;
  final String mode, operationId;
  final int? rateYen, legacySlot;
  Map<String, dynamic> get params => {
    'p_company_id': workspace.companyId,
    'p_worker_id': workspace.workerId,
    'p_month': workspace.month,
    'p_source_id': source.id,
    'p_source_origin': source.origin,
    'p_section': source.section,
    'p_unit': source.unit,
    'p_mode': mode,
    'p_rate_yen': rateYen,
    'p_legacy_slot': legacySlot,
    'p_expected_revision': workspace.revision,
    'p_expected_source': workspace.sourceSnapshot,
    'p_operation_id': operationId,
  };
  static String _newOperation() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

abstract interface class CommonAllowanceOverrideGateway {
  String? get sessionIdentity;
  Stream<String?> get sessionChanges;
  Future<CommonAllowanceOverrideWorkspace> load(
    String companyId,
    String workerId,
    String month,
  );
  Future<CommonAllowanceOverrideWorkspace> save(
    CommonAllowanceOverrideCommand command,
  );
  Future<bool> applied(CommonAllowanceOverrideCommand command);
}

class SupabaseCommonAllowanceOverrideRepository
    implements CommonAllowanceOverrideGateway {
  SupabaseCommonAllowanceOverrideRepository(this.client, {this.entryAccess});
  final CommonAllowanceEntryAccess? entryAccess;
  final SupabaseClient client;
  @override
  Stream<String?> get sessionChanges => Stream<String?>.multi((events) {
    void changed() => events.add(sessionIdentity);
    final auth = client.auth.onAuthStateChange.listen(
      (_) => changed(),
      onError: events.addError,
    );
    entryAccess?.addListener(changed);
    events.onCancel = () async {
      entryAccess?.removeListener(changed);
      await auth.cancel();
    };
  });
  @override
  String? get sessionIdentity {
    final s = client.auth.currentSession;
    return s == null || s.isExpired || entryAccess?.isOpen != true
        ? null
        : '${s.user.id}/${s.accessToken}';
  }

  Future<Object?> _call(String name, Map<String, dynamic> args) async {
    final proof = entryAccess;
    if (proof == null ||
        !proof.isOpen ||
        args['p_company_id'] != proof.companyId) {
      throw StateError('Secondary payroll entry required');
    }
    final access = proof.access;
    args = {...args, 'p_access': access};
    final captured = client.auth.currentSession;
    final scope = sessionIdentity;
    final gateway = AppAuthMutationGateway.forClient(client);
    final epoch = await gateway.externalFlowAdmission();
    bool current() =>
        proof.isOpen &&
        proof.access == access &&
        captured != null &&
        !captured.isExpired &&
        identical(captured, client.auth.currentSession) &&
        scope == sessionIdentity &&
        epoch != null &&
        gateway.isExternalFlowCurrent(epoch);
    if (!current()) throw StateError('Session unavailable');
    Object? raw;
    try {
      raw = await client
          .rpc(name, params: args)
          .setHeader('Authorization', 'Bearer ${captured!.accessToken}')
          .timeout(const Duration(seconds: 25));
    } on PostgrestException catch (error) {
      if (error.code == '42501') proof.invalidate();
      rethrow;
    }
    if (!current()) throw StateError('Session changed');
    return raw;
  }

  @override
  Future<CommonAllowanceOverrideWorkspace> load(
    String companyId,
    String workerId,
    String month,
  ) async => CommonAllowanceOverrideWorkspace.parse(
    await _call('individual_common_allowance_workspace', {
      'p_company_id': companyId,
      'p_worker_id': workerId,
      'p_month': month,
    }),
    companyId: companyId,
    workerId: workerId,
    month: month,
  );
  @override
  Future<CommonAllowanceOverrideWorkspace> save(
    CommonAllowanceOverrideCommand command,
  ) async {
    final raw = _object(
      await _call('save_individual_common_allowance', command.params),
    );
    final value = CommonAllowanceOverrideWorkspace.parse(
      raw,
      companyId: command.workspace.companyId,
      workerId: command.workspace.workerId,
      month: command.workspace.month,
    );
    if (raw['operation_id'] != command.operationId ||
        raw['committed_revision'] != command.workspace.revision + 1 ||
        value.revision != command.workspace.revision + 1) {
      throw StateError('Allowance save unconfirmed');
    }
    final source = value.sources
        .where((s) => s.key == command.source.key)
        .firstOrNull;
    if (source?.active?.mode != command.mode ||
        source?.active?.rateYen != command.rateYen ||
        source?.active?.legacySlot != command.legacySlot ||
        source?.active?.startsOn != command.workspace.month) {
      throw StateError('Allowance save differs');
    }
    return value;
  }

  @override
  Future<bool> applied(CommonAllowanceOverrideCommand command) async {
    final w = command.workspace;
    final raw = _object(
      await _call('individual_common_allowance_request', {
        'p_company_id': w.companyId,
        'p_worker_id': w.workerId,
        'p_operation_id': command.operationId,
      }),
    );
    if (raw['contract_version'] != 1 ||
        raw['company_id'] != w.companyId ||
        raw['worker_id'] != w.workerId ||
        raw['operation_id'] != command.operationId ||
        !['not_found', 'applied'].contains(raw['state'])) {
      throw StateError('Allowance operation unavailable');
    }
    if (raw['state'] == 'not_found') return false;
    final result = _object(raw['result']);
    if (result['operation_id'] != command.operationId ||
        result['committed_revision'] != w.revision + 1) {
      throw StateError('Allowance operation differs');
    }
    CommonAllowanceOverrideWorkspace.parse(
      result,
      companyId: w.companyId,
      workerId: w.workerId,
      month: w.month,
    );
    return true;
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../auth/apple_session_navigation_binding.dart';
import '../shared/trade_document_form_session.dart';
import 'support_text147.dart';

class SupportContact148 {
  const SupportContact148({this.companyName, this.personName, this.phone});
  final String? companyName, personName, phone;
  factory SupportContact148.parse(
    Object? raw, {
    required String actor,
    required String sid,
    required String company,
    required String sub,
  }) {
    const fields = {
      'protocol',
      'actor_id',
      'session_id',
      'company_id',
      'sub_id',
      'company_name',
      'person_name',
      'phone',
    };
    if (raw is! Map ||
        raw['protocol'] != 'sko-support-contact-v1' ||
        raw['actor_id'] != actor ||
        raw['session_id'] != sid ||
        raw['company_id'] != company ||
        raw['sub_id'] != sub ||
        !raw.keys.toSet().containsAll(fields) ||
        raw.keys.toSet().difference(fields).isNotEmpty ||
        ['company_name', 'person_name', 'phone'].any(
          (key) =>
              raw[key] != null &&
              (raw[key] is! String || (raw[key] as String).length > 500),
        )) {
      throw const FormatException('Invalid support contact scope');
    }
    return SupportContact148(
      companyName: raw['company_name'],
      personName: raw['person_name'],
      phone: raw['phone'],
    );
  }
}

abstract class SupportContactGateway148 {
  Stream<void> get identityChanges;
  Future<SupportContact148> load();
}

class SupportContactRepository148 implements SupportContactGateway148 {
  SupportContactRepository148(this.client, this.company);
  final SupabaseClient client;
  final String company;
  @override
  Stream<void> get identityChanges => client.auth.onAuthStateChange.map((_) {});
  @override
  Future<SupportContact148> load() async {
    final binding = AppleSessionNavigationBinding.fromSession(
      client.auth.currentSession,
    );
    final sub = client.auth.currentUser?.appMetadata['sko_support_sub_id'];
    if (binding == null || sub is! String) {
      throw StateError('Support sign-in required');
    }
    final lease = TradeDocumentFormSession(client);
    try {
      await lease.ready();
      final raw = await lease.rpc('support_contact148', {});
      await lease.ready();
      return SupportContact148.parse(
        raw,
        actor: binding.actorId,
        sid: binding.sessionId,
        company: company,
        sub: sub,
      );
    } finally {
      lease.dispose();
    }
  }
}

class SupportContactPage148 extends StatefulWidget {
  const SupportContactPage148({
    super.key,
    required this.companyId,
    this.repository,
  });
  final String? companyId;
  final SupportContactGateway148? repository;
  @override
  State<SupportContactPage148> createState() => _SupportContactPage148State();
}

class _SupportContactPage148State extends State<SupportContactPage148> {
  late final SupportContactGateway148? _repository =
      widget.repository ??
      (SupabaseBackend.isInitialized && widget.companyId != null
          ? SupportContactRepository148(
              SupabaseBackend.client,
              widget.companyId!,
            )
          : null);
  SupportContact148? _data;
  bool _loading = true, _failed = false;
  int _generation = 0;
  StreamSubscription<void>? _changes;
  @override
  void initState() {
    super.initState();
    _changes = _repository?.identityChanges.listen((_) {
      _generation++;
      if (mounted) setState(() => _data = null);
      unawaited(_load());
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    _generation++;
    _changes?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final gen = ++_generation;
    if (mounted) setState(() => _loading = true);
    try {
      final repository = _repository;
      if (repository == null) throw StateError('Contact unavailable');
      final data = await repository.load();
      if (mounted && gen == _generation) {
        setState(() {
          _data = data;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted && gen == _generation) {
        setState(() {
          _data = null;
          _failed = true;
        });
      }
    } finally {
      if (mounted && gen == _generation) setState(() => _loading = false);
    }
  }

  String value(String? data) => data?.trim().isNotEmpty == true
      ? data!
      : supportChoice147('本IDで登録してください', 'Register with your main ID');
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(supportChoice147('サポート担当者情報', 'Support contact')),
    ),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_failed)
            Text(
              supportChoice147(
                '担当者情報を確認できません。再読み込みしてください。',
                'Could not verify contact details. Please refresh.',
              ),
            ),
          if (_data case final data?) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.business_outlined),
                title: Text(supportChoice147('担当者の会社データ', 'Contact’s company')),
                subtitle: Text(value(data.companyName)),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(supportChoice147('本人の名前', 'Name')),
                subtitle: Text(value(data.personName)),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(supportChoice147('電話番号', 'Phone')),
                subtitle: Text(value(data.phone)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              supportChoice147(
                '変更は本ID側の会社データ・プロフィールで行います。',
                'Update these details in the company data and profile of your main ID.',
              ),
            ),
          ],
          TextButton(
            onPressed: _loading ? null : _load,
            child: Text(supportText147('再読み込み')),
          ),
        ],
      ),
    ),
  );
}

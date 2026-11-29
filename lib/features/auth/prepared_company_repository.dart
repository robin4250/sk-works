import 'package:supabase_flutter/supabase_flutter.dart';

class PreparedCompanyOffer {
  const PreparedCompanyOffer({
    required this.partnerId,
    required this.companyName,
    required this.representativeName,
    required this.revision,
    this.companyId,
    required this.canAcceptTest,
    required this.canClaimOwner,
    this.canClaimEmployee = false,
    this.recipientRole = 'owner',
    this.personName,
    this.workerId,
  });
  final String partnerId, companyName, representativeName;
  final String? companyId;
  final int revision;
  final bool canAcceptTest, canClaimOwner, canClaimEmployee;
  final String recipientRole;
  final String? personName, workerId;
  bool get isEmployee => recipientRole == 'employee';
  bool get actionable => canAcceptTest || canClaimOwner || canClaimEmployee;
  static PreparedCompanyOffer fromMap(Map<String, dynamic> row) {
    final id = row['partner_id'];
    final name = row['company_name'];
    final representative = row['representative_name'];
    final revision = row['revision'];
    final company = row['company_id'];
    final role = row['recipient_role'] ?? 'owner';
    final person = row['person_name'];
    final worker = row['worker_id'];
    final uuid = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    );
    if (id is! String ||
        !uuid.hasMatch(id) ||
        name is! String ||
        name.isEmpty ||
        representative is! String ||
        revision is! int ||
        revision < 0 ||
        revision > 9007199254740991 ||
        (company != null && (company is! String || !uuid.hasMatch(company))) ||
        ((row['can_accept_test'] == true ||
                row['can_claim_owner'] == true ||
                row['can_claim_employee'] == true) &&
            company == null) ||
        (row['can_accept_test'] != null && row['can_accept_test'] is! bool) ||
        (row['can_claim_owner'] != null && row['can_claim_owner'] is! bool) ||
        (row['can_claim_employee'] != null &&
            row['can_claim_employee'] is! bool) ||
        (role != 'owner' && role != 'employee') ||
        (person != null && (person is! String || person.trim().isEmpty)) ||
        (worker != null && (worker is! String || !uuid.hasMatch(worker))) ||
        (role == 'employee' &&
            (worker == null ||
                person == null ||
                row['can_accept_test'] == true ||
                row['can_claim_owner'] == true)) ||
        (role != 'employee' && row['can_claim_employee'] == true)) {
      throw const FormatException('会社受領の内容を確認できません。');
    }
    return PreparedCompanyOffer(
      partnerId: id,
      companyName: name,
      representativeName: representative,
      revision: revision,
      companyId: company as String?,
      canAcceptTest: row['can_accept_test'] == true,
      canClaimOwner: row['can_claim_owner'] == true,
      canClaimEmployee: row['can_claim_employee'] == true,
      recipientRole: role as String,
      personName: person as String?,
      workerId: worker as String?,
    );
  }
}

class PreparedCompanyRepository {
  PreparedCompanyRepository(this.client);
  final SupabaseClient client;
  Future<T> _inSession<T>(Future<T> Function(String token) work) async {
    final captured = client.auth.currentSession;
    if (captured == null || captured.isExpired) {
      throw StateError('ログインし直してください。');
    }
    final result = await work(captured.accessToken);
    if (client.auth.currentSession?.accessToken != captured.accessToken ||
        client.auth.currentUser?.id != captured.user.id) {
      throw StateError('ログインが切り替わりました。画面を開き直してください。');
    }
    return result;
  }

  Future<List<PreparedCompanyOffer>> load() => _inSession((token) async {
    final raw = await client
        .rpc('special_partner_registration', params: {'p_action': 'workspace'})
        .setHeader('Authorization', 'Bearer $token');
    if (raw is! Map || raw['contract_version'] != 1 || raw['items'] is! List) {
      throw const FormatException('会社受領の内容を確認できません。');
    }
    final rows = raw['items'] as List;
    return rows
        .map((r) {
          if (r is! Map) throw const FormatException('会社受領の内容を確認できません。');
          return PreparedCompanyOffer.fromMap(Map<String, dynamic>.from(r));
        })
        .toList(growable: false);
  });
  Future<void> accept(PreparedCompanyOffer offer) => _inSession((token) async {
    if ([
              offer.canAcceptTest,
              offer.canClaimOwner,
              offer.canClaimEmployee,
            ].where((v) => v).length !=
            1 ||
        (offer.canClaimEmployee &&
            (!offer.isEmployee || offer.workerId == null))) {
      throw StateError('準備の完了後に受け取れます。');
    }
    final raw = await client
        .rpc(
          'special_partner_registration',
          params: {
            'p_action': offer.canAcceptTest
                ? 'accept_test'
                : offer.canClaimEmployee
                ? 'claim_employee'
                : 'claim_owner',
            'p_partner': offer.partnerId,
            'p_revision': offer.revision,
            'p_values': {'accept': true},
          },
        )
        .setHeader('Authorization', 'Bearer $token');
    if (raw is! Map ||
        raw['company_id'] != offer.companyId ||
        raw['state'] !=
            (offer.canAcceptTest
                ? 'testing'
                : offer.canClaimEmployee
                ? 'profile_pending'
                : 'claimed') ||
        (offer.canClaimEmployee &&
            (raw['worker_id'] != offer.workerId ||
                raw['invite_id'] is! String ||
                !RegExp(
                  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
                ).hasMatch(raw['invite_id'] as String)))) {
      throw const FormatException('受領結果を確認できません。再読み込みしてください。');
    }
  });
}

import 'package:supabase_flutter/supabase_flutter.dart';
import '../shared/trade_document_form_session.dart';
import '../auth/apple_session_navigation_binding.dart';
import '../support/support_extra_permissions170.dart';
import 'expense_management_repository.dart';

/// There is deliberately no mutation RPC or pending-command store here.
class SupportExpenseReadRepository170 implements ExpenseManagementAccess {
  SupportExpenseReadRepository170(this.client, {required this.companyId});
  final SupabaseClient client;
  final String companyId;
  @override
  String? get actor => client.auth.currentUser?.id;

  Future<Map<String, dynamic>> _read(
    String method,
    Map<String, dynamic> params,
  ) async {
    final captured = client.auth.currentSession;
    final binding = AppleSessionNavigationBinding.fromSession(captured);
    final user = captured?.user;
    final sub = user?.appMetadata['sko_support_sub_id'];
    if (user == null || binding == null || sub is! String) {
      throw StateError('Support sign-in required');
    }
    final lease = TradeDocumentFormSession(client);
    try {
      await lease.ready();
      final value = await lease.rpc(method, params);
      await lease.ready();
      final addons = supportExtraContext170(
        value,
        actor: user.id,
        company: companyId,
        sub: sub,
        session: binding.sessionId,
      );
      if (addons['expense_claims'] != true) {
        throw StateError('Expense reading unavailable');
      }
      return Map<String, dynamic>.from(value as Map);
    } finally {
      lease.dispose();
    }
  }

  @override
  Future<List<Map<String, dynamic>>> companies() async {
    final value = await _read('support_extra_context170', {});
    if (value['company_name'] is! String) {
      throw StateError('Company unavailable');
    }
    return [
      {'company_id': companyId, 'company_name': value['company_name']},
    ];
  }

  @override
  Future<ExpenseReviewWorkspace> load(String company, DateTime month) async {
    if (company != companyId) throw StateError('Company mismatch');
    final value = await _read('support_expense_workspace170', {
      'p_company': company,
      'p_month':
          '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-01',
    });
    if (value['can_review'] != false ||
        value['can_configure'] != false ||
        value['can_settle'] != false) {
      throw StateError('Unexpected expense write capability');
    }
    return ExpenseReviewWorkspace(value, company, month);
  }

  @override
  Future<ExpenseReviewCommand?> pending(String company) async => null;
  @override
  Future<void> execute(ExpenseReviewCommand command) async =>
      throw StateError('Read-only access');
  @override
  Future<void> configure(
    String company,
    List<String> users,
    int revision,
  ) async => throw StateError('Read-only access');
}

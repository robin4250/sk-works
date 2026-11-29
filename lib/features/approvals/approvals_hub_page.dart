import '../auth/secondary_protected_page.dart';
import '../companies/shared_company_pages75.dart';
import '../companies/shared_company_repository75.dart';
import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import '../../data/supabase_backend.dart';
import '../home/home_membership_repository.dart';
import '../auth/employee_onboarding_approvals_page.dart';
import '../attendance/attendance_correction_approvals_page.dart';
import '../attendance/paid_leave_approvals_page.dart';
import '../daily_reports/daily_report_approvals_page.dart';
import '../notifications/notification_bell.dart';
import '../route_billing/route_billing_quantity_approvals_page.dart';
import '../qualifications/qualification_photo_submission_review_page.dart';
import '../people/worker_personnel_change_approvals_page.dart';
import '../sites/site_information_approvals_page.dart';
import 'approval_inbox_repository.dart';

class ApprovalsHubPage extends StatefulWidget {
  const ApprovalsHubPage({super.key, this.identity, this.load});
  final HomeIdentity? identity;
  @visibleForTesting
  final Future<ApprovalInboxSnapshot> Function(HomeIdentity)? load;
  @override
  State<ApprovalsHubPage> createState() => _ApprovalsHubPageState();
}

class _ApprovalsHubPageState extends State<ApprovalsHubPage> {
  HomeIdentity? _identity;
  ApprovalInboxSnapshot? _snapshot;
  String? _error;
  int _generation = 0;
  bool _loadingCounts = true;
  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  @override
  void dispose() {
    ++_generation;
    super.dispose();
  }

  Future<void> _loadCounts() async {
    final generation = ++_generation;
    setState(() {
      _loadingCounts = true;
      _snapshot = null;
      _error = null;
    });
    try {
      final supplied = widget.identity;
      final identity = widget.load != null && supplied != null
          ? supplied
          : await HomeMembershipRepository.maybeCreate()?.loadIdentity(
              companyId: supplied?.companyId,
            );
      if (identity == null) throw StateError('ログインと会社を確認してください。');
      final snapshot = widget.load != null
          ? await widget.load!(identity)
          : await ApprovalInboxRepository(
              SupabaseBackend.client,
            ).load(identity);
      if (!mounted || generation != _generation) return;
      setState(() {
        _identity = identity;
        _snapshot = snapshot;
        _loadingCounts = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loadingCounts = false;
        _error = '承認待ちを確認できません。再読み込みしてください。';
      });
    }
  }

  Future<void> _open(ApprovalInboxKind kind) async {
    final identity = _identity;
    if (identity == null ||
        !ApprovalInboxScope(identity).allowed.contains(kind) ||
        _snapshot?.unavailable.contains(kind) == true) {
      return;
    }
    final page = switch (kind) {
      ApprovalInboxKind.onboarding => const EmployeeOnboardingApprovalsPage(),
      ApprovalInboxKind.sharedCompany => Scaffold(
        appBar: AppBar(
          title: Text(
            SkoLanguageController.isEnglish
                ? 'Shared-company requests'
                : '共有会社の連携申請',
          ),
        ),
        body: SharedCompanyDirectory75(
          repository: SharedCompanyRepository75(
            SupabaseBackend.client,
            companyId: identity.companyId,
          ),
        ),
      ),
      ApprovalInboxKind.dailyReport => const DailyReportApprovalsPage(),
      ApprovalInboxKind.attendance => const AttendanceCorrectionApprovalsPage(),
      ApprovalInboxKind.paidLeave => const PaidLeaveApprovalsPage(),
      ApprovalInboxKind.site => const SiteInformationApprovalsPage(),
      ApprovalInboxKind.personnel => const WorkerPersonnelChangeApprovalsPage(),
      ApprovalInboxKind.qualification =>
        const QualificationPhotoSubmissionReviewPage(),
      ApprovalInboxKind.routeBilling => const SecondaryProtectedPage(
        title: 'ルート請求数量の承認待ち',
        child: RouteBillingQuantityApprovalsPage(),
      ),
    };
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) await _loadCounts();
  }

  String _label(ApprovalInboxKind kind) => switch (kind) {
    ApprovalInboxKind.onboarding => '従業員の本登録承認',
    ApprovalInboxKind.sharedCompany =>
      SkoLanguageController.isEnglish ? 'Shared-company requests' : '共有会社の連携申請',
    ApprovalInboxKind.dailyReport => '日報の承認待ち',
    ApprovalInboxKind.attendance => '勤務修正の承認待ち',
    ApprovalInboxKind.paidLeave => '有給申請の承認待ち',
    ApprovalInboxKind.site => '現場データの承認待ち',
    ApprovalInboxKind.personnel => '社員個人情報の変更承認',
    ApprovalInboxKind.qualification => '資格写真の承認待ち',
    ApprovalInboxKind.routeBilling => 'ルート請求数量の承認待ち',
  };
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final identity = _identity;
    final snapshot = _snapshot;
    final visible = identity == null
        ? <ApprovalInboxKind>[]
        : ApprovalInboxScope(identity).allowed
              .where(
                (kind) =>
                    identity.isAdmin ||
                    kind == ApprovalInboxKind.onboarding ||
                    (snapshot?.counts[kind] ?? 0) > 0 ||
                    snapshot?.unavailable.contains(kind) == true,
              )
              .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr('承認一覧')),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr('件数を更新'),
            onPressed: _loadingCounts ? null : _loadCounts,
            icon: const Icon(Icons.refresh),
          ),
          SkoNotificationBell(companyId: identity?.companyId),
        ],
      ),
      body: SafeArea(
        child: _loadingCounts
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(child: Text(SkoLanguageController.tr(_error!)))
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (visible.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(SkoLanguageController.tr('担当する承認待ちはありません。')),
                    ),
                  if (snapshot?.complete == false)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        SkoLanguageController.tr(
                          '一部の承認件数を確認できません。再読み込みしてください。',
                        ),
                      ),
                    ),
                  for (final kind in visible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.fact_check_outlined),
                          ),
                          title: Text(SkoLanguageController.tr(_label(kind))),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (snapshot?.unavailable.contains(kind) == true)
                                const Icon(
                                  Icons.error_outline,
                                  color: Colors.orange,
                                )
                              else if ((snapshot?.counts[kind] ?? 0) > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${snapshot!.counts[kind]}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          onTap: snapshot?.unavailable.contains(kind) == true
                              ? null
                              : () => _open(kind),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

import 'invitation_launch_context.dart';
import '../../startup/overlapping_read.dart';
import 'prepared_company_repository.dart';
import 'prepared_company_page.dart';
import '../../international/language_switcher.dart';
import 'invitation_flow_header.dart';
import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../attendance/checkout_report_gate.dart';
import '../notifications/sko_announcements.dart';
import '../companies/company_invitation_tab.dart';
import '../companies/trade_company_invitation_page.dart';
import '../companies/trade_company_page.dart';
import '../companies/trade_company_repository.dart';
import 'admin_initial_setup_page.dart';
import 'apple_session_navigation_binding.dart';
import 'admin_initial_setup_repository.dart';
import 'employee_onboarding_pages.dart';
import 'employee_bootstrap_identity.dart';
import 'personal_home_page.dart';
import 'secure_onboarding_pages.dart';
import 'secure_onboarding_repository.dart';

class SupabaseAuthGate extends StatefulWidget {
  const SupabaseAuthGate({
    super.key,
    required this.homeBuilder,
    this.companyInvitation,
    this.invitationHeading,
    this.invitationSender,
    this.invitationKind,
    this.employeeInvitationOnly = false,
    this.invitationLifecycle,
  });

  final Widget Function(VoidCallback onSignOut) homeBuilder;
  final ({String code, String title})? companyInvitation;
  final String? invitationHeading;
  final String? invitationSender;
  final String? invitationKind;
  final bool employeeInvitationOnly;
  final InvitationGuideLifecycle? invitationLifecycle;

  @override
  State<SupabaseAuthGate> createState() => _SupabaseAuthGateState();
}

class _SupabaseAuthGateState extends State<SupabaseAuthGate> {
  late Future<_GateState> _state;
  String? _retiredCompanySetupActor;
  late final _invitationLifecycle =
      widget.invitationLifecycle ?? InvitationGuideLifecycle();
  bool get _completedInvitationGuide => _invitationLifecycle.completed;
  late var _companyInvitation = widget.companyInvitation;

  void _closeCompanyInvitation() {
    writeCompanyInvitationTab(null);
    setState(() => _companyInvitation = null);
  }

  void _completePreparedReceipt() {
    if (!mounted) return;
    final invitation = _companyInvitation;
    if (!widget.employeeInvitationOnly &&
        (invitation?.title == companySignupInvitationTitle ||
            invitation?.title == workPassInvitationTitle)) {
      // Receipt consumed this signup context. Preserve employee guides and
      // reciprocal trade invitations, which have their own completion flow.
      writeCompanyInvitationTab(null);
      _companyInvitation = null;
      _invitationLifecycle.completed = true;
    }
    _reload();
  }

  void _openCompanyDirectory() {
    _closeCompanyInvitation();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const TradeCompanyPage(
          mode: TradeCompanyPageMode.customer,
          unified: true,
        ),
      ),
    );
  }

  SecureOnboardingRepository? get _repository =>
      SecureOnboardingRepository.maybeCreate();

  @override
  void initState() {
    super.initState();
    _state = _loadState();
  }

  Future<_GateState> _loadState() async {
    final repository = _repository;
    final user = SupabaseBackend.client.auth.currentUser;

    if (repository == null || user == null) {
      return const _GateState.unauthenticated();
    }

    final publisherSlot = SkoAnnouncementSlot.fromMetadata(
      user.appMetadata['sko_announcement_publisher_slot'],
    );
    if (publisherSlot != null) {
      return _GateState.announcementPublisher(publisherSlot);
    }

    final companyScopeRead = OverlappingRead(
      repository.activeCompanySetupScope,
    );
    final employee = await repository.employeeOnboardingState();
    if (employee == null && hasEmployeeBootstrapEmail(user)) {
      return const _GateState.employeeInviteInvalid();
    }

    if (employee != null && employee.status != 'approved') {
      if (employee.needsPrimaryPassword) {
        return _GateState.employeePassword(employee);
      }
      if (employee.needsProfile) {
        return _GateState.employeeProfile(employee);
      }
      if (employee.awaitingApproval) {
        return _GateState.employeeApprovalPending(employee);
      }
      return const _GateState.employeeInviteInvalid();
    }

    final companyScope = await companyScopeRead.value;
    if (!companyScope.exists) {
      final offers = await PreparedCompanyRepository(
        SupabaseBackend.client,
      ).load();
      if (SupabaseBackend.client.auth.currentUser?.id != user.id) {
        throw StateError('ログイン状態が変わりました。');
      }
      if (offers.isNotEmpty) return _GateState.preparedCompany(offers);
      if (_retiredCompanySetupActor == user.id) {
        return const _GateState.needsCompany();
      }
      if (await repository.hasArchivedRetirement(user.id)) {
        return const _GateState.retired();
      }
      if (user.appMetadata['sko_registration_purpose'] == 'work_pass') {
        return const _GateState.workPass();
      }
      if (repository.companySetupDeferred) {
        return const _GateState.companyDeferred();
      }
      return const _GateState.needsCompany();
    }

    final adminSetupRepository = companyScope.needsAdminSetupCheck
        ? AdminInitialSetupRepository.maybeCreate()
        : null;
    if (adminSetupRepository != null) {
      final setup = await adminSetupRepository.loadState();
      if (setup.required && !setup.completed) {
        return const _GateState.needsAdminInitialSetup();
      }
    }

    if (_companyInvitation == null) {
      // The invitation has reached an ordinary authenticated company home.
      // Do not constrain a later sign-in to this completed employee invitation.
      writeCompanyInvitationTab(null);
      _invitationLifecycle.completed = true;
    }
    return const _GateState.authenticated();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _state = _loadState();
    });
  }

  Future<void> _signOut() async {
    _retiredCompanySetupActor = null;
    await _repository?.signOut();
    _reload();
  }

  Future<void> _resumeCompanySetup() async {
    await _repository?.setCompanySetupDeferred(false);
    _reload();
  }

  Widget _withLanguageControls(
    Widget page, {
    bool showHeading = true,
    DateTime? expiresAt,
    bool invitationUsed = false,
  }) => SkoInvitationFlowScope(
    expiresAt: expiresAt ?? _invitationLifecycle.expiresAt,
    invitationUsed: invitationUsed || _invitationLifecycle.invitationUsed,
    invitationHeading: showHeading && !_completedInvitationGuide
        ? widget.invitationHeading
        : null,
    invitationSender: showHeading && !_completedInvitationGuide
        ? widget.invitationSender
        : null,
    invitationKind: showHeading && !_completedInvitationGuide
        ? widget.invitationKind
        : null,
    child: Column(
      children: [
        SkoInvitationFlowHeader(
          expiresAt: expiresAt ?? _invitationLifecycle.expiresAt,
          invitationUsed: invitationUsed || _invitationLifecycle.invitationUsed,
          invitationHeading: showHeading && !_completedInvitationGuide
              ? widget.invitationHeading
              : null,
          invitationSender: showHeading && !_completedInvitationGuide
              ? widget.invitationSender
              : null,
          invitationKind: showHeading && !_completedInvitationGuide
              ? widget.invitationKind
              : null,
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: SkoLanguageControlScope(child: page),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return FutureBuilder<_GateState>(
      future: _state,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _withLanguageControls(const _LoadingScreen());
        }

        if (snapshot.hasError) {
          return _withLanguageControls(
            _ErrorScreen(message: snapshot.error.toString(), onRetry: _reload),
          );
        }

        final state = snapshot.data ?? const _GateState.unauthenticated();

        AppleSessionNavigationBinding? binding;
        try {
          binding = AppleSessionNavigationBinding.fromSession(
            SupabaseBackend.client.auth.currentSession,
          );
        } catch (_) {
          return _withLanguageControls(
            _ErrorScreen(message: 'ログイン状態を確認できません。', onRetry: _reload),
          );
        }
        final invitation = _companyInvitation;
        final page = switch (state.status) {
          _GateStatus.announcementPublisher => SkoAnnouncementPublishPage(
            key: ValueKey(binding),
            client: SupabaseBackend.client,
            dedicatedSlot: state.publisherSlot!,
            onSignOut: _signOut,
          ),
          _GateStatus.unauthenticated => SecureAuthPage(
            onAuthenticated: _reload,
            companyInvitationCode: invitation?.code,
            employeeInvitationOnly:
                widget.employeeInvitationOnly && !_completedInvitationGuide,
          ),
          _GateStatus.employeePassword => EmployeePrimaryPasswordPage(
            name: state.employee!.name,
            onCompleted: _reload,
            onSignOut: _signOut,
          ),
          _GateStatus.employeeProfile => EmployeeProfileOnboardingPage(
            name: state.employee!.name,
            claimedInviteId: state.employee!.claimedExistingAccount
                ? state.employee!.inviteId
                : null,
            onSubmitted: _reload,
            onSignOut: _signOut,
          ),
          _GateStatus.employeeApprovalPending => EmployeeApprovalWaitingPage(
            installationDestination:
                _invitationLifecycle.installationDestination,
            name: state.employee!.name,
            onRefresh: _reload,
            onSignOut: _signOut,
          ),
          _GateStatus.employeeInviteInvalid => EmployeeInviteInvalidPage(
            onSignOut: _signOut,
          ),
          _GateStatus.preparedCompany => PreparedCompanyPage(
            key: ValueKey(binding),
            offers: state.preparedOffers!,
            repository: PreparedCompanyRepository(SupabaseBackend.client),
            onCompleted: _completePreparedReceipt,
            onRefresh: _reload,
            onSignOut: _signOut,
          ),
          _GateStatus.needsCompany => CompanyProfileSetupPage(
            onCompleted: () {
              _retiredCompanySetupActor = null;
              _reload();
            },
            onDeferred: () {
              _retiredCompanySetupActor = null;
              _reload();
            },
            onSignOut: _signOut,
          ),
          _GateStatus.retired => PersonalHomePage(
            key: ValueKey(binding),
            onCompanySetup: () {
              _retiredCompanySetupActor =
                  SupabaseBackend.client.auth.currentUser?.id;
              _reload();
            },
            onSignOut: _signOut,
            retirementVault: true,
          ),
          _GateStatus.workPass => PersonalHomePage(
            key: ValueKey(binding),
            onCompanySetup: _resumeCompanySetup,
            onSignOut: _signOut,
            workPassOnly: true,
          ),
          _GateStatus.companyDeferred =>
            personalHomePreviewEnabled
                ? PersonalHomePage(
                    key: ValueKey(binding),
                    onCompanySetup: _resumeCompanySetup,
                    onSignOut: _signOut,
                  )
                : DeferredCompanySetupPage(
                    onResume: _resumeCompanySetup,
                    onSignOut: _signOut,
                  ),
          _GateStatus.needsAdminInitialSetup => AdminInitialSetupWizardPage(
            onCompleted: _reload,
            onSignOut: _signOut,
          ),
          _GateStatus.authenticated =>
            SupabaseBackend.client.auth.currentUser == null
                ? SecureAuthPage(
                    onAuthenticated: _reload,
                    companyInvitationCode: invitation?.code,
                    employeeInvitationOnly:
                        widget.employeeInvitationOnly &&
                        !_completedInvitationGuide,
                  )
                : CheckoutReportGateActivation(
                    key: ValueKey(binding),
                    actorId: SupabaseBackend.client.auth.currentUser!.id,
                    onReauthenticate: _signOut,
                    child:
                        invitation == null ||
                            invitation.title == companySignupInvitationTitle ||
                            invitation.title == workPassInvitationTitle
                        ? widget.homeBuilder(_signOut)
                        : TradeCompanyInvitationAcceptancePage(
                            key: ValueKey((binding, invitation.code)),
                            client: SupabaseBackend.client,
                            code: invitation.code,
                            title: invitation.title,
                            onDone: _closeCompanyInvitation,
                            onOpenDirectory: _openCompanyDirectory,
                          ),
                  ),
        };
        final showHeading = switch (state.status) {
          _GateStatus.unauthenticated ||
          _GateStatus.employeePassword ||
          _GateStatus.employeeProfile ||
          _GateStatus.employeeApprovalPending ||
          _GateStatus.employeeInviteInvalid ||
          _GateStatus.needsAdminInitialSetup ||
          _GateStatus.needsCompany ||
          _GateStatus.companyDeferred => true,
          _ => invitation != null,
        };
        if (!showHeading) return page;
        return _withLanguageControls(
          page,
          expiresAt: state.employee?.expiresAt,
          invitationUsed: state.employee?.passwordChanged == true,
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              Text(
                SkoLanguageController.tr("初期設定を読み込めませんでした"),
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                SkoLanguageController.trError(message),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(SkoLanguageController.tr("再試行")),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _GateStatus {
  announcementPublisher,
  unauthenticated,
  employeePassword,
  employeeProfile,
  employeeApprovalPending,
  employeeInviteInvalid,
  needsCompany,
  preparedCompany,
  workPass,
  retired,
  companyDeferred,
  needsAdminInitialSetup,
  authenticated,
}

class _GateState {
  const _GateState._(
    this.status, [
    this.employee,
    this.publisherSlot,
    this.preparedOffers,
  ]);
  const _GateState.preparedCompany(List<PreparedCompanyOffer> offers)
    : this._(_GateStatus.preparedCompany, null, null, offers);
  const _GateState.announcementPublisher(SkoAnnouncementSlot slot)
    : this._(_GateStatus.announcementPublisher, null, slot);

  const _GateState.unauthenticated() : this._(_GateStatus.unauthenticated);
  const _GateState.employeePassword(EmployeeOnboardingState employee)
    : this._(_GateStatus.employeePassword, employee);
  const _GateState.employeeProfile(EmployeeOnboardingState employee)
    : this._(_GateStatus.employeeProfile, employee);
  const _GateState.employeeApprovalPending(EmployeeOnboardingState employee)
    : this._(_GateStatus.employeeApprovalPending, employee);
  const _GateState.employeeInviteInvalid()
    : this._(_GateStatus.employeeInviteInvalid);
  const _GateState.needsCompany() : this._(_GateStatus.needsCompany);
  const _GateState.retired() : this._(_GateStatus.retired);
  const _GateState.workPass() : this._(_GateStatus.workPass);
  const _GateState.companyDeferred() : this._(_GateStatus.companyDeferred);
  const _GateState.needsAdminInitialSetup()
    : this._(_GateStatus.needsAdminInitialSetup);
  const _GateState.authenticated() : this._(_GateStatus.authenticated);

  final List<PreparedCompanyOffer>? preparedOffers;
  final _GateStatus status;
  final EmployeeOnboardingState? employee;
  final SkoAnnouncementSlot? publisherSlot;
}

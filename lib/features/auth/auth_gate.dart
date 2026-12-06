import 'invitation_registration_refresh131.dart';
import 'invitation_approval_waiting131.dart';
import 'first_access_policy131.dart';
import 'initial_or_returning_auth131.dart';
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
    this.initialAuthEntry,
    this.supportInvitationPending = false,
  });

  final Widget Function(VoidCallback onSignOut) homeBuilder;
  final ({String code, String title})? companyInvitation;
  final String? invitationHeading;
  final String? invitationSender;
  final String? invitationKind;
  final bool employeeInvitationOnly;
  final InvitationGuideLifecycle? invitationLifecycle;
  final SecureAuthEntry? initialAuthEntry;

  /// Defer only this user's own-company wizard while accepting an external
  /// support invitation. Registration approval and company-profile checks
  /// above this branch remain mandatory; server permissions are unchanged.
  final bool supportInvitationPending;

  @override
  State<SupabaseAuthGate> createState() => _SupabaseAuthGateState();
}

class _SupabaseAuthGateState extends State<SupabaseAuthGate>
    with WidgetsBindingObserver {
  bool _awaitingRegistrationApproval131 = false;
  late Future<_GateState> _state;
  String? _retiredCompanySetupActor;
  late final _invitationLifecycle =
      widget.invitationLifecycle ?? InvitationGuideLifecycle();
  bool get _completedInvitationGuide => _invitationLifecycle.completed;
  late var _companyInvitation =
      widget.companyInvitation ?? _pendingTradeInvitation131();

  ({String code, String title})? _pendingTradeInvitation131() {
    final pending = readCompanyInvitationTab();
    if (pending == null) return null;
    final uri = Uri.tryParse('https://app.skojapan.com/#$pending');
    return uri == null ? null : readTradeCompanyInvitation(uri);
  }

  void _retainTradeInvitation131(String code, String kind) {
    final customer = kind == 'customer';
    _companyInvitation = (
      code: code,
      title: customer ? customerInvitationTitle : '協力会社への招待',
    );
    writeCompanyInvitationTab(
      '/?${customer ? 'customer' : 'subcontractor'}_invite=$code',
    );
  }

  void _completeApprovedTrade131() {
    writeCompanyInvitationTab(null);
    _companyInvitation = null;
    _invitationLifecycle.completed = true;
    _reload();
  }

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
    WidgetsBinding.instance.addObserver(this);
    invitationRegistrationRefresh131.addListener(_reload);
    _state = _loadState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    invitationRegistrationRefresh131.removeListener(_reload);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _awaitingRegistrationApproval131) {
      _reload();
    }
  }

  Future<_GateState> _loadState() async {
    final repository = _repository;
    final user = SupabaseBackend.client.auth.currentUser;

    if (repository == null || user == null) {
      return const _GateState.unauthenticated();
    }

    await repository.refreshExpiredSession131();
    final registration = await repository.invitationRegistrationState131();
    _awaitingRegistrationApproval131 = registration.mustWait;
    if (registration.mustWait) {
      return _GateState.invitationApprovalPending(registration.reviewState);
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
      final offers = await PreparedCompanyRepository(SupabaseBackend.client)
          .load();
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

    final adminSetupRepository =
        companyScope.needsAdminSetupCheck && !widget.supportInvitationPending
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
    await FirstAccessPresentation131.remember();
    return _GateState.authenticated(
      pendingInvitation: registration.awaitingApproval,
      approvedTradeRequestId:
          registration.status == 'approved' && registration.kind == 'trade'
          ? registration.requestId
          : null,
    );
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
            _ErrorScreen(
              message: snapshot.error.toString(),
              onRetry: _reload,
              onSignIn: _signOut,
            ),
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
          _GateStatus.unauthenticated =>
            widget.initialAuthEntry == SecureAuthEntry.administratorRegistration
                ? InitialOrReturningAuth131(
                    forceFirstUse: true,
                    onAuthenticated: _reload,
                  )
                : widget.initialAuthEntry != null
                ? SecureAuthPage(
                    onAuthenticated: _reload,
                    entry: widget.initialAuthEntry!,
                  )
                : InitialOrReturningAuth131(
                    onAuthenticated: _reload,
                    companyInvitationCode: invitation?.code,
                    onTradeInvitation: _retainTradeInvitation131,
                    employeeInvitationOnly:
                        widget.employeeInvitationOnly &&
                        !_completedInvitationGuide,
                  ),
          _GateStatus.invitationApprovalPending => InvitationApprovalWaiting131(
            reviewState: state.reviewState,
            onRefresh: _reload,
            onSignOut: _signOut,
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
                ? InitialOrReturningAuth131(
                    onAuthenticated: _reload,
                    companyInvitationCode: invitation?.code,
                    onTradeInvitation: _retainTradeInvitation131,
                    employeeInvitationOnly:
                        widget.employeeInvitationOnly &&
                        !_completedInvitationGuide,
                  )
                : CheckoutReportGateActivation(
                    key: ValueKey(binding),
                    actorId: SupabaseBackend.client.auth.currentUser!.id,
                    onReauthenticate: _signOut,
                    child: state.approvedTradeRequestId != null
                        ? TradeCompanyInvitationAcceptancePage(
                            key: ValueKey((
                              binding,
                              state.approvedTradeRequestId,
                            )),
                            client: SupabaseBackend.client,
                            approvedRequestId131: state.approvedTradeRequestId,
                            title: SkoLanguageController.isEnglish
                                ? 'Confirm company connection'
                                : '会社連携の確認',
                            onDone: _completeApprovedTrade131,
                            onOpenDirectory: () {
                              _completeApprovedTrade131();
                              _openCompanyDirectory();
                            },
                          )
                        : state.pendingInvitation ||
                              invitation == null ||
                              invitation.title ==
                                  companySignupInvitationTitle ||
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
  const _ErrorScreen({
    required this.message,
    required this.onRetry,
    this.onSignIn,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onSignIn;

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
              if (onSignIn != null)
                TextButton(
                  onPressed: onSignIn,
                  child: Text(
                    SkoLanguageController.isEnglish
                        ? 'Sign in again'
                        : 'ログインし直す',
                  ),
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
  invitationApprovalPending,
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
    this.pendingInvitation = false,
    this.reviewState,
    this.approvedTradeRequestId,
  ]);
  const _GateState.preparedCompany(List<PreparedCompanyOffer> offers)
    : this._(_GateStatus.preparedCompany, null, null, offers);
  const _GateState.announcementPublisher(SkoAnnouncementSlot slot)
    : this._(_GateStatus.announcementPublisher, null, slot);

  const _GateState.unauthenticated() : this._(_GateStatus.unauthenticated);
  const _GateState.invitationApprovalPending([String? reviewState])
    : this._(
        _GateStatus.invitationApprovalPending,
        null,
        null,
        null,
        false,
        reviewState,
      );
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
  const _GateState.authenticated({
    bool pendingInvitation = false,
    String? approvedTradeRequestId,
  }) : this._(
         _GateStatus.authenticated,
         null,
         null,
         null,
         pendingInvitation,
         null,
         approvedTradeRequestId,
       );

  final String? reviewState;
  final String? approvedTradeRequestId;
  final bool pendingInvitation;
  final List<PreparedCompanyOffer>? preparedOffers;
  final _GateStatus status;
  final EmployeeOnboardingState? employee;
  final SkoAnnouncementSlot? publisherSlot;
}

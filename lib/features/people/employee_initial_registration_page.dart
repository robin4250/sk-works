import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'employee_invite_repository.dart';
import 'employee_invite_sms.dart';
import 'employee_registration_advice77.dart';
import 'employee_download_sms132.dart';
import 'employee_advice_sms77.dart';
import 'employee_invitation_resume_card.dart';
import 'employee_initial_password_rotation_card.dart';
import '../../data/supabase_backend.dart';
import '../auth/employee_bootstrap_identity.dart';
import 'employee_registration_page.dart';
import 'employee_registration_list_card.dart';
import 'registration_progress_gauge.dart';
import '../../international/language_controller.dart';

class EmployeeInitialRegistrationPage extends StatefulWidget {
  const EmployeeInitialRegistrationPage({
    super.key,
    this.repository,
    this.companyId,
  });
  final EmployeeInviteRepository? repository;
  final String? companyId;

  @override
  State<EmployeeInitialRegistrationPage> createState() =>
      _EmployeeInitialRegistrationPageState();
}

class _EmployeeInitialRegistrationPageState
    extends State<EmployeeInitialRegistrationPage>
    with WidgetsBindingObserver {
  late final _repository =
      widget.repository ?? EmployeeInviteRepository.maybeCreate();
  StreamSubscription? _authSubscription;
  int _loadGeneration = 0;
  String? _loadedSession;
  final _testFlightUrl = TextEditingController();
  List<InitialRegistrationEmployee> _employees = const [];
  bool _loading = true;
  String? _error;
  bool _savingUrl = false;
  String? _loadedActor;
  String? _sendingWorker;
  final _smsDrafts = <String, EmployeeInviteSmsDraft>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authSubscription = _repository?.authChanges.listen((event) {
      if (!mounted ||
          _loadedSession == null ||
          _repository.sessionKey == _loadedSession) {
        return;
      }
      _loadGeneration++;
      _smsDrafts.clear();
      _testFlightUrl.clear();
      setState(() {
        _employees = const [];
        _loadedActor = null;
        _loadedSession = null;
        _loading = false;
      });
      if (event.session != null) _load();
    });
    _load();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = '初回登録を利用できません。';
      });
      return;
    }
    final generation = ++_loadGeneration;
    final actor = repository.actorId;
    final session = repository.sessionKey;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final employees = await repository.loadRegisteredEmployees();
      if (widget.companyId != null &&
          repository.registrationCompanyId != widget.companyId) {
        repository.clearRegistrationSecrets();
        throw StateError('会社情報が変わりました。ホームから開き直してください。');
      }
      final url = repository.registrationIsAdministrator
          ? await repository.loadTestFlightUrl()
          : '';
      if (!repository.registrationCanEdit) _smsDrafts.clear();
      if (!mounted || generation != _loadGeneration) return;
      if (actor == null ||
          repository.sessionKey != session ||
          repository.actorId != actor) {
        _testFlightUrl.clear();
        setState(() {
          _employees = const [];
          _loadedActor = null;
          _loading = false;
          _error = 'ログイン情報が変わりました。画面を開き直してください。';
        });
        return;
      }
      _loadedActor = actor;
      _loadedSession = session;
      _testFlightUrl.text = url;
      if (!mounted) return;
      setState(() {
        _employees = employees;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      _testFlightUrl.clear();
      _smsDrafts.clear();
      setState(() {
        _employees = const [];
        _loadedActor = null;
        _loadedSession = null;
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true &&
        !_loading) {
      _load();
    }
  }

  Future<void> _saveTestFlightUrl() async {
    final repository = _repository;
    if (repository == null || _savingUrl) return;
    setState(() => _savingUrl = true);
    try {
      await repository.saveTestFlightUrl(_testFlightUrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(SkoLanguageController.tr("TestFlight URLを保存しました")),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _savingUrl = false);
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    _authSubscription?.cancel();
    _testFlightUrl.dispose();
    super.dispose();
  }

  Future<void> _sendRegistrationSms(
    InitialRegistrationEmployee employee,
  ) async {
    final repository = _repository;
    final actor = _loadedActor;
    if (_sendingWorker != null ||
        repository == null ||
        actor == null ||
        employee.invited ||
        _repository?.actorId != actor) {
      return;
    }
    final cached = _smsDrafts[employee.id];
    final draft =
        cached != null &&
            cached.actor == actor &&
            cached.employee.phone == employee.phone &&
            cached.employee.name == employee.name
        ? cached
        : EmployeeInviteSmsDraft(actor: actor, employee: employee);
    _smsDrafts[employee.id] = draft;
    setState(() {
      _sendingWorker = employee.id;
      _error = null;
    });
    try {
      await repository.requireRegistrationEdit();
      await draft.open(
        actorMatches: () =>
            mounted && _loadedActor == actor && _repository?.actorId == actor,
        create: (workerId) =>
            repository.createInviteForWorker(workerId, deliverSms: false),
        compose: (phone, message) async {
          await repository.requireRegistrationEdit();
          await _openEmployeeSmsComposer(phone, message);
        },
      );
    } catch (_) {
      if (!repository.registrationCanEdit) _smsDrafts.clear();
      if (mounted && _repository?.actorId == actor) {
        setState(() => _error = 'SMS作成画面を開けませんでした。共有ボタンをご利用ください。');
      }
    } finally {
      if (mounted) setState(() => _sendingWorker = null);
    }
  }

  Future<void> _sendSupportSms(
    InitialRegistrationEmployee employee, {
    bool downloadOnly = false,
    bool resendInitial = false,
  }) async {
    final repository = _repository;
    final actor = _loadedActor;
    if (repository == null ||
        actor == null ||
        _sendingWorker != null ||
        repository.actorId != actor ||
        !repository.registrationCanEdit) {
      return;
    }
    final company = repository.registrationCompanyId;
    setState(() {
      _sendingWorker = employee.id;
      _error = null;
    });
    try {
      await repository.requireRegistrationEdit();
      final currentRows = await repository.loadRegisteredEmployees();
      if (!mounted ||
          repository.actorId != actor ||
          _loadedActor != actor ||
          repository.registrationCompanyId != company) {
        return;
      }
      final matches = currentRows
          .where((row) => row.id == employee.id)
          .toList();
      if (matches.length != 1 || matches.single.workerActive == false) {
        throw StateError('登録状況が変わりました。一覧を再読み込みしてください。');
      }
      final current = matches.single;
      final english = SkoLanguageController.isEnglish;
      EmployeeInviteResult? renewed;
      if (resendInitial) {
        renewed = await repository.resendInitialInvitation132(current.id);
        if (!mounted || repository.actorId != actor || _loadedActor != actor) {
          return;
        }
      }
      String? messageFor(InitialRegistrationEmployee row) => resendInitial
          ? (renewed == null ? null : employeeInviteSms(renewed))
          : downloadOnly
          ? (row.invitationId == null
                ? null
                : employeeDownloadSms132(row.invitationId!, english: english))
          : employeeRegistrationSms77(
              name: row.name,
              progress: row.progress,
              invitation: row.invitationStatus,
              expired: row.initialPasswordExpired,
              english: english,
            );
      final message = messageFor(current);
      if (message == null) {
        setState(() => _employees = currentRows);
        throw StateError('登録状況が更新されました。次の操作を一覧で確認してください。');
      }
      await showRegistrationAdviceSms77(
        context,
        name: current.name,
        phone: current.phone,
        message: message,
        beforeCompose: () async {
          await repository.requireRegistrationEdit();
          final latestRows = await repository.loadRegisteredEmployees();
          final latest = latestRows
              .where((row) => row.id == current.id)
              .toList();
          if (!mounted ||
              repository.actorId != actor ||
              _loadedActor != actor ||
              repository.registrationCompanyId != company ||
              latest.length != 1 ||
              latest.single.workerActive == false ||
              latest.single.phone != current.phone ||
              latest.single.name != current.name ||
              latest.single.invitationId != current.invitationId ||
              messageFor(latest.single) != message) {
            throw StateError('案内の確認中に登録状況が変わりました。一覧を再読み込みしてください。');
          }
        },
      );
    } catch (error) {
      if (mounted && repository.actorId == actor && _loadedActor == actor) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : error.toString().replaceFirst('Bad state: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingWorker = null);
    }
  }

  Future<void> _openGuide(InitialRegistrationEmployee employee) async {
    final repository = _repository;
    final actor = _loadedActor;
    if (repository == null || actor == null || _repository?.actorId != actor) {
      return;
    }
    EmployeeInviteResult? resumed;
    try {
      await repository.requireRegistrationEdit();
      resumed = await repository.resumeInviteForWorker(employee.id);
    } catch (_) {
      if (!repository.registrationCanEdit) _smsDrafts.clear();
      if (mounted && _repository?.actorId == actor) {
        setState(() => _error = '従業員の登録状況を確認できませんでした。再度お試しください。');
      }
      return;
    }
    if (!mounted || _repository?.actorId != actor) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _EmployeeDistributionPage(
          employee: employee,
          actor: actor,
          repository: repository,
          onReissued: () {
            if (mounted && _repository?.actorId == actor) {
              _smsDrafts.remove(employee.id);
              repository.clearRegistrationSecrets();
            }
          },
          initialResult:
              _smsDrafts[employee.id]?.actor == actor &&
                  _smsDrafts[employee.id]?.employee.phone == employee.phone &&
                  _smsDrafts[employee.id]?.employee.name == employee.name
              ? _smsDrafts[employee.id]?.result
              : resumed,
        ),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    int count(EmployeeRegistrationProgress state) =>
        _employees.where((e) => e.progress == state).length;
    final unissued = count(EmployeeRegistrationProgress.notInvited);
    final inProgress = count(EmployeeRegistrationProgress.inProgress);
    final awaiting = count(EmployeeRegistrationProgress.awaitingApproval);
    final completed = count(EmployeeRegistrationProgress.registered);
    final unverified =
        count(EmployeeRegistrationProgress.unverified) +
        count(EmployeeRegistrationProgress.needsReview);
    final english = SkoLanguageController.isEnglish;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          SkoLanguageController.tr("従業員登録"),
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("再読み込み"),
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  if (_repository?.registrationCanEdit == true &&
                      _error == null)
                    FilledButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const EmployeeRegistrationPage(),
                          ),
                        );
                        if (mounted) _load();
                      },
                      icon: const Icon(Icons.person_add_alt_1),
                      label: Text(SkoLanguageController.tr('従業員を追加')),
                    ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        english
                            ? 'Not invited: $unissued / In progress: $inProgress / Awaiting approval: $awaiting / Registration complete: $completed'
                                  '${unverified > 0 ? '\nStatus needs verification: $unverified' : ''}'
                            : '未招待 $unissued人 / 登録途中 $inProgress人 / 承認待ち $awaiting人 / 本登録済み $completed人'
                                  '${unverified > 0 ? '\n登録状況の確認が必要 $unverified人' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (_repository?.registrationIsAdministrator == true &&
                      _error == null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              SkoLanguageController.tr("TestFlight誘導URL"),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              SkoLanguageController.tr(
                                "従業員へ送る初回登録案内に入るURLです。TestFlightの招待URLを貼り付けて保存してください。",
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _testFlightUrl,
                              keyboardType: TextInputType.url,
                              autocorrect: false,
                              decoration: const InputDecoration(
                                labelText: 'TestFlight URL',
                                hintText:
                                    'https://testflight.apple.com/join/...',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.link),
                              ),
                            ),
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: _savingUrl || _loadedActor == null
                                  ? null
                                  : _saveTestFlightUrl,
                              icon: const Icon(Icons.save_outlined),
                              label: Text(
                                _savingUrl
                                    ? SkoLanguageController.tr("保存中…")
                                    : SkoLanguageController.tr("URLを保存"),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      SkoLanguageController.trError(_error!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (_employees.isEmpty)
                    Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Text(
                          SkoLanguageController.tr(
                            "上の「従業員を追加」から名前と電話番号を登録してください。",
                          ),
                        ),
                      ),
                    ),
                  RegistrationProgressGroups<InitialRegistrationEmployee>(
                    items: _employees,
                    english: english,
                    isComplete: (employee) => employee.supportComplete,
                    itemBuilder: (employee) => EmployeeRegistrationListCard(
                      employee: employee,
                      onSendSms:
                          _sendingWorker != null ||
                              _repository?.registrationCanEdit != true
                          ? null
                          : () => _sendRegistrationSms(employee),
                      onSendAdvice:
                          _sendingWorker != null ||
                              _repository?.registrationCanEdit != true
                          ? null
                          : () => _sendSupportSms(employee),
                      onSendDownload:
                          _sendingWorker != null ||
                              _repository?.registrationCanEdit != true
                          ? null
                          : () => _sendSupportSms(employee, downloadOnly: true),
                      onResendInitial:
                          _sendingWorker != null ||
                              _repository?.registrationCanEdit != true
                          ? null
                          : () =>
                                _sendSupportSms(employee, resendInitial: true),
                      onOpenGuide:
                          _sendingWorker != null ||
                              _repository?.registrationCanEdit != true
                          ? null
                          : () => _openGuide(employee),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _EmployeeDistributionPage extends StatefulWidget {
  const _EmployeeDistributionPage({
    required this.employee,
    required this.actor,
    required this.repository,
    this.initialResult,
    this.onReissued,
  });

  final InitialRegistrationEmployee employee;
  final String actor;
  final EmployeeInviteRepository repository;
  final EmployeeInviteResult? initialResult;
  final VoidCallback? onReissued;

  @override
  State<_EmployeeDistributionPage> createState() =>
      _EmployeeDistributionPageState();
}

class _EmployeeDistributionPageState extends State<_EmployeeDistributionPage> {
  EmployeeInviteResult? _result;
  String? _existingAccountCode;
  bool _creating = false;
  bool _delivering = false;
  String? _error;
  Timer? _permissionTimer;
  bool _checkingPermission = false;
  bool _permissionCurrent = false;

  @override
  void initState() {
    super.initState();
    _result = widget.initialResult;
    _checkPermission();
    _permissionTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkPermission(),
    );
  }

  Future<void> _checkPermission() async {
    if (_checkingPermission) return;
    _checkingPermission = true;
    try {
      await widget.repository.requireRegistrationEdit();
      if (mounted && _sameActor) setState(() => _permissionCurrent = true);
    } catch (_) {
      widget.repository.clearRegistrationSecrets();
      if (mounted) {
        setState(() {
          _permissionCurrent = false;
          _result = null;
          _existingAccountCode = null;
          _error = '従業員登録の編集権限を確認してください。';
        });
      }
    } finally {
      _checkingPermission = false;
    }
  }

  @override
  void dispose() {
    _permissionTimer?.cancel();
    _result = null;
    _existingAccountCode = null;
    super.dispose();
  }

  bool get _sameActor =>
      SupabaseBackend.client.auth.currentUser?.id == widget.actor;

  void _initialPasswordReissued() {
    if (!mounted || !_sameActor) return;
    widget.onReissued?.call();
    setState(() {
      _result = null;
      _existingAccountCode = null;
    });
  }

  Future<void> _createInvite() async {
    if (!_sameActor ||
        _creating ||
        _result != null ||
        _existingAccountCode != null) {
      return;
    }
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final result = await widget.repository.createInviteForWorker(
        widget.employee.id,
        deliverSms: false,
      );
      await _checkPermission();
      if (!_permissionCurrent) return;
      if (!mounted || !_sameActor) return;
      setState(() => _result = result);
    } catch (error) {
      if (mounted && _sameActor) {
        setState(() {
          final details = error is FunctionException ? error.details : null;
          final message = details is Map ? details['error'] : null;
          final pending =
              details is Map && details['code'] == 'invitation_already_created';
          _error = pending
              ? (SkoLanguageController.isEnglish
                    ? 'An invitation was already created, but SMS delivery is unconfirmed. Use the original sign-in details if available. Otherwise, ask your administrator to review the invitation.'
                    : '招待は作成済みですが、SMSの送信状況は未確認です。作成時の案内があれば使用してください。案内がない場合は管理者へ確認してください。')
              : message is String && message.isNotEmpty
              ? message
              : '初回ログイン情報を作成できませんでした。';
        });
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _createAndOpenSms() async {
    if (!_sameActor || _creating || _delivering) return;
    if (_result == null) await _createInvite();
    if (!mounted || !_sameActor) return;
    final result = _result;
    if (result != null) {
      await _deliver(
        () => _openSms(result.phone, employeeInviteSms(result)),
        success: SkoLanguageController.isEnglish
            ? 'SMS composer opened. Sending and delivery are not confirmed.'
            : 'SMS作成画面を開きました。送信・受信はまだ確認できません。',
      );
    }
  }

  Future<void> _issueExistingAccountClaim() async {
    if (!_sameActor || _creating || _result != null) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final code = await widget.repository.issueExistingAccountClaim(
        widget.employee.id,
      );
      if (mounted && _sameActor) setState(() => _existingAccountCode = code);
    } catch (_) {
      if (mounted && _sameActor) {
        setState(() => _error = '招待コードを発行できませんでした。従業員の登録状況を確認してください。');
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _deliver(
    Future<void> Function() action, {
    String? success,
  }) async {
    if (!_sameActor || _delivering) return;
    _delivering = true;
    try {
      await widget.repository.requireRegistrationEdit();
      await action();
      if (success != null && mounted && _sameActor) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (error) {
      await _checkPermission();
      if (!mounted || !_sameActor) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Bad state: ', '')),
        ),
      );
    } finally {
      _delivering = false;
    }
  }

  Future<void> _share(EmployeeInviteResult result) =>
      SharePlus.instance.share(ShareParams(text: employeeInviteSms(result)));

  Future<void> _openSms(String phone, String message) async {
    await _openEmployeeSmsComposer(phone, message);
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return PopScope(
      canPop: !_creating,
      child: Scaffold(
        appBar: AppBar(title: Text(SkoLanguageController.tr("従業員の招待案内"))),
        body: StreamBuilder(
          stream: SupabaseBackend.client.auth.onAuthStateChange,
          builder: (context, _) {
            if (!_sameActor || !_permissionCurrent) {
              return Center(
                child: Text(
                  SkoLanguageController.tr("ログイン情報が変わりました。画面を開き直してください。"),
                ),
              );
            }
            final result = _result;
            final existingAccountCode = _existingAccountCode;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(widget.employee.name),
                  subtitle: Text(widget.employee.phone),
                ),
                // A resumed invitation already has a result. Keep recovery
                // available when opening its QR/guide from the employee list.
                if (widget.repository.registrationIsAdministrator)
                  EmployeeInvitationResumeCard(
                    workerId: widget.employee.id,
                    onLegacyRetired: _createAndOpenSms,
                    onReissued: _initialPasswordReissued,
                  ),
                if (!widget.repository.registrationIsAdministrator &&
                    widget.repository.registrationCanEdit &&
                    widget.employee.invitationId != null)
                  EmployeeInitialPasswordRotationCard(
                    key: ValueKey(
                      'delegate-rotation-${widget.employee.id}/${widget.employee.invitationId}',
                    ),
                    workerId: widget.employee.id,
                    invitationId: widget.employee.invitationId!,
                    onReissued: _initialPasswordReissued,
                  ),
                if (_error != null)
                  Text(
                    SkoLanguageController.trError(_error!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if ((!widget.employee.invited || result != null) &&
                    existingAccountCode == null)
                  FilledButton.icon(
                    onPressed: _creating || _delivering
                        ? null
                        : _createAndOpenSms,
                    icon: const Icon(Icons.sms_outlined),
                    label: Text(
                      SkoLanguageController.tr(_creating ? '作成中…' : '登録SMSを送る'),
                    ),
                  ),
                ExpansionTile(
                  title: Text(SkoLanguageController.tr('その他の招待方法')),
                  children: [
                    OutlinedButton.icon(
                      onPressed: _creating
                          ? null
                          : () => _deliver(
                              () => _openSms(
                                widget.employee.phone,
                                employeeAppGuideSms,
                              ),
                            ),
                      icon: const Icon(Icons.sms_outlined),
                      label: Text(SkoLanguageController.tr("案内URLだけのSMSを作成")),
                    ),
                    if (employeeExistingAccountClaimEnabled &&
                        widget.repository.registrationIsAdministrator &&
                        !widget.employee.invited &&
                        result == null)
                      OutlinedButton(
                        onPressed: _creating
                            ? null
                            : _issueExistingAccountClaim,
                        child: Text(
                          existingAccountCode == null
                              ? SkoLanguageController.tr("既存アカウント用の招待コードを発行")
                              : SkoLanguageController.tr("招待コードを再発行"),
                        ),
                      ),
                    if (result != null)
                      _ResultCard(
                        result: result,
                        onShare: () => _deliver(() => _share(result)),
                        onSms: () => _deliver(
                          () =>
                              _openSms(result.phone, employeeInviteSms(result)),
                        ),
                        onCopy: (value, message) => _deliver(
                          () => Clipboard.setData(ClipboardData(text: value)),
                          success: message,
                        ),
                      ),
                  ],
                ),
                if (existingAccountCode != null) ...[
                  Text(
                    SkoLanguageController.tr("招待コードは48時間有効です。従業員本人に共有してください。"),
                  ),
                  SelectableText(existingAccountCode),
                  OutlinedButton.icon(
                    onPressed: _creating
                        ? null
                        : () => _deliver(
                            () => Clipboard.setData(
                              ClipboardData(
                                text: employeeExistingAccountInviteMessage(
                                  existingAccountCode,
                                ),
                              ),
                            ),
                            success: '招待案内をコピーしました',
                          ),
                    icon: const Icon(Icons.copy_outlined),
                    label: Text(SkoLanguageController.tr("既存アカウント用の案内をコピー")),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.onShare,
    required this.onSms,
    required this.onCopy,
  });

  final EmployeeInviteResult result;
  final VoidCallback onShare;
  final VoidCallback onSms;
  final Future<void> Function(String, String) onCopy;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              result.smsSent
                  ? SkoLanguageController.tr("SMS送信サービスが受付済み（受信は未確認）")
                  : SkoLanguageController.tr("招待作成済み（SMSの送信・受信は未確認）"),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
            ),
            if (!result.smsSent) ...[
              const SizedBox(height: 6),
              Text(
                result.deliveryMessage?.trim().isNotEmpty == true
                    ? result.deliveryMessage!
                    : SkoLanguageController.tr(
                        "登録した電話番号と初期パスワードを本人に共有してください。初回ログインにSMSコードは不要です。",
                      ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              SkoLanguageController.tr("初回ログインパスワード"),
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            SelectableText(result.temporaryPassword),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => onCopy(
                result.temporaryPassword,
                'この端末にコピーしました。別のスマホへ渡すときは「配布リンクとログイン案内をコピー」を使います。',
              ),
              icon: const Icon(Icons.copy_outlined),
              label: Text(SkoLanguageController.tr("① 初回ログインパスワードをコピー")),
            ),
            Text(
              SkoLanguageController.tr(
                "別のスマホに渡すときは、下の「配布リンクとログイン案内をコピー」を押し、本人へのメッセージに貼り付けます。",
              ),
            ),
            Text(
              SkoLanguageController.isEnglish
                  ? 'Invitation created. This does not confirm SMS delivery.'
                  : '招待を作成した状態です。SMSの送信・受信を示すものではありません。',
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(SkoLanguageController.tr("対面でQRを読み取る")),
              children: [
                Text(
                  SkoLanguageController.tr("本人のスマホで「従業員登録QRでログイン」を押して読み取ります。"),
                ),
                const SizedBox(height: 8),
                QrImageView(
                  data: result.qrPayload,
                  size: 220,
                  backgroundColor: Colors.white,
                ),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(SkoLanguageController.tr("送信する案内文を確認")),
              children: [SelectableText(employeeInviteSms(result))],
            ),
            FilledButton.icon(
              onPressed: onSms,
              icon: const Icon(Icons.sms_outlined),
              label: Text(SkoLanguageController.tr("この従業員へSMSを作成")),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () =>
                  onCopy(employeeInviteSms(result), '初回ログインの案内をコピーしました'),
              icon: const Icon(Icons.content_copy_outlined),
              label: Text(SkoLanguageController.tr("配布リンクとログイン案内をコピー")),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onShare,
              icon: const Icon(Icons.ios_share),
              label: Text(SkoLanguageController.tr("LINE・メッセージ等で共有")),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _openEmployeeSmsComposer(String phone, String message) async {
  final body = Uri.encodeComponent(message);
  final uri = Uri.parse('sms:$phone?body=$body');
  if (!await launchUrl(uri)) {
    throw StateError('SMS作成画面を開けませんでした。共有ボタンをご利用ください。');
  }
}

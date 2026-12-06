import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../international/language_controller.dart';
import 'employee_invite_repository.dart';
import 'employee_invite_sms.dart';
import 'member_card_permission.dart';

class EmployeeInvitePage extends StatefulWidget {
  const EmployeeInvitePage({
    super.key,
    this.canAssignManagementRole = false,
    this.repository,
    this.showAppBar = true,
  }) : isViewerInvitation = false;

  const EmployeeInvitePage.viewer({
    super.key,
    this.repository,
    this.showAppBar = true,
  }) : isViewerInvitation = true,
       canAssignManagementRole = false;

  final bool showAppBar;
  final bool canAssignManagementRole;
  final bool isViewerInvitation;
  final EmployeeInviteRepository? repository;

  @override
  State<EmployeeInvitePage> createState() => _EmployeeInvitePageState();
}

class _EmployeeInvitePageState extends State<EmployeeInvitePage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  late final EmployeeInviteRepository? _repository;
  StreamSubscription? _authSubscription;
  static const _initialApproverAssignmentSupported = false;
  MemberInvitationCardOptions? _cardOptions;
  final _memberCards = <String, MemberCardAccess>{};
  bool _cardLoading = false;
  bool _sessionChanged = false;
  bool _invitationOutcomeUncertain = false;
  String? _cardError;
  int _generation = 0;

  bool get _needsCards => widget.isViewerInvitation || _makeSubAdmin;

  Future<void> _loadCardOptions() async {
    final repository = _repository;
    if (repository == null || _cardLoading || _sessionChanged) return;
    final generation = _generation;
    setState(() {
      _cardLoading = true;
      _cardError = null;
    });
    try {
      final options = await repository.loadMemberInvitationCardOptions();
      if (!mounted || generation != _generation) return;
      setState(() {
        final previous = _cardOptions?.companyId == options.companyId
            ? Map<String, MemberCardAccess>.from(_memberCards)
            : const <String, MemberCardAccess>{};
        _cardOptions = options;
        _memberCards
          ..clear()
          ..addAll({
            for (final key in options.cardKeys)
              key: previous[key] ?? MemberCardAccess.none,
          });
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _cardError = _tr(
            'カード設定を取得できません。招待は作成していません。',
            'Card settings could not be loaded. No invitation has been created.',
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _cardLoading = false);
      }
    }
  }

  bool _busy = false;
  bool _assigneeLoading = false;
  bool _makeSubAdmin = false;
  bool _makeApprovalAssignee = false;
  String? _replaceApprovalAssigneeUserId;
  List<ApprovalAssigneeOption> _currentApprovalAssignees = const [];
  EmployeeInviteResult? _result;
  Timer? _secretTimer;
  bool _secretCheckInFlight = false;
  String? _error;

  String _tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? EmployeeInviteRepository.maybeCreate();
    final repository = _repository;
    final session = repository?.sessionKey;
    _authSubscription = repository?.authChanges.listen((_) {
      if (!mounted || repository.sessionKey == session) return;
      setState(() {
        _generation++;
        _sessionChanged = true;
        _cardOptions = null;
        _memberCards.clear();
        _result = null;
        _busy = false;
        _cardLoading = false;
        _error = _tr(
          'ログイン情報が変わりました。画面を開き直してください。',
          'Your session changed. Close and reopen this page.',
        );
      });
    });
    if (widget.isViewerInvitation || widget.canAssignManagementRole) {
      _loadCardOptions();
    }
    if (_initialApproverAssignmentSupported && widget.canAssignManagementRole) {
      _loadApprovalAssignees();
    }
  }

  @override
  void dispose() {
    _secretTimer?.cancel();
    _result = null;
    _generation++;
    unawaited(_authSubscription?.cancel() ?? Future<void>.value());
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _loadApprovalAssignees() async {
    final repository = _repository;
    if (repository == null) return;
    setState(() => _assigneeLoading = true);
    try {
      final rows = await repository.loadCurrentApprovalAssignees();
      if (!mounted) return;
      setState(() {
        _currentApprovalAssignees = rows;
        _assigneeLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _assigneeLoading = false);
    }
  }

  Future<String?> _chooseApprovalReplacement() {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_tr('承認担当者は最大3名です', 'Up to 3 approvers can be assigned')),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _tr(
                  '現在登録中の3名のうち、誰か1名を外してください。新しい従業員の本登録承認と同時に入れ替えます。',
                  'Remove one of the 3 current approvers. The replacement will be applied when the new employee registration is approved.',
                ),
              ),
              const SizedBox(height: 12),
              for (final item in _currentApprovalAssignees)
                Card(
                  child: ListTile(
                    title: Text(item.displayName),
                    subtitle: Text(
                      item.role == 'owner'
                          ? _tr('管理者', 'Administrator')
                          : item.role == 'admin'
                          ? _tr('管理者', 'Administrator')
                          : _tr('サブ管理者', 'Sub-administrator'),
                    ),
                    trailing: TextButton(
                      onPressed: () =>
                          Navigator.pop(dialogContext, item.userId),
                      child: Text(_tr('この人を外す', 'Remove')),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_tr('閉じる', 'Close')),
          ),
        ],
      ),
    );
  }

  Future<void> _setApprovalAssignee(bool value) async {
    if (!value) {
      setState(() {
        _makeApprovalAssignee = false;
        _replaceApprovalAssigneeUserId = null;
      });
      return;
    }

    setState(() => _makeSubAdmin = true);

    if (_currentApprovalAssignees.length >= 3) {
      final replacement = await _chooseApprovalReplacement();
      if (!mounted) return;
      if (replacement == null) {
        setState(() {
          _makeApprovalAssignee = false;
          _replaceApprovalAssigneeUserId = null;
        });
        return;
      }
      setState(() {
        _makeApprovalAssignee = true;
        _replaceApprovalAssigneeUserId = replacement;
      });
      return;
    }

    setState(() {
      _makeApprovalAssignee = true;
      _replaceApprovalAssigneeUserId = null;
    });
  }

  Future<void> _create() async {
    if (_busy || _sessionChanged || _invitationOutcomeUncertain) return;
    final repository = _repository;
    if (repository == null ||
        (_needsCards && (_cardLoading || _cardOptions == null))) {
      return;
    }
    if (_makeApprovalAssignee && !_initialApproverAssignmentSupported) {
      setState(
        () => _error = _tr(
          'この招待では承認担当者を追加できません。',
          'Approvers cannot be assigned through this invitation.',
        ),
      );
      return;
    }
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      setState(
        () => _error = _tr(
          '名前と電話番号を入力してください。',
          'Enter the employee name and phone number.',
        ),
      );
      return;
    }

    if (_makeApprovalAssignee &&
        _currentApprovalAssignees.length >= 3 &&
        _replaceApprovalAssigneeUserId == null) {
      final replacement = await _chooseApprovalReplacement();
      if (!mounted) return;
      if (replacement == null) {
        setState(
          () => _error = _tr(
            '承認担当者から外す人を選んでください。',
            'Choose an approver to replace.',
          ),
        );
        return;
      }
      _replaceApprovalAssigneeUserId = replacement;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final generation = _generation;
    try {
      final result = await repository.createInvite(
        name: _name.text,
        phone: _phone.text,
        requestedRole: widget.isViewerInvitation
            ? 'reader'
            : _makeSubAdmin
            ? 'manager'
            : 'viewer',
        memberCardOptions: _needsCards ? _cardOptions : null,
        memberCards: _needsCards ? Map.unmodifiable(_memberCards) : null,
        requestedApprovalAssignee: _makeApprovalAssignee,
        replaceApprovalAssigneeUserId: _replaceApprovalAssigneeUserId,
      );
      if (!mounted || generation != _generation) return;
      if (!await _reauthorizeSecret()) return;
      setState(() {
        _busy = false;
        _result = result;
      });
      _secretTimer?.cancel();
      _secretTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (_result != null) unawaited(_reauthorizeSecret());
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _busy = false;
        if (error is MemberInvitationOutcomeUnconfirmed) {
          _invitationOutcomeUncertain = true;
          _error = _tr(
            '招待の作成結果を確認できません。従業員一覧で招待状態を確認してください。',
            'The invitation result could not be confirmed. Check its status in the employee list.',
          );
        } else {
          _error = error.toString().replaceFirst('Bad state: ', '');
        }
      });
    }
  }

  String _shareText(EmployeeInviteResult result) =>
      employeeInviteSms(result, isViewerInvitation: widget.isViewerInvitation);

  Future<bool> _reauthorizeSecret() async {
    final repository = _repository;
    if (repository == null || _sessionChanged || _secretCheckInFlight) {
      return false;
    }
    _secretCheckInFlight = true;
    try {
      if (_needsCards) {
        final previous = _cardOptions;
        final current = await repository.loadMemberInvitationCardOptions();
        if (previous == null || current.companyId != previous.companyId) {
          throw StateError('Company changed');
        }
      } else {
        await repository.requireRegistrationEdit();
      }
      return mounted && !_sessionChanged;
    } catch (_) {
      repository.clearRegistrationSecrets();
      if (mounted) {
        setState(() {
          _result = null;
          _invitationOutcomeUncertain = true;
          _error = _tr(
            '招待を表示する権限を確認してください。画面を開き直してください。',
            'Your invitation permissions could not be verified. Close and reopen this page.',
          );
        });
      }
      _secretTimer?.cancel();
      return false;
    } finally {
      _secretCheckInFlight = false;
    }
  }

  Future<void> _share(EmployeeInviteResult result) async {
    if (!await _reauthorizeSecret()) return;
    await SharePlus.instance.share(ShareParams(text: _shareText(result)));
  }

  Future<void> _sendEmployeeSms(EmployeeInviteResult result) async {
    if (!await _reauthorizeSecret()) return;
    final phone = result.phone.trim();
    if (phone.isEmpty) return;
    final body = _shareText(result);
    final uri = Uri(
      scheme: 'sms',
      path: phone,
      queryParameters: {'body': body},
    );
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('SMS unavailable');
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("SMS作成画面を開けませんでした。"))),
      );
    }
  }

  void _reset() {
    _secretTimer?.cancel();
    setState(() {
      _generation++;
      _result = null;
      _name.clear();
      _phone.clear();
      _makeSubAdmin = false;
      _makeApprovalAssignee = false;
      _replaceApprovalAssigneeUserId = null;
      _error = null;
      for (final key in _memberCards.keys) {
        _memberCards[key] = MemberCardAccess.none;
      }
    });
    if (_initialApproverAssignmentSupported && widget.canAssignManagementRole) {
      _loadApprovalAssignees();
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final result = _result;
    final replacementName = _replaceApprovalAssigneeUserId == null
        ? null
        : _currentApprovalAssignees
              .where((item) => item.userId == _replaceApprovalAssigneeUserId)
              .isEmpty
        ? null
        : _currentApprovalAssignees
              .firstWhere(
                (item) => item.userId == _replaceApprovalAssigneeUserId,
              )
              .displayName;

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: Text(
                widget.isViewerInvitation
                    ? _tr('閲覧者招待', "Invite a Viewer")
                    : _tr('従業員登録', "Employee registration"),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            )
          : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  widget.isViewerInvitation
                      ? _tr(
                          '閲覧者として招待する方の名前と携帯電話番号を入力してください。',
                          "Enter the name and mobile phone number of the person to invite as a Viewer.",
                        )
                      : widget.canAssignManagementRole
                      ? _tr(
                          '従業員登録はSKOを利用中の会社メンバーなら行えます。管理者はこの画面でサブ管理者・承認担当者の指定もできます。',
                          "Any company member using SKO can register employees. Administrators can also assign Sub-administrator and Approver roles here.",
                        )
                      : _tr(
                          '従業員登録はSKOを利用中の会社メンバーなら行えます。一般ユーザーとして招待します。サブ管理者・承認担当者の指定は管理者が行います。',
                          "Any company member using SKO can register employees. They are invited as Standard users. Administrators assign Sub-administrator and Approver roles.",
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              enabled: result == null,
              decoration: InputDecoration(
                labelText: _tr('名前 *', 'Name *'),
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              enabled: result == null,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: _tr('携帯電話番号 *', 'Mobile phone number *'),
                hintText: '09012345678',
                prefixIcon: const Icon(Icons.phone_iphone_outlined),
              ),
            ),
            if (widget.canAssignManagementRole && result == null) ...[
              const SizedBox(height: 16),
              Card(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _tr('本登録後の役割', 'Role after registration approval'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 6),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _tr('サブ管理者にする', "Assign as Sub-administrator"),
                        ),
                        subtitle: Text(
                          _tr(
                            '下のカードごとに、閲覧のみ・編集OKを選びます。',
                            'Choose read-only or editing access for each card below.',
                          ),
                        ),
                        value: _makeSubAdmin,
                        onChanged: _busy
                            ? null
                            : (value) {
                                final enabled = value ?? false;
                                setState(() {
                                  _makeSubAdmin = enabled;
                                  if (!enabled) {
                                    _makeApprovalAssignee = false;
                                    _replaceApprovalAssigneeUserId = null;
                                  }
                                });
                              },
                      ),
                      if (_initialApproverAssignmentSupported)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(_tr('承認担当者にする', "Assign as Approver")),
                          subtitle: Text(
                            _assigneeLoading
                                ? _tr(
                                    '現在の承認担当者を確認中...',
                                    'Checking current approvers...',
                                  )
                                : SkoLanguageController.isEnglish
                                ? 'Current ${_currentApprovalAssignees.length} / 3${replacementName == null ? '' : ' → Replace with $replacementName'}'
                                : SkoLanguageController.trParams(
                                    "現在 {value0} / 3名{value1}",
                                    {
                                      "value0":
                                          _currentApprovalAssignees.length,
                                      "value1": replacementName == null
                                          ? ''
                                          : '　→ $replacementNameさんと入れ替え予定',
                                    },
                                  ),
                          ),
                          value: _makeApprovalAssignee,
                          onChanged: _busy || _assigneeLoading
                              ? null
                              : (value) => _setApprovalAssignee(value ?? false),
                        ),
                      if (_initialApproverAssignmentSupported &&
                          _makeApprovalAssignee)
                        Text(
                          _tr(
                            '承認担当者を選ぶと、サブ管理者も自動でONになります。',
                            "Assigning an Approver also enables the Sub-administrator role automatically.",
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (_needsCards && result == null) ...[
              const SizedBox(height: 16),
              Text(
                _tr('開けるカードと編集の許可', 'Cards and editing access'),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              if (_cardLoading) const LinearProgressIndicator(),
              if (_cardError != null) Text(_cardError!),
              if (!_cardLoading && _cardOptions == null && !_sessionChanged)
                TextButton(
                  onPressed: _loadCardOptions,
                  child: Text(_tr('再読み込み', 'Reload')),
                ),
              for (final card in memberPermissionCards.where(
                (card) => _cardOptions?.cardKeys.contains(card.key) == true,
              ))
                MemberCardAccessSelector(
                  card: card,
                  available: true,
                  access: _memberCards[card.key] ?? MemberCardAccess.none,
                  onChanged: _busy || _sessionChanged
                      ? null
                      : (value) {
                          setState(() => _memberCards[card.key] = value);
                        },
                ),
              Text(
                _tr(
                  '編集OKのカードだけ変更を保存できます。権限は本登録の承認時に適用されます。',
                  'Changes can be saved only for cards with editing access. Permissions take effect when registration is approved.',
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (result == null)
              FilledButton.icon(
                onPressed:
                    _busy ||
                        _invitationOutcomeUncertain ||
                        _sessionChanged ||
                        (_needsCards && (_cardLoading || _cardOptions == null))
                    ? null
                    : _create,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_add_alt_1),
                label: Text(
                  widget.isViewerInvitation
                      ? _tr('閲覧者を登録', 'Register viewer')
                      : _tr('従業員登録を作成', "Create employee registration"),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                SkoLanguageController.trError(_error!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (result != null) ...[
              const SizedBox(height: 18),
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _tr('初回ログインパスワード', "Temporary sign-in password"),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                      if (_makeSubAdmin) ...[
                        const SizedBox(height: 6),
                        Text(
                          _makeApprovalAssignee
                              ? _tr(
                                  '本登録後：サブ管理者・承認担当者',
                                  "After registration: Sub-administrator / Approver",
                                )
                              : _tr(
                                  '本登録後：サブ管理者',
                                  'After registration: Sub-administrator',
                                ),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SelectableText(
                        result.temporaryPassword,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 26,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          if (!await _reauthorizeSecret()) return;
                          await Clipboard.setData(
                            ClipboardData(text: result.temporaryPassword),
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _tr(
                                  'この端末にコピーしました。別のスマホへ渡すときは、本人へのメッセージに貼り付けてください。',
                                  'Copied to this device. Paste it into a message to send it to the employee’s device.',
                                ),
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_outlined),
                        label: Text(
                          _tr(
                            '① 初回ログインパスワードをコピー',
                            "1. Copy temporary password",
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () => _share(result),
                        icon: const Icon(Icons.ios_share),
                        label: Text(
                          _tr('SMS・メッセージなどで共有', "Share by SMS or message"),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _sendEmployeeSms(result),
                        icon: const Icon(Icons.sms_outlined),
                        label: Text(SkoLanguageController.tr("SMS送信")),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Text(
                        _tr('QRコードで渡す', "Share QR code"),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 12),
                      QrImageView(
                        data: result.qrPayload,
                        version: QrVersions.auto,
                        size: 230,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _tr(
                          '相手のSKOログイン画面で「QRコードから登録」を開き、このQRコードを読み取ってください。',
                          'On the recipient\'s SKO sign-in screen, open “Register from QR Code” and scan this QR code.',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: _reset,
                icon: const Icon(Icons.person_add_alt),
                label: Text(_tr('続けて別の従業員を登録', "Register another employee")),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

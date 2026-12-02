import '../../branding/company_logo_text113.dart';
import '../shared/monthly_trade_document_page99.dart';
import '../auth/secondary_protected_page.dart';
import '../settings/registration_approval_actions123.dart';
import '../referrals/app_installation_invitation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../widgets/task_page.dart';
import 'company_registration_progress_repository76.dart';
import 'company_registration_progress76.dart';
import 'company_registration_progress_section76.dart';
import 'shared_company_repository75.dart';
import 'shared_company_pages75.dart';
import '../shared/trade_document_confirmation_dialog.dart';
import '../shared/standalone_trade_document_page.dart';
import 'trade_company_dialog.dart';
import 'trade_company_action_menu.dart';
import '../payroll/partner_allowance_page78.dart';
import '../../data/supabase_backend.dart';
import 'trade_company_invitation_page.dart';
import 'company_invite_recipient_picker.dart';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'company_contact_links.dart';
import 'company_contact_parser.dart';

import '../notifications/notification_bell.dart';
import '../../international/language_controller.dart';
import 'trade_company_repository.dart';
import 'company_link_page.dart';

class TradeCompanyPage extends StatefulWidget {
  const TradeCompanyPage({
    super.key,
    required this.mode,
    this.unified = false,
    this.onOpenDeliveries,
    this.repository,
    this.companyId,
    this.documentCompanyId,
    this.sharedRepository,
    this.invitationProgressRepository,
  });
  final SharedCompanyRepository75? sharedRepository;
  final CompanyRegistrationProgressRepository76? invitationProgressRepository;
  final bool unified;
  final VoidCallback? onOpenDeliveries;
  final TradeCompanyPageMode mode;
  final TradeCompanyRepository? repository;
  final String? companyId;
  final String? documentCompanyId;

  @override
  State<TradeCompanyPage> createState() => _TradeCompanyPageState();
}

class _TradeCompanyPageState extends State<TradeCompanyPage> {
  late final _repository =
      widget.repository ??
      TradeCompanyRepository.maybeCreate(companyId: widget.companyId);
  late final SharedCompanyRepository75? _sharing =
      widget.sharedRepository ??
      SharedCompanyRepository75.maybeCreate(companyId: widget.companyId);
  late final _invitationProgress =
      widget.invitationProgressRepository ??
      CompanyRegistrationProgressRepository76.maybeCreate(widget.companyId);
  List<CompanyRegistrationProgress76> _invitationRows = [];
  bool _invitationLoading = false, _invitationTruncated = false;
  String? _invitationError;
  int _invitationRequest = 0;
  Future<void> _refreshInvitationProgress() async {
    final request = ++_invitationRequest;
    final companyId = widget.companyId;
    if (!widget.unified ||
        !_canAdminister ||
        _invitationProgress == null ||
        (companyId != null && _invitationProgress.companyId != companyId)) {
      if (mounted) {
        setState(() {
          _invitationRows = [];
          _invitationError = null;
          _invitationLoading = false;
        });
      }
      return;
    }
    setState(() {
      _invitationRows = [];
      _invitationLoading = true;
      _invitationError = null;
    });
    try {
      final receipt = await _invitationProgress.load();
      if (mounted &&
          request == _invitationRequest &&
          companyId == widget.companyId &&
          _canAdminister) {
        setState(() {
          _invitationRows = receipt.rows;
          _invitationTruncated = receipt.truncated;
        });
      }
    } catch (_) {
      if (mounted && request == _invitationRequest) {
        setState(() {
          _invitationRows = [];
          _invitationError = 'unavailable';
        });
      }
    } finally {
      if (mounted && request == _invitationRequest) {
        setState(() => _invitationLoading = false);
      }
    }
  }

  bool _sharedVisible = false;
  TradeCompanyPageMode? _directoryMode;
  int? _sharingCount;
  List<SharedCompanyLink75> _sharingLinks = [];
  Future<void> _refreshSharingCount() async {
    if (!widget.unified || !_canAdminister || _sharing == null) return;
    try {
      final value = await _sharing.workspace();
      if (mounted) {
        setState(() {
          _sharingCount = value.connectedCount;
          _sharingLinks = value.links;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _sharingCount = null;
          _sharingLinks = [];
        });
      }
    }
  }

  bool _companyEditorOpen = false;
  List<TradeCompanyRecord> _items = const [];
  bool _loading = true;
  bool _linkEnabled = false;
  bool _canEdit = false;
  bool _canAdminister = false;
  String? _error;

  String get _title => widget.unified
      ? SkoLanguageController.tr('連携会社登録')
      : widget.mode == TradeCompanyPageMode.customer
      ? '取引会社登録'
      : '協力会社登録';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = '会社データを利用できません。';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await repository.loadAll();
      var linkEnabled = false;
      try {
        if (widget.companyId == null || repository.cardCanAdminister) {
          linkEnabled = (await repository.linkWorkspace())['enabled'] == true;
        }
      } catch (_) {
        // Older deployments retain their company directory until migration.
      }
      if (!mounted) return;
      setState(() {
        _items = items;
        _canEdit = widget.companyId == null || repository.cardCanEdit;
        _canAdminister =
            widget.companyId == null || repository.cardCanAdminister;
        _linkEnabled = linkEnabled;
        if (!_canAdminister) {
          _sharedVisible = false;
          _sharingLinks = [];
          _sharingCount = null;
        }
        _loading = false;
      });
      await _refreshSharingCount();
      await _refreshInvitationProgress();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
        _items = const [];
        _canEdit = _canAdminister = false;
        _invitationRows = [];
        _invitationError = null;
      });
    }
  }

  List<TradeCompanyRecord> get _visible => widget.unified
      ? _items
            .where(
              (item) =>
                  _directoryMode == null ||
                  (_directoryMode == TradeCompanyPageMode.customer
                      ? item.isCustomer
                      : item.isSubcontractor),
            )
            .toList(growable: false)
      : _items
            .where((item) {
              return widget.mode == TradeCompanyPageMode.customer
                  ? item.isCustomer
                  : item.isSubcontractor;
            })
            .toList(growable: false);

  Future<TradeCompanyPageMode?> _selectMode({TradeCompanyRecord? company}) {
    if (!widget.unified) return Future.value(widget.mode);
    if (company != null && company.isCustomer != company.isSubcontractor) {
      return Future.value(
        company.isCustomer
            ? TradeCompanyPageMode.customer
            : TradeCompanyPageMode.subcontractor,
      );
    }
    return showDialog<TradeCompanyPageMode>(
      context: context,
      builder: (context) => SimpleDialog(
        title: CompanyLogoText113(SkoLanguageController.tr('区分')),
        children: [
          SimpleDialogOption(
            onPressed: () =>
                Navigator.pop(context, TradeCompanyPageMode.customer),
            child: CompanyLogoText113(SkoLanguageController.tr('取引会社')),
          ),
          SimpleDialogOption(
            onPressed: () =>
                Navigator.pop(context, TradeCompanyPageMode.subcontractor),
            child: CompanyLogoText113(SkoLanguageController.tr('協力会社')),
          ),
        ],
      ),
    );
  }

  List<List<TradeCompanyRecord>> _directoryRows(
    List<TradeCompanyRecord> visible,
  ) {
    final grouped = <String, List<TradeCompanyRecord>>{};
    for (final company in visible) {
      final key =
          widget.unified &&
              company.linkStatus == 'linked' &&
              company.linkedCompanyId.isNotEmpty
          ? 'linked:${company.linkedCompanyId}'
          : 'record:${company.id}';
      (grouped[key] ??= []).add(company);
    }
    return grouped.values.toList(growable: false);
  }

  Future<void> _openDirectoryRow(List<TradeCompanyRecord> records) async {
    if (records.length == 1) {
      await _openCompany(records.single);
      return;
    }
    final selected = await showDialog<TradeCompanyRecord>(
      context: context,
      builder: (context) => SimpleDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("既存の会社データを選択")),
        children: [
          for (final record in records)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, record),
              child: CompanyLogoText113(
                '${record.name} / ${record.isCustomer && record.isSubcontractor
                    ? SkoLanguageController.tr("取引会社・協力会社")
                    : record.isCustomer
                    ? SkoLanguageController.tr("取引会社")
                    : SkoLanguageController.tr("協力会社")}'
                '\n${record.address} ${_contractLabel(record.contractMethod)}',
              ),
            ),
        ],
      ),
    );
    if (mounted && selected != null) await _openCompany(selected);
  }

  Future<void> _invite({TradeCompanyRecord? recipient}) async {
    final actor = SupabaseBackend.client.auth.currentUser?.id;
    if (actor == null) return;
    Future<void> openInvite(TradeCompanyRecord company) async {
      if (!mounted ||
          !_canInvite(company) ||
          SupabaseBackend.client.auth.currentUser?.id != actor) {
        return;
      }
      final mode = await _selectMode(company: company);
      if (!mounted ||
          mode == null ||
          SupabaseBackend.client.auth.currentUser?.id != actor) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TradeCompanyInvitationPage(
            client: SupabaseBackend.client,
            contact: company,
            mode: mode,
          ),
        ),
      );
      if (mounted) await _load();
    }

    if (recipient != null) {
      await openInvite(recipient);
      return;
    }
    var selected = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => CompanyInviteRecipientPicker(
        companies: _visible.where(_canInvite).toList(),
        allowDirect: false,
        onSelected: (company) {
          if (selected || !mounted || company == null) return;
          selected = true;
          Navigator.of(sheetContext).pop();
          openInvite(company);
        },
      ),
    );
  }

  bool _preparedInvitationBusy132 = false;
  Future<void> _openPreparedRegistration(
    CompanyRegistrationProgress76 row, {
    String action = 'display',
  }) async {
    if (_preparedInvitationBusy132 ||
        !_canAdminister ||
        row.path != 'prepared' ||
        row.state != 'awaiting_owner') {
      return;
    }
    final client = SupabaseBackend.client;
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) return;
    final token = session.accessToken;
    bool scopeCurrent() =>
        mounted &&
        _canAdminister &&
        client.auth.currentSession?.accessToken == token;
    setState(() => _preparedInvitationBusy132 = true);
    try {
      final raw = await client
          .rpc(
            'prepared_company_invitation132',
            params: {'p_partner_id': row.id, 'p_rotate': action == 'resend'},
          )
          .setHeader('Authorization', 'Bearer $token');
      if (!mounted || !scopeCurrent()) return;
      if (raw is! Map ||
          raw['id'] != row.id ||
          raw['code'] is! String ||
          !RegExp(r'^[a-f0-9]{48}$').hasMatch(raw['code']) ||
          raw['phone'] is! String ||
          !RegExp(r'^\+81[789]0[0-9]{8}$').hasMatch(raw['phone'])) {
        throw const FormatException('Invalid prepared invitation');
      }
      final code = raw['code'] as String;
      final expiry = DateTime.tryParse(raw['expires_at']?.toString() ?? '');
      bool current() =>
          scopeCurrent() && expiry != null && DateTime.now().isBefore(expiry);
      final message = skoInitialCodeMessage131(
        code,
        skoInvitationGuideLink(row.id)!.toString(),
      );
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: CompanyLogoText113(row.companyName),
          content: SingleChildScrollView(
            child: RegistrationApprovalActions123(
              code: code,
              canUse: current,
              initialAction: action == 'resend' ? 'sms' : action,
              copyCode: () => Clipboard.setData(ClipboardData(text: code)),
              composeSms: () async {
                if (!current()) return;
                if (!await launchUrl(
                  Uri(
                    scheme: 'sms',
                    path: raw['phone'] as String,
                    query: 'body=${Uri.encodeComponent(message)}',
                  ),
                )) {
                  throw StateError('SMS unavailable');
                }
              },
              shareMessage: () async {
                if (!current()) return;
                final box = dialogContext.findRenderObject() as RenderBox?;
                await SharePlus.instance.share(
                  ShareParams(
                    text: message,
                    sharePositionOrigin: box == null
                        ? null
                        : box.localToGlobal(Offset.zero) & box.size,
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(SkoLanguageController.isEnglish ? 'Close' : '閉じる'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted && scopeCurrent()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.isEnglish
                  ? 'Check the registration state and invitation expiry. Use Resend initial invitation to create a fresh code.'
                  : '登録状態・期限を確認してください。新しいコードは「初回案内を再送」で発行できます。',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _preparedInvitationBusy132 = false);
        if (scopeCurrent()) await _refreshInvitationProgress();
      }
    }
  }

  bool _canInvite(TradeCompanyRecord company) =>
      company.linkStatus != 'linked' && company.linkedCompanyId.isEmpty;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final showInvitationProgress =
        widget.unified &&
        _canAdminister &&
        _invitationProgress != null &&
        (widget.companyId == null ||
            widget.companyId == _invitationProgress.companyId);
    final visible = _visible;
    final directoryRows = _directoryRows(visible);
    final sharedOnly = widget.unified && _directoryMode == null
        ? _sharingLinks
              .where(
                (l) => !_items.any(
                  (t) => l.matchesContact(t.id, t.linkedCompanyId),
                ),
              )
              .toList()
        : <SharedCompanyLink75>[];
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: kToolbarHeight,
        title: CompanyLogoText113(
          _title,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          if (_canAdminister && !_sharedVisible)
            TextButton.icon(
              onPressed: _loading || _repository == null ? null : _invite,
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: CompanyLogoText113(SkoLanguageController.tr("SKO招待")),
            ),
          if (_canAdminister && _linkEnabled && !_sharedVisible)
            IconButton(
              tooltip: SkoLanguageController.tr("会社を検索・連携申請"),
              icon: const Icon(Icons.search),
              onPressed: _repository == null
                  ? null
                  : () async {
                      final mode = await _selectMode();
                      if (!context.mounted || mode == null) return;
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CompanyLinkPage(
                            repository: _repository,
                            mode: mode,
                          ),
                        ),
                      );
                      if (mounted) await _load();
                    },
            ),
          if (_canAdminister && widget.onOpenDeliveries != null)
            IconButton(
              tooltip: SkoLanguageController.tr('受信した社員・書類'),
              icon: const Icon(Icons.folder_shared_outlined),
              onPressed: widget.onOpenDeliveries,
            ),
          const SkoNotificationBell(),
        ],
      ),
      floatingActionButton: !_canEdit || _sharedVisible
          ? null
          : FloatingActionButton.extended(
              onPressed: _loading ? null : _register,
              icon: const Icon(Icons.add_business_outlined),
              label: CompanyLogoText113(SkoLanguageController.tr("登録")),
            ),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.unified)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: CompanyLogoText113(
                        '${SkoLanguageController.tr('取引会社')} ${_directoryRows(_items.where((x) => x.isCustomer).toList()).length}',
                      ),
                      selected:
                          !_sharedVisible &&
                          _directoryMode == TradeCompanyPageMode.customer,
                      onSelected: (v) => setState(() {
                        _sharedVisible = false;
                        _directoryMode = v
                            ? TradeCompanyPageMode.customer
                            : null;
                      }),
                    ),
                    ChoiceChip(
                      label: CompanyLogoText113(
                        '${SkoLanguageController.tr('協力会社')} ${_directoryRows(_items.where((x) => x.isSubcontractor).toList()).length}',
                      ),
                      selected:
                          !_sharedVisible &&
                          _directoryMode == TradeCompanyPageMode.subcontractor,
                      onSelected: (v) => setState(() {
                        _sharedVisible = false;
                        _directoryMode = v
                            ? TradeCompanyPageMode.subcontractor
                            : null;
                      }),
                    ),
                    if (_canAdminister)
                      ChoiceChip(
                        label: CompanyLogoText113(
                          '${SkoLanguageController.isEnglish ? 'Shared companies' : '共有会社'} ${_sharingCount ?? '?'}',
                        ),
                        selected: _sharedVisible,
                        onSelected: !_canAdminister || _sharing == null
                            ? null
                            : (v) => setState(() {
                                _sharedVisible = v;
                                _directoryMode = null;
                              }),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: _sharedVisible && _sharing != null
                  ? SharedCompanyDirectory75(
                      repository: _sharing,
                      onChanged: (value) {
                        if (mounted) {
                          setState(() {
                            _sharingCount = value.connectedCount;
                            _sharingLinks = value.links;
                          });
                        }
                      },
                    )
                  : _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _ErrorState(message: _error!, onRetry: _load)
                  : visible.isEmpty &&
                        sharedOnly.isEmpty &&
                        !showInvitationProgress
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: CompanyLogoText113(
                          widget.unified
                              ? SkoLanguageController.tr("連携会社はまだ登録されていません")
                              : widget.mode == TradeCompanyPageMode.customer
                              ? SkoLanguageController.tr(
                                  "取引会社はまだ登録されていません\nSKO連携なしでも登録できます",
                                )
                              : SkoLanguageController.tr(
                                  "協力会社はまだ登録されていません\nSKO連携なしでも登録できます",
                                ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                        itemCount:
                            directoryRows.length +
                            sharedOnly.length +
                            (showInvitationProgress ? 1 : 0),
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, rawIndex) {
                          if (showInvitationProgress && rawIndex == 0) {
                            final rows = _invitationRows
                                .where(
                                  (r) =>
                                      _directoryMode == null ||
                                      r.relationshipRole ==
                                          _directoryMode!.name ||
                                      r.relationshipRole == 'both',
                                )
                                .toList(growable: false);
                            return CompanyRegistrationProgressSection76(
                              rows: rows,
                              english: SkoLanguageController.isEnglish,
                              loading: _invitationLoading,
                              error: _invitationError,
                              truncated: _invitationTruncated,
                              onReload: _refreshInvitationProgress,
                              onPreparedInvitationAction: _canAdminister
                                  ? (row, action) => _openPreparedRegistration(
                                      row,
                                      action: action,
                                    )
                                  : null,
                              preparedActionBusy: _preparedInvitationBusy132,
                            );
                          }
                          final index =
                              rawIndex - (showInvitationProgress ? 1 : 0);
                          if (index >= directoryRows.length) {
                            final shared =
                                sharedOnly[index - directoryRows.length];
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.share_outlined),
                                title: CompanyLogoText113(shared.name),
                                subtitle: CompanyLogoText113(
                                  '${SkoLanguageController.isEnglish ? 'Shared company' : '共有会社'} / ${sharedCompanyStatusLabel75(shared.status)} / ${SkoLanguageController.isEnglish ? 'Your setting' : '自社設定'} ${shared.settings.enabled ? 'ON' : 'OFF'} / ${SkoLanguageController.isEnglish ? 'Partner setting' : '相手設定'} ${shared.remoteEnabled ? 'ON' : 'OFF'}',
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _chooseCompanyRelationship(
                                  shared.otherCompanyId,
                                  shared.name,
                                ),
                              ),
                            );
                          }
                          final records = directoryRows[index];
                          final item = records.first;
                          final companyRoles = [
                            if (widget.unified &&
                                records.any((record) => record.isCustomer))
                              SkoLanguageController.tr('取引会社'),
                            if (widget.unified &&
                                records.any((record) => record.isSubcontractor))
                              SkoLanguageController.tr('協力会社'),
                          ].join('・');
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Icon(
                                  item.linkStatus == 'linked'
                                      ? Icons.link
                                      : Icons.business_outlined,
                                ),
                              ),
                              title: CompanyLogoText113(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              subtitle: CompanyLogoText113(
                                [
                                  if (companyRoles.isNotEmpty) companyRoles,
                                  if (_sharingLinks.any(
                                    (x) =>
                                        x.matchesContact(
                                          item.id,
                                          item.linkedCompanyId,
                                        ) &&
                                        x.status == 'accepted',
                                  ))
                                    SkoLanguageController.isEnglish
                                        ? 'Shared company'
                                        : '共有会社',
                                  _linkLabel(item.linkStatus),
                                  if (records.length > 1)
                                    SkoLanguageController.trParams(
                                      "会社データ {value0}件",
                                      {"value0": records.length},
                                    )
                                  else
                                    _contractLabel(item.contractMethod),
                                ].join(' / '),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _openDirectoryRow(records),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSharing(
    String? target,
    String name, {
    String? localTradeCompanyId,
  }) async {
    if (!_canAdminister || _sharing == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: CompanyLogoText113(
              SkoLanguageController.isEnglish ? 'Shared company' : '共有会社',
            ),
          ),
          body: SharedCompanyDirectory75(
            repository: _sharing,
            initialTargetCompanyId: target,
            initialQuery: name,
            initialLocalTradeCompanyId: localTradeCompanyId,
          ),
        ),
      ),
    );
    if (mounted) await _refreshSharingCount();
  }

  Future<void> _chooseCompanyRelationship(
    String? target,
    String name, {
    TradeCompanyRecord? contact,
  }) async {
    if (!_canAdminister) return;
    final role = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: CompanyLogoText113(name),
        children: [
          for (final item in [
            ('customer', '取引会社', 'Customer'),
            ('subcontractor', '協力会社', 'Subcontractor'),
            ('shared', '共有会社', 'Shared company'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, item.$1),
              child: CompanyLogoText113(
                SkoLanguageController.isEnglish ? item.$3 : item.$2,
              ),
            ),
        ],
      ),
    );
    if (!mounted || role == null) return;
    if (role == 'shared') {
      await _openSharing(target, name, localTradeCompanyId: contact?.id);
      return;
    }
    if (contact != null) {
      await _editCompanyRole(contact, addRole: role);
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CompanyLinkPage(
          repository: _repository!,
          mode: role == 'customer'
              ? TradeCompanyPageMode.customer
              : TradeCompanyPageMode.subcontractor,
          initialTargetCompanyId: target,
          initialTargetCompanyName: name,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<T?> _pushCompanyForm<T>(Widget Function(BuildContext) builder) =>
      Navigator.of(context).push<T>(MaterialPageRoute(builder: builder));

  Future<void> _register() async {
    final repository = _repository;
    if (repository == null || _companyEditorOpen) return;
    _companyEditorOpen = true;
    try {
      final mode = await _selectMode();
      if (!mounted || mode == null) return;
      final id = await _pushCompanyForm<String>(
        (_) => _CompanyRegistrationDialog(
          title: _title,
          onSave: (draft) {
            final same = _items.where(
              (item) => widget.unified
                  ? draft.corporateNumber.trim().isNotEmpty &&
                        item.corporateNumber.trim() ==
                            draft.corporateNumber.trim()
                  : item.name.trim().toLowerCase() ==
                        draft.name.trim().toLowerCase(),
            );
            if (widget.unified && same.length > 1) {
              throw StateError('同じ法人番号の会社が複数あります。登録済みの会社を確認してください。');
            }
            final existing = same.isEmpty ? null : same.first;
            final desiredRole = mode == TradeCompanyPageMode.customer
                ? 'customer'
                : 'subcontractor';
            final role = existing == null || existing.tradeRole == desiredRole
                ? desiredRole
                : 'both';
            return repository.saveCompany(
              id: existing?.id,
              name: draft.name,
              tradeRole: role,
              postalCode: draft.postalCode,
              address: draft.address,
              phone: draft.phone,
              email: draft.email,
              corporateNumber: draft.corporateNumber,
              notes: draft.notes,
              representativeName: draft.representativeName,
              representativePhone: draft.representativePhone,
            );
          },
        ),
      );
      if (id == null || !mounted) return;
      await _load();
      if (!mounted) return;
      final saved = _items.where((item) => item.id == id);
      if (saved.isNotEmpty) await _offerLinkMerge(saved.first);
    } finally {
      _companyEditorOpen = false;
    }
  }

  Future<void> _openCompany(TradeCompanyRecord item) async {
    final isCustomer = widget.unified
        ? item.isCustomer
        : widget.mode == TradeCompanyPageMode.customer;
    final isPartner = widget.unified
        ? item.isSubcontractor
        : widget.mode == TradeCompanyPageMode.subcontractor;
    final action = await Navigator.of(context).push<_CompanyAction>(
      MaterialPageRoute(
        builder: (_) => TradeCompanyActionMenu<_CompanyAction>(
          companyName: item.name,
          actions: [
            if (isPartner && widget.documentCompanyId != null)
              TradeCompanyMenuAction(
                _CompanyAction.monthlyDocuments,
                Icons.calendar_month_outlined,
                SkoLanguageController.isEnglish
                    ? 'Monthly orders and acceptances'
                    : '月次注文書・請書',
                SkoLanguageController.isEnglish
                    ? 'Set monthly generation and view saved originals'
                    : '月次の作成設定・保存済み原本を確認',
              ),
            if (_canAdminister && isPartner && widget.companyId != null)
              const TradeCompanyMenuAction(
                _CompanyAction.allowance,
                Icons.receipt_long_outlined,
                '手当明細',
                '自社から支給する手当の明細・金額・保険料を確認',
              ),
            const TradeCompanyMenuAction(
              _CompanyAction.details,
              Icons.business_outlined,
              '会社情報',
              '住所・連絡先・登録内容を確認',
            ),
            if (_canEdit)
              const TradeCompanyMenuAction(
                _CompanyAction.contract,
                Icons.payments_outlined,
                '契約設定',
                '日給単価・契約条件を確認・変更',
              ),
            if (_canAdminister && _canInvite(item))
              const TradeCompanyMenuAction(
                _CompanyAction.invite,
                Icons.person_add_alt_1_outlined,
                'SKO招待',
                'この会社の登録を案内',
              ),
            if (_canAdminister && item.linkStatus == 'linked')
              const TradeCompanyMenuAction(
                _CompanyAction.receivedDocuments,
                Icons.inbox_outlined,
                '受領した承認済み書類',
                '相手会社から受け取った書類を確認',
              ),
            if (_canAdminister && isCustomer)
              const TradeCompanyMenuAction(
                _CompanyAction.acceptance,
                Icons.description_outlined,
                '注文請書生成',
                '取引会社への注文請書を作成',
              ),
            if (_canAdminister && isPartner)
              const TradeCompanyMenuAction(
                _CompanyAction.order,
                Icons.description_outlined,
                '注文書生成',
                '協力会社への注文書を作成',
              ),
            if (_canAdminister && widget.unified && _sharing != null)
              const TradeCompanyMenuAction(
                _CompanyAction.shared,
                Icons.share_outlined,
                '共有設定',
                '共有する従業員や情報の範囲を設定',
              ),
          ],
          otherActions: [
            if (_canEdit)
              const TradeCompanyMenuAction(
                _CompanyAction.edit,
                Icons.edit_outlined,
                '会社情報を編集',
                '登録済みの連絡先などを修正',
              ),
            if (_canEdit && widget.unified)
              const TradeCompanyMenuAction(
                _CompanyAction.editRole,
                Icons.category_outlined,
                '会社の区分を編集',
                '取引会社・協力会社の区分を変更',
              ),
            if (_canAdminister && widget.unified && _sharing != null)
              const TradeCompanyMenuAction(
                _CompanyAction.relationship,
                Icons.account_tree_outlined,
                '会社の連携',
                '取引・協力・共有の関係を選択',
              ),
            if (_canAdminister && widget.unified)
              const TradeCompanyMenuAction(
                _CompanyAction.siteDefault,
                Icons.tune,
                '現場での初期値',
                '現場で使用する会社の区分を設定',
              ),
            if (_canAdminister)
              const TradeCompanyMenuAction(
                _CompanyAction.source,
                Icons.rule_outlined,
                '計算元を確認・変更',
                '現場設定と会社契約の適用元を確認',
              ),
            if (_canEdit)
              const TradeCompanyMenuAction(
                _CompanyAction.delete,
                Icons.delete_outline,
                '削除',
                'この会社の登録を削除する前に確認',
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == _CompanyAction.details) {
      await _openCompanyDetails(item);
    } else {
      await _handleCompanyAction(item, action);
    }
  }

  Future<void> _openCompanyDetails(TradeCompanyRecord item) async {
    final action = await Navigator.of(context).push<_CompanyAction>(
      MaterialPageRoute(
        builder: (pageContext) => TradeCompanyFormPage(
          title: CompanyLogoText113(item.name),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailLine(
                '区分',
                item.isCustomer && item.isSubcontractor
                    ? '取引会社・協力会社'
                    : item.isCustomer
                    ? '取引会社'
                    : '協力会社',
              ),
              _detailLine('SKO連携', _linkLabel(item.linkStatus)),
              const Divider(height: 24),
              _detailLine('郵便番号', item.postalCode),
              _detailLine('住所', item.address),
              _detailLine('電話番号', item.phone),
              _detailLine('代表者氏名', item.representativeName),
              _detailLine('代表者電話番号', item.representativePhone),
              _detailLine('メール', item.email),
              _detailLine('法人番号', item.corporateNumber),
              _detailLine('備考', item.notes),
              const Divider(height: 24),
              OutlinedButton.icon(
                onPressed: () => _openContractSummary113(item),
                icon: const Icon(Icons.lock_outline),
                label: CompanyLogoText113(SkoLanguageController.tr('契約設定')),
              ),
            ],
          ),
          actions: [
            if (_canEdit)
              OutlinedButton.icon(
                onPressed: () =>
                    Navigator.pop(pageContext, _CompanyAction.edit),
                icon: const Icon(Icons.edit_outlined),
                label: CompanyLogoText113(SkoLanguageController.tr('会社情報を編集')),
              ),
            if (_canEdit)
              FilledButton.icon(
                onPressed: () =>
                    Navigator.pop(pageContext, _CompanyAction.contract),
                icon: const Icon(Icons.payments_outlined),
                label: CompanyLogoText113(SkoLanguageController.tr('契約設定')),
              ),
          ],
        ),
      ),
    );
    if (mounted && action != null) await _handleCompanyAction(item, action);
  }

  Future<void> _handleCompanyAction(
    TradeCompanyRecord item,
    _CompanyAction action,
  ) async {
    switch (action) {
      case _CompanyAction.monthlyDocuments:
        final documentCompany = widget.documentCompanyId;
        if (documentCompany == null) return;
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => SecondaryProtectedPage(
              title: '書類制作',
              child: MonthlyTradeDocumentPage99(
                companyId: documentCompany,
                tradeCompanyId: item.id,
                companyName: item.name,
              ),
            ),
          ),
        );
      case _CompanyAction.allowance:
        final cid = widget.companyId;
        if (cid == null || !_canAdminister || !SupabaseBackend.isInitialized) {
          return;
        }
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => partnerAllowanceEntry78(
              client: SupabaseBackend.client,
              companyId: cid,
              tradeCompanyId: item.id,
              companyName: item.name,
            ),
          ),
        );
      case _CompanyAction.details:
        await _openCompanyDetails(item);
      case _CompanyAction.shared:
        await _openSharing(
          item.linkedCompanyId.isEmpty ? null : item.linkedCompanyId,
          item.name,
          localTradeCompanyId: item.id,
        );
      case _CompanyAction.relationship:
        await _chooseCompanyRelationship(
          item.linkedCompanyId.isEmpty ? null : item.linkedCompanyId,
          item.name,
          contact: item,
        );
      case _CompanyAction.editRole:
        await _editCompanyRole(item);
      case _CompanyAction.acceptance:
      case _CompanyAction.order:
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => StandaloneTradeDocumentPage(
              tradeCompanyId: item.id,
              acceptance: action == _CompanyAction.acceptance,
            ),
          ),
        );

      case _CompanyAction.receivedDocuments:
        await openReceivedTradeDocuments(context, item.id, item.name);

      case _CompanyAction.invite:
        await _invite(recipient: item);
      case _CompanyAction.edit:
        await _editCompany(item);
      case _CompanyAction.siteDefault:
        await _editSiteDefault(item);
      case _CompanyAction.contract:
        await _editContract(item);
      case _CompanyAction.delete:
        await _deleteCompany(item);
      case _CompanyAction.source:
        try {
          await _resolveConflicts(item.id, revise: true);
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: CompanyLogoText113(
                SkoLanguageController.trParams("計算元を変更できませんでした: {value0}", {
                  "value0": error,
                }),
              ),
            ),
          );
        }
    }
  }

  Future<void> _launchContact(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.tr("電話・地図を開けませんでした"),
          ),
        ),
      );
    }
  }

  Widget _detailLine(String label, String value) {
    final display = value.trim().isEmpty ? '未登録' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: CompanyLogoText113(
              label,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            child: label == '備考'
                ? CompanyNotesLinks(text: display, onOpen: _launchContact)
                : CompanyContactValue(
                    text: display,
                    uri: value.trim().isEmpty
                        ? null
                        : label == '住所'
                        ? companyAddressUri(value)
                        : ['電話番号', '代表者電話番号'].contains(label)
                        ? companyPhoneUri(value)
                        : null,
                    onOpen: _launchContact,
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _editSiteDefault(TradeCompanyRecord item) async {
    final repository = _repository;
    final token = SupabaseBackend.isInitialized
        ? SupabaseBackend.client.auth.currentSession?.accessToken
        : null;
    if (repository == null || token == null || _companyEditorOpen) return;
    _companyEditorOpen = true;
    try {
      final current = await repository.siteDefaultRole(
        tradeCompanyId: item.id,
        sessionToken: token,
      );
      if (!mounted) return;
      final choices = {
        'customer': '取引会社',
        'subcontractor': '協力会社',
        'unset': '未設定',
      };
      final selected = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: CompanyLogoText113(
            SkoLanguageController.trParams("{value0}の現場での初期値", {
              "value0": item.name,
            }),
          ),
          children: [
            for (final choice in choices.entries)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, choice.key),
                child: CompanyLogoText113(
                  choice.key == current
                      ? SkoLanguageController.trParams("{value0}（現在）", {
                          "value0": choice.value,
                        })
                      : choice.value,
                ),
              ),
          ],
        ),
      );
      if (!mounted || selected == null || selected == current) return;
      await repository.siteDefaultRole(
        tradeCompanyId: item.id,
        sessionToken: token,
        role: selected,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(
              SkoLanguageController.tr("現場での初期値を保存しました。"),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(
              SkoLanguageController.trParams("現場での初期値を確認できませんでした。\n{value0}", {
                "value0": error,
              }),
            ),
          ),
        );
      }
    } finally {
      _companyEditorOpen = false;
    }
  }

  Future<void> _editCompanyRole(
    TradeCompanyRecord item, {
    String? addRole,
  }) async {
    final repo = _repository;
    if (!_canEdit || repo == null || _companyEditorOpen) return;
    _companyEditorOpen = true;
    var customer = item.isCustomer || addRole == 'customer';
    var subcontractor = item.isSubcontractor || addRole == 'subcontractor';
    try {
      final role = await showTaskPage<String>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, update) => TaskPage(
            title: CompanyLogoText113(
              SkoLanguageController.isEnglish
                  ? 'Edit local categories'
                  : '会社の区分を編集',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CompanyLogoText113(item.name),
                CompanyLogoText113(
                  SkoLanguageController.isEnglish
                      ? 'Select either or both. This does not request SKO linking or change contract prices.'
                      : 'どちらか、または両方を選択できます。SKO連携の申請や契約金額の変更は行いません。',
                ),
                CheckboxListTile(
                  title: CompanyLogoText113(SkoLanguageController.tr('取引会社')),
                  value: customer,
                  onChanged: (v) => update(() => customer = v == true),
                ),
                CheckboxListTile(
                  title: CompanyLogoText113(SkoLanguageController.tr('協力会社')),
                  value: subcontractor,
                  onChanged: (v) => update(() => subcontractor = v == true),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: CompanyLogoText113(SkoLanguageController.tr('戻る')),
              ),
              FilledButton(
                onPressed: !customer && !subcontractor
                    ? null
                    : () => Navigator.pop(
                        ctx,
                        customer && subcontractor
                            ? 'both'
                            : customer
                            ? 'customer'
                            : 'subcontractor',
                      ),
                child: CompanyLogoText113(SkoLanguageController.tr('保存')),
              ),
            ],
          ),
        ),
      );
      if (role == null || role == item.tradeRole || !mounted) return;
      setState(() => _loading = true);
      final savedId = await repo.saveCompany(
        id: item.id,
        name: item.name,
        tradeRole: role,
        postalCode: item.postalCode,
        address: item.address,
        phone: item.phone,
        email: item.email,
        corporateNumber: item.corporateNumber,
        notes: item.notes,
        representativeName: item.representativeName,
        representativePhone: item.representativePhone,
      );
      if (savedId != item.id) throw StateError('会社の保存先を確認できません。');
      if (mounted) await _load();
    } catch (error) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(
              SkoLanguageController.isEnglish
                  ? 'Could not change the company category. Reload before retrying.'
                  : '会社の区分を変更できませんでした。再読み込みして確認してください。',
            ),
          ),
        );
      }
    } finally {
      _companyEditorOpen = false;
    }
  }

  Future<void> _editCompany(TradeCompanyRecord item) async {
    final repository = _repository;
    if (repository == null || _companyEditorOpen) return;
    _companyEditorOpen = true;
    try {
      final id = await _pushCompanyForm<String>(
        (_) => _CompanyRegistrationDialog(
          title: _title,
          initial: item,
          onSave: (draft) => repository.saveCompany(
            id: item.id,
            name: draft.name,
            tradeRole: item.tradeRole,
            postalCode: draft.postalCode,
            address: draft.address,
            phone: draft.phone,
            email: draft.email,
            corporateNumber: draft.corporateNumber,
            notes: draft.notes,
            representativeName: draft.representativeName,
            representativePhone: draft.representativePhone,
          ),
        ),
      );
      if (id != null && mounted) await _load();
    } finally {
      _companyEditorOpen = false;
    }
  }

  Future<void> _openContractSummary113(TradeCompanyRecord item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SecondaryProtectedPage(
          title: '契約設定',
          child: Scaffold(
            appBar: AppBar(
              title: CompanyLogoText113(SkoLanguageController.tr('契約設定')),
            ),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CompanyLogoText113(item.name),
                _detailLine('契約方式', _contractLabel(item.contractMethod)),
                if (item.contractMethod == 'daily')
                  _detailLine('1日単価', _yen(item.dailyRateYen)),
                if (item.contractMethod == 'monthly')
                  _detailLine('月単価', _yen(item.monthlyRateYen)),
                if (item.contractMethod == 'square_meter') ...[
                  _detailLine('平米単価', _yen(item.squareMeterUnitPriceYen)),
                  _detailLine('平米数', _number(item.squareMeterQuantity)),
                ],
                if (item.contractMethod == 'contract')
                  _detailLine('請負金額', _yen(item.contractAmountYen)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editContract(TradeCompanyRecord item) async {
    if (!_canEdit || _repository == null) return;
    final result = await _pushCompanyForm<_ContractDraft>(
      (_) => SecondaryProtectedPage(
        title: '契約設定',
        child: _ContractDialog(item: item),
      ),
    );
    if (result == null) return;

    try {
      await _repository.saveContract(
        tradeCompanyId: item.id,
        contractMethod: result.method,
        dailyRateYen: result.dailyRate,
        monthlyRateYen: result.monthlyRate,
        squareMeterUnitPriceYen: result.squareMeterRate,
        squareMeterQuantity: result.squareMeters,
        contractAmountYen: result.contractAmount,
      );
      await _offerLinkMerge(item);
      if (_canAdminister) await _resolveConflicts(item.id);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(SkoLanguageController.tr("契約設定を保存しました")),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("契約設定を保存できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
  }

  Future<void> _deleteCompany(TradeCompanyRecord item) async {
    if (_repository == null) return;
    final both = item.tradeRole == 'both';
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => TradeCompanyDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("会社を削除しますか？")),
        content: CompanyLogoText113(
          both
              ? SkoLanguageController.trParams(
                  "{value0} は取引会社・協力会社の両方に登録されています。削除すると両方の一覧から消え、契約設定も削除されます。",
                  {"value0": item.name},
                )
              : SkoLanguageController.trParams(
                  "{value0} を削除します。関連する契約設定も削除されます。",
                  {"value0": item.name},
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: CompanyLogoText113(SkoLanguageController.tr("キャンセル")),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: CompanyLogoText113(SkoLanguageController.tr("削除する")),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final deleted = await _repository.deleteCompany(item.id);
      await _load();
      if (!mounted) return;
      final stillExists = _items.any((value) => value.id == item.id);
      if (!deleted || stillExists) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(
              SkoLanguageController.tr("会社を削除できませんでした。参照中のデータを確認してください。"),
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(SkoLanguageController.tr("会社を削除しました")),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Bad state: ', '');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: CompanyLogoText113(message)));
    }
  }

  static String _yen(int value) => '¥${value.toString()}';

  static String _number(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  Future<void> _offerLinkMerge(TradeCompanyRecord item) async {
    // Linking is explicit and requires the other company's approval.
    // Saving contact or contract information never initiates a merge.
  }

  Future<void> _resolveConflicts(
    String tradeCompanyId, {
    bool revise = false,
  }) async {
    final repository = _repository;
    if (repository == null) return;
    final conflicts = await repository.calculationConflicts(tradeCompanyId);

    final choices = conflicts
        .where(
          (item) =>
              item.outputType != 'payment_certificate' &&
              (revise || (item.conflict && item.selectedSource == null)),
        )
        .toList(growable: false);
    if (revise && choices.isEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.tr("変更できる現場の請求書・給与の計算元がありません。"),
          ),
        ),
      );
    }
    for (final conflict in choices) {
      if (!mounted) return;
      final source = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => TradeCompanyDialog(
          title: CompanyLogoText113(
            revise
                ? SkoLanguageController.tr("計算元を確認・変更")
                : SkoLanguageController.tr("計算設定が重複しています"),
          ),
          content: CompanyLogoText113(
            SkoLanguageController.trParams(
              "{value0} の {value1} について、現在の選択：{value2}\n管理現場：{value3} / 会社契約：{value4}\n\n計算に使う設定を選んでください。",
              {
                "value0": conflict.siteName,
                "value1": SkoLanguageController.tr(conflict.outputLabel),
                "value2": conflict.selectedSource == 'trade_company'
                    ? SkoLanguageController.tr("会社契約")
                    : conflict.selectedSource == 'site'
                    ? SkoLanguageController.tr("管理現場")
                    : SkoLanguageController.tr("未選択（管理現場）"),
                "value3": conflict.siteSettingConfigured
                    ? SkoLanguageController.tr("設定済み")
                    : SkoLanguageController.tr("未設定"),
                "value4": conflict.tradeCompanySettingConfigured
                    ? SkoLanguageController.tr("設定済み")
                    : SkoLanguageController.tr("未設定"),
              },
            ),
          ),
          actions: [
            if (revise)
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: CompanyLogoText113(SkoLanguageController.tr("変更しない")),
              ),
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop('site'),
              child: CompanyLogoText113(SkoLanguageController.tr("管理現場の設定を使う")),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop('trade_company'),
              child: CompanyLogoText113(
                widget.mode == TradeCompanyPageMode.customer
                    ? SkoLanguageController.tr("取引会社の契約を使う")
                    : SkoLanguageController.tr("協力会社の契約を使う"),
              ),
            ),
          ],
        ),
      );
      if (source == null) continue;
      await repository.selectCalculationSource(
        siteId: conflict.siteId,
        outputType: conflict.outputType,
        tradeCompanyId: tradeCompanyId,
        source: source,
      );
    }
  }

  String _linkLabel(String value) => switch (value) {
    'linked' when widget.unified => SkoLanguageController.tr('連携済み'),
    _ when widget.unified => SkoLanguageController.tr('仮登録'),
    'linked' => SkoLanguageController.tr('SKO連携済み'),
    'merge_pending' => SkoLanguageController.tr('統合確認待ち'),
    _ => SkoLanguageController.tr('連携なし'),
  };

  String _contractLabel(String value) => switch (value) {
    'daily' => SkoLanguageController.tr('1日単価'),
    'monthly' => SkoLanguageController.tr('月単価'),
    'square_meter' => SkoLanguageController.tr('平米単価'),
    'contract' => SkoLanguageController.tr('請負'),
    _ => SkoLanguageController.tr('契約未設定'),
  };
}

enum _CompanyAction {
  monthlyDocuments,
  allowance,
  details,
  editRole,
  shared,
  relationship,
  edit,
  siteDefault,
  contract,
  delete,
  source,
  invite,
  acceptance,
  order,
  receivedDocuments,
}

class _CompanyDraft {
  const _CompanyDraft({
    required this.name,
    required this.postalCode,
    required this.address,
    required this.phone,
    required this.email,
    required this.corporateNumber,
    required this.notes,
    required this.representativeName,
    required this.representativePhone,
  });

  final String name;
  final String postalCode;
  final String address;
  final String phone;
  final String email;
  final String corporateNumber;
  final String notes;
  final String representativeName;
  final String representativePhone;
}

class _CompanyRegistrationDialog extends StatefulWidget {
  const _CompanyRegistrationDialog({
    required this.title,
    required this.onSave,
    this.initial,
  });
  final Future<String> Function(_CompanyDraft draft) onSave;
  final String title;
  final TradeCompanyRecord? initial;

  @override
  State<_CompanyRegistrationDialog> createState() =>
      _CompanyRegistrationDialogState();
}

class _CompanyRegistrationDialogState
    extends State<_CompanyRegistrationDialog> {
  bool _saving = false;
  String? _savedId;
  String? _error;
  late final TextEditingController _name;
  late final TextEditingController _postalCode;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _corporateNumber;
  late final TextEditingController _notes;
  late final TextEditingController _representativeName;
  late final TextEditingController _representativePhone;

  @override
  void initState() {
    super.initState();
    final item = widget.initial;
    _name = TextEditingController(text: item?.name ?? '');
    _postalCode = TextEditingController(text: item?.postalCode ?? '');
    _address = TextEditingController(text: item?.address ?? '');
    _phone = TextEditingController(text: item?.phone ?? '');
    _email = TextEditingController(text: item?.email ?? '');
    _corporateNumber = TextEditingController(text: item?.corporateNumber ?? '');
    _notes = TextEditingController(text: item?.notes ?? '');
    _representativeName = TextEditingController(
      text: item?.representativeName ?? '',
    );
    _representativePhone = TextEditingController(
      text: item?.representativePhone ?? '',
    );
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _postalCode,
      _address,
      _phone,
      _email,
      _corporateNumber,
      _notes,
      _representativeName,
      _representativePhone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _savedId != null) return;
    if (_name.text.trim().isEmpty) {
      setState(() => _error = '会社名を入力してください。');
      return;
    }
    final draft = _CompanyDraft(
      name: _name.text.trim(),
      postalCode: _postalCode.text.trim(),
      address: _address.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      corporateNumber: _corporateNumber.text.trim(),
      notes: _notes.text.trim(),
      representativeName: _representativeName.text.trim(),
      representativePhone: _representativePhone.text.trim(),
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = await widget.onSave(draft);
      if (!mounted) return;
      if (id.isEmpty) throw StateError('保存結果を確認できません。');
      setState(() => _savedId = id);
    } catch (error) {
      if (mounted) {
        setState(() => _error = '保存できませんでした。入力を確認して再試行してください。 $error');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return PopScope(
      canPop: !_saving && _savedId == null,
      child: TradeCompanyFormPage(
        title: CompanyLogoText113(
          _savedId != null
              ? (widget.initial == null
                    ? SkoLanguageController.tr("登録しました")
                    : SkoLanguageController.tr("更新しました"))
              : (widget.initial == null
                    ? SkoLanguageController.trParams("{value0}を登録", {
                        "value0": widget.title,
                      })
                    : SkoLanguageController.trParams("{value0}を編集", {
                        "value0": widget.title,
                      })),
        ),
        content: _savedId != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 48),
                  const SizedBox(height: 12),
                  CompanyLogoText113(
                    SkoLanguageController.trParams(
                      widget.initial == null
                          ? '{company}の会社情報を登録しました。'
                          : '{company}の会社情報を更新しました。',
                      {'company': _name.text.trim()},
                    ),
                  ),
                  const SizedBox(height: 8),
                  CompanyLogoText113(
                    SkoLanguageController.tr("一覧で保存した内容を確認できます。"),
                  ),
                ],
              )
            : AbsorbPointer(
                absorbing: _saving,
                child: SizedBox(
                  width: 460,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: CompanyLogoText113(
                              SkoLanguageController.trError(_error!),
                              key: const ValueKey('company-save-error'),
                            ),
                          ),
                        TextField(
                          enabled: !_saving,
                          controller: _name,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("会社名 *"),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          enabled: !_saving,
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("電話番号"),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          enabled: !_saving,
                          controller: _postalCode,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("郵便番号"),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          enabled: !_saving,
                          controller: _address,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("住所"),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          enabled: !_saving,
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("メール"),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          enabled: !_saving,
                          controller: _corporateNumber,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("法人番号"),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          enabled: !_saving,
                          controller: _representativeName,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("代表者氏名"),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          enabled: !_saving,
                          controller: _representativePhone,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("代表者電話番号"),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          enabled: !_saving,
                          controller: _notes,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("備考"),
                          ),
                        ),
                        const SizedBox(height: 10),
                        CompanyLogoText113(
                          SkoLanguageController.tr(
                            "SKO連携は必須ではありません。連携なしのまま請求書・支払証明書用の会社として利用できます。",
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        actions: _savedId != null
            ? [
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(_savedId),
                  child: CompanyLogoText113(SkoLanguageController.tr("一覧で確認")),
                ),
              ]
            : [
                TextButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: CompanyLogoText113(SkoLanguageController.tr("キャンセル")),
                ),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: CompanyLogoText113(
                    _saving
                        ? (widget.initial == null
                              ? SkoLanguageController.tr("登録中…")
                              : SkoLanguageController.tr("更新中…"))
                        : (widget.initial == null
                              ? SkoLanguageController.tr("登録")
                              : SkoLanguageController.tr("保存")),
                  ),
                ),
              ],
      ),
    );
  }
}

class _ContractDraft {
  const _ContractDraft({
    required this.method,
    required this.dailyRate,
    required this.monthlyRate,
    required this.squareMeterRate,
    required this.squareMeters,
    required this.contractAmount,
  });

  final String method;
  final int dailyRate;
  final int monthlyRate;
  final int squareMeterRate;
  final double squareMeters;
  final int contractAmount;
}

class _ContractDialog extends StatefulWidget {
  const _ContractDialog({required this.item});
  final TradeCompanyRecord item;

  @override
  State<_ContractDialog> createState() => _ContractDialogState();
}

class _ContractDialogState extends State<_ContractDialog> {
  late String _method;
  late final TextEditingController _daily;
  late final TextEditingController _monthly;
  late final TextEditingController _squareRate;
  late final TextEditingController _squareMeters;
  late final TextEditingController _contract;

  @override
  void initState() {
    super.initState();
    _method = widget.item.contractMethod;
    _daily = TextEditingController(text: widget.item.dailyRateYen.toString());
    _monthly = TextEditingController(
      text: widget.item.monthlyRateYen.toString(),
    );
    _squareRate = TextEditingController(
      text: widget.item.squareMeterUnitPriceYen.toString(),
    );
    _squareMeters = TextEditingController(
      text: _number(widget.item.squareMeterQuantity),
    );
    _contract = TextEditingController(
      text: widget.item.contractAmountYen.toString(),
    );
  }

  @override
  void dispose() {
    for (final controller in [
      _daily,
      _monthly,
      _squareRate,
      _squareMeters,
      _contract,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return TradeCompanyFormPage(
      title: CompanyLogoText113(widget.item.name),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: CompanyLogoText113(
                  widget.item.linkStatus == 'linked'
                      ? SkoLanguageController.tr("SKO連携済み")
                      : SkoLanguageController.tr("SKO連携なし"),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _method,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr("契約方式"),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'none',
                    child: CompanyLogoText113(SkoLanguageController.tr("未設定")),
                  ),
                  DropdownMenuItem(
                    value: 'daily',
                    child: CompanyLogoText113(SkoLanguageController.tr("1日単価")),
                  ),
                  DropdownMenuItem(
                    value: 'monthly',
                    child: CompanyLogoText113(SkoLanguageController.tr("月単価")),
                  ),
                  DropdownMenuItem(
                    value: 'square_meter',
                    child: CompanyLogoText113(SkoLanguageController.tr("平米単価")),
                  ),
                  DropdownMenuItem(
                    value: 'contract',
                    child: CompanyLogoText113(SkoLanguageController.tr("請負")),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _method = value ?? _method),
              ),
              const SizedBox(height: 12),
              if (_method == 'daily')
                _MoneyField(controller: _daily, label: '1日単価'),
              if (_method == 'monthly')
                _MoneyField(controller: _monthly, label: '月単価'),
              if (_method == 'square_meter') ...[
                _MoneyField(controller: _squareRate, label: '平米単価'),
                const SizedBox(height: 10),
                TextField(
                  controller: _squareMeters,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("平米数"),
                  ),
                ),
              ],
              if (_method == 'contract')
                _MoneyField(controller: _contract, label: '請負金額'),
              const SizedBox(height: 12),
              CompanyLogoText113(
                SkoLanguageController.tr(
                  "管理現場にも金額設定がある場合は、保存後にどちらを計算へ使うか選択画面を表示します。",
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: CompanyLogoText113(SkoLanguageController.tr("キャンセル")),
        ),
        FilledButton(
          onPressed: () {
            final squareRate = int.tryParse(_squareRate.text) ?? 0;
            final squareMeters = double.tryParse(_squareMeters.text) ?? 0;
            if (_method == 'square_meter' &&
                (squareRate <= 0 || squareMeters <= 0)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: CompanyLogoText113(
                    SkoLanguageController.tr("平米単価と平米数を入力してください"),
                  ),
                ),
              );
              return;
            }
            Navigator.of(context).pop(
              _ContractDraft(
                method: _method,
                dailyRate: int.tryParse(_daily.text) ?? 0,
                monthlyRate: int.tryParse(_monthly.text) ?? 0,
                squareMeterRate: squareRate,
                squareMeters: squareMeters,
                contractAmount: int.tryParse(_contract.text) ?? 0,
              ),
            );
          },
          child: CompanyLogoText113(SkoLanguageController.tr("保存")),
        ),
      ],
    );
  }

  static String _number(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }
}

class _MoneyField extends StatelessWidget {
  const _MoneyField({required this.controller, required this.label});
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: SkoLanguageController.tr(label)),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CompanyLogoText113(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: CompanyLogoText113(SkoLanguageController.tr("再読み込み")),
            ),
          ],
        ),
      ),
    );
  }
}

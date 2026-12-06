import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/company_data_transfer.dart';
import '../attendance/attendance_protected_routes.dart';
import '../notifications/notification_bell.dart';
import '../../international/language_controller.dart';
import '../common/data_date_labels.dart';
import '../qualifications/qualification_send_page.dart';
import 'employee_personnel_detail_page.dart';
import 'employee_personnel_print_page.dart';
import 'member_permission_page.dart';
import 'personnel_bundle_send_page.dart';
import 'personnel_export_page.dart';
import 'people_cloud_repository.dart';
import 'partner_company_bank_page.dart';
import 'people_page.dart';
import 'phone_display.dart';
import 'worker_document_send_page.dart';
import 'worker_personnel_approver_settings_page.dart';

class PeopleCloudPage extends StatefulWidget {
  const PeopleCloudPage({super.key, this.companyId, this.repositoryOverride});
  final String? companyId;
  @visibleForTesting
  final PeopleCloudRepository? repositoryOverride;

  @override
  State<PeopleCloudPage> createState() => _PeopleCloudPageState();
}

class _PeopleCloudPageState extends State<PeopleCloudPage> {
  late final _repository =
      widget.repositoryOverride ?? PeopleCloudRepository.maybeCreate();
  bool _openingPartnerBank = false;
  final _records = <PersonRecord>[];
  PersonnelPrivacySession? _privacy;
  String _query = '';
  PersonKind? _filter = PersonKind.employee;
  bool _retired = false;
  bool _loading = true;
  bool _canManagePeople = false;
  bool _canViewPeople = false;
  bool _canConfigurePersonnelApprovers = false;
  String _companyName = '';
  String? _error;
  bool _reloadOnResume = false;
  bool _refreshContactsOnResume = false;
  int _personReturnRead = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _privacy?.removeListener(_privacyChanged);
    _privacy?.dispose();
    super.dispose();
  }

  void _privacyChanged() {
    if (!mounted) return;
    final session = _privacy;
    setState(() {
      if (session?.revoked == true) {
        _records.clear();
        _canManagePeople = false;
        _canViewPeople = false;
      } else if (session?.snapshot == null) {
        if (session?.active == false) _refreshContactsOnResume = true;
        final basic = _records
            .map(
              (record) => PersonRecord.fromJson({
                ...record.toJson(),
                'phone': '',
                'email': '',
                'notes': '',
                'birthDate': '',
                'birthDateContractVersion': 0,
                'bloodType': '',
                'address': '',
                'emergencyName': '',
                'emergencyRelation': '',
                'emergencyPhone': '',
                'emergencyAddress': '',
                'familyComposition': '',
                'familyMembers': <dynamic>[],
              }),
            )
            .toList(growable: false);
        _records
          ..clear()
          ..addAll(basic);
        _canManagePeople = false;
        _canViewPeople = false;
      } else {
        _canManagePeople = session!.snapshot!.canManage;
        _canViewPeople = true;
      }
    });
    if (_refreshContactsOnResume &&
        session?.active == true &&
        session?.snapshot != null) {
      _refreshContactsOnResume = false;
      _refreshRoster(session!);
    }
    if (_reloadOnResume &&
        session?.active == true &&
        session?.snapshot != null) {
      _reloadOnResume = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
  }

  Future<void> _refreshRoster(PersonnelPrivacySession session) async {
    final repository = _repository;
    if (repository == null) return;
    final lease = session.epoch;
    try {
      final rows = await repository.loadAll(expectedCompany: session.company);
      session.verify(lease);
      if (!mounted || _privacy != session) return;
      setState(() {
        _records
          ..clear()
          ..addAll(
            rows.map(
              (row) => PersonRecord.fromJson({
                ...row,
                'birthDate': '',
                'birthDateContractVersion': 0,
                'bloodType': '',
                'address': '',
                'emergencyName': '',
                'emergencyRelation': '',
                'emergencyPhone': '',
                'emergencyAddress': '',
                'familyComposition': '',
                'familyMembers': <dynamic>[],
              }),
            ),
          );
      });
    } catch (_) {
      /* Keep scrubbed roster; never restore a stale response. */
    }
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Supabase接続が利用できません。';
      });
      return;
    }
    final actor = repository.actorId;
    try {
      final member = await repository.membership(companyId: widget.companyId);
      _privacy?.revoke();
      _privacy?.removeListener(_privacyChanged);
      _privacy?.dispose();
      final privacy = repository.privacySession(member.companyId);
      _privacy = privacy;
      privacy.addListener(_privacyChanged);
      privacy.start();
      if (!privacy.active) {
        _reloadOnResume = true;
        if (mounted) setState(() => _loading = false);
        return;
      }
      final values = await Future.wait([
        repository.loadAll(expectedCompany: member.companyId),
        repository.canManagePeople(companyId: member.companyId),
        repository.companyName(companyId: member.companyId),
        repository.canConfigurePersonnelApprovers(companyId: member.companyId),
        repository.canViewPeople(companyId: member.companyId),
      ]);
      if (actor == null || repository.actorId != actor) {
        throw StateError('ログイン情報が変更されました。再読み込みしてください。');
      }
      final rows = values[0] as List<Map<String, dynamic>>;
      final loaded = rows
          .map(
            (row) => PersonRecord.fromJson({
              ...row,
              'birthDate': '',
              'birthDateContractVersion': 0,
              'bloodType': '',
              'address': '',
              'emergencyName': '',
              'emergencyRelation': '',
              'emergencyPhone': '',
              'emergencyAddress': '',
              'familyComposition': '',
              'familyMembers': <dynamic>[],
            }),
          )
          .toList();
      if (!mounted || _privacy != privacy || privacy.revoked || !privacy.active) {
        return;
      }
      setState(() {
        _records
          ..clear()
          ..addAll(loaded);
        _canManagePeople = values[1] as bool;
        _companyName = values[2] as String;
        _canConfigurePersonnelApprovers = values[3] as bool;
        _canViewPeople = values[4] as bool;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _records.clear();
        _canManagePeople = false;
        _canViewPeople = false;
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _refreshAfterPersonReturn(
    PersonnelPrivacySession? session,
  ) async {
    final repository = _repository;
    if (!mounted ||
        session == null ||
        _privacy != session ||
        repository == null) {
      return;
    }
    final request = ++_personReturnRead;
    setState(() {
      _records.clear();
      _canManagePeople = false;
      _canViewPeople = false;
      _canConfigurePersonnelApprovers = false;
      _loading = true;
      _error = null;
    });
    try {
      if (widget.companyId != null && widget.companyId != session.company) {
        session.revoke();
        throw const PersonnelScopeChanged();
      }
      await session.read();
      final lease = session.epoch;
      final rows = await repository.loadAll(expectedCompany: session.company);
      await session.read();
      session.verify(lease);
      if (widget.companyId != null && widget.companyId != session.company) {
        session.revoke();
        throw const PersonnelScopeChanged();
      }
      if (!mounted || _privacy != session || request != _personReturnRead) {
        return;
      }
      setState(() {
        _records
          ..clear()
          ..addAll(
            rows.map(
              (row) => PersonRecord.fromJson({
                ...row,
                'birthDate': '',
                'birthDateContractVersion': 0,
                'bloodType': '',
                'address': '',
                'emergencyName': '',
                'emergencyRelation': '',
                'emergencyPhone': '',
                'emergencyAddress': '',
                'familyComposition': '',
                'familyMembers': <dynamic>[],
              }),
            ),
          );
        _canManagePeople = session.snapshot!.canManage;
        _canViewPeople = true;
        _canConfigurePersonnelApprovers = const [
          'owner',
          'admin',
        ].contains(session.snapshot!.role);
        _loading = false;
      });
    } catch (_) {
      if (!mounted || _privacy != session || request != _personReturnRead) {
        return;
      }
      setState(() {
        _records.clear();
        _canManagePeople = false;
        _canViewPeople = false;
        _loading = false;
        _error = '社員一覧を確認できません。再読み込みしてください。';
        _canConfigurePersonnelApprovers = false;
        if (!session.active && !session.revoked) _reloadOnResume = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final needle = _query.trim().toLowerCase();
    final filtered = _records.where((record) {
      final matchesKind = _retired
          ? !record.active && record.kind != PersonKind.partnerCompany
          : record.active && record.kind == _filter;
      final haystack = [
        record.name,
        record.companyName,
        record.phone,
        record.email,
        record.role,
        record.notes,
      ].join(' ').toLowerCase();
      return matchesKind && (needle.isEmpty || haystack.contains(needle));
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(SkoLanguageController.tr('社員')),
        actions: [
          const SkoNotificationBell(),
          IconButton(
            tooltip: SkoLanguageController.tr("出勤表一覧・まとめ印刷"),
            onPressed: _loading
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => attendanceWorkerListDestination(
                        companyName: _companyName,
                      ),
                    ),
                  ),
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr("A4横プレビュー確認後に送信"),
            onPressed: _loading || !_canManagePeople || _records.isEmpty
                ? null
                : () => _openExportWithScope(PersonnelExportOperation.send),
            icon: const Icon(Icons.send_outlined),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr("A4横プレビュー・印刷"),
            onPressed: _loading || !_canManagePeople || _records.isEmpty
                ? null
                : () => _openExportWithScope(PersonnelExportOperation.print),
            icon: const Icon(Icons.print_outlined),
          ),
          if (_canConfigurePersonnelApprovers)
            IconButton(
              tooltip: SkoLanguageController.tr("社員個人情報の承認者設定"),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const WorkerPersonnelApproverSettingsPage(),
                ),
              ),
              icon: const Icon(Icons.verified_user_outlined),
            ),
          if (_canManagePeople)
            IconButton(
              tooltip: SkoLanguageController.tr("利用者の権限設定"),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MemberPermissionPage()),
              ),
              icon: const Icon(Icons.manage_accounts_outlined),
            ),
          IconButton(
            tooltip: SkoLanguageController.tr('再読み込み'),
            onPressed: _loading
                ? null
                : () {
                    setState(() => _loading = true);
                    _load();
                  },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading || !_canManagePeople ? null : _add,
        icon: const Icon(Icons.person_add_alt_1),
        label: CompanyLogoText113(SkoLanguageController.tr('新規登録')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: SkoLanguageController.isEnglish
                      ? 'Search by name, company, phone, etc.'
                      : SkoLanguageController.tr("氏名・会社名・電話番号などで検索"),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final kind in PersonKind.values) ...[
                    ChoiceChip(
                      label: CompanyLogoText113(kind.label),
                      selected: !_retired && _filter == kind,
                      onSelected: (_) => setState(() {
                        _filter = kind;
                        _retired = false;
                      }),
                    ),
                    const SizedBox(width: 8),
                  ],
                  ChoiceChip(
                    label: CompanyLogoText113(SkoLanguageController.tr("退職者")),
                    selected: _retired,
                    onSelected: (_) => setState(() => _retired = true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _ErrorState(message: _error!, onRetry: _load)
                  : filtered.isEmpty
                  ? Center(child: CompanyLogoText113(SkoLanguageController.tr('登録はまだありません')))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final record = filtered[index];
                        final subtitleParts = <String>[
                          record.kind.label,
                          if (record.kind == PersonKind.employee)
                            record.employeeCategoryName.isNotEmpty
                                ? record.employeeCategoryName
                                : '区分未設定',
                          if (record.companyName.isNotEmpty) record.companyName,
                          if (record.role.isNotEmpty) record.role,
                        ];
                        return PeopleDirectoryEntry93(
                          record: record,
                          subtitle: subtitleParts.join(' / '),
                          canView: _canViewPeople,
                          onCall: () => _callPhone(record.phone),
                          onDetails: !_canViewPeople
                              ? null
                              : () async {
                                  if (record.kind ==
                                      PersonKind.partnerCompany) {
                                    _showDetails(record);
                                    return;
                                  }
                                  final id = record.id, kind = record.kind;
                                  final session = _privacy,
                                      repository = _repository;
                                  final displayCompany = _companyName;
                                  final canManage = _canManagePeople,
                                      canView = _canViewPeople;
                                  await Navigator.of(context).push<void>(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          EmployeePersonnelDetailPage(
                                            record: PersonRecord(
                                              id: id,
                                              kind: kind,
                                              name: '',
                                            ),
                                            privacySession: session,
                                            allEmployees: const [],
                                            companyName: displayCompany,
                                            canManage: canManage,
                                            canViewFamily: canView,
                                            portraitLoader: () =>
                                                repository!.downloadPortrait(
                                                  id,
                                                  companyId: session!.company,
                                                ),
                                          ),
                                    ),
                                  );
                                  await _refreshAfterPersonReturn(session);
                                },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add() async {
    final session = _privacy;
    if (session == null) return;
    final draft = await Navigator.of(context).push<PersonRecord>(
      MaterialPageRoute(
        builder: (_) => PersonnelPrivacyView(
          session: session,
          builder: (context, _) => session.snapshot?.canManage == true
              ? const PersonFormPage()
              : Center(child: CompanyLogoText113(SkoLanguageController.tr("登録権限を確認できません。"))),
        ),
      ),
    );
    if (draft == null || _repository == null) return;
    try {
      if (_privacy != session) throw const PersonnelScopeChanged();
      await session.read(forExport: true);
      if (!mounted || _privacy != session) throw const PersonnelScopeChanged();
      final row = await _repository.insert(
        draft.toJson(),
        expectedCompany: session.company,
      );
      final saved = PersonRecord.fromJson(row);
      if (!mounted) return;
      setState(() => _records.insert(0, saved));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("クラウドに登録しました"))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("登録できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
  }

  Future<void> _openPartnerBank(
    PersonRecord record,
    PersonnelPrivacySession session,
    int lease,
    NavigatorState rootNavigator,
  ) async {
    if (_openingPartnerBank) return;
    final repository = _repository;
    final company = session.company, actor = session.actor;
    if (repository == null ||
        record.kind != PersonKind.partnerCompany ||
        !record.active) {
      return;
    }
    _openingPartnerBank = true;
    void check() {
      session.verify(lease);
      if (!mounted ||
          _privacy != session ||
          session.company != company ||
          actor == null ||
          repository.actorId != actor ||
          session.snapshot?.canManage != true) {
        throw const PersonnelScopeChanged();
      }
    }

    try {
      check();
      await session.read();
      check();
      final rows = await repository.loadAll(expectedCompany: company);
      check();
      final targets = rows
          .where(
            (row) =>
                row['id']?.toString() == record.id &&
                row['kind'] == 'partnerCompany' &&
                row['active'] == true,
          )
          .toList(growable: false);
      if (targets.length != 1 || !rootNavigator.mounted) {
        throw const PersonnelScopeChanged();
      }
      final target = PersonRecord.fromJson(targets.single);
      await rootNavigator.push<bool>(
        MaterialPageRoute(
          builder: (_) => PersonnelPrivacyView(
            session: session,
            builder: (context, _) {
              if (session.epoch != lease ||
                  session.revoked ||
                  !session.active ||
                  session.snapshot?.canManage != true ||
                  repository.actorId != actor) {
                return Center(
                  child: CompanyLogoText113(SkoLanguageController.tr("対象と管理権限を再確認してください。")),
                );
              }
              return PartnerCompanyBankPage(
                privacySession: session,
                expectedCompany: company,
                partnerCompanyId: target.id,
                partnerName: target.name,
              );
            },
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(SkoLanguageController.tr("対象と管理権限を再確認してください。")),
          ),
        );
      }
    } finally {
      _openingPartnerBank = false;
    }
  }

  void _showDetails(PersonRecord record) {
    final session = _privacy;
    if (session == null) return;
    final lease = session.epoch;
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    showTaskSheetPage<void>(
      pageTitle: SkoLanguageController.isEnglish
          ? "Registration details"
          : "登録内容の詳細",
      context: context,
      bodyLayout: TaskPageBodyLayout.adaptive,
      showDragHandle: true,
      builder: (sheetContext) => PersonnelPrivacyView(
        session: session,
        builder: (context, _) => session.snapshot?.canManage != true
            ? Center(child: CompanyLogoText113(SkoLanguageController.tr("表示権限を確認できません。")))
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CompanyLogoText113(
                        record.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      CompanyLogoText113(
                        SkoLanguageController.trParams("区分: {value0}", {
                          "value0": record.kind.label,
                        }),
                      ),
                      if (record.companyName.isNotEmpty)
                        CompanyLogoText113(
                          SkoLanguageController.trParams("会社: {value0}", {
                            "value0": record.companyName,
                          }),
                        ),
                      if (record.role.isNotEmpty)
                        CompanyLogoText113(
                          SkoLanguageController.trParams("役割・職種: {value0}", {
                            "value0": record.role,
                          }),
                        ),
                      if (_canViewPeople && record.phone.isNotEmpty)
                        TextButton.icon(
                          onPressed: () => _callPhone(record.phone),
                          icon: const Icon(Icons.phone_outlined),
                          label: CompanyLogoText113(
                            SkoLanguageController.trParams("電話: {value0}", {
                              "value0": domesticPhoneDisplay(record.phone),
                            }),
                          ),
                        ),
                      if (record.email.isNotEmpty)
                        CompanyLogoText113(
                          SkoLanguageController.trParams("メール: {value0}", {
                            "value0": record.email,
                          }),
                        ),
                      if (record.notes.isNotEmpty)
                        CompanyLogoText113(
                          SkoLanguageController.trParams("備考: {value0}", {
                            "value0": record.notes,
                          }),
                        ),
                      for (final label in DataDateLabels.labels(
                        createdAt: record.createdAt,
                        updatedAt: record.updatedAt,
                      ))
                        CompanyLogoText113(label),
                      const SizedBox(height: 16),
                      if (record.kind != PersonKind.partnerCompany) ...[
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _openPersonExport(record);
                          },
                          icon: const Icon(Icons.ios_share_outlined),
                          label: CompanyLogoText113(SkoLanguageController.tr('送信・印刷')),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (record.kind == PersonKind.partnerCompany &&
                          _canManagePeople)
                        OutlinedButton.icon(
                          key: const Key('partner-company-bank-entry'),
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            _openPartnerBank(
                              record,
                              session,
                              lease,
                              rootNavigator,
                            );
                          },
                          icon: const Icon(Icons.account_balance_outlined),
                          label: CompanyLogoText113(SkoLanguageController.tr('銀行口座')),
                        ),
                      if (_canManagePeople)
                        OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.pop(sheetContext);
                            await _delete(record);
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: CompanyLogoText113(SkoLanguageController.tr('削除')),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _openExportWithScope(PersonnelExportOperation operation) async {
    final employees = _records
        .where((record) => record.kind != PersonKind.partnerCompany)
        .toList(growable: false);
    if (employees.isEmpty || !mounted) return;

    final all = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.groups_2_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr('社員一覧')),
              subtitle: CompanyLogoText113(SkoLanguageController.tr("全社員をA4横向きでプレビュー")),
              onTap: () => Navigator.pop(sheetContext, true),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: CompanyLogoText113(SkoLanguageController.tr('個別')),
              subtitle: CompanyLogoText113(SkoLanguageController.tr("社員を1名選んでA4横向きでプレビュー")),
              onTap: () => Navigator.pop(sheetContext, false),
            ),
          ],
        ),
      ),
    );
    if (all == null || !mounted) return;

    if (all) {
      await _openExport(operation);
      return;
    }

    final selected = await showModalBottomSheet<PersonRecord>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.72,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            itemCount: employees.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (_, index) {
              final record = employees[index];
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: CompanyLogoText113(record.name),
                subtitle: CompanyLogoText113(
                  [
                    record.kind.label,
                    if (record.role.trim().isNotEmpty) record.role,
                  ].join(' / '),
                ),
                onTap: () => Navigator.pop(sheetContext, record),
              );
            },
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    await _openExport(operation, initialRecord: selected);
  }

  Future<void> _openExport(
    PersonnelExportOperation operation, {
    PersonRecord? initialRecord,
  }) async {
    final records = initialRecord == null
        ? _records
              .where((record) => record.kind != PersonKind.partnerCompany)
              .toList(growable: false)
        : [initialRecord];
    if (records.isEmpty || !mounted) return;
    final workerIds = records.map((record) => record.id).toSet();
    final previewRecords = records
        .map(
          (record) => PersonRecord(id: record.id, kind: record.kind, name: ''),
        )
        .toList(growable: false);
    final session = _privacy, displayCompany = _companyName;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => EmployeePersonnelPrintPage(
          companyName: displayCompany,
          privacySession: session,
          records: previewRecords,
          action: operation == PersonnelExportOperation.send
              ? EmployeePersonnelPreviewAction.send
              : EmployeePersonnelPreviewAction.print,
          onConfirmSend: operation == PersonnelExportOperation.send
              ? (previewContext) async {
                  await Navigator.of(previewContext).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => PersonnelBundleSendPage(
                        workerIds: workerIds,
                        privacySession: session,
                      ),
                    ),
                  );
                }
              : null,
        ),
      ),
    );
  }

  Future<void> _openPersonExport(PersonRecord record) async {
    final operation = await showModalBottomSheet<PersonnelExportOperation>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.send_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr('親会社に送る')),
              subtitle: CompanyLogoText113(
                SkoLanguageController.tr("送信内容を選び、送信先を確認してから確定します"),
              ),
              onTap: () =>
                  Navigator.pop(sheetContext, PersonnelExportOperation.send),
            ),
            ListTile(
              leading: const Icon(Icons.print_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr('印刷')),
              subtitle: CompanyLogoText113(SkoLanguageController.tr("印刷内容を確認してから印刷画面を開きます")),
              onTap: () =>
                  Navigator.pop(sheetContext, PersonnelExportOperation.print),
            ),
          ],
        ),
      ),
    );
    if (operation == null || !mounted) return;

    if (operation == PersonnelExportOperation.print) {
      await _openExport(operation, initialRecord: record);
      return;
    }

    final kind = await showModalBottomSheet<TransferPayloadKind>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.person_pin_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr('一式')),
              subtitle: CompanyLogoText113(SkoLanguageController.tr("基本情報＋資格＋元請向け書類")),
              onTap: () => Navigator.pop(
                sheetContext,
                TransferPayloadKind.personnelBundle,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr('資格のみ')),
              onTap: () => Navigator.pop(
                sheetContext,
                TransferPayloadKind.qualificationsOnly,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr('書類のみ')),
              onTap: () => Navigator.pop(
                sheetContext,
                TransferPayloadKind.documentsOnly,
              ),
            ),
          ],
        ),
      ),
    );
    if (kind == null || !mounted) return;

    final workerIds = <String>{record.id};
    final page = switch (kind) {
      TransferPayloadKind.personnelBundle => PersonnelBundleSendPage(
        workerIds: workerIds,
        privacySession: _privacy,
      ),
      TransferPayloadKind.qualificationsOnly => QualificationSendPage(
        workerIds: workerIds,
      ),
      TransferPayloadKind.documentsOnly => WorkerDocumentSendPage(
        workerIds: workerIds,
      ),
    };
    await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _callPhone(String phone) async {
    final session = _privacy;
    if (session == null) return;
    try {
      await session.read();
      session.verify(session.epoch);
    } catch (_) {
      return;
    }
    if (!mounted || _privacy != session) return;
    final domestic = domesticPhoneDisplay(phone);
    final dial = domestic.replaceAll(RegExp(r'[^0-9+]'), '');
    if (dial.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: dial);
    if (!await launchUrl(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("電話を開始できませんでした"))),
      );
    }
  }

  Future<void> _delete(PersonRecord record) async {
    final repository = _repository;
    if (repository == null) return;
    try {
      await repository.delete(record.toJson());
      if (!mounted) return;
      setState(() => _records.removeWhere((item) => item.id == record.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("削除しました"))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("削除できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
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
            const Icon(Icons.cloud_off_outlined, size: 42),
            const SizedBox(height: 12),
            CompanyLogoText113(SkoLanguageController.tr('クラウドデータを読み込めませんでした')),
            const SizedBox(height: 8),
            CompanyLogoText113(
              SkoLanguageController.trError(message),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: CompanyLogoText113(SkoLanguageController.tr('再試行')),
            ),
          ],
        ),
      ),
    );
  }
}

/// The directory row only presents actions. Its parent owns scoped navigation
/// and the independently re-authorized phone operation.
class PeopleDirectoryEntry93 extends StatelessWidget {
  const PeopleDirectoryEntry93({
    super.key,
    required this.record,
    required this.subtitle,
    required this.canView,
    required this.onDetails,
    required this.onCall,
  });
  final PersonRecord record;
  final String subtitle;
  final bool canView;
  final VoidCallback? onDetails;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final detailLabel = SkoLanguageController.isEnglish
        ? 'View details'
        : '詳細を見る';
    final callLabel = SkoLanguageController.isEnglish ? 'Call' : '電話する';
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.tonal(
              key: ValueKey('people-detail-button93-${record.id}'),
              onPressed: canView ? onDetails : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    record.kind == PersonKind.partnerCompany
                        ? Icons.business_outlined
                        : Icons.person_outline,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CompanyLogoText113.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: record.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: '  $detailLabel'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            if (subtitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: CompanyLogoText113(subtitle),
              ),
            if (canView && record.phone.isNotEmpty)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  key: ValueKey('people-call-button93-${record.id}'),
                  onPressed: onCall,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  icon: const Icon(Icons.phone_outlined),
                  label: CompanyLogoText113(
                    '$callLabel  ${domesticPhoneDisplay(record.phone)}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

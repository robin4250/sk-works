import '../../branding/company_logo_text113.dart';
import '../../international/language_controller.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'employee_personnel_edit_page.dart';
import 'employee_bank_account_section.dart';
import 'employee_portrait_registration_page.dart';
import '../auth/secondary_protected_page.dart';
import 'employee_retirement_page.dart';
import 'employee_personnel_print_page.dart';
import 'people_page.dart';
import 'people_cloud_repository.dart';
import 'personnel_bundle_send_page.dart';
import 'phone_display.dart';

class EmployeePersonnelDetailPage extends StatelessWidget {
  const EmployeePersonnelDetailPage({
    super.key,
    required this.record,
    required this.allEmployees,
    required this.companyName,
    this.canManage = true,
    required this.canViewFamily,
    this.portraitLoader,
    this.portraitRegistrationBuilder,
    this.privacySession,
    bool privacyResolved = false,
  }) : _privacyResolved = privacyResolved;

  final PersonRecord record;
  final List<PersonRecord> allEmployees;
  final String companyName;
  final bool canManage;
  final bool canViewFamily;
  final Future<Uint8List?> Function()? portraitLoader;
  @visibleForTesting
  final Widget Function(PersonnelPrivacySession, String, String)?
  portraitRegistrationBuilder;
  final PersonnelPrivacySession? privacySession;
  final bool _privacyResolved;

  Future<bool?> _chooseScope(BuildContext context, String action) {
    return showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.groups_2_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr("社員一覧")),
              subtitle: CompanyLogoText113(
                SkoLanguageController.trParams("社員一覧を{value0}", {
                  "value0": action,
                }),
              ),
              onTap: () => Navigator.pop(sheetContext, true),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: CompanyLogoText113(SkoLanguageController.tr("個別")),
              subtitle: CompanyLogoText113(
                SkoLanguageController.trParams("{value0}さんだけを{value1}", {
                  "value0": record.name,
                  "value1": action,
                }),
              ),
              onTap: () => Navigator.pop(sheetContext, false),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _send(BuildContext context) async {
    final all = await _chooseScope(context, '送信');
    if (all == null || !context.mounted) return;
    final session = privacySession;
    final displayCompany = companyName;
    final targets = session == null
        ? (all ? allEmployees : [record])
        : (all ? allEmployees : [record])
              .map((row) => PersonRecord(id: row.id, kind: row.kind, name: ''))
              .toList(growable: false);
    final workerIds = targets.map((row) => row.id).toSet();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => EmployeePersonnelPrintPage(
          companyName: displayCompany,
          privacySession: session,
          records: targets,
          action: EmployeePersonnelPreviewAction.send,
          onConfirmSend: (previewContext) async {
            await Navigator.of(previewContext).push<bool>(
              MaterialPageRoute(
                builder: (_) => PersonnelBundleSendPage(
                  workerIds: workerIds,
                  privacySession: session,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _print(BuildContext context) async {
    final all = await _chooseScope(context, '印刷');
    if (all == null || !context.mounted) return;
    final session = privacySession;
    final displayCompany = companyName;
    final targets = session == null
        ? (all ? allEmployees : [record])
        : (all ? allEmployees : [record])
              .map((row) => PersonRecord(id: row.id, kind: row.kind, name: ''))
              .toList(growable: false);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => EmployeePersonnelPrintPage(
          companyName: displayCompany,
          privacySession: session,
          records: targets,
        ),
      ),
    );
  }

  void _edit(BuildContext context) {
    final session = privacySession;
    if (session == null) {
      Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => EmployeePersonnelEditPage(record: record),
        ),
      );
      return;
    }
    final id = record.id;
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PersonnelPrivacyView(
          session: session,
          builder: (context, rows) {
            final current = rows
                .where((row) => row['id']?.toString() == id)
                .toList(growable: false);
            if (session.snapshot?.canManage != true ||
                current.length != 1 ||
                current.single['personnelBasicOnly'] == true) {
              return Center(
                child: CompanyLogoText113(
                  SkoLanguageController.tr("編集権限を確認できません。"),
                ),
              );
            }
            return EmployeePersonnelEditPage(
              record: PersonRecord.fromJson(current.single),
              privacySession: session,
            );
          },
        ),
      ),
    );
  }

  Future<void> _retire(BuildContext context) async {
    final session = privacySession;
    if (session == null || !canManage || !record.active) return;
    try {
      await session.read(workerIds: {record.id});
      session.verify(session.epoch);
      if (session.snapshot?.canManage != true || !context.mounted) return;
      final retired = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PersonnelPrivacyView(
            session: session,
            builder: (context, rows) {
              final current = rows
                  .where((row) => row['id'] == record.id)
                  .toList();
              if (session.snapshot?.canManage != true ||
                  current.length != 1 ||
                  current.single['active'] != true) {
                return Center(
                  child: CompanyLogoText113(
                    SkoLanguageController.tr("対象または管理権限を確認できません。"),
                  ),
                );
              }
              return SecondaryProtectedPage(
                title: '退職手続き',
                child: EmployeeRetirementPage(
                  companyId: session.company,
                  workerId: record.id,
                  workerName: record.name,
                  privacySession: session,
                ),
              );
            },
          ),
        ),
      );
      await session.refresh();
      if (retired == true && context.mounted) Navigator.of(context).pop();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(
              SkoLanguageController.tr("対象と管理権限を再確認してください。"),
            ),
          ),
        );
      }
    }
  }

  Future<void> _callPhone(BuildContext context, String phone) async {
    final session = privacySession;
    if (session != null) {
      try {
        await session.read(workerIds: {record.id});
        session.verify(session.epoch);
      } catch (_) {
        return;
      }
    }
    if (!context.mounted) return;
    final domestic = domesticPhoneDisplay(phone);
    final dial = domestic.replaceAll(RegExp(r'[^0-9+]'), '');
    if (dial.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: dial);
    if (!await launchUrl(uri) && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.tr("電話を開始できませんでした"),
          ),
        ),
      );
    }
  }

  Future<void> _openGoogleMap(BuildContext context, String address) async {
    final query = address.trim();
    if (query.isEmpty) return;
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.tr("Googleマップを開けませんでした"),
          ),
        ),
      );
    }
  }

  TableRow _contactRow(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback? onTap,
  }) => _dataRow(context, label, value, onTap: onTap, icon: icon);

  TableRow _dataRow(
    BuildContext context,
    String label,
    String value, {
    VoidCallback? onTap,
    IconData? icon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return TableRow(
      children: [
        TableCell(
          verticalAlignment: TableCellVerticalAlignment.fill,
          child: ColoredBox(
            color: scheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: CompanyLogoText113(SkoLanguageController.tr(label)),
            ),
          ),
        ),
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: CompanyLogoText113(
                    value.trim().isEmpty
                        ? SkoLanguageController.tr('未登録')
                        : value,
                    style: TextStyle(
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                      color: onTap == null ? null : scheme.primary,
                      decoration: onTap == null
                          ? null
                          : TextDecoration.underline,
                    ),
                  ),
                ),
                if (onTap != null && icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(icon, size: 18, color: scheme.primary),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _informationTable(
    BuildContext context,
    String title,
    String english,
    List<TableRow> rows,
  ) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: CompanyLogoText113(
            SkoLanguageController.isEnglish ? english : title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Table(
            columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(2)},
            border: TableBorder.symmetric(
              inside: BorderSide(color: Theme.of(context).dividerColor),
            ),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: rows,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final session = privacySession;
    if (session != null && !_privacyResolved) {
      return PersonnelPrivacyView(
        session: session,
        builder: (context, raw) {
          final current = raw
              .where((row) => row['id']?.toString() == record.id)
              .toList(growable: false);
          if (current.length != 1) {
            return Center(
              child: CompanyLogoText113(
                SkoLanguageController.tr("対象の社員情報を表示できません。"),
              ),
            );
          }
          return EmployeePersonnelDetailPage(
            record: PersonRecord.fromJson(current.single),
            allEmployees: raw
                .map(PersonRecord.fromJson)
                .toList(growable: false),
            companyName: companyName,
            canManage:
                session.snapshot!.canManage &&
                current.single['personnelBasicOnly'] != true,
            canViewFamily: current.single['personnelBasicOnly'] != true,
            portraitLoader: portraitLoader,
            portraitRegistrationBuilder: portraitRegistrationBuilder,
            privacySession: session,
            privacyResolved: true,
          );
        },
      );
    }
    final rows = <(String, String)>[
      ('社員番号', record.employeeNumber),
      ('名前', record.name),
      ('区分', record.kind.label),
      ('血液型', record.bloodType),
      ('所属', record.department),
      ('職種', record.role),
      ('生年月日', record.birthDate.replaceAll('-', '/')),
      ('入社日', record.hireDate.replaceAll('-', '/')),
    ];

    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(
          SkoLanguageController.tr("社員情報"),
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            if (!record.active)
              CompanyLogoText113(SkoLanguageController.tr("退職者")),
            if (canManage && privacySession != null)
              _EmployeePortraitEntry(
                key: ValueKey(
                  'employee-portrait-entry:${privacySession!.company}:${record.id}',
                ),
                session: privacySession!,
                workerId: record.id,
                loader: portraitLoader,
                registrationBuilder: () =>
                    portraitRegistrationBuilder?.call(
                      privacySession!,
                      record.id,
                      companyName,
                    ) ??
                    EmployeePortraitRegistrationPage(
                      privacySession: privacySession!,
                      workerId: record.id,
                      companyName: companyName,
                    ),
              )
            else
              _PersonnelPortrait(
                key: ValueKey(record.id),
                loader: portraitLoader,
              ),
            const SizedBox(height: 12),
            _informationTable(context, '基本情報', 'Personal information', [
              for (final row in [rows[1], rows[2], rows[3], rows[6]])
                _dataRow(context, row.$1, row.$2),
            ]),
            _informationTable(context, '所属・勤務情報', 'Employment', [
              for (final row in [rows[0], rows[4], rows[5], rows[7]])
                _dataRow(context, row.$1, row.$2),
            ]),
            _informationTable(context, '連絡先', 'Contact', [
              _contactRow(
                context,
                label: '電話番号',
                value: domesticPhoneDisplay(record.phone),
                icon: Icons.phone_outlined,
                onTap: record.phone.trim().isEmpty
                    ? null
                    : () => _callPhone(context, record.phone),
              ),
              _contactRow(
                context,
                label: '住所',
                value: record.address,
                icon: Icons.map_outlined,
                onTap: record.address.trim().isEmpty
                    ? null
                    : () => _openGoogleMap(context, record.address),
              ),
            ]),
            _informationTable(context, '緊急連絡先', 'Emergency contact', [
              _dataRow(context, '緊急連絡先氏名', record.emergencyName),
              _dataRow(context, '続柄', record.emergencyRelation),
              _contactRow(
                context,
                label: '緊急連絡先電話番号',
                value: domesticPhoneDisplay(record.emergencyPhone),
                icon: Icons.phone_in_talk_outlined,
                onTap: record.emergencyPhone.trim().isEmpty
                    ? null
                    : () => _callPhone(context, record.emergencyPhone),
              ),
              _contactRow(
                context,
                label: '緊急連絡先住所',
                value: record.emergencyAddress,
                icon: Icons.location_on_outlined,
                onTap: record.emergencyAddress.trim().isEmpty
                    ? null
                    : () => _openGoogleMap(context, record.emergencyAddress),
              ),
            ]),
            const SizedBox(height: 16),
            if (canViewFamily) ...[
              CompanyLogoText113(
                SkoLanguageController.tr("家族・扶養情報"),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              CompanyLogoText113(
                SkoLanguageController.tr("社会保険手続き用・プロフィールの登録内容を表示"),
              ),
              const SizedBox(height: 8),
              CompanyLogoText113(
                SkoLanguageController.trParams("家族構成：{value0}", {
                  "value0": record.familyComposition.trim().isEmpty
                      ? SkoLanguageController.tr("未登録")
                      : record.familyComposition,
                }),
              ),
              const SizedBox(height: 8),
              if (record.familyMembers.isEmpty)
                CompanyLogoText113(SkoLanguageController.tr('家族・扶養家族の登録はありません'))
              else
                for (final (index, member) in record.familyMembers.indexed)
                  _informationTable(
                    context,
                    '家族 ${index + 1}',
                    'Family member ${index + 1}',
                    [
                      _dataRow(context, '氏名', member.name),
                      _dataRow(
                        context,
                        '生年月日',
                        member.birthDate == null
                            ? ''
                            : '${member.birthDate!.year}/${member.birthDate!.month.toString().padLeft(2, '0')}/${member.birthDate!.day.toString().padLeft(2, '0')}',
                      ),
                      _dataRow(context, '続柄', member.relation),
                      _dataRow(
                        context,
                        '扶養',
                        SkoLanguageController.tr(
                          member.isDependent ? 'あり' : 'なし',
                        ),
                      ),
                    ],
                  ),
            ],
            if (privacySession != null)
              EmployeeBankAccountSection(
                key: ValueKey(
                  'employee-bank:${privacySession!.company}:${record.id}',
                ),
                companyId: privacySession!.company,
                workerId: record.id,
                employeeName: record.name,
              ),
            if (canManage && record.active && privacySession != null)
              OutlinedButton.icon(
                onPressed: () => _retire(context),
                icon: const Icon(Icons.person_remove_outlined),
                label: CompanyLogoText113(SkoLanguageController.tr("退職手続き")),
              ),
            if (canManage) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.edit_outlined),
                label: CompanyLogoText113(SkoLanguageController.tr("編集")),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _send(context),
                      icon: const Icon(Icons.send_outlined),
                      label: CompanyLogoText113(SkoLanguageController.tr("送信")),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _print(context),
                      icon: const Icon(Icons.print_outlined),
                      label: CompanyLogoText113(SkoLanguageController.tr("印刷")),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PersonnelPortrait extends StatefulWidget {
  const _PersonnelPortrait({super.key, this.loader});
  final Future<Uint8List?> Function()? loader;
  @override
  State<_PersonnelPortrait> createState() => _PersonnelPortraitState();
}

class _PersonnelPortraitState extends State<_PersonnelPortrait> {
  late final Future<Uint8List?> _portrait =
      widget.loader?.call() ?? Future.value(null);
  MemoryImage? _loadedImage;

  @override
  void dispose() {
    _loadedImage?.evict();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: 132,
      height: 164,
      child: FutureBuilder<Uint8List?>(
        future: _portrait,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          Widget placeholder(String text) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_outline, size: 64),
              CompanyLogoText113(text, textAlign: TextAlign.center),
            ],
          );
          if (snapshot.hasError) return placeholder('顔写真を取得できません');
          final bytes = snapshot.data;
          if (bytes == null) return placeholder('顔写真未登録');
          final image = _loadedImage ??= MemoryImage(bytes);
          return Image(
            image: image,
            fit: BoxFit.contain,
            semanticLabel: '必要書類に登録済みの顔写真',
            errorBuilder: (_, _, _) => placeholder('顔写真を表示できません'),
          );
        },
      ),
    ),
  );
}

class _EmployeePortraitEntry extends StatefulWidget {
  const _EmployeePortraitEntry({
    super.key,
    required this.session,
    required this.workerId,
    required this.loader,
    required this.registrationBuilder,
  });
  final PersonnelPrivacySession session;
  final String workerId;
  final Future<Uint8List?> Function()? loader;
  final Widget Function() registrationBuilder;
  @override
  State<_EmployeePortraitEntry> createState() => _EmployeePortraitEntryState();
}

class _EmployeePortraitEntryState extends State<_EmployeePortraitEntry> {
  int _revision = 0;
  bool _busy = false;
  bool _allowed(PersonnelPrivacySession session, String worker) =>
      mounted &&
      session.active &&
      !session.revoked &&
      identical(widget.session, session) &&
      widget.workerId == worker &&
      session.snapshot?.canManage == true &&
      session.snapshot!.records.any(
        (row) => row['id'] == worker && row['personnelBasicOnly'] != true,
      );
  Future<void> _open() async {
    if (_busy) return;
    final session = widget.session, worker = widget.workerId;
    final lease = session.epoch;
    setState(() => _busy = true);
    try {
      await session.read(workerIds: {worker});
      session.verify(lease);
      if (!mounted || !_allowed(session, worker)) return;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PersonnelPrivacyView(
            session: session,
            builder: (context, _) {
              if (!_allowed(session, worker)) {
                return Center(
                  child: CompanyLogoText113(
                    SkoLanguageController.tr("対象と管理権限を再確認してください。"),
                  ),
                );
              }
              return widget.registrationBuilder();
            },
          ),
        ),
      );
      if (saved != true) return;
      await session.read(workerIds: {worker});
      session.verify(lease);
      if (!mounted || !_allowed(session, worker)) return;
      setState(() => _revision++);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(
              SkoLanguageController.tr("対象と管理権限を再確認してください。"),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _PersonnelPortrait(
        key: ValueKey('employee-portrait:${widget.workerId}:$_revision'),
        loader: widget.loader,
      ),
      OutlinedButton.icon(
        key: const Key('employee-portrait-register'),
        onPressed: _busy ? null : _open,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: CompanyLogoText113(SkoLanguageController.tr("顔写真を登録・変更")),
      ),
    ],
  );
}

import '../../widgets/collapsible_controls133.dart';
import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import 'dart:async';

import '../shared/related_action_footer.dart';

import 'package:flutter/material.dart';

import '../notifications/notification_bell.dart';
import '../../international/language_controller.dart';
import 'attendance_pdf_service.dart';
import '../../data/supabase_backend.dart';
import 'attendance_display_name_repository.dart';
import 'company_attendance_overview.dart';
import 'company_attendance_month_view.dart';
import 'attendance_sharing_page.dart';
import 'partner_attendance_month_page.dart';
import 'worker_attendance_sheet_page.dart';
import 'worker_attendance_sheet_repository.dart';

class AttendanceWorkerListPage extends StatefulWidget {
  const AttendanceWorkerListPage({
    super.key,
    this.onOpenManagement,
    this.companyName,
    this.initialMonth,
    this.repository,
    this.displayNameRepository,
  });
  final String? companyName;
  final DateTime? initialMonth;
  final WorkerAttendanceSheetRepository? repository;
  final AttendanceDisplayNameRepository? displayNameRepository;
  final Future<void> Function()? onOpenManagement;

  @override
  State<AttendanceWorkerListPage> createState() =>
      _AttendanceWorkerListPageState();
}

class _AttendanceWorkerListPageState extends State<AttendanceWorkerListPage> {
  late final _repository =
      widget.repository ?? WorkerAttendanceSheetRepository.maybeCreate();

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<AttendanceWorker> _workers = const [];
  bool _loading = true;
  bool _monthly = true;
  CompanyAttendanceOverview? _overview;
  AttendanceDisplayNameRepository? _displayNames;
  String? _displayNameError;
  final _nameRoutes = <ModalRoute<dynamic>, NavigatorState>{};
  void _closeNameRoutes() {
    final routes = Map.of(_nameRoutes);
    _nameRoutes.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final entry in routes.entries.toList().reversed) {
        if (entry.value.mounted && entry.key.isActive) {
          entry.value.removeRoute(entry.key);
        }
      }
    });
  }

  Widget _trackNameRoute(BuildContext context, Widget child) {
    final route = ModalRoute.of(context);
    if (route != null) _nameRoutes[route] = Navigator.of(context);
    return child;
  }

  bool _partners = false;
  int _generation = 0;
  StreamSubscription? _partnerAuth;
  String _partnerText(String ja, String en) =>
      SkoLanguageController.isEnglish ? en : ja;
  List<PartnerAttendanceWorker> _partnerWorkers = const [];
  bool _printing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialMonth != null) _month = DateTime(widget.initialMonth!.year, widget.initialMonth!.month);
    _displayNames = widget.displayNameRepository;
    if (_displayNames == null && SupabaseBackend.isInitialized) {
      _displayNames = AttendanceDisplayNameRepository(SupabaseBackend.client);
    }
    _partnerAuth = _repository?.partnerAuthChanges.listen((_) {
      if (!mounted) return;
      final snapshot = _overview;
      if (snapshot != null &&
          !_repository.overviewActorIsCurrent(snapshot.scope)) {
        _generation++;
        _closeNameRoutes();
        _displayNames?.clear();
        setState(() {
          _overview = null;
          _workers = const [];
          _partnerWorkers = const [];
          _loading = false;
          _error = _partnerText(
            'ログイン状態が変わりました。再読み込みしてください。',
            'Your sign-in session changed. Reload this page.',
          );
        });
      }
    });
    _load();
  }

  @override
  void dispose() {
    _closeNameRoutes();
    _partnerAuth?.cancel();
    _displayNames?.clear();
    super.dispose();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = 'クラウド接続を確認できません。';
      });
      return;
    }

    final generation = ++_generation;
    final month = _month;
    _displayNames?.clear();
    setState(() {
      _overview = null;
      _workers = const [];
      _partnerWorkers = const [];
      _loading = true;
      _error = _displayNameError = null;
    });
    try {
      var overview = await CompanyAttendanceOverviewLoader(
        repository,
      ).load(month);
      if (!mounted || generation != _generation || month != _month) return;
      String? nameError;
      try {
        final names = await _displayNames?.load(month);
        if (names != null) {
          if (_displayNames!.companyId != overview.scope.split('/').last) {
            throw StateError('Attendance company changed.');
          }
          overview = overview.withDisplayNames(names);
        }
      } catch (_) {
        if (!mounted || generation != _generation || month != _month) return;
        _displayNames?.clear();
        nameError = _partnerText(
          '表示用の姓名を読み込めません。正式氏名で表示しています。',
          'Display names could not be loaded. Showing full registered names.',
        );
      }
      if (!mounted || generation != _generation || month != _month) return;
      final scope = await repository.overviewReadScope();
      if (!mounted || generation != _generation) return;
      if (scope != overview.scope) {
        throw StateError('Attendance company changed.');
      }
      setState(() {
        _overview = overview;
        _workers = overview.people
            .where((p) => p.worker != null)
            .map((p) => p.worker!)
            .toList();
        _partnerWorkers = overview.people
            .where((p) => p.partner != null)
            .map((p) => p.partner!)
            .toList();
        _displayNameError = nameError;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation || month != _month) return;
      setState(() {
        _loading = false;
        _error = _partnerText(
          '出勤記録を読み込めませんでした。ログイン状態と会社を確認して再試行してください。',
          'Attendance records could not be loaded. Check your sign-in and company, then try again.',
        );
      });
    }
  }

  Future<void> _editDisplayNames() async {
    final data = _overview;
    final names = _displayNames;
    if (data == null || names == null || !names.canReadCurrent) return;
    final generation = _generation;
    await showTaskSheetPage<void>(
      pageTitle: _partnerText('出勤表の表示用姓名', 'Attendance display names'),
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _trackNameRoute(
        sheetContext,
        SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .8,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: CompanyLogoText113(
                    _partnerText(
                      '出勤表の表示用姓名（正式氏名は変わりません）',
                      'Attendance display names (registered names stay unchanged)',
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final person in data.people)
                        ListTile(
                          title: CompanyLogoText113(person.name),
                          subtitle: CompanyLogoText113(person.companyLabel),
                          trailing: const Icon(Icons.edit_outlined),
                          onTap: !names.canEdit
                              ? null
                              : () async {
                                  final surname = TextEditingController(
                                    text: person.surname ?? '',
                                  );
                                  final given = TextEditingController(
                                    text: person.givenName ?? '',
                                  );
                                  final result =
                                      await showTaskPage<
                                        ({String surname, String givenName})
                                      >(
                                        context: sheetContext,
                                        builder: (dialogContext) => _trackNameRoute(
                                          dialogContext,
                                          TaskPage(
                                            title: CompanyLogoText113(
                                              person.name,
                                            ),
                                            content: SingleChildScrollView(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  CompanyLogoText113(
                                                    _partnerText(
                                                      '表示したい名字を確認して入力してください。空欄で正式氏名に戻します。',
                                                      'Enter the surname to display. Leave both fields empty to use the registered name.',
                                                    ),
                                                  ),
                                                  TextField(
                                                    key: const ValueKey(
                                                      'attendance-display-surname',
                                                    ),
                                                    controller: surname,
                                                    maxLength: 64,
                                                    decoration: InputDecoration(
                                                      labelText: _partnerText(
                                                        '表示用の名字',
                                                        'Display surname',
                                                      ),
                                                    ),
                                                  ),
                                                  TextField(
                                                    key: const ValueKey(
                                                      'attendance-display-given',
                                                    ),
                                                    controller: given,
                                                    maxLength: 64,
                                                    decoration: InputDecoration(
                                                      labelText: _partnerText(
                                                        '表示用の名前',
                                                        'Display given name',
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(
                                                  dialogContext,
                                                ),
                                                child: CompanyLogoText113(
                                                  _partnerText('取消', 'Cancel'),
                                                ),
                                              ),
                                              FilledButton(
                                                onPressed: () => Navigator.pop(
                                                  dialogContext,
                                                  (
                                                    surname: surname.text,
                                                    givenName: given.text,
                                                  ),
                                                ),
                                                child: CompanyLogoText113(
                                                  _partnerText('保存', 'Save'),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                  // showTaskPage completes after the reverse transition.

                                  surname.dispose();
                                  given.dispose();
                                  if (result == null ||
                                      !mounted ||
                                      generation != _generation ||
                                      !names.canEdit ||
                                      !_repository!.overviewActorIsCurrent(
                                        data.scope,
                                      )) {
                                    return;
                                  }
                                  try {
                                    final updated = await names.save(
                                      person.workerId,
                                      data.month,
                                      surname: result.surname,
                                      givenName: result.givenName,
                                    );
                                    if (!mounted || generation != _generation) {
                                      return;
                                    }
                                    setState(
                                      () => _overview = data.withDisplayNames(
                                        updated,
                                      ),
                                    );
                                    if (sheetContext.mounted) {
                                      Navigator.pop(sheetContext);
                                    }
                                  } catch (_) {
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: CompanyLogoText113(
                                          _partnerText(
                                            '保存できませんでした。権限・姓名を確認し再読み込みしてください。',
                                            'Could not save. Check your permission and name fields, then reload.',
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    _nameRoutes.removeWhere((route, _) => !route.isActive);
  }

  void _openOverviewPerson(AttendanceOverviewPerson person, DateTime date) {
    if (person.worker != null) {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => WorkerAttendanceSheetPage(
            workerId: person.worker!.id,
            workerName: person.name,
            initialMonth: date,
          ),
        ),
      );
    } else {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => PartnerAttendanceMonthPage(
            worker: person.partner!,
            initialMonth: date,
          ),
        ),
      );
    }
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
    });
    _load();
  }

  Future<void> _openWorker(AttendanceWorker worker) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkerAttendanceSheetPage(
          workerId: worker.id,
          workerName: worker.name,
          initialMonth: _month,
        ),
      ),
    );
  }

  Future<void> _printAll() async {
    final repository = _repository;
    if (repository == null || _workers.isEmpty || _printing) return;

    setState(() => _printing = true);
    try {
      final rows = <({String workerName, WorkerAttendanceMonth data})>[];
      for (final worker in _workers) {
        final data = await repository.loadMonth(_month, workerId: worker.id);
        rows.add((workerName: worker.name, data: data));
      }
      if (!mounted) return;
      await AttendancePdfService.printWorkers(_month, rows);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("出勤表一覧を印刷できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      bottomNavigationBar: widget.onOpenManagement == null
          ? null
          : RelatedActionFooter(
              label: '勤怠管理',
              icon: Icons.manage_history_outlined,
              onPressed: widget.onOpenManagement!,
            ),
      appBar: AppBar(
        title: CompanyLogoText113(
          SkoLanguageController.tr("出勤表一覧"),
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("全社員の出勤表をまとめて印刷"),
            onPressed: _partners || _loading || _workers.isEmpty || _printing
                ? null
                : _printAll,
            icon: _printing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.print_outlined),
          ),
          if (_partners && _repository != null)
            IconButton(
              tooltip: SkoLanguageController.tr("勤怠共有"),
              icon: const Icon(Icons.share_outlined),
              onPressed: () async {
                final repository = _repository;
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) =>
                        AttendanceSharingPage(repository: repository),
                  ),
                );
                if (mounted) _load();
              },
            ),
          const SkoNotificationBell(),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            CollapsibleControls133(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: SkoLanguageController.tr("前の月"),
                          onPressed: _printing ? null : () => _changeMonth(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: CompanyLogoText113(
                            SkoLanguageController.trParams(
                              "{value0}年{value1}月",
                              {"value0": _month.year, "value1": _month.month},
                            ),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ),
                        IconButton(
                          tooltip: SkoLanguageController.tr("次の月"),
                          onPressed: _printing ? null : () => _changeMonth(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: SegmentedButton<bool>(
                            segments: [
                              ButtonSegment(
                                value: true,
                                label: CompanyLogoText113(
                                  _partnerText('全員の月間一覧', 'Monthly overview'),
                                ),
                              ),
                              ButtonSegment(
                                value: false,
                                label: CompanyLogoText113(
                                  _partnerText('個人一覧', 'People'),
                                ),
                              ),
                            ],
                            selected: {_monthly},
                            onSelectionChanged: (v) =>
                                setState(() => _monthly = v.single),
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('attendance-display-names'),
                          tooltip: _partnerText('表示用の姓名', 'Display names'),
                          onPressed:
                              _loading || _displayNames?.canReadCurrent != true
                              ? null
                              : _editDisplayNames,
                          icon: const Icon(Icons.badge_outlined),
                        ),
                      ],
                    ),
                  ),
                  if (_displayNameError != null)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: CompanyLogoText113(
                        _displayNameError!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (!_monthly)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(
                            value: false,
                            label: CompanyLogoText113(
                              _partnerText('社員', 'Employees'),
                            ),
                          ),
                          ButtonSegment(
                            value: true,
                            label: CompanyLogoText113(
                              _partnerText('協力会社', "subcontractor"),
                            ),
                          ),
                        ],
                        selected: {_partners},
                        onSelectionChanged: _printing
                            ? null
                            : (selection) {
                                setState(() {
                                  _partners = selection.single;
                                });
                              },
                      ),
                    ),
                  const Divider(height: 1),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CompanyLogoText113(
                              _partners
                                  ? _partnerText(
                                      '出勤記録を読み込めませんでした。ログイン状態と会社を確認して再試行してください。',
                                      'Attendance records could not be loaded. Check your sign-in and company, then try again.',
                                    )
                                  : SkoLanguageController.tr(_error!),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _load,
                              icon: const Icon(Icons.refresh),
                              label: CompanyLogoText113(
                                SkoLanguageController.tr("再読み込み"),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _monthly && _overview != null
                  ? CompanyAttendanceMonthView(
                      data: _overview!,
                      companyName: widget.companyName,
                      onOpenPerson: _openOverviewPerson,
                    )
                  : _partners
                  ? _partnerWorkers.isEmpty
                        ? Center(
                            child: CompanyLogoText113(
                              _partnerText(
                                '協力会社の作業者が登録されていません',
                                "No subcontractor workers registered.",
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _partnerWorkers.length,
                            itemBuilder: (context, index) {
                              final worker = _partnerWorkers[index];
                              final source = worker.shared
                                  ? _partnerText('共有勤怠', 'Shared attendance')
                                  : _partnerText('自社登録', 'Locally registered');
                              return ListTile(
                                title: CompanyLogoText113(worker.name),
                                subtitle: CompanyLogoText113(
                                  '${_partnerText('協力会社', "subcontractor")}: ${worker.partnerName}（$source）',
                                  softWrap: true,
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => PartnerAttendanceMonthPage(
                                      worker: worker,
                                      initialMonth: _month,
                                    ),
                                  ),
                                ),
                              );
                            },
                          )
                  : _workers.isEmpty
                  ? Center(
                      child: CompanyLogoText113(
                        SkoLanguageController.tr("社員が登録されていません"),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                      itemCount: _workers.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final worker = _workers[index];
                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.person_outline),
                            ),
                            title: CompanyLogoText113(
                              worker.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: CompanyLogoText113(
                              SkoLanguageController.tr("タップして出勤表を表示"),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _openWorker(worker),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

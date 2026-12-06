import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import '../../widgets/duration_wheel134.dart';
import '../../widgets/choice_wheel135.dart';
import '../shared/company_allowance_label_repository.dart';
import 'daily_report_company_allowance_selection.dart';

String _t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

/// Keep wheel minutes and legacy fractional hours without rounding on reload.
String preciseReportHoursText134(double value) {
  if (!value.isFinite) return value.toString();
  if (value == value.roundToDouble()) return value.toInt().toString();
  final text = value.toString().toLowerCase();
  if (!text.contains('e')) return text;
  final parts = text.split('e');
  final negative = parts.first.startsWith('-');
  final mantissa = negative ? parts.first.substring(1) : parts.first;
  final dot = mantissa.indexOf('.');
  final digits = mantissa.replaceAll('.', '');
  final at = (dot < 0 ? mantissa.length : dot) + int.parse(parts.last);
  final sign = negative ? '-' : '';
  if (at <= 0) return '${sign}0.${'0' * -at}$digits';
  if (at >= digits.length) return '$sign$digits${'0' * (at - digits.length)}';
  return '$sign${digits.substring(0, at)}.${digits.substring(at)}';
}

enum GuidedDailyAction134 { draft, reporterSignature, details }

bool validGuidedReportHours134(String value) {
  final text = value.trim(), n = double.tryParse(value.trim());
  return text.isNotEmpty &&
      RegExp(r'^(?:0|[1-9]\d?)(?:\.\d{1,4})?$').hasMatch(text) &&
      n != null &&
      n.isFinite &&
      n >= 0 &&
      n <= 24;
}

String _allowanceSummary134(GuidedDailyWorker134 worker) {
  final names = [
    ...?worker.allowances?.items.map((e) => e.nameSnapshot),
    if (worker.legacyAllowance.isNotEmpty) worker.legacyAllowance,
  ];
  return names.isNotEmpty
      ? names.join('・')
      : worker.allowances == null
      ? _t('未選択', 'Not selected')
      : _t('選択なし', 'None selected');
}

String _categoryLabel134(String? category) => switch (category) {
  'day' => _t('日勤', 'Day shift'),
  'night' => _t('夜勤', 'Night shift'),
  'holiday' || 'holiday_day' => _t('休日日勤', 'Holiday day shift'),
  'holiday_night' => _t('休日夜勤', 'Holiday night shift'),
  _ => category ?? _t('未確認', 'Unconfirmed'),
};

/// Input assistance only: no network, confirmation, payroll or signature writes.
class GuidedDailyWorker134 {
  GuidedDailyWorker134({
    required this.id,
    required this.name,
    required this.early,
    required this.overtime,
    required this.night,
    this.category,
    this.proposedCategory,
    this.alternativeCategory,
    this.allowances,
    this.eligibleAllowances,
    this.legacyAllowance = '',
  });
  final String id, name, legacyAllowance;
  String early, overtime, night;
  String? category;
  final String? proposedCategory, alternativeCategory;
  DailyReportCompanyAllowanceSelections? allowances;
  List<CompanyAllowanceLabel>? eligibleAllowances;

  GuidedDailyWorker134 copy() => GuidedDailyWorker134(
    id: id,
    name: name,
    early: early,
    overtime: overtime,
    night: night,
    category: category,
    proposedCategory: proposedCategory,
    alternativeCategory: alternativeCategory,
    allowances: allowances,
    eligibleAllowances: eligibleAllowances,
    legacyAllowance: legacyAllowance,
  );
}

class GuidedDailyResult134 {
  const GuidedDailyResult134({
    required this.workers,
    required this.description,
    required this.action,
  });
  final List<GuidedDailyWorker134> workers;
  final String description;
  final GuidedDailyAction134 action;
}

class _GuidedBack135 {
  const _GuidedBack135([this.description]);
  final String? description;
}

class DailyReportGuided134 {
  DailyReportGuided134({required this.context, required this.isCurrent});
  final BuildContext context;
  final bool Function() isCurrent;
  final List<DialogRoute<dynamic>> _routes = [];
  NavigatorState? _navigator;
  bool _cancelled = false;
  bool _backAvailable135 = false;
  bool _dirty135 = false;
  bool _checkpoint135 = false;
  bool _regularShortcut135 = false;

  Future<void> _close135(
    BuildContext dialogContext, {
    bool changed = false,
  }) async {
    if (_dirty135 || changed) {
      final discard = await _open<bool>(
        (confirmationContext) => AlertDialog(
          title: Text(_t('入力を閉じますか？', 'Close this entry?')),
          content: Text(
            _t(
              _checkpoint135
                  ? '途中保存した内容は残ります。その後の変更は保存されません。'
                  : 'まだ保存していない変更は残りません。',
              _checkpoint135
                  ? 'The saved checkpoint remains. Later changes will not be saved.'
                  : 'Unsaved changes will be discarded.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(confirmationContext, false),
              child: Text(_t('入力を続ける', 'Keep editing')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(confirmationContext, true),
              child: Text(_t('閉じる', 'Close')),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    if (dialogContext.mounted && !_cancelled && isCurrent()) {
      Navigator.pop(dialogContext);
    }
  }

  /// Only dismiss the dialog owned by this guide, never a different route.
  void cancel({bool closeDialog = true}) {
    _cancelled = true;
    final navigator = _navigator;
    if (closeDialog &&
        navigator?.mounted == true &&
        _routes.any((r) => r.isActive)) {
      navigator!.popUntil(
        (route) =>
            !_routes.contains(route) &&
            route.settings.name != 'sko-time-wheel134' &&
            route.settings.name != 'sko-guided-direct-hours134' &&
            route.settings.name != 'sko-choice-wheel135',
      );
    }
  }

  Future<T?> _open<T>(Widget Function(BuildContext) builder) async {
    if (_cancelled || !context.mounted || !isCurrent()) return null;
    final route = DialogRoute<Object?>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(canPop: false, child: builder(context)),
    );
    _routes.add(route);
    _navigator = Navigator.of(context);
    final result = await _navigator!.push<Object?>(route);
    _routes.remove(route);
    if (_cancelled || !context.mounted || !isCurrent()) return null;
    if (result is _GuidedBack135) throw result;
    return result as T?;
  }

  Future<T?> _question<T>({
    required String title,
    Widget? content,
    required List<(String, T)> choices,
  }) => _open<T>(
    (dialogContext) => AlertDialog(
      title: Text(title),
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (content != null) ...[content, const SizedBox(height: 16)],
          for (final choice in choices)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child:
                  choice.$2 == 'details' ||
                      choice.$2 == GuidedDailyAction134.details
                  ? TextButton(
                      onPressed: () => Navigator.pop(dialogContext, choice.$2),
                      child: Text(choice.$1),
                    )
                  : choices.indexOf(choice) == 0
                  ? FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, choice.$2),
                      child: Text(choice.$1),
                    )
                  : OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext, choice.$2),
                      child: Text(choice.$1),
                    ),
            ),
        ],
      ),
      actions: [
        if (_backAvailable135)
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, const _GuidedBack135()),
            child: Text(_t('戻る', 'Back')),
          ),
        TextButton(
          onPressed: () => _close135(dialogContext),
          child: Text(_t('閉じる', 'Close')),
        ),
      ],
    ),
  );

  Future<GuidedDailyResult134?> run({
    required String siteName,
    DateTime? workDate,
    required List<GuidedDailyWorker134> workers,
    required String description,
    Future<Map<String, List<CompanyAllowanceLabel>>?> Function(
      List<GuidedDailyWorker134>,
    )?
    prepareAllowances,
    bool allowWorkLater = true,
    String? draftLabel,
    String? draftHint,
    bool simplified139 = false,
  }) async {
    final draft = workers.map((w) => w.copy()).toList();
    var work = description;
    var step = 0;
    // Keep each accepted answer when moving backwards. No writer runs here
    // except the explicitly labelled allowance checkpoint callback.
    while (!_cancelled && context.mounted && isCurrent()) {
      _backAvailable135 = step > 0;
      try {
        switch (step) {
          case 0:
            final knownRegular = draft.every(
              (worker) =>
                  validGuidedReportHours134(worker.early) &&
                  validGuidedReportHours134(worker.overtime) &&
                  double.parse(worker.early) == 0 &&
                  double.parse(worker.overtime) == 0,
            );
            final roster = await _question<String>(
              title: _t(
                '現場とメンバーは合っていますか？',
                'Are the site and members correct?',
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (workDate != null)
                    Text('${workDate.year}/${workDate.month}/${workDate.day}'),
                  Text(siteName),
                  const SizedBox(height: 8),
                  Text(draft.map((w) => w.name).join('・')),
                  if (simplified139) ...[
                    const SizedBox(height: 8),
                    for (final worker in draft)
                      Text(
                        '${worker.name}：${_categoryLabel134(worker.category)}',
                      ),
                    Text(
                      _t(
                        '勤務記録の区分を表示しています。給与の確定はまだ行いません。',
                        'Work categories come from the saved record. Payroll is not finalized here.',
                      ),
                    ),
                  ],
                  for (final worker in draft.where(
                    (worker) =>
                        !validGuidedReportHours134(worker.early) ||
                        !validGuidedReportHours134(worker.overtime) ||
                        double.tryParse(worker.early) != 0 ||
                        double.tryParse(worker.overtime) != 0,
                  ))
                    Text(
                      '${worker.name}: ${_t('早出', 'Early')} ${worker.early}h · ${_t('残業', 'Overtime')} ${worker.overtime}h',
                    ),
                ],
              ),
              choices: [
                (
                  _t(
                    simplified139
                        ? 'このメンバーで進む'
                        : knownRegular
                        ? '全員、定時・手当変更なし'
                        : '入力済みの内容で進む',
                    simplified139
                        ? 'Continue with these members'
                        : knownRegular
                        ? 'All regular hours · Keep allowances'
                        : 'Keep the entered details',
                  ),
                  simplified139
                      ? 'continue139'
                      : knownRegular
                      ? 'regular'
                      : 'keep',
                ),
                if (!simplified139)
                  (
                    _t(
                      '早出・残業・手当を確認',
                      'Review early work, overtime and allowances',
                    ),
                    'continue',
                  ),
                (_t('詳細で確認する', 'Review details'), 'details'),
              ],
            );
            if (roster == null) return null;
            if (roster == 'details') {
              return GuidedDailyResult134(
                workers: draft,
                description: work,
                action: GuidedDailyAction134.details,
              );
            }

            if (simplified139) {
              // Never infer a new time boundary or replace a source category.
              // Only a missing category receives an explicit per-person answer.
              for (final worker in draft.where((w) => w.category == null)) {
                if (worker.proposedCategory != null &&
                    worker.alternativeCategory != null &&
                    worker.proposedCategory != worker.alternativeCategory) {
                  final selected = await _question<String>(
                    title: _t(
                      '${worker.name}さんの勤務区分',
                      '${worker.name} · Work category',
                    ),
                    choices: [
                      (
                        '${_categoryLabel134(worker.proposedCategory)}（${_t('保存値', 'Saved value')}）',
                        worker.proposedCategory!,
                      ),
                      (
                        '${_categoryLabel134(worker.alternativeCategory)}（${_t('会社規定の候補', 'Policy suggestion')}）',
                        worker.alternativeCategory!,
                      ),
                      (_t('詳細で確認する', 'Review details'), 'details'),
                    ],
                  );
                  if (selected == null) return null;
                  if (selected == 'details') {
                    return GuidedDailyResult134(
                      workers: draft,
                      description: work,
                      action: GuidedDailyAction134.details,
                    );
                  }
                  worker.category = selected;
                  _dirty135 = true;
                  continue;
                }
                if (worker.proposedCategory != null) {
                  final proposed = await _question<String>(
                    title: _t(
                      '${worker.name}さんの勤務区分',
                      '${worker.name} · Work category',
                    ),
                    content: Text(_categoryLabel134(worker.proposedCategory)),
                    choices: [
                      (_t('この勤務区分で進む', 'Use this shift'), 'accept'),
                      (_t('変更する', 'Change'), 'change'),
                      (_t('詳細で確認する', 'Review details'), 'details'),
                    ],
                  );
                  if (proposed == null) return null;
                  if (proposed == 'details') {
                    return GuidedDailyResult134(
                      workers: draft,
                      description: work,
                      action: GuidedDailyAction134.details,
                    );
                  }
                  if (proposed == 'accept') {
                    worker.category = worker.proposedCategory;
                    _dirty135 = true;
                    continue;
                  }
                }
                final category = await _question<String>(
                  title: _t(
                    '${worker.name}さんの勤務区分',
                    '${worker.name} · Work category',
                  ),
                  choices: [
                    (_t('日勤', 'Day shift'), 'day'),
                    (_t('夜勤', 'Night shift'), 'night'),
                    (_t('詳細で確認する', 'Review details'), 'details'),
                  ],
                );
                if (category == null) return null;
                if (category == 'details') {
                  return GuidedDailyResult134(
                    workers: draft,
                    description: work,
                    action: GuidedDailyAction134.details,
                  );
                }
                worker.category = category;
                _dirty135 = true;
              }
              step = 1;
              break;
            }
            if (roster == 'regular' || roster == 'keep') {
              // The shortcut never changes entered values, including unknowns.
              // Explicit zeroing is offered separately in the hours question.
              _dirty135 = true;
              if (draft.any((w) => w.category == null)) {
                step = 2;
                _regularShortcut135 = true;
              } else {
                step = 4;
              }
            } else {
              _regularShortcut135 = false;
              step = 1;
            }
            break;
          case 1:
            if (simplified139) {
              if (draft.any((w) => w.eligibleAllowances == null) &&
                  prepareAllowances != null) {
                final prepare = await _question<bool>(
                  title: _t('時間・手当をまとめて確認', 'Review hours and allowances'),
                  content: Text(
                    _t(
                      '手当の候補を取得するには、今の内容を途中保存します。',
                      'Save a checkpoint to load the available allowances.',
                    ),
                  ),
                  choices: [
                    (
                      _t(
                        '途中保存して手当の候補を確認',
                        'Save checkpoint and load allowances',
                      ),
                      true,
                    ),
                    (_t('時間だけ入力する', 'Enter hours only'), false),
                  ],
                );
                if (prepare == null) return null;
                if (prepare) {
                  final choices = await prepareAllowances(draft);
                  if (choices == null ||
                      _cancelled ||
                      !context.mounted ||
                      !isCurrent()) {
                    return null;
                  }
                  _checkpoint135 = true;
                  for (final worker in draft) {
                    if (!choices.containsKey(worker.id)) return null;
                    worker.eligibleAllowances = choices[worker.id];
                  }
                }
              }
              final accepted = await _open<bool>(
                (_) => _DifferencesDialog134(
                  workers: draft,
                  isCurrent: () =>
                      !_cancelled && context.mounted && isCurrent(),
                  allowancesOnly: false,
                  combined139: true,
                  edit: (worker, _) => _open<GuidedDailyWorker134>(
                    (_) => _WorkerQuestionDialog134(
                      initial: worker,
                      allowancesOnly: false,
                      combined139: true,
                    ),
                  ),
                ),
              );
              if (accepted == null) return null;
              if (!accepted) {
                step = 0;
                break;
              }
              _dirty135 = true;
              step = 4;
              break;
            }
            final regular = await _question<bool>(
              title: _t('早出や残業はありましたか？', 'Was there early work or overtime?'),
              choices: [
                (
                  _t('全員、早出・残業なし', 'No early work or overtime for anyone'),
                  true,
                ),
                (_t('変更がある人を選ぶ', 'Choose people with changes'), false),
              ],
            );
            if (regular == null) return null;
            if (regular) {
              // Only this explicit answer sets these fields to zero. Preserve night
              // work, allowances and unknown paid hours; do not confirm server facts.
              for (final worker in draft) {
                worker.early = '0';
                worker.overtime = '0';
              }
            } else {
              _dirty135 = true;
              final changed = await _open<bool>(
                (_) => _DifferencesDialog134(
                  workers: draft,
                  isCurrent: () =>
                      !_cancelled && context.mounted && isCurrent(),
                  allowancesOnly: false,
                  edit: (worker, allowancesOnly) => _open<GuidedDailyWorker134>(
                    (_) => _WorkerQuestionDialog134(
                      initial: worker,
                      allowancesOnly: allowancesOnly,
                    ),
                  ),
                ),
              );
              if (changed != true) continue;
            }

            _dirty135 = true;
            step = 2;
            break;
          case 2:
            if (workers.any((w) => w.category == null)) {
              final category = await _question<String>(
                title: _t('勤務区分を選んでください', 'Choose the work category'),
                choices: [
                  (_t('日勤', 'Day shift'), 'day'),
                  (_t('夜勤', 'Night shift'), 'night'),
                  (_t('詳細で確認する', 'Review details'), 'details'),
                ],
              );
              if (category == null) return null;
              if (category == 'details') {
                return GuidedDailyResult134(
                  workers: draft,
                  description: work,
                  action: GuidedDailyAction134.details,
                );
              }
              for (final worker in draft.where(
                (w) => workers.any(
                  (original) =>
                      original.id == w.id && original.category == null,
                ),
              )) {
                worker.category = category;
              }
            }

            step = _regularShortcut135 ? 4 : 3;
            break;
          case 3:
            final needsAllowancePreparation = draft.any(
              (w) => w.eligibleAllowances == null,
            );
            final hasExistingAllowance = draft.any(
              (w) =>
                  w.allowances?.items.isNotEmpty == true ||
                  w.legacyAllowance.isNotEmpty,
            );
            final allowance = await _question<String>(
              title: _t(
                hasExistingAllowance ? '手当は変更しますか？' : '手当はありますか？',
                hasExistingAllowance
                    ? 'Change the allowances?'
                    : 'Are there allowances?',
              ),
              choices: [
                (
                  _t(
                    hasExistingAllowance ? '今の手当で進む' : '手当は追加しない',
                    hasExistingAllowance
                        ? 'Keep the current allowances'
                        : 'Do not add allowances',
                  ),
                  'keep',
                ),
                (
                  _t(
                    needsAllowancePreparation && prepareAllowances != null
                        ? '途中保存して手当を選ぶ'
                        : '人を選んで変更する',
                    needsAllowancePreparation && prepareAllowances != null
                        ? 'Save checkpoint and choose allowances'
                        : 'Choose a person to change',
                  ),
                  'change',
                ),
              ],
            );
            if (allowance == null) return null;
            if (allowance == 'change') {
              if (needsAllowancePreparation && prepareAllowances != null) {
                final choices = await prepareAllowances(draft);
                if (choices == null ||
                    _cancelled ||
                    !context.mounted ||
                    !isCurrent()) {
                  return null;
                }
                _checkpoint135 = true;
                for (final worker in draft) {
                  if (!choices.containsKey(worker.id)) return null;
                  worker.eligibleAllowances = choices[worker.id];
                }
              }
              final changed = await _open<bool>(
                (_) => _DifferencesDialog134(
                  workers: draft,
                  isCurrent: () =>
                      !_cancelled && context.mounted && isCurrent(),
                  allowancesOnly: true,
                  edit: (worker, allowancesOnly) => _open<GuidedDailyWorker134>(
                    (_) => _WorkerQuestionDialog134(
                      initial: worker,
                      allowancesOnly: allowancesOnly,
                    ),
                  ),
                ),
              );
              if (changed != true) continue;
            }

            step = 4;
            break;
          case 4:
            final entered = await _open<String>(
              (dialogContext) => _WorkDescriptionDialog134(
                initial: work,
                allowWorkLater: allowWorkLater,
                onClose: (changed) =>
                    _close135(dialogContext, changed: changed),
              ),
            );
            if (entered == null) return null;
            work = entered;
            _dirty135 = true;
            step = 5;
            break;
          case 5:
            while (draft.any(
              (w) => ![
                w.early,
                w.overtime,
                w.night,
              ].every(validGuidedReportHours134),
            )) {
              final edit = await _question<bool>(
                title: _t('時間の入力を確認してください', 'Check the entered hours'),
                choices: [
                  (_t('人を選んで修正する', 'Choose a person to correct'), true),
                  (_t('詳細入力を開く', 'Open detailed input'), false),
                ],
              );
              if (edit == null) return null;
              if (!edit) {
                return GuidedDailyResult134(
                  workers: draft,
                  description: work,
                  action: GuidedDailyAction134.details,
                );
              }
              final changed = await _open<bool>(
                (_) => _DifferencesDialog134(
                  workers: draft,
                  isCurrent: () =>
                      !_cancelled && context.mounted && isCurrent(),
                  allowancesOnly: false,
                  edit: (worker, allowancesOnly) => _open<GuidedDailyWorker134>(
                    (_) => _WorkerQuestionDialog134(
                      initial: worker,
                      allowancesOnly: allowancesOnly,
                    ),
                  ),
                ),
              );
              if (changed != true) continue;
            }
            final action = await _question<GuidedDailyAction134>(
              title: _t('この内容で進みますか？', 'Continue with these details?'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (workDate != null)
                    Text('${workDate.year}/${workDate.month}/${workDate.day}'),
                  Text(siteName),
                  if (draftHint != null) ...[
                    const SizedBox(height: 8),
                    Text(draftHint),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    work.trim().isEmpty
                        ? _t(
                            '作業内容はあとで入力',
                            'Work description will be entered later',
                          )
                        : work,
                  ),
                  const SizedBox(height: 12),
                  for (final worker in draft)
                    if (simplified139)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                worker.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Divider(),
                              for (final entry in [
                                (_t('早出', 'Early'), worker.early),
                                (_t('残業', 'Overtime'), worker.overtime),
                              ])
                                Text(
                                  '${entry.$1}：${entry.$2.isEmpty ? _t('未確認', 'Not confirmed') : '${entry.$2} ${_t('時間', 'hours')}'}',
                                ),
                              const SizedBox(height: 8),
                              Text(
                                '${_t('手当', 'Allowances')}：${_allowanceSummary134(worker)}',
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '${worker.name}（${_categoryLabel134(worker.category)}）\n${_t('早出', 'Early')} ${worker.early}h · ${_t('残業', 'Overtime')} ${worker.overtime}h · ${_t('夜間', 'Night')} ${worker.night}h\n${_t('手当', 'Allowances')}: ${_allowanceSummary134(worker)}',
                        ),
                      ),
                ],
              ),
              choices: [
                (
                  simplified139
                      ? _t('仮登録', 'Save provisional report')
                      : draftLabel ?? _t('仮保存する', 'Save draft'),
                  GuidedDailyAction134.draft,
                ),
                if (!simplified139 && work.trim().isNotEmpty)
                  (
                    _t('本人サインへ', 'Reporter signature'),
                    GuidedDailyAction134.reporterSignature,
                  ),
                (
                  _t('詳細入力を開く', 'Open detailed input'),
                  GuidedDailyAction134.details,
                ),
              ],
            );
            if (action == null) return null;
            return GuidedDailyResult134(
              workers: draft,
              description: work,
              action: action,
            );
        }
      } on _GuidedBack135 catch (back) {
        if (back.description != null) {
          _dirty135 = _dirty135 || work != back.description;
          work = back.description!;
        }
        step = simplified139
            ? ({0: 0, 1: 0, 4: 1, 5: 4}[step] ?? 0)
            : step == 3 && !workers.any((w) => w.category == null)
            ? 1
            : (step - 1).clamp(0, 5);
      }
    }
    return null;
  }
}

class _DifferencesDialog134 extends StatefulWidget {
  const _DifferencesDialog134({
    required this.workers,
    required this.isCurrent,
    required this.allowancesOnly,
    required this.edit,
    this.combined139 = false,
  });
  final List<GuidedDailyWorker134> workers;
  final bool Function() isCurrent;
  final bool allowancesOnly;
  final bool combined139;
  final Future<GuidedDailyWorker134?> Function(GuidedDailyWorker134, bool) edit;
  @override
  State<_DifferencesDialog134> createState() => _DifferencesDialog134State();
}

class _DifferencesDialog134State extends State<_DifferencesDialog134> {
  String? _lastWorkerId135;
  Future<void> _chooseWorker135() async {
    if (!widget.isCurrent()) return;
    final roster = widget.workers.map((worker) => worker.id).toSet();
    final selected = await showChoiceWheel135(
      context,
      title: _t('変更する人を選ぶ', 'Choose the person to change'),
      items: [
        for (final worker in widget.workers)
          ChoiceWheelItem135(id: worker.id, label: worker.name),
      ],
      initialId: roster.contains(_lastWorkerId135) ? _lastWorkerId135 : null,
    );
    if (selected == null ||
        !mounted ||
        !widget.isCurrent() ||
        widget.workers.length != roster.length ||
        !widget.workers.every((worker) => roster.contains(worker.id))) {
      return;
    }
    final worker = widget.workers
        .where((worker) => worker.id == selected)
        .firstOrNull;
    if (worker == null) return;
    final edited = await widget.edit(worker, widget.allowancesOnly);
    if (edited == null ||
        !mounted ||
        !widget.isCurrent() ||
        edited.id != worker.id) {
      return;
    }
    setState(() {
      _lastWorkerId135 = worker.id;
      worker.early = edited.early;
      worker.overtime = edited.overtime;
      worker.night = edited.night;
      worker.allowances = edited.allowances;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      _t(
        widget.combined139
            ? 'メンバーごとの時間・手当'
            : widget.allowancesOnly
            ? '手当を確認・変更'
            : '早出・残業を確認・変更',
        widget.combined139
            ? 'Hours and allowances by member'
            : widget.allowancesOnly
            ? 'Review allowances'
            : 'Review early work and overtime',
      ),
    ),
    content: SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              key: const ValueKey('guided-worker-choice135'),
              onPressed: _chooseWorker135,
              icon: const Icon(Icons.swap_vert),
              label: Text(_t('変更する人を選ぶ', 'Choose the person to change')),
            ),
            for (final worker in widget.workers)
              ListTile(
                title: Text(worker.name),
                subtitle: Text(
                  widget.allowancesOnly
                      ? (worker.allowances?.items
                                .map((e) => e.nameSnapshot)
                                .join('・') ??
                            _t('未確認', 'Unconfirmed'))
                      : '${widget.combined139 ? '' : '${_categoryLabel134(worker.category)} · '}${_t('早出', 'Early')} ${worker.early}h · ${_t('残業', 'Overtime')} ${worker.overtime}h${widget.combined139 ? '\n${_t('手当', 'Allowances')}: ${_allowanceSummary134(worker)}' : ''}',
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text(_t('戻る', 'Back')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: Text(
          widget.combined139
              ? _t('内容確認へ', 'Review the report')
              : _t('変更完了', 'Done'),
        ),
      ),
    ],
  );
}

class _WorkerQuestionDialog134 extends StatefulWidget {
  const _WorkerQuestionDialog134({
    required this.initial,
    required this.allowancesOnly,
    this.combined139 = false,
  });
  final GuidedDailyWorker134 initial;
  final bool allowancesOnly;
  final bool combined139;
  @override
  State<_WorkerQuestionDialog134> createState() =>
      _WorkerQuestionDialog134State();
}

class _WorkerQuestionDialog134State extends State<_WorkerQuestionDialog134> {
  late final GuidedDailyWorker134 draft = widget.initial.copy();
  final _form = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(draft.name),
    content: SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.combined139) ...[const SizedBox(height: 4)],
              if (!widget.allowancesOnly) ...[
                GuidedReportHoursField134(
                  label: _t('早出時間', 'Early work'),
                  workerName: draft.name,
                  initial: draft.early,
                  onChanged: (v) => draft.early = v,
                ),
                const SizedBox(height: 12),
                GuidedReportHoursField134(
                  label: _t('残業時間', 'Overtime'),
                  workerName: draft.name,
                  initial: draft.overtime,
                  onChanged: (v) => draft.overtime = v,
                ),
                const SizedBox(height: 12),
                if (widget.combined139)
                  ExpansionTile(
                    title: Text(_t('詳細', 'Details')),
                    children: [
                      GuidedReportHoursField134(
                        label: _t('夜間時間', 'Night hours'),
                        workerName: draft.name,
                        initial: draft.night,
                        onChanged: (v) => draft.night = v,
                      ),
                    ],
                  )
                else
                  GuidedReportHoursField134(
                    label: _t('夜間時間', 'Night hours'),
                    workerName: draft.name,
                    initial: draft.night,
                    onChanged: (v) => draft.night = v,
                  ),
              ],
              if (widget.allowancesOnly || widget.combined139) ...[
                if (widget.combined139) ...[
                  const SizedBox(height: 20),
                  Text(
                    _t('手当', 'Allowances'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                ],
                if (draft.eligibleAllowances == null)
                  Text(
                    _t(
                      '手当の候補を確認するには、いったん仮保存してから開き直してください。今の手当は変更しません。',
                      'Save a draft and reopen to verify the allowance choices. Existing allowances stay unchanged.',
                    ),
                  )
                else ...[
                  Text(_t('手当を選んでください', 'Choose allowances')),
                  for (final item in draft.eligibleAllowances!)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.name),
                      value:
                          draft.allowances?.items.any(
                            (e) => e.key == '${item.origin}/${item.id}',
                          ) ==
                          true,
                      onChanged: (value) => setState(() {
                        final items = [...?draft.allowances?.items];
                        items.removeWhere(
                          (e) => e.key == '${item.origin}/${item.id}',
                        );
                        if (value == true) {
                          items.add(
                            DailyReportCompanyAllowanceSelection.registered(
                              item,
                            ),
                          );
                        }
                        draft.allowances =
                            DailyReportCompanyAllowanceSelections(items);
                      }),
                    ),
                  TextButton(
                    onPressed: () => setState(
                      () => draft.allowances =
                          DailyReportCompanyAllowanceSelections([]),
                    ),
                    child: Text(_t('手当なしを選択', 'Choose no allowances')),
                  ),
                  if (draft.legacyAllowance.isNotEmpty)
                    Text(draft.legacyAllowance),
                ],
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(_t('戻る', 'Back')),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) Navigator.pop(context, draft);
        },
        child: Text(_t('この内容にする', 'Use these details')),
      ),
    ],
  );
}

/// Candidate list plus direct input, preserving unknown/invalid input until the
/// user resolves it. Empty values are never silently converted to zero here.
class GuidedReportHoursField134 extends StatefulWidget {
  const GuidedReportHoursField134({
    super.key,
    required this.label,
    this.workerName,
    required this.initial,
    required this.onChanged,
  });
  final String label, initial;
  final String? workerName;
  final ValueChanged<String> onChanged;
  @override
  State<GuidedReportHoursField134> createState() =>
      _GuidedReportHoursField134State();
}

class _GuidedReportHoursField134State extends State<GuidedReportHoursField134> {
  String get _ownerTitle135 => widget.workerName?.trim().isNotEmpty == true
      ? _t(
          '${widget.workerName}さんの${widget.label}',
          '${widget.workerName} · ${widget.label}',
        )
      : widget.label;
  String? validate(String? value) {
    final text = (value ?? '').trim();
    final n = double.tryParse(text);
    return text.isNotEmpty &&
            RegExp(r'^(?:0|[1-9]\d?)(?:\.\d{1,4})?$').hasMatch(text) &&
            n != null &&
            n.isFinite &&
            n >= 0 &&
            n <= 24
        ? null
        : _t('0〜24の数値を入力してください', 'Enter a number from 0 to 24');
  }

  @override
  Widget build(BuildContext context) => FormField<String>(
    initialValue: widget.initial,
    validator: validate,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.label),
        const SizedBox(height: 8),
        InputDecorator(
          decoration: InputDecoration(
            isDense: false,
            contentPadding: const EdgeInsets.all(12),
            errorText: field.errorText,
          ),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                (field.value ?? '').isEmpty
                    ? _t('未入力', 'Not entered')
                    : '${field.value} ${_t('時間', 'hours')}',
              ),
              TextButton.icon(
                icon: const Icon(Icons.swap_vert),
                label: Text(_t('時間を選ぶ', 'Choose time')),
                onPressed: () async {
                  final previous = field.value ?? '';
                  final parsed = double.tryParse(previous);
                  final initial =
                      parsed != null &&
                          parsed.isFinite &&
                          parsed >= 0 &&
                          parsed <= 24
                      ? parsed
                      : null;
                  final result = await showDurationWheel134(
                    context,
                    title: _ownerTitle135,
                    initialHours: initial,
                  );
                  if (result == null || !mounted) return;
                  final text = result == initial ? previous : result.toString();
                  field.didChange(text);
                  widget.onChanged(text);
                },
              ),
              TextButton(
                onPressed: () async {
                  final text = await showDialog<String>(
                    context: context,
                    useRootNavigator: false,
                    routeSettings: const RouteSettings(
                      name: 'sko-guided-direct-hours134',
                    ),
                    builder: (_) => _HourDirectDialog134(
                      title: _ownerTitle135,
                      initial: field.value ?? '',
                    ),
                  );
                  if (text == null || !mounted) return;
                  field.didChange(text);
                  widget.onChanged(text);
                },
                child: Text(_t('直接入力', 'Enter manually')),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _HourDirectDialog134 extends StatefulWidget {
  const _HourDirectDialog134({required this.title, required this.initial});
  final String title, initial;
  @override
  State<_HourDirectDialog134> createState() => _HourDirectDialog134State();
}

class _HourDirectDialog134State extends State<_HourDirectDialog134> {
  late final controller = TextEditingController(text: widget.initial);
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: _t('時間（0〜24）', 'Hours (0–24)'),
          ),
          validator: (value) {
            final n = double.tryParse(value ?? '');
            return n != null &&
                    n.isFinite &&
                    n >= 0 &&
                    n <= 24 &&
                    RegExp(
                      r'^(?:0|[1-9]\d?)(?:\.\d{1,4})?$',
                    ).hasMatch(value ?? '')
                ? null
                : _t('0〜24の数値を入力してください', 'Enter a number from 0 to 24');
          },
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(_t('戻る', 'Back')),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, controller.text);
          }
        },
        child: Text(_t('この時間にする', 'Use this time')),
      ),
    ],
  );
}

class _WorkDescriptionDialog134 extends StatefulWidget {
  const _WorkDescriptionDialog134({
    required this.initial,
    required this.onClose,
    required this.allowWorkLater,
  });
  final String initial;
  final Future<void> Function(bool changed) onClose;
  final bool allowWorkLater;
  @override
  State<_WorkDescriptionDialog134> createState() =>
      _WorkDescriptionDialog134State();
}

class _WorkDescriptionDialog134State extends State<_WorkDescriptionDialog134> {
  late final _controller = TextEditingController(text: widget.initial);
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(_t('今日の作業内容を確認', 'Check today’s work')),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: TextFormField(
          controller: _controller,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: _t('作業内容', 'Work description'),
          ),
          validator: (v) => (v ?? '').trim().isEmpty
              ? _t('作業内容を入力してください', 'Enter the work description')
              : null,
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () =>
            Navigator.pop(context, _GuidedBack135(_controller.text)),
        child: Text(_t('戻る', 'Back')),
      ),
      TextButton(
        onPressed: () => widget.onClose(_controller.text != widget.initial),
        child: Text(_t('閉じる', 'Close')),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _controller.text);
          }
        },
        child: Text(_t('この作業内容で進む', 'Continue with this work')),
      ),
      if (widget.allowWorkLater)
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(_t('あとで入力する', 'Enter later')),
        ),
    ],
  );
}

import 'dart:math';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import '../daily_reports/signature_capture_page.dart';
import 'attendance_shift_append_repository.dart';
import 'attendance_shift_occurrence.dart';

class AttendanceShiftAppendPage extends StatefulWidget {
  const AttendanceShiftAppendPage({
    super.key,
    required this.repository,
    required this.workerId,
    required this.date,
    this.initialValues,
  });
  final AttendanceShiftAppendRepository repository;
  final String workerId;
  final DateTime date;
  final Map<String, dynamic>? initialValues;
  @override
  State<AttendanceShiftAppendPage> createState() =>
      _AttendanceShiftAppendPageState();
}

class _AttendanceShiftAppendPageState extends State<AttendanceShiftAppendPage> {
  AttendanceShiftAppendSnapshot? snapshot;
  String? error, siteId;
  bool busy = false;
  bool _prefilled = false;
  final scroll = ScrollController();
  AttendanceWorkCategory category = AttendanceWorkCategory.night;
  double manDays = 1;
  String? operation;
  final overtime = TextEditingController(text: '0'),
      early = TextEditingController(text: '0'),
      night = TextEditingController(text: '0'),
      allowances = TextEditingController(),
      notes = TextEditingController();
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  String get date =>
      '${widget.date.year.toString().padLeft(4, '0')}-${widget.date.month.toString().padLeft(2, '0')}-${widget.date.day.toString().padLeft(2, '0')}';
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final c in [overtime, early, night, allowances, notes]) {
      c.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (!isPastAttendanceShiftDate(widget.date)) {
      setState(() {
        busy = false;
        error = tr('昨日以前の日付を選んでください。', 'Choose yesterday or an earlier date.');
      });
      return;
    }
    setState(() => busy = true);
    try {
      final v = await widget.repository.snapshot(widget.workerId, date);
      if (mounted) {
        setState(() {
          snapshot = v;
          siteId = v.sites.firstOrNull?['id'];
          final initial = widget.initialValues;
          if (!_prefilled && initial != null) {
            if (initial['work_category'] != 'night' ||
                !v.sites.any((s) => s['id'] == initial['site_id']) ||
                !const [0.5, 1].contains(initial['man_days']) ||
                ['overtime_hours', 'early_hours', 'night_hours'].any(
                  (k) =>
                      initial[k] is! num ||
                      !(initial[k] as num).isFinite ||
                      (initial[k] as num) < 0 ||
                      (initial[k] as num) > 24,
                ) ||
                initial['allowance_names'] is! List ||
                (initial['allowance_names'] as List).any(
                  (n) => n is! String || n.trim().isEmpty,
                ) ||
                initial['notes'] is! String ||
                (initial['notes'] as String).length > 1000) {
              throw const FormatException('入力候補の勤務を確認してください。');
            }
            siteId = initial['site_id'] as String;
            category = AttendanceWorkCategory.night;
            manDays = (initial['man_days'] as num).toDouble();
            overtime.text = '${initial['overtime_hours']}';
            early.text = '${initial['early_hours']}';
            night.text = '${initial['night_hours']}';
            allowances.text = (initial['allowance_names'] as List).join('、');
            notes.text = initial['notes'] as String;
            _prefilled = true;
          }
          error = null;
        });
      }
    } catch (_) {
      snapshot = null;
      if (mounted) {
        setState(
          () => error = tr(
            '勤務を追加できません。昨日以前の日付を確認し、画面を開き直してください。',
            'Unable to add work. Check that the date is yesterday or earlier, then reopen this page.',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (error != null && scroll.hasClients) scroll.jumpTo(0);
      }
    }
  }

  String newId() {
    final b = List.generate(16, (_) => Random.secure().nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<void> submit() async {
    final original = snapshot;
    if (busy || original == null || siteId == null) return;
    final values = <String, dynamic>{
      'site_id': siteId,
      'work_category': category.databaseValue,
      'man_days': manDays,
      'allowance_names': allowances.text
          .split(RegExp(r'[,、\n]'))
          .map((v) => v.trim())
          .where((v) => v.isNotEmpty)
          .toSet()
          .toList(),
      'notes': notes.text.trim(),
    };
    for (final entry in {
      'overtime_hours': overtime,
      'early_hours': early,
      'night_hours': night,
    }.entries) {
      final v = double.tryParse(entry.value.text);
      if (v == null || !v.isFinite || v < 0 || v > 24) {
        setState(
          () => error = tr('時間は0〜24で入力してください。', 'Enter hours from 0 to 24.'),
        );
        return;
      }
      values[entry.key] = v;
    }
    // Review the exact values first; then capture a genuine user signature.
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          tr('別勤務を追加して署名申請', 'Add a separate shift for signed approval'),
        ),
        content: SingleChildScrollView(
          child: Text(
            '${original.workerName}  $date\n'
            '${tr('現場', 'Site')}: ${original.sites.singleWhere((site) => site['id'] == siteId)['name']}\n'
            '${tr('勤務区分', 'Shift')}: ${category.label(english: SkoLanguageController.isEnglish)}\n'
            '${tr('人工', 'Work units')}: $manDays\n'
            '${tr('残業', 'Overtime')}: ${values['overtime_hours']} ${tr('時間', 'hours')}\n'
            '${tr('早出', 'Early hours')}: ${values['early_hours']} ${tr('時間', 'hours')}\n'
            '${tr('深夜時間', 'Night hours')}: ${values['night_hours']} ${tr('時間', 'hours')}\n'
            '${tr('手当', 'Allowances')}: ${(values['allowance_names'] as List).isEmpty ? tr('なし', 'None') : (values['allowance_names'] as List).join(' / ')}\n'
            '${tr('備考', 'Notes')}: ${(values['notes'] as String).isEmpty ? tr('なし', 'None') : values['notes']}\n\n'
            '${tr('既存の勤務は残します。承認されるまで出勤・給与には入りません。', 'Existing work remains. Attendance and pay change only after approval.')}',
            key: const ValueKey('shift-exact-values-review'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('戻る', 'Back')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('署名へ進む', 'Continue to signature')),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    final signature = await Navigator.of(context).push<SignatureResult>(
      MaterialPageRoute(builder: (_) => const SignatureCapturePage()),
    );
    if (signature == null || !signature.hasDrawableInk || !mounted) return;
    setState(() => busy = true);
    operation ??= newId();
    try {
      await widget.repository.submit(
        snapshot: original,
        operationId: operation!,
        values: values,
        signerName: signature.signerName,
        signature: signature.toJson(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                '別勤務の申請を送りました。承認をお待ちください。',
                'Shift request submitted. Please wait for approval.',
              ),
            ),
          ),
        );
        Navigator.pop(context, true);
      }
    } on AttendanceLineDayPending {
      if (mounted) {
        setState(
          () => error = tr(
            '先にLINEから取り込んだ日勤を登録・承認してください。その後、画面を開き直して夜勤を追加できます。',
            'Register and approve the daytime work imported from LINE first. Then reopen this page to add the night shift.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = tr(
            '申請結果を確認できません。既存勤務は上書きしません。申請一覧を確認し、入口から開き直してください。',
            'The request result is unconfirmed. Existing work is not replaced. Check requests and reopen the page.',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (error != null && scroll.hasClients) scroll.jumpTo(0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final current = snapshot;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('日勤・夜勤を別勤務として追加', 'Add a separate day or night shift')),
      ),
      body: ListView(
        controller: scroll,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tr(
              '既存の日勤や夜勤を残し、別の勤務として追加します。',
              'Add another shift while keeping existing day and night work.',
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null) Text(error!),
          if (current != null) ...[
            Text('${current.workerName}  $date'),
            for (final row in current.entries)
              ListTile(
                title: Text(
                  '${row.category.label(english: SkoLanguageController.isEnglish)}  ${row.siteName ?? ''}',
                ),
                subtitle: Text('${tr('人工', 'Work units')} ${row.manDays}'),
              ),
            DropdownButtonFormField<String>(
              initialValue: siteId,
              decoration: InputDecoration(
                labelText: tr('追加する現場', 'Site for new shift'),
              ),
              items: [
                for (final site in current.sites)
                  DropdownMenuItem(
                    value: site['id'],
                    child: Text(site['name']!),
                  ),
              ],
              onChanged: busy ? null : (v) => setState(() => siteId = v),
            ),
            DropdownButtonFormField<AttendanceWorkCategory>(
              initialValue: category,
              decoration: InputDecoration(
                labelText: tr('追加する勤務区分', 'New shift category'),
              ),
              items: [
                for (final c in AttendanceWorkCategory.values)
                  DropdownMenuItem(
                    value: c,
                    child: Text(
                      c.label(english: SkoLanguageController.isEnglish),
                    ),
                  ),
              ],
              onChanged: busy ? null : (v) => setState(() => category = v!),
            ),
            DropdownButtonFormField<double>(
              initialValue: manDays,
              decoration: InputDecoration(labelText: tr('人工', 'Work units')),
              items: const [
                DropdownMenuItem(value: .5, child: Text('0.5')),
                DropdownMenuItem(value: 1, child: Text('1')),
              ],
              onChanged: busy ? null : (v) => setState(() => manDays = v!),
            ),
            for (final f in [
              (tr('残業時間', 'Overtime hours'), overtime),
              (tr('早出時間', 'Early hours'), early),
              (
                tr(
                  '夜間時間（勤務区分とは別）',
                  'Night hours (separate from shift category)',
                ),
                night,
              ),
            ])
              TextField(
                controller: f.$2,
                enabled: !busy,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: f.$1),
              ),
            TextField(
              controller: allowances,
              enabled: !busy,
              decoration: InputDecoration(
                labelText: tr(
                  '手当名（カンマ区切り）',
                  'Allowance names (comma separated)',
                ),
              ),
            ),
            TextField(
              controller: notes,
              enabled: !busy,
              decoration: InputDecoration(labelText: tr('備考', 'Notes')),
            ),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(tr('内容確認・署名して申請', 'Review, sign and submit')),
            ),
          ],
        ],
      ),
    );
  }
}

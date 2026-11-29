import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import '../auth/secondary_protected_page.dart';
import '../daily_reports/signature_capture_page.dart';
import 'attendance_management_repository.dart';
import 'attendance_shift_append_page.dart';
import 'attendance_shift_append_repository.dart';
import 'prepared_past_attendance.dart';
import 'prepared_past_attendance_repository.dart';

class PreparedPastAttendancePage extends StatefulWidget {
  const PreparedPastAttendancePage({super.key, this.gateway});
  final PreparedAttendanceGateway? gateway;
  @override
  State<PreparedPastAttendancePage> createState() =>
      _PreparedPastAttendancePageState();
}

class _PreparedPastAttendancePageState
    extends State<PreparedPastAttendancePage> {
  late final gateway =
      widget.gateway ?? PreparedPastAttendanceRepository.maybeCreate();
  PreparedPastAttendance? draft;
  PreparedAttendanceCheck? checked;
  final reviewed = <String>{};
  bool busy = false, accepted = false, uncertain = false;
  String? error, requestId;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  List<Map<String, dynamic>> get unsavedDays =>
      draft?.days
          .where(
            (r) =>
                !(checked?.alreadySavedKeys.contains(
                      PreparedPastAttendance.recordKey(r),
                    ) ??
                    false),
          )
          .toList() ??
      [];
  bool get ready =>
      accepted &&
      draft != null &&
      checked != null &&
      !busy &&
      !uncertain &&
      requestId == null &&
      unsavedDays.isNotEmpty &&
      draft!.rows
          .where((r) => (r['review_flags'] as List).isNotEmpty)
          .every((r) => reviewed.contains(PreparedPastAttendance.recordKey(r)));
  Future<void> pick() async {
    if (busy || uncertain || requestId != null) return;
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || !mounted) return;
    setState(() {
      busy = true;
      error = null;
      draft = null;
      checked = null;
      accepted = false;
      reviewed.clear();
    });
    try {
      final bytes = await result.readAsBytes();
      final candidate = PreparedPastAttendance.decode(utf8.decode(bytes));
      final api = gateway;
      if (api == null) {
        throw StateError(tr('ログイン状態を確認してください。', 'Check your sign-in session.'));
      }
      final value = await api.check(candidate);
      if (mounted) {
        setState(() {
          draft = candidate;
          checked = value;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> reload() async {
    final value = draft;
    final api = gateway;
    if (value == null || api == null || busy || uncertain) return;
    setState(() {
      busy = true;
      error = null;
      accepted = false;
      reviewed.clear();
    });
    try {
      final v = await api.check(value);
      if (mounted) {
        setState(() {
          checked = v;
          requestId = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    if (!ready) return;
    final value = draft!;
    final api = gateway!;
    final keys = unsavedDays.map(PreparedPastAttendance.recordKey).toSet();
    final signature = await Navigator.of(context).push<SignatureResult>(
      MaterialPageRoute(builder: (_) => const SignatureCapturePage()),
    );
    if (signature == null || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    var sending = false;
    try {
      final fresh = await api.check(value);
      final items = value.days
          .where(
            (r) => !fresh.alreadySavedKeys.contains(
              PreparedPastAttendance.recordKey(r),
            ),
          )
          .toList();
      if (items.length != keys.length ||
          items.any(
            (r) => !keys.contains(PreparedPastAttendance.recordKey(r)),
          )) {
        throw StateError(
          tr(
            '勤務の保存状態が変わりました。再確認してください。',
            'Saved attendance changed. Review it again.',
          ),
        );
      }
      sending = true;
      final id = await api.submit(
        items.map(PreparedPastAttendance.requestItem).toList(),
        signature.signerName,
        signature.toJson(),
      );
      if (mounted) setState(() => requestId = id);
    } catch (e) {
      if (mounted) {
        setState(() {
          uncertain = sending;
          error = sending
              ? tr(
                  '申請結果が未確認です。再送せず、承認通知と保存済みの勤務を確認してください。',
                  'The request result is unknown. Do not resend; check approval notifications and saved attendance.',
                )
              : e.toString().replaceFirst('Bad state: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openNight(Map<String, dynamic> row) async {
    final d = draft;
    final api = gateway;
    if (d == null || api == null || busy || uncertain) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final fresh = await api.check(d);
      final day = d.days
          .where(
            (r) =>
                r['worker_id'] == row['worker_id'] &&
                r['work_date'] == row['work_date'],
          )
          .toList();
      if (day.isEmpty ||
          day.any(
            (r) => !fresh.alreadySavedKeys.contains(
              PreparedPastAttendance.recordKey(r),
            ),
          )) {
        throw StateError(
          tr(
            '先に同日の日勤の申請・承認を完了してください。',
            'Complete approval of the same-day daytime work first.',
          ),
        );
      }
      if (fresh.alreadySavedKeys.contains(
        PreparedPastAttendance.recordKey(row),
      )) {
        throw StateError(
          tr('この夜勤は保存済みです。', 'This night shift is already saved.'),
        );
      }
      final repo = AttendanceManagementRepository.maybeCreate(
        companyId: d.companyId,
      );
      if (repo == null) throw StateError('Sign-in required');
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SecondaryProtectedPage(
            title: '勤務追加',
            entryAccess: () => repo.entryAccess,
            child: AttendanceShiftAppendPage(
              repository: AttendanceShiftAppendRepository(repo.entryAccess),
              workerId: row['worker_id'] as String,
              date: DateTime.parse(row['work_date'] as String),
              initialValues: {
                'site_id': row['site_id'],
                'work_category': 'night',
                'man_days': row['man_days'],
                'overtime_hours': row['overtime_hours'],
                'early_hours': row['early_hours'],
                'night_hours': row['night_hours'],
                'allowance_names': row['allowance_names'],
                'notes': PreparedPastAttendance.requestItem(row)['notes'],
              },
            ),
          ),
        ),
      );
      if (mounted) setState(() => accepted = false);
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('おまとめ出勤の確認', 'Review prepared attendance')),
      ),
      bottomNavigationBar: draft == null
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: ready ? submit : null,
                icon: const Icon(Icons.draw_outlined),
                label: Text(
                  tr(
                    '日勤${unsavedDays.length}件をサインして申請',
                    'Sign and submit ${unsavedDays.length} daytime entries',
                  ),
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tr(
              '勤務の入力候補を読み込み、日付・作業員・現場・数量と元の報告を確認します。読み込むだけでは保存しません。夜勤は日勤の承認後に別の勤務として追加します。',
              'Load private prepared work entries, then review dates, workers, sites, quantities and original reports. Loading does not save attendance. Night shifts are added separately after daytime approval.',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy || uncertain || requestId != null ? null : pick,
            icon: const Icon(Icons.file_open_outlined),
            label: Text(tr('入力候補ファイルを開く', 'Open prepared entries file')),
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (requestId != null)
            Text(
              tr(
                '日勤の申請を保存しました。承認通知から内容を確認して承認してください。夜勤はその後に追加します。',
                'The daytime request was saved. Review and approve it from notifications, then add night shifts.',
              ),
            ),
          if (draft != null) ...[
            Text(
              tr(
                '日勤${draft!.days.length}件・夜勤${draft!.nights.length}件／保存済み${checked?.alreadySavedKeys.length ?? 0}件',
                '${draft!.days.length} daytime / ${draft!.nights.length} night entries; ${checked?.alreadySavedKeys.length ?? 0} already saved',
              ),
            ),
            TextButton.icon(
              onPressed: busy || uncertain ? null : reload,
              icon: const Icon(Icons.refresh),
              label: Text(
                tr('承認・保存状態を再確認', 'Refresh approval and saved status'),
              ),
            ),
            for (final row in draft!.rows)
              Card(
                child: ExpansionTile(
                  title: Text('${row['work_date']} ${row['worker_name']}'),
                  subtitle: Text(
                    '${row['site_name']} / ${row['work_category'] == 'night' ? tr('夜勤', 'Night') : tr('日勤', 'Day')} / ${row['man_days']}人工 / 残業${row['overtime_hours']}h / 早出${row['early_hours']}h',
                  ),
                  childrenPadding: const EdgeInsets.all(12),
                  children: [
                    SelectableText(
                      '${row['evidence']['roster']}\n\n${row['evidence']['completion']}',
                    ),
                    for (final flag in row['review_flags'] as List)
                      Text(
                        '$flag',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    if ((row['review_flags'] as List).isNotEmpty)
                      CheckboxListTile(
                        value: reviewed.contains(
                          PreparedPastAttendance.recordKey(row),
                        ),
                        onChanged: busy || uncertain
                            ? null
                            : (v) => setState(() {
                                if (v == true) {
                                  reviewed.add(
                                    PreparedPastAttendance.recordKey(row),
                                  );
                                } else {
                                  reviewed.remove(
                                    PreparedPastAttendance.recordKey(row),
                                  );
                                }
                              }),
                        title: Text(
                          tr(
                            'この行の数量と注意点を確認しました',
                            'I checked this entry and its review notes',
                          ),
                        ),
                      ),
                    if (row['work_category'] == 'night')
                      OutlinedButton(
                        onPressed: busy || uncertain
                            ? null
                            : () => openNight(row),
                        child: Text(
                          tr(
                            '日勤承認後に夜勤を追加',
                            'Add night work after daytime approval',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            CheckboxListTile(
              value: accepted,
              onChanged: busy || uncertain
                  ? null
                  : (v) => setState(() => accepted = v == true),
              title: Text(
                tr(
                  '元の報告とすべての入力数量を確認しました',
                  'I reviewed all original reports and quantities',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

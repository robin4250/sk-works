import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/company_attendance_overview.dart';
import 'package:sk_works/features/attendance/company_attendance_month_view.dart';
import 'package:sk_works/features/attendance/attendance_overview_display101.dart';
import 'package:sk_works/features/attendance/attendance_shift_occurrence.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';

final date = DateTime(2026, 11, 15);
const person = AttendanceOverviewPerson(
  id: 'p',
  name: '確認用氏名',
  companyLabel: '自社',
  worker: AttendanceWorker(id: 'w', name: '確認用氏名'),
  surname: '確認',
);
WorkerAttendanceShift shift(
  String id,
  AttendanceWorkCategory category, {
  double overtime = 0,
  double early = 0,
  List<String> allowances = const [],
  String? site,
}) => WorkerAttendanceShift(
  entryId: id,
  date: date,
  category: category,
  manDays: 1,
  overtimeHours: overtime,
  earlyHours: early,
  nightHours: category.isNight ? 7 : 0,
  allowanceYen: allowances.isEmpty ? 0 : 1000,
  allowanceNames: allowances,
  siteName: site,
);
AttendanceOverviewEntry entry({
  bool night = false,
  bool allowance = false,
  double overtime = 0,
  double early = 0,
}) => AttendanceOverviewEntry(
  person: person,
  day: WorkerAttendanceDay(
    date: date,
    siteName: '表示確認現場',
    manDays: 1,
    overtimeHours: overtime,
    earlyHours: early,
    allowanceNames: allowance ? ['手当'] : [],
    shifts: [
      shift(
        'x',
        night ? AttendanceWorkCategory.night : AttendanceWorkCategory.day,
        overtime: overtime,
        early: early,
        allowances: allowance ? ['手当'] : [],
        site: '表示確認現場',
      ),
    ],
  ),
);

void main() {
  for (final night in [false, true]) {
    for (final allowance in [false, true]) {
      for (final overtime in [0.0, 1.5]) {
        testWidgets(
          'render marker night=$night allowance=$allowance overtime=$overtime',
          (t) async {
            final source = entry(
              night: night,
              allowance: allowance,
              overtime: overtime,
            );
            await t.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: CompanyAttendanceMonthView(
                    data: CompanyAttendanceOverview(
                      month: DateTime(2026, 11),
                      scope: 'test',
                      people: [person],
                      days: {
                        date: [source],
                      },
                    ),
                    today: date,
                    onOpenPerson: (_, __) {},
                  ),
                ),
              ),
            );
            await t.pumpAndSettle();
            final name = t.widget<Text>(find.text('確認'));
            expect(
              name.style!.fontWeight,
              allowance && overtime > 0 ? FontWeight.w800 : FontWeight.w500,
            );
            expect(
              name.style!.decoration,
              !allowance && overtime > 0
                  ? TextDecoration.underline
                  : TextDecoration.none,
            );
            final finder = find.byKey(const ValueKey('overview-person-15-p'));
            final button = t.widget<TextButton>(finder);
            final scheme = Theme.of(t.element(finder)).colorScheme;
            expect(
              button.style!.backgroundColor?.resolve({}),
              night ? scheme.primary : null,
            );
            expect(
              name.style!.color,
              night ? scheme.onPrimary : scheme.primary,
            );
            final shape =
                button.style!.shape!.resolve({})! as RoundedRectangleBorder;
            expect(
              shape.side.style,
              allowance && !night ? BorderStyle.solid : BorderStyle.none,
            );
            final containers = t.widgetList<Container>(
              find.descendant(of: finder, matching: find.byType(Container)),
            );
            final decoration = containers
                .map((c) => c.decoration)
                .whereType<BoxDecoration>()
                .single;
            expect(
              (decoration.border! as Border).top.color,
              allowance && night ? scheme.onPrimary : Colors.transparent,
            );
            final tooltip = t.widget<Tooltip>(
              find.ancestor(of: finder, matching: find.byType(Tooltip)),
            );
            expect(tooltip.message, contains('現場: 表示確認現場'));
            expect(tooltip.message, contains(night ? '勤務: 夜勤' : '勤務: 通常出勤'));
            expect(t.takeException(), isNull);
          },
        );
      }
    }
  }
  test('early work uses underline or bold box independently of overtime', () {
    expect(
      attendanceOverviewDisplay101(entry(early: .5)).single.underline,
      true,
    );
    final both = attendanceOverviewDisplay101(
      entry(early: .5, allowance: true),
    ).single;
    expect(both.boxed, true);
    expect(both.bold, true);
    expect(both.underline, false);
  });
  test(
    'night-only overtime and allowances never bleed into day occurrence',
    () {
      final original = AttendanceOverviewEntry(
        person: person,
        day: WorkerAttendanceDay(
          date: date,
          overtimeHours: 2,
          allowanceNames: ['夜勤手当'],
          shifts: [
            shift('d', AttendanceWorkCategory.day, site: '日現場'),
            shift(
              'n',
              AttendanceWorkCategory.night,
              overtime: 2,
              allowances: ['夜勤手当'],
              site: '夜現場',
            ),
          ],
        ),
      );
      final items = attendanceOverviewDisplay101(original);
      expect(items.length, 2);
      expect(items.first.boxed, false);
      expect(items.first.extraHours, false);
      expect(items.first.siteLabel, '日現場');
      expect(items.last.boxed, true);
      expect(items.last.bold, true);
      expect(items.last.night, true);
      expect(items.last.siteLabel, '夜現場');
      expect(original.day.shifts.length, 2);
    },
  );
  test(
    'unallocated day allowance is explicitly shared; unknown night site remains empty',
    () {
      final original = AttendanceOverviewEntry(
        person: person,
        day: WorkerAttendanceDay(
          date: date,
          siteName: '日現場',
          allowanceNames: ['共通手当'],
          shifts: [
            shift('d', AttendanceWorkCategory.day, site: '日現場'),
            shift('n', AttendanceWorkCategory.night),
          ],
        ),
      );
      final items = attendanceOverviewDisplay101(original);
      expect(items.every((e) => e.sharedAllowances.contains('共通手当')), true);
      expect(items.last.siteLabel, isEmpty);
      expect(items.last.allowances, isEmpty);
    },
  );
}

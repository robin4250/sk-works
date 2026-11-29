import 'package:flutter/widgets.dart';

import 'worker_attendance_sheet_repository.dart';

class AttendanceOverviewPerson {
  const AttendanceOverviewPerson({
    required this.id,
    required this.name,
    required this.companyLabel,
    this.worker,
    this.partner,
    this.surname,
    this.givenName,
  });
  final String id, name, companyLabel;
  final AttendanceWorker? worker;
  final PartnerAttendanceWorker? partner;
  final String? surname;

  String get workerId => worker?.id ?? partner!.id;
  // Display names are explicitly configured. Never infer a legal-name split.
  String get family =>
      surname?.trim().isNotEmpty == true ? surname!.trim() : name.trim();
  String get given =>
      surname?.trim().isNotEmpty == true ? givenName?.trim() ?? '' : '';
  final String? givenName;

  AttendanceOverviewPerson withDisplayName(
    String? surname,
    String? givenName,
  ) => AttendanceOverviewPerson(
    id: id,
    name: name,
    companyLabel: companyLabel,
    worker: worker,
    partner: partner,
    surname: surname,
    givenName: givenName,
  );
}

Map<String, String> attendanceOverviewLabels(
  List<AttendanceOverviewPerson> people,
) {
  final result = <String, String>{};
  for (final person in people) {
    final peers = people.where((p) => p.family == person.family).toList();
    var label = person.family;
    if (peers.length > 1 && person.given.isNotEmpty) {
      var count = 1;
      while (count < person.given.characters.length &&
          peers.any(
            (p) =>
                p.id != person.id &&
                p.given.characters.take(count).toString() ==
                    person.given.characters.take(count).toString(),
          )) {
        count++;
      }
      label += person.given.characters.take(count).toString();
    }
    result[person.id] = label;
  }
  for (final label in result.values.toSet()) {
    final collisions = result.keys.where((id) => result[id] == label).toList()
      ..sort();
    if (collisions.length > 1) {
      for (var i = 0; i < collisions.length; i++) {
        result[collisions[i]] = '$label（${i + 1}）';
      }
    }
  }
  return Map.unmodifiable(result);
}

class AttendanceOverviewEntry {
  const AttendanceOverviewEntry({required this.person, required this.day});
  final AttendanceOverviewPerson person;
  final WorkerAttendanceDay day;
}

class CompanyAttendanceOverview {
  CompanyAttendanceOverview({
    required this.month,
    required this.scope,
    required List<AttendanceOverviewPerson> people,
    required Map<DateTime, List<AttendanceOverviewEntry>> days,
  }) : people = List.unmodifiable(people),
       days = Map.unmodifiable(
         days.map(
           (k, v) => MapEntry(k, List<AttendanceOverviewEntry>.unmodifiable(v)),
         ),
       ),
       labels = attendanceOverviewLabels(people);
  final DateTime month;
  final String scope;
  final List<AttendanceOverviewPerson> people;
  final Map<DateTime, List<AttendanceOverviewEntry>> days;
  final Map<String, String> labels;

  CompanyAttendanceOverview withDisplayNames(
    Map<String, ({String surname, String givenName})> names,
  ) {
    final updated = {
      for (final p in people)
        p.id: p.withDisplayName(
          names[p.workerId]?.surname,
          names[p.workerId]?.givenName,
        ),
    };
    return CompanyAttendanceOverview(
      month: month,
      scope: scope,
      people: updated.values.toList(),
      days: days.map(
        (date, entries) => MapEntry(
          date,
          entries
              .map(
                (e) => AttendanceOverviewEntry(
                  person: updated[e.person.id]!,
                  day: e.day,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

/// Reads the same permission-checked employee/partner paths as individual sheets.
/// A failed read aborts the snapshot rather than showing a false "nobody worked".
class CompanyAttendanceOverviewLoader {
  CompanyAttendanceOverviewLoader(this.repository);
  final WorkerAttendanceSheetRepository repository;

  Future<CompanyAttendanceOverview> load(DateTime month) async {
    final scope = await repository.overviewReadScope();
    final employees = await repository.loadCompanyWorkers();
    final partners = await repository.loadPartnerWorkers(month: month);
    final hidden = await repository.overviewReplacedEmployeeIds(
      month,
      partners,
    );
    final people = <AttendanceOverviewPerson>[
      for (final worker in employees)
        if (!hidden.contains(worker.id))
          AttendanceOverviewPerson(
            id: 'employee:${worker.id}',
            name: worker.name,
            companyLabel: '自社',
            worker: worker,
          ),
      for (final worker in partners)
        AttendanceOverviewPerson(
          id: 'partner:${worker.id}',
          name: worker.name,
          companyLabel: worker.partnerName,
          partner: worker,
        ),
    ];
    final days = <DateTime, List<AttendanceOverviewEntry>>{};
    // Limit concurrent individual projections; never start one request per
    // person simultaneously or reload a month merely because it is scrolled.
    for (var start = 0; start < people.length; start += 4) {
      final batch = people.skip(start).take(4).toList();
      final months = await Future.wait(
        batch.map((person) async {
          if (person.worker != null) {
            return repository.loadMonth(month, workerId: person.worker!.id);
          }
          final rows = await repository.loadPartnerAttendanceMonth(
            person.partner!,
            month,
          );
          return WorkerAttendanceSheetRepository.projectMonth(
            month,
            attendanceRows: rows,
            registered: const {},
            verificationRows: const [],
            allApprovedLeaveRows: const [],
            grantedDays: 0,
            rawUnits: const {},
          );
        }),
      );
      if (await repository.overviewReadScope() != scope) {
        throw StateError('ログイン状態または会社が変わりました。再読み込みしてください。');
      }
      for (var i = 0; i < batch.length; i++) {
        for (final day in months[i].days.values) {
          if (!day.worked ||
              day.date.year != month.year ||
              day.date.month != month.month) {
            continue;
          }
          final date = DateTime(day.date.year, day.date.month, day.date.day);
          (days[date] ??= []).add(
            AttendanceOverviewEntry(person: batch[i], day: day),
          );
        }
      }
    }
    if (await repository.overviewReadScope() != scope) {
      throw StateError('表示する会社が変わりました。再読み込みしてください。');
    }
    return CompanyAttendanceOverview(
      month: month,
      scope: scope,
      people: people,
      days: days,
    );
  }
}

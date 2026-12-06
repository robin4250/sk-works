import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import 'own_published_shift_gateway.dart';

/// Displays only server-published plans; these are not attendance records.
class OwnPublishedShiftView extends StatefulWidget {
  const OwnPublishedShiftView({
    super.key,
    required this.gateway,
    required this.companyId,
    required this.month,
    required this.siteNames,
  });

  final OwnPublishedShiftGateway gateway;
  final String companyId;
  final DateTime month;
  final Map<String, String> siteNames;

  @override
  State<OwnPublishedShiftView> createState() => _OwnPublishedShiftViewState();
}

class _OwnPublishedShiftViewState extends State<OwnPublishedShiftView> {
  late Future<List<OwnPublishedShift>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant OwnPublishedShiftView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gateway != widget.gateway ||
        oldWidget.companyId != widget.companyId ||
        oldWidget.month.year != widget.month.year ||
        oldWidget.month.month != widget.month.month) {
      _reload();
    }
  }

  void _reload() {
    _future = widget.gateway.listMonth(widget.companyId, widget.month);
  }

  String _time(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => FutureBuilder<List<OwnPublishedShift>>(
    key: ObjectKey(_future),
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(SkoLanguageController.tr("シフトを確認できません。もう一度開いてください。")),
            TextButton(
              onPressed: () => setState(_reload),
              child: Text(SkoLanguageController.tr("再読み込み")),
            ),
          ],
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final shifts = snapshot.data!;
      if (shifts.isEmpty) {
        return Text(SkoLanguageController.tr("公開されたシフトはありません。"));
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(SkoLanguageController.tr("確定シフト（予定）")),
          for (final shift in shifts)
            Card(
              child: ListTile(
                title: Text(
                  SkoLanguageController.trParams(
                    "{value0}月{value1}日　{value2}",
                    {
                      "value0": shift.day.month,
                      "value1": shift.day.day,
                      "value2": shift.holiday
                          ? SkoLanguageController.tr("休日")
                          : shift.night
                          ? SkoLanguageController.tr("夜勤")
                          : SkoLanguageController.tr("日勤"),
                    },
                  ),
                ),
                subtitle: Text(
                  shift.holiday
                      ? SkoLanguageController.tr("休日")
                      : '${shift.siteId == null ? SkoLanguageController.tr("現場未設定") : widget.siteNames[shift.siteId] ?? SkoLanguageController.tr("現場を確認できません")}\n${_time(shift.startMinute)} 〜 ${_time(shift.endMinute)}${shift.endMinute <= shift.startMinute ? SkoLanguageController.tr("（翌日）") : ''}',
                ),
              ),
            ),
        ],
      );
    },
  );
}

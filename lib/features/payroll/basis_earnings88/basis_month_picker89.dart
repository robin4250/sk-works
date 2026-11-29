import 'package:flutter/material.dart';
import '../../../international/language_controller.dart';

class BasisMonthPicker89 extends StatefulWidget {
  const BasisMonthPicker89({
    super.key,
    required this.initial,
    required this.lastYear,
    required this.selected,
  });
  final DateTime initial;
  final int lastYear;
  final Set<String> selected;
  @override
  State<BasisMonthPicker89> createState() => BasisMonthPicker89State();
}

class BasisMonthPicker89State extends State<BasisMonthPicker89> {
  late int _year = widget.initial.year;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('比較する勤務月', 'Work month to compare')),
    content: SizedBox(
      width: 320,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  key: const ValueKey('basis-month-previous-year89'),
                  tooltip: tr('前年', 'Previous year'),
                  onPressed: _year <= 2000
                      ? null
                      : () => setState(() => _year--),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(child: Text('$_year', textAlign: TextAlign.center)),
                IconButton(
                  key: const ValueKey('basis-month-next-year89'),
                  tooltip: tr('翌年', 'Next year'),
                  onPressed: _year >= widget.lastYear
                      ? null
                      : () => setState(() => _year++),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var m = 1; m <= 12; m++)
                  SizedBox(
                    width: 72,
                    child: OutlinedButton(
                      key: ValueKey('basis-month-$_year-$m'),
                      onPressed:
                          widget.selected.contains(
                            '$_year-${m.toString().padLeft(2, '0')}-01',
                          )
                          ? null
                          : () => Navigator.pop(context, DateTime(_year, m)),
                      child: Text(tr('$m月', '$m')),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(tr('日付の指定は不要です。', 'No day needs to be selected.')),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('キャンセル', 'Cancel')),
      ),
    ],
  );
}

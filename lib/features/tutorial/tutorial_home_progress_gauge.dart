import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import 'tutorial_progress.dart';

/// Ten visual bins only. The denominator and remaining count are the existing
/// canonical required-checkpoint counts, never ten invented required tasks.
class TutorialHomeProgressGauge extends StatelessWidget {
  const TutorialHomeProgressGauge({super.key, required this.counts, this.compact = false});
  final bool compact;
  final TutorialCounts counts;

  @override
  Widget build(BuildContext context) {
    final english = SkoLanguageController.isEnglish;
    final known =
        counts.isKnown &&
        counts.total > 0 &&
        counts.completed >= 0 &&
        counts.missing >= 0 &&
        counts.externalWaiting >= 0 &&
        counts.completed <= counts.total &&
        counts.completed +
                counts.missing +
                counts.unknown +
                counts.externalWaiting ==
            counts.total;
    final percent = known ? counts.completed * 100 ~/ counts.total : null;
    final filled = known ? counts.completed * 10 ~/ counts.total : 0;
    final summary = known
        ? SkoLanguageController.trParams(
            '準備 {ready}% / 残り {remaining}%（あと{count}項目）',
            {
              'ready': percent!,
              'remaining': 100 - percent,
              'count': counts.remaining!,
            },
          )
        : SkoLanguageController.tr('準備状況：未確定');
    final saved = SkoLanguageController.trParams(
      '登録済み {completed}/{total} 項目',
      {'completed': counts.completed, 'total': counts.total},
    );
    final unknown = counts.unknown + counts.unknownApplicabilityTasks;
    final verification = english
        ? 'Unverified${unknown > 0 ? ': $unknown' : ''}. Progress is not confirmed.'
        : '未確認${unknown > 0 ? ' $unknown 項目' : ''}・進み具合は未確定です。';
    return Semantics(
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      label:
          '${SkoLanguageController.tr('必須の準備')}、$summary、$saved${known ? '' : '、$verification'}',
      value: known ? '$percent%' : (english ? 'Unverified' : '未確認'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentHeight = ((constraints.maxWidth - 36) / 10)
              .clamp(14.0, compact ? 18.0 : 28.0)
              .toDouble();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!compact) Text(
                SkoLanguageController.tr('必須の準備'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (!compact) const SizedBox(height: 6),
              Row(
                children: [
                  for (var i = 0; i < 10; i++) ...[
                    if (i > 0)
                      SizedBox(
                        key: ValueKey('tutorial-home-connector-$i'),
                        width: 4,
                        height: segmentHeight,
                        child: Center(
                          child: Container(
                            height: 1.5,
                            color: i < filled
                                ? Colors.green.shade700
                                : Colors.grey.shade500,
                          ),
                        ),
                      ),
                    Expanded(
                      child: Container(
                        key: ValueKey(
                          'tutorial-home-segment-$i-${i < filled
                              ? 'saved'
                              : known
                              ? 'pending'
                              : 'unknown'}',
                        ),
                        height: segmentHeight,
                        decoration: BoxDecoration(
                          color: i < filled
                              ? Colors.green.shade700
                              : Theme.of(context).colorScheme.surface,
                          border: Border.all(
                            color: i < filled
                                ? Colors.green.shade700
                                : Colors.grey.shade500,
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(summary, style: Theme.of(context).textTheme.titleSmall),
              if (!compact) const SizedBox(height: 4),
              if (!compact) Text(saved),
              if (!known) ...[const SizedBox(height: 4), Text(verification)],
              if (counts.excludedNotApplicableCheckpoints > 0)
                Text(
                  SkoLanguageController.trParams('対象外 {count} 項目は進行率に含めません。', {
                    'count': counts.excludedNotApplicableCheckpoints,
                  }),
                ),
            ],
          );
        },
      ),
    );
  }
}

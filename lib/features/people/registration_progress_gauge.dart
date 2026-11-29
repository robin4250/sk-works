import 'package:flutter/material.dart';

/// Rendering only. Each invitation source supplies its own authorized facts.
class RegistrationGaugeStep {
  const RegistrationGaugeStep({
    required this.label,
    this.shortLabel,
    this.complete = false,
    this.current = false,
    this.unknown = false,
  });
  final String label;
  final String? shortLabel;
  final bool complete, current, unknown;
}

class RegistrationProgressGauge extends StatelessWidget {
  const RegistrationProgressGauge({
    super.key,
    required this.steps,
    required this.english,
    this.note,
  });
  final List<RegistrationGaugeStep> steps;
  final bool english;
  final String? note;
  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();
    String state(RegistrationGaugeStep s) => s.complete
        ? (english ? 'Complete' : '完了')
        : s.current
        ? (english ? 'Current step' : '現在の段階')
        : s.unknown
        ? (english ? 'Unverified' : '未確認')
        : (english ? 'Pending' : '未完了');
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < 480 ||
            MediaQuery.textScalerOf(context).scale(11) > 15;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${english ? 'Progress' : '登録の進み具合'} '
              '${steps.where((step) => step.complete).length * 100 ~/ steps.length}% '
              '(${steps.where((step) => step.complete).length}/${steps.length})',
              key: const ValueKey('registration-progress-percent77'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var i = 0; i < steps.length; i++) ...[
                  Semantics(
                    label: '${steps[i].label}: ${state(steps[i])}',
                    child: Icon(
                      steps[i].complete
                          ? Icons.check_circle
                          : steps[i].current
                          ? Icons.radio_button_checked
                          : steps[i].unknown
                          ? Icons.help_outline
                          : Icons.circle_outlined,
                      key: ValueKey(
                        'registration-stage-$i-${steps[i].complete
                            ? 'complete'
                            : steps[i].current
                            ? 'current'
                            : steps[i].unknown
                            ? 'unknown'
                            : 'pending'}',
                      ),
                      size: 20,
                      color: steps[i].complete
                          ? Colors.green.shade700
                          : steps[i].current
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey,
                    ),
                  ),
                  if (i < steps.length - 1)
                    Expanded(
                      child: Container(
                        height: 2,
                        color: steps[i].complete && steps[i + 1].complete
                            ? Colors.green.shade700
                            : Colors.grey.shade300,
                      ),
                    ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            if (!compact)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final s in steps)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          s.shortLabel ?? s.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                ],
              ),
            if (compact)
              Text(
                steps.any((s) => s.current)
                    ? '${english ? 'Current: ' : '現在：'}${steps.firstWhere((s) => s.current).label}'
                    : steps.every((s) => s.complete)
                    ? (english
                          ? 'All green · Preparation complete'
                          : 'All Green・準備完了')
                    : (english
                          ? 'Registration and preparation progress'
                          : '登録・準備の進み具合'),
              ),
            if (note != null) ...[
              const SizedBox(height: 6),
              Text(note!, style: Theme.of(context).textTheme.bodySmall),
            ],
            if (compact)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                title: Text(english ? 'View each step' : '工程を詳しく見る'),
                children: [
                  for (final s in steps)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        s.complete
                            ? Icons.check_circle
                            : s.current
                            ? Icons.radio_button_checked
                            : Icons.circle_outlined,
                        color: s.complete ? Colors.green.shade700 : null,
                      ),
                      title: Text(s.label),
                      subtitle: Text(state(s)),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// Two derived sections; records are never moved, hidden, or deleted here.
class RegistrationProgressGroups<T> extends StatelessWidget {
  const RegistrationProgressGroups({
    super.key,
    required this.items,
    required this.isComplete,
    required this.itemBuilder,
    required this.english,
    this.countSuffix = '人',
  });
  final List<T> items;
  final bool Function(T) isComplete;
  final Widget Function(T) itemBuilder;
  final bool english;
  final String countSuffix;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final complete in [false, true]) ...[
        if (items.any((item) => isComplete(item) == complete))
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Text(
              '${english ? (complete ? 'Completed' : 'In progress') : (complete ? '完了済み' : '進行中')} ${items.where((item) => isComplete(item) == complete).length}${english ? '' : countSuffix}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        for (final item in items.where((item) => isComplete(item) == complete))
          itemBuilder(item),
      ],
    ],
  );
}

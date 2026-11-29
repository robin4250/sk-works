import '../../international/language_controller.dart';
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:flutter/material.dart';

import 'qualification_master_candidate_repository.dart';
import 'qualification_master_candidate_service.dart';

class QualificationMasterCandidateReviewPage extends StatefulWidget {
  const QualificationMasterCandidateReviewPage({
    super.key,
    required this.candidates,
  });

  final List<QualificationMasterCandidate> candidates;

  @override
  State<QualificationMasterCandidateReviewPage> createState() =>
      _QualificationMasterCandidateReviewPageState();
}

class _QualificationMasterCandidateReviewPageState
    extends State<QualificationMasterCandidateReviewPage> {
  final _repository = QualificationMasterCandidateRepository.maybeCreate();
  final _done = <int>{};
  int? _busyIndex;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: Text(SkoLanguageController.tr("資格マスター候補を確認"))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  SkoLanguageController.tr(
                    "読み取り結果を自動登録はしません。同一資格・表記揺れを確認し、既存資格の別名にするか、新しい資格マスターとして作成するかを選んでください。",
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (widget.candidates.isEmpty)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(SkoLanguageController.tr("確認が必要な資格候補はありません")),
                ),
              ),
            for (var index = 0; index < widget.candidates.length; index++)
              _candidateCard(index, widget.candidates[index]),
          ],
        ),
      ),
    );
  }

  Widget _candidateCard(int index, QualificationMasterCandidate candidate) {
    final completed = _done.contains(index);
    final busy = _busyIndex == index;
    final existing = candidate.existingMasterId != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    candidate.canonicalName,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                if (completed)
                  const Icon(Icons.check_circle, semanticLabel: '確認済み'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              SkoLanguageController.trParams("読み取り {value0}件", {
                "value0": candidate.occurrences.toString(),
              }),
            ),
            if (existing) ...[
              const SizedBox(height: 4),
              Text(
                SkoLanguageController.trParams("既存資格: {value0}", {
                  "value0": (candidate.existingMasterName ?? ''),
                }),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final variant in candidate.variants)
                  Chip(label: Text(variant)),
              ],
            ),
            const SizedBox(height: 12),
            if (!completed)
              FilledButton.icon(
                onPressed: busy ? null : () => _review(index, candidate),
                icon: Icon(
                  existing ? Icons.merge_type : Icons.library_add_outlined,
                ),
                label: Text(
                  existing
                      ? SkoLanguageController.tr("既存資格の別名候補として確認")
                      : SkoLanguageController.tr("新規資格として確認"),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _review(
    int index,
    QualificationMasterCandidate candidate,
  ) async {
    final repository = _repository;
    if (repository == null) return;
    final existing = candidate.existingMasterId != null;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          existing
              ? SkoLanguageController.tr("既存資格にまとめますか？")
              : SkoLanguageController.tr("新しい資格を作りますか？"),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (existing)
                Text(
                  SkoLanguageController.trParams("資格マスター: {value0}", {
                    "value0": (candidate.existingMasterName ?? ''),
                  }),
                )
              else
                Text(
                  SkoLanguageController.trParams("新規資格名: {value0}", {
                    "value0": candidate.canonicalName,
                  }),
                ),
              const SizedBox(height: 10),
              Text(SkoLanguageController.tr("読み取り表記:")),
              for (final variant in candidate.variants) Text('・' + variant),
              const SizedBox(height: 12),
              Text(
                SkoLanguageController.tr(
                  "確定後も元の資格証画像・読み取り結果は別データとして扱い、資格マスター名を勝手に上書きしません。",
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              existing
                  ? SkoLanguageController.tr("別名として登録")
                  : SkoLanguageController.tr("新規資格を作成"),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyIndex = index);
    try {
      if (existing) {
        await repository.addAliases(
          masterId: candidate.existingMasterId!,
          aliases: candidate.variants,
        );
      } else {
        await repository.createMaster(
          name: candidate.canonicalName,
          aliases: candidate.variants,
        );
      }
      if (!mounted) return;
      setState(() => _done.add(index));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("資格マスター候補を反映しました"))),
      );
    } finally {
      if (mounted) setState(() => _busyIndex = null);
    }
  }
}

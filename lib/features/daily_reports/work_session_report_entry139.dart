import 'dart:async';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import 'work_session_report_repository139.dart';
import 'work_session_source_picker139.dart';

class WorkSessionReportResolution139 {
  const WorkSessionReportResolution139({
    required this.repository,
    required this.candidates,
    required this.prepared,
  });
  final WorkSessionReportRepository139 repository;
  final WorkSessionCandidates139 candidates;
  final PreparedWorkSessionReport139? prepared;
  String? get reportId => prepared?.reportId ?? candidates.currentReportId;
  bool get isSession => !candidates.isLegacy;
  WorkSessionSource139 get anchor => candidates.sources.singleWhere(
    (s) => s.sourceId == candidates.anchorSourceId,
  );
}

/// Resolve exact source IDs before a calendar lookup, draft write or signature.
/// Only an explicit server `legacy` mode preserves the existing legacy flow.
class WorkSessionReportEntry139 extends StatefulWidget {
  const WorkSessionReportEntry139({
    super.key,
    required this.anchorSourceId,
    required this.reportBuilder,
    this.expectedReportId,
    this.repositoryForTesting,
    this.changeMembers = false,
    this.beforeLegacy,
  });
  final Future<void> Function(BuildContext)? beforeLegacy;
  final String anchorSourceId;
  final String? expectedReportId;
  final bool changeMembers;
  final WorkSessionReportRepository139? repositoryForTesting;
  final Widget Function(BuildContext, WorkSessionReportResolution139)
  reportBuilder;
  @override
  State<WorkSessionReportEntry139> createState() =>
      _WorkSessionReportEntry139State();
}

class _WorkSessionReportEntry139State extends State<WorkSessionReportEntry139> {
  late WorkSessionReportRepository139? _repository =
      widget.repositoryForTesting ??
      WorkSessionReportRepository139.maybeCreate();
  WorkSessionCandidates139? _candidates;
  WorkSessionReportResolution139? _resolved;
  bool _busy = true, _cancelled = false;
  String? _error;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  @override
  void didUpdateWidget(WorkSessionReportEntry139 oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.anchorSourceId != widget.anchorSourceId ||
        oldWidget.repositoryForTesting != widget.repositoryForTesting ||
        oldWidget.changeMembers != widget.changeMembers ||
        (widget.expectedReportId != null &&
            _resolved != null &&
            widget.expectedReportId != _resolved!.reportId);
    if (!changed) return;
    _generation++;
    if (oldWidget.repositoryForTesting == null) _repository?.dispose();
    _repository =
        widget.repositoryForTesting ??
        WorkSessionReportRepository139.maybeCreate();
    _candidates = null;
    _resolved = null;
    _busy = true;
    _error = null;
    _cancelled = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_repository?.confirmationPending == true) {
        setState(() {
          _busy = false;
          _error = '対象の勤務が変わりました。日報を開き直してください。';
        });
      } else {
        unawaited(_load());
      }
    });
  }

  @override
  void dispose() {
    _generation++;
    if (widget.repositoryForTesting == null) _repository?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _cancelled = false;
    });
    try {
      final repo = _repository;
      if (repo == null) {
        throw const WorkSessionReportFailure139(
          WorkSessionReportFailureKind139.unavailable,
        );
      }
      if (repo.confirmationPending) {
        if (_candidates == null ||
            _candidates!.anchorSourceId != widget.anchorSourceId) {
          throw const WorkSessionReportFailure139(
            WorkSessionReportFailureKind139.conflict,
          );
        }
        final prepared = await repo.retryPendingPrepare();
        if (widget.expectedReportId != null &&
            prepared.reportId != widget.expectedReportId) {
          throw const WorkSessionReportFailure139(
            WorkSessionReportFailureKind139.conflict,
          );
        }
        if (mounted && generation == _generation && _candidates != null) {
          setState(
            () => _resolved = WorkSessionReportResolution139(
              repository: repo,
              candidates: _candidates!,
              prepared: prepared,
            ),
          );
        }
        return;
      }
      final candidates = await repo.loadCandidates(widget.anchorSourceId);
      if (!mounted || generation != _generation) return;
      _candidates = candidates;
      if (widget.expectedReportId != null &&
          candidates.currentReportId != widget.expectedReportId) {
        throw const WorkSessionReportFailure139(
          WorkSessionReportFailureKind139.conflict,
        );
      }
      if (candidates.isLegacy) {
        await widget.beforeLegacy?.call(context);
        await repo.ensureCurrent139();
        if (!mounted || generation != _generation) return;
        setState(
          () => _resolved = WorkSessionReportResolution139(
            repository: repo,
            candidates: candidates,
            prepared: null,
          ),
        );
        return;
      }
      if (candidates.currentReportId != null &&
          (!widget.changeMembers || !candidates.canEdit)) {
        final prepared = await repo.resumeExisting(candidates);
        if (!mounted || generation != _generation) return;
        setState(
          () => _resolved = WorkSessionReportResolution139(
            repository: repo,
            candidates: candidates,
            prepared: prepared,
          ),
        );
        return;
      }
      final identity = repo.gateway.identity;
      bool current() =>
          mounted &&
          generation == _generation &&
          repo.isCurrent139 &&
          identity?.sameAs(repo.gateway.identity) == true;
      Set<String>? selected;
      if (candidates.currentReportId != null && !widget.changeMembers) {
        selected = Set.unmodifiable(candidates.currentSourceIds);
      } else {
        selected = await chooseWorkSessionSources139(
          context,
          candidates: candidates,
          isCurrent: current,
          preserveExisting: candidates.currentReportId != null,
          showAllMembers: widget.changeMembers,
        );
      }
      if (!current()) return;
      if (selected == null) {
        setState(() => _cancelled = true);
        return;
      }
      final prepared = await repo.prepare(
        candidates,
        selectedSourceIds: selected,
      );
      if (!current()) return;
      setState(
        () => _resolved = WorkSessionReportResolution139(
          repository: repo,
          candidates: candidates,
          prepared: prepared,
        ),
      );
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = SkoLanguageController.isEnglish
              ? 'The work session could not be confirmed. Retry with the same selection.'
              : '対象の勤務を確認できません。同じ内容で再確認してください。',
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolved = _resolved;
    if (resolved != null) return widget.reportBuilder(context, resolved);
    return Scaffold(
      appBar: AppBar(title: Text(SkoLanguageController.tr('日報'))),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_busy)
                  const CircularProgressIndicator()
                else ...[
                  Text(
                    _error ?? (_cancelled ? '勤務を選んでください。' : '対象の勤務を確認してください。'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const ValueKey('retry-work-session139'),
                    onPressed: _load,
                    child: Text(SkoLanguageController.tr('再確認')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import '../home/home_membership_repository.dart';
import 'approval_inbox_repository.dart';

/// The approval badge is a business-task count, independent of unread bells.
/// Missing/failed sources show an unknown indicator, never a synthetic zero.
class ApprovalPendingBadge extends StatefulWidget {
  const ApprovalPendingBadge({
    super.key,
    required this.identity,
    required this.child,
    this.load,
  });
  final HomeIdentity identity;
  final Widget child;
  @visibleForTesting
  final Future<ApprovalInboxSnapshot> Function()? load;
  @override
  State<ApprovalPendingBadge> createState() => _ApprovalPendingBadgeState();
}

class _ApprovalPendingBadgeState extends State<ApprovalPendingBadge>
    with WidgetsBindingObserver {
  ApprovalInboxSnapshot? _snapshot;
  bool _failed = false;
  int _generation = 0;
  StreamSubscription<dynamic>? _authChanges;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (SupabaseBackend.isInitialized) {
      _authChanges = SupabaseBackend.client.auth.onAuthStateChange.listen((_) {
        if (mounted) _refresh();
      });
    }
    _refresh();
  }

  @override
  void dispose() {
    ++_generation;
    _authChanges?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ApprovalPendingBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.identity != widget.identity) _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final generation = ++_generation;
    setState(() {
      _snapshot = null;
      _failed = false;
    });
    try {
      final load = widget.load;
      final result = load != null
          ? await load()
          : SupabaseBackend.isInitialized
          ? await ApprovalInboxRepository(
              SupabaseBackend.client,
            ).load(widget.identity)
          : throw StateError('Approval status unavailable');
      if (mounted && generation == _generation) {
        setState(() => _snapshot = result);
      }
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    final unknown = _failed || snapshot?.complete == false;
    final count = snapshot?.count ?? 0;
    return Badge(
      isLabelVisible: unknown || count > 0,
      label: Semantics(
        label: unknown
            ? SkoLanguageController.tr('承認件数を確認できません')
            : '${SkoLanguageController.tr('承認待ち')} $count',
        child: Text(
          unknown
              ? '?'
              : count > 99
              ? '99+'
              : '$count',
        ),
      ),
      backgroundColor: unknown ? Colors.orange.shade800 : Colors.red,
      child: widget.child,
    );
  }
}

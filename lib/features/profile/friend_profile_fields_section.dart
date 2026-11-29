import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../../domain/personal_profile_field.dart';
import '../../international/language_controller.dart';
import '../auth/secondary_reset_session_guard.dart';
import 'personal_profile_fields_repository.dart';

/// Reads a fresh friend-only projection. No private profile or company fallback.
class FriendProfileFieldsSection extends StatefulWidget {
  const FriendProfileFieldsSection({
    super.key,
    required this.userId,
    this.repository,
  });
  final PersonalProfileFieldsRepository? repository;
  final String userId;
  @override
  State<FriendProfileFieldsSection> createState() =>
      _FriendProfileFieldsSectionState();
}

class _FriendProfileFieldsSectionState extends State<FriendProfileFieldsSection>
    with WidgetsBindingObserver {
  SecondaryResetSessionGuard? _guard;
  PersonalProfileFieldsRepository? _repository;
  List<PersonalProfileField> _fields = const [];
  bool _retired = false;
  int _revision = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    try {
      final client = widget.repository?.client ?? SupabaseBackend.client;
      _repository =
          widget.repository ?? PersonalProfileFieldsRepository(client);
      _guard = SecondaryResetSessionGuard(
        currentSession: () => client.auth.currentSession,
        changes: client.auth.onAuthStateChange,
        onInvalidated: _retire,
      );
      _load();
    } catch (_) {
      _retired = true;
    }
  }

  void _retire() {
    if (!mounted || _retired) return;
    setState(() {
      _retired = true;
      _fields = const [];
      _revision++;
    });
  }

  Future<void> _load() async {
    if (_retired || _guard?.isCurrent != true || widget.userId.isEmpty) {
      _retire();
      return;
    }
    final revision = ++_revision;
    setState(() => _fields = const []);
    try {
      final fields = await _repository!.friendFields(widget.userId);
      await _guard!.checkAfterQueuedEvents();
      if (!mounted ||
          _retired ||
          _guard?.isCurrent != true ||
          revision != _revision) {
        return;
      }
      setState(() => _fields = fields);
    } catch (_) {
      // Unavailable/revoked projection stays empty; never use cached private data.
      if (mounted && revision == _revision) setState(() => _fields = const []);
    }
  }

  @override
  void didUpdateWidget(covariant FriendProfileFieldsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    } else if (mounted) {
      setState(() {
        _fields = const [];
        _revision++;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_guard?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    if (_retired || _guard?.isCurrent != true || _fields.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      children: [
        for (final field in _fields)
          ListTile(
            title: Text(field.label),
            subtitle: SelectableText(field.value),
          ),
      ],
    );
  }
}

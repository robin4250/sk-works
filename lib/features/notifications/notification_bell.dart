import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_notification_repository.dart';
import '../../data/supabase_backend.dart';
import 'attention_center_item.dart';
import '../../international/language_controller.dart';
import 'notifications_page.dart';

class SkoNotificationBell extends StatefulWidget {
  const SkoNotificationBell({super.key, this.companyId, this.currentCompany});

  final String? companyId;
  final String? Function()? currentCompany;

  @override
  State<SkoNotificationBell> createState() => _SkoNotificationBellState();
}

class _SkoNotificationBellState extends State<SkoNotificationBell>
    with WidgetsBindingObserver {
  static final _refreshes = Expando<_SharedBadge>();
  late final SupabaseClient? _client = SupabaseBackend.isInitialized
      ? SupabaseBackend.client
      : null;
  late final _shared = _client == null
      ? null
      : (_refreshes[_client] ??= _SharedBadge(_client));
  StreamSubscription<AuthState>? _authChanges;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _shared?.addListener(_badgeChanged);
    _authChanges = _client?.auth.onAuthStateChange.listen((event) {
      if (event.session?.user.id != _shared?.actor) _refresh();
    });
    _refresh();
    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _refresh();
      }
    });
  }

  @override
  void dispose() {
    _shared?.removeListener(_badgeChanged);
    _authChanges?.cancel();
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _badgeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refresh({bool force = false}) async {
    final before = _shared?.actor;
    await _shared?.refresh(force: force);
    if (before != _shared?.actor && mounted) setState(() {});
  }

  String? get _currentCompany => widget.currentCompany != null
      ? widget.currentCompany!()
      : widget.companyId;

  Future<void> _open() async {
    final client = _client;
    final session = client?.auth.currentSession;
    if (client == null || session == null || session.isExpired) return;
    final requested = _currentCompany;
    if (widget.currentCompany != null && requested == null) return;
    try {
      final company =
          requested ??
          notificationSingleCompany(
            await client
                .from('company_members')
                .select('company_id,user_id')
                .eq('user_id', session.user.id)
                .isFilter('employment_ended_at', null)
                .limit(2),
            session.user.id,
          );
      if (!mounted ||
          client.auth.currentSession?.accessToken != session.accessToken ||
          _currentCompany != requested) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => NotificationsPage(
            companyId: company,
            currentCompany: () => widget.currentCompany != null
                ? widget.currentCompany!()
                : widget.companyId ?? company,
          ),
        ),
      );
      await _refresh(force: true);
    } catch (_) {
      if (!mounted ||
          client.auth.currentSession?.accessToken != session.accessToken) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.isEnglish
                ? 'Open notifications from the home screen of the company you want to use.'
                : '利用する会社のホームから通知を開いてください。',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _shared?.count ?? 0;
    return IconButton(
      tooltip: SkoLanguageController.tr('お知らせ'),
      onPressed: _open,
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 99 ? '99+' : '$count'),
        child: const Icon(
          Icons.notifications_outlined,
          color: Color(0xFFFBC02D),
        ),
      ),
    );
  }
}

class _SharedBadge extends ChangeNotifier {
  _SharedBadge(this.client);

  final SupabaseClient client;
  final badge = NotificationBadgeRefresh();
  final _clock = Stopwatch()..start();
  Duration? _lastRequested;
  Future<void>? _pending;
  String? actor;

  int get count => actor == client.auth.currentUser?.id ? badge.count : 0;

  Future<void> refresh({required bool force}) async {
    final current = client.auth.currentUser?.id;
    if (actor != current) {
      actor = current;
      badge.invalidate();
      _lastRequested = null;
      // A request from the previous account must finish before reusing the reader.
      final previous = _pending;
      if (previous != null) await previous;
      if (actor != current || client.auth.currentUser?.id != current) return;
    }
    if (current == null) return;
    final pending = _pending;
    if (pending != null) {
      await pending;
      return;
    }
    final lastRequested = _lastRequested;
    if (!force &&
        lastRequested != null &&
        _clock.elapsed - lastRequested < const Duration(seconds: 55)) {
      return;
    }
    final repository = AppNotificationRepository.maybeCreate();
    if (repository == null) return;
    _lastRequested = _clock.elapsed;
    final request = _read(repository);
    _pending = request;
    try {
      await request;
    } finally {
      _pending = null;
      notifyListeners();
    }
  }

  Future<void> _read(AppNotificationRepository repository) {
    return badge.refresh(
      currentActor: () => client.auth.currentUser?.id,
      loadUnread: repository.unreadTargets,
      // Unread notices and business approvals are deliberately separate badges.
      loadPending: () async => const <AttentionCenterItem>[],
    );
  }
}

int routeAwareNotificationBadgeCount(
  List<AppNotificationRecord> unread,
  List<AttentionCenterItem> pending,
) {
  // Retain the helper signature for older callers; pending tasks belong to
  // the approval card and attention center, never the unread bell.
  return unread.where((notice) => !notice.read).length;
}

/// Account-bound, overlap-safe badge refresh. Old account responses are discarded.
class NotificationBadgeRefresh {
  int count = 0;
  String? _actor;
  int _generation = 0;
  bool _busy = false;

  void invalidate() {
    ++_generation;
    count = 0;
    _actor = null;
  }

  Future<void> refresh({
    required String? Function() currentActor,
    required Future<List<AppNotificationRecord>> Function() loadUnread,
    required Future<List<AttentionCenterItem>> Function() loadPending,
  }) async {
    final actor = currentActor();
    if (_actor != actor) {
      invalidate();
      _actor = actor;
    }
    if (actor == null || _busy) return;
    _busy = true;
    final generation = ++_generation;
    try {
      final unread = await loadUnread();
      if (generation != _generation || currentActor() != actor) {
        invalidate();
        return;
      }
      var pending = const <AttentionCenterItem>[];
      try {
        pending = await loadPending();
      } catch (_) {
        // Preserve existing unread notices when the optional task source fails.
      }
      if (generation != _generation || currentActor() != actor) {
        invalidate();
        return;
      }
      count = routeAwareNotificationBadgeCount(unread, pending);
    } catch (_) {
      if (currentActor() != actor) invalidate();
      // Existing same-account count remains usable on a temporary read failure.
    } finally {
      _busy = false;
    }
  }
}

/// A bell without an explicit company may resolve only one active own membership.
@visibleForTesting
String notificationSingleCompany(Object? rows, String actor) {
  if (rows is! List || rows.length != 1 || rows.single is! Map) {
    throw StateError('Company context unavailable');
  }
  final row = rows.single as Map;
  final company = row['company_id'];
  if (row['user_id'] != actor ||
      company is! String ||
      !RegExp(
        r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
      ).hasMatch(company)) {
    throw StateError('Company context unavailable');
  }
  return company;
}

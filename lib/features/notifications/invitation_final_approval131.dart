import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import '../auth/secondary_reset_session_guard.dart';
import '../settings/company_review_access_page.dart';

const invitationFinalApprovalAction131 = 'invitation_final_approval131';

/// Route selection uses a status-only, recipient-scoped server lookup. Company
/// registration reviews retain their existing master identity verification.
class InvitationFinalApprovalEntry131 extends StatefulWidget {
  const InvitationFinalApprovalEntry131({
    super.key,
    required this.invitationId,
  });
  final String invitationId;

  @override
  State<InvitationFinalApprovalEntry131> createState() =>
      _InvitationFinalApprovalEntry131State();
}

class _InvitationFinalApprovalEntry131State
    extends State<InvitationFinalApprovalEntry131> {
  late final Future<Map<String, dynamic>> _notice;

  @override
  void initState() {
    super.initState();
    _notice = _load();
  }

  Future<Map<String, dynamic>> _load() async {
    if (!SupabaseBackend.isInitialized) throw StateError('Sign in required');
    final client = SupabaseBackend.client;
    final guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
    );
    try {
      final value = await client.rpc(
        'invitation_final_notice131',
        params: {'p_invitation_id': widget.invitationId},
      );
      await guard.checkAfterQueuedEvents();
      if (value is! Map ||
          value['id'] != widget.invitationId ||
          value['requires_master_verification'] is! bool) {
        throw const FormatException('Invalid notification target');
      }
      return Map<String, dynamic>.from(value);
    } finally {
      await guard.close();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _notice,
    builder: (context, snapshot) {
      final notice = snapshot.data;
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              SkoLanguageController.isEnglish
                  ? 'Approve registration'
                  : '登録の最終承認',
            ),
          ),
          body: Center(
            child: Text(
              SkoLanguageController.isEnglish
                  ? 'Could not open this registration. Check your sign-in and approval access.'
                  : '登録を開けませんでした。ログイン状態と承認権限をご確認ください。',
            ),
          ),
        );
      }
      if (notice == null) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final target = InvitationFinalApprovalPage131(
        invitationId: widget.invitationId,
      );
      return notice['requires_master_verification'] == true
          ? CompanyReviewAccessPage(
              client: SupabaseBackend.client,
              unlockedChild: target,
            )
          : target;
    },
  );
}

/// The server decides who may review and activate this particular invitation.
/// Reading a notification, opening this page, and refreshing never approve it.
abstract interface class InvitationFinalReviewApi131 {
  Future<Map<String, dynamic>> load(String id);
  Future<Map<String, dynamic>> approve(String id);
  Future<void> close();
}

class SupabaseInvitationFinalReview131 implements InvitationFinalReviewApi131 {
  SupabaseInvitationFinalReview131(this.client, {VoidCallback? onInvalidated}) {
    _guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
      onInvalidated: onInvalidated,
    );
  }

  final SupabaseClient client;
  late final SecondaryResetSessionGuard _guard;

  Future<Map<String, dynamic>> _call(String rpc, String id) async {
    await _guard.checkAfterQueuedEvents();
    final value = await client.rpc(rpc, params: {'p_invitation_id': id});
    await _guard.checkAfterQueuedEvents();
    if (value is! Map || value['id'] != id) {
      throw const FormatException('Invitation target mismatch');
    }
    return Map<String, dynamic>.from(value);
  }

  @override
  Future<Map<String, dynamic>> load(String id) =>
      _call('invitation_final_review131', id);

  @override
  Future<Map<String, dynamic>> approve(String id) =>
      _call('approve_invitation_final131', id);

  @override
  Future<void> close() => _guard.close();
}

class InvitationFinalApprovalPage131 extends StatefulWidget {
  const InvitationFinalApprovalPage131({
    super.key,
    required this.invitationId,
    this.api,
  });

  final String invitationId;
  final InvitationFinalReviewApi131? api;

  @override
  State<InvitationFinalApprovalPage131> createState() =>
      _InvitationFinalApprovalPage131State();
}

class _InvitationFinalApprovalPage131State
    extends State<InvitationFinalApprovalPage131> {
  InvitationFinalReviewApi131? _api;
  Map<String, dynamic>? _row;
  bool _busy = true;
  String? _error;

  String _tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

  @override
  void initState() {
    super.initState();
    try {
      _api =
          widget.api ??
          (SupabaseBackend.isInitialized
              ? SupabaseInvitationFinalReview131(
                  SupabaseBackend.client,
                  onInvalidated: () {
                    if (!mounted) return;
                    setState(() {
                      _row = null;
                      _error = _tr(
                        'ログイン状態が変わりました。開き直してください。',
                        'Your sign-in changed. Reopen this notification.',
                      );
                    });
                  },
                )
              : null);
    } catch (_) {
      _api = null;
    }
    _read();
  }

  @override
  void dispose() {
    final api = _api;
    if (api != null) unawaited(api.close());
    super.dispose();
  }

  bool get _canApprove =>
      !_busy &&
      _row?['id'] == widget.invitationId &&
      _row?['state'] == 'pending_approval' &&
      _row?['can_approve'] == true;

  Future<void> _read() async {
    setState(() {
      _busy = true;
      _row = null;
      _error = null;
    });
    try {
      final api = _api;
      if (api == null) throw StateError('Authentication required');
      final value = await api.load(widget.invitationId);
      if (value['id'] != widget.invitationId) {
        throw const FormatException('Invitation target mismatch');
      }
      if (mounted) setState(() => _row = value);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _tr(
            '登録内容を確認できませんでした。ログイン状態と承認権限をご確認ください。',
            'Could not verify this registration. Check your sign-in and approval access.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve() async {
    if (!_canApprove) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = await _api!.approve(widget.invitationId);
      if (value['id'] != widget.invitationId || value['state'] != 'approved') {
        throw const FormatException('Approval not confirmed');
      }
      if (mounted) setState(() => _row = value);
    } catch (_) {
      // A lost response may follow a successful commit. Do not automatically
      // repeat a business operation; re-read the saved state before retrying.
      if (mounted) {
        setState(() {
          _row = null;
          _error = _tr(
            '承認結果を確認できませんでした。「更新」で現在の状態を確認してください。',
            'The approval result is uncertain. Refresh to check the saved status.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _status(String? state) => switch (state) {
    'pending_registration' => _tr(
      '相手の登録準備待ちです。',
      'Waiting for the recipient to finish setup.',
    ),
    'pending_approval' => _tr(
      '登録準備が完了しました。内容を確認して承認してください。',
      'Setup is complete. Review the details and approve registration.',
    ),
    'approved' => _tr(
      '承認済みです。利用を開始できます。',
      'Approved. Access is now available.',
    ),
    'rejected' => _tr('この登録は承認されていません。', 'This registration was declined.'),
    'expired' => _tr('この招待の有効期限が切れています。', 'This invitation has expired.'),
    _ => _tr('現在は承認できません。', 'Approval is not currently available.'),
  };

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final row = _row;
    final role = switch (row?['requested_role']) {
      'owner' || 'admin' => _tr('管理者', 'Administrator'),
      'manager' => _tr('サブ管理者', 'Sub-administrator'),
      'reader' => _tr('閲覧者', 'Viewer'),
      'partner' => _tr('連携会社', 'Linked company'),
      'customer' => _tr('取引先', 'Client'),
      'employee' || 'viewer' => _tr('従業員', 'Employee'),
      _ => row?['requested_role']?.toString() ?? '',
    };
    return Scaffold(
      appBar: AppBar(title: Text(_tr('登録の最終承認', 'Approve registration'))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(20),
              shrinkWrap: true,
              children: [
                if (_busy) const LinearProgressIndicator(),
                if (_error != null) Text(_error!),
                if (row != null) ...[
                  Text(
                    row['person_name']?.toString() ?? '',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(row['company_name']?.toString() ?? ''),
                  const SizedBox(height: 8),
                  Text(role),
                  const SizedBox(height: 20),
                  Text(_status(row['state']?.toString())),
                  const SizedBox(height: 20),
                ],
                if (_canApprove)
                  FilledButton(
                    onPressed: _approve,
                    child: Text(_tr('登録を承認', 'Approve registration')),
                  ),
                TextButton(
                  onPressed: _busy ? null : _read,
                  child: Text(_tr('更新', 'Refresh')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

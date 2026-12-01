import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import '../auth/invitation_registration_refresh131.dart';
import '../auth/secondary_reset_session_guard.dart';

const invitationFinalCompletedAction131 = 'invitation_final_completed131';

class InvitationFinalCompletionPage131 extends StatefulWidget {
  const InvitationFinalCompletionPage131({
    super.key,
    required this.invitationId,
  });
  final String invitationId;

  @override
  State<InvitationFinalCompletionPage131> createState() =>
      _InvitationFinalCompletionPage131State();
}

class _InvitationFinalCompletionPage131State
    extends State<InvitationFinalCompletionPage131> {
  late Future<bool> _approved;
  String _tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

  @override
  void initState() {
    super.initState();
    _approved = _load();
  }

  Future<bool> _load() async {
    if (!SupabaseBackend.isInitialized) return false;
    final client = SupabaseBackend.client;
    final guard = SecondaryResetSessionGuard(
      currentSession: () => client.auth.currentSession,
      changes: client.auth.onAuthStateChange,
    );
    try {
      final value = await client.rpc(
        'invitation_final_completion131',
        params: {'p_invitation_id': widget.invitationId},
      );
      await guard.checkAfterQueuedEvents();
      return value is Map &&
          value['id'] == widget.invitationId &&
          value['state'] == 'approved';
    } finally {
      await guard.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: Text(_tr('登録のお知らせ', 'Registration update'))),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FutureBuilder<bool>(
            future: _approved,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const CircularProgressIndicator();
              }
              final approved = snapshot.data == true;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    approved
                        ? _tr('登録が承認されました。', 'Your registration is approved.')
                        : _tr(
                            '承認状態を確認できませんでした。ログイン状態をご確認ください。',
                            'Could not verify approval. Check your sign-in.',
                          ),
                  ),
                  const SizedBox(height: 16),
                  if (approved)
                    FilledButton(
                      onPressed: () {
                        requestInvitationRegistrationRefresh131();
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                      },
                      child: Text(_tr('利用開始', 'Start using SKO')),
                    )
                  else
                    TextButton(
                      onPressed: () => setState(() => _approved = _load()),
                      child: Text(_tr('更新', 'Refresh')),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

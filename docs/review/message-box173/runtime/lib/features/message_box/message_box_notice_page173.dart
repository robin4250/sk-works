import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import '../auth/apple_session_navigation_binding.dart';
import '../shared/trade_document_form_session.dart';
import 'message_box_repository172.dart';
import 'message_box_page172.dart';

class MessageBoxNoticePage173 extends StatefulWidget {
  const MessageBoxNoticePage173({
    super.key,
    required this.noticeId,
    required this.messageId,
    this.client,
  });
  final String noticeId, messageId;
  final SupabaseClient? client;
  @override
  State<MessageBoxNoticePage173> createState() =>
      _MessageBoxNoticePage173State();
}

class _MessageBoxNoticePage173State extends State<MessageBoxNoticePage173> {
  Widget? destination;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final client = widget.client ?? SupabaseBackend.client;
    final captured = client.auth.currentSession;
    final binding = AppleSessionNavigationBinding.fromSession(captured);
    TradeDocumentFormSession? lease;
    try {
      if (binding == null ||
          !messageBoxUuid172(widget.noticeId) ||
          !messageBoxUuid172(widget.messageId)) {
        throw StateError('Invalid notice');
      }
      lease = TradeDocumentFormSession(client);
      await lease.ready();
      final raw = await lease.rpc('message_box_notification_target173', {
        'p_notice': widget.noticeId,
        'p_message': widget.messageId,
      });
      await lease.ready();
      if (raw is! Map ||
          raw['notice_id'] != widget.noticeId ||
          !messageBoxUuid172(raw['company_id']) ||
          !messageBoxUuid172(raw['sub_id']) ||
          raw['message'] is! Map ||
          raw['message']['id'] != widget.messageId) {
        throw StateError('Notice target changed');
      }
      final company = raw['company_id'] as String,
          sub = raw['sub_id'] as String;
      messageBoxEnvelope172(
        raw,
        actor: binding.actorId,
        session: binding.sessionId,
        company: company,
        sub: sub,
      );
      final entry = MessageBoxEntry172(
        raw['message'] as Map,
        company: company,
        sub: sub,
      );
      final scope = await lease.rpc('message_box_list172', {
        'p_sub': sub,
        'p_query': '',
        'p_offset': 0,
      });
      final v = messageBoxEnvelope172(
        scope,
        actor: binding.actorId,
        session: binding.sessionId,
        company: company,
        sub: sub,
      );
      await lease.ready();
      if (!mounted || !identical(client.auth.currentSession, captured)) return;
      setState(
        () => destination = MessageBoxDetail172(
          repo: MessageBoxRepository172(client, company),
          sub: sub,
          entry: entry,
          canEdit: v['can_edit'] == true,
        ),
      );
    } catch (e) {
      if (mounted) setState(() => error = messageBoxError172(e));
    } finally {
      lease?.dispose();
    }
  }

  @override
  Widget build(BuildContext context) =>
      destination ??
      Scaffold(
        appBar: AppBar(title: Text(messageBoxText172('伝言BOX', 'Message box'))),
        body: Center(
          child: error == null
              ? const CircularProgressIndicator()
              : Padding(padding: const EdgeInsets.all(24), child: Text(error!)),
        ),
      );
}

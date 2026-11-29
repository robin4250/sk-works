import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../settings/master_owner_access.dart';
import 'sko_announcements.dart';
import '../../international/language_controller.dart';

class SkoAnnouncementAccountPage extends StatefulWidget {
  const SkoAnnouncementAccountPage({super.key, required this.client});

  final SupabaseClient client;

  @override
  State<SkoAnnouncementAccountPage> createState() =>
      _SkoAnnouncementAccountPageState();
}

class _SkoAnnouncementAccountPageState
    extends State<SkoAnnouncementAccountPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _secondary = TextEditingController();
  var _slot = SkoAnnouncementSlot.operations;
  bool _busy = false;
  String? _status;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _secondary.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final session = widget.client.auth.currentSession;
    if (_busy ||
        session == null ||
        !MasterOwnerAccess.allows(session) ||
        !_form.currentState!.validate()) {
      return;
    }
    final slot = _slot;
    final email = _email.text.trim().toLowerCase();
    final password = _password.text;
    final secondary = _secondary.text;
    setState(() {
      _busy = true;
      _status = null;
    });
    _secondary.clear();
    String status;
    try {
      final response = await widget.client.functions
          .invoke(
            'create-sko-announcement-publisher',
            headers: {'Authorization': 'Bearer ${session.accessToken}'},
            body: {
              'slot': slot.name,
              'email': email,
              'password': password,
              'second_password': secondary,
            },
          )
          .timeout(const Duration(seconds: 35));
      final data = response.data;
      if (response.status != 201 ||
          data is! Map ||
          data['created'] != true ||
          data['slot'] != slot.name ||
          data['email'] != email) {
        throw StateError('Account creation was not confirmed');
      }
      status = SkoLanguageController.trParams(
        '{slot}のアカウントを作成しました。{email} でログインできます。',
        {'slot': slot.label, 'email': email},
      );
      if (mounted) {
        _password.clear();
        _email.clear();
      }
    } on FunctionException catch (error) {
      final details = error.details;
      final code = details is Map ? details['error'] : null;
      status = switch (code) {
        'email_already_used' => 'このメールアドレスはすでに登録されています。',
        'secondary_verification_failed' => '第2パスワードを確認してください。',
        'master_required' => 'マスター権限を確認できませんでした。',
        _ => '作成結果を確認できませんでした。入力内容を確認してください。',
      };
    } catch (_) {
      status = '作成結果を確認できませんでした。';
    }
    if (!mounted || !MasterOwnerAccess.currentFor(widget.client)) return;
    setState(() {
      _busy = false;
      _status = status;
    });
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: Text(SkoLanguageController.tr('告知専用アカウントの作成'))),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              DropdownButtonFormField<SkoAnnouncementSlot>(
                initialValue: _slot,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr('配信枠'),
                ),
                items: [
                  for (final slot in SkoAnnouncementSlot.values)
                    DropdownMenuItem(value: slot, child: Text(slot.label)),
                ],
                onChanged: _busy
                    ? null
                    : (slot) => setState(() {
                        _slot = slot!;
                        _status = null;
                      }),
              ),
              TextFormField(
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr('ログイン用メールアドレス'),
                ),
                validator: (value) =>
                    RegExp(
                      r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                    ).hasMatch(value!.trim())
                    ? null
                    : SkoLanguageController.tr('メールアドレスを入力してください。'),
              ),
              TextFormField(
                controller: _password,
                enabled: !_busy,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr('専用アカウントのパスワード'),
                ),
                validator: (value) =>
                    value!.trim().length >= 12 &&
                        utf8.encode(value).length <= 72
                    ? null
                    : SkoLanguageController.tr('12文字以上、72バイト以内で入力してください。'),
              ),
              TextFormField(
                controller: _secondary,
                enabled: !_busy,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr('マスターの第2パスワード'),
                ),
                validator: (value) => value!.isEmpty
                    ? SkoLanguageController.tr('第2パスワードを入力してください。')
                    : null,
              ),
              const SizedBox(height: 16),
              if (_status != null) Text(SkoLanguageController.tr(_status!)),
              FilledButton(
                onPressed: _busy ? null : _create,
                child: Text(
                  SkoLanguageController.tr(_busy ? '作成中…' : '専用アカウントを作成'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

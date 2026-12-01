import '../../branding/company_logo_text113.dart';
import '../../international/language_controller.dart';
import '../../widgets/invitation_deadline107.dart';
import 'registration_approval_message123.dart';
import 'registration_approval_actions123.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../companies/trade_company_invitation_page.dart'
    show companySignupInvitationLink;
import '../referrals/app_installation_invitation.dart';

import '../../international/countries/jp/japan_phone_rules.dart';

class CompanyRegistrationPage extends StatefulWidget {
  const CompanyRegistrationPage({
    super.key,
    required this.client,
    this.review = false,
    this.invitationFlow = false,
    this.requestPhone,
    this.requestId,
    this.invitationId,
    this.approvalAction = 'display',
  });

  final SupabaseClient client;
  final bool review;
  final bool invitationFlow;
  final String? requestPhone;
  final String? requestId;
  final String? invitationId;
  final String approvalAction;

  @override
  State<CompanyRegistrationPage> createState() =>
      _CompanyRegistrationPageState();
}

class _CompanyRegistrationPageState extends State<CompanyRegistrationPage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _form = GlobalKey<FormState>();
  List<Map<String, dynamic>> _companies = [];
  List<Map<String, dynamic>> _requests = [];
  String? _company;
  String _purpose = 'sko';
  String? _error;
  bool _busy = true;
  bool _initialActionTaken131 = false;
  final _approvalAlive123 = ValueNotifier(true);
  String _tr130(String ja, String en) =>
      SkoLanguageController.isEnglish ? en : ja;

  @override
  void initState() {
    super.initState();
    _run(_refresh, failure: '申請の読み込みに失敗しました。');
  }

  @override
  void dispose() {
    _approvalAlive123.value = false;
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    required String failure,
  }) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.code == '23505'
            ? 'この番号は申請または承認済みです。'
            : error.code == '42501'
            ? 'この操作を行う権限がありません。'
            : failure;
      });
    } catch (_) {
      if (mounted) setState(() => _error = failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    final actor = widget.client.auth.currentUser?.id;
    final result = widget.invitationId != null
        ? await widget.client.rpc(
                'app_invitation_request131',
                params: {'p_invitation_id': widget.invitationId},
              )
              as Map
        : await widget.client.rpc(
                'company_registration_inbox',
                params: {'p_master': widget.review},
              )
              as Map;
    if (!mounted || widget.client.auth.currentUser?.id != actor) return;
    setState(() {
      _companies = List<Map<String, dynamic>>.from(
        result['companies'] as List? ?? [],
      );
      _requests = List<Map<String, dynamic>>.from(result['requests'] as List)
          .where(
            (request) =>
                (widget.requestId == null ||
                    request['id'] == widget.requestId) &&
                (widget.requestPhone == null ||
                    JapanPhoneRules.normalize(
                          request['phone']?.toString() ?? '',
                        ) ==
                        JapanPhoneRules.normalize(widget.requestPhone!)),
          )
          .toList();
      if (!_companies.any((company) => company['id'] == _company)) {
        _company = _companies.length == 1
            ? _companies.single['id'] as String
            : null;
      }
    });
    if (widget.requestId != null &&
        !_initialActionTaken131 &&
        _requests.length == 1 &&
        _requests.single['decision'] == 'approved' &&
        _requests.single['registered'] != true) {
      _initialActionTaken131 = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _approvalAction130(_requests.single, widget.approvalAction);
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (widget.invitationFlow) {
      Map? prepared;
      final actor = widget.client.auth.currentUser?.id;
      await _run(() async {
        final value = await widget.client.rpc(
          'submit_company_invitation131',
          params: {
            'p_company_id': _company,
            'p_person_name': _name.text.trim(),
            'p_phone': JapanPhoneRules.normalize(_phone.text),
          },
        );
        if (!mounted || widget.client.auth.currentUser?.id != actor) return;
        if (value is! Map ||
            value['request_id'] is! String ||
            value['invitation_id'] is! String ||
            value['state'] != 'pending_registration' ||
            value['code'] is! String ||
            !RegExp(r'^[a-f0-9]{48}$').hasMatch(value['code'])) {
          throw const FormatException('Invalid invitation request');
        }
        prepared = value;
      }, failure: '招待申請を作成できませんでした。登録済みの申請をご確認ください。');
      if (!mounted ||
          prepared == null ||
          widget.client.auth.currentUser?.id != actor) {
        return;
      }
      _name.clear();
      _phone.clear();
      await _showCode(
        prepared!['code'] as String,
        workPass: false,
        phone: prepared!['phone'] as String? ?? '',
        initialAction: 'display',
      );
      if (mounted) await _run(_refresh, failure: '招待申請の状態を確認できませんでした。');
      return;
    }
    await _run(() async {
      await widget.client.rpc(
        'submit_company_registration',
        params: {
          'p_company_id': _company,
          'p_purpose': _purpose,
          'p_person_name': _name.text.trim(),
          'p_phone': JapanPhoneRules.normalize(_phone.text),
        },
      );
      if (!mounted) return;
      _name.clear();
      _phone.clear();
      await _refresh();
    }, failure: '申請を送信できませんでした。一覧を更新してご確認ください。');
  }

  Future<void> _review(Map<String, dynamic> request, String action) async {
    final actor = widget.client.auth.currentUser?.id;
    final approve = action == 'approve';
    final reissue = action == 'reissue';
    final title = reissue
        ? 'コードを再発行'
        : approve
        ? '承認'
        : '却下';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: CompanyLogoText113(SkoLanguageController.tr(title)),
        content: CompanyLogoText113(
          '${request['company_name']}　${request['person_name']}\n${request['phone']}\n\n'
          '${reissue
              ? SkoLanguageController.tr("再発行すると前のコードは失効します。")
              : approve
              ? SkoLanguageController.tr("本人と電話番号を個別に確認した場合に承認してください。")
              : SkoLanguageController.tr("この申請を却下しますか？")}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: CompanyLogoText113(SkoLanguageController.tr(title)),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        widget.client.auth.currentUser?.id != actor) {
      return;
    }

    await _run(() async {
      final code = await widget.client.rpc(
        'review_company_registration',
        params: {'p_request_id': request['id'], 'p_action': action},
      );
      if (!mounted || widget.client.auth.currentUser?.id != actor) return;
      if (code is String) {
        await _showCode(
          code,
          workPass: request['purpose'] == 'work_pass',
          phone: request['phone']?.toString() ?? '',
        );
      }
      if (mounted) await _refresh();
    }, failure: '審査結果を確認できませんでした。一覧を更新してご確認ください。');
  }

  Future<void> _showCode(
    String code, {
    required bool workPass,
    required String phone,
    String? initialAction,
  }) async {
    if (!RegExp(r'^[a-f0-9]{48}$').hasMatch(code)) {
      throw const FormatException('登録承認コードを確認できません。');
    }
    final invite =
        (skoInvitationGuideLink(code) ??
                companySignupInvitationLink(code, workPass: workPass))
            .toString();
    final actor = widget.client.auth.currentUser?.id;
    DateTime? expiry;
    try {
      final metadata = await widget.client.rpc(
        'invitation_guide_context',
        params: {'p_code': code},
      );
      if (metadata is Map) {
        expiry = DateTime.tryParse(metadata['expires_at']?.toString() ?? '');
      }
    } catch (_) {
      /* Do not reissue because a display-only lookup failed. */
    }
    if (!mounted || widget.client.auth.currentUser?.id != actor) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: CompanyLogoText113(
          workPass
              ? SkoLanguageController.tr("ワークパス登録リンク")
              : SkoLanguageController.tr("SKO招待リンク"),
        ),
        content: ValueListenableBuilder<bool>(
          valueListenable: _approvalAlive123,
          builder: (_, alive, _) {
            bool current() =>
                alive &&
                mounted &&
                widget.client.auth.currentUser?.id == actor &&
                (expiry == null || DateTime.now().isBefore(expiry));
            if (!current()) return const SizedBox.shrink();
            final message = registrationApprovalMessage123(
              code,
              invite,
              workPass: workPass,
            );
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RegistrationApprovalActions123(
                    code: code,
                    initialAction: initialAction ?? widget.approvalAction,
                    canUse: current,
                    copyCode: () async {
                      if (current()) {
                        await Clipboard.setData(ClipboardData(text: code));
                      }
                    },
                    composeSms: () async {
                      if (!current()) return;
                      if (!JapanPhoneRules.isSupportedMobile(phone)) {
                        throw StateError('Recipient unavailable');
                      }
                      final uri = Uri(
                        scheme: 'sms',
                        path: phone,
                        query: 'body=${Uri.encodeComponent(message)}',
                      );
                      if (!await launchUrl(uri)) {
                        throw StateError('SMS unavailable');
                      }
                    },
                    shareMessage: () async {
                      if (!current()) return;
                      final box =
                          dialogContext.findRenderObject() as RenderBox?;
                      await SharePlus.instance.share(
                        ShareParams(
                          text: message,
                          sharePositionOrigin: box == null
                              ? null
                              : box.localToGlobal(Offset.zero) & box.size,
                        ),
                      );
                    },
                  ),
                  InvitationDeadline107(expiresAt: expiry),
                ],
              ),
            );
          },
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: CompanyLogoText113(SkoLanguageController.tr("閉じる")),
          ),
        ],
      ),
    );
  }

  Future<void> _approvalAction130(
    Map<String, dynamic> request,
    String action,
  ) async {
    if (_busy ||
        !widget.review ||
        request['decision'] != 'approved' ||
        request['registered'] == true) {
      return;
    }
    final actor = widget.client.auth.currentUser?.id;
    await _run(
      () async {
        final value = await widget.client.rpc(
          'company_registration_approval_code130',
          params: {'p_request_id': request['id']},
        );
        if (!mounted || widget.client.auth.currentUser?.id != actor) return;
        if (value is! Map || value['status'] != 'available') {
          setState(
            () => _error = value is Map && value['status'] == 'not_stored'
                ? _tr130(
                    '以前に発行した承認コードは文字列が保存されていないため表示できません。この1回だけ「コード再発行」が必要です。自動再発行はしていません。',
                    'This older approval code was not stored for retrieval. Reissue it once to enable these actions. It has not been automatically reissued.',
                  )
                : _tr130(
                    '承認コードを使用できません。期限・登録状況を再確認してください。自動再発行はしていません。',
                    'Approval code unavailable. Check its expiry and registration status. It has not been automatically reissued.',
                  ),
          );
          return;
        }
        final code = value['code'],
            expiry = DateTime.tryParse(value['expires_at']?.toString() ?? '');
        if (code is! String ||
            !RegExp(r'^[a-f0-9]{48}$').hasMatch(code) ||
            expiry == null ||
            !expiry.isAfter(DateTime.now())) {
          throw const FormatException('Invalid approval code response');
        }
        bool current() =>
            mounted &&
            _approvalAlive123.value &&
            widget.client.auth.currentUser?.id == actor &&
            DateTime.now().isBefore(expiry);
        if (!current()) return;
        final workPass = request['purpose'] == 'work_pass';
        if (action == 'display') {
          await _showCode(
            code,
            workPass: workPass,
            phone: request['phone']?.toString() ?? '',
            initialAction: 'display',
          );
        } else if (action == 'copy') {
          await Clipboard.setData(ClipboardData(text: code));
          if (mounted && current()) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  _tr130(
                    '48文字の承認コードをコピーしました。',
                    'Copied the 48-character approval code.',
                  ),
                ),
              ),
            );
          }
        } else {
          final invite =
              (skoInvitationGuideLink(code) ??
                      companySignupInvitationLink(code, workPass: workPass))
                  .toString();
          final message = registrationApprovalMessage123(
            code,
            invite,
            workPass: workPass,
          );
          if (action == 'sms') {
            final phone = request['phone']?.toString() ?? '';
            if (!JapanPhoneRules.isSupportedMobile(phone)) {
              throw StateError('Recipient unavailable');
            }
            if (!await launchUrl(
              Uri(
                scheme: 'sms',
                path: phone,
                query: 'body=${Uri.encodeComponent(message)}',
              ),
            )) {
              throw StateError('SMS unavailable');
            }
          } else if (action == 'share') {
            final box = context.findRenderObject() as RenderBox?;
            await SharePlus.instance.share(
              ShareParams(
                text: message,
                sharePositionOrigin: box == null
                    ? null
                    : box.localToGlobal(Offset.zero) & box.size,
              ),
            );
          }
        }
      },
      failure: _tr130(
        '承認コードの操作を実行できませんでした。本人確認と登録状況を確認してください。',
        'Unable to perform the approval-code action. Verify your identity and registration status.',
      ),
    );
  }

  String _purposeLabel(Object? purpose) =>
      SkoLanguageController.tr(purpose == 'work_pass' ? 'ワークパス' : 'SKO通常利用');

  Future<void> _linkInvitation131(Map<String, dynamic> request) async {
    var linked = false;
    await _run(() async {
      await widget.client.rpc(
        'app_invitation_request131',
        params: {
          'p_invitation_id': widget.invitationId,
          'p_request_id': request['id'],
        },
      );
      await _refresh();
      linked = true;
    }, failure: '申請を関連付けできませんでした。会社と電話番号を確認してください。');
    if (mounted && linked) Navigator.of(context).pop();
  }

  Widget _requestCard(Map<String, dynamic> request) {
    final decision = request['decision'];
    final pending = decision == 'pending';
    final registered = request['registered'] == true;
    final status = switch (decision) {
      'approved' => registered ? '登録済み' : '承認済み・登録待ち',
      'rejected' => '却下',
      _ => '審査待ち',
    };
    final submitted = DateTime.tryParse(
      request['submitted_at'] as String? ?? '',
    )?.toLocal();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CompanyLogoText113(
              '${request['company_name']}　${_purposeLabel(request['purpose'])}',
            ),
            const SizedBox(height: 4),
            CompanyLogoText113('${request['person_name']}　${request['phone']}'),
            CompanyLogoText113(
              submitted == null
                  ? SkoLanguageController.tr(status)
                  : '${SkoLanguageController.tr(status)} · ${MaterialLocalizations.of(context).formatShortDate(submitted)}',
            ),
            if (widget.invitationId != null && widget.requestId == null)
              OutlinedButton(
                onPressed: _busy ? null : () => _linkInvitation131(request),
                child: Text(
                  _tr130('この申請を招待に関連付け', 'Link this request to the invitation'),
                ),
              ),
            if (widget.review &&
                (pending || (decision == 'approved' && !registered)))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    if (pending) ...[
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _review(request, 'reject'),
                        child: CompanyLogoText113(
                          SkoLanguageController.tr("却下"),
                        ),
                      ),
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _review(request, 'approve'),
                        child: CompanyLogoText113(
                          SkoLanguageController.tr("承認"),
                        ),
                      ),
                    ] else ...[
                      for (final entry in const <String, (String, String)>{
                        'display': ('承認コード表示', 'Show approval code'),
                        'copy': ('承認コードコピー', 'Copy approval code'),
                        'sms': ('SMS送信', 'Send SMS'),
                        'share': ('SMS招待文を共有', 'Share SMS invitation'),
                      }.entries)
                        OutlinedButton(
                          key: ValueKey(
                            'approval130-${request['id']}-${entry.key}',
                          ),
                          onPressed: _busy
                              ? null
                              : () => _approvalAction130(request, entry.key),
                          child: Text(_tr130(entry.value.$1, entry.value.$2)),
                        ),
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _review(request, 'reissue'),
                        child: CompanyLogoText113(
                          SkoLanguageController.tr("コード再発行"),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _applicationForm() => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.invitationFlow)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _tr130(
                '氏名・電話番号を登録するとコードを発行します。SMSで渡し、相手がアプリで登録準備を終えると承認者に通知が届きます。最後の登録承認後に利用できます。',
                'Enter the recipient’s name and phone to issue a code. Send it by SMS. Once the recipient prepares registration in the app, the reviewer receives a notification for final approval.',
              ),
            ),
          ),
        DropdownButtonFormField<String>(
          initialValue: _company,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: SkoLanguageController.tr("申請元の会社"),
          ),
          items: _companies
              .map(
                (company) => DropdownMenuItem(
                  value: company['id'] as String,
                  child: CompanyLogoText113(company['name'] as String),
                ),
              )
              .toList(),
          onChanged: _busy ? null : (value) => setState(() => _company = value),
          validator: (value) => value == null
              ? SkoLanguageController.tr("申請元の会社を選択してください。")
              : null,
        ),
        const SizedBox(height: 12),
        if (!widget.invitationFlow)
          DropdownButtonFormField<String>(
            initialValue: _purpose,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("利用目的"),
            ),
            items: [
              DropdownMenuItem(
                value: 'sko',
                child: CompanyLogoText113(SkoLanguageController.tr("SKO通常利用")),
              ),
              DropdownMenuItem(
                value: 'work_pass',
                child: CompanyLogoText113(SkoLanguageController.tr("ワークパス")),
              ),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() => _purpose = value!),
          ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _name,
          enabled: !_busy,
          maxLength: 120,
          decoration: InputDecoration(
            labelText: SkoLanguageController.tr("登録する方の氏名"),
          ),
          validator: (value) => value?.trim().isNotEmpty == true
              ? null
              : SkoLanguageController.tr("氏名を入力してください。"),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _phone,
          enabled: !_busy,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: SkoLanguageController.tr("登録する方の携帯電話番号"),
          ),
          validator: (value) => JapanPhoneRules.isSupportedMobile(value ?? '')
              ? null
              : SkoLanguageController.tr("携帯電話番号を確認してください。"),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: CompanyLogoText113(SkoLanguageController.tr("会社から申請する")),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: CompanyLogoText113(
        widget.review
            ? SkoLanguageController.tr("会社からの利用申請")
            : SkoLanguageController.tr("SKO・ワークパス利用申請"),
      ),
      actions: [
        IconButton(
          tooltip: SkoLanguageController.tr("一覧を更新"),
          onPressed: _busy
              ? null
              : () => _run(_refresh, failure: '申請の読み込みに失敗しました。'),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: CompanyLogoText113(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (!widget.review && _companies.isNotEmpty) ...[
              _applicationForm(),
              const SizedBox(height: 24),
              CompanyLogoText113(
                SkoLanguageController.tr("申請履歴"),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
            if (!_busy && _error == null && _requests.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: CompanyLogoText113(
                  !widget.review && _companies.isEmpty
                      ? SkoLanguageController.tr("会社の管理者が申請できます。")
                      : SkoLanguageController.tr("申請はありません。"),
                ),
              ),
            ..._requests.map(_requestCard),
          ],
        ),
      ),
    ),
  );
}

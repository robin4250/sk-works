import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../settings/registration_approval_actions123.dart';
import '../../branding/company_logo_text113.dart';
import '../../international/language_switcher.dart';
import '../../widgets/invitation_deadline107.dart';
import '../../international/language_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../international/countries/jp/japan_phone_rules.dart';
import '../referrals/registration_completion_page.dart';
import '../referrals/app_installation_invitation.dart';
import 'trade_company_repository.dart';

const customerInvitationTitle = '取引会社への招待';
const companySignupInvitationTitle = 'SKO招待・会社登録';
const workPassInvitationTitle = 'ワークパス登録';

Uri companySignupInvitationLink(String code, {bool workPass = false}) {
  final route = workPass ? 'work_pass' : 'sko';
  return Uri.https(
    'app.skojapan.com',
    '/',
  ).replace(fragment: '/?${route}_invite=$code');
}

({String code, String title})? readTradeCompanyInvitation(Uri uri) {
  final match = RegExp(
    r'^/?[?](customer|subcontractor|sko|work_pass)_invite=([a-f0-9]{48})$',
  ).firstMatch(uri.fragment);
  if (match == null) return null;
  return (
    code: match.group(2)!,
    title: switch (match.group(1)) {
      'customer' => customerInvitationTitle,
      'subcontractor' => '協力会社への招待',
      'work_pass' => workPassInvitationTitle,
      _ => companySignupInvitationTitle,
    },
  );
}

class TradeCompanyInvitationPage extends StatefulWidget {
  const TradeCompanyInvitationPage({
    super.key,
    required this.client,
    required this.contact,
    required this.mode,
  });
  final SupabaseClient client;
  final TradeCompanyRecord contact;
  final TradeCompanyPageMode mode;

  @override
  State<TradeCompanyInvitationPage> createState() =>
      _TradeCompanyInvitationPageState();
}

class _TradeCompanyInvitationPageState
    extends State<TradeCompanyInvitationPage> {
  late final _phone = TextEditingController(
    text: widget.contact.representativePhone,
  );
  DateTime _start = DateTime.now();
  String? _link;
  String? _guideLink;
  String? _code131;
  String? _actor131;
  DateTime? _expiresAt;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    if (!JapanPhoneRules.isSupportedMobile(_phone.text)) {
      setState(() => _error = '招待する代表者の携帯電話番号を確認してください。');
      return;
    }
    final actor = widget.client.auth.currentUser?.id;
    setState(() {
      _busy = true;
      _link = null;
      _error = null;
    });
    try {
      final code = await widget.client.rpc(
        'prepare_trade_company_invitation131',
        params: {
          'p_trade_company_id': widget.contact.id,
          'p_sender_role': widget.mode.name,
          'p_phone': JapanPhoneRules.normalize(_phone.text),
          'p_start_month': DateTime(
            _start.year,
            _start.month,
          ).toIso8601String().split('T').first,
        },
      );
      if (!mounted ||
          actor != widget.client.auth.currentUser?.id ||
          code is! String ||
          !RegExp(r'^[a-f0-9]{48}$').hasMatch(code)) {
        return;
      }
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
        /* The issued invitation remains valid; show unknown expiry. */
      }
      if (!mounted || actor != widget.client.auth.currentUser?.id) return;
      final link = Uri.https(
        'app.skojapan.com',
        '/',
      ).replace(fragment: '/?${widget.mode.name}_invite=$code');
      setState(() {
        _code131 = code;
        _actor131 = actor;
        _expiresAt = expiry;
        _link = link.toString();
        _guideLink = skoInvitationGuideLink(code)?.toString();
      });
    } on PostgrestException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.message.startsWith('会社')
              ? error.message
              : '招待を発行できませんでした。連携設定と登録状況をご確認ください。',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = '招待を発行できませんでした。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      bottom: skoLanguageAppBarBottom(context),
      title: CompanyLogoText113(SkoLanguageController.tr("会社をSKOに招待")),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            CompanyLogoText113(
              widget.contact.name,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            CompanyLogoText113(
              widget.mode == TradeCompanyPageMode.customer
                  ? SkoLanguageController.tr(
                      "相手を取引会社として招待します。相手側では自社が協力会社になります。",
                    )
                  : SkoLanguageController.tr(
                      "相手を協力会社として招待します。相手側では自社が取引会社になります。",
                    ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phone,
              enabled: !_busy && _link == null,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: SkoLanguageController.tr("代表者の携帯電話番号"),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _start,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (mounted && date != null) {
                        setState(() {
                          _start = date;
                          _link = null;
                          _code131 = null;
                          _guideLink = null;
                        });
                      }
                    },
              child: CompanyLogoText113(
                SkoLanguageController.trParams("連携開始月　{value0}年{value1}月", {
                  "value0": _start.year,
                  "value1": _start.month,
                }),
              ),
            ),
            const SizedBox(height: 12),
            if (_error != null)
              CompanyLogoText113(SkoLanguageController.trError(_error!)),
            if (_link == null)
              FilledButton(
                onPressed: _busy ? null : _prepare,
                child: CompanyLogoText113(SkoLanguageController.tr("招待リンクを発行")),
              )
            else ...[
              InvitationDeadline107(expiresAt: _expiresAt),
              CompanyLogoText113(
                SkoLanguageController.tr(
                  "招待リンクを確認済みの連絡先から代表者本人に渡してください。有効期限は24時間です。",
                ),
              ),
              if (_code131 != null && _guideLink != null)
                RegistrationApprovalActions123(
                  code: _code131!,
                  canUse: () =>
                      mounted &&
                      _actor131 != null &&
                      _actor131 == widget.client.auth.currentUser?.id &&
                      (_expiresAt == null ||
                          DateTime.now().isBefore(_expiresAt!)),
                  copyCode: () =>
                      Clipboard.setData(ClipboardData(text: _code131!)),
                  composeSms: () async {
                    final message = skoInitialCodeMessage131(
                      _code131!,
                      _guideLink!,
                    );
                    if (!await launchUrl(
                      Uri(
                        scheme: 'sms',
                        path: JapanPhoneRules.normalize(_phone.text),
                        query: 'body=${Uri.encodeComponent(message)}',
                      ),
                    )) {
                      throw StateError('SMS unavailable');
                    }
                  },
                  shareMessage: () async {
                    final box = context.findRenderObject() as RenderBox?;
                    await SharePlus.instance.share(
                      ShareParams(
                        text: skoInitialCodeMessage131(_code131!, _guideLink!),
                        sharePositionOrigin: box == null
                            ? null
                            : box.localToGlobal(Offset.zero) & box.size,
                      ),
                    );
                  },
                ),
            ],
          ],
        ),
      ),
    ),
  );
}

class TradeCompanyInvitationAcceptancePage extends StatefulWidget {
  const TradeCompanyInvitationAcceptancePage({
    super.key,
    required this.client,
    this.code = '',
    this.approvedRequestId131,
    required this.onDone,
    required this.title,
    this.onOpenDirectory,
  }) : assert(code != '' || approvedRequestId131 != null);
  final SupabaseClient client;
  final String code;
  final String? approvedRequestId131;
  final VoidCallback onDone;
  final String title;
  final VoidCallback? onOpenDirectory;

  @override
  State<TradeCompanyInvitationAcceptancePage> createState() =>
      _TradeCompanyInvitationAcceptancePageState();
}

class _TradeCompanyInvitationAcceptancePageState
    extends State<TradeCompanyInvitationAcceptancePage> {
  Map? _invite;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool accept = false}) async {
    final actor = widget.client.auth.currentUser?.id;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await widget.client.rpc(
        widget.approvedRequestId131 == null ? 'trade_company_invitation' : 'approved_trade_invitation_resume131',
        params: widget.approvedRequestId131 == null
          ? {'p_code': widget.code, 'p_accept': accept}
          : {'p_request_id': widget.approvedRequestId131!, 'p_accept': accept},
      );
      if (mounted && actor == widget.client.auth.currentUser?.id) {
        setState(() => _invite = data as Map);
      }
    } on PostgrestException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.message.startsWith('会社')
              ? error.message
              : '招待を確認できません。招待された番号のアカウントと有効期限をご確認ください。',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = '招待を確認できませんでした。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final invite = _invite;
    final accepted = invite?['accepted'] == true;
    final senderIsCustomer = invite?['local_role'] == 'customer';
    final senderRole = senderIsCustomer ? '取引会社' : '協力会社';
    final receiverRole = senderIsCustomer ? '協力会社' : '取引会社';
    final sender = invite?['sender']?.toString().trim();
    final title = sender == null || sender.isEmpty
        ? widget.title
        : SkoLanguageController.trParams('{sender}から{kind}のご案内です', {
            'sender': sender,
            'kind': SkoLanguageController.tr('$receiverRole登録'),
          });
    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),
        title: CompanyLogoText113(SkoLanguageController.tr(title), maxLines: 2),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                CompanyLogoText113(SkoLanguageController.trError(_error!)),
              if (invite != null) ...[
                CompanyLogoText113(
                  accepted
                      ? SkoLanguageController.tr("連携が完了しました")
                      : SkoLanguageController.tr("④ 会社の関係を確認"),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                CompanyLogoText113(
                  SkoLanguageController.trParams("招待元　{value0}", {
                    "value0": invite['sender'],
                  }),
                ),
                CompanyLogoText113(
                  SkoLanguageController.trParams("自社　{value0}", {
                    "value0": invite['receiver'],
                  }),
                ),
                CompanyLogoText113(
                  SkoLanguageController.trParams("自社から見た関係　{value0}", {
                    "value0": senderRole,
                  }),
                ),
                CompanyLogoText113(
                  SkoLanguageController.trParams("連携開始月　{value0}", {
                    "value0": invite['start_month'],
                  }),
                ),
                const SizedBox(height: 16),
                if (accepted)
                  CompanyLogoText113(
                    SkoLanguageController.trParams(
                      "双方の「連携会社登録」に反映されました。自社では招待元が「{value0}」、相手側では自社が「{value1}」と表示されます。",
                      {"value0": senderRole, "value1": receiverRole},
                    ),
                  )
                else
                  FilledButton(
                    onPressed: _busy ? null : () => _load(accept: true),
                    child: CompanyLogoText113(
                      SkoLanguageController.tr("④ 承認して連携する"),
                    ),
                  ),
              ] else if (!_busy)
                OutlinedButton(
                  onPressed: _load,
                  child: CompanyLogoText113(SkoLanguageController.tr("再確認")),
                ),
              if (accepted && widget.onOpenDirectory != null)
                OutlinedButton(
                  onPressed: _busy ? null : widget.onOpenDirectory,
                  child: CompanyLogoText113(
                    SkoLanguageController.tr("連携会社登録を開く"),
                  ),
                ),
              if (accepted && kIsWeb && !_busy)
                RegistrationCompletionActions(onContinue: widget.onDone)
              else if (accepted)
                FilledButton(
                  onPressed: _busy ? null : widget.onDone,
                  child: CompanyLogoText113(
                    SkoLanguageController.tr("⑤ 完了して進む"),
                  ),
                )
              else if (_error != null)
                TextButton(
                  onPressed: _busy ? null : widget.onDone,
                  child: CompanyLogoText113(SkoLanguageController.tr("招待を閉じる")),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

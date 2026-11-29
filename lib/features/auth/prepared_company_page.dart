import '../../branding/company_logo_text113.dart';
import 'package:flutter/material.dart';
import '../../international/language_controller.dart';
import 'prepared_company_repository.dart';

class PreparedCompanyPage extends StatefulWidget {
  const PreparedCompanyPage({
    super.key,
    required this.offers,
    required this.repository,
    required this.onCompleted,
    required this.onRefresh,
    required this.onSignOut,
  });
  final List<PreparedCompanyOffer> offers;
  final PreparedCompanyRepository repository;
  final VoidCallback onCompleted, onRefresh;
  final Future<void> Function() onSignOut;
  @override
  State<PreparedCompanyPage> createState() => _PreparedCompanyPageState();
}

class _PreparedCompanyPageState extends State<PreparedCompanyPage> {
  bool _busy = false;
  bool _confirming = false;
  String? _error;
  Future<void> _accept(PreparedCompanyOffer offer) async {
    if (_busy || _confirming || !offer.actionable) return;
    setState(() => _confirming = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: CompanyLogoText113(
          SkoLanguageController.trParams('{company}を受け取る', {
            'company': offer.companyName,
          }),
        ),
        content: CompanyLogoText113(
          SkoLanguageController.tr(
            offer.canAcceptTest
                ? '検証用の管理者として、この会社を開きます。社長ご本人の登録完了にはなりません。'
                : offer.isEmployee
                ? '準備済みの従業員情報にご本人のIDを接続します。続けて本登録情報を提出し、所属会社の承認を受けてください。この操作だけでは本登録は完了しません。'
                : 'この会社を管理者として受け取ります。準備済みの会社と実績を引き継ぎます。',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: CompanyLogoText113(SkoLanguageController.tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: CompanyLogoText113(SkoLanguageController.tr('確認して受け取る')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => _confirming = false);
    if (confirmed != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.accept(offer);
      if (mounted) widget.onCompleted();
    } catch (_) {
      if (mounted) {
        setState(() => _error = '受領できませんでした。再読み込みして、ログインと準備状況を確認してください。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(SkoLanguageController.tr('準備済みの会社・従業員登録')),
        actions: [
          TextButton(
            onPressed: _busy || _confirming ? null : widget.onSignOut,
            child: CompanyLogoText113(SkoLanguageController.tr('ログアウト')),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                CompanyLogoText113(
                  SkoLanguageController.tr(
                    '会社や出勤を作り直す必要はありません。会社名・ご本人の名前と登録する立場を確認してください。',
                  ),
                ),
                const SizedBox(height: 16),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: CompanyLogoText113(
                      SkoLanguageController.tr(_error!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                for (final offer in widget.offers)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CompanyLogoText113(
                            offer.companyName,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          CompanyLogoText113(
                            SkoLanguageController.trParams(
                              offer.isEmployee ? '従業員：{name}' : '代表者：{name}',
                              {
                                'name':
                                    offer.personName ??
                                    offer.representativeName,
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          CompanyLogoText113(
                            SkoLanguageController.tr(
                              offer.canAcceptTest
                                  ? '検証用登録・本人未受領'
                                  : offer.canClaimOwner
                                  ? '本人の受領待ち'
                                  : offer.canClaimEmployee
                                  ? '従業員IDの接続後、本登録情報の提出と会社の承認が必要です。'
                                  : offer.isEmployee
                                  ? '会社の管理者の受領と従業員登録の準備を待っています。'
                                  : '会社の準備を進めています。',
                            ),
                          ),
                          if (offer.actionable) ...[
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _busy || _confirming
                                  ? null
                                  : () => _accept(offer),
                              child: CompanyLogoText113(
                                SkoLanguageController.tr(
                                  offer.canAcceptTest
                                      ? '検証用の会社を開く'
                                      : offer.isEmployee
                                      ? '従業員として本登録へ進む'
                                      : 'この会社を受け取る',
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _busy || _confirming ? null : widget.onRefresh,
                  icon: const Icon(Icons.refresh),
                  label: CompanyLogoText113(SkoLanguageController.tr('再読み込み')),
                ),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

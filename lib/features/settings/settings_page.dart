import 'prepared_partner_admin_page.dart';
import 'app_build_tile.dart';
import 'company_registration_page.dart';
import 'company_review_access_page.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'master_owner_access.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../auth/panel_seven_page.dart';
import '../auth/panel_seven_repository.dart';

import '../notifications/notification_bell.dart';
import '../notifications/sko_announcements.dart';
import '../notifications/sko_announcement_account_page.dart';
import '../referrals/app_referral_personal_entry.dart';
import '../referrals/app_referral_repository.dart';
import '../companies/company_profile_review_page.dart';
import '../companies/company_link_page.dart';
import '../companies/trade_company_repository.dart';
import '../help/floating_help_controller.dart';
import '../../branding/sko_theme.dart';
import '../../international/language_controller.dart';
import 'company_module_settings_page.dart';
import 'company_rate_settings_page.dart';
import 'company_work_category_page.dart';
import 'company_payroll_rates_page.dart';
import 'master_device_management_page.dart';
import 'master_device_repository.dart';
import 'master_feature_controls_page.dart';
import 'master_operations_dashboard_page.dart';
import '../security/security_incident_page.dart';
import '../security/master_self_audit_page.dart';
import '../security/security_actor_boundary.dart';
import 'master_protected_page.dart';
import 'master_recovery_contacts_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.client});
  final SupabaseClient? client;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _loading = true;
  bool _canManageCompany = false;
  bool _isMasterAdmin = false;
  StreamSubscription<dynamic>? _masterChanges;
  int _loadGeneration = 0;
  String? _companyId;
  bool _canReadPayrollRates = false;
  String? _loadError;
  String _languageCode = SkoLanguageController.languageCode;
  bool _floatingHelpEnabled = true;
  bool _appNotificationSoundEnabled = true;

  SupabaseClient? get _client =>
      widget.client ?? MasterOwnerAccess.defaultClient;
  bool get _usesCloud => _client != null;

  @override
  void initState() {
    super.initState();
    if (_client != null) {
      _masterChanges = _client!.auth.onAuthStateChange.listen(
        (_) {
          if (!mounted) {
            return;
          }
          setState(() {
            _isMasterAdmin = false;
            _canManageCompany = false;
            _canReadPayrollRates = false;
            _companyId = null;
          });
          _load();
        },
        onError: (Object _) {
          _loadGeneration++;
          if (mounted) {
            setState(() {
              _isMasterAdmin = false;
              _canManageCompany = false;
              _canReadPayrollRates = false;
              _companyId = null;
              _loading = false;
              _loadError = 'ログイン状態を確認できません。画面を開き直してください。';
            });
          }
        },
      );
    }
    _load();
  }

  @override
  void dispose() {
    _loadGeneration++;
    _masterChanges?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      await FloatingHelpController.load();
      _floatingHelpEnabled = FloatingHelpController.enabled.value;
      final personalPrefs = await SharedPreferences.getInstance();
      _appNotificationSoundEnabled =
          personalPrefs.getBool('sko_app_notification_sound_enabled') ?? true;
      if (_usesCloud) {
        await _loadFromCloud(generation);
      }
    } catch (error) {
      if (generation == _loadGeneration) {
        _loadError = '設定の読み込みに失敗しました: $error';
      }
    }

    if (!mounted || generation != _loadGeneration) {
      return;
    }
    setState(() => _loading = false);
  }

  Future<void> _loadFromCloud(int generation) async {
    final session = _client!.auth.currentSession;
    void check() {
      if (!mounted ||
          generation != _loadGeneration ||
          session == null ||
          session.isExpired ||
          !identical(session, _client!.auth.currentSession)) {
        throw StateError('Session changed');
      }
    }

    check();
    final user = _client!.auth.currentUser;
    if (user == null) {
      throw StateError('ログイン情報がありません。');
    }

    final memberships = await _client!
        .from('company_members')
        .select('company_id, role')
        .eq('user_id', user.id)
        .limit(1);
    check();
    if (memberships.isEmpty) {
      throw StateError('会社への所属情報がありません。');
    }

    final companyId = memberships.first['company_id'] as String;
    final role = memberships.first['role']?.toString() ?? 'viewer';
    _canManageCompany = role == 'owner' || role == 'admin';
    _canReadPayrollRates = _canManageCompany || role == 'viewer';

    final masterRepository = _client == null
        ? null
        : MasterDeviceRepository.forClient(_client!);
    if (masterRepository != null) {
      try {
        final master = await masterRepository.isMasterAdmin();
        check();
        _isMasterAdmin = master;
      } catch (_) {
        if (generation == _loadGeneration) {
          _isMasterAdmin = false;
        }
      }
    }
    final companies = await _client!
        .from('companies')
        .select('id')
        .eq('id', companyId)
        .limit(1);
    check();
    if (companies.isEmpty) {
      throw StateError('会社情報が見つかりません。');
    }

    _companyId = companyId;
    _languageCode = SkoLanguageController.languageCode;
  }

  Widget _accountEntry() => Card(
    child: ListTile(
      leading: const Icon(Icons.manage_accounts_outlined),
      title: Text(SkoLanguageController.tr("アカウント設定")),
      subtitle: Text(SkoLanguageController.tr("ログイン方法・パスワードの設定状況。使い方は右上の？へ")),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              PanelSevenPage(repository: PanelSevenRepository(_client!)),
        ),
      ),
    ),
  );

  Future<void> _setLanguage(String code) async {
    if (_languageCode == code) return;
    setState(() => _languageCode = code);
    try {
      await SkoLanguageController.setLanguage(
        code,
        saveCloud: _usesCloud && _canManageCompany,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${SkoLanguageController.tr('設定の保存に失敗しました')}: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr('設定')),
        actions: const [SkoNotificationBell()],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_outlined, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        SkoLanguageController.tr(_loadError!),
                        textAlign: TextAlign.center,
                      ),
                      if (_usesCloud) _accountEntry(),
                      const AppBuildTile(),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _load,
                        child: Text(SkoLanguageController.tr("再読み込み")),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const AppBuildTile(),
                  if (_usesCloud) _accountEntry(),
                  if (_usesCloud)
                    AppReferralPersonalEntry(
                      repository: AppReferralRepository(_client!),
                    ),
                  Text(
                    SkoLanguageController.tr('表示言語'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SegmentedButton<String>(
                        segments: [
                          ButtonSegment<String>(
                            value: 'ja',
                            label: Text(SkoLanguageController.tr("日本語")),
                          ),
                          ButtonSegment<String>(
                            value: 'en',
                            label: Text('English'),
                          ),
                        ],
                        selected: {_languageCode},
                        onSelectionChanged: (values) {
                          if (values.isNotEmpty) {
                            _setLanguage(values.first);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    SkoLanguageController.tr('ヘルプ表示'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: SwitchListTile(
                      value: _floatingHelpEnabled,
                      secondary: const Icon(Icons.help_outline),
                      title: Text(
                        SkoLanguageController.tr('フローティングヘルプ'),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(
                        SkoLanguageController.tr(
                          'ONにすると画面右下の？ボタンからいつでも使い方を確認できます。ボタンは長押しで好きな位置へ移動できます。',
                        ),
                      ),
                      onChanged: (value) async {
                        setState(() => _floatingHelpEnabled = value);
                        await FloatingHelpController.setEnabled(value);
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    SkoLanguageController.tr("通知設定"),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: SwitchListTile(
                      value: _appNotificationSoundEnabled,
                      secondary: Icon(
                        _appNotificationSoundEnabled
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_off_outlined,
                      ),
                      title: Text(
                        SkoLanguageController.tr("アプリの通知音設定"),
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(
                        SkoLanguageController.tr(
                          "OFFにするとアプリ全体の通知音を鳴らしません。グループごとの通知音設定とは別です。",
                        ),
                      ),
                      onChanged: (value) async {
                        setState(() => _appNotificationSoundEnabled = value);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool(
                          'sko_app_notification_sound_enabled',
                          value,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    SkoLanguageController.tr('表示カラー'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<SkoPalette>(
                    valueListenable: SkoThemeController.palette,
                    builder: (context, selectedPalette, _) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                SkoLanguageController.tr('テーマカラー'),
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                SkoLanguageController.tr(
                                  "文字・アイコン・ボタン・背景などへ一括で反映します。",
                                ),
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final palette in SkoTheme.palettes)
                                    ChoiceChip(
                                      selected:
                                          selectedPalette.key == palette.key,
                                      avatar: CircleAvatar(
                                        radius: 8,
                                        backgroundColor: palette.brand,
                                      ),
                                      label: Text(
                                        SkoLanguageController.tr(palette.label),
                                      ),
                                      onSelected: (_) =>
                                          SkoThemeController.setPalette(
                                            palette.key,
                                          ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  if (_usesCloud) ...[
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.cloud_done_outlined),
                        title: Text(
                          SkoLanguageController.tr("Supabaseクラウド接続中"),
                        ),
                        subtitle: Text(
                          SkoLanguageController.tr("この設定は会社のクラウドデータに保存されます"),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_canManageCompany) ...[
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.link_outlined),
                          title: Text(
                            SkoLanguageController.tr("SKO・ワークパス利用申請"),
                          ),
                          subtitle: Text(
                            SkoLanguageController.tr("会社から申請する・申請状況を確認する"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  CompanyRegistrationPage(client: _client!),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.link_outlined),
                          title: Text(SkoLanguageController.tr("会社検索・連携設定")),
                          subtitle: Text(
                            SkoLanguageController.tr(
                              "利用のON／OFF・開始月付き申請・承認履歴。相手の承認後に双方の会社一覧へ登録します。操作方法は右上の？から確認できます。",
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            final repository =
                                TradeCompanyRepository.maybeCreate();
                            if (repository == null) return;
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => CompanyLinkPage(
                                  repository: repository,
                                  mode: TradeCompanyPageMode.customer,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.business_outlined),
                          title: Text(SkoLanguageController.tr("連携会社情報の更新確認")),
                          subtitle: Text(
                            SkoLanguageController.tr(
                              "変更通知のON／OFF・旧情報と更新候補の比較。確認した場合だけ登録内容を更新します。操作方法は右上の？から確認できます。",
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CompanyProfileReviewPage(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ExpansionTile(
                          leading: const Icon(Icons.tune_outlined),
                          title: Text(SkoLanguageController.tr("関連設定")),
                          children: [
                            ListTile(
                              leading: const Icon(Icons.schedule_outlined),
                              title: Text(
                                SkoLanguageController.tr("勤務区分の自動入力"),
                              ),
                              subtitle: Text(
                                SkoLanguageController.tr("日勤・夜勤の出勤時刻と会社の休日"),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: _companyId == null
                                  ? null
                                  : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => CompanyWorkCategoryPage(
                                          companyId: _companyId!,
                                        ),
                                      ),
                                    ),
                            ),
                            ListTile(
                              leading: const Icon(Icons.currency_yen_outlined),
                              title: Text(
                                SkoLanguageController.tr("消費税・福利厚生費・旧単価"),
                              ),
                              subtitle: Text(
                                SkoLanguageController.tr(
                                  "登録済みの消費税率・福利厚生費率・残業・早出・夜勤・休日",
                                ),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CompanyRateSettingsPage(
                                    companyId: _companyId,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_canReadPayrollRates && _companyId != null) ...[
                      Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(23),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                            width: 1.8,
                          ),
                        ),
                        child: Container(
                          margin: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: ListTile(
                            leading: const Icon(Icons.percent_outlined),
                            title: Text(
                              SkoLanguageController.tr("会社共通の税率・保険料率"),
                            ),
                            subtitle: Text(
                              _canManageCompany
                                  ? SkoLanguageController.tr("社会保険・雇用保険・所得税資料")
                                  : SkoLanguageController.tr("料率・適用月・情報元の閲覧"),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CompanyPayrollRatesPage(
                                  companyId: _companyId!,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_canManageCompany &&
                        _client != null &&
                        _companyId ==
                            '0f117273-0a06-4a2f-85ec-720a3c9f4cf4') ...[
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.business_outlined),
                          title: Text(SkoLanguageController.tr('協力会社の特例登録')),
                          subtitle: Text(
                            SkoLanguageController.tr('対象2社の準備・検証・本人への引き継ぎ'),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  PreparedPartnerAdminPage(client: _client!),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_isMasterAdmin &&
                        MasterOwnerAccess.currentFor(_client)) ...[
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.campaign_outlined),
                          title: Text(SkoLanguageController.tr("SKO通知案内の配信")),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => MasterProtectedPage(
                                title: 'SKO通知案内の配信',
                                child: SkoAnnouncementPublishPage(
                                  client: _client!,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.policy_outlined),
                          title: Text(SkoLanguageController.tr("会社からの利用申請")),
                          subtitle: Text(
                            SkoLanguageController.tr("SKO通常利用・ワークパスの申請を審査する"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) {
                                final review = CompanyReviewAccessPage(
                                  client: _client!,
                                );
                                return kIsWeb
                                    ? review
                                    : MasterProtectedPage(
                                        title: '会社からの利用申請',
                                        child: review,
                                      );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.history_outlined),
                          title: Text(SkoLanguageController.tr("本人の実監査ログ")),
                          subtitle: Text(
                            SkoLanguageController.tr("マスター操作と本人の認証記録・各最新100件"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MasterProtectedPage(
                                title: '本人の実監査ログ',
                                child: SecurityActorBoundary(
                                  child: MasterSelfAuditPage(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.policy_outlined),
                          title: Text(SkoLanguageController.tr("セキュリティ記録")),
                          subtitle: Text(
                            SkoLanguageController.tr("検知・収集状態・調査記録を確認"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MasterProtectedPage(
                                title: 'セキュリティ記録',
                                child: SecurityActorBoundary(
                                  child: SecurityIncidentPage(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.widgets_outlined),
                          title: Text(
                            SkoLanguageController.tr("利用機能のON／OFF（保管中）"),
                          ),
                          subtitle: Text(
                            SkoLanguageController.tr("用途は検討中。既存設定の確認のみ"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MasterProtectedPage(
                                title: '利用機能のON／OFF（保管中）',
                                child: CompanyModuleSettingsPage(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.dashboard_outlined),
                          title: Text(
                            SkoLanguageController.tr("Master ダッシュボード"),
                          ),
                          subtitle: Text(
                            SkoLanguageController.tr("SKO全体の集計値を確認"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MasterProtectedPage(
                                title: 'Master ダッシュボード',
                                child: MasterOperationsDashboardPage(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.tune_outlined),
                          title: Text(SkoLanguageController.tr("Master 機能設定")),
                          subtitle: Text(
                            SkoLanguageController.tr("車両管理・ルート配車を安全にON / OFF"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MasterProtectedPage(
                                title: 'Master 機能設定',
                                child: MasterFeatureControlsPage(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.admin_panel_settings_outlined,
                          ),
                          title: Text(SkoLanguageController.tr("マスターデバイス管理")),
                          subtitle: Text(
                            SkoLanguageController.tr("信頼済み端末の確認・ロック・登録解除"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MasterProtectedPage(
                                title: 'マスターデバイス管理',
                                child: MasterDeviceManagementPage(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.emergency_outlined),
                          title: Text(
                            SkoLanguageController.tr("Master 緊急復旧設定"),
                          ),
                          subtitle: Text(
                            SkoLanguageController.tr("2系統の復旧メールを安全に登録"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MasterProtectedPage(
                                title: 'Master 緊急復旧設定',
                                child: MasterRecoveryContactsPage(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.person_add_alt_1_outlined),
                          title: Text(SkoLanguageController.tr("告知専用アカウントの作成")),
                          subtitle: Text(
                            SkoLanguageController.tr("SKOJAPAN.com運営チーム・告知用枠"),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => MasterProtectedPage(
                                title: '告知専用アカウントの作成',
                                child: SkoAnnouncementAccountPage(
                                  client: _client!,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                ],
              ),
      ),
    );
  }
}

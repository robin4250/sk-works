import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../chat/chat_friends_page.dart';
import '../notifications/notification_bell.dart';
import '../notifications/sko_announcements.dart';
import '../personal_vault/personal_vault_screen.dart';
import '../profile/personal_details_page.dart';
import '../settings/app_build_tile.dart';

const personalHomePreviewEnabled = bool.fromEnvironment(
  'SKO_PERSONAL_HOME_PREVIEW_ENABLED',
);

class PersonalHomePage extends StatelessWidget {
  const PersonalHomePage({
    super.key,
    required this.onCompanySetup,
    required this.onSignOut,
    this.workPassOnly = false,
    this.retirementVault = false,
  });

  final VoidCallback onCompanySetup;
  final Future<void> Function() onSignOut;
  final bool workPassOnly;
  final bool retirementVault;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr("ワークパス")),
        actions: [
          const SkoNotificationBell(),
          TextButton(
            onPressed: onSignOut,
            child: Text(SkoLanguageController.tr("ログアウト")),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  SkoLanguageController.tr("個人ホーム"),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(SkoLanguageController.tr("会社の所属なし")),
                const AppBuildTile(),
                const SizedBox(height: 16),
                const SkoAnnouncementCards(home: true),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(SkoLanguageController.tr("個人情報")),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => const PersonalDetailsPage(),
                          ),
                        ),
                      ),
                      if (retirementVault && SupabaseBackend.isInitialized)
                        ListTile(
                          leading: const Icon(Icons.folder_outlined),
                          title: Text(SkoLanguageController.tr("本人の書類保管倉庫")),
                          subtitle: Text(
                            SkoLanguageController.tr("給与明細・出勤表・資格証画像"),
                          ),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => PersonalVaultScreen(
                                client: SupabaseBackend.client,
                                retirementArchive: true,
                              ),
                            ),
                          ),
                        ),
                      ListTile(
                        leading: const Icon(Icons.people_outline),
                        title: Text(SkoLanguageController.tr("友達")),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => const ChatFriendsPage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!workPassOnly) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: onCompanySetup,
                    child: Text(SkoLanguageController.tr("会社を登録する")),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

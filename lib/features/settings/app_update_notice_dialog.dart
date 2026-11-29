import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

import 'app_update_check_service.dart';

class AppUpdateNoticeDialog extends StatelessWidget {
  const AppUpdateNoticeDialog({
    super.key,
    required this.notice,
    required this.onOpenStore,
    this.onLater,
  });

  final AppUpdateNoticeData notice;
  final VoidCallback onOpenStore;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final required = notice.isRequired;
    return PopScope(
      canPop: !required,
      child: AlertDialog(
        title: Text(
          required
              ? SkoLanguageController.tr("アプリの更新が必要です")
              : SkoLanguageController.tr("新しいバージョンがあります"),
        ),
        content: Text(
          SkoLanguageController.trParams(
            "現在: {value0}\n最新: {value1}\n\n{value2}",
            {
              "value0": notice.currentVersion,
              "value1": notice.latestVersion,
              "value2": required
                  ? SkoLanguageController.tr("安全にSKOを利用するため、App Storeから更新してください。")
                  : SkoLanguageController.tr("App Storeから最新版へ更新できます。"),
            },
          ),
        ),
        actions: [
          if (!required)
            TextButton(
              onPressed: onLater ?? () => Navigator.of(context).pop(),
              child: Text(SkoLanguageController.tr("あとで")),
            ),
          FilledButton(
            onPressed: onOpenStore,
            child: Text(SkoLanguageController.tr("App Storeで更新")),
          ),
        ],
      ),
    );
  }
}

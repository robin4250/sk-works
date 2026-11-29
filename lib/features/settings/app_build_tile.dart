import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../international/language_controller.dart';

class AppBuildTile extends StatefulWidget {
  const AppBuildTile({super.key});

  @override
  State<AppBuildTile> createState() => _AppBuildTileState();
}

class _AppBuildTileState extends State<AppBuildTile> {
  late final _package = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return FutureBuilder<PackageInfo>(
      future: _package,
      builder: (context, snapshot) {
        final package = snapshot.data;
        final label = SkoLanguageController.tr('ビルド番号');
        final value = switch (package) {
          PackageInfo(version: final version, buildNumber: final build)
              when version.isNotEmpty && build.isNotEmpty =>
            '$version ($build)',
          _ when snapshot.connectionState == ConnectionState.done =>
            SkoLanguageController.tr('取得できませんでした'),
          _ => SkoLanguageController.tr('取得中…'),
        };
        return ListTile(title: Text(label), subtitle: SelectableText(value));
      },
    );
  }
}

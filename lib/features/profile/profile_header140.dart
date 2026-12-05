import 'package:flutter/material.dart';

import '../../branding/company_logo_text113.dart';
import '../../international/language_controller.dart';

/// Cover includes the former duplicate-name area; Account retains the name field.
class ProfileHeader140 extends StatelessWidget {
  const ProfileHeader140({super.key, this.cover, this.avatar});
  final ImageProvider? cover, avatar;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) => ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        key: const ValueKey('profile-cover140'),
        height: (size.maxWidth / 3.2).clamp(160.0, 240.0) + 44,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: Theme.of(context).colorScheme.primaryContainer),
            if (cover != null)
              Image(
                image: cover!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, __, ___) => const SizedBox(),
              ),
            Center(
              child: DecoratedBox(
                key: const ValueKey('profile-avatar140'),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.surface,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: CircleAvatar(
                    radius: 58,
                    backgroundImage: avatar,
                    child: avatar == null
                        ? const Icon(Icons.person, size: 58)
                        : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Two compact, accessible actions beside the account title, never over photos.
class ProfileAccountHeading140 extends StatelessWidget {
  const ProfileAccountHeading140({
    super.key,
    required this.onChangeAvatar,
    required this.onChangeCover,
    this.busy = false,
  });
  final VoidCallback? onChangeAvatar, onChangeCover;
  final bool busy;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) => Row(
      key: const ValueKey('profile-account-heading140'),
      children: [
        Expanded(
          child: CompanyLogoText113(
            SkoLanguageController.isEnglish ? 'Account' : 'アカウント',
            style:
                (size.maxWidth < 300
                        ? Theme.of(context).textTheme.titleSmall
                        : Theme.of(context).textTheme.titleMedium)
                    ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          key: const ValueKey('profile-avatar-change140'),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: SkoLanguageController.isEnglish
              ? 'Change profile photo'
              : 'プロフィール写真を変更',
          onPressed: onChangeAvatar,
          icon: const Icon(Icons.camera_alt_outlined),
        ),
        IconButton(
          key: const ValueKey('profile-cover-change140'),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: SkoLanguageController.isEnglish
              ? 'Change cover photo'
              : '背景写真を変更',
          onPressed: onChangeCover,
          icon: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_photo_alternate_outlined),
        ),
      ],
    ),
  );
}

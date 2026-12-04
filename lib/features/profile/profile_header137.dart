import 'package:flutter/material.dart';
import '../../international/language_controller.dart';

class ProfileHeader137 extends StatelessWidget {
  const ProfileHeader137({
    super.key,
    this.cover,
    this.avatar,
    required this.onChangeCover,
    required this.onChangeAvatar,
    this.busy = false,
  });
  final ImageProvider? cover, avatar;
  final VoidCallback? onChangeCover, onChangeAvatar;
  final bool busy;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final coverHeight = (size.maxWidth / 3.2).clamp(120.0, 210.0);
      final theme = Theme.of(context);
      return SizedBox(
        height: coverHeight + 64,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: coverHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ColoredBox(
                  color: theme.colorScheme.primaryContainer,
                  child: cover == null
                      ? null
                      : Image(
                          image: cover!,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.low,
                          errorBuilder: (_, __, ___) => const SizedBox(),
                        ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: FilledButton.tonalIcon(
                onPressed: onChangeCover,
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: Text(
                  SkoLanguageController.isEnglish ? 'Cover photo' : '背景写真',
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.colorScheme.surface,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 58,
                          backgroundImage: avatar,
                          child: avatar == null
                              ? const Icon(Icons.person, size: 58)
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: IconButton.filled(
                            tooltip: SkoLanguageController.tr('写真を変更'),
                            onPressed: onChangeAvatar,
                            icon: const Icon(Icons.camera_alt_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

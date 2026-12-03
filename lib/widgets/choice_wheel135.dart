import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/supabase_backend.dart';
import '../international/language_controller.dart';

class ChoiceWheelItem135 {
  const ChoiceWheelItem135({required this.id, required this.label});
  final String id, label;
}

/// Only an explicit confirmation returns an ID. Labels are presentation only;
/// the caller's existing site/route/worker identity is preserved unchanged.
Future<String?> showChoiceWheel135(
  BuildContext context, {
  required String title,
  required List<ChoiceWheelItem135> items,
  String? initialId,
  String? confirmLabel,
}) async {
  final choices = List<ChoiceWheelItem135>.unmodifiable(items);
  final ids = <String>{};
  for (final item in choices) {
    if (item.id.trim().isEmpty ||
        item.label.trim().isEmpty ||
        !ids.add(item.id)) {
      throw ArgumentError(
        'Choice IDs must be unique and nonempty; labels must be nonempty.',
      );
    }
  }
  if (choices.isEmpty || !context.mounted) return null;
  if (initialId != null && !ids.contains(initialId)) {
    throw ArgumentError.value(
      initialId,
      'initialId',
      'Not an available choice',
    );
  }
  final owner = ModalRoute.of(context);
  final navigator = Navigator.of(context); // useRootNavigator: false
  final initialized = SupabaseBackend.isInitialized;
  final session = initialized
      ? SupabaseBackend.client.auth.currentSession
      : null;
  var invalidated = false;
  var finished = false;
  DialogRoute<String>? route;
  bool current() =>
      !finished &&
      !invalidated &&
      context.mounted &&
      (owner == null || owner.isActive) &&
      SupabaseBackend.isInitialized == initialized &&
      (!initialized ||
          identical(SupabaseBackend.client.auth.currentSession, session));
  void cancel() {
    invalidated = true;
    final owned = route;
    if (owned != null && owned.isActive && navigator.mounted) {
      // Never pop a different dialog/page that might now be above this wheel.
      navigator.removeRoute(owned);
    }
  }

  final subscription = initialized
      ? SupabaseBackend.client.auth.onAuthStateChange.listen((event) {
          if (event.session?.user.id != session?.user.id ||
              event.session?.accessToken != session?.accessToken ||
              !current()) {
            cancel();
          }
        }, onError: (Object error, StackTrace stack) => cancel())
      : null;
  final timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
    if (!current()) cancel();
  });
  FocusManager.instance.primaryFocus?.unfocus();
  route = DialogRoute<String>(
    context: context,
    settings: const RouteSettings(name: 'sko-choice-wheel135'),
    builder: (_) => _ChoiceWheelDialog135(
      title: title,
      items: choices,
      initialIndex: initialId == null
          ? 0
          : choices.indexWhere((e) => e.id == initialId),
      isCurrent: current,
      confirmLabel: confirmLabel,
    ),
  );
  try {
    final result = await navigator.push<String>(route);
    return current() && ids.contains(result) ? result : null;
  } finally {
    finished = true;
    timer.cancel();
    await subscription?.cancel();
  }
}

class _ChoiceWheelDialog135 extends StatefulWidget {
  const _ChoiceWheelDialog135({
    required this.title,
    required this.items,
    required this.initialIndex,
    required this.isCurrent,
    this.confirmLabel,
  });
  final String title;
  final List<ChoiceWheelItem135> items;
  final int initialIndex;
  final bool Function() isCurrent;
  final String? confirmLabel;
  @override
  State<_ChoiceWheelDialog135> createState() => _ChoiceWheelDialog135State();
}

class _ChoiceWheelDialog135State extends State<_ChoiceWheelDialog135> {
  late int _index = widget.initialIndex;
  late final _controller = FixedExtentScrollController(initialItem: _index);
  String _t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    if (widget.isCurrent()) Navigator.of(context).pop(widget.items[_index].id);
  }

  void _move(int step) {
    if (!widget.isCurrent()) return;
    final next = (_index + step).clamp(0, widget.items.length - 1);
    setState(() => _index = next);
    _controller.animateToItem(
      next,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final theme = Theme.of(context);
    final extent = MediaQuery.textScalerOf(context).scale(18) * 2 + 16;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
        const SingleActivator(LogicalKeyboardKey.enter): _confirm,
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Focus(
        autofocus: true,
        child: AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          title: Text(SkoLanguageController.tr(widget.title)),
          scrollable: true,
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: extent * 3,
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      brightness: theme.brightness,
                      primaryColor: theme.colorScheme.primary,
                    ),
                    child: CupertinoPicker(
                      key: const ValueKey('choice-wheel135'),
                      itemExtent: extent,
                      scrollController: _controller,
                      onSelectedItemChanged: (index) =>
                          setState(() => _index = index),
                      children: [
                        for (final item in widget.items)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                item.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.items[_index].label,
                    key: const ValueKey('choice-wheel-current135'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const ValueKey('choice-wheel-cancel135'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(_t('キャンセル', 'Cancel')),
            ),
            FilledButton(
              key: const ValueKey('choice-wheel-confirm135'),
              onPressed: _confirm,
              child: Text(widget.confirmLabel ?? _t('決定', 'Use selection')),
            ),
          ],
        ),
      ),
    );
  }
}

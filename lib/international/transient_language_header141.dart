import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/sko_orientation_policy.dart';
import 'language_controller.dart';
import 'language_pack_registry.dart';

/// One application-wide five-second window. Route/theme rebuilds do not restart it.
class SkoTransientLanguageHeader141 extends StatefulWidget {
  const SkoTransientLanguageHeader141({
    super.key,
    required this.child,
    this.now,
  });
  final Widget child;
  @visibleForTesting
  final DateTime Function()? now;
  @override
  State<SkoTransientLanguageHeader141> createState() => _HeaderState141();
}

class _HeaderState141 extends State<SkoTransientLanguageHeader141>
    with WidgetsBindingObserver {
  Timer? _timer;
  DateTime? _until;
  bool _visible = true, _saving = false;
  late String _language;
  DateTime _now() => widget.now?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _language = SkoLanguageController.languageCode;
    SkoLanguageController.pack.addListener(_packChanged);
    SkoOrientationPolicy.signatureActive.addListener(_signatureChanged);
    WidgetsBinding.instance.addObserver(this);
    _restart();
  }

  void _signatureChanged() {
    if (mounted) setState(() {});
  }

  void _packChanged() {
    final code = SkoLanguageController.languageCode;
    if (code == _language) return;
    _language = code;
    _restart(languageChanged: true);
  }

  void _hide() {
    _timer?.cancel();
    _timer = null;
    if (mounted && _visible) setState(() => _visible = false);
  }

  void _restart({bool languageChanged = false}) {
    _timer?.cancel();
    _until = _now().add(const Duration(seconds: 5));
    if (mounted && (!_visible || languageChanged)) {
      setState(() => _visible = true);
    }
    _timer = Timer(const Duration(seconds: 5), _hide);
  }

  Future<void> _select(String code) async {
    if (_saving) return;
    _restart(); // Selecting the already-selected language also gives five seconds.
    if (code == SkoLanguageController.languageCode) return;
    setState(() => _saving = true);
    try {
      await SkoLanguageController.setLanguage(code, saveCloud: false);
    } catch (_) {
      // Preserve the readable choice even if local browser storage is unavailable.
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve(code);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
        _restart();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _until != null &&
        !_now().isBefore(_until!)) {
      _hide();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    SkoLanguageController.pack.removeListener(_packChanged);
    SkoOrientationPolicy.signatureActive.removeListener(_signatureChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showHeader = _visible && !SkoOrientationPolicy.signatureActive.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          Material(
            key: const ValueKey('sko-language-header141'),
            color: theme.colorScheme.surface,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
                child: LayoutBuilder(
                  builder: (context, constraints) => Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final (code, label) in [
                        ('ja', '日本語'),
                        ('en', 'English'),
                      ])
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth,
                          ),
                          child: TextButton(
                            key: ValueKey('sko-header-language-$code-141'),
                            onPressed: _saving ? null : () => _select(code),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              backgroundColor:
                                  code == SkoLanguageController.languageCode
                                  ? theme.colorScheme.primaryContainer
                                  : null,
                              foregroundColor:
                                  code == SkoLanguageController.languageCode
                                  ? theme.colorScheme.onPrimaryContainer
                                  : theme.colorScheme.primary,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(label, softWrap: false),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          key: const ValueKey('sko-language-content141'),
          child: MediaQuery(
            data: showHeader
                ? MediaQuery.of(context).removePadding(removeTop: true)
                : MediaQuery.of(context),
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

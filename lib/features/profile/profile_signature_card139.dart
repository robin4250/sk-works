import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import '../daily_reports/personal_report_signature_store133.dart';
import '../daily_reports/signature_capture_page.dart';

class ProfileSignatureIdentity139 {
  const ProfileSignatureIdentity139({
    required this.actor,
    required this.company,
    required this.worker,
    required this.name,
  });
  final String actor, company, worker, name;
  bool sameAs(ProfileSignatureIdentity139 other) =>
      actor == other.actor &&
      company == other.company &&
      worker == other.worker &&
      name == other.name;
}

/// The adapter supplies live session changes and the authenticated worker only.
abstract class ProfileSignatureAccess139 {
  String? get scope;
  Stream<String?> get changes;
  Future<ProfileSignatureIdentity139?> loadIdentity();
  Future<PersonalReportSignatureStore133> loadStore();
}

/// Stores a personal shortcut, never a signed/finalized daily report.
class ProfileSignatureCard139 extends StatefulWidget {
  const ProfileSignatureCard139({super.key, required this.access});
  final ProfileSignatureAccess139 access;
  @override
  State<ProfileSignatureCard139> createState() =>
      _ProfileSignatureCard139State();
}

class _ProfileSignatureCard139State extends State<ProfileSignatureCard139> {
  late final String? _scope;
  StreamSubscription<String?>? _subscription;
  Route<SignatureResult>? _captureRoute;
  ProfileSignatureIdentity139? _identity;
  SignatureResult? _signature;
  bool _invalid = false, _loading = true, _busy = false;
  String? _error;

  String _text(String ja, String en) =>
      SkoLanguageController.isEnglish ? en : ja;
  bool get _current =>
      mounted && !_invalid && _scope != null && widget.access.scope == _scope;
  Future<void> _check() async {
    if (!_current) throw StateError('session_changed');
    await Future<void>.delayed(Duration.zero);
    if (!_current) throw StateError('session_changed');
  }

  void _invalidate() {
    if (!mounted || _invalid) return;
    _closeCapture();
    setState(() {
      _invalid = true;
      _identity = null;
      _signature = null;
    });
  }

  void _closeCapture() {
    final route = _captureRoute;
    _captureRoute = null;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = route.navigator;
      if (navigator != null && navigator.mounted && route.isActive) {
        navigator.removeRoute(route);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _scope = widget.access.scope;
    _subscription = widget.access.changes.listen(
      (value) {
        if (value != _scope || widget.access.scope != _scope) _invalidate();
      },
      onError: (Object _) => _invalidate(),
      onDone: _invalidate,
    );
    unawaited(_load());
  }

  @override
  void didUpdateWidget(ProfileSignatureCard139 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.access, oldWidget.access)) _invalidate();
  }

  @override
  void dispose() {
    _closeCapture();
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _load() async {
    if (!_current) {
      _invalidate();
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _check();
      final identity = await widget.access.loadIdentity();
      await _check();
      final store = identity == null ? null : await widget.access.loadStore();
      await _check();
      final saved = identity == null
          ? null
          : store!.read(
              actor: identity.actor,
              company: identity.company,
              name: identity.name,
            );
      setState(() {
        _identity = identity;
        _signature = saved;
        _loading = false;
      });
    } catch (_) {
      if (!_current) {
        _invalidate();
        return;
      }
      setState(() {
        _loading = false;
        _error = _text('サインを読み込めません。', 'Could not load your signature.');
      });
    }
  }

  Future<void> _register() async {
    final identity = _identity;
    if (!_current || _busy || identity == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _check();
      if (!mounted) return;
      final route = MaterialPageRoute<SignatureResult>(
        fullscreenDialog: true,
        builder: (_) => SignatureCapturePage(
          title: _text('日報の本人サイン', 'My daily report signature'),
          signerLabel: _text('氏名', 'Name'),
          initialSignerName: identity.name,
          fullscreenOwnSignature140: true,
          submitLabel: _text('登録', 'Register'),
        ),
      );
      _captureRoute = route;
      final result = await Navigator.of(context).push<SignatureResult>(route);
      if (identical(_captureRoute, route)) _captureRoute = null;
      await _check();
      if (result == null) return;
      if (result.signerName != identity.name || !result.hasDrawableInk) {
        throw const FormatException('signature_identity_mismatch');
      }
      final fresh = await widget.access.loadIdentity();
      await _check();
      if (fresh == null || !fresh.sameAs(identity)) {
        throw StateError('worker_changed');
      }
      final store = await widget.access.loadStore();
      await _check();
      await store.save(
        actor: identity.actor,
        company: identity.company,
        name: identity.name,
        signature: result,
      );
      await _check();
      final saved = store.read(
        actor: identity.actor,
        company: identity.company,
        name: identity.name,
      );
      if (saved == null ||
          jsonEncode(saved.toJson()) != jsonEncode(result.toJson())) {
        throw StateError('signature_save_unverified');
      }
      if (!mounted) return;
      setState(() {
        _signature = saved;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _text(
              '日報で使うサインを登録しました。',
              'Your daily report signature is registered.',
            ),
          ),
        ),
      );
    } catch (_) {
      if (!_current) {
        _invalidate();
        return;
      }
      setState(() {
        _error = _text(
          '登録できませんでした。もう一度お試しください。',
          'Could not register your signature. Please try again.',
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    if (!_current || _invalid) return const SizedBox.shrink();
    if (!_loading && _identity == null && _error == null) {
      return const SizedBox.shrink();
    }
    return Card(
      key: const ValueKey('profile-own-signature139'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _text('日報の本人サイン', 'My daily report signature'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              _text('この端末の日報で使います。', 'Used for daily reports on this device.'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_signature case final signature?) ...[
              const SizedBox(height: 8),
              InkWell(
                key: const ValueKey('profile-signature-preview139'),
                onTap: _busy ? null : _register,
                child: SignaturePreview(
                  strokes: signature.strokes,
                  canvasSize: signature.canvasSize,
                  height: 84,
                  preserveCanvasAspect: true,
                ),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  _error!,
                  key: const ValueKey('profile-signature-error139'),
                ),
              ),
            const SizedBox(height: 8),
            if (_identity != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Tooltip(
                  message: _text(
                    '日報で使うサインを登録・変更',
                    'Register or replace your daily report signature',
                  ),
                  child: OutlinedButton.icon(
                    key: const ValueKey('profile-signature-register139'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(fontSize: 13),
                    ),
                    onPressed: _busy ? null : _register,
                    icon: const Icon(Icons.draw_outlined, size: 18),
                    label: Text(
                      _signature == null
                          ? _text('自分のサインを登録', 'Register my signature')
                          : _text('書き直して登録', 'Write a new signature'),
                    ),
                  ),
                ),
              )
            else if (_error != null)
              TextButton(
                onPressed: _load,
                child: Text(_text('再読み込み', 'Reload')),
              ),
          ],
        ),
      ),
    );
  }
}

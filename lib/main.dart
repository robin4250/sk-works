import 'features/auth/secure_onboarding_pages.dart';
import 'features/support/support_invitation_route147.dart';
import 'features/support/support_invitation_page147.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:app_links/app_links.dart';

import 'app_v2.dart';
import 'features/companies/company_invitation_tab.dart';
import 'features/auth/invitation_launch_context.dart';
import 'features/auth/invitation_installation_destination.dart';
import 'features/companies/trade_company_invitation_page.dart';
import 'branding/sko_theme.dart';
import 'data/supabase_backend.dart';
import 'international/language_controller.dart';
import 'international/language_switcher.dart';
import 'widgets/sko_orientation_policy.dart';
import 'startup/app_startup.dart';

export 'app_v2.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var nativeEmployeeLaunch = false;
  final launchUri = await prepareAppStartup(
    initializeOrientation: () => SkoOrientationPolicy.initialize(
      WidgetsBinding.instance.platformDispatcher.implicitView,
    ),
    loadTheme: SkoThemeController.load,
    initializeBackend: SupabaseBackend.initializeIfConfigured,
    loadLanguage: (uri) => SkoLanguageController.loadLocal(launchUri: uri),
    resolveLaunchUri: () async {
      var uri = Uri.base;
      if (!kIsWeb) {
        try {
          final initial = await AppLinks().getInitialLink();
          if (initial != null) {
            final employeeUri = employeeRegistrationLaunchUri(initial);
            nativeEmployeeLaunch = employeeUri != null;
            uri =
                supportInvitationLaunchUri147(initial) ??
                employeeUri ??
                ((isEmployeeRegistrationLinkRoute(initial) ||
                        isSupportInvitationRoute147(initial))
                    ? Uri.https(
                        'app.skojapan.com',
                        '/',
                      ).replace(fragment: '/?guide_invite=invalid')
                    : uri);
          }
        } catch (_) {}
      }
      return uri;
    },
  );
  final uri = launchUri;
  final invitationFragment = resolveInvitationLaunchFragment(
    uri,
    readCompanyInvitationTab(),
  );
  if (invitationFragment != null) writeCompanyInvitationTab(invitationFragment);
  final invitationUri = uri.replace(fragment: invitationFragment ?? '');
  if (isSupportInvitationRoute147(uri) &&
      supportInvitationToken147(uri) == null) {
    writeCompanyInvitationTab('');
    runApp(
      const NativeEmployeeInvitationReceiver(
        initialChild: UnavailableInvitationApp(),
      ),
    );
    return;
  }
  final supportToken = supportInvitationToken147(invitationUri);
  if (supportToken != null) {
    runApp(
      NativeEmployeeInvitationReceiver(
        initialChild: SupportInvitationApp147(token: supportToken),
      ),
    );
    return;
  }
  final pendingInvitation = readTradeCompanyInvitation(invitationUri);
  final guideMatch = RegExp(
    r'^/?[?]guide_invite=([0-9a-f-]{36})$',
  ).firstMatch(invitationUri.fragment);
  final invitationCode = pendingInvitation?.code ?? guideMatch?.group(1);
  DateTime? invitationExpiry;
  var invitationUsed = false;
  String? invitationHeading;
  String? invitationSender;
  String? invitationKind;
  var employeeInvitationOnly = false;
  var guideVerified = false;
  final guideRequested =
      hasInvitationGuideRequest(uri) ||
      hasInvitationGuideRequest(invitationUri);
  if (invitationCode != null && SupabaseBackend.isInitialized) {
    try {
      final info = await SupabaseBackend.client
          .rpc('invitation_guide_context', params: {'p_code': invitationCode})
          .timeout(const Duration(seconds: 3));
      if (info is Map &&
          info['sender'] is String &&
          (info['sender'] as String).trim().isNotEmpty) {
        final kind = switch (info['kind']) {
          'employee' => '従業員登録',
          'admin' => 'サブ管理者としての従業員登録',
          'customer' => '取引会社登録',
          'partner' => '協力会社登録',
          'workpass' => 'ワークパス登録',
          'sko' => 'SKO登録',
          'general' => 'SKO利用開始',
          _ => null,
        };
        employeeInvitationOnly = validEmployeeGuideContext(info);
        if (kind != null) {
          guideVerified = true;
          invitationExpiry = DateTime.tryParse(
            info['expires_at']?.toString() ?? '',
          );
          invitationUsed = info['invitation_used'] == true;
          invitationSender = info['sender'] as String;
          invitationKind = kind;
          invitationHeading = '${info['sender']}から$kindのご案内です';
        }
      }
    } catch (_) {
      // Existing links continue to open if invitation display data is unavailable.
    }
  }
  if (guideRequested &&
      (!guideVerified || (nativeEmployeeLaunch && !employeeInvitationOnly))) {
    runApp(
      const NativeEmployeeInvitationReceiver(
        initialChild: UnavailableInvitationApp(),
      ),
    );
    return;
  }
  runApp(
    NativeEmployeeInvitationReceiver(
      initialInvitationCode: nativeEmployeeLaunch ? invitationCode : null,
      initialChild: SkWorksApp(
        companyInvitation: pendingInvitation,
        invitationHeading: invitationHeading,
        invitationSender: invitationSender,
        invitationKind: invitationKind,
        employeeInvitationOnly: employeeInvitationOnly,
        invitationLifecycle: InvitationGuideLifecycle(
          expiresAt: invitationExpiry,
          invitationUsed: invitationUsed,
          installationDestination: await InvitationInstallationDestination.load(
            invitationUri,
          ),
        ),
      ),
    ),
  );
}

/// Invalid invitation links have no path into unrelated registration choices.
class UnavailableInvitationApp extends StatelessWidget {
  const UnavailableInvitationApp({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: SkoLanguageController.pack,
    builder: (context, _, __) {
      final english = SkoLanguageController.languageCode == 'en';
      return MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SkoLanguageSwitcher(),
                  const SizedBox(height: 24),
                  Text(
                    english ? 'Invitation unavailable' : '招待を確認できません',
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    english
                        ? 'Open the link in the SMS again. If the invitation has expired, ask your company for a new invitation.'
                        : 'SMSのリンクをもう一度開いてください。有効期限が切れている場合は、会社の担当者へ新しい招待をご依頼ください。',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Warm links preserve Auth state. Only the employee-specific path is observed;
/// OAuth callbacks continue to be owned exclusively by Supabase.
class NativeEmployeeInvitationReceiver extends StatefulWidget {
  const NativeEmployeeInvitationReceiver({
    super.key,
    required this.initialChild,
    this.initialInvitationCode,
    this.links,
    this.lookup,
  });
  final Widget initialChild;
  final String? initialInvitationCode;
  final Stream<Uri>? links;
  final Future<Object?> Function(String)? lookup;
  @override
  State<NativeEmployeeInvitationReceiver> createState() =>
      _NativeEmployeeInvitationReceiverState();
}

class _NativeEmployeeInvitationReceiverState
    extends State<NativeEmployeeInvitationReceiver> {
  StreamSubscription<Uri>? _links;
  Widget? _child;
  int _generation = 0;
  String? _lastCode;
  @override
  void initState() {
    super.initState();
    _lastCode = widget.initialInvitationCode;
    if (widget.links != null) {
      _links = widget.links!.listen(_receive);
    } else if (!kIsWeb) {
      _links = AppLinks().uriLinkStream.listen(_receive);
    }
  }

  Future<void> _receive(Uri incoming) async {
    if (isSupportInvitationRoute147(incoming)) {
      ++_generation;
      final token = supportInvitationToken147(incoming);
      setState(
        () => _child = token == null
            ? const UnavailableInvitationApp()
            : SupportInvitationApp147(token: token),
      );
      return;
    }
    final uri = employeeRegistrationLaunchUri(incoming);
    if (uri == null) {
      if (isEmployeeRegistrationLinkRoute(incoming)) {
        ++_generation;
        setState(() => _child = const UnavailableInvitationApp());
      }
      return;
    }
    final code = Uri.splitQueryString(
      uri.fragment.substring(2),
    )['guide_invite']!;
    if (code == _lastCode) return;
    _lastCode = code;
    final generation = ++_generation;
    setState(
      () => _child = const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
    );
    try {
      final info =
          await (widget.lookup?.call(code) ??
                  SupabaseBackend.client.rpc(
                    'invitation_guide_context',
                    params: {'p_code': code},
                  ))
              .timeout(const Duration(seconds: 8));
      if (!mounted || generation != _generation) return;
      if (!validEmployeeGuideContext(info)) {
        throw StateError('Unavailable invitation');
      }
      final language = uri.queryParameters['lang'];
      if (language != null) {
        await SkoLanguageController.setLanguage(language, saveCloud: false);
      }
      if (!mounted || generation != _generation) return;
      final sender = (info as Map)['sender'] as String;
      final kind = info['kind'] == 'admin' ? 'サブ管理者としての従業員登録' : '従業員登録';
      setState(
        () => _child = SkWorksApp(
          key: ValueKey('employee-invitation-$code'),
          invitationHeading: '$senderから$kindのご案内です',
          invitationSender: sender,
          invitationKind: kind,
          employeeInvitationOnly: true,
          invitationLifecycle: InvitationGuideLifecycle(
            expiresAt: DateTime.tryParse(info['expires_at']?.toString() ?? ''),
            invitationUsed: info['invitation_used'] == true,
          ),
        ),
      );
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _child = const UnavailableInvitationApp());
      }
    }
  }

  @override
  void dispose() {
    _links?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _child ?? widget.initialChild;
}

class SupportInvitationApp147 extends StatefulWidget {
  const SupportInvitationApp147({super.key, required this.token});
  final String token;
  @override
  State<SupportInvitationApp147> createState() =>
      _SupportInvitationApp147State();
}

class _SupportInvitationApp147State extends State<SupportInvitationApp147> {
  SecureAuthEntry? _entry;
  bool _completed = false;
  @override
  Widget build(BuildContext context) => _entry == null
      ? ValueListenableBuilder(
          valueListenable: SkoLanguageController.pack,
          builder: (context, _, child) => MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: SupportInvitationGuide147(
              token: widget.token,
              onContinue: (entry) => setState(() => _entry = entry),
            ),
          ),
        )
      : SkWorksApp(
          initialAuthEntry: _entry,
          supportInvitationPending: !_completed,
          authenticatedHomeBuilder: (signOut) =>
              _completed ||
                  SupabaseBackend
                          .client
                          .auth
                          .currentUser
                          ?.appMetadata['sko_support_sub_id']
                      is String
              ? HomePage(onSignOut: signOut)
              : SupportInvitationClaim147(
                  token: widget.token,
                  onSignOut: signOut,
                  onOpenMain: () => setState(() => _completed = true),
                ),
        );
}

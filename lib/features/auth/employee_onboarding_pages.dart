import '../../branding/company_logo_text113.dart';
import 'package:url_launcher/url_launcher.dart';
import 'invitation_installation_destination.dart';
import '../../international/language_switcher.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../international/language_controller.dart';
import 'employee_onboarding_repository.dart';
import 'secure_onboarding_repository.dart';

Future<void> _showOnboardingHelp(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: CompanyLogoText113(SkoLanguageController.tr(title)),
      content: CompanyLogoText113(SkoLanguageController.tr(message)),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: CompanyLogoText113(SkoLanguageController.tr('閉じる')),
        ),
      ],
    ),
  );
}

Widget _onboardingHelpButton(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return IconButton(
    tooltip: SkoLanguageController.tr('この画面の使い方'),
    icon: const Icon(Icons.help_outline),
    onPressed: () =>
        _showOnboardingHelp(context, title: title, message: message),
  );
}

String _employeeRegistrationStatus(String companyName) {
  if (SkoLanguageController.isEnglish) {
    return companyName.isEmpty
        ? 'Employee registration in progress'
        : 'Registering as an employee of $companyName';
  }
  return companyName.isEmpty ? '従業員として登録中です' : '$companyNameの従業員として登録中です';
}

class EmployeePrimaryPasswordPage extends StatefulWidget {
  const EmployeePrimaryPasswordPage({
    super.key,
    required this.name,
    this.companyName = '',
    required this.onCompleted,
    required this.onSignOut,
  });

  final String name;
  final String companyName;
  final VoidCallback onCompleted;
  final Future<void> Function() onSignOut;

  @override
  State<EmployeePrimaryPasswordPage> createState() =>
      _EmployeePrimaryPasswordPageState();
}

class _EmployeePrimaryPasswordPageState
    extends State<EmployeePrimaryPasswordPage> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  bool _obscureConfirm = true;
  String? _message;

  SecureOnboardingRepository? get _repository =>
      SecureOnboardingRepository.maybeCreate();

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repository = _repository;
    if (repository == null) return;
    if (_password.text.length < 8) {
      setState(
        () => _message = SkoLanguageController.tr('本パスワードは8文字以上で設定してください。'),
      );
      return;
    }
    if (_password.text != _confirm.text) {
      setState(
        () => _message = SkoLanguageController.tr('確認用の本パスワードが一致していません。'),
      );
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await repository.setEmployeePrimaryPassword(_password.text);
      widget.onCompleted();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = '${SkoLanguageController.tr('本パスワードを設定できませんでした')}: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),
        title: CompanyLogoText113(SkoLanguageController.tr('本パスワード設定')),
        actions: [
          _onboardingHelpButton(
            context,
            title: SkoLanguageController.tr('本パスワード設定'),
            message: SkoLanguageController.tr(
              '初期パスワードでのログイン後、これから使う本パスワードを8文字以上で2回入力します。',
            ),
          ),
          TextButton(
            onPressed: _busy ? null : widget.onSignOut,
            child: CompanyLogoText113(SkoLanguageController.tr('ログアウト')),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CompanyLogoText113(
                        _employeeRegistrationStatus(widget.companyName),
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      const Icon(Icons.lock_reset_outlined, size: 54),
                      const SizedBox(height: 14),
                      CompanyLogoText113(
                        SkoLanguageController.isEnglish
                            ? 'Welcome, ${widget.name}. Initial sign-in is complete.'
                            : SkoLanguageController.trParams(
                                "{value0}さん、初期ログインできました",
                                {"value0": widget.name},
                              ),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      CompanyLogoText113(
                        SkoLanguageController.tr(
                          '初期パスワードはここで終了です。これから使う本パスワードを2回入力してください。',
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _password,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('本パスワード'),
                          prefixIcon: const Icon(Icons.password_outlined),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirm,
                        obscureText: _obscureConfirm,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('本パスワード（確認）'),
                          prefixIcon: const Icon(Icons.password_outlined),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 10),
                        CompanyLogoText113(
                          SkoLanguageController.tr(_message!),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _busy ? null : _save,
                        icon: const Icon(Icons.arrow_forward),
                        label: CompanyLogoText113(SkoLanguageController.tr('本パスワードを設定して次へ')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EmployeeProfileOnboardingPage extends StatefulWidget {
  const EmployeeProfileOnboardingPage({
    super.key,
    required this.name,
    this.companyName = '',
    required this.onSubmitted,
    required this.onSignOut,
    this.repository,
    this.imagePicker,
    this.claimedInviteId,
  });

  final String name;
  final String companyName;
  final String? claimedInviteId;
  final VoidCallback onSubmitted;
  final Future<void> Function() onSignOut;
  final EmployeeOnboardingRepository? repository;
  final Future<XFile?> Function(ImageSource source)? imagePicker;

  @override
  State<EmployeeProfileOnboardingPage> createState() =>
      _EmployeeProfileOnboardingPageState();
}

class _EmployeeProfileOnboardingPageState
    extends State<EmployeeProfileOnboardingPage>
    with WidgetsBindingObserver {
  final _address = TextEditingController();
  final _family = TextEditingController();
  final _emergencyRelation = TextEditingController();
  final _emergencyName = TextEditingController();
  final _emergencyPhone = TextEditingController();
  final _emergencyAddress = TextEditingController();
  final _picker = ImagePicker();
  late final EmployeeOnboardingRepository? _repository;
  StreamSubscription<dynamic>? _authSubscription;
  String? _actorId;
  bool _identityChanged = false;
  bool _foreground = false;
  int _epoch = 0;
  EmployeeOnboardingPhotoCapability? _photoCapability;

  @override
  void initState() {
    super.initState();
    _foreground =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    _repository =
        widget.repository ?? EmployeeOnboardingRepository.maybeCreate();
    _actorId = _repository?.currentUserId;
    _authSubscription = _repository?.authChanges.listen((state) {
      if (state.session?.user.id != _actorId) {
        _identityChanged = true;
        _epoch++;
        if (mounted) {
          setState(() => _message = 'ログイン状態が変わったため送信を中断しました。入力内容は保持しています。');
        }
      }
    });
    unawaited(_loadPhotoCapability());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (state != AppLifecycleState.resumed) {
      _epoch++;
    } else if (!_busy && !_identityChanged) {
      unawaited(_loadPhotoCapability());
    }
  }

  EmployeeOnboardingRequest _request() {
    final epoch = _epoch;
    return _repository!.beginRequest(
      () =>
          mounted &&
          _foreground &&
          !_identityChanged &&
          _actorId != null &&
          _repository!.currentUserId == _actorId &&
          _epoch == epoch,
    );
  }

  Future<void> _loadPhotoCapability() async {
    final repository = _repository;
    if (repository == null || !_foreground || _identityChanged) return;
    try {
      final request = _request();
      final capability = await repository.loadPhotoCapability(request: request);
      request.check();
      setState(() => _photoCapability = capability);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = '写真登録の状態を確認できませんでした。入力内容を保持しています。送信時に再確認します。',
        );
      }
    }
  }

  String _bloodType = 'A';
  XFile? _portrait;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _epoch++;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_authSubscription?.cancel());
    _address.dispose();
    _family.dispose();
    _emergencyRelation.dispose();
    _emergencyName.dispose();
    _emergencyPhone.dispose();
    _emergencyAddress.dispose();
    super.dispose();
  }

  Future<XFile?> _pick(String label) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: CompanyLogoText113(
                SkoLanguageController.isEnglish
                    ? 'Take $label with camera'
                    : SkoLanguageController.trParams("{value0}をカメラで撮影", {
                        "value0": label,
                      }),
              ),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: CompanyLogoText113(
                SkoLanguageController.isEnglish
                    ? 'Choose $label from photos'
                    : SkoLanguageController.trParams("{value0}を写真から選ぶ", {
                        "value0": label,
                      }),
              ),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return null;
    if (widget.imagePicker != null) return widget.imagePicker!(source);
    return _picker.pickImage(source: source, imageQuality: 88, maxWidth: 2400);
  }

  bool get _textComplete =>
      _address.text.trim().isNotEmpty &&
      _family.text.trim().isNotEmpty &&
      _emergencyRelation.text.trim().isNotEmpty &&
      _emergencyName.text.trim().isNotEmpty &&
      _emergencyPhone.text.trim().isNotEmpty &&
      _emergencyAddress.text.trim().isNotEmpty;

  Future<void> _submit() async {
    final repository = _repository;
    if (repository == null || _busy) return;
    if (!_textComplete) {
      setState(() => _message = SkoLanguageController.tr('未入力または未撮影の項目があります。'));
      return;
    }
    final fields = <String, String>{
      'address': _address.text,
      'blood_type': _bloodType,
      'family_composition': _family.text,
      'emergency_relation': _emergencyRelation.text,
      'emergency_name': _emergencyName.text,
      'emergency_phone': _emergencyPhone.text,
      'emergency_address': _emergencyAddress.text,
    };
    final portrait = _portrait;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final request = _request();
      final capability = await repository.loadPhotoCapability(request: request);
      request.check();
      setState(() => _photoCapability = capability);
      final omitPhotos = capability?.photoUploadAllowed == false;
      final claimedInviteId = widget.claimedInviteId;
      String? portraitPath;
      Future<String> upload(String kind, XFile file) async {
        final bytes = await file.readAsBytes();
        request.check();
        return repository.uploadImage(
          kind: kind,
          bytes: bytes,
          filename: file.name,
          claimedInviteId: claimedInviteId,
          request: request,
        );
      }

      if (!omitPhotos) {
        if (portrait == null) {
          throw StateError('未入力または未撮影の項目があります。');
        }
        portraitPath = await upload('portrait', portrait);
        request.check();
      }
      // Recheck immediately before dispatch. Never silently switch routes mid-submit.
      final confirmed = await repository.loadPhotoCapability(request: request);
      request.check();
      if ((confirmed?.photoUploadAllowed == false) != omitPhotos) {
        throw StateError('写真登録の状態が変わりました。入力内容を確認して再度お試しください。');
      }
      if (claimedInviteId != null) {
        await repository.submitClaimedProfile(
          inviteId: claimedInviteId,
          portraitPath: portraitPath,
          fields: fields,
          request: request,
        );
      } else if (omitPhotos) {
        await repository.submitProfileWithoutPhotos(
          fields: fields,
          request: request,
        );
      } else {
        await repository.submitProfile(
          address: fields['address']!,
          bloodType: fields['blood_type']!,
          familyComposition: fields['family_composition']!,
          emergencyRelation: fields['emergency_relation']!,
          emergencyName: fields['emergency_name']!,
          emergencyPhone: fields['emergency_phone']!,
          emergencyAddress: fields['emergency_address']!,
          portraitPath: portraitPath!,
          request: request,
        );
      }
      request.check();
      widget.onSubmitted();
    } catch (_) {
      // A failed response may follow a committed save. Never delete possibly-linked
      // uploads or act as another account; keep text and photo selections for review.
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = '本人情報を送信できませんでした。入力内容は保持しています。ログイン状態と写真登録の状態を確認して再度お試しください。';
      });
    }
  }

  Widget _imageTile({
    required String label,
    required XFile? file,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(
          file == null ? Icons.add_a_photo_outlined : Icons.check_circle,
          color: file == null ? null : Colors.green,
        ),
        title: CompanyLogoText113(SkoLanguageController.tr(label)),
        subtitle: CompanyLogoText113(
          file == null
              ? SkoLanguageController.tr('未登録')
              : SkoLanguageController.tr('登録済み'),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: _busy ? null : onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),
        title: CompanyLogoText113(SkoLanguageController.tr('本人情報登録')),
        actions: [
          _onboardingHelpButton(
            context,
            title: SkoLanguageController.tr('本人情報登録'),
            message: SkoLanguageController.tr(
              '本登録に必要な本人情報と本人写真を登録します。マイナンバーカードの写真は初回申請に不要です。',
            ),
          ),
          TextButton(
            onPressed: _busy ? null : widget.onSignOut,
            child: CompanyLogoText113(SkoLanguageController.tr('ログアウト')),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CompanyLogoText113(
              _employeeRegistrationStatus(widget.companyName),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CompanyLogoText113(
                  SkoLanguageController.isEnglish
                      ? 'Enter the information required to complete ${widget.name}\'s registration. After submission, admins and approvers will be notified.'
                      : SkoLanguageController.trParams(
                          "{value0}さんの本登録に必要な情報を入力してください。入力完了後、管理者と承認担当者へ本登録通知が届きます。",
                          {"value0": widget.name},
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _address,
              decoration: InputDecoration(
                labelText: '${SkoLanguageController.tr('住所')} *',
                prefixIcon: Icon(Icons.home_outlined),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _bloodType,
              decoration: InputDecoration(
                labelText: '${SkoLanguageController.tr('血液型')} *',
                prefixIcon: Icon(Icons.bloodtype_outlined),
              ),
              items: [
                DropdownMenuItem(
                  value: 'A',
                  child: CompanyLogoText113(
                    SkoLanguageController.isEnglish
                        ? 'A'
                        : SkoLanguageController.tr("A型"),
                  ),
                ),
                DropdownMenuItem(
                  value: 'B',
                  child: CompanyLogoText113(
                    SkoLanguageController.isEnglish
                        ? 'B'
                        : SkoLanguageController.tr("B型"),
                  ),
                ),
                DropdownMenuItem(
                  value: 'O',
                  child: CompanyLogoText113(
                    SkoLanguageController.isEnglish
                        ? 'O'
                        : SkoLanguageController.tr("O型"),
                  ),
                ),
                DropdownMenuItem(
                  value: 'AB',
                  child: CompanyLogoText113(
                    SkoLanguageController.isEnglish
                        ? 'AB'
                        : SkoLanguageController.tr("AB型"),
                  ),
                ),
                DropdownMenuItem(
                  value: '不明',
                  child: CompanyLogoText113(SkoLanguageController.tr('不明')),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _bloodType = value);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _family,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: '${SkoLanguageController.tr('家族構成')} *',
                hintText: SkoLanguageController.tr('例：妻、子供2人'),
                prefixIcon: Icon(Icons.family_restroom_outlined),
              ),
            ),
            const SizedBox(height: 18),
            CompanyLogoText113(
              SkoLanguageController.tr('緊急連絡先'),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emergencyRelation,
              decoration: InputDecoration(
                labelText: '${SkoLanguageController.tr('続柄')} *',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emergencyName,
              decoration: InputDecoration(
                labelText: '${SkoLanguageController.tr('緊急連絡先氏名')} *',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emergencyPhone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: '${SkoLanguageController.tr('電話番号')} *',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emergencyAddress,
              decoration: InputDecoration(
                labelText: '${SkoLanguageController.tr('緊急住所')} *',
              ),
            ),
            const SizedBox(height: 18),
            CompanyLogoText113(
              SkoLanguageController.tr('写真登録'),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            if (_photoCapability?.photoUploadAllowed == false)
              CompanyLogoText113(
                _photoCapability!.hasExistingImages
                    ? SkoLanguageController.tr(
                        "写真の新規送信は停止中です。登録済み写真を保持し、本人情報のみ申請します。選択中の写真は送信されません。",
                      )
                    : SkoLanguageController.tr(
                        "写真の新規送信は停止中です。写真の選択なしで本人情報を申請できます。選択中の写真は送信されません。",
                      ),
              ),
            _imageTile(
              label: '${SkoLanguageController.tr('本人の写真')} *',
              file: _portrait,
              onTap: () async {
                final file = await _pick(SkoLanguageController.tr('本人写真'));
                if (mounted && !_identityChanged && file != null) {
                  setState(() => _portrait = file);
                }
              },
            ),
            if (_message != null) ...[
              const SizedBox(height: 10),
              CompanyLogoText113(
                SkoLanguageController.tr(_message!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _busy ? null : _submit,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: CompanyLogoText113(SkoLanguageController.tr('本登録を申請')),
            ),
          ],
        ),
      ),
    );
  }
}

class EmployeeApprovalWaitingPage extends StatelessWidget {
  const EmployeeApprovalWaitingPage({
    super.key,
    required this.name,
    this.installationDestination,
    required this.onRefresh,
    required this.onSignOut,
  });

  final String name;
  final InvitationInstallationDestination? installationDestination;
  final VoidCallback onRefresh;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),
        title: CompanyLogoText113(SkoLanguageController.tr('本登録承認待ち')),
        actions: [
          _onboardingHelpButton(
            context,
            title: SkoLanguageController.tr('本登録承認待ち'),
            message: SkoLanguageController.tr(
              '本人情報は送信済みです。管理者または承認担当者が承認するとSKOを利用できるようになります。',
            ),
          ),
          TextButton(
            onPressed: onSignOut,
            child: CompanyLogoText113(SkoLanguageController.tr('ログアウト')),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.hourglass_top_outlined, size: 58),
                      const SizedBox(height: 16),
                      CompanyLogoText113(
                        SkoLanguageController.tr('登録申請を送りました。承認をお待ちください。'),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),
                      CompanyLogoText113(
                        SkoLanguageController.tr(
                          '管理者と承認担当者へ通知しました。どちらか1人が本登録を承認するとSKOを利用できるようになります。',
                        ),
                      ),
                      if (installationDestination case final destination?) ...[
                        const SizedBox(height: 20),
                        FilledButton(
                          key: const ValueKey('invitation-installation-link'),
                          onPressed: () async {
                            final opened = await launchUrl(
                              destination.url,
                              mode: LaunchMode.externalApplication,
                            );
                            if (!opened && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: SelectableText(
                                    destination.url.toString(),
                                  ),
                                ),
                              );
                            }
                          },
                          child: CompanyLogoText113(
                            SkoLanguageController.tr(destination.label),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: onRefresh,
                        icon: const Icon(Icons.refresh),
                        label: CompanyLogoText113(SkoLanguageController.tr('承認状況を更新')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EmployeeInviteInvalidPage extends StatelessWidget {
  const EmployeeInviteInvalidPage({super.key, required this.onSignOut});

  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        bottom: skoLanguageAppBarBottom(context),
        title: CompanyLogoText113(SkoLanguageController.tr('従業員登録')),
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.timer_off_outlined, size: 58),
                      const SizedBox(height: 16),
                      CompanyLogoText113(
                        SkoLanguageController.tr('有効な従業員登録を確認できません'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      CompanyLogoText113(
                        SkoLanguageController.tr(
                          '所属会社の担当者に、従業員招待の状況を確認してください。',
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: onSignOut,
                        child: CompanyLogoText113(SkoLanguageController.tr('ログアウト')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

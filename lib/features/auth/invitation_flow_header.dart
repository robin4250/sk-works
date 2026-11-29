import 'package:flutter/material.dart';
import '../../widgets/invitation_deadline107.dart';

import '../../international/language_controller.dart';
import '../../international/language_switcher.dart';

/// Display-only invitation context for pages pushed within the same flow.
/// Authorization and invitation codes remain owned by the existing repositories.
class SkoInvitationFlowScope extends InheritedWidget {
  const SkoInvitationFlowScope({
    super.key,
    required super.child,
    this.invitationHeading,
    this.invitationSender,
    this.invitationKind,
    this.expiresAt,
    this.invitationUsed = false,
  });

  final String? invitationHeading;
  final String? invitationSender;
  final String? invitationKind;
  final DateTime? expiresAt;
  final bool invitationUsed;

  static SkoInvitationFlowScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SkoInvitationFlowScope>();

  Widget wrapRoute(Widget page) => SkoInvitationFlowScope(
    invitationHeading: invitationHeading,
    invitationSender: invitationSender,
    invitationKind: invitationKind,
    expiresAt: expiresAt,
    invitationUsed: invitationUsed,
    child: _InvitationRouteFrame(contextData: this, page: page),
  );

  @override
  bool updateShouldNotify(SkoInvitationFlowScope oldWidget) =>
      invitationHeading != oldWidget.invitationHeading ||
      invitationSender != oldWidget.invitationSender ||
      invitationKind != oldWidget.invitationKind ||
      expiresAt != oldWidget.expiresAt ||
      invitationUsed != oldWidget.invitationUsed;
}

class _InvitationRouteFrame extends StatelessWidget {
  const _InvitationRouteFrame({required this.contextData, required this.page});
  final SkoInvitationFlowScope contextData;
  final Widget page;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SkoInvitationFlowHeader(
        invitationHeading: contextData.invitationHeading,
        invitationSender: contextData.invitationSender,
        invitationKind: contextData.invitationKind,
        expiresAt: contextData.expiresAt,
        invitationUsed: contextData.invitationUsed,
      ),
      Expanded(
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: SkoLanguageControlScope(child: page),
        ),
      ),
    ],
  );
}

/// A stable header shared by the invitation's sign-in and registration steps.
class SkoInvitationFlowHeader extends StatelessWidget {
  const SkoInvitationFlowHeader({
    super.key,
    this.invitationHeading,
    this.invitationSender,
    this.invitationKind,
    this.expiresAt,
    this.invitationUsed = false,
  });

  final String? invitationHeading;
  final String? invitationSender;
  final String? invitationKind;
  final DateTime? expiresAt;
  final bool invitationUsed;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final sender = invitationSender;
    final kind = invitationKind;
    final heading = sender != null && kind != null
        ? SkoLanguageController.trParams('{sender}から{kind}のご案内です', {
            'sender': sender,
            'kind': SkoLanguageController.tr(kind),
          })
        : invitationHeading == null
        ? null
        : SkoLanguageController.tr(invitationHeading!);
    return Material(
      color: heading == null
          ? Theme.of(context).colorScheme.surface
          : Theme.of(context).colorScheme.primaryContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerRight,
                child: SkoLanguageSwitcher(),
              ),
              if (expiresAt != null)
                InvitationDeadline107(
                  expiresAt: expiresAt,
                  consumed: invitationUsed,
                ),
              if (heading != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    heading,
                    key: const ValueKey('invitation-context-heading'),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

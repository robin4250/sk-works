import 'package:flutter/material.dart';

import 'first_access_policy131.dart';
import 'invited_first_access_page131.dart';
import 'secure_onboarding_pages.dart';

class InitialOrReturningAuth131 extends StatefulWidget {
  const InitialOrReturningAuth131({
    super.key,
    required this.onAuthenticated,
    this.companyInvitationCode,
    this.employeeInvitationOnly = false,
    this.forceFirstUse = false,
    this.onTradeInvitation,
  });
  final VoidCallback onAuthenticated;
  final String? companyInvitationCode;
  final bool employeeInvitationOnly;
  final bool forceFirstUse;
  final void Function(String code, String kind)? onTradeInvitation;
  @override
  State<InitialOrReturningAuth131> createState() =>
      _InitialOrReturningAuth131State();
}

class _InitialOrReturningAuth131State extends State<InitialOrReturningAuth131> {
  bool? _returning;
  @override
  void initState() {
    super.initState();
    FirstAccessPresentation131.completed().then((completed) {
      if (mounted) {
        setState(
          () => _returning =
              !widget.forceFirstUse &&
              completed &&
              widget.companyInvitationCode == null &&
              !widget.employeeInvitationOnly,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_returning == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_returning!) {
      return SecureAuthPage(
        onTradeInvitation131: widget.onTradeInvitation,
        onAuthenticated: () {
          FirstAccessPresentation131.remember();
          widget.onAuthenticated();
        },
      );
    }
    return InvitedFirstAccessPage131(
      initialCode: widget.companyInvitationCode,
      onAuthenticated: widget.onAuthenticated,
      onTradeInvitation: widget.onTradeInvitation,
      onExistingUser: () => setState(() => _returning = true),
    );
  }
}

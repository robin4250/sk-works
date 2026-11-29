import 'package:flutter/material.dart';
import 'invoice_payment_card_session.dart';

/// Cached financial content is removed when its captured card is retired.
class InvoicePaymentCardBoundary extends StatelessWidget {
  const InvoicePaymentCardBoundary({
    super.key,
    required this.scope,
    required this.child,
  });
  final InvoicePaymentCardSession? scope;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final card = scope;
    if (card == null) return child;
    return AnimatedBuilder(
      animation: card,
      builder: (context, _) => card.isRetired
          ? Scaffold(
              body: SafeArea(
                child: Center(
                  child: Text(
                    financialCardMessage(
                      '権限またはログイン状態が変わりました。画面を閉じて開き直してください。',
                      'Your access or session has changed. Close this page and reopen it.',
                    ),
                  ),
                ),
              ),
            )
          : child,
    );
  }
}

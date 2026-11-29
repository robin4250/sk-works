import 'dart:convert';
import 'site_order_outgoing_journal.dart';

/// RAM-only editable input. Server preview and explicit consent remain required.
class SiteOrderReviewedInput {
  SiteOrderReviewedInput(
    this.pending,
    Map<String, dynamic> body,
    this.connectionFingerprint,
  ) : _body = jsonEncode(body);
  final SiteOrderPendingPrepare pending;
  final String connectionFingerprint;
  final String _body;
  Map<String, dynamic> get body =>
      Map<String, dynamic>.from(jsonDecode(_body) as Map);
}

import '../../domain/trade_document_party_display126.dart';

String tradeDocumentIssuerName125(Map<String, dynamic> payload) =>
    tradePartyDisplay126(payload, 'issuer')['name']?.toString() ?? '';

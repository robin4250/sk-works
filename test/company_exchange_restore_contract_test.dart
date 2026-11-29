import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('company exchange restore uses one connected-company send flow', () {
    final common = File(
      'lib/features/people/company_transfer_send_page.dart',
    ).readAsStringSync();
    final repo = File(
      'lib/features/people/company_document_exchange_repository.dart',
    ).readAsStringSync();
    final inbox = File(
      'lib/features/people/company_delivery_inbox_page.dart',
    ).readAsStringSync();
    final signatureList = File(
      'lib/features/people/signature_list_page.dart',
    ).readAsStringSync();
    final signatureSend = File(
      'lib/features/people/signature_send_page.dart',
    ).readAsStringSync();

    expect(common, source_match.literal('接続済み会社'));
    expect(common, source_match.literal('全部送る'));
    expect(common, source_match.literal('選んで送る'));
    expect(common, source_match.literal('案内・備考メモ'));
    expect(common, source_match.literal('選択済み対象'));
    expect(common, source_match.literal('確定して送信'));
    expect(common, source_match.code("sendConnected("));
    expect(repo, source_match.code("rpc('company_connection_targets')"));
    expect(repo, source_match.literal('connected_parent_receive_code'));
    expect(repo, source_match.literal('company_signature_sources'));
    expect(repo, source_match.literal('send_connected_signature_data'));

    for (final path in [
      'lib/features/people/personnel_bundle_send_page.dart',
      'lib/features/people/worker_document_send_page.dart',
      'lib/features/qualifications/qualification_send_page.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        source_match.code('CompanyTransferSendPage('),
      );
    }

    expect(inbox, source_match.literal('協力会社'));
    expect(inbox, source_match.literal('接続済み親会社'));
    expect(inbox, isNot(source_match.literal('上位会社の受取コード')));
    expect(inbox, source_match.literal('保存しますか'));
    expect(inbox, source_match.literal('保存したデータを開く'));
    expect(inbox, source_match.code('openSaved == true'));
    expect(inbox, source_match.literal('会社単位で一括保存'));
    expect(inbox, source_match.code("signatures('サイン一覧')"));
    expect(inbox, source_match.code("saveDeliveryItems("));
    expect(signatureList, source_match.literal('サイン一覧'));
    expect(signatureList, source_match.literal('サイン一覧を送信'));
    expect(signatureList, source_match.code('SignatureSendPage'));
    expect(signatureSend, source_match.code("sourceKind: 'daily_report_signature'"));
    expect(inbox, source_match.literal('要対応'));
    expect(inbox, source_match.code('最終データ保存日'));
  });

  test('received delivery save state is server-side and authorized', () {
    final sql = File(
      'supabase/migrations/20261001214248_add_company_delivery_save_state.sql',
    ).readAsStringSync();

    expect(sql, source_match.code('private.company_delivery_saved_items'));
    expect(sql, source_match.code('saved_at'));
    expect(sql, source_match.code('saved_by'));
    expect(sql, source_match.code('recipient_company_id=c'));
    expect(sql, source_match.code('auth.uid()'));
    expect(sql, source_match.code('grant execute'));
  });
}

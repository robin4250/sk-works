import 'dart:convert';
import 'dart:io';

String savedId64(int n) => '64000000-0000-4000-8000-${n.toString().padLeft(12,'0')}';

Map<String,dynamic> savedContextFixture64({bool shared=false}) {
  final evidence=jsonDecode(File('tool/canonical_renderer/synthetic-evidence.json').readAsStringSync()) as Map;
  final body=Map<String,dynamic>.from(evidence['body'] as Map)
    ..['issuer_company_id']=savedId64(1)..['counterparty_company_id']=savedId64(2)
    ..['transaction_id']=savedId64(3)..['work_name']='合成注文現場';
  body.addAll({'intro_text':'合成発注内容','acceptance_text':'合成承諾内容','form_fields':{
    'schema':2,'work_content':'合成工事','issuer_phone':'','issuer_fax':'',
    'issuer_representative_title':'','amount_description':'',
    'payments':{for(final k in ['advance','partial','completion'])k:{'choice':'unspecified','date':null,'amount_yen':null}},
    'progress_cutoff_day':null,'invoice_cutoff_day':null,'payment_day':null,
    'payment_month_offset':null,'cash_ratio_percent':null,'bill_ratio_percent':null,
    'bill_months':null,'supplies':'','rows':List.generate(9,(_)=>{'item':'','quantity':'','unit':'',
      'unit_price_yen':null,'amount_yen':null,'note':''})}});
  return {'contract_version':1,'order_id':savedId64(4),'company_id':savedId64(1),
    'expected_revision':1,'document_id':savedId64(3),'operation_id':savedId64(5),
    'original_receipt_id':savedId64(4),'sharing_state':shared?'recipient_stored':'not_observed',
    'predecessor_order_id':null,'deleted_for_issuer':false,'body':body,
    'can_edit':true,'can_delete':true,'requires_fresh_consent':true,
    'site_id':savedId64(6),'trade_company_id':savedId64(7)};
}

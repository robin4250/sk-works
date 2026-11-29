import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/daily_reports/shared_daily_report_repository.dart';

const actor='00000000-0000-0000-0000-000000000010';
const source='00000000-0000-0000-0000-000000000030';
Map<String,Object?> contextRow()=>{
 'schema':1,'actor_id':actor,'company_id':'00000000-0000-0000-0000-000000000001',
 'worker_id':'00000000-0000-0000-0000-000000000020','source_clock_in_id':source,
 'report_id':'00000000-0000-0000-0000-000000000040','work_date':'2026-10-31',
 'state':'reporter_saved_waiting_supervisor','enabled':true,'can_manage_attendance':false,
 'reporter_saved':true,'supervisor_saved':false,'source_attached':true,'supervisor_ready':true,'first_reporter_covers_work_only':true,'management_hold':false,
 'pending_members':<Object>[],'supervisor_pending_reasons':<String>[],
 'report_status':'draft','report_updated_at':'2026-10-31T12:00:00Z',
 'signature_scope_fingerprint':List.filled(64,'a').join(),
 'work_basis':{'contract_version':2,'report':{'id':'00000000-0000-0000-0000-000000000040','company_id':'00000000-0000-0000-0000-000000000001','work_date':'2026-10-31','site_id':source,'route_assignment_id':null,'work_description':'Synthetic'},'roster':[{'worker_id':'00000000-0000-0000-0000-000000000020'}]},
};
class Fixture {
 Fixture(this.code) {
  client=SupabaseClient('https://synthetic.invalid','synthetic-public',
   authOptions:const AuthClientOptions(autoRefreshToken:false),httpClient:MockClient((r)async{
    if(r.url.path=='/auth/v1/token'){
     String enc(Object x)=>base64Url.encode(utf8.encode(jsonEncode(x))).replaceAll('=','');
     return response(r,{'access_token':'${enc({'alg':'HS256'})}.${enc({'sub':actor,'exp':DateTime.now().millisecondsSinceEpoch~/1000+3600})}.synthetic',
      'refresh_token':'synthetic','token_type':'bearer','expires_in':3600,
      'user':{'id':actor,'aud':'authenticated','role':'authenticated','app_metadata':{},'user_metadata':{},'created_at':'2026-01-01T00:00:00Z'}});
    }
    final path=r.url.path.split('/').last;calls.add(path);
    expect(r.method,'POST');expect(jsonDecode(r.body),{'p_source_clock_in_id':source});
    if(path=='prepare_employee_shift_report58'){
     if(code!=null)return response(r,{'code':code,'message':'synthetic refused'},status:code=='PGRST202'?404:403);
     return response(r,{'schema':1,'actor_id':actor,'prepared':true,'source_clock_in_id':source});
    }
    expect(path,'read_my_shared_daily_report');return response(r,contextRow());
   }));
 }
 final String? code;final calls=<String>[];late final SupabaseClient client;
 http.Response response(http.Request r,Object value,{int status=200})=>http.Response(jsonEncode(value),status,request:r,headers:{'content-type':'application/json'});
 Future<void> login()=>client.auth.signInWithPassword(email:'fixture@example.test',password:'synthetic').then((_){ });
}
void main(){
 for(final code in <String?>[null,'PGRST202','42883','42501','40001','55000']){
  test('source preparation ${code??'success'} preserves exact-source boundary',()async{
   final f=Fixture(code);try{
    await f.login();final repository=SharedDailyReportRepository(f.client);
    if(code==null||code=='PGRST202'||code=='42883'){
     final result=await repository.loadForSource(source);expect(result.sourceClockInId,source);
     expect(f.calls,['prepare_employee_shift_report58','read_my_shared_daily_report']);
    }else{
     await expectLater(repository.loadForSource(source),throwsA(isA<PostgrestException>()));
     expect(f.calls,['prepare_employee_shift_report58'],reason:'Denied, stale or OFF response must not fall back or auto retry');
    }
   }finally{await f.client.dispose();}
  });
 }
}

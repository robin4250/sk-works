from pathlib import Path
import json,re
r=Path('work/sko-support170');base=Path('work/sko-support168')
rows=json.loads((r/'baseline170.json').read_text())+json.loads((r/'extras170baseline.json').read_text())
def get(n):return next(x['definition'] for x in rows if x['name']==n)
s="\n"+(base/'fixture168.sql').read_text()+'\n'+(base/'functions168.sql').read_text()+'\n'+(base/'legacy-setters168.sql').read_text()+'\n'+(base/'actual-setter-fixture168.sql').read_text()
p=Path('work/sko-legacy-onboarding-recovery/supabase/migrations/20261205191121_support_selected_card_permissions168.sql').read_text();p=re.sub(r'do \$guards168\$.*?end \$guards168\$;','',p,flags=re.S);s+='\n'+p
# Use the actual live definitions for all modified functions and the context.
s+='\ncreate or replace function private.account_access_allowed()returns bool language sql stable as $$select private.current_auth_session_active138()$$;\ncreate function public.account_server_access_allowed(uid uuid)returns bool language sql stable as $$select uid=auth.uid()and private.current_auth_session_active138()$$;\n'
s+='\n'+get('private.support_business_identity146')+';\n'
s+='create schema document_warehouse87_private;\ncreate table document_warehouse87_private.permissions(company_id uuid,user_id uuid,value jsonb);\n'
for name in ['private.expense_claims','private.expense_receipts']:
 cols=[c for c in json.loads((r/'schema170.json').read_text())if c['table_name']==name]
 # Production enums are only compared or serialized by these real read functions.
 s+='create table '+name+'('+','.join('"'+c['column_name']+'" '+('text'if c['data_type'].startswith('private.')else c['data_type'])for c in cols)+');\n'
s+='create table private.expense_approval_settings(company_id uuid,approver_ids uuid[],revision int);\n'
for name in ['document_warehouse87_private.caps','document_warehouse87_private.operator','private.expense_review_access','private.expense_receipt_access']:
 s+=get(name)+';\n'
s+='''create or replace function private.support_business_ready146(sub uuid)returns bool language sql stable as $$
 select private.support_business_ready_base165(sub)and
 case when exists(select 1 from private.support_sub_ids142 where id=sub and auth_user_id=auth.uid())
 then private.current_auth_session_active138()and coalesce(current_setting('fixture.verified',true),'false')='true'else true end
$$;
'''
(r/'fixture170.sql').write_text(s)

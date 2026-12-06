from pathlib import Path
import json
base=json.loads(Path('work/sko-support168/baseline168.json').read_text())
def get(name):return next(x for x in base if x['name'].split('(')[0]==name)
header='''-- Card-specific support uses the existing member-card grant contracts.
-- No existing support ID is changed, and selected IDs never receive the
-- full-business/admin projection. Issuer approval and both identities remain.
alter table private.support_issued_access147 drop constraint support_issued_access147_requested_access_profile_check;
alter table private.support_issued_access147 add constraint support_issued_access147_requested_access_profile_check
 check(requested_access_profile in('company_full_support','company_read_only','company_selected'));

create function private.support_selected_role168(cards jsonb)returns text
language sql immutable set search_path=''as $$
 select case when exists(select 1 from jsonb_each_text(cards)where value='edit')then'manager'else'viewer'end
$$;
revoke all on function private.support_selected_role168(jsonb)from public,anon,authenticated,service_role;

create or replace function private.support_checked_cards147(profile text,cards jsonb)returns jsonb
language plpgsql stable security definer set search_path=''as $$
declare result jsonb;
begin
 if profile is null or profile not in('company_full_support','company_read_only','company_selected')or cards is null
  or jsonb_typeof(cards)<>'object'or exists(select 1 from jsonb_each(cards)e
   where not(e.key=any(private.supported_member_card_keys()))or e.value not in('"none"'::jsonb,'"read"'::jsonb,'"edit"'::jsonb)
    or(profile<>'company_selected'and e.value='"edit"'::jsonb))then
  raise sqlstate'22023'using message='invalid_support_cards';end if;
 if profile='company_full_support'and cards<>'{}'::jsonb then raise sqlstate'22023';end if;
 if profile='company_selected'and exists(select 1 from jsonb_each_text(cards)e
  where(e.key in('company_documents','admin_sites','vehicle_routes')and e.value<>'none')
   or(e.key in('attendance_list','attendance_today','shift_schedule')and e.value='edit'))then
  raise sqlstate'22023'using message='unsupported_selected_support_card';end if;
 select coalesce(jsonb_object_agg(k,case when profile='company_full_support'then
  case when k in('shift_schedule','attendance_today')then'read'else'edit'end
  else coalesce(cards->>k,'none')end),'{}'::jsonb)into result from unnest(private.supported_member_card_keys())k;
 if profile='company_selected'and not exists(select 1 from jsonb_each_text(result)where value<>'none')then
  raise sqlstate'22023'using message='select_at_least_one_support_card';end if;
 return result;
end $$;
'''
checks=[]
for name in ['private.support_checked_cards147','private.issue_support_sub147','private.approve_issued_support147','private.support_approval_valid147','private.issued_support_workspace147']:
 x=get(name);signature=x['definition'].split('FUNCTION ',1)[1].split(')')[0]+')'
 # to_regprocedure requires types, not argument names; use direct catalog lookup
 # with the reviewed regprocedure signatures below.
 sig={'private.support_checked_cards147':'private.support_checked_cards147(text,jsonb)','private.issue_support_sub147':'private.issue_support_sub147(uuid,text,text,jsonb)','private.approve_issued_support147':'private.approve_issued_support147(uuid)','private.support_approval_valid147':'private.support_approval_valid147(uuid,uuid)','private.issued_support_workspace147':'private.issued_support_workspace147(uuid)'}[name]
 checks.append(f" if md5(pg_get_functiondef('{sig}'::regprocedure))<>'{x['hash']}'then raise exception 'support168 drift: {name}';end if;")
s='do $guards168$begin\n'+'\n'.join(checks)+'\nend $guards168$;\n'+header
patches=[]
x=get('private.issue_support_sub147');d=x['definition'];old="case when p_profile='company_full_support'then'manager'else'viewer'end";new="case when p_profile='company_full_support'then'manager'when p_profile='company_selected'then private.support_selected_role168(cards)else'viewer'end";assert old in d;d=d.replace(old,new)
d=d.replace(' cards:=private.support_checked_cards147(p_profile,p_cards);'," cards:=private.support_checked_cards147(p_profile,p_cards);\n if p_profile='company_selected'and not private.secondary_ticket_valid165(auth.uid(),sid)then raise sqlstate'42501'using message='main_secondary_verification_required';end if;")
patches.append(d)
x=get('private.support_approval_valid147');d=x['definition'];old="or g.requested_access_profile='company_read_only'and s.requested_role='viewer'";new=old+"\n  or g.requested_access_profile='company_selected'and s.requested_role=private.support_selected_role168(g.cards)";assert old in d;patches.append(d.replace(old,new))
x=get('private.approve_issued_support147');d=x['definition']
old="if(g.requested_access_profile='company_full_support')is distinct from(s.requested_role='manager')then raise sqlstate'42501';end if;"
new="if s.requested_role is distinct from(case when g.requested_access_profile='company_full_support'then'manager'when g.requested_access_profile='company_selected'then private.support_selected_role168(g.cards)else'viewer'end)then raise sqlstate'42501';end if;"
assert old in d;d=d.replace(old,new)
d=d.replace(' insert into public.company_members(company_id,user_id,role)values'," if g.requested_access_profile='company_selected'and not private.secondary_ticket_valid165(actor,sid)then raise sqlstate'42501'using message='main_secondary_verification_required';end if;\n insert into public.company_members(company_id,user_id,role)values",1)
old=' prior:=private.read_member_card_grants(s.auth_user_id);'
new=""" if g.requested_access_profile='company_selected'then
  -- Do not inherit manager defaults or approval assignment outside the selected cards.
  perform public.set_member_feature_permissions(s.auth_user_id,s.requested_role,
   '{"can_approve_daily_report_edits":false,"can_manage_attendance":false,"can_manage_people":false,"can_view_invoices":false,"can_manage_invoices":false,"can_view_admin_site_data":false,"can_manage_admin_site_data":false,"can_manage_payroll":false,"can_manage_partner_chat":false,"can_view_payroll_adjustments":false,"can_manage_payroll_adjustments":false}'::jsonb);
 end if;
"""+old
assert old in d;d=d.replace(old,new)
old="if s.requested_role='manager'then insert into public.company_approval_assignees"
new="if s.requested_role='manager'and g.requested_access_profile='company_full_support'then insert into public.company_approval_assignees"
assert old in d;d=d.replace(old,new);patches.append(d)
x=get('private.issued_support_workspace147');d=x['definition'];old="'revision',s.revision,'role',s.requested_role,'requested_access_profile',private.support_profile147(s.id),";assert old in d;d=d.replace(old,old+"\n 'requested_cards',coalesce(g.cards,'{}'::jsonb),");patches.append(d)
s+='\n'.join(p+';\n'for p in patches)
s+='''
-- New clients can manage selected profiles. Old issuer pages continue showing
-- their compatible IDs instead of failing their whole list on a new enum.
create function public.issued_support_workspace168(p_company_id uuid)returns jsonb
language sql set search_path=''as $$select private.issued_support_workspace147(p_company_id)$$;
create function public.my_support_sub_ids168(p_limit integer default 50,p_after uuid default null)returns jsonb
language sql set search_path=''as $$select private.my_support_sub_ids147(p_limit,p_after)$$;
create or replace function public.issued_support_workspace147(p_company_id uuid)returns jsonb
language sql set search_path=''as $$
 select jsonb_set(w,'{items}',coalesce((select jsonb_agg(e)from jsonb_array_elements(w->'items')e where e->>'requested_access_profile'<>'company_selected'),'[]'::jsonb))
 from(select private.issued_support_workspace147(p_company_id)w)x
$$;
create or replace function public.my_support_sub_ids147(p_limit integer default 50,p_after uuid default null)returns jsonb
language sql set search_path=''as $$
 select jsonb_set(w,'{items}',coalesce((select jsonb_agg(e)from jsonb_array_elements(w->'items')e where e->>'requested_access_profile'<>'company_selected'),'[]'::jsonb))
 from(select private.my_support_sub_ids147(p_limit,p_after)w)x
$$;
revoke all on function public.issued_support_workspace168(uuid),public.my_support_sub_ids168(integer,uuid)from public,anon,service_role;
grant execute on function public.issued_support_workspace168(uuid),public.my_support_sub_ids168(integer,uuid)to authenticated;
'''
Path('work/sko-legacy-onboarding-recovery/supabase/migrations/20261205191121_support_selected_card_permissions168.sql').write_text(s)
print('Selected support permission migration drafted; not deployed.')

-- Preserve the viewer administrator/role/card boundaries. Include the same
-- batch Auth activity evidence already used by the employee support list.
create or replace function viewer_registration71_private.viewer_registration_workspace71(p_company_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare cid uuid:=member_invite64_private.admin_company();progress jsonb;result jsonb;
begin
 if cid is distinct from p_company_id then raise sqlstate '42501' using message='Company context changed';end if;
 progress:=public.employee_registration_progress76(cid);
 with entries as (
  select w.id,w.user_id,w.name,w.phone,m.role::text as member_role,i.id as invitation_id,
   i.status,i.requested_role,i.expires_at,pc.cards as pending_cards,
   (select x from jsonb_array_elements(progress->'employees') x where x->>'id'=w.id::text) as registration
  from public.workers w
  left join public.company_members m on m.company_id=cid and m.user_id=w.user_id and m.employment_ended_at is null
  left join lateral(select r.* from public.employee_registration_invites r where r.company_id=cid and r.worker_id=w.id
    and r.employment_ended_at is null and r.status<>'cancelled' order by r.created_at desc,r.id desc limit 1)i on true
  left join member_invite64_private.pending_cards pc on pc.invitation_id=i.id and pc.company_id=cid and pc.requested_role='reader'
  where w.company_id=cid and w.status='active'
   and (m.role::text='viewer' or (i.requested_role='reader' and i.status<>'approved'))
 ) select coalesce(jsonb_agg(jsonb_build_object(
   'worker_id',e.id,'user_id',e.user_id,'name',e.name,'phone',e.phone,
   'registered',coalesce(e.member_role='viewer',false),'invitation_id',e.invitation_id,'invitation_status',e.status,
   'expires_at',e.expires_at,'registration',e.registration,
   'pending_cards',case when e.status<>'approved' then e.pending_cards else null end
 ) order by e.name,e.id),'[]'::jsonb) into result from entries e;
 if member_invite64_private.admin_company() is distinct from cid then raise sqlstate '42501';end if;
 return jsonb_build_object('contract_version',1,'company_id',cid,'actor_id',auth.uid(),'viewers',result);
end $$;

-- A real issuing-company administrator may request an upgrade of an existing
-- approved read-only support ID. This request itself grants NO business access:
-- the existing company-approval operation must explicitly approve it again.
create table private.support_access_change_requests160 (
 id bigint generated always as identity primary key,
 sub_id uuid not null references private.support_sub_ids142(id),
 company_id uuid not null references public.companies(id),
 actor_id uuid not null,
 actor_session_id uuid not null,
 previous_value jsonb not null,
 requested_value jsonb not null,
 requested_at timestamptz not null default clock_timestamp()
);
alter table private.support_access_change_requests160 enable row level security;
revoke all on private.support_access_change_requests160 from public,anon,authenticated,service_role;
revoke all on sequence private.support_access_change_requests160_id_seq from public,anon,authenticated,service_role;

create function private.request_issued_support_full160(p_sub_id uuid,p_expected_revision bigint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare cid uuid; sid uuid; s private.support_sub_ids142%rowtype;
 g private.support_issued_access147%rowtype;
 a private.support_company_approvals147%rowtype;
 l private.support_main_sub_links142%rowtype;
 prior jsonb; desired_cards jsonb;
begin
 sid:=private.require_reauthentication_session();
 select company_id into cid from private.support_sub_ids142 where id=p_sub_id;
 perform private.support_issuer_company147(cid);
 -- Match the existing issuance/approval lock order.
 perform 1 from private.support_company_settings142 where company_id=cid and enabled for update;
 if not found then raise sqlstate '42501'; end if;
 select * into s from private.support_sub_ids142 where id=p_sub_id for update;
 if p_expected_revision is null or s.revision is distinct from p_expected_revision then
  raise sqlstate '40001' using message='support_changed_reload';
 end if;
 select * into g from private.support_issued_access147 where sub_id=s.id and company_id=cid for update;
 if not found then raise sqlstate '42501'; end if;
 select * into a from private.support_company_approvals147 where sub_id=s.id for update;
 select * into l from private.support_main_sub_links142 where sub_id=s.id for update;
 if g.requested_access_profile<>'company_read_only' or s.requested_role<>'viewer'
  or s.company_state<>'enabled' or s.registration_state<>'registered'
  or s.credential_state<>'ready' or a.state is distinct from 'approved'
  or l.link_state is distinct from 'approved' or l.main_id is distinct from a.main_id
  or not private.support_business_ready146(s.id)
  or exists(select 1 from private.support_prepared_links142 where sub_id=s.id)
 then raise sqlstate '42501' using message='support_upgrade_not_ready'; end if;
 perform private.lock_member_card_grants(s.auth_user_id);
 perform 1 from public.company_members where company_id=cid and user_id=s.auth_user_id
  and role::text='viewer' and employment_ended_at is null for update;
 if not found then raise sqlstate '42501'; end if;
 prior:=jsonb_build_object('profile',g.requested_access_profile,'role',s.requested_role,
  'cards',g.cards,'grants',private.read_member_card_grants(s.auth_user_id));
 desired_cards:=private.support_checked_cards147('company_full_support','{}'::jsonb);
 -- Revoke the old approval BEFORE changing any role. All restrictive support
 -- guards deny business access until approve_issued_support147 runs normally.
 update private.support_company_approvals147 set state='pending',approved_by=null,
  approved_session_id=null,approved_at=null where sub_id=s.id;
 update private.support_sub_ids142 set requested_role='manager',company_approved_at=null,
  revision=revision+1 where id=s.id;
 update private.support_issued_access147 set requested_access_profile='company_full_support',
  cards=desired_cards where sub_id=s.id;
 -- Align only the existing delegated membership. No owner/admin role, Auth
 -- identity, credential, invitation, main-ID link or employee record is created.
 update public.company_members set role='manager'::public.app_role
  where company_id=cid and user_id=s.auth_user_id and role::text='viewer'
  and employment_ended_at is null;
 if not found then raise sqlstate '42501'; end if;
 insert into private.support_access_change_requests160(sub_id,company_id,actor_id,actor_session_id,previous_value,requested_value)
 values(s.id,cid,auth.uid(),sid,prior,jsonb_build_object('profile','company_full_support','role','manager','cards',desired_cards));
 if private.support_business_ready146(s.id) then raise exception 'support upgrade must await company approval'; end if;
 return jsonb_build_object('protocol','sko-support-full-request-v1','actor_id',auth.uid(),
  'company_id',cid,'sub_id',s.id,'requested_profile','company_full_support',
  'approval_pending',true,'access_effective',false);
end $$;
create function public.request_issued_support_full160(p_sub_id uuid,p_expected_revision bigint)
returns jsonb language sql security invoker set search_path='' as $$
 select private.request_issued_support_full160(p_sub_id,p_expected_revision)
$$;
revoke all on function private.request_issued_support_full160(uuid,bigint),public.request_issued_support_full160(uuid,bigint)
 from public,anon,service_role;
grant execute on function private.request_issued_support_full160(uuid,bigint),public.request_issued_support_full160(uuid,bigint)
 to authenticated;

-- Explicit linkage only. Legacy invitations are never matched by name or time.
alter table private.app_referral_invitations
 add column registration_request_id131 uuid references private.company_registration_requests(id) on delete set null;
create unique index app_referral_registration_request131 on private.app_referral_invitations(registration_request_id131) where registration_request_id131 is not null;

create function private.app_invitation_request131(p_invitation_id uuid,p_request_id uuid default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare i private.app_referral_invitations; candidates jsonb;
begin
 if auth.uid() is null or private.account_access_allowed() is not true
  or public.is_current_user_master_admin() is not true or not private.can_review_company_registration()
 then raise sqlstate '42501'; end if;
 select * into i from private.app_referral_invitations where id=p_invitation_id and inviter_id=auth.uid() for update;
 if not found then raise sqlstate '42501'; end if;
 if p_request_id is not null then
  if i.registration_request_id131 is not null and i.registration_request_id131<>p_request_id then raise sqlstate '42501'; end if;
  if not exists(select 1 from private.company_registration_requests r
   where r.id=p_request_id and r.company_id=i.company_id and r.submitted_by=i.inviter_id
    and regexp_replace(regexp_replace(r.phone,'[^0-9]','','g'),'^81','0')=regexp_replace(regexp_replace(i.recipient_phone,'[^0-9]','','g'),'^81','0')
    and r.purpose='sko' and r.decision<>'rejected') then raise sqlstate '42501'; end if;
  update private.app_referral_invitations set registration_request_id131=p_request_id where id=i.id;
  return jsonb_build_object('linked_request_id',p_request_id);
 end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',r.id,'person_name',r.person_name,'phone',r.phone,
  'decision',r.decision,'submitted_at',r.submitted_at,'purpose',r.purpose,'company_name',c.name,
  'registered',coalesce(g.signup_user_id is not null,false)) order by r.submitted_at desc),'[]') into candidates
 from private.company_registration_requests r join public.companies c on c.id=r.company_id
 left join private.general_phone_registration_requests g on g.id=r.phone_request_id
 where r.company_id=i.company_id and r.submitted_by=i.inviter_id and r.purpose='sko' and r.decision<>'rejected'
 and regexp_replace(regexp_replace(r.phone,'[^0-9]','','g'),'^81','0')=regexp_replace(regexp_replace(i.recipient_phone,'[^0-9]','','g'),'^81','0')
 and (i.registration_request_id131 is null or r.id=i.registration_request_id131)
 and not exists(select 1 from private.app_referral_invitations other where other.registration_request_id131=r.id and other.id<>i.id);
 return jsonb_build_object('requests',candidates,'linked_request_id',i.registration_request_id131);
end $$;
revoke all on function private.app_invitation_request131(uuid,uuid) from public,anon,authenticated;
create function public.app_invitation_request131(p_invitation_id uuid,p_request_id uuid default null)
returns jsonb language sql set search_path='' as $$ select private.app_invitation_request131(p_invitation_id,p_request_id) $$;
revoke all on function public.app_invitation_request131(uuid,uuid) from public,anon;
grant execute on function private.app_invitation_request131(uuid,uuid),public.app_invitation_request131(uuid,uuid) to authenticated;

-- Return routing/status only, never an approval secret, phone lookup or inferred identity.
create function private.app_invitation_support131() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb; rows jsonb;
begin
 result:=app_invitation_support76_private.workspace();
 select coalesce(jsonb_agg(item || jsonb_build_object('approval_request_id',r.id,
  'approval_state',case when r.id is null then 'unlinked' when r.decision='pending' then 'pending'
   when r.decision='rejected' then 'rejected' when g.signup_user_id is not null then 'registered'
   when g.approval_expires_at<=statement_timestamp() then 'expired'
   when g.approval_secret_id130 is null then 'not_stored' else 'available' end)),'[]') into rows
 from jsonb_array_elements(result->'items') item
 join private.app_referral_invitations i on i.id=(item->>'id')::uuid and i.inviter_id=auth.uid()
 left join private.company_registration_requests r on r.id=i.registration_request_id131
 left join private.general_phone_registration_requests g on g.id=r.phone_request_id;
 return jsonb_set(result,'{items}',rows);
end $$;
revoke all on function private.app_invitation_support131() from public,anon,authenticated;
grant execute on function private.app_invitation_support131() to authenticated;
create or replace function public.app_invitation_support76() returns jsonb language sql stable set search_path='' as $$ select private.app_invitation_support131() $$;

-- Sender prepares a review request and its invitation atomically. No code is
-- issued and no account is approved by this operation.
create function private.submit_company_invitation131(p_company_id uuid,p_person_name text,p_phone text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare request_id uuid; invitation_id uuid; phone text;
begin
 if auth.uid() is null or private.account_access_allowed() is not true or not exists(
  select 1 from public.company_members m where m.company_id=p_company_id and m.user_id=auth.uid()
  and m.role::text in ('owner','admin') and m.employment_ended_at is null)
 then raise sqlstate '42501'; end if;
 phone:=regexp_replace(p_phone,'[^0-9]','','g');
 phone:=regexp_replace(phone,'^81','0');
 if phone !~ '^0[789]0[0-9]{8}$' or length(btrim(p_person_name)) not between 1 and 120 then raise sqlstate '22023'; end if;
 insert into private.company_registration_requests(company_id,submitted_by,purpose,person_name,phone)
 values(p_company_id,auth.uid(),'sko',btrim(p_person_name),'+81'||substr(phone,2)) returning id into request_id;
 insert into private.app_referral_invitations(inviter_id,company_id,recipient_name,recipient_phone,source,registration_request_id131)
 values(auth.uid(),p_company_id,btrim(p_person_name),phone,'app_invite',request_id) returning id into invitation_id;
 return jsonb_build_object('request_id',request_id,'invitation_id',invitation_id,'state','pending');
end $$;
revoke all on function private.submit_company_invitation131(uuid,text,text) from public,anon,authenticated;
create function public.submit_company_invitation131(p_company_id uuid,p_person_name text,p_phone text)
returns jsonb language sql set search_path='' as $$ select private.submit_company_invitation131(p_company_id,p_person_name,p_phone) $$;
revoke all on function public.submit_company_invitation131(uuid,text,text) from public,anon;
grant execute on function private.submit_company_invitation131(uuid,text,text),public.submit_company_invitation131(uuid,text,text) to authenticated;

-- Existing prepared companies receive codes without recreating their company,
-- workers, contracts or history. Issuance and explicit resend are distinct reads.
alter table private.invitation_registrations131 add column prepared_partner_id132 uuid unique references special_partner_private.preparations(partner_id);

create function private.rotate_invitation_code132(p_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131; code text;
begin
 select * into strict i from private.invitation_registrations131 where id=p_id for update;
 if i.state not in ('pending_registration','pending_approval') then raise sqlstate '42501' using message='Use download guidance for a registered account';end if;
 code:=replace(gen_random_uuid()::text,'-','')||left(replace(gen_random_uuid()::text,'-',''),16);
 perform vault.update_secret(i.secret_id,code);
 update private.invitation_registrations131 set code_digest=encode(sha256(convert_to(code,'UTF8')),'hex'),expires_at=clock_timestamp()+interval '14 days',auth_reservation_id131=null,auth_reservation_expires131=null where id=i.id returning * into i;
 return jsonb_build_object('id',i.id,'kind',i.kind,'state',i.state,'code',code,'phone',i.phone,'expires_at',i.expires_at);
end $$;
revoke all on function private.rotate_invitation_code132(uuid) from public,anon,authenticated;

create function public.prepared_company_invitation132(p_partner_id uuid,p_rotate boolean default false) returns jsonb language plpgsql security definer set search_path='' as $$
declare r special_partner_private.preparations; i private.invitation_registrations131; result jsonb; code text; normalized_phone text;
begin
 perform private.require_reauthentication_session();
 select * into i from private.invitation_registrations131 where prepared_partner_id132=p_partner_id for update;
 select * into r from special_partner_private.preparations where partner_id=p_partner_id for update;
 if not found or private.account_access_allowed() is not true or not exists(select 1 from public.company_members m where m.company_id=r.source_company_id and m.user_id=auth.uid() and m.role::text in ('owner','admin') and m.employment_ended_at is null) then raise sqlstate '42501';end if;
 if r.state<>'awaiting_owner' or r.owner_user_id is not null or r.prepared_company_id is null or r.prepared_worker_id is null
 or not exists(select 1 from public.trade_companies t where t.id=r.trade_id and t.company_id=r.source_company_id and t.linked_company_id=r.prepared_company_id and t.link_status='linked')
 or not exists(select 1 from public.workers w where w.id=r.prepared_worker_id and w.company_id=r.prepared_company_id and w.user_id is null and w.status='active')
 or exists(select 1 from public.company_members where company_id=r.prepared_company_id) then raise sqlstate '42501' using message='Prepared owner registration is not available';end if;
 normalized_phone:='+'||regexp_replace(r.representative_phone,'[^0-9]','','g');
 if normalized_phone !~ '^\+81[789]0[0-9]{8}$' then raise sqlstate '22023';end if;
 select * into i from private.invitation_registrations131 where prepared_partner_id132=r.partner_id for update;
 if not found then
  if p_rotate is not true then raise sqlstate '42501' using message='Create the initial invitation first';end if;
  result:=private.issue_invitation131(r.partner_id,'sko',r.source_company_id,auth.uid(),r.representative_name,normalized_phone,'owner');
  update private.invitation_registrations131 set prepared_partner_id132=r.partner_id where id=r.partner_id;
  return result;
 end if;
 if i.company_id<>r.source_company_id or i.phone<>normalized_phone or i.state not in ('pending_registration','pending_approval') then raise sqlstate '42501';end if;
 if p_rotate is true then return private.rotate_invitation_code132(i.id);end if;
 if i.expires_at<=clock_timestamp() then raise sqlstate '42501' using message='Initial invitation expired; resend it explicitly';end if;
 select decrypted_secret into code from vault.decrypted_secrets where id=i.secret_id;
 return jsonb_build_object('id',i.id,'kind',i.kind,'state',i.state,'code',code,'phone',i.phone,'expires_at',i.expires_at);
end $$;
revoke all on function public.prepared_company_invitation132(uuid,boolean) from public,anon;
grant execute on function public.prepared_company_invitation132(uuid,boolean) to authenticated;

-- Final registration approval attaches the exact prepared company and worker.
-- The reviewer remains the existing master reviewer with existing step-up.
create function private.claim_prepared_invitation132(p_id uuid) returns void language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131;r special_partner_private.preparations;u auth.users;
begin
 select * into strict i from private.invitation_registrations131 where id=p_id for update;
 if i.state<>'approved' or i.prepared_partner_id132 is null or private.invitation_reviewer131(i,true) is not true then raise sqlstate '42501';end if;
 select * into strict r from special_partner_private.preparations where partner_id=i.prepared_partner_id132 for update;
 if r.state='claimed' and r.owner_user_id=i.recipient_user_id then
  if not exists(select 1 from public.company_members where company_id=r.prepared_company_id and user_id=i.recipient_user_id and role::text='owner' and employment_ended_at is null) or not exists(select 1 from public.workers where id=r.prepared_worker_id and company_id=r.prepared_company_id and user_id=i.recipient_user_id and status='active') then raise sqlstate '42501';end if;
  return;
 end if;
 perform pg_advisory_xact_lock(hashtextextended('special-partner-user:'||i.recipient_user_id::text,0));
 perform pg_advisory_xact_lock(hashtextextended(i.recipient_user_id::text,0));
 select * into strict u from auth.users where id=i.recipient_user_id for share;
 if r.state<>'awaiting_owner' or r.owner_user_id is not null or r.source_company_id<>i.company_id or u.id=r.temporary_user_id
 or u.deleted_at is not null or u.is_anonymous is true or (u.banned_until is not null and u.banned_until>clock_timestamp())
 or u.phone_confirmed_at is null or regexp_replace(u.phone,'[^0-9]','','g')<>r.representative_phone
 or exists(select 1 from public.company_members where user_id=u.id or company_id=r.prepared_company_id)
 or exists(select 1 from public.employee_registration_invites where auth_user_id=u.id and status<>'approved')
 or exists(select 1 from public.workers where company_id=r.prepared_company_id and user_id is not null)
 then raise sqlstate '42501' using message='Prepared owner identity or membership changed';end if;
 insert into public.company_members(company_id,user_id,role) values(r.prepared_company_id,u.id,'owner');
 insert into public.company_approval_assignees(company_id,user_id,created_by) values(r.prepared_company_id,u.id,auth.uid());
 update public.workers set user_id=u.id,phone=u.phone where id=r.prepared_worker_id and company_id=r.prepared_company_id and user_id is null;
 if not found then raise sqlstate '42501';end if;
 update special_partner_private.preparations set owner_user_id=u.id,state='claimed',claimed_at=clock_timestamp(),revision=revision+1 where partner_id=r.partner_id returning * into r;
 perform special_partner_private.initialize_received_profile(r.partner_id,u.id);
 insert into special_partner_private.events(partner_id,revision,action,actor_id,channel) values(r.partner_id,r.revision,'final_owner_approval132',auth.uid(),'authenticated');
end $$;
revoke all on function private.claim_prepared_invitation132(uuid) from public,anon,authenticated;
alter function public.approve_invitation_final131(uuid) rename to approve_invitation_final131_base132;
revoke all on function public.approve_invitation_final131_base132(uuid) from public,anon,authenticated;
create function public.approve_invitation_final131(p_invitation_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
 result:=public.approve_invitation_final131_base132(p_invitation_id);
 if exists(select 1 from private.invitation_registrations131 where id=p_invitation_id and prepared_partner_id132 is not null) then perform private.claim_prepared_invitation132(p_invitation_id);end if;
 return result;
end $$;
revoke all on function public.approve_invitation_final131(uuid) from public,anon;
grant execute on function public.approve_invitation_final131(uuid) to authenticated;

create function public.employee_invitation_resend132(p_invitation_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare e public.employee_registration_invites;ctx jsonb;i private.invitation_registrations131;result jsonb;
begin
 select * into i from private.invitation_registrations131 where employee_invite_id=p_invitation_id for update;
 select * into e from public.employee_registration_invites where id=p_invitation_id and employment_ended_at is null for update;
 if not found or e.status not in ('invited','password_changed','profile_pending','approval_pending') then raise sqlstate '42501' using message='Use download guidance for a registered account';end if;
 ctx:=public.employee_registration_context61(e.company_id);
 if ctx->>'employee_register_access' is distinct from 'edit' or (e.requested_role in ('manager','reader') and (ctx->>'employee_register_admin')::boolean is not true) then raise sqlstate '42501';end if;
 select * into i from private.invitation_registrations131 where employee_invite_id=e.id for update;
 if not found then
  result:=private.issue_invitation131(e.id,case when e.requested_role='reader' then 'viewer' else 'employee' end,e.company_id,e.created_by,e.name,e.phone_e164,e.requested_role,e.id,null,e.auth_user_id,null,clock_timestamp()+interval '14 days');
 else result:=private.rotate_invitation_code132(i.id);end if;
 update public.employee_registration_invites set expires_at=greatest(expires_at,clock_timestamp()+interval '14 days') where id=e.id;
 return result;
end $$;
revoke all on function public.employee_invitation_resend132(uuid) from public,anon;
grant execute on function public.employee_invitation_resend132(uuid) to authenticated;

create function public.company_registration_progress132(p_company_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;row jsonb;items jsonb:='[]';i private.invitation_registrations131;
begin
 result:=company_invitation_support76_private.workspace107(p_company_id);
 for row in select value from jsonb_array_elements(result->'items') loop
  if row->>'path'='prepared' then
   select * into i from private.invitation_registrations131 where prepared_partner_id132=(row->>'id')::uuid and company_id=p_company_id;
   row:=row||jsonb_build_object('prepared_code_available132',found and i.state in ('pending_registration','pending_approval') and i.expires_at>clock_timestamp(),'prepared_code_state132',case when i.id is null then null when i.expires_at<=clock_timestamp() and i.state<>'approved' then 'expired' else i.state end);
   if i.id is not null then row:=row||jsonb_build_object('expires_at',i.expires_at,'deadline_state',case when (row->>'received')::boolean then 'used' else 'known' end);end if;
  end if;
  items:=items||jsonb_build_array(row);
 end loop;
 return jsonb_set(result,'{items}',items);
end $$;
revoke all on function public.company_registration_progress132(uuid) from public,anon;
grant execute on function public.company_registration_progress132(uuid) to authenticated;

-- Review identifies the prepared target company while preserving the original
-- reviewer and step-up checks and response shape.
alter function public.invitation_final_review131(uuid) rename to invitation_final_review131_base132;
revoke all on function public.invitation_final_review131_base132(uuid) from public,anon,authenticated;
create function public.invitation_final_review131(p_invitation_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb; label text;
begin
 result:=public.invitation_final_review131_base132(p_invitation_id);
 select p.company_name into label from private.invitation_registrations131 i join special_partner_private.preparations p on p.partner_id=i.prepared_partner_id132 where i.id=p_invitation_id;
 if label is not null then result:=result||jsonb_build_object('company_name',label);end if;
 return result;
end $$;
revoke all on function public.invitation_final_review131(uuid) from public,anon;
grant execute on function public.invitation_final_review131(uuid) to authenticated;

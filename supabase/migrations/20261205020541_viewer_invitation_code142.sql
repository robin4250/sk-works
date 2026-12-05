-- Use the existing code/password/approval broker for viewer invitations.
-- Approval remains the only point where membership and selected cards apply.
create or replace function private.create_viewer_invitation142(p_company_id uuid,p_name text,p_phone text,p_cards jsonb,p_cards_company_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare cid uuid:=member_invite64_private.admin_company();sid uuid;normalized_phone text;wid uuid;iid uuid;matches integer;issued jsonb;
begin
 sid:=private.require_reauthentication_session();
 if cid is distinct from p_company_id or cid is distinct from p_cards_company_id or p_name is null or length(btrim(p_name)) not between 1 and 150 then raise sqlstate '22023' using message='Invalid viewer invitation';end if;
 normalized_phone:=regexp_replace(coalesce(p_phone,''),'[^0-9]','','g');
 if normalized_phone ~ '^0(70|80|90)[0-9]{8}$' then normalized_phone:='81'||substring(normalized_phone from 2);end if;
 if normalized_phone !~ '^81(70|80|90)[0-9]{8}$' then raise sqlstate '22023' using message='Invalid mobile phone';end if;
 normalized_phone:='+'||normalized_phone;
 perform member_invite64_private.validate_cards(p_cards);
 perform pg_advisory_xact_lock(hashtextextended('member-invite64:'||cid::text||':'||normalized_phone,0));
 if exists(select 1 from public.employee_registration_invites i where i.company_id=cid and i.phone_e164=normalized_phone and i.employment_ended_at is null and i.status not in('cancelled')) then raise sqlstate '23505' using message='Invitation already exists';end if;
 perform 1 from public.workers w where w.company_id=cid and regexp_replace(w.phone,'[^0-9]','','g') in(ltrim(normalized_phone,'+'),'0'||substring(normalized_phone from 4)) for update;
 select count(*),min(w.id::text)::uuid into matches,wid from public.workers w where w.company_id=cid and regexp_replace(w.phone,'[^0-9]','','g') in(ltrim(normalized_phone,'+'),'0'||substring(normalized_phone from 4));
 if matches>1 then raise sqlstate '23505' using message='Worker phone is ambiguous';end if;
 if matches=1 and not exists(select 1 from public.workers w where w.id=wid and w.user_id is null and w.status::text='active' and w.affiliation='employee' and w.name=btrim(p_name)) then raise sqlstate '42501' using message='Existing worker must be reviewed';end if;
 if matches=0 then
  insert into public.workers(company_id,affiliation,name,phone,status,user_id) values(cid,'employee',btrim(p_name),normalized_phone,'active',null) returning id into wid;
 end if;
 insert into public.employee_registration_invites(company_id,worker_id,auth_user_id,name,phone_e164,requested_role,created_by)
 values(cid,wid,null,btrim(p_name),normalized_phone,'reader',auth.uid()) returning id into iid;
 insert into member_invite64_private.pending_cards(invitation_id,company_id,issuer_id,issuer_session_id,requested_role,cards)
 values(iid,cid,auth.uid(),sid,'reader',p_cards);
 issued:=private.employee_invitation_code131(iid);
 if member_invite64_private.admin_company() is distinct from cid or private.require_reauthentication_session() is distinct from sid then raise sqlstate '42501';end if;
 return jsonb_build_object('id',iid,'worker_id',wid,'name',btrim(p_name),'phone',normalized_phone,'code',issued->>'code','memberCardReceipt',jsonb_build_object('contract_version',2,'company_id',cid,'requested_role','reader','invitation_id',iid,'cards',p_cards));
end$$;
revoke all on function private.create_viewer_invitation142(uuid,text,text,jsonb,uuid) from public,anon;
grant execute on function private.create_viewer_invitation142(uuid,text,text,jsonb,uuid) to authenticated;
create or replace function public.create_viewer_invitation142(p_company_id uuid,p_name text,p_phone text,p_cards jsonb,p_cards_company_id uuid)
returns jsonb language sql security invoker set search_path='' as $$select private.create_viewer_invitation142(p_company_id,p_name,p_phone,p_cards,p_cards_company_id)$$;
revoke all on function public.create_viewer_invitation142(uuid,text,text,jsonb,uuid) from public,anon;
grant execute on function public.create_viewer_invitation142(uuid,text,text,jsonb,uuid) to authenticated;

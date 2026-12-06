do $guard170$begin
 if md5(pg_get_functiondef('document_warehouse87_private.caps(uuid)'::regprocedure))<>'37cc0c9967cf4d7bf2d0e288f7a2a536'then raise exception 'read170 function drift: document_warehouse87_private.caps';end if;
 if md5(pg_get_functiondef('private.expense_review_access(uuid)'::regprocedure))<>'df8632559e1dc8ce57168c756f33cc43'then raise exception 'read170 function drift: private.expense_review_access';end if;
 if md5(pg_get_functiondef('private.expense_receipt_access(text,boolean)'::regprocedure))<>'9564faeaf8cda3618ce4c90a525d030a'then raise exception 'read170 function drift: private.expense_receipt_access';end if;
end $guard170$;
-- Read-only add-ons do not change the existing 16-card member contract.
create table private.support_read_addons170(
 sub_id uuid primary key references private.support_sub_ids142(id),
 company_id uuid not null references public.companies(id),
 cards_snapshot jsonb not null,
 addons jsonb not null check(jsonb_typeof(addons)='object'),
 created_by uuid not null, created_session_id uuid not null,
 created_at timestamptz not null default clock_timestamp()
);
alter table private.support_read_addons170 enable row level security;
revoke all on private.support_read_addons170 from public,anon,authenticated,service_role;

create function private.support_extra_read170(cid uuid,card_key text)returns boolean
language plpgsql stable security definer set search_path=''as $$
begin
 if auth.uid()is null or card_key not in('expense_claims','document_warehouse')or
  public.account_server_access_allowed(auth.uid())is not true then return false;end if;
 perform private.require_reauthentication_session();
 return exists(select 1 from private.support_sub_ids142 s
  join private.support_read_addons170 a on a.sub_id=s.id and a.company_id=s.company_id
  join private.support_issued_access147 g on g.sub_id=s.id and g.company_id=s.company_id
  join public.company_members m on m.company_id=s.company_id and m.user_id=s.auth_user_id
  where s.auth_user_id=auth.uid()and s.company_id=cid
   and m.employment_ended_at is null and m.role::text in('manager','viewer')
   and g.requested_access_profile='company_selected'and a.cards_snapshot=g.cards
   and a.addons->>card_key='read'and private.support_business_ready146(s.id));
exception when insufficient_privilege then return false;
end$$;
revoke all on function private.support_extra_read170(uuid,text)from public,anon,authenticated,service_role;

create function private.support_extra_requested170(cid uuid,card_key text)returns boolean
language sql stable security definer set search_path=''as $$
 select auth.uid()is not null and exists(select 1 from private.support_sub_ids142 s
 join private.support_read_addons170 a on a.sub_id=s.id and a.company_id=s.company_id
 where s.auth_user_id=auth.uid()and s.company_id=cid and a.addons->>card_key='read')
$$;
revoke all on function private.support_extra_requested170(uuid,text)from public,anon,authenticated,service_role;

create function private.issue_support_sub170(p_company_id uuid,p_name text,p_cards jsonb,p_addons jsonb)returns jsonb
language plpgsql security definer set search_path=''as $$
declare v jsonb;sub uuid;sid uuid;
begin
 sid:=private.require_reauthentication_session();
 if p_addons is null or jsonb_typeof(p_addons)<>'object'or
  exists(select 1 from jsonb_each(p_addons)e where e.key not in('expense_claims','document_warehouse')or e.value not in('"none"'::jsonb,'"read"'::jsonb))then
  raise sqlstate'22023'using message='invalid_read_only_support_addons';end if;
 -- Legacy issuance still requires the real company issuer and current main secondary.
 v:=private.issue_support_sub147(p_company_id,p_name,'company_selected',p_cards);
 sub:=(v->>'sub_id')::uuid;
 insert into private.support_read_addons170(sub_id,company_id,cards_snapshot,addons,created_by,created_session_id)
 select s.id,s.company_id,g.cards,p_addons,auth.uid(),sid
 from private.support_sub_ids142 s join private.support_issued_access147 g on g.sub_id=s.id
 where s.id=sub and s.company_id=p_company_id and g.created_by=auth.uid();
 if not found then raise sqlstate'42501';end if;
 return v;
end$$;
create function public.issue_support_sub170(p_company_id uuid,p_name text,p_cards jsonb,p_addons jsonb)returns jsonb
language sql set search_path=''as $$select private.issue_support_sub170(p_company_id,p_name,p_cards,p_addons)$$;

create function private.issued_support_workspace170(p_company_id uuid)returns jsonb
language plpgsql security definer set search_path=''as $$
declare w jsonb;items jsonb;
begin
 w:=private.issued_support_workspace147(p_company_id);
 select coalesce(jsonb_agg(e||jsonb_build_object('requested_addons',coalesce(a.addons,'{}'::jsonb)) order by ord),'[]'::jsonb)into items
 from jsonb_array_elements(w->'items')with ordinality x(e,ord)
 left join private.support_read_addons170 a on a.sub_id=(e->>'sub_id')::uuid and a.company_id=p_company_id;
 return w||jsonb_build_object('items',items,'card_keys',(w->'card_keys')||'["expense_claims","document_warehouse"]'::jsonb);
end$$;
create function public.issued_support_workspace170(p_company_id uuid)returns jsonb
language sql set search_path=''as $$select private.issued_support_workspace170(p_company_id)$$;

create function private.support_extra_context170()returns jsonb
language plpgsql security definer set search_path=''as $$
declare v jsonb;cid uuid;
begin
 v:=private.support_business_identity146();
 if v is null then raise sqlstate'42501';end if;
 cid:=(v->>'company_id')::uuid;
 return v||jsonb_build_object('protocol','sko-support-extras-v170',
  'company_name',(select name from public.companies where id=cid),
  'addons',jsonb_build_object('expense_claims',private.support_extra_read170(cid,'expense_claims'),
   'document_warehouse',private.support_extra_read170(cid,'document_warehouse')));
end$$;
create function public.support_extra_context170()returns jsonb
language sql set search_path=''as $$select private.support_extra_context170()$$;

create function private.support_expense_workspace170(p_company uuid,p_month date)returns jsonb
language plpgsql security definer set search_path=''as $$
declare claims jsonb;ctx jsonb;
begin
 ctx:=private.support_extra_context170();
 if p_company is distinct from(ctx->>'company_id')::uuid or p_month is null or
  private.support_extra_read170(p_company,'expense_claims')is not true then
  raise sqlstate'42501'using message='expense_read_access_required';end if;
 select coalesce(jsonb_agg(to_jsonb(e)order by e.incurred_on,e.submitted_at,e.id),'[]'::jsonb)into claims
 from private.expense_claims e where e.company_id=p_company
  and e.incurred_on>=date_trunc('month',p_month)::date
  and e.incurred_on<(date_trunc('month',p_month)+interval'1 month')::date;
 return ctx||jsonb_build_object('claims',claims,'can_review',false,'can_configure',false,
  'can_settle',false,'settlement_choice_enabled',false,'cost_allocation_enabled',false,
  'review_flow_enabled',true,'settings_revision',0,'approver_ids','[]'::jsonb,
  'candidates','[]'::jsonb,'destinations','[]'::jsonb);
end$$;
create function public.support_expense_workspace170(p_company uuid,p_month date)returns jsonb
language sql set search_path=''as $$select private.support_expense_workspace170(p_company,p_month)$$;

revoke all on function private.issue_support_sub170(uuid,text,jsonb,jsonb),public.issue_support_sub170(uuid,text,jsonb,jsonb),
 private.issued_support_workspace170(uuid),public.issued_support_workspace170(uuid),
 private.support_extra_context170(),public.support_extra_context170(),
 private.support_expense_workspace170(uuid,date),public.support_expense_workspace170(uuid,date)
 from public,anon,service_role;
grant execute on function private.issue_support_sub170(uuid,text,jsonb,jsonb),public.issue_support_sub170(uuid,text,jsonb,jsonb),
 private.issued_support_workspace170(uuid),public.issued_support_workspace170(uuid),
 private.support_extra_context170(),public.support_extra_context170(),
 private.support_expense_workspace170(uuid,date),public.support_expense_workspace170(uuid,date)
 to authenticated;
CREATE OR REPLACE FUNCTION document_warehouse87_private.caps(cid uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb:='{}';r text;k text;full_access boolean:=false;card text;begin
 select role::text into r from private.support_business_members146 where company_id=cid and user_id=auth.uid()and employment_ended_at is null;
 card:='edit'; -- Warehouse capabilities are independent of financial cards.
 full_access:=r in('owner','admin')and card='edit';
 if not full_access and r in('manager','viewer')and card in('read','edit')then select value into v from document_warehouse87_private.permissions where company_id=cid and user_id=auth.uid();end if;
 v:=coalesce(v,'{}');
 foreach k in array array['read','template_create','template_edit','template_trash','draft_create','draft_edit','draft_trash','share','stamp_use']loop
 v:=jsonb_set(v,array[k],to_jsonb(full_access or(card='edit'and coalesce((v->>k)::boolean,false))),true);end loop;
 if private.support_extra_requested170(cid,'document_warehouse')then return jsonb_build_object('read',private.support_extra_read170(cid,'document_warehouse'),'template_create',false,'template_edit',false,'template_trash',false,'draft_create',false,'draft_edit',false,'draft_trash',false,'share',false,'stamp_use',false,'manage_permissions',false,'stamp_register',false);end if;
 return v||jsonb_build_object('manage_permissions',full_access,'stamp_register',full_access);
end; $function$
;

CREATE OR REPLACE FUNCTION private.expense_review_access(p_company uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare role_name text; selected uuid[];
begin
 if auth.uid() is null or not private.account_access_allowed() then raise exception 'account unavailable' using errcode='42501'; end if;
 select m.role::text into role_name from public.company_members m join public.companies c on c.id=m.company_id where m.company_id=p_company and m.user_id=auth.uid() and m.employment_ended_at is null;
 if not found then raise exception 'company membership required' using errcode='42501'; end if;
 if private.support_extra_requested170(p_company,'expense_claims')then return jsonb_build_object('can_configure',false,'can_review',false);end if;
 select approver_ids into selected from private.expense_approval_settings where company_id=p_company;
 return jsonb_build_object('can_configure',role_name in ('owner','admin'),'can_review',role_name in ('owner','admin','manager','viewer') and auth.uid()=any(coalesce(selected,'{}'::uuid[])));
end $function$
;

CREATE OR REPLACE FUNCTION private.expense_receipt_access(p_path text, p_write boolean)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare receipt private.expense_receipts%rowtype;
begin
 if auth.uid() is null or not private.account_access_allowed() then return false;end if;
 select * into receipt from private.expense_receipts where object_path=case when right(p_path,10)='.thumb.jpg' then left(p_path,length(p_path)-10) else p_path end;
 if not found or not exists(select 1 from public.company_members where company_id=receipt.company_id and user_id=auth.uid() and employment_ended_at is null) then return false;end if;
 if private.support_extra_requested170(receipt.company_id,'expense_claims')then
  return not p_write and receipt.attached and private.support_extra_read170(receipt.company_id,'expense_claims')
   and exists(select 1 from private.expense_claims where id=receipt.claim_id and company_id=receipt.company_id);
 end if;
 if p_write then return receipt.created_by=auth.uid() and not receipt.attached;end if;
 if receipt.created_by=auth.uid() then return true;end if;
 return receipt.attached and exists(select 1 from private.expense_claims where id=receipt.claim_id and company_id=receipt.company_id)
  and (coalesce((private.expense_review_access(receipt.company_id)->>'can_review')::boolean,false)
   or coalesce((private.expense_review_access(receipt.company_id)->>'can_configure')::boolean,false));
end $function$
;

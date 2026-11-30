-- Isolated persistence fixture. Authorization dependencies are stubs; guards are separately diff-reviewed.
do $$
#variable_conflict use_variable
declare payload jsonb; source jsonb; result jsonb; kind text; mode text; subject uuid; failure boolean;
begin
 foreach kind in array array['payment_certificate','invoice'] loop
  payload:=jsonb_build_object('version',1,'kind',case when kind='invoice' then 'acceptance' else 'order' end,'month','2026-11',
   'issuer',jsonb_build_object('name','会社','address','','corporate_number','','representative_name',''),
   'counterparty',jsonb_build_object('name','相手','address','','corporate_number','','representative_name',''),
   'issue_date','','order_date','','work_name','','work_address','','period_start','','period_end','','payment_conditions','','acceptance_text','','notes','',
   'total_amount_yen',110000,'tax_amount_yen',10000,'form_fields',jsonb_build_object('schema',4));
  source:=jsonb_build_object('source_blocked',false,'can_manage',true,'source_locked',false,'company_id','10000000-0000-4000-8000-000000000002','source_revision','1','source_fingerprint','unchanged','month','2026-11','defaults',payload);
  perform set_config('test.source',source::text,false);
  foreach mode in array array['blank','partial','normal'] loop
   subject:=gen_random_uuid();
   if mode='partial' then payload:=payload||'{"work_name":"一部入力","period_start":"2026-11-01"}'; end if;
   if mode='normal' then payload:=payload||'{"issue_date":"2026-11-01","order_date":"2026-11-01","work_name":"工事","work_address":"東京","period_start":"2026-11-01","period_end":"2026-11-30","payment_conditions":"翌月支払","acceptance_text":"承諾"}';end if;
   result:=private.save_trade_document_attachment(kind,subject,'1',0,payload);
   if result->'payload'->>'issue_date' is distinct from payload->>'issue_date' or result->'payload'->>'total_amount_yen'<>'110000' then raise exception 'round trip changed inputs';end if;
   if not exists(select from private.trade_document_attachments a where a.subject_id=subject and a.payload->>'work_name'=payload->>'work_name') then raise exception 'persist/reopen failed';end if;
   result:=private.save_trade_document_attachment(kind,subject,'1',1,(result->'payload')||'{"issue_date":"","notes":""}');
   if result->'payload'->>'issue_date'<>'' then raise exception 'erased default revived';end if;
  end loop;
  begin perform private.save_trade_document_attachment(kind,gen_random_uuid(),'1',0,payload||'{"issue_date":"2026-02-30"}');raise exception 'accepted invalid date' using errcode='P0002';exception when datetime_field_overflow then null;end;
  perform set_config('test.source',(source||'{"can_manage":false}')::text,false);
  begin perform private.save_trade_document_attachment(kind,gen_random_uuid(),'1',0,payload);raise exception 'bypassed manage' using errcode='P0002';exception when insufficient_privilege then null;end;
  perform set_config('test.source',(source||'{"source_blocked":true}')::text,false);
  begin perform private.save_trade_document_attachment(kind,gen_random_uuid(),'1',0,payload);raise exception 'bypassed source' using errcode='P0002';exception when object_not_in_prerequisite_state then null;end;
  perform set_config('test.source',source::text,false);
  if kind='payment_certificate' then
   begin perform private.save_trade_document_attachment(kind,gen_random_uuid(),'1',0,payload||'{"total_amount_yen":0}');raise exception 'changed source money' using errcode='P0002';exception when invalid_parameter_value then null;end;
  end if;
  begin perform private.save_trade_document_attachment(kind,gen_random_uuid(),'1',0,payload||'{"issue_date":"","form_fields":{"schema":2}}');raise exception 'legacy gate removed' using errcode='P0002';exception when invalid_parameter_value then null;end;
 end loop;
end $$;
-- Exact warehouse mutation: empty name create/save, version round-trip and legacy template name requirement.
do $$
declare c uuid:='10000000-0000-4000-8000-000000000002';t uuid:=gen_random_uuid();r jsonb;d uuid;begin
 insert into document_warehouse87_private.templates(id,company_id,name)values(t,c,'ひな型');
 insert into document_warehouse87_private.template_versions(template_id,version,page_geometry,layout)values(t,1,'[]','[]');
 r:=public.document_warehouse_mutate87(c,'draft_create',jsonb_build_object('name','','template_id',t,'template_version',1,'layout','[]'::jsonb),0,gen_random_uuid());
 select id into d from document_warehouse87_private.drafts where template_id=t;
 if d is null or not exists(select from document_warehouse87_private.drafts where id=d and name='')then raise exception 'blank create failed';end if;
 update document_warehouse87_private.drafts set name='old default' where id=d;
 r:=public.document_warehouse_mutate87(c,'draft_save',jsonb_build_object('id',d,'name','','layout','[]'::jsonb),1,gen_random_uuid());
 if not exists(select from document_warehouse87_private.drafts where id=d and name='' and current_version=2)then raise exception 'blank erased name revived';end if;
 begin perform public.document_warehouse_mutate87(c,'template_create','{"name":""}',0,gen_random_uuid());raise exception 'template metadata gate removed' using errcode='P0002';exception when invalid_parameter_value then null;end;
end $$;
-- Notification only to enabled masters, no code/phone in content, no automatic approval.
insert into private.master_admins values(auth.uid(),true),('10000000-0000-4000-8000-000000000009',false);
insert into public.company_members values(auth.uid(),'10000000-0000-4000-8000-000000000002','admin',null);
do $$declare req uuid:=gen_random_uuid();r jsonb;begin
 insert into private.company_registration_requests(id,company_id)values(req,'10000000-0000-4000-8000-000000000002');
 if (select count(*) from public.app_notifications where action_id=req and action_key='company_registration_request')<>1 then raise exception 'notification absent/duplicate';end if;
 r:=public.company_registration_notice123(req);
 if r->>'decision'<>'pending' or r?'phone' or r?'code' then raise exception 'approval bypass/data disclosure';end if;
 update private.company_registration_requests set decision='approved'where id=req;
 if public.company_registration_notice123(req)->>'decision'<>'approved' then raise exception 'notice state stale';end if;
 if (select count(*) from public.app_notifications where action_id=req)<>1 then raise exception 'approval duplicated notice';end if;
 update private.master_admins set enabled=false;
 begin perform public.company_registration_notice123(req);raise exception 'non-master access' using errcode='P0002';exception when insufficient_privilege then null;end;
end $$;
select 'PASS blank/partial/normal monthly persistence; blank warehouse persistence; notification and state/guard regressions' as result;

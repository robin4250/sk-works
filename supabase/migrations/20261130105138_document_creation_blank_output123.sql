-- Fail closed if the reviewed production definitions changed before installation.
do $$ begin
 if (select md5(prosrc) from pg_proc where oid='private.save_trade_document_attachment(text,uuid,text,integer,jsonb)'::regprocedure) is distinct from '244dfa4b9bb957e610aafd9196bef17a' or
    (select md5(prosrc) from pg_proc where oid='public.document_warehouse_mutate87(uuid,text,jsonb,bigint,uuid)'::regprocedure) is distinct from 'bb4c0b377c7a87f8cd463ee0f1abd3d6' then
  raise exception 'document123 baseline changed; re-review before installation' using errcode='55000';
 end if;
end $$;
-- Blank paper output only. No business confirmation/approval/payroll mutation.
-- Preserve existing function ownership/grants, RLS, scope and concurrency guards.
ALTER TABLE document_warehouse87_private.drafts DROP CONSTRAINT drafts_name_check;
ALTER TABLE document_warehouse87_private.drafts ADD CONSTRAINT drafts_name_check CHECK (length(btrim(name)) <= 160);
CREATE OR REPLACE FUNCTION public.document_warehouse_mutate87(p_company_id uuid, p_operation text, p_payload jsonb, p_expected_revision bigint, p_operation_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
<<warehouseop>>
declare sid uuid;c jsonb;id uuid;req text;prior document_warehouse87_private.operations%rowtype;t document_warehouse87_private.templates%rowtype;d document_warehouse87_private.drafts%rowtype;tv document_warehouse87_private.template_versions%rowtype;dv document_warehouse87_private.draft_versions%rowtype;v integer;out jsonb;allowed text[];uid uuid;k text;kind text;begin
 sid:=document_warehouse87_private.actor(p_company_id,true);c:=document_warehouse87_private.caps(p_company_id);
 if p_payload is null or jsonb_typeof(p_payload)<>'object'or octet_length(p_payload::text)>1100000 or p_operation_id is null or p_expected_revision is null or p_expected_revision<0 then raise sqlstate'22023';end if;
 id:=nullif(p_payload->>'id','')::uuid;
 if p_operation like'template_%'then
 kind:='template';
 if p_operation='template_create'then k:='template_create';allowed:=array['name','asset_id','thumbnail_id','page_geometry','layout'];
 elsif p_operation in('template_trash','template_restore')then k:='template_trash';allowed:=array['id'];
 elsif p_operation='template_rename'then k:='template_edit';allowed:=array['id','name'];
 elsif p_operation='template_layout'then k:='template_edit';allowed:=array['id','layout'];
 elsif p_operation='template_replace'then k:='template_edit';allowed:=array['id','asset_id','thumbnail_id','page_geometry','layout','positions_confirmed'];else raise sqlstate'22023';end if;
 if not(c->>k)::boolean then raise sqlstate'42501'using message='warehouse_operation_denied';end if;
 elsif p_operation like'draft_%'then
 kind:='draft';
 if p_operation='draft_create'then k:='draft_create';allowed:=array['name','worker_id','template_id','template_version','asset_id','thumbnail_id','layout'];
 elsif p_operation in('draft_trash','draft_restore')then k:='draft_trash';allowed:=array['id'];
 elsif p_operation in('draft_share','draft_revoke')then k:='share';allowed:=array['id','version'];
 elsif p_operation='draft_finalize'then k:='draft_edit';allowed:=array['id'];
 elsif p_operation='draft_save'then k:='draft_edit';allowed:=array['id','name','asset_id','thumbnail_id','layout'];else raise sqlstate'22023';end if;
 if not(c->>k)::boolean or(p_operation<>'draft_create'and not document_warehouse87_private.draft_access(p_company_id,id,true))then raise sqlstate'42501'using message='warehouse_operation_denied';end if;
 elsif p_operation='grant_subadmin'then kind:='permission';allowed:=array['user_id','capabilities'];if not(c->>'manage_permissions')::boolean then raise sqlstate'42501';end if;
 elsif p_operation='grant_draft'then kind:='permission';allowed:=array['id','user_id','can_read','can_edit'];if not(c->>'manage_permissions')::boolean and not exists(select 1 from document_warehouse87_private.drafts where drafts.id=warehouseop.id and company_id=p_company_id and creator_id=auth.uid())then raise sqlstate'42501';end if;
 else raise sqlstate'22023'using message='warehouse_operation_invalid';end if;
 if p_payload-allowed<>'{}'::jsonb then raise sqlstate'22023'using message='warehouse_operation_fields_invalid';end if;
 if p_operation in('template_create','template_rename')and(jsonb_typeof(p_payload->'name')is distinct from'string'or length(btrim(p_payload->>'name'))not between 1 and 160)then raise sqlstate'22023'using message='warehouse_name_invalid';end if;
 if p_operation='draft_create'and(jsonb_typeof(p_payload->'name')is distinct from'string'or length(btrim(p_payload->>'name'))>160)then raise sqlstate'22023'using message='warehouse_name_invalid';end if;
 if p_operation='draft_save'and p_payload?'name'and(jsonb_typeof(p_payload->'name')is distinct from'string'or length(btrim(p_payload->>'name'))>160)then raise sqlstate'22023'using message='warehouse_name_invalid';end if;
 req:=encode(sha256(convert_to(jsonb_build_object('op',p_operation,'payload',p_payload,'revision',p_expected_revision)::text,'UTF8')),'hex');
 perform pg_advisory_xact_lock(hashtextextended('warehouse87:'||p_company_id::text||auth.uid()::text||sid::text||p_operation_id::text,0));
 select *into prior from document_warehouse87_private.operations where company_id=p_company_id and actor_id=auth.uid()and session_id=sid and operation_id=p_operation_id;
 if found then if prior.request_hash<>req then raise sqlstate'40001'using message='warehouse_operation_changed';end if;if prior.reply?'id'and prior.reply->>'kind'in('template','draft')then perform document_warehouse87_private.entry(p_company_id,prior.reply->>'kind',(prior.reply->>'id')::uuid);end if;return document_warehouse87_private.scope_reply(p_company_id,prior.reply);end if;
 if p_operation like'template_%'and p_operation<>'template_create'then
 select *into t from document_warehouse87_private.templates where templates.id=warehouseop.id and company_id=p_company_id for update;
 if not found then raise sqlstate'42501';end if;if t.revision<>p_expected_revision then raise sqlstate'40001'using message='warehouse_revision_changed';end if;
 if t.trashed and p_operation<>'template_restore'then raise sqlstate'42501'using message='warehouse_in_trash';end if;
 select *into tv from document_warehouse87_private.template_versions where template_id=t.id and version=t.current_version;
 elsif p_operation like'draft_%'and p_operation<>'draft_create'then
 select *into d from document_warehouse87_private.drafts where drafts.id=warehouseop.id and company_id=p_company_id for update;
 if d.revision<>p_expected_revision then raise sqlstate'40001'using message='warehouse_revision_changed';end if;
 if d.trashed and p_operation<>'draft_restore'then raise sqlstate'42501'using message='warehouse_in_trash';end if;
 select *into dv from document_warehouse87_private.draft_versions where draft_id=d.id and version=d.current_version;
 select *into tv from document_warehouse87_private.template_versions where template_id=d.template_id and version=d.template_version;
 end if;
 if p_operation in('template_create','draft_create')and p_expected_revision<>0 then raise sqlstate'40001';end if;
 if p_operation='template_create'then
 id:=gen_random_uuid();perform document_warehouse87_private.validate_layout(p_payload->'page_geometry',p_payload->'layout');perform document_warehouse87_private.verify_geometry((p_payload->>'asset_id')::uuid,p_payload->'page_geometry');
 insert into document_warehouse87_private.templates(id,company_id,creator_id,name)values(id,p_company_id,auth.uid(),btrim(p_payload->>'name'));
 perform document_warehouse87_private.attach(p_company_id,(p_payload->>'asset_id')::uuid,'template_pdf','template',id,1);if p_payload->>'asset_id'is null then raise sqlstate'22023';end if;
 perform document_warehouse87_private.attach(p_company_id,(p_payload->>'thumbnail_id')::uuid,'thumbnail','template',id,1);perform document_warehouse87_private.layout_stamps(p_company_id,p_payload->'layout','template',id,1);
 insert into document_warehouse87_private.template_versions(template_id,version,company_id,name,asset_id,thumbnail_id,page_geometry,layout,created_by)values(id,1,p_company_id,btrim(p_payload->>'name'),(p_payload->>'asset_id')::uuid,(p_payload->>'thumbnail_id')::uuid,p_payload->'page_geometry',p_payload->'layout',auth.uid());
 elsif p_operation in('template_replace','template_layout')then
 if p_operation='template_replace'then
 perform document_warehouse87_private.validate_layout(p_payload->'page_geometry',p_payload->'layout');perform document_warehouse87_private.verify_geometry((p_payload->>'asset_id')::uuid,p_payload->'page_geometry');if p_payload->'page_geometry'<>tv.page_geometry and p_payload->'positions_confirmed'is distinct from'true'::jsonb then raise sqlstate'22023'using message='warehouse_geometry_confirmation_required';end if;
 perform document_warehouse87_private.attach(p_company_id,(p_payload->>'asset_id')::uuid,'template_pdf','template',id,t.revision);perform document_warehouse87_private.attach(p_company_id,(p_payload->>'thumbnail_id')::uuid,'thumbnail','template',id,t.revision);
 else p_payload:=p_payload||jsonb_build_object('asset_id',tv.asset_id,'thumbnail_id',tv.thumbnail_id,'page_geometry',tv.page_geometry);perform document_warehouse87_private.validate_layout(tv.page_geometry,p_payload->'layout');end if;
 perform document_warehouse87_private.layout_stamps(p_company_id,p_payload->'layout','template',id,t.revision);
 insert into document_warehouse87_private.template_versions(template_id,version,company_id,name,asset_id,thumbnail_id,page_geometry,layout,created_by)values(id,t.current_version+1,p_company_id,t.name,(p_payload->>'asset_id')::uuid,(p_payload->>'thumbnail_id')::uuid,p_payload->'page_geometry',p_payload->'layout',auth.uid());
 update document_warehouse87_private.templates set current_version=current_version+1,revision=revision+1,updated_at=clock_timestamp()where templates.id=warehouseop.id;
 elsif p_operation='template_rename'then update document_warehouse87_private.templates set name=btrim(p_payload->>'name'),revision=revision+1,updated_at=clock_timestamp()where templates.id=warehouseop.id;
 elsif p_operation in('template_trash','template_restore')then update document_warehouse87_private.templates set trashed=(p_operation='template_trash'),revision=revision+1,updated_at=clock_timestamp()where templates.id=warehouseop.id;
 elsif p_operation='draft_create'then
 perform document_warehouse87_private.entry(p_company_id,'template',(p_payload->>'template_id')::uuid,(p_payload->>'template_version')::integer);
 if exists(select 1 from document_warehouse87_private.templates where templates.id=(p_payload->>'template_id')::uuid and trashed)then raise sqlstate'42501';end if;
 select *into tv from document_warehouse87_private.template_versions where template_id=(p_payload->>'template_id')::uuid and version=(p_payload->>'template_version')::integer;
 if p_payload->>'worker_id'is not null then perform public.document_warehouse_autofill87(p_company_id,(p_payload->>'worker_id')::uuid);end if;
 perform document_warehouse87_private.validate_layout(tv.page_geometry,p_payload->'layout');if p_payload->>'asset_id'is not null then perform document_warehouse87_private.verify_geometry((p_payload->>'asset_id')::uuid,tv.page_geometry);end if;id:=gen_random_uuid();
 insert into document_warehouse87_private.drafts(id,company_id,creator_id,worker_id,template_id,template_version,name)values(id,p_company_id,auth.uid(),(p_payload->>'worker_id')::uuid,tv.template_id,tv.version,btrim(p_payload->>'name'));
 perform document_warehouse87_private.attach(p_company_id,(p_payload->>'asset_id')::uuid,'output_pdf','draft',id,1);perform document_warehouse87_private.attach(p_company_id,(p_payload->>'thumbnail_id')::uuid,'thumbnail','draft',id,1);perform document_warehouse87_private.layout_stamps(p_company_id,p_payload->'layout','draft',id,1);
 insert into document_warehouse87_private.draft_versions(draft_id,version,company_id,asset_id,thumbnail_id,layout,created_by)values(id,1,p_company_id,(p_payload->>'asset_id')::uuid,(p_payload->>'thumbnail_id')::uuid,p_payload->'layout',auth.uid());
 elsif p_operation='draft_save'then
 if p_payload->>'asset_id'is not null then perform document_warehouse87_private.verify_geometry((p_payload->>'asset_id')::uuid,tv.page_geometry);end if;
 perform document_warehouse87_private.validate_layout(tv.page_geometry,p_payload->'layout');perform document_warehouse87_private.attach(p_company_id,(p_payload->>'asset_id')::uuid,'output_pdf','draft',id,d.revision);perform document_warehouse87_private.attach(p_company_id,(p_payload->>'thumbnail_id')::uuid,'thumbnail','draft',id,d.revision);perform document_warehouse87_private.layout_stamps(p_company_id,p_payload->'layout','draft',id,d.revision);
 insert into document_warehouse87_private.draft_versions(draft_id,version,company_id,asset_id,thumbnail_id,layout,created_by)values(id,d.current_version+1,p_company_id,(p_payload->>'asset_id')::uuid,(p_payload->>'thumbnail_id')::uuid,p_payload->'layout',auth.uid());
 update document_warehouse87_private.drafts set name=case when p_payload?'name' then btrim(p_payload->>'name') else name end,current_version=current_version+1,revision=revision+1,shared_version=null,shared_uid=null,updated_at=clock_timestamp()where drafts.id=warehouseop.id;
 elsif p_operation='draft_finalize'then
 if dv.asset_id is null then raise sqlstate'22023'using message='warehouse_completed_pdf_required';end if;
 insert into document_warehouse87_private.draft_versions(draft_id,version,company_id,asset_id,thumbnail_id,layout,finalized,created_by)values(id,d.current_version+1,p_company_id,dv.asset_id,dv.thumbnail_id,dv.layout,true,auth.uid());
 update document_warehouse87_private.drafts set current_version=current_version+1,revision=revision+1,shared_version=null,shared_uid=null,updated_at=clock_timestamp()where drafts.id=warehouseop.id;
 elsif p_operation in('draft_trash','draft_restore','draft_revoke')then
 update document_warehouse87_private.drafts set trashed=case when p_operation='draft_revoke'then trashed else p_operation='draft_trash'end,revision=revision+1,shared_version=null,shared_uid=null,updated_at=clock_timestamp()where drafts.id=warehouseop.id;
 elsif p_operation='draft_share'then
 if(p_payload->>'version')::integer is distinct from d.current_version or dv.asset_id is null then raise sqlstate'40001'using message='warehouse_share_current_version_required';end if;
 select user_id into uid from public.workers where workers.id=d.worker_id and company_id=p_company_id and status::text='active';
 if uid is null or not exists(select 1 from public.company_members where company_id=p_company_id and user_id=uid and employment_ended_at is null)then raise sqlstate'42501'using message='warehouse_recipient_not_registered';end if;
 update document_warehouse87_private.drafts set shared_version=d.current_version,shared_uid=uid,revision=revision+1,updated_at=clock_timestamp()where drafts.id=warehouseop.id;
 elsif p_operation='grant_subadmin'then
 uid:=(p_payload->>'user_id')::uuid;
 if not exists(select 1 from public.company_members where company_id=p_company_id and user_id=uid and role::text in('manager','viewer')and employment_ended_at is null)then raise sqlstate'42501';end if;
 out:=p_payload->'capabilities';if jsonb_typeof(out)is distinct from'object'or out-array['read','template_create','template_edit','template_trash','draft_create','draft_edit','draft_trash','share','stamp_use']<>'{}'::jsonb or exists(select 1 from jsonb_each(out)where jsonb_typeof(value)<>'boolean')then raise sqlstate'22023';end if;
 perform pg_advisory_xact_lock(hashtextextended('warehouse87-actor:'||p_company_id::text||uid::text,0));
 select revision into v from document_warehouse87_private.permissions where company_id=p_company_id and user_id=uid for update;
 if coalesce(v,0)<>p_expected_revision then raise sqlstate'40001';end if;
 insert into document_warehouse87_private.permissions(company_id,user_id,value,revision,updated_by)values(p_company_id,uid,out,p_expected_revision+1,auth.uid())on conflict(company_id,user_id)do update set value=excluded.value,revision=excluded.revision,updated_by=excluded.updated_by,updated_at=clock_timestamp();out:=jsonb_build_object('user_id',uid,'revision',p_expected_revision+1);
 elsif p_operation='grant_draft'then
 select *into d from document_warehouse87_private.drafts where drafts.id=warehouseop.id and company_id=p_company_id for update;
 if not found then raise sqlstate'42501';end if;if d.revision<>p_expected_revision then raise sqlstate'40001'using message='warehouse_revision_changed';end if;
 uid:=(p_payload->>'user_id')::uuid;
 if not exists(select 1 from public.company_members where company_id=p_company_id and user_id=uid and role::text in('owner','admin','manager','viewer')and employment_ended_at is null)or not exists(select 1 from document_warehouse87_private.drafts where drafts.id=warehouseop.id and company_id=p_company_id)then raise sqlstate'42501';end if;
 if jsonb_typeof(p_payload->'can_read')is distinct from'boolean'or jsonb_typeof(p_payload->'can_edit')is distinct from'boolean'then raise sqlstate'22023';end if;
 insert into document_warehouse87_private.draft_acl(draft_id,user_id,can_read,can_edit,updated_by)values(id,uid,(p_payload->>'can_read')::boolean,(p_payload->>'can_edit')::boolean,auth.uid())on conflict(draft_id,user_id)do update set can_read=excluded.can_read,can_edit=excluded.can_edit,updated_by=excluded.updated_by,updated_at=clock_timestamp();
 update document_warehouse87_private.drafts set revision=revision+1,updated_at=clock_timestamp()where drafts.id=warehouseop.id;out:=jsonb_build_object('id',id,'kind','permission','revision',d.revision+1);
 end if;
 insert into document_warehouse87_private.events(company_id,actor_id,session_id,operation,subject_id)values(p_company_id,auth.uid(),sid,p_operation,id);
 if kind in('template','draft')then out:=document_warehouse87_private.entry(p_company_id,kind,id);end if;
 out:=document_warehouse87_private.scope_reply(p_company_id,out);
 insert into document_warehouse87_private.operations values(p_company_id,auth.uid(),sid,p_operation_id,req,out,clock_timestamp());return out;
end; $function$

;
CREATE OR REPLACE FUNCTION private.save_trade_document_attachment(p_kind text, p_subject uuid, p_source_revision text, p_expected_version integer, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare source jsonb; saved private.trade_document_attachments; value jsonb; party text; field text; max_len int;
 total numeric; tax numeric; issued date; ordered date; blank_output boolean;
begin
 -- Only the explicit paper edit schema opts into blanks. All access/source/financial guards below remain.
 blank_output:=coalesce(p_payload#>>'{form_fields,schema}'='4',false);
 perform private.begin_trade_document_write61();
 -- Serializes first saves too; row locks alone cannot lock a missing appendix.
 perform pg_advisory_xact_lock(hashtextextended('trade-appendix:'||p_kind||':'||p_subject::text,0));
 source:=private.trade_document_source(p_kind,p_subject,p_source_revision);
 if source->>'source_blocked'='true' then raise exception '元帳票の計算条件を確認してください。未確定額で別添を保存できません。' using errcode='55000'; end if;
 if source->>'can_manage'<>'true' then raise exception '管理者のみ保存できます。' using errcode='42501'; end if;
 select * into saved from private.trade_document_attachments where subject_kind=p_kind and subject_id=p_subject for update;
 if p_expected_version is null or p_expected_version<>coalesce(saved.version,0) then
  raise exception '別添書類が更新されています。開き直してください。' using errcode='40001'; end if;
 if saved.subject_id is not null and (source->>'source_locked'='true' or saved.company_id<>(source->>'company_id')::uuid) then
  raise exception '確定済みの別添は変更できません。' using errcode='55000'; end if;
 if jsonb_typeof(p_payload) is distinct from 'object' or octet_length(p_payload::text)>16384 then
  raise exception '入力内容が長すぎます。' using errcode='22023'; end if;
 if p_payload->>'version' is distinct from '1' or p_payload->>'kind' is distinct from source->'defaults'->>'kind'
 or p_payload->>'month' is distinct from source->>'month' then
  raise exception '書類の種類・対象月が一致しません。' using errcode='22023'; end if;
 foreach party in array array['issuer','counterparty'] loop
  foreach field in array (case when p_kind='invoice' and party='counterparty' then array['name'] else array['name','address','corporate_number','representative_name'] end) loop
   if field<>'name' and (p_payload->party->field is null or jsonb_typeof(p_payload->party->field)='null') then
    p_payload:=jsonb_set(p_payload,array[party,field],'""'::jsonb,true);
   end if;
   max_len:=case field when 'name' then 120 when 'address' then 240 when 'corporate_number' then 13 else 80 end;
   if jsonb_typeof(p_payload->party->field) is distinct from 'string' or
    (field='name' and length(btrim(p_payload->party->>field))=0) or length(p_payload->party->>field)>max_len then
    raise exception '会社情報の未入力・文字数を確認してください。' using errcode='22023'; end if;
  end loop;
  if not(p_kind='invoice' and party='counterparty') and coalesce(p_payload->party->>'corporate_number','')<>'' and p_payload->party->>'corporate_number' !~ '^[0-9]{13}$' then
   raise exception '法人番号は13桁で入力してください。' using errcode='22023'; end if;
 end loop;
 -- Seal ownership and style are server-owned. The registered issuer cannot be renamed here.
 if p_payload->'issuer'->>'name' is distinct from source->'defaults'->'issuer'->>'name' then
  raise exception '自社名は会社登録内容を使用してください。' using errcode='22023'; end if;
 if not(blank_output and p_payload->>'issue_date'='') and (p_payload->>'issue_date' !~ '^\d{4}-\d{2}-\d{2}$' or p_payload->>'issue_date' is null) then
  raise exception '発行日を入力してください。' using errcode='22023'; end if;
 issued:=nullif(p_payload->>'issue_date','')::date;
 foreach field in array array['intro_text','acceptance_text'] loop
  if p_payload ? field and (jsonb_typeof(p_payload->field)<>'string' or length(p_payload->>field)>400) then
   raise exception '文面は400文字以内にしてください。' using errcode='22023'; end if;
 end loop;
 if p_kind='invoice' then
  if jsonb_typeof(p_payload->'acceptance_text') is distinct from 'string' or (not blank_output and length(btrim(p_payload->>'acceptance_text'))=0) then
   raise exception '承諾文を確認してください。' using errcode='22023'; end if;
  if not(blank_output and p_payload->>'order_date'='') and (p_payload->>'order_date' !~ '^\d{4}-\d{2}-\d{2}$' or p_payload->>'order_date' is null) then
   raise exception '受領注文書日を入力してください。' using errcode='22023'; end if;
  ordered:=nullif(p_payload->>'order_date','')::date;
  if ordered>issued then raise exception '承諾日は注文書日以降にしてください。' using errcode='22023'; end if;
 else
  foreach field in array array['work_name','work_address','period_start','period_end','payment_conditions'] loop
   if jsonb_typeof(p_payload->field) is distinct from 'string' or (not blank_output and length(btrim(p_payload->>field))=0)
    or length(p_payload->>field)>(case when field='payment_conditions' then 400 else 240 end) then
    raise exception '工事・工期・支払条件を確認してください。' using errcode='22023'; end if;
  end loop;
  foreach field in array array['period_start','period_end'] loop
   if not(blank_output and p_payload->>field='') then
    if p_payload->>field !~ '^\d{4}-\d{2}-\d{2}$' or
      to_char((p_payload->>field)::date,'YYYY-MM')<>source->>'month' then
     raise exception '工期の開始・終了：対象月の実在する日付（YYYY-MM-DD）を入力してください。' using errcode='22023'; end if;
   end if;
  end loop;
  if nullif(p_payload->>'period_start','')::date>nullif(p_payload->>'period_end','')::date then
   raise exception '工期：完成日を着手日以降にしてください。' using errcode='22023'; end if;
  if jsonb_typeof(p_payload->'total_amount_yen') is distinct from 'number' or jsonb_typeof(p_payload->'tax_amount_yen') is distinct from 'number' then
   raise exception '請負代金・消費税額を数字で入力してください。' using errcode='22023'; end if;
  total:=(p_payload->>'total_amount_yen')::numeric; tax:=(p_payload->>'tax_amount_yen')::numeric;
  if total is null or tax is null or total<0 or tax<0 or tax>total or total<>trunc(total) or tax<>trunc(tax)
   or total>2147483647 or (source->'defaults'->>'tax_amount_yen' is not null and tax is distinct from (source->'defaults'->>'tax_amount_yen')::numeric) or total is distinct from (source->'defaults'->>'total_amount_yen')::numeric then
   raise exception '当月の請負代金と消費税額を確認してください。' using errcode='22023'; end if;
 end if;
 if jsonb_typeof(p_payload->'notes') is distinct from 'string' or length(p_payload->>'notes')>1600 then
  raise exception '特記事項と発行会社の連絡先は1600文字以内にしてください。' using errcode='22023'; end if;
 if coalesce(saved.version,0)>=100 then raise exception '別添の保存上限です。管理者に確認してください。' using errcode='54000'; end if;
 IF (p_payload->'issuer') ? 'document_contacts' AND company_document_contacts76_private.normalize(p_payload#>'{issuer,document_contacts}') IS DISTINCT FROM coalesce(source#>'{defaults,issuer,document_contacts}','[]'::jsonb) THEN RAISE SQLSTATE '40001' USING MESSAGE='company_contacts_changed_reload'; END IF;
 value:=(p_payload-'company_seal_snapshot'-'company_seal_enabled')||jsonb_build_object(
  'company_seal_snapshot',source->'defaults'->'company_seal_snapshot',
  'company_seal_enabled',source->'defaults'->'company_seal_enabled');
 perform private.trade_document_write_guard61((source->>'company_id')::uuid,p_kind,p_subject,'attachment');
 if saved.subject_id is not null then
  insert into private.trade_document_attachment_history values(saved.subject_kind,saved.subject_id,saved.version,saved.company_id,saved.source_revision,saved.source_fingerprint,saved.month,saved.payload,saved.updated_by,saved.updated_at);
 end if;
 insert into private.trade_document_attachments(subject_kind,subject_id,company_id,source_revision,source_fingerprint,month,version,payload,created_by,updated_by)
 values(p_kind,p_subject,(source->>'company_id')::uuid,source->>'source_revision',source->>'source_fingerprint',((source->>'month')||'-01')::date,
  coalesce(saved.version,0)+1,value,auth.uid(),auth.uid())
 on conflict(subject_kind,subject_id) do update set payload=excluded.payload,version=excluded.version,source_revision=excluded.source_revision,source_fingerprint=excluded.source_fingerprint,month=excluded.month,updated_by=excluded.updated_by,updated_at=now()
 returning * into saved;
 return jsonb_build_object('version',saved.version,'payload',saved.payload);
end $function$

;

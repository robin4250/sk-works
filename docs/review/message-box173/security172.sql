\set ON_ERROR_STOP on
create function public.check172(ok bool,label text)returns void language plpgsql as $$begin if ok is not true then raise exception 'FAILED: %',label;end if;raise notice 'PASS: %',label;end$$;
create function public.denied172(q text,label text)returns void language plpgsql as $$begin begin execute q;exception when insufficient_privilege or invalid_parameter_value or check_violation or serialization_failure then raise notice 'PASS: %',label;return;end;raise exception 'FAILED: %',label;end$$;
insert into public.companies values('10000000-0000-4000-8000-000000000001','A'),('10000000-0000-4000-8000-000000000002','B');
insert into public.company_members values
('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','owner',null),
('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000002','manager',null),
('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000003','manager',null),
('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000004','employee',null),
('10000000-0000-4000-8000-000000000002','20000000-0000-4000-8000-000000000005','owner',null);
insert into private.support_sub_ids142(id,company_id,auth_user_id,display_name,company_state) values
('30000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','40000000-0000-4000-8000-000000000001','First','enabled'),
('30000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000001','40000000-0000-4000-8000-000000000002','Second','enabled'),
('30000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000002','40000000-0000-4000-8000-000000000003','Other company','enabled');
select set_config('test.actor','20000000-0000-4000-8000-000000000001',false);
select public.check172((public.message_box_workspace172('10000000-0000-4000-8000-000000000001')->'boxes')::jsonb @> '[{"sub_id":"30000000-0000-4000-8000-000000000001"}]','owner sees own company boxes');
select public.message_box_configure172('30000000-0000-4000-8000-000000000001','read','[{"user_id":"20000000-0000-4000-8000-000000000002","access":"edit"}]',0);
select public.denied172($q$select public.message_box_configure172('30000000-0000-4000-8000-000000000001','edit','[]',0)$q$,'stale permission revision rejected');
select public.denied172($q$select public.message_box_configure172('30000000-0000-4000-8000-000000000001','read','[{"user_id":"20000000-0000-4000-8000-000000000005","access":"edit"}]',1)$q$,'foreign company delegate rejected');
select public.denied172($q$select public.message_box_configure172('30000000-0000-4000-8000-000000000001','read','[{"user_id":"20000000-0000-4000-8000-000000000004","access":"edit"}]',1)$q$,'ordinary employee delegate rejected');
create temporary table created172 as select public.message_box_save172('30000000-0000-4000-8000-000000000001',null,'Shared payroll notes','Find this body',2,null) v;
create temporary table file172 as select public.message_box_prepare_file172('30000000-0000-4000-8000-000000000001',(v->'message'->>'id')::uuid,'report.pdf','application/pdf',12) v from created172;
select public.denied172(format('select public.message_box_finish_file172(%L,%L)','30000000-0000-4000-8000-000000000001',(select v->'file'->>'id'from file172)),'missing upload cannot publish file');
insert into storage.objects(bucket_id,name,metadata)select 'support-message-box',v->'file'->>'storage_path','{"size":12,"mimetype":"application/pdf"}'from file172;
select public.message_box_finish_file172('30000000-0000-4000-8000-000000000001',(v->'file'->>'id')::uuid)from file172;
select public.check172((public.message_box_list172('30000000-0000-4000-8000-000000000001','report.pdf',0)->>'total')::int=1,'search attachment name');
select public.check172((public.message_box_list172('30000000-0000-4000-8000-000000000001','find this',0)->>'total')::int=1,'search body case insensitive');
select public.denied172($q$select public.message_box_prepare_file172('30000000-0000-4000-8000-000000000001',(select(v->'message'->>'id')::uuid from created172),'../../bad.html','text/html',20)$q$,'unsafe filename and executable MIME rejected');
select public.denied172($q$select public.message_box_prepare_file172('30000000-0000-4000-8000-000000000001',(select(v->'message'->>'id')::uuid from created172),'large.pdf','application/pdf',20971521)$q$,'oversize file rejected');
-- Simulate a pre-existing broad storage policy: restrictive box policy must still win.
create policy fixture_broad_storage172 on storage.objects for all to authenticated using(true)with check(true);
select set_config('test.actor','20000000-0000-4000-8000-000000000003',false);
set role authenticated;
select public.check172((select count(*)=0 from storage.objects where bucket_id='support-message-box'),'storage RLS denies an unselected manager despite broad policies');
reset role;
select set_config('test.actor','40000000-0000-4000-8000-000000000001',false);
select public.check172((public.message_box_list172('30000000-0000-4000-8000-000000000001')->>'total')::int=1,'approved read-only sub can read own messages');
select public.check172(public.message_box_file_access172((select v->'file'->>'storage_path'from file172),false),'read-only sub can download ready file');
select public.check172(not public.message_box_file_access172((select v->'file'->>'storage_path'from file172),true),'read-only sub cannot upload');
select public.denied172($q$select public.message_box_save172('30000000-0000-4000-8000-000000000001',null,'bad','write',1,null)$q$,'read-only sub cannot create');
select public.denied172($q$select public.message_box_list172('30000000-0000-4000-8000-000000000002')$q$,'other sub box rejected');
select public.denied172($q$select public.message_box_list172('30000000-0000-4000-8000-000000000003')$q$,'other company box rejected');
select public.denied172($q$select public.message_box_configure172('30000000-0000-4000-8000-000000000001','edit','[]',1)$q$,'sub cannot change own permissions');
update private.support_sub_ids142 set company_state='paused'where id='30000000-0000-4000-8000-000000000001';
select public.check172(not public.message_box_file_access172((select v->'file'->>'storage_path'from file172),false),'paused link cannot download');
update private.support_sub_ids142 set company_state='enabled'where id='30000000-0000-4000-8000-000000000001';
select set_config('test.approved','false',false);
select public.denied172($q$select public.message_box_list172('30000000-0000-4000-8000-000000000001')$q$,'pending approval sub cannot read');
select set_config('test.approved','true',false);
select set_config('test.verified','false',false);
select public.check172(not public.message_box_file_access172((select v->'file'->>'storage_path'from file172),false),'expired secondary cannot download');
select set_config('test.verified','true',false);
select set_config('test.actor','20000000-0000-4000-8000-000000000002',false);
select public.check172((public.message_box_list172('30000000-0000-4000-8000-000000000001')->>'can_edit')::bool,'selected manager edit access');
select public.message_box_save172('30000000-0000-4000-8000-000000000001',(v->'message'->>'id')::uuid,'Manager edit','New body',0,0)from created172;
select public.denied172($q$select public.message_box_save172('30000000-0000-4000-8000-000000000001',(select(v->'message'->>'id')::uuid from created172),'Conflict','Conflict',0,0)$q$,'concurrent edits rejected');
select set_config('test.actor','20000000-0000-4000-8000-000000000003',false);
select public.denied172($q$select public.message_box_list172('30000000-0000-4000-8000-000000000001')$q$,'unselected manager rejected');
select set_config('test.actor','20000000-0000-4000-8000-000000000002',false);
update public.company_members set employment_ended_at=now()where user_id=auth.uid();
select public.denied172($q$select public.message_box_list172('30000000-0000-4000-8000-000000000001')$q$,'departed manager rejected');
select set_config('test.actor','20000000-0000-4000-8000-000000000001',false);
select public.message_box_trash172('30000000-0000-4000-8000-000000000001',(v->'message'->>'id')::uuid,1)from created172;
select public.check172(not public.message_box_file_access172((select v->'file'->>'storage_path'from file172),false),'trashed message hides attachments');
select public.check172(not has_table_privilege('authenticated','private.support_messages172','select'),'client cannot directly read private table');
select public.check172(not has_function_privilege('anon','public.message_box_list172(uuid,text,integer)','execute'),'anonymous RPC rejected');
select public.check172(not has_table_privilege('authenticated','storage.objects','update'),'no storage upsert');
select public.check172((select not public from storage.buckets where id='support-message-box'),'private storage bucket');

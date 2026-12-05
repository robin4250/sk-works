-- Run in the same disposable connection after security168.sql.
create table document_warehouse87_private.drafts(id uuid,company_id uuid,creator_id uuid);
create table document_warehouse87_private.draft_acl(draft_id uuid,user_id uuid,can_read bool,can_edit bool);
CREATE OR REPLACE FUNCTION document_warehouse87_private.draft_access(cid uuid, did uuid, editing boolean DEFAULT false)
 RETURNS boolean
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from document_warehouse87_private.drafts d where d.id=did and d.company_id=cid and document_warehouse87_private.operator(cid)
 and(d.creator_id=auth.uid()or exists(select 1 from document_warehouse87_private.draft_acl a where a.draft_id=d.id and a.user_id=auth.uid()and case when editing then a.can_edit else a.can_read end))
 and(not editing or(document_warehouse87_private.caps(cid)->>'draft_edit')::boolean))
$function$
;
select public.actor168('10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001');
select set_config('fixture.verified','true',false);
insert into issued168 select 'extras',(public.issue_support_sub170('30000000-0000-0000-0000-000000000001','SyntheticReaderWithAddons','{"trade_documents":"read","employee_resources":"read"}','{"expense_claims":"read","document_warehouse":"read"}')->>'sub_id')::uuid;
select public.assert168((select count(*)=1 from private.support_read_addons170),'add-on request is saved atomically');
select public.assert168((select requested_role='viewer'from private.support_sub_ids142 where id=(select sub_id from issued168 where kind='extras')),'read-only add-ons do not promote the viewer');
select public.assert168((public.issued_support_workspace170('30000000-0000-0000-0000-000000000001')->'card_keys')?'expense_claims','new issuer catalog includes expense reading');
select public.assert168(not((public.issued_support_workspace168('30000000-0000-0000-0000-000000000001')->'card_keys')?'expense_claims'),'old issuer catalog remains unchanged');
select public.claim168((select sub_id from issued168 where kind='extras'));
select public.actor168((select auth_user_id from private.support_sub_ids142 where id=(select sub_id from issued168 where kind='extras')),(select ss.id from auth.sessions ss join private.support_sub_ids142 s on s.auth_user_id=ss.user_id where s.id=(select sub_id from issued168 where kind='extras')));
select public.assert168(not private.support_extra_read170('30000000-0000-0000-0000-000000000001','expense_claims'),'pending approval never exposes expenses');
do $$begin begin perform public.support_expense_workspace170('30000000-0000-0000-0000-000000000001','2026-12-01');raise exception 'pending read accepted';exception when insufficient_privilege then raise notice 'PASS: pending workspace rejected';end;end$$;
select public.actor168('10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001');
select private.approve_issued_support147((select sub_id from issued168 where kind='extras'));
select public.actor168((select auth_user_id from private.support_sub_ids142 where id=(select sub_id from issued168 where kind='extras')),(select ss.id from auth.sessions ss join private.support_sub_ids142 s on s.auth_user_id=ss.user_id where s.id=(select sub_id from issued168 where kind='extras')));
select public.assert168(private.support_extra_read170('30000000-0000-0000-0000-000000000001','expense_claims'),'approved bound support can read company expenses');
select public.assert168(private.support_extra_read170('30000000-0000-0000-0000-000000000001','document_warehouse'),'approved bound support can read warehouse');
select public.assert168(not private.support_extra_read170('30000000-0000-0000-0000-000000000002','expense_claims'),'another company is denied');
select public.assert168(not private.support_extra_read170('30000000-0000-0000-0000-000000000001','unknown'),'unknown add-on is denied');
select public.assert168((private.expense_review_access('30000000-0000-0000-0000-000000000001')->>'can_review')='false','expense reader is not an approver');
insert into private.expense_approval_settings values('30000000-0000-0000-0000-000000000001',array[auth.uid()],1);
select public.assert168((private.expense_review_access('30000000-0000-0000-0000-000000000001')->>'can_review')='false','accidental approver assignment cannot promote read-only access');
select public.assert168((private.expense_review_access('30000000-0000-0000-0000-000000000001')->>'can_configure')='false','expense reader cannot configure approval');
insert into private.expense_claims(id,company_id,incurred_on,submitted_at,created_by)values
 ('50000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','2026-12-02',now(),'10000000-0000-0000-0000-000000000001'),
 ('50000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000002','2026-12-02',now(),'10000000-0000-0000-0000-000000000004'),
 ('50000000-0000-0000-0000-000000000003','30000000-0000-0000-0000-000000000001','2026-11-02',now(),'10000000-0000-0000-0000-000000000001');
select public.assert168(jsonb_array_length(public.support_expense_workspace170('30000000-0000-0000-0000-000000000001','2026-12-01')->'claims')=1,'expense workspace filters company and month');
select public.assert168(public.support_expense_workspace170('30000000-0000-0000-0000-000000000001','2026-12-01')->>'can_settle'='false','read workspace has no settlement capability');
do $$begin begin perform public.support_expense_workspace170('30000000-0000-0000-0000-000000000002','2026-12-01');raise exception 'cross company read accepted';exception when insufficient_privilege then raise notice 'PASS: cross-company expense RPC rejected';end;end$$;
insert into private.expense_receipts(object_path,company_id,claim_id,created_by,attached)values
 ('synthetic-one','30000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001',true),
 ('synthetic-two','30000000-0000-0000-0000-000000000002','50000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000004',true),
 ('synthetic-unattached','30000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001',false);
select public.assert168(private.expense_receipt_access('synthetic-one',false),'attached receipt is readable');
select public.assert168(private.expense_receipt_access('synthetic-one.thumb.jpg',false),'attached receipt thumbnail is readable');
select public.assert168(not private.expense_receipt_access('synthetic-one',true),'receipt write is rejected');
select public.assert168(not private.expense_receipt_access('synthetic-two',false),'another company receipt is rejected');
select public.assert168(not private.expense_receipt_access('synthetic-unattached',false),'unattached receipt is rejected');
select public.assert168((document_warehouse87_private.caps('30000000-0000-0000-0000-000000000001')->>'read')='true','warehouse receives reading');
select public.assert168(not exists(select 1 from jsonb_each_text(document_warehouse87_private.caps('30000000-0000-0000-0000-000000000001'))where key<>'read'and value='true'),'warehouse receives no create, edit, share, stamp or permission management');
insert into document_warehouse87_private.permissions values('30000000-0000-0000-0000-000000000001',auth.uid(),'{"template_edit":true,"draft_edit":true,"share":true}');
select public.assert168(not exists(select 1 from jsonb_each_text(document_warehouse87_private.caps('30000000-0000-0000-0000-000000000001'))where key<>'read'and value='true'),'unrelated warehouse permission cannot expand a read-only support ID');
insert into document_warehouse87_private.drafts values('60000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001');
select public.assert168(not document_warehouse87_private.draft_access('30000000-0000-0000-0000-000000000001','60000000-0000-0000-0000-000000000001'),'private warehouse draft is not automatically visible');
insert into document_warehouse87_private.draft_acl values('60000000-0000-0000-0000-000000000001',auth.uid(),true,false);
select public.assert168(document_warehouse87_private.draft_access('30000000-0000-0000-0000-000000000001','60000000-0000-0000-0000-000000000001'),'explicitly permitted draft is readable');
select public.assert168(not document_warehouse87_private.draft_access('30000000-0000-0000-0000-000000000001','60000000-0000-0000-0000-000000000001',true),'explicit read grant cannot edit a draft');
select set_config('fixture.verified','false',false);
select public.assert168(not private.support_extra_read170('30000000-0000-0000-0000-000000000001','expense_claims'),'missing main secondary proof denies reading');
select set_config('fixture.verified','true',false);
update private.support_sub_ids142 set company_state='paused'where id=(select sub_id from issued168 where kind='extras');
select public.assert168(not private.support_extra_read170('30000000-0000-0000-0000-000000000001','expense_claims'),'paused connection denies expense reading');
select public.assert168(not private.expense_receipt_access('synthetic-one',false),'paused connection denies receipt reading');
update private.support_sub_ids142 set company_state='enabled'where id=(select sub_id from issued168 where kind='extras');
update private.support_main_sub_links142 set link_state='detached'where sub_id=(select sub_id from issued168 where kind='extras');
select public.assert168(not private.support_extra_read170('30000000-0000-0000-0000-000000000001','document_warehouse'),'detached link denies warehouse reading');
select public.actor168('10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001');
do $$begin begin perform public.issue_support_sub170('30000000-0000-0000-0000-000000000001','Invalid','{"trade_documents":"read"}','{"expense_claims":"edit"}');raise exception 'expense edit accepted';exception when invalid_parameter_value then raise notice 'PASS: editing add-on rejected';end;end$$;
do $$begin begin perform public.issue_support_sub170('30000000-0000-0000-0000-000000000001','Invalid','{"trade_documents":"read"}','{"other":"read"}');raise exception 'unknown addon accepted';exception when invalid_parameter_value then raise notice 'PASS: unknown add-on rejected';end;end$$;
select public.assert168((select count(*)=1 from private.support_read_addons170),'failed add-on requests leave no partial requests');
select public.assert168(not has_function_privilege('anon','public.support_expense_workspace170(uuid,date)','execute'),'anonymous cannot execute expense reader');
select public.assert168(not has_table_privilege('authenticated','private.support_read_addons170','select,insert,update,delete'),'clients cannot modify add-on approval data directly');

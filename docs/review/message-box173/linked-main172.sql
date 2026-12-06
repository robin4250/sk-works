\set ON_ERROR_STOP on
-- Primary recipient accounts see only the box explicitly linked to them.
select set_config('test.actor','20000000-0000-4000-8000-000000000001',false);
insert into private.support_main_identities142 values('50000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000005','registered');
insert into private.support_main_sub_links142 values('30000000-0000-4000-8000-000000000001','50000000-0000-4000-8000-000000000001','approved');
select set_config('test.actor','20000000-0000-4000-8000-000000000005',false);
select public.check172((public.message_box_directory172('10000000-0000-4000-8000-000000000002')->'boxes')@>'[{"sub_id":"30000000-0000-4000-8000-000000000001"}]','recipient main directory includes linked box');
select public.check172(not((public.message_box_directory172('10000000-0000-4000-8000-000000000002')->'boxes')@>'[{"sub_id":"30000000-0000-4000-8000-000000000002"}]'),'recipient main does not see sibling sub box');
select public.denied172($q$select public.message_box_configure172('30000000-0000-4000-8000-000000000001','edit','[]',1)$q$,'recipient main cannot self-promote');
update private.support_main_sub_links142 set link_state='detached';
select public.check172(not((public.message_box_directory172('10000000-0000-4000-8000-000000000002')->'boxes')@>'[{"sub_id":"30000000-0000-4000-8000-000000000001"}]'),'detached recipient main loses box');

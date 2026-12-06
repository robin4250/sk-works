select set_config('test.actor','40000000-0000-4000-8000-000000000003',false);
select public.check172(private.message_box_access172('30000000-0000-4000-8000-000000000003',true),'approved full support includes only its own box');
select public.check172(not private.message_box_access172('30000000-0000-4000-8000-000000000001',false),'full support cannot read another sub box');
select public.message_box_save172('30000000-0000-4000-8000-000000000003',null,'Full support entry','Test',1,null);
select public.check172((select sub_access='edit'from private.support_message_boxes172 where sub_id='30000000-0000-4000-8000-000000000003'),'saving keeps approved full access');
select set_config('test.actor','20000000-0000-4000-8000-000000000005',false);
select public.message_box_configure172('30000000-0000-4000-8000-000000000003','none','[]',0);
select set_config('test.actor','40000000-0000-4000-8000-000000000003',false);
select public.check172(not private.message_box_access172('30000000-0000-4000-8000-000000000003',false),'explicit no-sharing overrides full-support default');

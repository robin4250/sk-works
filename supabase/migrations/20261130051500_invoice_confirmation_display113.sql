-- Existing authorized invoice-display read; no approval or audit record changes.
CREATE OR REPLACE FUNCTION invoice_stamp_display96_private.read(i uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c uuid;role_value text;access_value text;enabled_value boolean;names jsonb;def record;
begin
 select company_id into c from public.invoices where id=i;
 if c is null then raise sqlstate'42501';end if;
 access_value:=private.require_invoice_card61(c,false);role_value:=private.invoice_card_role61(c);
 perform 1 from public.invoice_approval_status_rows_v2(i);
 select coalesce((select enabled from invoice_stamp_display96_private.rollout where company_id=c),false)into enabled_value;
 select surname,revision into def from invoice_stamp_display96_private.defaults where company_id=c and actor_id=auth.uid()order by revision desc limit 1;
 select coalesce(jsonb_agg(jsonb_build_object('user_id',a.approver_user_id,'approved_at',a.approved_at,
 'legacy_display_surname',case when a.status='approved'and not invoice_stamp_display96_private.has_explicit(i,a.approver_user_id,a.approved_at)then coalesce(e.surname,(select min(dn.surname) from attendance_display_names78_private.names dn join public.workers cw on cw.id=dn.worker_id and cw.company_id=dn.company_id where dn.company_id=c and cw.user_id=a.approver_user_id and cw.status='active' having count(distinct dn.surname)=1)) else null end,
 'revision',coalesce(e.revision,0),'can_set_legacy_display_surname',enabled_value and access_value='edit'and a.approver_user_id=auth.uid()and a.status='approved'and a.approved_at is not null and not invoice_stamp_display96_private.has_explicit(i,a.approver_user_id,a.approved_at))order by a.position),'[]'::jsonb)
 into names from public.invoice_approvals a left join lateral(select surname,revision from invoice_stamp_display96_private.events e where e.company_id=c and e.invoice_id=i and e.approver_user_id=a.approver_user_id and e.approved_at=a.approved_at order by revision desc limit 1)e on true
 where a.invoice_id=i and a.company_id=c;
 return jsonb_build_object('contract_version',1,'company_id',c,'invoice_id',i,'actor_id',auth.uid(),'session_id',private.try_uuid(auth.jwt()->>'session_id'),'enabled',enabled_value,'default_surname',def.surname,'default_revision',coalesce(def.revision,0),'rows',names);
end$function$;

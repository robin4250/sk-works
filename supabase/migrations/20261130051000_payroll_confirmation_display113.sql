-- Display-only surname from explicitly configured company name parts.
-- No confirmation timestamp, payroll value, stored name, or permission changes.
CREATE OR REPLACE FUNCTION private.payroll_live_document_metadata(p_statement_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select jsonb_build_object(
 'company_seal_snapshot',case when ps.workflow_state='draft' then jsonb_build_object('version',1,'style',c.company_seal_style,'name',c.name,'company_id',c.id) else ps.detail->'company_seal_snapshot' end,
 'company_seal_enabled',c.company_seal_enabled,
 'calculation_warnings',case when ps.workflow_state='draft' and ps.automatic_calculation then to_jsonb(private.payroll_condition_warnings(ps.company_id,ps.worker_id,ps.period_start,ps.period_end)) else '[]'::jsonb end,
 'pay_type',case
 when coalesce(nullif(ps.detail->>'pay_type',''),nullif(ps.detail->>'給与形態',''),nullif(ps.detail->>'給与方式','')) in ('monthly','月給') then 'monthly'
 when coalesce(nullif(ps.detail->>'pay_type',''),nullif(ps.detail->>'給与形態',''),nullif(ps.detail->>'給与方式','')) in ('hourly','時給') then 'hourly'
 when coalesce(nullif(ps.detail->>'pay_type',''),nullif(ps.detail->>'給与形態',''),nullif(ps.detail->>'給与方式','')) in ('daily','日給') then 'daily'
 else coalesce(pay_settings.pay_type,'daily') end,
 'rate_formula',coalesce(nullif(ps.detail->'rate_formula','null'::jsonb),pay_settings.rate_formula,'{}'::jsonb),
 'hourly_rate_yen',coalesce(nullif(ps.detail->'hourly_rate_yen','null'::jsonb),to_jsonb(pay_settings.hourly_rate_yen),'0'::jsonb),
 '社員番号',coalesce(nullif(ps.detail->>'社員番号',''),w.employee_number,''),
 '所属',coalesce(nullif(ps.detail->>'所属',''),w.department,''),
 '職種',coalesce(nullif(ps.detail->>'職種',''),w.role,''),
 '入社日',coalesce(nullif(ps.detail->>'入社日',''),w.hire_date::text,''),
 'payment_date',private.payroll_payment_date(ps.period_end,ps.company_id,case when ps.workflow_state='draft' then '{}'::jsonb else ps.detail end),
 '支払日',c.payroll_payment_day,
 'payroll_confirmations',coalesce((select jsonb_agg(jsonb_build_object('user_id',pc.user_id,'name',coalesce((select min(dn.surname) from attendance_display_names78_private.names dn join public.workers cw on cw.id=dn.worker_id and cw.company_id=dn.company_id where dn.company_id=ps.company_id and cw.user_id=pc.user_id and cw.status='active' having count(distinct dn.surname)=1),nullif(up.display_name,''),'SKOユーザー'),'position',pc.position,
 'confirmed_at',case when rv.confirmed_revision=ps.revision then rv.confirmed_at end) order by pc.position)
 from public.payroll_confirmers pc left join public.user_profiles up on up.user_id=pc.user_id left join public.payroll_statement_reviews rv on rv.statement_id=ps.id and rv.reviewer_id=pc.user_id
 where pc.company_id=ps.company_id),'[]'::jsonb))
 from public.payroll_statements ps join public.workers w on w.id=ps.worker_id and w.company_id=ps.company_id join public.companies c on c.id=ps.company_id left join public.worker_payroll_settings pay_settings on pay_settings.worker_id=ps.worker_id and pay_settings.company_id=ps.company_id where ps.id=p_statement_id and vertical_certificate75_private.salary_visible(ps.company_id,ps.worker_id,ps.period_start,ps.id,ps.workflow_state,ps.finalized_at,ps.issued_at)
$function$;

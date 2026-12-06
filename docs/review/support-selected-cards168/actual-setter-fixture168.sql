alter table public.member_feature_permissions
 add column can_manage_people boolean default false,
 add column can_view_invoices boolean default false,
 add column can_manage_invoices boolean default false,
 add column can_view_admin_site_data boolean default false,
 add column can_manage_admin_site_data boolean default false,
 add column can_manage_payroll boolean default false,
 add column can_manage_partner_chat boolean default false,
 add column can_manage_vehicles boolean default false,
 add column can_manage_routes boolean default false,
 add column can_view_payroll_adjustments boolean default false,
 add column can_manage_payroll_adjustments boolean default false;
create table public.payroll_adjustment_audit_log(company_id uuid,action text,target_kind text,target_id uuid,actor_user_id uuid,details jsonb);
create or replace function public.set_member_feature_permissions(uid uuid,requested_role text,permissions jsonb)returns void language plpgsql as $$begin perform private.lock_member_card_grants(uid);perform private.set_member_feature_permissions_before_card_lock(uid,requested_role,permissions);end$$;
create or replace function public.set_payroll_adjustment_permissions(uid uuid,can_read bool,can_edit bool)returns void language plpgsql as $$begin perform private.lock_member_card_grants(uid);perform private.set_payroll_adjustment_permissions_before_card_lock(uid,can_read,can_edit);end$$;

create function private.secondary_ticket_valid165(actor uuid,sid uuid)returns bool language sql as $$select actor=auth.uid()and sid=current_setting('fixture.sid')::uuid and private.current_auth_session_active138()and coalesce(current_setting('fixture.verified',true),'false')='true'$$;

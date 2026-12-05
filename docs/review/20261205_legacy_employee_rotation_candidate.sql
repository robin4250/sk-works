-- REVIEW ONLY: not an automatic migration; do not run against production.
-- Owner/admin initial-password rotation compatibility for exact pending invitation.
-- Keep global account access and placeholder proof unchanged.
-- Requires isolated DB/JWT/concurrency/GoTrue tests and review before deployment.
-- Existing function definition captured from production catalog; refuse drift.
BEGIN;
DO $guard$
BEGIN
 IF pg_get_functiondef('private.initial_password_rotation_eligible(uuid,uuid)'::regprocedure)
    IS DISTINCT FROM $original$CREATE OR REPLACE FUNCTION private.initial_password_rotation_eligible(p_invitation_id uuid, p_actor_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from public.employee_registration_invites i
 join public.workers w on w.id=i.worker_id and w.company_id=i.company_id and w.user_id=i.auth_user_id
 join auth.users u on u.id=i.auth_user_id
 join private.initial_password_rotation_state s on s.invitation_id=i.id and s.auth_user_id=i.auth_user_id
 join public.company_members m on m.company_id=i.company_id and m.user_id=p_actor_id
 join auth.users a on a.id=m.user_id
 where exists(select 1 from private.initial_password_rotation_configuration c where c.enabled and (c.rollout_company_ids is null or i.company_id=any(c.rollout_company_ids)))
 and i.id=p_invitation_id and i.status='invited' and i.password_changed_at is null and i.identity_verified_at is null and i.submitted_at is null and i.approved_at is null and i.employment_ended_at is null
 and w.status='active' and m.role::text in ('owner','admin') and m.employment_ended_at is null
 and public.account_server_access_allowed(p_actor_id) and public.account_server_access_allowed(i.auth_user_id)
 and a.deleted_at is null and (a.banned_until is null or a.banned_until<=now())
 and u.deleted_at is null and (u.banned_until is null or u.banned_until<=now())
 and right(regexp_replace(w.phone,'[^0-9]','','g'),10)=right(regexp_replace(i.phone_e164,'[^0-9]','','g'),10)
 and right(regexp_replace(u.phone,'[^0-9]','','g'),10)=right(regexp_replace(i.phone_e164,'[^0-9]','','g'),10)
 and u.raw_app_meta_data->>'sko_registration_type'='employee_invite'
 and not s.blocked_by_unclassified_auth_change
 and not exists(select 1 from public.employee_registration_invites other where other.auth_user_id=u.id and other.id<>i.id and other.employment_ended_at is null)
 and not exists(select 1 from public.company_members other where other.user_id=u.id and other.employment_ended_at is null)
 );
$function$
$original$ THEN
   RAISE EXCEPTION 'unexpected initial password rotation eligibility definition';
 END IF;
END
$guard$;
CREATE OR REPLACE FUNCTION private.initial_password_rotation_eligible(p_invitation_id uuid, p_actor_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from public.employee_registration_invites i
 join public.workers w on w.id=i.worker_id and w.company_id=i.company_id and w.user_id=i.auth_user_id
 join auth.users u on u.id=i.auth_user_id
 join private.initial_password_rotation_state s on s.invitation_id=i.id and s.auth_user_id=i.auth_user_id
 join public.company_members m on m.company_id=i.company_id and m.user_id=p_actor_id
 join auth.users a on a.id=m.user_id
 where exists(select 1 from private.initial_password_rotation_configuration c where c.enabled and (c.rollout_company_ids is null or i.company_id=any(c.rollout_company_ids)))
 and i.id=p_invitation_id and i.status='invited' and i.password_changed_at is null and i.identity_verified_at is null and i.submitted_at is null and i.approved_at is null and i.employment_ended_at is null
 and w.status='active' and m.role::text in ('owner','admin') and m.employment_ended_at is null
 and public.account_server_access_allowed(p_actor_id)
 and (public.account_server_access_allowed(i.auth_user_id) or (
   u.is_anonymous is not true
   and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=u.id)
   and exists(select 1 from private.invitation_registrations131 j
      where j.employee_invite_id=i.id and j.recipient_user_id=u.id
        and j.company_id=i.company_id and j.phone=i.phone_e164
        and j.kind in ('employee','viewer') and j.state='pending_registration'
        and j.expires_at>now())
   and not exists(select 1 from private.invitation_registrations131 j
      where j.state<>'approved'
        and (j.recipient_user_id=u.id or (u.phone_confirmed_at is not null and u.phone in (j.phone,ltrim(j.phone,'+'))))
        and not (j.employee_invite_id is not distinct from i.id
                 and j.recipient_user_id is not distinct from u.id
                 and j.company_id is not distinct from i.company_id
                 and j.phone is not distinct from i.phone_e164
                 and j.kind in ('employee','viewer')
                 and j.state='pending_registration'
                 and j.expires_at>now()))
 ))
 and a.deleted_at is null and (a.banned_until is null or a.banned_until<=now())
 and u.deleted_at is null and (u.banned_until is null or u.banned_until<=now())
 and right(regexp_replace(w.phone,'[^0-9]','','g'),10)=right(regexp_replace(i.phone_e164,'[^0-9]','','g'),10)
 and right(regexp_replace(u.phone,'[^0-9]','','g'),10)=right(regexp_replace(i.phone_e164,'[^0-9]','','g'),10)
 and u.raw_app_meta_data->>'sko_registration_type'='employee_invite'
 and not s.blocked_by_unclassified_auth_change
 and not exists(select 1 from public.employee_registration_invites other where other.auth_user_id=u.id and other.id<>i.id and other.employment_ended_at is null)
 and not exists(select 1 from public.company_members other where other.user_id=u.id and other.employment_ended_at is null)
 );
$function$;
-- Intentionally rollback in this review artifact. Do not replace with COMMIT
-- until tested and promoted through the normal migration process.
ROLLBACK;

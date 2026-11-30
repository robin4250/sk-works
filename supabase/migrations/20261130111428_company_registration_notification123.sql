-- Only the existing enabled master reviewers receive a generic application notice.
-- No approval code, phone or applicant details are included in push content.
create or replace function private.notify_company_registration123() returns trigger
language plpgsql security definer set search_path='' as $$
declare reviewer record;
begin
 if new.decision <> 'pending' then return new; end if;
 for reviewer in
  select ma.user_id,home.company_id from private.master_admins ma
  cross join lateral (
   select cm.company_id from public.company_members cm
   where cm.user_id=ma.user_id and cm.employment_ended_at is null
   order by (cm.role::text in ('owner','admin')) desc,cm.company_id limit 1
  ) home where ma.enabled
 loop
  perform private.enqueue_notification(reviewer.company_id,reviewer.user_id,'approval',
   '会社からの利用申請','管理者の登録申請が届きました。本人確認後に内容を確認し、承認または却下してください。',
   'company_registration_request',new.id);
 end loop;
 return new;
end $$;
revoke all on function private.notify_company_registration123() from public,anon,authenticated;
create trigger notify_company_registration123 after insert on private.company_registration_requests
for each row execute function private.notify_company_registration123();

-- Status only. Applicant details and issuance remain behind the existing two-password gate.
create or replace function public.company_registration_notice123(p_request_id uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
 if auth.uid() is null or public.is_current_user_master_admin() is not true
  or private.account_access_allowed() is not true then raise sqlstate '42501'; end if;
 select jsonb_build_object('id',r.id,'decision',r.decision,'submitted_at',r.submitted_at)
 into result from private.company_registration_requests r where r.id=p_request_id;
 if result is null then raise sqlstate '42501'; end if;
 return result;
end $$;
revoke all on function public.company_registration_notice123(uuid) from public,anon;
grant execute on function public.company_registration_notice123(uuid) to authenticated;

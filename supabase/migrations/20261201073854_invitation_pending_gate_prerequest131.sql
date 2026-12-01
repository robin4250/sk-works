-- The Data API pre-request still holds the deletion shared barrier through the
-- transaction. Only two exact POST RPC routes may inspect/prepare an account
-- waiting for approval. Deletion, ban and anonymous restrictions never bypass it.
create function private.invitation_gate_identity131() returns boolean language sql volatile security definer set search_path='' as $$
 select auth.uid() is not null
 and auth.jwt()->>'role'='authenticated'
 and coalesce(auth.jwt()->>'is_anonymous','false')='false'
 and exists(select 1 from auth.users u where u.id=auth.uid() and u.deleted_at is null and u.is_anonymous is not true and (u.banned_until is null or u.banned_until<=clock_timestamp()))
 and not exists(select 1 from private.account_deletion_access_restrictions where user_id=auth.uid())
$$;
revoke all on function private.invitation_gate_identity131() from public,anon;
grant execute on function private.invitation_gate_identity131() to authenticated;

create or replace function private.check_account_access() returns void language plpgsql set search_path='' as $$
declare subject uuid:=auth.uid();
begin
 if subject is not null then
  if current_setting('transaction_isolation') not in ('read committed','read uncommitted') then
   raise sqlstate '42501' using message='account_access_isolation_unsupported';
  end if;
  if not pg_catalog.pg_try_advisory_xact_lock_shared(private.account_deletion_barrier_key(subject)) then
   raise sqlstate '42501' using message='account_access_transition';
  end if;
  -- Both checks execute after the barrier using a fresh READ COMMITTED snapshot.
  if private.account_access_allowed() is not true and not (
   current_setting('request.method',true)='POST'
   and current_setting('request.path',true) in ('/rpc/invitation_registration_gate131','/rpc/prepare_legacy_invitation131')
   and private.invitation_gate_identity131() is true
  ) then
   raise sqlstate '42501' using message='account_access_restricted';
  end if;
 end if;
 perform set_config('sko.account_access_hook_ran','true',true);
 perform set_config('sko.account_access_barrier_ran','data-api-v1',true);
end $$;

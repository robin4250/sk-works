-- Tester enrollment is independent of SKO account creation and permissions.
create table private.android_tester_challenges131 (
  nonce uuid primary key default gen_random_uuid(),
  invite_digest text not null,
  created_at timestamptz not null default now(),
  consumed_at timestamptz
);
create index android_tester_challenges131_rate on private.android_tester_challenges131(invite_digest, created_at);
create table private.android_tester_enrollments131 (
  email text primary key,
  google_subject text not null,
  invite_digest text not null,
  lease_token uuid not null,
  lease_until timestamptz not null,
  state text not null check (state in ('pending','added','retry')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table private.android_tester_challenges131 enable row level security;
alter table private.android_tester_enrollments131 enable row level security;
revoke all on private.android_tester_challenges131, private.android_tester_enrollments131 from public, anon, authenticated;
grant select, insert, update, delete on private.android_tester_challenges131, private.android_tester_enrollments131 to service_role;

create function private.android_tester_challenge131(p_code text) returns jsonb
language plpgsql security invoker set search_path = '' as $$
declare d text; n uuid; context jsonb;
begin
  context := public.invitation_guide_context(p_code);
  if context is null or context->>'kind' is null then raise exception 'invitation_unavailable'; end if;
  d := encode(sha256(convert_to(p_code,'UTF8')),'hex');
  perform pg_advisory_xact_lock(hashtext(d));
  if (select count(*) from private.android_tester_challenges131 where invite_digest=d and created_at>now()-interval '1 hour') >= 12 then
    raise exception 'too_many_attempts';
  end if;
  delete from private.android_tester_challenges131 where invite_digest=d and created_at<now()-interval '1 day';
  insert into private.android_tester_challenges131(invite_digest) values(d) returning nonce into n;
  return jsonb_build_object('nonce',n);
end $$;
create function private.android_tester_claim131(p_code text, p_nonce uuid, p_email text, p_subject text) returns jsonb
language plpgsql security invoker set search_path = '' as $$
declare d text; n uuid; existing private.android_tester_enrollments131;
begin
  if public.invitation_guide_context(p_code) is null then raise exception 'invitation_unavailable'; end if;
  if p_email is null or p_subject is null or length(p_email)>254 or p_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' or p_subject !~ '^[0-9]{1,32}$' then
    raise exception 'identity_invalid';
  end if;
  d := encode(sha256(convert_to(p_code,'UTF8')),'hex');
  update private.android_tester_challenges131 set consumed_at=now()
    where nonce=p_nonce and invite_digest=d and consumed_at is null and created_at>now()-interval '10 minutes'
    returning nonce into n;
  if n is null then raise exception 'challenge_expired'; end if;
  perform pg_advisory_xact_lock(hashtext(lower(p_email)));
  select * into existing from private.android_tester_enrollments131 where email=lower(p_email) for update;
  if found then
    if existing.google_subject<>p_subject then raise exception 'identity_mismatch'; end if;
    if existing.state='pending' and existing.lease_until>now() then return jsonb_build_object('state','pending'); end if;
  end if;
  -- Recheck Google membership even after a previous successful registration.
  insert into private.android_tester_enrollments131(email,google_subject,invite_digest,lease_token,lease_until,state)
    values(lower(p_email),p_subject,d,p_nonce,now()+interval '2 minutes','pending')
    on conflict(email) do update set lease_token=excluded.lease_token,lease_until=excluded.lease_until,
      state='pending',invite_digest=d,updated_at=now();
  return jsonb_build_object('state','claimed');
end $$;
create function private.android_tester_finish131(p_email text,p_nonce uuid,p_success boolean) returns boolean
language sql security invoker set search_path = '' as $$
  with changed as (
    update private.android_tester_enrollments131 set state=case when p_success then 'added' else 'retry' end,
      updated_at=now(),lease_until=now()
    where email=lower(p_email) and lease_token=p_nonce and state='pending' returning 1
  ) select exists(select 1 from changed)
$$;
create function public.android_tester_challenge131(p_code text) returns jsonb
language sql security invoker set search_path = '' as $$ select private.android_tester_challenge131(p_code) $$;
create function public.android_tester_claim131(p_code text,p_nonce uuid,p_email text,p_subject text) returns jsonb
language sql security invoker set search_path = '' as $$ select private.android_tester_claim131(p_code,p_nonce,p_email,p_subject) $$;
create function public.android_tester_finish131(p_email text,p_nonce uuid,p_success boolean) returns boolean
language sql security invoker set search_path = '' as $$ select private.android_tester_finish131(p_email,p_nonce,p_success) $$;
revoke all on function private.android_tester_challenge131(text), private.android_tester_claim131(text,uuid,text,text), private.android_tester_finish131(text,uuid,boolean),
  public.android_tester_challenge131(text), public.android_tester_claim131(text,uuid,text,text), public.android_tester_finish131(text,uuid,boolean) from public,anon,authenticated;
grant usage on schema private to service_role;
grant execute on function public.invitation_guide_context(text), private.lookup_invitation_guide(text) to service_role;
grant execute on function private.android_tester_challenge131(text), private.android_tester_claim131(text,uuid,text,text), private.android_tester_finish131(text,uuid,boolean),
  public.android_tester_challenge131(text), public.android_tester_claim131(text,uuid,text,text), public.android_tester_finish131(text,uuid,boolean) to service_role;

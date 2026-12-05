-- Implementation instruction v2, step 2: private foundation only.
-- No new login endpoint, grants, automatic conversion, billing or user migration.
-- Auth UUIDs are immutable historical references, not cascading Auth FKs.
-- Server activation must verify live Auth identities and integrate account deletion.
create table private.support_main_identities142 (
 id uuid primary key default gen_random_uuid(),
 auth_user_id uuid unique,
 registration_state text not null default 'pending' check(registration_state in('pending','registered','closed')),
 registered_at timestamptz,
 created_at timestamptz not null default clock_timestamp(),
 revision bigint not null default 0 check(revision>=0),
 check(registration_state<>'pending' or registered_at is null),
 check(registration_state<>'registered' or (auth_user_id is not null and registered_at is not null))
);
create table private.support_company_settings142 (
 company_id uuid primary key references public.companies(id) on delete restrict,
 enabled boolean not null default false,
 contracted_seats integer check(contracted_seats is null or contracted_seats>=0),
 paused_consumes_seat boolean,
 revision bigint not null default 0 check(revision>=0),
 updated_at timestamptz not null default clock_timestamp()
);
create table private.support_sub_ids142 (
 id uuid primary key default gen_random_uuid(),
 company_id uuid not null references public.companies(id) on delete restrict,
 auth_user_id uuid unique,
 requested_role text not null check(requested_role in('viewer','manager')),
 registration_state text not null default 'invited' check(registration_state in('invited','registered')),
 credential_state text not null default 'unset' check(credential_state in('unset','ready','recovery_pending')),
 company_state text not null default 'enabled' check(company_state in('enabled','paused','ended')),
 company_approved_at timestamptz,
 ended_at timestamptz,
 created_at timestamptz not null default clock_timestamp(),
 revision bigint not null default 0 check(revision>=0),
 check(registration_state<>'registered' or auth_user_id is not null),
 check(credential_state='unset' or auth_user_id is not null),
 check((company_state='ended')=(ended_at is not null)),
 unique(id,company_id)
);
create index support_sub_ids142_company_state on private.support_sub_ids142(company_id,company_state,id);
create table private.support_main_sub_links142 (
 sub_id uuid primary key references private.support_sub_ids142(id) on delete restrict,
 main_id uuid not null references private.support_main_identities142(id) on delete restrict,
 link_state text not null default 'pending' check(link_state in('pending','approved','detached')),
 approved_at timestamptz,
 detached_at timestamptz,
 revision bigint not null default 0 check(revision>=0),
 check(link_state<>'approved' or approved_at is not null),
 check(link_state<>'pending' or approved_at is null),
 check((link_state='detached')=(detached_at is not null))
);
create index support_main_sub_links142_main_state on private.support_main_sub_links142(main_id,link_state,sub_id);
create table private.support_identity_events142 (
 id bigint generated always as identity primary key,
 company_id uuid not null references public.companies(id) on delete restrict,
 sub_id uuid not null references private.support_sub_ids142(id) on delete restrict,
 main_id uuid references private.support_main_identities142(id) on delete restrict,
 actor_auth_user_id uuid not null,
 actor_session_id uuid not null,
 foreign key(sub_id,company_id) references private.support_sub_ids142(id,company_id) on delete restrict,
 operation text not null check(operation in('invited','registered','link_approved','suspended','resumed','company_ended','left','password_set','password_changed','recovered','migrated')),
 happened_at timestamptz not null default clock_timestamp()
);
create index support_identity_events142_company_time on private.support_identity_events142(company_id,happened_at desc,id);

-- Schema invariants only. This trigger is not an authorization or login grant.
-- Serializing identity assignments also prevents main/sub write-skew collisions.
create function private.guard_support_identity_shape142() returns trigger
language plpgsql security invoker set search_path='' as $$
declare main_record private.support_main_identities142%rowtype;sub_record private.support_sub_ids142%rowtype;
begin
 perform pg_advisory_xact_lock(hashtextextended('sko-support142-identity-shape',0));
 if tg_table_name='support_main_identities142' then
  if tg_op='UPDATE' and (new.id is distinct from old.id
    or (old.auth_user_id is not null and new.auth_user_id is distinct from old.auth_user_id)
    or (old.registration_state='closed' and new.registration_state<>'closed')
    or (old.registration_state='registered' and new.registration_state='pending')) then
   raise sqlstate '22023' using message='Main identity binding is immutable';
  end if;
  if new.auth_user_id is not null and exists(select 1 from private.support_sub_ids142 s where s.auth_user_id=new.auth_user_id) then
   raise sqlstate '22023' using message='Main and sub must use independent authentication';
  end if;
 elsif tg_table_name='support_sub_ids142' then
  if tg_op='UPDATE' and (new.id is distinct from old.id or new.company_id is distinct from old.company_id
    or (old.auth_user_id is not null and new.auth_user_id is distinct from old.auth_user_id)
    or (old.registration_state='registered' and new.registration_state<>'registered')
    or (old.company_state='ended' and new.company_state<>'ended')) then
   raise sqlstate '22023' using message='Company sub identity binding is immutable';
  end if;
  if new.auth_user_id is not null and exists(select 1 from private.support_main_identities142 m where m.auth_user_id=new.auth_user_id) then
   raise sqlstate '22023' using message='Main and sub must use independent authentication';
  end if;
 else
  if tg_op='UPDATE' and (new.sub_id is distinct from old.sub_id
    or (old.link_state in('approved','detached') and new.main_id is distinct from old.main_id)
    or (old.link_state='approved' and new.link_state='pending')
    or (old.link_state='detached' and new.link_state<>'detached')) then
   raise sqlstate '22023' using message='Approved main/sub link cannot be reassigned or replayed';
  end if;
  select * into main_record from private.support_main_identities142 where id=new.main_id for share;
  select * into sub_record from private.support_sub_ids142 where id=new.sub_id for share;
  if not found then raise sqlstate '23503';end if;
  if new.link_state='approved' and (main_record.registration_state<>'registered'
     or main_record.auth_user_id is null or sub_record.company_state='ended') then
   raise sqlstate '22023' using message='Completed main registration and current company sub required';
  end if;
 end if;
 return new;
end$$;
create trigger support_main_identity_shape142 before insert or update on private.support_main_identities142
for each row execute function private.guard_support_identity_shape142();
create trigger support_sub_identity_shape142 before insert or update on private.support_sub_ids142
for each row execute function private.guard_support_identity_shape142();
create trigger support_main_sub_link_shape142 before insert or update on private.support_main_sub_links142
for each row execute function private.guard_support_identity_shape142();

alter table private.support_main_identities142 enable row level security;
alter table private.support_company_settings142 enable row level security;
alter table private.support_sub_ids142 enable row level security;
alter table private.support_main_sub_links142 enable row level security;
alter table private.support_identity_events142 enable row level security;
revoke all on private.support_main_identities142,private.support_company_settings142,private.support_sub_ids142,
 private.support_main_sub_links142,private.support_identity_events142 from public,anon,authenticated,service_role;
revoke all on sequence private.support_identity_events142_id_seq from public,anon,authenticated,service_role;
revoke all on function private.guard_support_identity_shape142() from public,anon,authenticated,service_role;

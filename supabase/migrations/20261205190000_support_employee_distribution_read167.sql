-- Employee registration already accepts approved full support. Its optional
-- company distribution-URL read must resolve the same live company scope.
-- This changes no invitation, password, role, approval or settings mutation.
do $support167$
declare d text;patched text;
begin
 d:=pg_get_functiondef('public.initial_registration_distribution_settings()'::regprocedure);
 if md5(d)<>'5a3fefe132f2470dc62a7c258dd14d4f'then raise exception 'support167 distribution read drift';end if;
 patched:=replace(d,'from public.company_members cm where cm.user_id=v_user and cm.employment_ended_at is null limit 1;',
 'from private.support_business_members146 cm where cm.user_id=v_user and cm.employment_ended_at is null limit 1;');
 if patched=d then raise exception 'support167 company scope absent';end if;
 execute patched;
end $support167$;

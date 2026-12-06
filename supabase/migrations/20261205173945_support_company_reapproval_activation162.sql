-- Preserve the original issuer/session/recipient/grant checks. Reapproval of
-- an existing support ID must update its activation rather than duplicate its
-- primary key. Append-only company approval events remain unchanged.
do $migration162$
declare definition text; needle text;
begin
 definition:=pg_get_functiondef('private.approve_issued_support147(uuid)'::regprocedure);
 if md5(definition)<>'f676b61aa3daa0eb4f804e9fab343941' then
  raise exception 'support162 approval function drift';
 end if;
 needle:=$needle$values(s.id,clock_timestamp(),actor,'Authenticated company approval of issued support invitation147');$needle$;
 if strpos(definition,needle)=0 then raise exception 'support162 activation insertion absent';end if;
 definition:=replace(definition,needle,$replacement$values(s.id,clock_timestamp(),actor,'Authenticated company approval of issued support invitation147')
 on conflict(sub_id) do update set activated_at=excluded.activated_at,
  activated_by=excluded.activated_by,review_ref=excluded.review_ref;$replacement$);
 execute definition;
end $migration162$;

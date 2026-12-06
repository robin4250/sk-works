-- Repair only the actor/company lookup for these read-only management lists.
-- The approved full-support projection preserves main-user/ordinary-manager
-- behavior and enforces the live company binding and secondary verification.
-- Target rows keep their real roles. No role/permission mutation is changed.
do $support166$
declare r record;d text;patched text;
begin
 for r in select * from(values
 ('public.company_approval_assignee_rows()','69163903439ebb65f6c720c55b334979'),
 ('public.company_member_vehicle_route_permission_rows()','d4f42cbb21d2008dabe7a450df508bbc')
 )as refs(signature,expected_hash)loop
  d:=pg_get_functiondef(to_regprocedure(r.signature));
  if d is null or md5(d)<>r.expected_hash then raise exception 'support166 read-list dependency drift: %',r.signature;end if;
  patched:=regexp_replace(d,'from public\.company_members cm','from private.support_business_members146 cm');
  if patched=d then raise exception 'support166 actor lookup absent: %',r.signature;end if;
  execute patched;
 end loop;
end $support166$;

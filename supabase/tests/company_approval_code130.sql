-- Rollback-only fixtures. Never rotate a real recipient's approval code.
begin;
do $test$
declare rid uuid; c1 text; c2 text; sid uuid; decrypted text; saved_digest text;
begin
 insert into private.general_phone_registration_requests(phone,applicant_name,affiliation)
 values('+819099999991','SKO130 rollback test','rollback-only') returning id into rid;
 c1:=private.review_general_phone_registration(rid,true);
 select approval_secret_id130,approval_digest into sid,saved_digest
 from private.general_phone_registration_requests where id=rid;
 select decrypted_secret into decrypted from vault.decrypted_secrets where id=sid;
 if c1 !~ '^[0-9a-f]{48}$' or decrypted is distinct from c1
  or saved_digest<>encode(sha256(convert_to(c1,'UTF8')),'hex') then
  raise exception 'Issued-code storage mismatch';
 end if;
 c2:=private.review_general_phone_registration(rid,true);
 select decrypted_secret into decrypted from vault.decrypted_secrets where id=sid;
 if c1=c2 or decrypted is distinct from c2 then raise exception 'Encrypted-code rotation mismatch'; end if;
 perform private.review_general_phone_registration(rid,false);
 if exists(select 1 from vault.secrets where id=sid) then raise exception 'Rejected code retained'; end if;
 begin
  perform public.company_registration_approval_code130('00000000-0000-4000-8000-000000000000');
  raise exception 'Anonymous read unexpectedly allowed';
 exception when insufficient_privilege then null;
 end;
 if has_table_privilege('anon','vault.decrypted_secrets','select')
  or has_table_privilege('authenticated','vault.decrypted_secrets','select') then
  raise exception 'Direct client vault access unexpectedly allowed';
 end if;
end $test$;
rollback;

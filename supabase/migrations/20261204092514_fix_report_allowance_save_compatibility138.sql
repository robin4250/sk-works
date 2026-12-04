-- Selected company allowances are authoritative versioned metadata. Legacy text
-- may omit their display names; unknown extra text must still be rejected.
CREATE OR REPLACE FUNCTION company_checkout_allowance_private.validate_labels(cid uuid, wid uuid, new_text text, choices jsonb, prior_text text)
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare selected text[]; prior text[]; present text[];
begin
 if choices is null then return;end if;
 perform company_checkout_allowance_private.normalize_choices(cid,wid,choices);
 if length(coalesce(new_text,''))>1048576 then raise exception 'allowance labels exceed range' using errcode='22023';end if;
 select coalesce(array_agg(value->>'name_snapshot'),'{}') into selected from jsonb_array_elements(choices->'items');
 select coalesce(array_agg(distinct btrim(v)) filter(where btrim(v)<>''),'{}') into prior
 from unnest(string_to_array(replace(coalesce(prior_text,''),chr(92)||'n',chr(10)),chr(10))) v;
 select coalesce(array_agg(distinct btrim(v)) filter(where btrim(v)<>''),'{}') into present
 from unnest(string_to_array(replace(coalesce(new_text,''),chr(92)||'n',chr(10)),chr(10))) v;
 if not present<@(prior||selected) then
  raise exception 'allowance labels do not match explicit company choices' using errcode='22023';end if;
end $function$;

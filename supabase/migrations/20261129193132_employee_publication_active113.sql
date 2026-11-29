-- Filter selection candidates only. Existing visibility records, uploads,
-- actor authorization and function privileges remain unchanged.
CREATE OR REPLACE FUNCTION public.employee_resource_publication_options61(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare options jsonb;
begin
 if private.employee_resource_actor61(p_company_id,'read',false)is distinct from -1::bigint then raise sqlstate'42501';end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',x.id,'name',x.name,'kind',x.kind,'effective_published',coalesce(v.delegate_visible,false),'_visibility_snapshot',case when v.company_id is null then null else to_jsonb(v)end)order by x.kind,x.name,x.id),'[]')into options from(
  select id,name,'qualification'::text kind from public.qualification_master where company_id=p_company_id and is_active is true
  union all select id,name,'document'::text kind from public.document_requirements where company_id=p_company_id and is_active is true and archived_at is null
 )x left join private.employee_resource_visibility61 v on v.company_id=p_company_id and v.kind=x.kind and v.reference_id=x.id;
 return jsonb_build_object('contract_version',1,'company_id',p_company_id,'user_id',auth.uid(),'options',options);
end$function$

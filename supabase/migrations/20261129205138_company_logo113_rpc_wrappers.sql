-- Keep privileged implementation outside the exposed REST schema.
alter function public.company_logos113() set schema private;
alter function public.save_company_logo113(uuid,boolean,text,bigint) set schema private;
create function public.company_logos113() returns jsonb language sql security invoker set search_path=''
as $$ select private.company_logos113() $$;
create function public.save_company_logo113(p_company_id uuid,p_enabled boolean,p_image_base64 text,p_expected_revision bigint)
returns jsonb language sql security invoker set search_path=''
as $$ select private.save_company_logo113(p_company_id,p_enabled,p_image_base64,p_expected_revision) $$;
revoke all on function public.company_logos113() from public,anon;
revoke all on function public.save_company_logo113(uuid,boolean,text,bigint) from public,anon;
grant execute on function public.company_logos113() to authenticated;
grant execute on function public.save_company_logo113(uuid,boolean,text,bigint) to authenticated;

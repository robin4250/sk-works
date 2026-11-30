-- Thumbnail derivatives inherit the exact receipt scope, membership and write rules.\nCREATE OR REPLACE FUNCTION private.expense_receipt_access(p_path text, p_write boolean)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare receipt private.expense_receipts%rowtype;
begin
 if auth.uid() is null or not private.account_access_allowed() then return false;end if;
 select * into receipt from private.expense_receipts where object_path=case when right(p_path,10)='.thumb.jpg' then left(p_path,length(p_path)-10) else p_path end;
 if not found or not exists(select 1 from public.company_members where company_id=receipt.company_id and user_id=auth.uid() and employment_ended_at is null) then return false;end if;
 if p_write then return receipt.created_by=auth.uid() and not receipt.attached;end if;
 if receipt.created_by=auth.uid() then return true;end if;
 return receipt.attached and exists(select 1 from private.expense_claims where id=receipt.claim_id and company_id=receipt.company_id)
  and (coalesce((private.expense_review_access(receipt.company_id)->>'can_review')::boolean,false)
   or coalesce((private.expense_review_access(receipt.company_id)->>'can_configure')::boolean,false));
end $function$

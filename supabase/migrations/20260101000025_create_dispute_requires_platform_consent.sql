-- Migration 25: the registration documents are enforced in the DATABASE, not only in the app layout (gap G-21).
-- create_dispute() now refuses a user who has not accepted the current registration documents (same test the app layout uses).
-- Nothing else changes in the function. Grants are kept by CREATE OR REPLACE.

create or replace function public.create_dispute(
  p_title text, p_description text, p_type text, p_value numeric, p_email text, p_phone text,
  p_currency text default 'EGP', p_fee_currency text default null,
  p_claimant_company text default null, p_respondent_company text default null
) returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_email text; d public.disputes; v_token text; v_agreement uuid; v_q jsonb; v_cur text; v_fee text;
begin
  perform public.check_invite_quota(auth.uid());
  if v_uid is null then raise exception 'يجب تسجيل الدخول'; end if;
  if not public.has_platform_consent() then raise exception 'يجب قبول وثائق استخدام المنصة قبل فتح نزاع'; end if;
  if p_type = 'labor' then
    raise exception 'منازعات العمل خارج نطاق المنصة في هذه النسخة، فهي قد تستوجب جهات تحكيم عمالي حكومية. استشر محاميًا';
  end if;
  if (p_claimant_company is not null and length(trim(p_claimant_company)) < 2) or (p_respondent_company is not null and length(trim(p_respondent_company)) < 2) then
    raise exception 'اكتب اسم الشركة كاملًا';
  end if;
  v_cur := upper(coalesce(nullif(trim(p_currency), ''), 'EGP'));
  v_fee := upper(coalesce(nullif(trim(p_fee_currency), ''), v_cur));
  if v_fee not in ('EGP', 'USD', 'SAR', 'AED', 'GBP', 'EUR') then raise exception 'عملة السداد غير مدعومة'; end if;
  v_q := public.fx_quote(p_value, v_cur);
  perform public.assert_value_band((v_q ->> 'usd')::numeric);
  select id into v_agreement from public.legal_documents where kind = 'mediation_agreement' and is_current;
  if v_agreement is null then raise exception 'لا توجد اتفاقية وساطة منشورة'; end if;
  select email into v_email from public.profiles where id = v_uid;
  if lower(trim(p_email)) = lower(v_email) then
    raise exception 'لا يمكنك دعوة نفسك كطرف ثانٍ في النزاع';
  end if;
  insert into public.disputes (title, description, dispute_type, dispute_value_egp, created_by, claimant_id, agreement_document_id,
                               value_amount, value_currency, value_usd, fx_egp_per_unit, fx_egp_per_usd, fx_rate_date, fee_currency,
                               claimant_company, respondent_company)
  values (p_title, p_description, p_type, (v_q ->> 'egp')::numeric, v_uid, v_uid, v_agreement,
          p_value, v_cur, (v_q ->> 'usd')::numeric, (v_q ->> 'egp_per_unit')::numeric, (v_q ->> 'egp_per_usd')::numeric, (v_q ->> 'rate_date')::date, v_fee,
          nullif(trim(p_claimant_company), ''), nullif(trim(p_respondent_company), ''))
  returning * into d;
  insert into public.case_documents (dispute_id, document_id)
  select d.id, l.id from public.legal_documents l where l.is_current and l.kind in ('mediation_rules', 'confidentiality', 'authority');
  v_token := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  insert into public.invitations (dispute_id, invited_email, invited_phone, token, expires_at)
  values (d.id, lower(trim(p_email)), nullif(trim(p_phone), ''), v_token, now() + interval '7 days');
  return jsonb_build_object('id', d.id, 'dispute_number', d.dispute_number, 'token', v_token);
end $$;

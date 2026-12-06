-- Migration 19: documents accepted INSIDE a file (phase B of the legal documents), kept apart from registration.
--   * mediation agreement (referral) + mediation rules + confidentiality + authority acknowledgment, for each mediation file
--   * arbitration rules + confidentiality + authority acknowledgment, for each arbitration file (the arbitration agreement itself is still drafted and signed per file)
-- Each file freezes the versions that were current when it was opened (case_documents). Files opened before this migration have no extra
-- documents, so nothing changes for them. The authority acknowledgment concerns the two parties only (not the mediator or the arbitrator).

alter table public.legal_kinds drop constraint legal_kinds_scope_check;
alter table public.legal_kinds add constraint legal_kinds_scope_check check (scope in ('registration', 'public', 'dispute', 'arbitration', 'case'));
insert into public.legal_kinds (kind, scope, position, short_title) values
  ('mediation_rules', 'dispute', 32, 'قواعد الوساطة'),
  ('confidentiality', 'case', 33, 'اتفاق السرية'),
  ('authority', 'case', 34, 'إقرار الصفة وسلطة التمثيل'),
  ('protocol_notices', 'public', 40, 'بروتوكول الإخطارات الإلكترونية وإثبات التسليم'),
  ('protocol_evidence', 'public', 41, 'بروتوكول إدارة الأدلة والمستندات الرقمية'),
  ('protocol_sessions', 'public', 42, 'بروتوكول الجلسات المرئية وتسجيلها'),
  ('protocol_awards', 'public', 43, 'بروتوكول إصدار وحفظ وتسليم التسويات والأحكام'),
  ('multistage_clause', 'public', 44, 'شرط التفاوض والوساطة والتحكيم متعدد المراحل'),
  ('arbitration_referral', 'public', 45, 'اتفاق إحالة نزاع قائم إلى التحكيم'),
  ('seat_law_language', 'public', 46, 'اتفاق اختيار مقر التحكيم والقانون واللغة');

create table public.case_documents (
  id uuid primary key default gen_random_uuid(),
  dispute_id uuid references public.disputes(id) on delete cascade,
  arbitration_id uuid references public.arbitrations(id) on delete cascade,
  document_id uuid not null references public.legal_documents(id),
  check ((dispute_id is not null) <> (arbitration_id is not null)),
  unique (dispute_id, document_id),
  unique (arbitration_id, document_id)
);
alter table public.case_documents enable row level security;
create policy case_documents_select on public.case_documents for select to authenticated
  using ((dispute_id is not null and public.is_dispute_member(dispute_id)) or (arbitration_id is not null and public.arb_is_member(arbitration_id)));
revoke all on public.case_documents from anon;
revoke insert, update, delete, truncate on public.case_documents from authenticated;
create trigger audit_case_documents after insert or update or delete on public.case_documents for each row execute function public.audit_changes();

-- the companies behind the two parties, as stated by the claimant when the file is opened
alter table public.disputes add column claimant_company text, add column respondent_company text;
alter table public.arbitrations add column claimant_company text, add column respondent_company text;

-- ------------------------------------------------------------ gates: the agreement/rules plus every extra document due from THIS user
create or replace function public.has_agreement(p_dispute uuid, p_user uuid default auth.uid()) returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_dispute_member(p_dispute)
    and exists (select 1 from public.consents c join public.disputes d on d.id = c.dispute_id and d.agreement_document_id = c.document_id
                 where c.user_id = p_user and c.dispute_id = p_dispute)
    and not exists (
      select 1 from public.case_documents cd join public.legal_documents l on l.id = cd.document_id join public.disputes d on d.id = cd.dispute_id
       where cd.dispute_id = p_dispute and (l.kind <> 'authority' or p_user in (d.claimant_id, d.respondent_id))
         and not exists (select 1 from public.consents c where c.user_id = p_user and c.dispute_id = p_dispute and c.document_id = cd.document_id));
$$;

create or replace function public.arb_has_rules(p_arb uuid, p_user uuid default auth.uid()) returns boolean
language sql stable security definer set search_path = public as $$
  select public.arb_is_member(p_arb)
    and exists (select 1 from public.consents c join public.arbitrations a on a.id = c.arbitration_id and a.rules_document_id = c.document_id
                 where c.user_id = p_user and c.arbitration_id = p_arb)
    and not exists (
      select 1 from public.case_documents cd join public.legal_documents l on l.id = cd.document_id join public.arbitrations a on a.id = cd.arbitration_id
       where cd.arbitration_id = p_arb and (l.kind <> 'authority' or p_user in (a.claimant_id, a.respondent_id))
         and not exists (select 1 from public.consents c where c.user_id = p_user and c.arbitration_id = p_arb and c.document_id = cd.document_id));
$$;

-- ------------------------------------------------------------ accepting
create or replace function public.accept_legal(p_document uuid, p_dispute uuid, p_ip text, p_ua text) returns void
language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); l public.legal_documents; v_dispute uuid := p_dispute; d public.disputes;
begin
  if v_uid is null then raise exception 'يجب تسجيل الدخول'; end if;
  select * into l from public.legal_documents where id = p_document;
  if not found then raise exception 'الوثيقة غير موجودة'; end if;
  if l.kind = 'mediation_agreement' then
    if v_dispute is null then raise exception 'اتفاقية الوساطة خاصة بنزاع محدد'; end if;
    if public.is_admin() or not public.is_dispute_member(v_dispute) then raise exception 'غير مصرح'; end if;
    if l.id <> (select agreement_document_id from public.disputes where id = v_dispute) then
      raise exception 'نسخة الاتفاقية لا تطابق النسخة المعتمدة لهذا النزاع';
    end if;
  elsif l.kind in ('mediation_rules', 'confidentiality', 'authority') then
    if v_dispute is null then raise exception 'هذه الوثيقة خاصة بنزاع محدد'; end if;
    if public.is_admin() or not public.is_dispute_member(v_dispute) then raise exception 'غير مصرح'; end if;
    if not exists (select 1 from public.case_documents where dispute_id = v_dispute and document_id = l.id) then
      raise exception 'هذه الوثيقة لا تخص هذا النزاع';
    end if;
    select * into d from public.disputes where id = v_dispute;
    if l.kind = 'authority' and v_uid not in (d.claimant_id, d.respondent_id) then raise exception 'إقرار الصفة خاص بطرفي النزاع'; end if;
  else
    if not l.is_current then raise exception 'هذه النسخة لم تعد سارية. أعد تحميل الصفحة'; end if;
    v_dispute := null;
  end if;
  insert into public.consents (user_id, document_id, dispute_id, body_hash, ip_address, user_agent)
  values (v_uid, l.id, v_dispute, l.body_hash, left(p_ip, 100), left(p_ua, 300))
  on conflict do nothing;
end $$;

create or replace function public.accept_arb_rules(p_document uuid, p_arb uuid, p_ip text, p_ua text) returns void
language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); l public.legal_documents; a public.arbitrations;
begin
  if v_uid is null then raise exception 'يجب تسجيل الدخول'; end if;
  select * into l from public.legal_documents where id = p_document;
  if not found or l.kind not in ('arbitration_rules', 'confidentiality', 'authority') then raise exception 'الوثيقة غير صحيحة'; end if;
  select * into a from public.arbitrations where id = p_arb;
  if l.kind = 'arbitration_rules' then
    if not found or l.id <> a.rules_document_id then raise exception 'نسخة قواعد التحكيم لا تطابق النسخة المعتمدة لهذا الملف'; end if;
  elsif not found then
    raise exception 'الملف غير موجود';
  end if;
  if public.is_admin() or not public.arb_is_member(p_arb) then raise exception 'غير مصرح'; end if;
  if l.kind <> 'arbitration_rules' then
    if not exists (select 1 from public.case_documents where arbitration_id = p_arb and document_id = l.id) then raise exception 'هذه الوثيقة لا تخص هذا الملف'; end if;
    if l.kind = 'authority' and v_uid not in (a.claimant_id, a.respondent_id) then raise exception 'إقرار الصفة خاص بطرفي النزاع'; end if;
  end if;
  insert into public.consents (user_id, document_id, arbitration_id, body_hash, ip_address, user_agent)
  values (v_uid, l.id, p_arb, l.body_hash, left(p_ip, 100), left(p_ua, 300)) on conflict do nothing;
end $$;

-- ------------------------------------------------------------ what the gate screens show: every document due from this user, with its status
create or replace function public.dispute_gate_info(p_dispute uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare d public.disputes; l public.legal_documents; v_uid uuid := auth.uid();
begin
  if v_uid is null or not public.is_dispute_member(p_dispute) then return null; end if;
  select * into d from public.disputes where id = p_dispute;
  select * into l from public.legal_documents where id = d.agreement_document_id;
  return jsonb_build_object(
    'dispute_number', d.dispute_number,
    'accepted', public.is_admin() or public.has_agreement(p_dispute, v_uid),
    'status', d.status, 'outcome', d.outcome,
    'role', case when public.is_admin() then 'admin' when v_uid = d.claimant_id then 'claimant'
                 when v_uid = d.respondent_id then 'respondent' when v_uid = d.mediator_id then 'mediator'
                 else 'mediator_candidate' end,
    'assignment_id', (select a.id from public.mediator_assignments a
                      where a.dispute_id = p_dispute and a.mediator_id = v_uid and a.status = 'approved' limit 1),
    'doc', jsonb_build_object('id', l.id, 'version', l.version, 'title', l.title, 'body', l.body, 'is_placeholder', l.is_placeholder),
    'docs', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'kind', x.kind, 'version', x.version, 'title', x.title, 'body', x.body,
                    'is_placeholder', x.is_placeholder,
                    'accepted', exists (select 1 from public.consents c where c.user_id = v_uid and c.dispute_id = p_dispute and c.document_id = x.id)) order by x.ord), '[]'::jsonb)
               from (select l2.id, l2.kind, l2.version, l2.title, l2.body, l2.is_placeholder, 0 as ord
                       from public.legal_documents l2 where l2.id = d.agreement_document_id
                     union all
                     select l3.id, l3.kind, l3.version, l3.title, l3.body, l3.is_placeholder, k.position
                       from public.case_documents cd join public.legal_documents l3 on l3.id = cd.document_id join public.legal_kinds k on k.kind = l3.kind
                      where cd.dispute_id = p_dispute and (l3.kind <> 'authority' or v_uid in (d.claimant_id, d.respondent_id))) x));
end $$;

create or replace function public.arb_gate_info(p_arb uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare a public.arbitrations; l public.legal_documents; v_uid uuid := auth.uid();
begin
  if v_uid is null or not public.arb_is_member(p_arb) then return null; end if;
  select * into a from public.arbitrations where id = p_arb;
  select * into l from public.legal_documents where id = a.rules_document_id;
  return jsonb_build_object(
    'number', a.arb_number, 'status', a.status, 'outcome', a.outcome,
    'accepted', public.is_admin() or public.arb_has_rules(p_arb, v_uid),
    'role', case when public.is_admin() then 'admin' when v_uid = a.claimant_id then 'claimant' when v_uid = a.respondent_id then 'respondent'
                 when v_uid = a.arbitrator_id then 'arbitrator' else 'arbitrator_candidate' end,
    'assignment_id', (select s.id from public.arb_assignments s where s.arbitration_id = p_arb and s.arbitrator_id = v_uid and s.status = 'approved' limit 1),
    'doc', jsonb_build_object('id', l.id, 'version', l.version, 'title', l.title, 'body', l.body, 'is_placeholder', l.is_placeholder),
    'docs', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'kind', x.kind, 'version', x.version, 'title', x.title, 'body', x.body,
                    'is_placeholder', x.is_placeholder,
                    'accepted', exists (select 1 from public.consents c where c.user_id = v_uid and c.arbitration_id = p_arb and c.document_id = x.id)) order by x.ord), '[]'::jsonb)
               from (select l2.id, l2.kind, l2.version, l2.title, l2.body, l2.is_placeholder, 0 as ord
                       from public.legal_documents l2 where l2.id = a.rules_document_id
                     union all
                     select l3.id, l3.kind, l3.version, l3.title, l3.body, l3.is_placeholder, k.position
                       from public.case_documents cd join public.legal_documents l3 on l3.id = cd.document_id join public.legal_kinds k on k.kind = l3.kind
                      where cd.arbitration_id = p_arb and (l3.kind <> 'authority' or v_uid in (a.claimant_id, a.respondent_id))) x));
end $$;

-- ------------------------------------------------------------ opening a file: companies are stated, and the file freezes its documents
drop function public.create_dispute(text, text, text, numeric, text, text, text, text);
create or replace function public.create_dispute(
  p_title text, p_description text, p_type text, p_value numeric, p_email text, p_phone text,
  p_currency text default 'EGP', p_fee_currency text default null,
  p_claimant_company text default null, p_respondent_company text default null
) returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_email text; d public.disputes; v_token text; v_agreement uuid; v_q jsonb; v_cur text; v_fee text;
begin
  perform public.check_invite_quota(auth.uid());
  if v_uid is null then raise exception 'يجب تسجيل الدخول'; end if;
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

create or replace function public.propose_escalation(p_dispute uuid, p_title text, p_summary text, p_value numeric, p_prior_clause boolean default false, p_currency text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); d public.disputes; v_rules uuid; v_id uuid; v_resp uuid; v_q jsonb; v_cur text;
begin
  select * into d from public.disputes where id = p_dispute for update;
  if not found or (v_uid is distinct from d.claimant_id and v_uid is distinct from d.respondent_id) then raise exception 'غير مصرح'; end if;
  if not public.has_agreement(p_dispute, v_uid) then raise exception 'يجب قبول اتفاقية الوساطة أولًا'; end if;
  if not (d.status in ('active', 'settlement_draft') or (d.status = 'closed' and d.outcome = 'no_settlement')) then
    raise exception 'لا يُصعَّد إلى التحكيم إلا من وساطة جارية أو انتهت دون تسوية';
  end if;
  if exists (select 1 from public.arbitrations where source_dispute_id = p_dispute and status <> 'cancelled') then
    raise exception 'يوجد ملف تحكيم مرتبط بهذا النزاع';
  end if;
  if length(trim(coalesce(p_title, ''))) < 5 or length(trim(coalesce(p_summary, ''))) < 30 then
    raise exception 'اكتب عنوانًا وملخصًا للطلب (لا يُنقل شيء من ملف الوساطة تلقائيًا)';
  end if;
  if p_value is null or p_value <= 0 then raise exception 'قيمة النزاع غير صالحة'; end if;
  v_cur := upper(coalesce(nullif(trim(p_currency), ''), d.value_currency, 'EGP'));
  v_q := public.fx_quote(p_value, v_cur);
  perform public.assert_value_band((v_q ->> 'usd')::numeric);
  select id into v_rules from public.legal_documents where kind = 'arbitration_rules' and is_current;
  if v_rules is null then raise exception 'لا توجد قواعد تحكيم منشورة'; end if;
  v_resp := case when v_uid = d.claimant_id then d.respondent_id else d.claimant_id end;
  insert into public.arbitrations (source_dispute_id, title, summary, dispute_value_egp, prior_clause, claimant_id, respondent_id, created_by, rules_document_id,
                                   value_amount, value_currency, value_usd, fx_egp_per_unit, fx_egp_per_usd, fx_rate_date, fee_currency,
                                   claimant_company, respondent_company)
  values (p_dispute, trim(p_title), trim(p_summary), (v_q ->> 'egp')::numeric, coalesce(p_prior_clause, false), v_uid, v_resp, v_uid, v_rules,
          p_value, v_cur, (v_q ->> 'usd')::numeric, (v_q ->> 'egp_per_unit')::numeric, (v_q ->> 'egp_per_usd')::numeric, (v_q ->> 'rate_date')::date,
          coalesce(d.fee_currency, v_cur),
          case when v_uid = d.claimant_id then d.claimant_company else d.respondent_company end,
          case when v_uid = d.claimant_id then d.respondent_company else d.claimant_company end)
  returning id into v_id;
  insert into public.case_documents (arbitration_id, document_id)
  select v_id, l.id from public.legal_documents l where l.is_current and l.kind in ('confidentiality', 'authority');
  return v_id;
end $$;

revoke execute on function public.create_dispute(text, text, text, numeric, text, text, text, text, text, text) from public, anon, authenticated;
grant execute on function public.create_dispute(text, text, text, numeric, text, text, text, text, text, text) to authenticated;

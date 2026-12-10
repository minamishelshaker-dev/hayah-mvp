-- Migration 22: fee ledger (append-only). Records, per mediation file or arbitration file, either an explicit trial waiver or a bank transfer
-- received and recorded by the admin. There is NO online payment gateway: no card data and no provider keys are involved, and nothing here
-- collects money. A gateway, when one is contracted, would write to the same ledger.
create table public.fee_settlements (
  id uuid primary key default gen_random_uuid(),
  dispute_id uuid references public.disputes(id),
  arbitration_id uuid references public.arbitrations(id),
  stage text not null check (stage in ('mediation', 'arbitration')),
  method text not null check (method in ('waived_trial', 'bank_transfer')),
  due_usd numeric(15, 2) not null check (due_usd >= 0),          -- the stage fee as quoted when recorded (standard currency)
  paid_amount numeric(15, 2) check (paid_amount > 0),
  paid_currency text references public.fx_rates(currency),
  reference text,                                                 -- bank transfer reference
  note text,                                                      -- reason for a waiver; visible to the parties of the file
  recorded_by uuid not null default auth.uid() references public.profiles(id),
  recorded_at timestamptz not null default now(),
  check ((dispute_id is not null) <> (arbitration_id is not null)),
  check ((dispute_id is not null and stage = 'mediation') or (arbitration_id is not null and stage = 'arbitration')),
  check (method <> 'bank_transfer' or (paid_amount is not null and paid_currency is not null and length(trim(coalesce(reference, ''))) >= 3)),
  check (method <> 'waived_trial' or (paid_amount is null and length(trim(coalesce(note, ''))) >= 5))
);
create index fee_settlements_dispute on public.fee_settlements (dispute_id);
create index fee_settlements_arbitration on public.fee_settlements (arbitration_id);

create trigger audit_fee_settlements after insert or update or delete on public.fee_settlements
  for each row execute function public.audit_changes();

create or replace function public.fee_settlements_append_only() returns trigger
language plpgsql as $$ begin raise exception 'سجل الرسوم للإلحاق فقط ولا يقبل التعديل أو الحذف'; end $$;
create trigger fee_settlements_no_change before update or delete on public.fee_settlements
  for each row execute function public.fee_settlements_append_only();
create trigger fee_settlements_no_truncate before truncate on public.fee_settlements
  for each statement execute function public.fee_settlements_append_only();

alter table public.fee_settlements enable row level security;
create policy fee_settlements_read on public.fee_settlements for select to authenticated
  using (public.is_admin()
         or (dispute_id is not null and public.can_read_dispute(dispute_id))
         or (arbitration_id is not null and public.arb_can_read(arbitration_id)));
revoke all on public.fee_settlements from anon;
revoke insert, update, delete, truncate on public.fee_settlements from authenticated;

-- the only way in: an admin (with a second factor) records a waiver or a transfer
create or replace function public.record_fee_settlement(
  p_dispute uuid, p_arbitration uuid, p_method text, p_due_usd numeric,
  p_paid_amount numeric default null, p_paid_currency text default null, p_reference text default null, p_note text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_stage text; v_cur text := upper(nullif(trim(coalesce(p_paid_currency, '')), ''));
begin
  if not public.is_admin() then raise exception 'غير مصرح'; end if;
  perform public.require_mfa();
  if (p_dispute is null) = (p_arbitration is null) then raise exception 'حدّد ملفًا واحدًا: نزاع وساطة أو ملف تحكيم'; end if;
  if p_method not in ('waived_trial', 'bank_transfer') then raise exception 'طريقة التسوية غير صالحة'; end if;
  if p_due_usd is null or p_due_usd < 0 then raise exception 'المبلغ المستحق غير صالح'; end if;
  if p_dispute is not null then
    if not exists (select 1 from public.disputes where id = p_dispute) then raise exception 'الملف غير موجود'; end if;
    v_stage := 'mediation';
  else
    if not exists (select 1 from public.arbitrations where id = p_arbitration) then raise exception 'الملف غير موجود'; end if;
    v_stage := 'arbitration';
  end if;
  if p_method = 'bank_transfer' then
    if p_paid_amount is null or p_paid_amount <= 0 or v_cur is null or not exists (select 1 from public.fx_rates where currency = v_cur) then
      raise exception 'سجّل المبلغ المسدَّد وعملته المدعومة';
    end if;
    if length(trim(coalesce(p_reference, ''))) < 3 then raise exception 'اكتب مرجع الحوالة'; end if;
    insert into public.fee_settlements (dispute_id, arbitration_id, stage, method, due_usd, paid_amount, paid_currency, reference, note)
    values (p_dispute, p_arbitration, v_stage, p_method, p_due_usd, p_paid_amount, v_cur, trim(p_reference), nullif(trim(coalesce(p_note, '')), ''))
    returning id into v_id;
  else
    if length(trim(coalesce(p_note, ''))) < 5 then raise exception 'اكتب سبب الإعفاء'; end if;
    insert into public.fee_settlements (dispute_id, arbitration_id, stage, method, due_usd, note)
    values (p_dispute, p_arbitration, v_stage, p_method, p_due_usd, trim(p_note))
    returning id into v_id;
  end if;
  return v_id;
end $$;

revoke execute on function public.record_fee_settlement(uuid, uuid, text, numeric, numeric, text, text, text) from public, anon;
grant execute on function public.record_fee_settlement(uuid, uuid, text, numeric, numeric, text, text, text) to authenticated;

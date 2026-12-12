-- Migration 22: append-only fee ledger (trial waiver or recorded bank transfer; no online payment).
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned

\set radm e4000000-0000-0000-0000-000000000001
\set rcla e4000000-0000-0000-0000-000000000002
\set rres e4000000-0000-0000-0000-000000000003
\set rstr e4000000-0000-0000-0000-000000000004

select t.as_super();
insert into auth.users (id, email, raw_user_meta_data) values
 (:'radm'::uuid, 'radm@t.com', '{"full_name":"Admin R"}'), (:'rcla'::uuid, 'rcla@t.com', '{"full_name":"Claimant R"}'),
 (:'rres'::uuid, 'rres@t.com', '{"full_name":"Respondent R"}'), (:'rstr'::uuid, 'rstr@t.com', '{"full_name":"Stranger R"}');
update public.profiles set role = 'admin' where id = :'radm'::uuid;

select t.as_user(:'rcla'::uuid);
select t.accept_platform();
select t.ensure_platform();
select public.create_dispute('نزاع سجل الرسوم', 'وصف طويل للنزاع يتجاوز الخمسين حرفا حتى يكون صالحا للاختبار في قاعدة البيانات', 'commercial', 5000, 'rres@t.com', '', 'USD', 'USD', 'شركة المدعي للتجارة', 'شركة المدعى عليه للتوريد')->>'id' as d1 \gset
select t.as_super();
insert into public.arbitrations (title, summary, dispute_value_egp, claimant_id, respondent_id, created_by, rules_document_id)
select 'ملف تحكيم لسجل الرسوم', 'ملخص', 250000, :'rcla'::uuid, :'rres'::uuid, :'rcla'::uuid, (select id from public.legal_documents where kind = 'arbitration_rules' and is_current)
returning id as a1 \gset

-- ====================================================== A. who can write
select t.as_user(:'rcla'::uuid);
select t.fails(format('select public.record_fee_settlement(%L, null, ''waived_trial'', 250, null, null, null, ''إعفاء تجريبي'')', :'d1'), 'R1 a party cannot record a settlement', 'غير مصرح');
select t.fails(format('insert into public.fee_settlements (dispute_id, stage, method, due_usd, note, recorded_by) values (%L, ''mediation'', ''waived_trial'', 0, ''إعفاء تجريبي'', %L)', :'d1', :'rcla'), 'R2 nor insert a row directly', 'permission denied');
select t.as_user(:'radm'::uuid, 'aal1');
select t.fails(format('select public.record_fee_settlement(%L, null, ''waived_trial'', 250, null, null, null, ''إعفاء تجريبي'')', :'d1'), 'R3 an admin without a second factor cannot record');
select t.as_user(:'radm'::uuid);
select t.fails(format('select public.record_fee_settlement(%L, %L, ''waived_trial'', 250, null, null, null, ''إعفاء تجريبي'')', :'d1', :'a1'), 'R4 exactly one file must be named', 'ملفًا واحدًا');
select t.fails(format('select public.record_fee_settlement(%L, null, ''waived_trial'', 250, null, null, null, ''x'')', :'d1'), 'R5 a waiver needs a stated reason', 'سبب الإعفاء');
select t.fails(format('select public.record_fee_settlement(%L, null, ''bank_transfer'', 250, 250, ''USD'', null, null)', :'d1'), 'R6 a transfer needs its reference', 'مرجع الحوالة');
select t.fails(format('select public.record_fee_settlement(%L, null, ''bank_transfer'', 250, 250, ''JPY'', ''TR-1001'', null)', :'d1'), 'R7 a transfer needs a supported currency', 'عملته المدعومة');
select t.fails(format('select public.record_fee_settlement(%L, null, ''card'', 250)', :'d1'), 'R8 there is no card method', 'غير صالحة');

-- ====================================================== B. recording
select public.record_fee_settlement(:'d1'::uuid, null, 'waived_trial', 250, null, null, null, 'إعفاء لأغراض التجربة الأولى') as s1 \gset
select public.record_fee_settlement(null, :'a1'::uuid, 'bank_transfer', 22500, 1125000, 'egp', 'TR-2026-0001', null) as s2 \gset
select t.as_super();
select t.ok((select stage = 'mediation' and method = 'waived_trial' and paid_amount is null from public.fee_settlements where id = :'s1'::uuid), 'R9 a mediation waiver is recorded with the mediation stage and no payment');
select t.ok((select stage = 'arbitration' and paid_currency = 'EGP' and reference = 'TR-2026-0001' from public.fee_settlements where id = :'s2'::uuid), 'R10 an arbitration transfer is recorded with its currency (normalised) and reference');
select t.ok((select count(*) from public.audit_logs where entity_type = 'fee_settlements') = 2, 'R11 both records are in the audit trail');
select t.as_user(:'radm'::uuid);
select t.ok((public.verify_audit_chain()->>'ok')::boolean, 'R12 the audit chain is still intact');
select t.as_super();

-- ====================================================== C. append-only
select t.fails(format('update public.fee_settlements set due_usd = 1 where id = %L', :'s1'), 'R13 a record cannot be changed', 'للإلحاق فقط');
select t.fails(format('delete from public.fee_settlements where id = %L', :'s1'), 'R14 nor deleted', 'للإلحاق فقط');
select t.fails('truncate public.fee_settlements', 'R15 nor truncated', 'للإلحاق فقط');

-- ====================================================== D. who can read
select t.as_user(:'radm'::uuid);
select t.ok((select count(*) from public.fee_settlements) = 2, 'R16 the admin reads the ledger');
select t.as_user(:'rstr'::uuid);
select t.ok((select count(*) from public.fee_settlements) = 0, 'R17 a stranger reads nothing');

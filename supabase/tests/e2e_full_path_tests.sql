-- End-to-end: ONE continuous path per scenario, from sign-up to the final signed document, using only the public functions
-- (and the server-only wrappers through the t.* helpers, exactly as the app's server would call them).
--   Scenario A: sign-up -> platform consent -> dispute -> invitation -> mediator -> session -> document -> settlement -> two signatures -> record -> public verification.
--   Scenario B: sign-up -> dispute -> mediator -> no settlement -> escalation -> rules -> agreement signed on the platform -> arbitrator
--               (independence declaration) -> timetable -> statements + exhibit -> hearing -> proceedings closed -> award drafted -> award signed (aal2) -> closed.
-- Needs helpers.sql. Own accounts.
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned

\set eadm ee000000-0000-0000-0000-000000000001
\set emed ee000000-0000-0000-0000-000000000002
\set earb ee000000-0000-0000-0000-000000000003
\set ecla ee000000-0000-0000-0000-000000000004
\set eres ee000000-0000-0000-0000-000000000005
\set estr ee000000-0000-0000-0000-000000000006

-- ================================================================ 0. sign-up (what the browser does through Supabase Auth)
select t.as_super();
insert into auth.users (id, email, raw_user_meta_data) values
 (:'eadm'::uuid, 'eadm@t.com', '{"full_name":"Admin E"}'),
 (:'emed'::uuid, 'emed@t.com', '{"full_name":"Mediator E","requested_role":"mediator"}'),
 (:'earb'::uuid, 'earb@t.com', '{"full_name":"Arbitrator E","requested_role":"arbitrator"}'),
 (:'ecla'::uuid, 'ecla@t.com', '{"full_name":"Claimant Co","role":"admin"}'),
 (:'eres'::uuid, 'eres@t.com', '{"full_name":"Respondent Co"}'),
 (:'estr'::uuid, 'estr@t.com', '{"full_name":"Stranger E"}');
select t.ok((select count(*) from public.profiles where id in (:'eadm'::uuid, :'emed'::uuid, :'earb'::uuid, :'ecla'::uuid, :'eres'::uuid, :'estr'::uuid) and role = 'party') = 6,
  'E0.1 six sign-ups; none holds a privileged role (even when the metadata asks for admin, mediator or arbitrator)');
-- the admin vets the neutrals (done by hand in the MVP)
update public.profiles set role = 'admin' where id = :'eadm'::uuid;
update public.profiles set role = 'mediator', kyc_status = 'verified' where id = :'emed'::uuid;
update public.profiles set role = 'arbitrator', kyc_status = 'verified', phone = '01111111111' where id = :'earb'::uuid;

select t.as_user(:'ecla'::uuid);
select t.ok(not public.has_platform_consent(), 'E0.2 a new account has accepted nothing yet');
select t.fails($$select public.create_dispute('نزاع قبل الموافقة', 'وصف طويل للنزاع يتجاوز الخمسين حرفا حتى يكون صالحا للاختبار في قاعدة البيانات', 'commercial', 20000, 'eres@t.com', '', 'USD', 'USD', 'شركة المدعي', 'شركة المدعى عليه')$$,
  'E0.2b no dispute can be opened before the registration documents are accepted, even by calling the function directly (G-21, migration 25)', 'يجب قبول وثائق استخدام المنصة');
select t.accept_platform();
select t.ok(public.has_platform_consent(), 'E0.3 accepting the registration documents is recorded');
select t.as_user(:'eres'::uuid); select t.accept_platform();
select t.as_user(:'emed'::uuid); select t.accept_platform();
select t.as_user(:'earb'::uuid); select t.accept_platform();

-- ======================================================================== A. mediation that ends in a signed settlement
select t.as_user(:'ecla'::uuid);
select public.create_dispute('توريد معدات - تسوية', 'وصف طويل للنزاع يتجاوز الخمسين حرفا حتى يكون صالحا للاختبار في قاعدة البيانات', 'commercial', 20000, 'eres@t.com', '0100', 'USD', 'USD', 'شركة المدعي للتجارة', 'شركة المدعى عليه للتوريد')::text as ra \gset
select (:'ra'::jsonb)->>'id' as da \gset
select (:'ra'::jsonb)->>'token' as ta \gset
select (public.dispute_gate_info(:'da'::uuid))->'doc'->>'id' as agr \gset
select t.ok((select status from public.disputes where id = :'da'::uuid) is null, 'EA1 the claimant cannot read the file until he accepts its mediation agreement (read gate)');
select t.accept_legal(:'agr'::uuid, :'da'::uuid, '1.1.1.1', 'ua');
select t.ok((select status from public.disputes where id = :'da'::uuid) = 'invited', 'EA2 after accepting, the file is read and waits for the respondent');

select t.as_user(:'estr'::uuid);
select t.fails(format('select public.accept_invitation(%L)', :'ta'), 'EA3 a different account cannot use the invitation', 'بريد إلكتروني آخر');
select t.as_user(:'eres'::uuid);
select public.accept_invitation(:'ta');
select t.accept_legal(:'agr'::uuid, :'da'::uuid, '2.2.2.2', 'ua');
select t.ok((select status from public.disputes where id = :'da'::uuid) = 'accepted', 'EA4 both parties accepted: the file is "accepted" and waits for a mediator');

select t.as_user(:'ecla'::uuid);
select public.propose_mediator(:'da'::uuid, :'emed'::uuid);
select t.ok((select status from public.disputes where id = :'da'::uuid) = 'mediator_selection', 'EA4b proposing a mediator moves the file to mediator selection');
select t.as_user(:'eres'::uuid);
select public.party_respond_mediator((select id from public.mediator_assignments where dispute_id = :'da'::uuid and status = 'proposed'), true);
select t.as_user(:'emed'::uuid);
select t.accept_legal(:'agr'::uuid, :'da'::uuid, '3.3.3.3', 'ua');
select public.mediator_respond((select id from public.mediator_assignments where dispute_id = :'da'::uuid and status = 'approved'), true);
select t.ok((select status from public.disputes where id = :'da'::uuid) = 'active', 'EA5 the mediator accepts: the file is active');

select public.schedule_session(:'da'::uuid, now() + interval '1 day', 60);
select t.as_user(:'ecla'::uuid);
select t.put_object(:'da' || '/contract');
select t.register_document(:'da'::uuid, 'contract.pdf', :'da' || '/contract', 'application/pdf', 1000, repeat('a', 64), 'contract');
select t.ok((select count(*) from public.sessions where dispute_id = :'da'::uuid) = 1 and (select count(*) from public.documents where dispute_id = :'da'::uuid) = 1, 'EA6 a session is scheduled and the contract is registered with its SHA-256');

select t.as_user(:'emed'::uuid);
select public.save_settlement(:'da'::uuid, 'اتفاق تسوية: يلتزم الطرف الثاني بسداد مبلغ عشرين ألف دولار خلال ثلاثين يوما من تاريخ هذا الاتفاق.');
select public.submit_settlement(:'da'::uuid);
select t.as_user(:'ecla'::uuid);
select t.sign_settlement(:'da'::uuid, '1.1.1.1', 'ua');
select t.ok((select status from public.disputes where id = :'da'::uuid) <> 'signed', 'EA7 one signature does not complete the settlement');
select t.as_user(:'eres'::uuid);
select t.sign_settlement(:'da'::uuid, '2.2.2.2', 'ua');
select t.ok((select status from public.disputes where id = :'da'::uuid) = 'signed' and (select status from public.settlements where dispute_id = :'da'::uuid) = 'signed', 'EA8 the second signature completes the settlement');

select t.as_user(:'ecla'::uuid);
select public.issue_dispute_record(:'da'::uuid) as rid \gset
select record_hash as rh, record::text as rec from public.record_exports where id = :'rid'::uuid \gset
select t.as_anon();
select t.ok((public.verify_record(:'rh', null)->>'found')::boolean and (public.verify_record(null, :'rec'::jsonb)->>'found')::boolean, 'EA9 anyone can verify the signed record, by hash and by full JSON');
select t.ok(not (public.verify_record(null, jsonb_set(:'rec'::jsonb, '{data,dispute,title}', '"مزوّر"'))->>'found')::boolean, 'EA10 an edited record fails verification');

-- ============================================ B. mediation without a settlement, then arbitration down to a signed award
select t.as_user(:'ecla'::uuid);
select public.create_dispute('توريد معدات - تحكيم', 'وصف طويل للنزاع يتجاوز الخمسين حرفا حتى يكون صالحا للاختبار في قاعدة البيانات', 'commercial', 30000, 'eres@t.com', '0100', 'USD', 'USD', 'شركة المدعي للتجارة', 'شركة المدعى عليه للتوريد')::text as rb \gset
select (:'rb'::jsonb)->>'id' as db \gset
select (:'rb'::jsonb)->>'token' as tb \gset
select (public.dispute_gate_info(:'db'::uuid))->'doc'->>'id' as agrb \gset
select t.accept_legal(:'agrb'::uuid, :'db'::uuid, '1.1.1.1', 'ua');
select t.as_user(:'eres'::uuid);
select public.accept_invitation(:'tb');
select t.accept_legal(:'agrb'::uuid, :'db'::uuid, '2.2.2.2', 'ua');
select t.as_user(:'ecla'::uuid);
select public.propose_mediator(:'db'::uuid, :'emed'::uuid);
select t.as_user(:'eres'::uuid);
select public.party_respond_mediator((select id from public.mediator_assignments where dispute_id = :'db'::uuid and status = 'proposed'), true);
select t.as_user(:'emed'::uuid);
select t.accept_legal(:'agrb'::uuid, :'db'::uuid, '3.3.3.3', 'ua');
select public.mediator_respond((select id from public.mediator_assignments where dispute_id = :'db'::uuid and status = 'approved'), true);
select public.schedule_session(:'db'::uuid, now() + interval '1 day', 60);
select t.ok((select status from public.disputes where id = :'db'::uuid) = 'active', 'EB1 mediation runs (active, session scheduled) and ends without a settlement');

-- escalation: a new, consensual arbitration file
select t.as_user(:'ecla'::uuid);
select public.propose_escalation(:'db'::uuid, 'ملف تحكيم توريد المعدات', repeat('ملخص الطلب ', 6), 30000, false, 'USD') as arb \gset
select t.ok((select count(*) from public.arbitrations where id = :'arb'::uuid) = 0, 'EB2 the claimant cannot read the new arbitration file until he accepts its rules (read gate)');
select t.accept_rules(:'arb'::uuid);
select t.ok((select status from public.arbitrations where id = :'arb'::uuid) = 'proposed', 'EB2b after accepting the rules the claimant reads it: the claimant proposed arbitration: a new arbitration file in status "proposed" (not a continuation of the mediation)');
select t.as_user(:'eres'::uuid);
select t.accept_rules(:'arb'::uuid);
select public.respond_escalation(:'arb'::uuid, true);
select t.ok((select status from public.arbitrations where id = :'arb'::uuid) = 'agreement', 'EB3 the respondent accepts the arbitration rules and the proposal: the file is at the agreement stage');

-- the arbitration agreement is drafted, opened and signed on the platform, bound to the text hash
select t.as_user(:'ecla'::uuid);
select public.save_arb_agreement(:'arb'::uuid, 'اتفاق تحكيم. موضوع النزاع: عقد توريد معدات رقم 5. ' || repeat('نص الاتفاق وشروطه وأحكامه. ', 12));
select public.open_arb_agreement(:'arb'::uuid);
select body_hash as ah from public.arb_agreements where arbitration_id = :'arb'::uuid \gset
select t.sign_arb_agreement(:'arb'::uuid, :'ah', '1.1.1.1', 'ua');
select t.ok((select status from public.arbitrations where id = :'arb'::uuid) = 'agreement', 'EB4 one signature does not close the agreement stage');
select t.as_user(:'eres'::uuid);
select t.sign_arb_agreement(:'arb'::uuid, :'ah', '2.2.2.2', 'ua');
select t.as_super();
select t.ok((select status from public.arbitrations where id = :'arb'::uuid) = 'selection' and (select status = 'signed' and signed_record is not null from public.arb_agreements where arbitration_id = :'arb'::uuid), 'EB5 both signed: the agreement is frozen and the file moves to arbitrator selection');
select t.attach_arb_signature('agreement', :'arb'::uuid, 'c2ln', 'k1');

-- arbitrator by agreement, with the independence declaration
select t.as_user(:'ecla'::uuid);
select public.propose_arbitrator(:'arb'::uuid, :'earb'::uuid);
select t.as_user(:'eres'::uuid);
select public.party_respond_arbitrator((select id from public.arb_assignments where arbitration_id = :'arb'::uuid and status = 'proposed'), true);
select t.as_user(:'earb'::uuid);
select t.accept_rules(:'arb'::uuid);
select public.arbitrator_respond((select id from public.arb_assignments where arbitration_id = :'arb'::uuid and status = 'approved'), true, repeat('أقرّ باستقلالي وحيادي التام تجاه الطرفين. ', 2));
select t.ok((select status from public.arbitrations where id = :'arb'::uuid) = 'active' and (select arbitrator_id from public.arbitrations where id = :'arb'::uuid) = :'earb'::uuid, 'EB6 the arbitrator accepts with a written independence declaration: the file is active');
select t.as_user(:'ecla'::uuid);
select t.ok(jsonb_array_length(public.arb_disclosures(:'arb'::uuid)) = 1, 'EB7 the parties can read the independence declaration');

-- procedure: timetable, statements, an exhibit, a hearing
select t.as_user(:'earb'::uuid);
select public.set_arb_step(:'arb'::uuid, 'statement_of_claim', 'claimant', now() + interval '2 days', 'مذكرة الدعوى') as s1 \gset
select public.set_arb_step(:'arb'::uuid, 'statement_of_defence', 'respondent', now() + interval '4 days') as s2 \gset
select t.as_user(:'ecla'::uuid);
select public.submit_arb_statement(:'s1'::uuid, 'يطالب المدعي بثمن المعدات الموردة وفق العقد المرفق وبالتعويض المناسب.');
select t.as_user(:'eres'::uuid);
select t.put_object(:'arb' || '/exhibit-r1.pdf');
select t.register_arb_document(:'arb'::uuid, 'مستند المدعى عليه.pdf', :'arb' || '/exhibit-r1.pdf', 'application/pdf', 2048, repeat('f', 64), 'exhibit') as rdoc \gset
select public.submit_arb_statement(:'s2'::uuid, 'ردّ المدعى عليه على الدعوى مع مستند مرفق.', array[:'rdoc'::uuid]);
select t.as_user(:'estr'::uuid);
select t.ok((select count(*) from public.arb_submissions) = 0 and (select count(*) from public.arbitrations) = 0, 'EB8 an outsider sees neither the statements nor the file');
select t.as_user(:'earb'::uuid);
select public.schedule_arb_hearing(:'arb'::uuid, now() + interval '3 days', 120);
select t.ok((select count(*) from public.arb_submissions where arbitration_id = :'arb'::uuid) = 2 and (select count(*) from public.arb_hearings where arbitration_id = :'arb'::uuid) = 1, 'EB9 two statements (one with an exhibit) and a hearing are on file');

-- deliberation and the award signed on the platform (needs the second factor)
select public.close_proceedings(:'arb'::uuid);
select t.ok((select status from public.arbitrations where id = :'arb'::uuid) = 'deliberation', 'EB10 closing the proceedings moves the file to deliberation');
select public.save_award_draft(:'arb'::uuid, 'حكم التحكيم. حكمت الهيئة بإلزام المدعى عليه بأداء المبلغ المطالب به للمدعي، وذلك للأسباب الواردة في هذا الحكم المسبَّب. ' || repeat('أسباب الحكم والمنطوق. ', 10));
select draft_hash as wh from public.arb_awards where arbitration_id = :'arb'::uuid \gset
select t.as_user(:'earb'::uuid, 'aal1');
select t.fails(format('select t.sign_award(%L, %L, (now() at time zone ''Africa/Cairo'')::date, ''3.3.3.3'', ''ua'')', :'arb', :'wh'), 'EB11 signing the award without the second factor is refused', 'بخطوتين');
select t.as_user(:'earb'::uuid);
select t.sign_award(:'arb'::uuid, :'wh', (now() at time zone 'Africa/Cairo')::date, '3.3.3.3', 'ua');
select t.as_super();
select t.ok((select status = 'closed' and outcome = 'award_issued' and closed_by = :'earb'::uuid from public.arbitrations where id = :'arb'::uuid), 'EB12 signing the award closes the file with the outcome "award issued"');
select t.ok((select status = 'issued' and signing_mode = 'platform' and signer_aal = 'aal2' and signed_record->>'award_text_sha256' = draft_hash and position('3.3.3.3' in signed_record::text) = 0 from public.arb_awards where arbitration_id = :'arb'::uuid), 'EB13 the award is issued, frozen with its text hash, and carries no IP address');
select t.attach_arb_signature('award', :'arb'::uuid, 'c2ln', 'k1');
select t.as_user(:'ecla'::uuid);
select t.ok((select count(*) from public.arb_awards where status = 'issued') = 1 and (select platform_signature from public.arb_awards where arbitration_id = :'arb'::uuid) = 'c2ln', 'EB14 the claimant reads the issued award and the platform signature');
select t.as_user(:'estr'::uuid);
select t.ok((select count(*) from public.arb_awards) = 0, 'EB15 an outsider reads no award');

-- ==================================================== C. what the whole run left behind
select t.as_super();
select t.ok((select count(*) from public.audit_logs where position('حكمت الهيئة' in coalesce(new_state::text, '') || coalesce(previous_state::text, '')) > 0
                                                         or position('يطالب المدعي بثمن' in coalesce(new_state::text, '') || coalesce(previous_state::text, '')) > 0) = 0, 'EC1 neither the award text nor a statement text entered the audit log');
select t.ok((select count(*) from public.audit_logs where event_type = 'settlement_signatures.INSERT' and new_state->>'dispute_id' = :'da') = 2
        and (select count(*) from public.audit_logs where event_type = 'arb_agreement_signatures.INSERT' and new_state->>'arbitration_id' = :'arb') = 2
        and (select count(*) from public.audit_logs where event_type = 'arb_awards.UPDATE' and new_state->>'arbitration_id' = :'arb') > 0, 'EC2 the signing steps of this run are in the audit log: 2 settlement signatures, 2 agreement signatures, the award issue');
select t.as_user(:'eadm'::uuid);
select t.ok((public.verify_audit_chain()->>'ok')::boolean, 'EC3 the audit chain verifies after both complete runs');

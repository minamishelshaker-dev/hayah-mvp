-- Migration 19: documents accepted inside a file (confidentiality, authority, mediation rules), role-aware gates, frozen versions.
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned

\set pcla e3000000-0000-0000-0000-000000000001
\set pres e3000000-0000-0000-0000-000000000002
\set pmed e3000000-0000-0000-0000-000000000003
\set parb e3000000-0000-0000-0000-000000000004
\set pstr e3000000-0000-0000-0000-000000000005
\set padm e3000000-0000-0000-0000-000000000006

select t.as_super();
insert into auth.users (id, email, raw_user_meta_data) values
 (:'pcla'::uuid, 'pcla@t.com', '{"full_name":"Claimant P"}'), (:'pres'::uuid, 'pres@t.com', '{"full_name":"Respondent P"}'),
 (:'pmed'::uuid, 'pmed@t.com', '{"full_name":"Mediator P"}'), (:'parb'::uuid, 'parb@t.com', '{"full_name":"Arbitrator P"}'),
 (:'pstr'::uuid, 'pstr@t.com', '{"full_name":"Stranger P"}'), (:'padm'::uuid, 'padm@t.com', '{"full_name":"Admin P"}');
update public.profiles set role = 'admin' where id = :'padm'::uuid;
update public.profiles set role = 'mediator', kyc_status = 'verified' where id = :'pmed'::uuid;
update public.profiles set role = 'arbitrator', kyc_status = 'verified', phone = '01444444444' where id = :'parb'::uuid;

-- ====================================================== A. opening a mediation file freezes its documents
select t.as_user(:'pcla'::uuid);
select t.accept_platform();
select t.ensure_platform();
select public.create_dispute('نزاع الوثائق الإضافية', 'وصف طويل للنزاع يتجاوز الخمسين حرفا حتى يكون صالحا للاختبار في قاعدة البيانات', 'commercial', 5000, 'pres@t.com', '', 'USD', 'USD', 'شركة المدعي للتجارة', 'شركة المدعى عليه للتوريد')->>'id' as d1 \gset
select t.as_super();
select t.ok((select count(*) from public.case_documents where dispute_id = :'d1'::uuid) = 3
        and (select count(*) from public.case_documents cd join public.legal_documents l on l.id = cd.document_id where cd.dispute_id = :'d1'::uuid and l.kind in ('mediation_rules', 'confidentiality', 'authority')) = 3,
            'C1 a new mediation file freezes three more documents: the rules, the confidentiality agreement, the authority acknowledgment');
select t.ok((select claimant_company from public.disputes where id = :'d1'::uuid) = 'شركة المدعي للتجارة' and (select respondent_company from public.disputes where id = :'d1'::uuid) = 'شركة المدعى عليه للتوريد', 'C2 the two companies are recorded');
select t.as_user(:'pcla'::uuid);
select t.ensure_platform();
select t.fails($$select public.create_dispute('ن', 'وصف طويل للنزاع يتجاوز الخمسين حرفا حتى يكون صالحا للاختبار في قاعدة البيانات', 'commercial', 5000, 'x@y.com', '', 'USD', 'USD', 'ش', 'شركة')$$, 'C3 a one-letter company name is refused', 'اسم الشركة');

-- ====================================================== B. the gate asks for every document, one by one
select t.as_super();
select agreement_document_id as main from public.disputes where id = :'d1'::uuid \gset
select id as doc_rules from public.legal_documents l where l.kind = 'mediation_rules' and l.id in (select document_id from public.case_documents where dispute_id = :'d1'::uuid) \gset
select id as doc_conf from public.legal_documents l where l.kind = 'confidentiality' and l.id in (select document_id from public.case_documents where dispute_id = :'d1'::uuid) \gset
select id as doc_auth from public.legal_documents l where l.kind = 'authority' and l.id in (select document_id from public.case_documents where dispute_id = :'d1'::uuid) \gset
select t.as_user(:'pcla'::uuid);
select t.ok(jsonb_array_length(public.dispute_gate_info(:'d1'::uuid)->'docs') = 4 and (public.dispute_gate_info(:'d1'::uuid)->'docs'->0->>'kind') = 'mediation_agreement', 'C4 the claimant is shown four documents, the agreement first');
select t.ok(not (public.dispute_gate_info(:'d1'::uuid)->>'accepted')::boolean, 'C5 nothing is accepted yet');
select t.as_service();
select public.accept_legal_srv(:'pcla'::uuid, 'aal2', :'main'::uuid, :'d1'::uuid, 'ip', 'ua');
select t.as_user(:'pcla'::uuid);
select t.ok(not public.has_agreement(:'d1'::uuid, :'pcla'::uuid), 'C6 accepting only the agreement is not enough any more');
select t.as_service();
select public.accept_legal_srv(:'pcla'::uuid, 'aal2', :'doc_rules'::uuid, :'d1'::uuid, 'ip', 'ua');
select public.accept_legal_srv(:'pcla'::uuid, 'aal2', :'doc_conf'::uuid, :'d1'::uuid, 'ip', 'ua');
select t.as_user(:'pcla'::uuid);
select t.ok(not public.has_agreement(:'d1'::uuid, :'pcla'::uuid), 'C7 still not enough without the authority acknowledgment');
select t.as_service();
select public.accept_legal_srv(:'pcla'::uuid, 'aal2', :'doc_auth'::uuid, :'d1'::uuid, 'ip', 'ua');
select t.as_user(:'pcla'::uuid);
select t.ok(public.has_agreement(:'d1'::uuid, :'pcla'::uuid), 'C8 all four accepted: the file opens');
select t.ok((select count(*) from jsonb_array_elements(public.dispute_gate_info(:'d1'::uuid)->'docs') e where (e->>'accepted')::boolean) = 4, 'C9 the screen shows every document as accepted');

-- ====================================================== C. who may accept what
select t.as_service();
select t.fails(format('select public.accept_legal_srv(%L, ''aal2'', %L, %L, ''ip'', ''ua'')', :'pstr', :'doc_conf', :'d1'), 'C10 an outsider cannot accept a document of this file', 'غير مصرح');
select t.as_user(:'padm'::uuid);
select t.as_service();
select t.fails(format('select public.accept_legal_srv(%L, ''aal2'', %L, %L, ''ip'', ''ua'')', :'padm', :'doc_conf', :'d1'), 'C11 the admin cannot accept for a file either', 'غير مصرح');
-- a newer version published later does not belong to the file
select t.as_user(:'padm'::uuid);
select public.publish_legal_document('confidentiality', 'اتفاق السرية', 'نسخة أحدث من اتفاق السرية تتضمن تفاصيل كافية للاختبار فقط.');
select t.as_service();
select id as doc_conf2 from public.legal_documents where kind = 'confidentiality' and is_current \gset
select t.fails(format('select public.accept_legal_srv(%L, ''aal2'', %L, %L, ''ip'', ''ua'')', :'pcla', :'doc_conf2', :'d1'), 'C12 a version published after the file was opened is not part of it', 'لا تخص هذا النزاع');
select t.as_user(:'pcla'::uuid);
select t.ok(public.has_agreement(:'d1'::uuid, :'pcla'::uuid), 'C13 and it does not take access away from the file');

-- ====================================================== D. mediator and arbitrator are not asked for the authority acknowledgment
select t.make_active(:'pcla'::uuid, :'pres'::uuid, :'pmed'::uuid, 'pres@t.com') as d2 \gset
select t.as_user(:'pmed'::uuid);
select t.ok(jsonb_array_length(public.dispute_gate_info(:'d2'::uuid)->'docs') = 3 and not exists (select 1 from jsonb_array_elements(public.dispute_gate_info(:'d2'::uuid)->'docs') e where e->>'kind' = 'authority'),
            'C14 the mediator sees three documents and no authority acknowledgment');
select t.ok(public.has_agreement(:'d2'::uuid, :'pmed'::uuid), 'C15 the mediator is a full member once the three are accepted');
select t.as_super();
select id as d2_auth from public.legal_documents where kind = 'authority' and id in (select document_id from public.case_documents where dispute_id = :'d2'::uuid) \gset
select t.as_service();
select t.fails(format('select public.accept_legal_srv(%L, ''aal2'', %L, %L, ''ip'', ''ua'')', :'pmed', :'d2_auth', :'d2'), 'C16 the mediator cannot accept the authority acknowledgment', 'خاص بطرفي النزاع');

-- ====================================================== E. arbitration files
select t.make_arb(:'pcla'::uuid, :'pres'::uuid, :'pmed'::uuid, :'parb'::uuid, 'pres@t.com', 'selection') as a1 \gset
select t.as_super();
select t.ok((select count(*) from public.case_documents where arbitration_id = :'a1'::uuid) = 2
        and not exists (select 1 from public.case_documents cd join public.legal_documents l on l.id = cd.document_id where cd.arbitration_id = :'a1'::uuid and l.kind not in ('confidentiality', 'authority')),
            'C17 an arbitration file freezes the confidentiality agreement and the authority acknowledgment');
select t.as_user(:'pcla'::uuid);
select t.ok(jsonb_array_length(public.arb_gate_info(:'a1'::uuid)->'docs') = 3 and (public.arb_gate_info(:'a1'::uuid)->'docs'->0->>'kind') = 'arbitration_rules', 'C18 the party sees the rules and the two others');
select t.ok(public.arb_has_rules(:'a1'::uuid, :'pcla'::uuid), 'C19 and has accepted all three (helper)');
-- raw acceptance of the rules alone is not enough for a fresh file
select t.as_super();
select rules_document_id as rules_doc from public.arbitrations where id = :'a1'::uuid \gset
delete from public.consents where arbitration_id = :'a1'::uuid and user_id = :'pcla'::uuid and document_id <> :'rules_doc'::uuid;
select t.as_user(:'pcla'::uuid);
select t.ok(not public.arb_has_rules(:'a1'::uuid, :'pcla'::uuid), 'C20 the rules alone are not enough once the two other documents are missing');

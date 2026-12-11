-- Migration 24: performance hardening flagged by the Supabase advisor (no behaviour change).
-- 1) RLS policies re-evaluated auth.uid() per row: wrap it in a scalar subquery (same predicates).
-- 2) Foreign keys without a covering index: add one (create index if not exists; tables are small, so no lock concern).
-- No policy gains or loses access; tests/perf_tests.sql asserts the structure and the existing suites assert behaviour.

-- Same predicates as before; only `auth.uid()` becomes `(select auth.uid())` so Postgres evaluates it once per query, not per row.
alter policy arb_confirmations_select on public.arb_agreement_confirmations
  using (((user_id = (select auth.uid())) or is_admin()));
alter policy arb_agreement_signatures_select on public.arb_agreement_signatures
  using (((user_id = (select auth.uid())) or is_admin()));
alter policy arb_awards_select on public.arb_awards
  using ((((status = 'draft'::text) and (exists (select 1 from public.arbitrations a where ((a.id = arb_awards.arbitration_id) and (a.arbitrator_id = (select auth.uid()))))) and mfa_satisfied()) or ((status = 'issued'::text) and arb_can_read(arbitration_id))));
alter policy arb_choices_select on public.arb_nomination_choices
  using (((party_id = (select auth.uid())) or is_admin()));
alter policy consents_select on public.consents
  using (((user_id = (select auth.uid())) or is_admin()));
alter policy invitations_select on public.invitations
  using ((is_admin() or (exists (select 1 from public.disputes d where ((d.id = invitations.dispute_id) and (d.created_by = (select auth.uid())))))));
alter policy mediator_profiles_select on public.mediator_profiles
  using (((id = (select auth.uid())) or is_admin()));
alter policy mediator_profiles_update on public.mediator_profiles
  using (((id = (select auth.uid())) or is_admin()))
  with check (((id = (select auth.uid())) or is_admin()));
alter policy profiles_select on public.profiles
  using (((id = (select auth.uid())) or is_admin()));
alter policy profiles_update on public.profiles
  using (((id = (select auth.uid())) or is_admin()))
  with check (((id = (select auth.uid())) or is_admin()));
alter policy record_exports_select on public.record_exports
  using (((exported_by = (select auth.uid())) or is_admin()));
alter policy signatures_select on public.settlement_signatures
  using (((user_id = (select auth.uid())) or is_admin()));

create index if not exists idx_arb_agreement_confirmations_document_id on public.arb_agreement_confirmations (document_id);
create index if not exists idx_arb_agreement_confirmations_user_id on public.arb_agreement_confirmations (user_id);
create index if not exists idx_arb_agreement_signatures_arbitration_id on public.arb_agreement_signatures (arbitration_id);
create index if not exists idx_arb_agreement_signatures_user_id on public.arb_agreement_signatures (user_id);
create index if not exists idx_arb_agreements_created_by on public.arb_agreements (created_by);
create index if not exists idx_arb_appointment_acks_arbitration_id on public.arb_appointment_acks (arbitration_id);
create index if not exists idx_arb_appointment_acks_party_id on public.arb_appointment_acks (party_id);
create index if not exists idx_arb_assignments_arbitration_id on public.arb_assignments (arbitration_id);
create index if not exists idx_arb_assignments_arbitrator_id on public.arb_assignments (arbitrator_id);
create index if not exists idx_arb_assignments_proposed_by on public.arb_assignments (proposed_by);
create index if not exists idx_arb_awards_created_by on public.arb_awards (created_by);
create index if not exists idx_arb_awards_signed_document_id on public.arb_awards (signed_document_id);
create index if not exists idx_arb_challenges_arbitrator_id on public.arb_challenges (arbitrator_id);
create index if not exists idx_arb_challenges_challenger_id on public.arb_challenges (challenger_id);
create index if not exists idx_arb_documents_arbitration_id on public.arb_documents (arbitration_id);
create index if not exists idx_arb_documents_uploaded_by on public.arb_documents (uploaded_by);
create index if not exists idx_arb_nomination_choices_arbitration_id on public.arb_nomination_choices (arbitration_id);
create index if not exists idx_arb_nomination_choices_choice on public.arb_nomination_choices (choice);
create index if not exists idx_arb_nomination_choices_party_id on public.arb_nomination_choices (party_id);
create index if not exists idx_arb_nominations_requested_by on public.arb_nominations (requested_by);
create index if not exists idx_arb_steps_created_by on public.arb_steps (created_by);
create index if not exists idx_arb_submissions_arbitration_id on public.arb_submissions (arbitration_id);
create index if not exists idx_arb_submissions_submitted_by on public.arb_submissions (submitted_by);
create index if not exists idx_arbitrations_arbitrator_id on public.arbitrations (arbitrator_id);
create index if not exists idx_arbitrations_claimant_id on public.arbitrations (claimant_id);
create index if not exists idx_arbitrations_closed_by on public.arbitrations (closed_by);
create index if not exists idx_arbitrations_created_by on public.arbitrations (created_by);
create index if not exists idx_arbitrations_respondent_id on public.arbitrations (respondent_id);
create index if not exists idx_arbitrations_rules_document_id on public.arbitrations (rules_document_id);
create index if not exists idx_case_documents_document_id on public.case_documents (document_id);
create index if not exists idx_consents_arbitration_id on public.consents (arbitration_id);
create index if not exists idx_consents_document_id on public.consents (document_id);
create index if not exists idx_disputes_agreement_document_id on public.disputes (agreement_document_id);
create index if not exists idx_disputes_claimant_id on public.disputes (claimant_id);
create index if not exists idx_disputes_closed_by on public.disputes (closed_by);
create index if not exists idx_disputes_created_by on public.disputes (created_by);
create index if not exists idx_disputes_mediator_id on public.disputes (mediator_id);
create index if not exists idx_disputes_respondent_id on public.disputes (respondent_id);
create index if not exists idx_documents_uploaded_by on public.documents (uploaded_by);
create index if not exists idx_fee_settlements_paid_currency on public.fee_settlements (paid_currency);
create index if not exists idx_fee_settlements_recorded_by on public.fee_settlements (recorded_by);
create index if not exists idx_fx_rates_updated_by on public.fx_rates (updated_by);
create index if not exists idx_invitations_dispute_id on public.invitations (dispute_id);
create index if not exists idx_legal_documents_created_by on public.legal_documents (created_by);
create index if not exists idx_mediator_assignments_dispute_id on public.mediator_assignments (dispute_id);
create index if not exists idx_mediator_assignments_mediator_id on public.mediator_assignments (mediator_id);
create index if not exists idx_mediator_assignments_proposed_by on public.mediator_assignments (proposed_by);
create index if not exists idx_record_exports_exported_by on public.record_exports (exported_by);
create index if not exists idx_settlement_signatures_dispute_id on public.settlement_signatures (dispute_id);
create index if not exists idx_settlement_signatures_user_id on public.settlement_signatures (user_id);
create index if not exists idx_settlements_created_by on public.settlements (created_by);

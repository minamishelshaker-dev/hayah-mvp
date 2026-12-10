-- Migration 23: pin the search_path of the fee ledger's append-only trigger function (flagged by the Supabase security advisor).
alter function public.fee_settlements_append_only() set search_path = public;

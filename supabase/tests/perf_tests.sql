-- Migration 24: structural checks (behaviour is covered by the existing suites).
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned

select t.as_super();

-- Postgres stores the wrapped form as "( SELECT auth.uid() AS uid)"; strip it, then no bare auth.* call may remain.
select t.ok(not exists (
  select 1 from pg_policies
   where schemaname = 'public'
     and (regexp_replace(coalesce(qual, ''), '\(\s*select\s+auth\.uid\(\)(\s+as\s+\w+)?\s*\)', '', 'gi') ~* 'auth\.(uid|jwt|role)\(\)'
       or regexp_replace(coalesce(with_check, ''), '\(\s*select\s+auth\.uid\(\)(\s+as\s+\w+)?\s*\)', '', 'gi') ~* 'auth\.(uid|jwt|role)\(\)')
), 'no public RLS policy calls auth.uid() per row (wrapped in a scalar subquery)');

select t.ok(not exists (
  select 1 from pg_constraint c join pg_namespace n on n.oid = c.connamespace
   where c.contype = 'f' and n.nspname = 'public'
     and not exists (select 1 from pg_index i where i.indrelid = c.conrelid and (i.indkey::int2[])[0:array_length(c.conkey,1)-1] = c.conkey)
), 'every public foreign key has a covering index');

select t.ok((select count(*) from pg_policies where schemaname = 'public' and policyname in ('profiles_select','profiles_update','consents_select','invitations_select','arb_awards_select','record_exports_select','signatures_select')) = 7,
  'the reworked policies still exist under the same names');

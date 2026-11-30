-- 2026-11-27 — Close the public read hole on public.lead_enquiries
-- WHY: anon (the browser-visible anon key) can currently SELECT/UPDATE/DELETE
--      every row in public.lead_enquiries. Verified 27 Nov 2026 08:0x:
--      GET /rest/v1/lead_enquiries?select=id returned 7 real enquiry rows (HTTP 200).
--      That is personal data (name + contact) publicly readable → POPIA problem.
-- SAFE BECAUSE: no code in ~/projects references this table (grep for
--      "lead_enquiries" across ts/tsx/js/astro/sql = 0 hits), so nothing in the
--      app reads it with the anon key. Anonymous INSERT is deliberately KEPT so
--      any live form that still posts to this table keeps working.
--
-- Apply:  psql "$QUOTEHUB_DB_URL" -f 0002_lead_enquiries_rls.sql
-- Rollback:
--   drop policy if exists lead_enquiries_anon_insert on public.lead_enquiries;
--   alter table public.lead_enquiries disable row level security;
--
-- Verify after apply:
--   anon  SELECT  -> [] (empty, HTTP 200)
--   anon  INSERT  -> still succeeds (201)
--   service_role SELECT -> still returns the existing rows

begin;

alter table public.lead_enquiries enable row level security;

-- anonymous visitors may submit an enquiry, nothing else
drop policy if exists lead_enquiries_anon_insert on public.lead_enquiries;
create policy lead_enquiries_anon_insert
  on public.lead_enquiries
  for insert
  to anon
  with check (true);

-- no select/update/delete policy for anon or authenticated is created on purpose:
-- RLS denies by default, so those verbs are closed. service_role bypasses RLS.

grant insert on public.lead_enquiries to anon;
revoke select, update, delete on public.lead_enquiries from anon;

commit;

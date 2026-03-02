-- 002_rls_policies_corrected.sql
-- =========================================
-- HELPER FUNCTIONS (in PUBLIC schema)
-- =========================================

-- Get agent_id from JWT custom claim
CREATE OR REPLACE FUNCTION public.current_agent_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT NULLIF(COALESCE(
    auth.jwt() -> 'app_metadata' ->> 'agent_id',
    auth.jwt() -> 'user_metadata' ->> 'agent_id',
    auth.jwt() ->> 'agent_id'
  ), '')::uuid;
$$;

-- Check if user has admin role
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT COALESCE(
    (auth.jwt() -> 'app_metadata' ->> 'role') = 'admin' OR
    (auth.jwt() -> 'user_metadata' ->> 'role') = 'admin',
    false
  );
$$;

-- =========================================
-- ENABLE RLS ON ALL TABLES
-- =========================================

ALTER TABLE agents              ENABLE ROW LEVEL SECURITY;
ALTER TABLE flats               ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenants             ENABLE ROW LEVEL SECURITY;
ALTER TABLE staging_intakes     ENABLE ROW LEVEL SECURITY;
ALTER TABLE match_results       ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log           ENABLE ROW LEVEL SECURITY;
ALTER TABLE contact_submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions        ENABLE ROW LEVEL SECURITY;

-- =========================================
-- AGENTS TABLE POLICIES
-- =========================================

  CREATE POLICY "Admins view all agents"
  ON agents FOR SELECT
  TO authenticated
  USING (public.is_admin());

CREATE POLICY "Agents view own profile"
ON agents FOR SELECT
TO authenticated
WITH CHECK (agent_id = auth.uid());

CREATE POLICY "Admins insert agents"
ON agents FOR INSERT
TO authenticated
WITH CHECK (public.is_admin());

CREATE POLICY "Agents update own profile"
ON agents FOR UPDATE
TO authenticated
USING (id = public.current_agent_id())
WITH CHECK (
  id = public.current_agent_id() AND
  status = (SELECT status FROM agents WHERE id = public.current_agent_id()) AND
  commission_rate = (SELECT commission_rate FROM agents WHERE id = public.current_agent_id())
);

CREATE POLICY "Admins update agents"
ON agents FOR UPDATE
TO authenticated
USING (public.is_admin());

CREATE POLICY "Admins delete agents"
ON agents FOR DELETE
TO authenticated
USING (public.is_admin());

-- =========================================
-- FLATS TABLE POLICIES
-- =========================================

-- DROP existing policies
DROP POLICY IF EXISTS "Agents view own flats" ON flats;
DROP POLICY IF EXISTS "Admins view all flats" ON flats;
DROP POLICY IF EXISTS "Agents insert own flats" ON flats;
DROP POLICY IF EXISTS "Admins insert flats" ON flats;
DROP POLICY IF EXISTS "Agents update own flats" ON flats;
DROP POLICY IF EXISTS "Admins update flats" ON flats;
DROP POLICY IF EXISTS "Agents delete own flats" ON flats;
DROP POLICY IF EXISTS "Admins delete flats" ON flats;

-- SELECT Policies (use USING, not WITH CHECK)
CREATE POLICY "Agents view own flats"
ON flats FOR SELECT
TO authenticated
USING (agent_id = auth.uid());  -- ✅ Changed to USING

CREATE POLICY "Admins view all flats"
ON flats FOR SELECT
TO authenticated
USING (public.is_admin());

-- INSERT Policies
CREATE POLICY "Agents insert own flats"
ON flats FOR INSERT
TO authenticated
WITH CHECK (agent_id = auth.uid());  -- ✅ Changed to auth.uid()

CREATE POLICY "Admins insert flats"
ON flats FOR INSERT
TO authenticated
WITH CHECK (public.is_admin());

-- UPDATE Policies
CREATE POLICY "Agents update own flats"
ON flats FOR UPDATE
TO authenticated
USING (agent_id = auth.uid())
WITH CHECK (agent_id = auth.uid());  -- ✅ Changed to auth.uid()

CREATE POLICY "Admins update flats"
ON flats FOR UPDATE
TO authenticated
USING (public.is_admin());

-- DELETE Policies
CREATE POLICY "Agents delete own flats"
ON flats FOR DELETE
TO authenticated
USING (agent_id = auth.uid());

CREATE POLICY "Admins delete flats"
ON flats FOR DELETE
TO authenticated
USING (public.is_admin());

-- =========================================
-- TENANTS TABLE POLICIES
-- =========================================

DROP POLICY IF EXISTS "Agents view own tenants" ON tenants;
DROP POLICY IF EXISTS "Admins view all tenants" ON tenants;
DROP POLICY IF EXISTS "Agents insert own tenants" ON tenants;
DROP POLICY IF EXISTS "Admins insert tenants" ON tenants;
DROP POLICY IF EXISTS "Agents update own tenants" ON tenants;
DROP POLICY IF EXISTS "Admins update tenants" ON tenants;
DROP POLICY IF EXISTS "Agents delete own tenants" ON tenants;
DROP POLICY IF EXISTS "Admins delete tenants" ON tenants;

-- SELECT Policies (use USING, not WITH CHECK)
CREATE POLICY "Agents view own tenants"
ON tenants FOR SELECT
TO authenticated
USING (agent_id = auth.uid());  -- ✅ Changed to USING

CREATE POLICY "Admins view all tenants"
ON tenants FOR SELECT
TO authenticated
USING (public.is_admin());

-- INSERT Policies
CREATE POLICY "Agents insert own tenants"
ON tenants FOR INSERT
TO authenticated
WITH CHECK (agent_id = auth.uid());  -- ✅ Changed to auth.uid()

CREATE POLICY "Admins insert tenants"
ON tenants FOR INSERT
TO authenticated
WITH CHECK (public.is_admin());

-- UPDATE Policies
CREATE POLICY "Agents update own tenants"
ON tenants FOR UPDATE
TO authenticated
USING (agent_id = auth.uid())
WITH CHECK (agent_id = auth.uid());  -- ✅ Changed to auth.uid()

CREATE POLICY "Admins update tenants"
ON tenants FOR UPDATE
TO authenticated
USING (public.is_admin());

-- DELETE Policies
CREATE POLICY "Agents delete own tenants"
ON tenants FOR DELETE
TO authenticated
USING (agent_id = auth.uid());

CREATE POLICY "Admins delete tenants"
ON tenants FOR DELETE
TO authenticated
USING (public.is_admin());

-- =========================================
-- STAGING_INTAKES POLICIES
-- =========================================

DROP POLICY IF EXISTS "Agents view own staging" ON staging_intakes;
DROP POLICY IF EXISTS "Admins view all staging" ON staging_intakes;

CREATE POLICY "Agents view own staging"
ON staging_intakes FOR SELECT
TO authenticated
USING (agent_id::uuid = auth.uid());  -- ✅ Changed to auth.uid()

CREATE POLICY "Admins view all staging"
ON staging_intakes FOR SELECT
TO authenticated
USING (public.is_admin());

-- =========================================
-- MATCH_RESULTS POLICIES
-- =========================================

DROP POLICY IF EXISTS "Agents view own matches" ON match_results;
DROP POLICY IF EXISTS "Admins view all matches" ON match_results;
DROP POLICY IF EXISTS "Agents delete own matches" ON match_results;
DROP POLICY IF EXISTS "Admins delete matches" ON match_results;

CREATE POLICY "Agents view own matches"
ON match_results FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM tenants
    WHERE tenants.id = match_results.tenant_id
    AND tenants.agent_id = auth.uid()  -- ✅ Changed to auth.uid()
  )
);

CREATE POLICY "Admins view all matches"
ON match_results FOR SELECT
TO authenticated
USING (public.is_admin());

CREATE POLICY "Agents delete own matches"
ON match_results FOR DELETE
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM tenants
    WHERE tenants.id = match_results.tenant_id
    AND tenants.agent_id = auth.uid()  -- ✅ Changed to auth.uid()
  )
);

CREATE POLICY "Admins delete matches"
ON match_results FOR DELETE
TO authenticated
USING (public.is_admin());

-- =========================================
-- AUDIT_LOG POLICIES
-- =========================================

DROP POLICY IF EXISTS "Agents view own audit logs" ON audit_log;
DROP POLICY IF EXISTS "Admins view all audit logs" ON audit_log;

CREATE POLICY "Agents view own audit logs"
ON audit_log FOR SELECT
TO authenticated
USING (
  (table_name = 'agents' AND record_id = auth.uid()) OR
  (table_name = 'flats' AND EXISTS (
    SELECT 1 FROM flats WHERE id = record_id AND agent_id = auth.uid()
  )) OR
  (table_name = 'tenants' AND EXISTS (
    SELECT 1 FROM tenants WHERE id = record_id AND agent_id = auth.uid()
  ))
);

CREATE POLICY "Admins view all audit logs"
ON audit_log FOR SELECT
TO authenticated
USING (public.is_admin());

-- =========================================
-- CONTACT_SUBMISSIONS POLICIES
-- =========================================

DROP POLICY IF EXISTS "Agents view own contacts" ON contact_submissions;
DROP POLICY IF EXISTS "Admins view all contacts" ON contact_submissions;
DROP POLICY IF EXISTS "Agents insert own contacts" ON contact_submissions;
DROP POLICY IF EXISTS "Agents update own contacts" ON contact_submissions;
DROP POLICY IF EXISTS "Admins update contacts" ON contact_submissions;
DROP POLICY IF EXISTS "Agents delete own contacts" ON contact_submissions;

-- SELECT Policies (use USING, not WITH CHECK)
CREATE POLICY "Agents view own contacts"
ON contact_submissions FOR SELECT
TO authenticated
USING (agent_id = auth.uid());  -- ✅ Changed to USING

CREATE POLICY "Admins view all contacts"
ON contact_submissions FOR SELECT
TO authenticated
USING (public.is_admin());

-- INSERT Policies
CREATE POLICY "Agents insert own contacts"
ON contact_submissions FOR INSERT
TO authenticated
WITH CHECK (
  agent_id = auth.uid() AND
  EXISTS (SELECT 1 FROM tenants WHERE id = tenant_id AND agent_id = auth.uid()) AND
  EXISTS (SELECT 1 FROM flats WHERE id = flat_id AND agent_id = auth.uid())
);

-- UPDATE Policies
CREATE POLICY "Agents update own contacts"
ON contact_submissions FOR UPDATE
TO authenticated
USING (agent_id = auth.uid())
WITH CHECK (agent_id = auth.uid());

CREATE POLICY "Admins update contacts"
ON contact_submissions FOR UPDATE
TO authenticated
USING (public.is_admin());

-- DELETE Policies
CREATE POLICY "Agents delete own contacts"
ON contact_submissions FOR DELETE
TO authenticated
USING (agent_id = auth.uid());

-- =========================================
-- TRANSACTIONS POLICIES
-- =========================================

DROP POLICY IF EXISTS "Agents view own transactions" ON transactions;
DROP POLICY IF EXISTS "Admins view all transactions" ON transactions;
DROP POLICY IF EXISTS "Admins insert transactions" ON transactions;
DROP POLICY IF EXISTS "Admins update transactions" ON transactions;
DROP POLICY IF EXISTS "Admins delete transactions" ON transactions;

-- SELECT Policies (use USING, not WITH CHECK)
CREATE POLICY "Agents view own transactions"
ON transactions FOR SELECT
TO authenticated
USING (agent_id = auth.uid());  -- ✅ Changed to USING

CREATE POLICY "Admins view all transactions"
ON transactions FOR SELECT
TO authenticated
USING (public.is_admin());

-- INSERT Policies
CREATE POLICY "Admins insert transactions"
ON transactions FOR INSERT
TO authenticated
WITH CHECK (public.is_admin());

-- UPDATE Policies
CREATE POLICY "Admins update transactions"
ON transactions FOR UPDATE
TO authenticated
USING (public.is_admin());

-- DELETE Policies
CREATE POLICY "Admins delete transactions"
ON transactions FOR DELETE
TO authenticated
USING (public.is_admin());

-- =========================================
-- GRANT PERMISSIONS
-- =========================================

GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated, anon;
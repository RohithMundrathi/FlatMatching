-- =============================================
-- ROLE-BASED ACCESS CONTROL (RBAC) - FIXED VERSION
-- Fixes infinite recursion in RLS policies
-- =============================================

-- STEP 0: First, run this query to see all existing policies:
-- SELECT policyname FROM pg_policies WHERE tablename = 'agents';

-- STEP 1: Drop ALL existing policies on agents (comprehensive list)
-- =============================================
DO $$ 
DECLARE
  pol RECORD;
BEGIN
  -- Drop all policies on agents table dynamically
  FOR pol IN 
    SELECT policyname 
    FROM pg_policies 
    WHERE schemaname = 'public' AND tablename = 'agents'
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON agents', pol.policyname);
  END LOOP;
END $$;

-- Also explicitly drop known policy names (in case dynamic didn't work)
DROP POLICY IF EXISTS "agents_select" ON agents;
DROP POLICY IF EXISTS "agents_update" ON agents;
DROP POLICY IF EXISTS "agents_select_own" ON agents;
DROP POLICY IF EXISTS "agents_select_admin" ON agents;
DROP POLICY IF EXISTS "agents_update_own" ON agents;
DROP POLICY IF EXISTS "agents_admin_select_all" ON agents;
DROP POLICY IF EXISTS "Agents can view own" ON agents;
DROP POLICY IF EXISTS "Agents can update own" ON agents;
DROP POLICY IF EXISTS "Enable read access for own agent" ON agents;
DROP POLICY IF EXISTS "Enable update for own agent" ON agents;
DROP POLICY IF EXISTS "Users can view own agent row" ON agents;
DROP POLICY IF EXISTS "Users can update own agent row" ON agents;
DROP POLICY IF EXISTS "Admin can view all agents" ON agents;

-- Flats table
DROP POLICY IF EXISTS "flats_select" ON flats;
DROP POLICY IF EXISTS "flats_insert" ON flats;
DROP POLICY IF EXISTS "flats_update" ON flats;
DROP POLICY IF EXISTS "flats_delete" ON flats;
DROP POLICY IF EXISTS "flats_select_own" ON flats;
DROP POLICY IF EXISTS "flats_select_admin" ON flats;
DROP POLICY IF EXISTS "Agents can view own flats" ON flats;
DROP POLICY IF EXISTS "Agents can insert own flats" ON flats;
DROP POLICY IF EXISTS "Agents can update own flats" ON flats;
DROP POLICY IF EXISTS "Agents can delete own flats" ON flats;

-- Tenants table
DROP POLICY IF EXISTS "tenants_select" ON tenants;
DROP POLICY IF EXISTS "tenants_insert" ON tenants;
DROP POLICY IF EXISTS "tenants_update" ON tenants;
DROP POLICY IF EXISTS "tenants_delete" ON tenants;
DROP POLICY IF EXISTS "tenants_select_own" ON tenants;
DROP POLICY IF EXISTS "tenants_select_admin" ON tenants;
DROP POLICY IF EXISTS "Agents can view own tenants" ON tenants;
DROP POLICY IF EXISTS "Agents can insert own tenants" ON tenants;
DROP POLICY IF EXISTS "Agents can update own tenants" ON tenants;
DROP POLICY IF EXISTS "Agents can delete own tenants" ON tenants;

-- Match results table
DROP POLICY IF EXISTS "match_results_select" ON match_results;
DROP POLICY IF EXISTS "match_results_select_own" ON match_results;
DROP POLICY IF EXISTS "match_results_select_admin" ON match_results;
DROP POLICY IF EXISTS "Agents can view own matches" ON match_results;

-- STEP 2: Drop views that depend on functions first
-- =============================================
DROP VIEW IF EXISTS vw_agent_dashboard CASCADE;
DROP VIEW IF EXISTS vw_tenant_matches_detailed CASCADE;
DROP VIEW IF EXISTS vw_tenant_matches_summary CASCADE;
DROP VIEW IF EXISTS vw_agent_subscription_status CASCADE;
DROP VIEW IF EXISTS vw_match_insights CASCADE;

-- STEP 2b: Drop existing functions with CASCADE
-- =============================================
DROP FUNCTION IF EXISTS public.get_agent_id() CASCADE;
DROP FUNCTION IF EXISTS public.is_admin() CASCADE;
DROP FUNCTION IF EXISTS public.get_agent_role() CASCADE;
DROP FUNCTION IF EXISTS public.get_my_agent_id() CASCADE;
DROP FUNCTION IF EXISTS public.check_is_admin() CASCADE;

-- STEP 3: Add role column if not exists
-- =============================================
ALTER TABLE agents ADD COLUMN IF NOT EXISTS role TEXT DEFAULT 'agent';

-- STEP 4: Create helper function to get agent_id from JWT
-- This function does NOT query any table - just reads JWT claims
-- =============================================
CREATE OR REPLACE FUNCTION public.get_my_agent_id()
RETURNS UUID AS $$
DECLARE
  jwt_agent_id TEXT;
BEGIN
  -- Try user_metadata.agent_id
  jwt_agent_id := current_setting('request.jwt.claims', true)::json->'user_metadata'->>'agent_id';
  IF jwt_agent_id IS NOT NULL AND jwt_agent_id != '' THEN
    RETURN jwt_agent_id::uuid;
  END IF;
  
  -- Try app_metadata.agent_id
  jwt_agent_id := current_setting('request.jwt.claims', true)::json->'app_metadata'->>'agent_id';
  IF jwt_agent_id IS NOT NULL AND jwt_agent_id != '' THEN
    RETURN jwt_agent_id::uuid;
  END IF;
  
  -- Fallback to auth.uid()
  RETURN auth.uid();
EXCEPTION WHEN OTHERS THEN
  RETURN auth.uid();
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER;

-- STEP 5: Create function to check admin role
-- Uses SECURITY DEFINER to bypass RLS when checking role
-- CRITICAL: Set search_path to prevent security issues
-- =============================================
CREATE OR REPLACE FUNCTION public.check_is_admin()
RETURNS BOOLEAN AS $$
DECLARE
  agent_role TEXT;
  user_id UUID;
BEGIN
  -- Get the current user ID
  user_id := auth.uid();
  
  IF user_id IS NULL THEN
    RETURN FALSE;
  END IF;
  
  -- Direct query - SECURITY DEFINER bypasses RLS
  SELECT role INTO agent_role
  FROM public.agents
  WHERE id = user_id;
  
  RETURN COALESCE(agent_role = 'admin', FALSE);
EXCEPTION WHEN OTHERS THEN
  -- On any error, return false (not admin)
  RETURN FALSE;
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public;

-- STEP 6: Enable RLS
-- =============================================
ALTER TABLE agents ENABLE ROW LEVEL SECURITY;
ALTER TABLE flats ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE match_results ENABLE ROW LEVEL SECURITY;

-- STEP 7: Create policies for agents table
-- Two separate policies: one for own row, one for admin access
-- =============================================

-- Policy 1: Everyone can see their own row (no function call - safe!)
CREATE POLICY "agents_select_own" ON agents
  FOR SELECT TO authenticated
  USING (id = auth.uid());

-- Policy 2: Admins can see ALL rows
-- This uses check_is_admin() which is SECURITY DEFINER (bypasses RLS)
CREATE POLICY "agents_select_admin" ON agents
  FOR SELECT TO authenticated
  USING (public.check_is_admin());

-- Policy 3: Users can update their own row only
CREATE POLICY "agents_update_own" ON agents
  FOR UPDATE TO authenticated
  USING (id = auth.uid());

-- STEP 8: Create policies for flats table
-- Using auth.uid() directly for simplicity
-- =============================================

CREATE POLICY "flats_select" ON flats
  FOR SELECT TO authenticated
  USING (
    agent_id = auth.uid() 
    OR public.check_is_admin()
  );

CREATE POLICY "flats_insert" ON flats
  FOR INSERT TO authenticated
  WITH CHECK (agent_id = auth.uid());

CREATE POLICY "flats_update" ON flats
  FOR UPDATE TO authenticated
  USING (
    agent_id = auth.uid() 
    OR public.check_is_admin()
  );

CREATE POLICY "flats_delete" ON flats
  FOR DELETE TO authenticated
  USING (
    agent_id = auth.uid() 
    OR public.check_is_admin()
  );

-- STEP 9: Create policies for tenants table
-- Using auth.uid() directly for simplicity
-- =============================================

CREATE POLICY "tenants_select" ON tenants
  FOR SELECT TO authenticated
  USING (
    agent_id = auth.uid() 
    OR public.check_is_admin()
  );

CREATE POLICY "tenants_insert" ON tenants
  FOR INSERT TO authenticated
  WITH CHECK (agent_id = auth.uid());

CREATE POLICY "tenants_update" ON tenants
  FOR UPDATE TO authenticated
  USING (
    agent_id = auth.uid() 
    OR public.check_is_admin()
  );

CREATE POLICY "tenants_delete" ON tenants
  FOR DELETE TO authenticated
  USING (
    agent_id = auth.uid() 
    OR public.check_is_admin()
  );

-- STEP 10: Create policies for match_results table
-- =============================================

CREATE POLICY "match_results_select" ON match_results
  FOR SELECT TO authenticated
  USING (
    public.check_is_admin()
    OR EXISTS (SELECT 1 FROM tenants t WHERE t.id = tenant_id AND t.agent_id = auth.uid())
    OR EXISTS (SELECT 1 FROM flats f WHERE f.id = flat_id AND f.agent_id = auth.uid())
  );

-- STEP 11: Grant permissions
-- =============================================
GRANT EXECUTE ON FUNCTION public.get_my_agent_id() TO authenticated;
GRANT EXECUTE ON FUNCTION public.check_is_admin() TO authenticated;

-- STEP 12: Create vw_agent_dashboard view
-- Comprehensive dashboard stats for agents (own data) and admins (all data)
-- =============================================
DROP VIEW IF EXISTS vw_agent_dashboard;

CREATE OR REPLACE VIEW vw_agent_dashboard AS
SELECT 
  a.id,
  a.name,
  a.email,
  a.phone,
  a.role,
  a.created_at AS agent_since,
  -- Flat statistics
  COALESCE(f.total_flats, 0) AS total_flats,
  COALESCE(f.available_flats, 0) AS available_flats,
  COALESCE(f.rented_flats, 0) AS rented_flats,
  COALESCE(f.avg_rent, 0) AS avg_rent,
  -- Tenant statistics
  COALESCE(t.total_tenants, 0) AS total_tenants,
  COALESCE(t.active_tenants, 0) AS active_tenants,
  -- Match statistics
  COALESCE(m.total_matches, 0) AS total_matches,
  COALESCE(m.green_matches, 0) AS green_matches,
  COALESCE(m.yellow_matches, 0) AS yellow_matches,
  COALESCE(m.red_matches, 0) AS red_matches,
  COALESCE(m.avg_match_score, 0) AS avg_match_score,
  -- Recent activity
  f.latest_flat_added,
  t.latest_tenant_added,
  m.latest_match_calculated
FROM agents a
LEFT JOIN (
  SELECT 
    agent_id, 
    COUNT(*) AS total_flats, 
    COUNT(*) FILTER (WHERE available = true) AS available_flats,
    COUNT(*) FILTER (WHERE available = false) AS rented_flats,
    ROUND(AVG(rent)::numeric, 0) AS avg_rent,
    MAX(created_at) AS latest_flat_added
  FROM flats 
  GROUP BY agent_id
) f ON f.agent_id = a.id
LEFT JOIN (
  SELECT 
    agent_id, 
    COUNT(*) AS total_tenants,
    COUNT(*) FILTER (WHERE status = 'active' OR status IS NULL) AS active_tenants,
    MAX(created_at) AS latest_tenant_added
  FROM tenants 
  GROUP BY agent_id
) t ON t.agent_id = a.id
LEFT JOIN (
  SELECT 
    COALESCE(ten.agent_id, fl.agent_id) AS agent_id,
    COUNT(*) AS total_matches,
    COUNT(*) FILTER (WHERE mr.match_color = 'green') AS green_matches,
    COUNT(*) FILTER (WHERE mr.match_color = 'yellow') AS yellow_matches,
    COUNT(*) FILTER (WHERE mr.match_color = 'red') AS red_matches,
    ROUND(AVG(mr.match_score)::numeric, 1) AS avg_match_score,
    MAX(mr.calculated_at) AS latest_match_calculated
  FROM match_results mr
  LEFT JOIN tenants ten ON ten.id = mr.tenant_id
  LEFT JOIN flats fl ON fl.id = mr.flat_id
  GROUP BY COALESCE(ten.agent_id, fl.agent_id)
) m ON m.agent_id = a.id
WHERE a.id = auth.uid() OR public.check_is_admin();

-- STEP 13: Create vw_tenant_matches_detailed view
-- Full details of each match with tenant and flat info
-- =============================================
CREATE OR REPLACE VIEW vw_tenant_matches_detailed AS
SELECT 
  mr.id,
  -- Tenant details
  mr.tenant_id,
  t.name AS tenant_name,
  t.phone AS tenant_phone,
  t.email AS tenant_email,
  t.bhk_type AS tenant_bhk,
  t.budget_min,
  t.budget_max,
  t.preferred_locations AS tenant_locations,
  t.move_in_date AS tenant_move_in,
  t.tenant_type,
  t.furnishing_type AS tenant_furnishing_pref,
  t.agent_id AS tenant_agent_id,
  -- Flat details
  mr.flat_id,
  f.flat_no,
  f.location AS flat_location,
  f.community_name,
  f.bhk_type AS flat_bhk,
  f.rent AS flat_rent,
  f.sft AS flat_sft,
  f.facing AS flat_facing,
  f.floor AS flat_floor,
  f.furnishing_type AS flat_furnishing,
  f.available AS flat_available,
  f.available_from AS flat_available_from,
  f.balconies AS flat_balconies,
  f.amenities AS flat_amenities,
  f.agent_id AS flat_agent_id,
  -- Match details
  mr.match_score,
  mr.match_color,
  mr.breakdown,
  mr.calculated_at,
  mr.expires_at,
  -- Extracted scores from breakdown (for v2 algorithm)
  (mr.breakdown->'scores'->>'budget')::numeric AS budget_score,
  (mr.breakdown->'scores'->>'bhk')::numeric AS bhk_score,
  (mr.breakdown->'scores'->>'location')::numeric AS location_score,
  (mr.breakdown->'scores'->>'furnishing')::numeric AS furnishing_score,
  (mr.breakdown->'scores'->>'amenities')::numeric AS amenity_score,
  (mr.breakdown->'scores'->>'facing')::numeric AS facing_score,
  (mr.breakdown->'scores'->>'floor')::numeric AS floor_score,
  -- Agent info (for admin view)
  ta.name AS tenant_agent_name,
  fa.name AS flat_agent_name
FROM match_results mr
JOIN tenants t ON t.id = mr.tenant_id
JOIN flats f ON f.id = mr.flat_id
LEFT JOIN agents ta ON ta.id = t.agent_id
LEFT JOIN agents fa ON fa.id = f.agent_id
WHERE mr.match_score >= 50;

-- STEP 14: Grant SELECT on views
-- =============================================
GRANT SELECT ON vw_agent_dashboard TO authenticated;
GRANT SELECT ON vw_tenant_matches_detailed TO authenticated;

-- =============================================
-- DONE! Run this in Supabase SQL Editor
-- =============================================

-- To make a user admin, run:
-- UPDATE agents SET role = 'admin' WHERE email = 'your-email@example.com';


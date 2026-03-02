-- =============================================
-- RLS DIAGNOSTIC - RUN THIS FIRST
-- =============================================

-- Step 1: Check existing policies on agents table
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
FROM pg_policies 
WHERE tablename = 'agents';

-- Step 2: Check if RLS is enabled
SELECT relname, relrowsecurity, relforcerowsecurity
FROM pg_class 
WHERE relname IN ('agents', 'flats', 'tenants', 'match_results');

-- Step 3: Check existing functions
SELECT proname, prosecdef 
FROM pg_proc 
WHERE proname IN ('check_is_admin', 'get_my_agent_id', 'get_agent_id', 'is_admin');

-- =============================================
-- NUCLEAR OPTION: If above shows problems, run this
-- =============================================

-- Temporarily disable RLS on agents to test
-- ALTER TABLE agents DISABLE ROW LEVEL SECURITY;

-- If you want to completely reset, uncomment and run:
/*
-- Drop ALL policies on agents
DO $$ 
DECLARE pol RECORD;
BEGIN
  FOR pol IN SELECT policyname FROM pg_policies WHERE tablename = 'agents'
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON agents', pol.policyname);
  END LOOP;
END $$;

-- Create the simplest possible policy
CREATE POLICY "allow_own_row" ON agents
  FOR ALL TO authenticated
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

ALTER TABLE agents ENABLE ROW LEVEL SECURITY;
*/


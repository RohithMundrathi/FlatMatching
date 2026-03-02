-- =========================================
-- 016_fix_agent_data.sql
-- FIX AGENT DATA FOR MATCHING
-- =========================================
-- 
-- This script helps fix two common issues:
-- 1. Agent not in agents table (auth user exists but no agent record)
-- 2. Tenants/Flats have wrong agent_id (data created with different agent_id)
--
-- Run the queries manually to check and fix your data.
-- =========================================


-- =========================================
-- STEP 1: CHECK YOUR DATA
-- =========================================

-- 1.1 List all auth users (run this in SQL editor)
-- SELECT id, email, created_at FROM auth.users ORDER BY created_at DESC;

-- 1.2 List all agents
SELECT id, name, email, role FROM agents ORDER BY created_at DESC;

-- 1.3 Check if specific agent exists (replace with your agent's auth ID)
-- Example: ad599b34-b97e-4187-8512-c448d0c669d9
SELECT * FROM agents WHERE id = 'ad599b34-b97e-4187-8512-c448d0c669d9';
SELECT * FROM agents WHERE email = 'shivakumar@gmail.com';

-- 1.4 Count tenants and flats per agent
SELECT 
  a.id as agent_id, 
  a.name as agent_name,
  a.email,
  (SELECT COUNT(*) FROM tenants t WHERE t.agent_id = a.id) as tenant_count,
  (SELECT COUNT(*) FROM flats f WHERE f.agent_id = a.id) as flat_count
FROM agents a
ORDER BY a.name;


-- =========================================
-- STEP 2: ADD MISSING AGENT
-- =========================================

-- If the agent doesn't exist in agents table, add them:
-- IMPORTANT: Replace the UUID and email with your actual agent's auth.users.id and email

-- For shivakumar@gmail.com (auth ID: ad599b34-b97e-4187-8512-c448d0c669d9)
INSERT INTO agents (id, name, email, phone, role)
VALUES (
  'ad599b34-b97e-4187-8512-c448d0c669d9',  -- Use the auth.users.id
  'Shiva Kumar',                            -- Agent's name
  'shivakumar@gmail.com',                   -- Agent's email (must match auth email)
  '',                                       -- Phone (optional)
  'agent'                                   -- Role: 'agent' or 'admin'
)
ON CONFLICT (id) DO UPDATE SET
  email = EXCLUDED.email,
  name = EXCLUDED.name;


-- =========================================
-- STEP 3: FIX TENANT/FLAT OWNERSHIP
-- =========================================

-- 3.1 Check current ownership of tenants and flats
SELECT 
  'tenant' as type, t.id, t.name, t.agent_id, 
  a.email as agent_email
FROM tenants t
LEFT JOIN agents a ON t.agent_id = a.id;

SELECT 
  'flat' as type, f.id, f.flat_no, f.agent_id,
  a.email as agent_email
FROM flats f
LEFT JOIN agents a ON f.agent_id = a.id;


-- 3.2 Transfer ALL tenants from old agent to new agent
-- Replace OLD_AGENT_ID and NEW_AGENT_ID with actual UUIDs
-- UPDATE tenants SET agent_id = 'NEW_AGENT_ID' WHERE agent_id = 'OLD_AGENT_ID';

-- 3.3 Transfer ALL flats from old agent to new agent  
-- UPDATE flats SET agent_id = 'NEW_AGENT_ID' WHERE agent_id = 'OLD_AGENT_ID';


-- Example: Transfer data FROM rohithgoud200011@gmail.com TO shivakumar@gmail.com
-- First find the IDs:
SELECT id, email FROM agents WHERE email IN ('rohithgoud200011@gmail.com', 'shivakumar@gmail.com');

-- Then run the transfers (uncomment and update with correct IDs):
-- UPDATE tenants SET agent_id = 'ad599b34-b97e-4187-8512-c448d0c669d9' 
-- WHERE agent_id = '4e9f72d4-c783-4036-852b-ec5e55bba5e5';
-- 
-- UPDATE flats SET agent_id = 'ad599b34-b97e-4187-8512-c448d0c669d9'
-- WHERE agent_id = '4e9f72d4-c783-4036-852b-ec5e55bba5e5';


-- =========================================
-- STEP 4: VERIFY AND TEST MATCHING
-- =========================================

-- 4.1 Verify the agent now has tenants
SELECT COUNT(*) as tenant_count 
FROM tenants 
WHERE agent_id = 'ad599b34-b97e-4187-8512-c448d0c669d9';

-- 4.2 Verify the agent now has flats
SELECT COUNT(*) as flat_count 
FROM flats 
WHERE agent_id = 'ad599b34-b97e-4187-8512-c448d0c669d9';

-- 4.3 Clear old match results before regenerating
DELETE FROM match_results 
WHERE tenant_id IN (SELECT id FROM tenants WHERE agent_id = 'ad599b34-b97e-4187-8512-c448d0c669d9');

-- 4.4 Now log in as the agent and run "Generate Matches" from the UI


-- =========================================
-- STEP 5: MANUAL MATCH GENERATION (Alternative)
-- =========================================

-- If you want to generate matches directly via SQL for a specific agent:
-- Note: This bypasses RLS and should only be used for testing

-- First, set the agent context (won't work in standard SQL editor)
-- SELECT set_config('request.jwt.claim.sub', 'ad599b34-b97e-4187-8512-c448d0c669d9', true);

-- Then generate matches
-- SELECT * FROM public.generate_all_matches();


-- =========================================
-- DEBUGGING: Check why matches might be 0
-- =========================================

-- Check if tenant has required fields
SELECT 
  id, name, 
  preferred_locations,
  budget_min, budget_max,
  bhk_type
FROM tenants 
WHERE agent_id = 'ad599b34-b97e-4187-8512-c448d0c669d9';

-- Check if flats match tenant criteria
SELECT 
  f.id, f.flat_no, f.location, f.rent, f.bhk_type, f.available,
  t.name as tenant_name,
  f.location = ANY(t.preferred_locations) as location_match,
  f.available as is_available,
  f.rent BETWEEN COALESCE(t.budget_min, 0) AND COALESCE(t.budget_max, 999999) as budget_match,
  t.bhk_type = f.bhk_type as bhk_match
FROM flats f
CROSS JOIN tenants t
WHERE f.agent_id = 'ad599b34-b97e-4187-8512-c448d0c669d9'
  AND t.agent_id = 'ad599b34-b97e-4187-8512-c448d0c669d9'
ORDER BY t.name, f.flat_no;


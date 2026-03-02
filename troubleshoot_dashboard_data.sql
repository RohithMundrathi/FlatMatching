-- Troubleshooting script for dashboard data issues
-- Run this to diagnose what's happening with the data

-- =========================================
-- 1. CHECK IF TABLES EXIST AND HAVE DATA
-- =========================================

SELECT '=== AGENTS TABLE ===' as info;
SELECT COUNT(*) as agent_count FROM agents;

SELECT '=== FLATS TABLE ===' as info;
SELECT COUNT(*) as flat_count FROM flats;

SELECT '=== TENANTS TABLE ===' as info;
SELECT COUNT(*) as tenant_count FROM tenants;

-- =========================================
-- 2. CHECK RAJESH KUMAR'S DATA SPECIFICALLY
-- =========================================

SELECT '=== RAJESH KUMAR AGENT INFO ===' as info;
SELECT id, email, name, status, created_at FROM agents WHERE email = 'rajesh.kumar@gmail.com';

SELECT '=== RAJESH KUMAR FLATS ===' as info;
SELECT 
  id, flat_no, bhk_type, rent, sft, location, available, created_at 
FROM flats 
WHERE agent_id = '11111111-1111-1111-1111-111111111111'
ORDER BY created_at DESC;

SELECT '=== RAJESH KUMAR TENANTS ===' as info;
SELECT 
  id, name, bhk_type, budget_min, budget_max, created_at 
FROM tenants 
WHERE agent_id = '11111111-1111-1111-1111-111111111111'
ORDER BY created_at DESC;

-- =========================================
-- 3. CHECK RLS POLICIES
-- =========================================

SELECT '=== RLS POLICIES ON FLATS ===' as info;
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual 
FROM pg_policies 
WHERE tablename = 'flats';

SELECT '=== RLS POLICIES ON TENANTS ===' as info;
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual 
FROM pg_policies 
WHERE tablename = 'tenants';

-- =========================================
-- 4. TEST CURRENT USER ACCESS
-- =========================================

SELECT '=== CURRENT USER DEBUG INFO ===' as info;
SELECT * FROM public.debug_current_user();

-- =========================================
-- 5. TEST DIRECT QUERIES (SIMULATE API CALLS)
-- =========================================

-- Test flats query (like the API call)
SELECT '=== TEST FLATS QUERY ===' as info;
SELECT 
  f.id,
  f.flat_no,
  f.bhk_type,
  f.rent,
  f.sft,
  f.location,
  f.available,
  f.created_at
FROM flats f
WHERE f.agent_id = public.current_agent_id() OR public.is_admin()
ORDER BY f.created_at DESC;

-- Test tenants query (like the API call)
SELECT '=== TEST TENANTS QUERY ===' as info;
SELECT 
  t.id,
  t.name,
  t.bhk_type,
  t.budget_min,
  t.budget_max,
  t.created_at
FROM tenants t
WHERE t.agent_id = public.current_agent_id() OR public.is_admin()
ORDER BY t.created_at DESC;

-- =========================================
-- 6. CHECK IF SEEDS WERE ACTUALLY RUN
-- =========================================

SELECT '=== CHECK IF SEED DATA EXISTS ===' as info;

-- Check for specific flat IDs from seeds
SELECT 'Seed flats for Rajesh:' as info, COUNT(*) as count
FROM flats 
WHERE agent_id = '11111111-1111-1111-1111-111111111111'
AND id LIKE 'f1111111%';

-- Check for specific tenant IDs from seeds  
SELECT 'Seed tenants for Rajesh:' as info, COUNT(*) as count
FROM tenants 
WHERE agent_id = '11111111-1111-1111-1111-111111111111'
AND id LIKE 'a1111111%';

-- =========================================
-- 7. MANUAL DATA INSERT (if needed)
-- =========================================

-- If no data exists, insert minimal test data
INSERT INTO flats (
  id, agent_id, flat_no, bhk_type, rent, sft, facing, location, address, amenities, available, notes
) VALUES 
  gen_random_uuid(), '11111111-1111-1111-1111-111111111111', 'TEST-101', 2, 25000, 1200, 'E', 'Test Location', 'Test Address', ARRAY['parking'], true, 'Test flat for dashboard'
ON CONFLICT DO NOTHING;

INSERT INTO tenants (
  id, agent_id, name, phone, email, bhk_type, budget_min, budget_max, sft_min, sft_max, family_size, pet_friendly
) VALUES 
  gen_random_uuid(), '11111111-1111-1111-1111-111111111111', 'Test Tenant', '+919999999999', 'test@example.com', 2, 20000, 30000, 1000, 1500, 2, false
ON CONFLICT DO NOTHING;

SELECT '=== AFTER MANUAL INSERT ===' as info;
SELECT 'Flats count for Rajesh:' as info, COUNT(*) as count
FROM flats 
WHERE agent_id = '11111111-1111-1111-1111-111111111111';

SELECT 'Tenants count for Rajesh:' as info, COUNT(*) as count
FROM tenants 
WHERE agent_id = '11111111-1111-1111-1111-111111111111';

-- =========================================
-- 8. FINAL VERIFICATION
-- =========================================

SELECT '=== FINAL VERIFICATION ===' as info;
SELECT 'Dashboard view should now work:' as info;
SELECT * FROM vw_agent_dashboard WHERE agent_email = 'rajesh.kumar@gmail.com';

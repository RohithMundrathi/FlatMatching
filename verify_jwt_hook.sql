-- Verification script for Custom Access Token Hook
-- Run this after implementing the hook to verify it's working

-- Check if the hook function exists
SELECT 
  routine_name as function_name,
  routine_type as type,
  security_type as security
FROM information_schema.routines 
WHERE routine_name = 'custom_access_token_hook' 
AND routine_schema = 'public';

-- Test the hook with each agent
DO $$
DECLARE
  agent_record record;
  test_result jsonb;
BEGIN
  RAISE NOTICE '=== JWT Hook Verification ===';
  
  FOR agent_record IN 
    SELECT email, name, status FROM agents 
    WHERE email IN (
      'rajesh.kumar@gmail.com',
      'priya.sharma@gmail.com', 
      'amit.patel@gmail.com',
      'sneha.reddy@gmail.com'
    )
  LOOP
    -- Test the hook
    SELECT public.test_token_hook(agent_record.email) INTO test_result;
    
    RAISE NOTICE 'Agent: % (%)', agent_record.name, agent_record.email;
    RAISE NOTICE 'Status: %', agent_record.status;
    RAISE NOTICE 'Agent ID in claims: %', test_result->'claims'->>'agent_id';
    RAISE NOTICE 'Role in user_metadata: %', test_result->'claims'->'user_metadata'->>'role';
    RAISE NOTICE 'Name in user_metadata: %', test_result->'claims'->'user_metadata'->>'name';
    RAISE NOTICE '---';
  END LOOP;
  
  RAISE NOTICE '=== Verification Complete ===';
END $$;

-- Show the expected JWT structure for reference
SELECT 
  'Expected JWT Structure:' as info,
  jsonb_build_object(
    'user_metadata', jsonb_build_object(
      'agent_id', '11111111-1111-1111-1111-111111111111',
      'role', 'agent', -- or 'admin' if status = 'admin'
      'name', 'Rajesh Kumar'
    ),
    'app_metadata', jsonb_build_object(
      'agent_id', '11111111-1111-1111-1111-111111111111',
      'role', 'agent'
    )
  ) as expected_structure;

-- Instructions for testing
SELECT 
  'Next Steps:' as instructions,
  '1. Run this script to verify the hook works' as step1,
  '2. Try logging in with rajesh.kumar@gmail.com / password123' as step2,
  '3. Check browser console for JWT payload' as step3,
  '4. Verify role and agent_id are present in token' as step4;

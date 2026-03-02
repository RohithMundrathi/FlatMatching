-- Custom Access Token Hook for JWT Generation
-- This function automatically adds custom claims to JWT tokens during login

-- Drop existing function if it exists
DROP FUNCTION IF EXISTS public.custom_access_token_hook(jsonb);

-- Create the custom access token hook function
CREATE OR REPLACE FUNCTION public.custom_access_token_hook(event jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  agent_id_val uuid;
  agent_name_val text;
  agent_status_val text;
  user_email text;
BEGIN
  -- Extract user email from the event
  user_email := event->>'email';
  
  -- Fetch agent record by email
  SELECT id, name, status INTO agent_id_val, agent_name_val, agent_status_val
  FROM public.agents
  WHERE email = user_email
  LIMIT 1;
  
  -- If agent record found, add custom claims
  IF agent_id_val IS NOT NULL THEN
    -- Add agent_id to root level claims
    event := jsonb_set(event, '{claims,agent_id}', to_jsonb(agent_id_val::text));
    
    -- Add to user_metadata
    event := jsonb_set(event, '{claims,user_metadata,agent_id}', to_jsonb(agent_id_val::text));
    event := jsonb_set(event, '{claims,user_metadata,name}', to_jsonb(agent_name_val));
    
    -- Set role based on agent status
    IF agent_status_val = 'admin' THEN
      event := jsonb_set(event, '{claims,user_metadata,role}', to_jsonb('admin'::text));
    ELSE
      event := jsonb_set(event, '{claims,user_metadata,role}', to_jsonb('agent'::text));
    END IF;
    
    -- Also set app_metadata for consistency
    event := jsonb_set(event, '{claims,app_metadata,agent_id}', to_jsonb(agent_id_val::text));
    IF agent_status_val = 'admin' THEN
      event := jsonb_set(event, '{claims,app_metadata,role}', to_jsonb('admin'::text));
    ELSE
      event := jsonb_set(event, '{claims,app_metadata,role}', to_jsonb('agent'::text));
    END IF;
    
  ELSE
    -- For non-agent users, set default role
    event := jsonb_set(event, '{claims,user_metadata,role}', to_jsonb('user'::text));
  END IF;

  RETURN event;
END;
$$;

-- Grant necessary permissions
GRANT EXECUTE ON FUNCTION public.custom_access_token_hook(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.custom_access_token_hook(jsonb) TO service_role;

-- Create a helper function to test the hook
CREATE OR REPLACE FUNCTION public.test_token_hook(user_email text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  test_event jsonb;
  result jsonb;
BEGIN
  -- Create a test event similar to what Supabase sends
  test_event := jsonb_build_object(
    'user_id', gen_random_uuid()::text,
    'email', user_email,
    'aud', 'authenticated',
    'role', 'authenticated',
    'iat', extract(epoch from now())::integer,
    'exp', (extract(epoch from now()) + 3600)::integer
  );
  
  -- Test the hook
  SELECT public.custom_access_token_hook(test_event) INTO result;
  
  RETURN result;
END;
$$;

-- Grant permissions for test function
GRANT EXECUTE ON FUNCTION public.test_token_hook(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.test_token_hook(text) TO service_role;

-- Test the function with existing agents
DO $$
DECLARE
  test_result jsonb;
BEGIN
  RAISE NOTICE '=== Testing Custom Access Token Hook ===';
  
  -- Test with Rajesh Kumar (agent)
  SELECT public.test_token_hook('rajesh.kumar@gmail.com') INTO test_result;
  RAISE NOTICE 'Rajesh Kumar Test: %', test_result;
  
  -- Test with Priya Sharma (agent)  
  SELECT public.test_token_hook('priya.sharma@gmail.com') INTO test_result;
  RAISE NOTICE 'Priya Sharma Test: %', test_result;
  
  -- Test with non-existent user
  SELECT public.test_token_hook('nonexistent@test.com') INTO test_result;
  RAISE NOTICE 'Non-existent User Test: %', test_result;
  
  RAISE NOTICE '=== Hook Implementation Complete ===';
END $$;

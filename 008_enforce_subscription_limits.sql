-- 008_enforce_subscription_limits.sql
-- Enforce subscription limits on flats and tenants per agent

-- =========================================
-- 1. CREATE TRIGGER FUNCTION TO CHECK LIMITS BEFORE INSERT
-- =========================================

CREATE OR REPLACE FUNCTION check_subscription_limit_before_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_subscription RECORD;
  v_current_count INT;
  v_limit INT;
BEGIN
  -- Get active subscription with plan limits
  SELECT 
    s.id,
    s.status,
    sp.max_flats,
    sp.max_tenants,
    s.flats_used,
    s.tenants_used
  INTO v_subscription
  FROM subscriptions s
  JOIN subscription_plans sp ON s.plan_id = sp.id
  WHERE s.agent_id = NEW.agent_id
    AND s.status = 'active'
    AND s.end_date > NOW()
  LIMIT 1;

  -- If no active subscription, block insert
  IF v_subscription IS NULL THEN
    RAISE EXCEPTION 'No active subscription found. Please subscribe to add properties.';
  END IF;

  -- Check limit based on table
  IF TG_TABLE_NAME = 'flats' THEN
    -- Count current flats for this agent
    SELECT COUNT(*) INTO v_current_count
    FROM flats
    WHERE agent_id = NEW.agent_id;
    
    v_limit := v_subscription.max_flats;
    
    IF v_current_count >= v_limit THEN
      RAISE EXCEPTION 'Subscription limit reached: You can add maximum % flats. Current: %. Please upgrade your plan.', 
        v_limit, v_current_count;
    END IF;
    
  ELSIF TG_TABLE_NAME = 'tenants' THEN
    -- Count current tenants for this agent
    SELECT COUNT(*) INTO v_current_count
    FROM tenants
    WHERE agent_id = NEW.agent_id;
    
    v_limit := v_subscription.max_tenants;
    
    IF v_current_count >= v_limit THEN
      RAISE EXCEPTION 'Subscription limit reached: You can add maximum % tenants. Current: %. Please upgrade your plan.', 
        v_limit, v_current_count;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

-- =========================================
-- 2. CREATE TRIGGERS ON FLATS AND TENANTS
-- =========================================

-- Drop existing triggers if any
DROP TRIGGER IF EXISTS enforce_flat_limit ON flats;
DROP TRIGGER IF EXISTS enforce_tenant_limit ON tenants;

-- Create triggers (BEFORE INSERT to block before data is written)
CREATE TRIGGER enforce_flat_limit
  BEFORE INSERT ON flats
  FOR EACH ROW
  EXECUTE FUNCTION check_subscription_limit_before_insert();

CREATE TRIGGER enforce_tenant_limit
  BEFORE INSERT ON tenants
  FOR EACH ROW
  EXECUTE FUNCTION check_subscription_limit_before_insert();

-- =========================================
-- 3. CREATE HELPER FUNCTION TO CHECK BEFORE UI ALLOWS INSERT
-- =========================================

CREATE OR REPLACE FUNCTION can_add_flat(p_agent_id UUID)
RETURNS TABLE(
  can_add BOOLEAN,
  current_count INT,
  max_allowed INT,
  remaining INT,
  message TEXT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_subscription RECORD;
  v_current_count INT;
BEGIN
  -- Get subscription limits
  SELECT 
    sp.max_flats,
    s.status,
    s.end_date
  INTO v_subscription
  FROM subscriptions s
  JOIN subscription_plans sp ON s.plan_id = sp.id
  WHERE s.agent_id = p_agent_id
    AND s.status = 'active'
    AND s.end_date > NOW()
  LIMIT 1;

  -- No active subscription
  IF v_subscription IS NULL THEN
    RETURN QUERY SELECT 
      false,
      0::INT,
      0::INT,
      0::INT,
      'No active subscription'::TEXT;
    RETURN;
  END IF;

  -- Count current flats
  SELECT COUNT(*) INTO v_current_count
  FROM flats
  WHERE agent_id = p_agent_id;

  -- Return result
  RETURN QUERY SELECT
    (v_current_count < v_subscription.max_flats),
    v_current_count,
    v_subscription.max_flats,
    (v_subscription.max_flats - v_current_count),
    CASE 
      WHEN v_current_count >= v_subscription.max_flats 
      THEN 'Limit reached. Upgrade plan to add more flats.'
      ELSE 'You can add ' || (v_subscription.max_flats - v_current_count)::TEXT || ' more flats.'
    END;
END;
$$;

CREATE OR REPLACE FUNCTION can_add_tenant(p_agent_id UUID)
RETURNS TABLE(
  can_add BOOLEAN,
  current_count INT,
  max_allowed INT,
  remaining INT,
  message TEXT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_subscription RECORD;
  v_current_count INT;
BEGIN
  SELECT 
    sp.max_tenants,
    s.status,
    s.end_date
  INTO v_subscription
  FROM subscriptions s
  JOIN subscription_plans sp ON s.plan_id = sp.id
  WHERE s.agent_id = p_agent_id
    AND s.status = 'active'
    AND s.end_date > NOW()
  LIMIT 1;

  IF v_subscription IS NULL THEN
    RETURN QUERY SELECT 
      false,
      0::INT,
      0::INT,
      0::INT,
      'No active subscription'::TEXT;
    RETURN;
  END IF;

  SELECT COUNT(*) INTO v_current_count
  FROM tenants
  WHERE agent_id = p_agent_id;

  RETURN QUERY SELECT
    (v_current_count < v_subscription.max_tenants),
    v_current_count,
    v_subscription.max_tenants,
    (v_subscription.max_tenants - v_current_count),
    CASE 
      WHEN v_current_count >= v_subscription.max_tenants 
      THEN 'Limit reached. Upgrade plan to add more tenants.'
      ELSE 'You can add ' || (v_subscription.max_tenants - v_current_count)::TEXT || ' more tenants.'
    END;
END;
$$;

-- =========================================
-- 4. GRANT PERMISSIONS
-- =========================================

GRANT EXECUTE ON FUNCTION can_add_flat(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION can_add_tenant(UUID) TO authenticated;

-- =========================================
-- 5. COMMENTS
-- =========================================

COMMENT ON FUNCTION check_subscription_limit_before_insert() IS 
'Trigger function that blocks INSERT if agent has reached subscription limit';

COMMENT ON FUNCTION can_add_flat(UUID) IS 
'Check if agent can add more flats before showing UI form';

COMMENT ON FUNCTION can_add_tenant(UUID) IS 
'Check if agent can add more tenants before showing UI form';

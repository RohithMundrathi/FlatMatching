-- 007_single_plan_subscription.sql (CORRECTED)
-- Simplified subscription management with one universal plan

-- =========================================
-- 1. CREATE SINGLE SUBSCRIPTION PLAN TABLE
-- =========================================

CREATE TABLE IF NOT EXISTS subscription_plans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(100) NOT NULL UNIQUE,
  description TEXT,
  price_monthly DECIMAL(10, 2) NOT NULL,
  price_yearly DECIMAL(10, 2) NOT NULL,
  max_flats INT NOT NULL DEFAULT 100,
  max_tenants INT NOT NULL DEFAULT 100,
  max_matches_per_month INT NOT NULL DEFAULT 1000,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- =========================================
-- 2. CREATE SUBSCRIPTIONS TABLE
-- =========================================

CREATE TABLE IF NOT EXISTS subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  plan_id UUID NOT NULL REFERENCES subscription_plans(id),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'expired', 'cancelled')),
  billing_cycle TEXT NOT NULL DEFAULT 'monthly' CHECK (billing_cycle IN ('monthly', 'yearly')),
  
  -- Key subscription dates
  start_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  end_date TIMESTAMPTZ NOT NULL,
  next_renewal_date TIMESTAMPTZ,
  cancelled_at TIMESTAMPTZ,
  
  -- Billing information
  amount DECIMAL(10, 2) NOT NULL,
  currency VARCHAR(3) DEFAULT 'INR',
  
  -- Usage tracking (optional)
  flats_used INT DEFAULT 0,
  tenants_used INT DEFAULT 0,
  
  -- Payment details
  payment_method TEXT,
  razorpay_subscription_id VARCHAR(255),
  
  -- Auto-renewal
  auto_renew BOOLEAN DEFAULT true,
  
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  
  -- Basic constraint (without WHERE)
  CONSTRAINT end_after_start CHECK (end_date > start_date)
);

-- =========================================
-- 3. CREATE PAYMENT HISTORY TABLE
-- =========================================

CREATE TABLE IF NOT EXISTS payment_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  subscription_id UUID NOT NULL REFERENCES subscriptions(id) ON DELETE CASCADE,
  agent_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  amount DECIMAL(10, 2) NOT NULL,
  currency VARCHAR(3) DEFAULT 'INR',
  status TEXT NOT NULL CHECK (status IN ('pending', 'succeeded', 'failed')),
  payment_method TEXT,
  transaction_id VARCHAR(255),
  paid_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =========================================
-- 4. CREATE INDEXES (Including Partial Unique Index)
-- =========================================

-- Partial unique index: Only one active subscription per agent
CREATE UNIQUE INDEX idx_subscriptions_one_active_per_agent 
ON subscriptions(agent_id) 
WHERE status = 'active';

CREATE INDEX idx_subscriptions_agent ON subscriptions(agent_id);
CREATE INDEX idx_subscriptions_status ON subscriptions(status);
CREATE INDEX idx_subscriptions_end_date ON subscriptions(end_date) WHERE status = 'active';
CREATE INDEX idx_payment_history_agent ON payment_history(agent_id);
CREATE INDEX idx_payment_history_created ON payment_history(created_at DESC);


-- =========================================
-- 8. CREATE SIMPLE VIEW FOR DASHBOARD
-- =========================================

CREATE OR REPLACE VIEW vw_agent_subscription_status
WITH (security_invoker = true)
AS
SELECT 
  a.id AS agent_id,
  a.name AS agent_name,
  a.email,
  s.status AS subscription_status,
  s.billing_cycle,
  s.start_date,
  s.end_date,
  s.next_renewal_date,
  EXTRACT(DAY FROM (s.end_date - NOW()))::INT AS days_remaining,
  s.amount,
  s.currency,
  s.auto_renew,
  CASE 
    WHEN s.status = 'expired' THEN true
    WHEN EXTRACT(DAY FROM (s.end_date - NOW())) <= 7 THEN true
    ELSE false
  END AS needs_renewal_alert
FROM agents a
LEFT JOIN subscriptions s ON a.id = s.agent_id AND s.status = 'active'
WHERE a.status = 'active';

-- =========================================
-- 9. SIMPLE HELPER FUNCTIONS
-- =========================================

-- Check if agent has active subscription
CREATE OR REPLACE FUNCTION has_active_subscription(p_agent_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1 FROM subscriptions
    WHERE agent_id = p_agent_id
    AND status = 'active'
    AND end_date > NOW()
  );
$$;

-- Get days until subscription expires
CREATE OR REPLACE FUNCTION days_until_expiry(p_agent_id UUID)
RETURNS INT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT EXTRACT(DAY FROM (end_date - NOW()))::INT
  FROM subscriptions
  WHERE agent_id = p_agent_id AND status = 'active'
  LIMIT 1;
$$;

-- =========================================
-- 10. RLS POLICIES
-- =========================================

ALTER TABLE subscription_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE payment_history ENABLE ROW LEVEL SECURITY;

-- Everyone can view the plan
CREATE POLICY "Anyone can view plan"
ON subscription_plans FOR SELECT
TO authenticated
USING (is_active = true);

-- Agents view their own subscription
CREATE POLICY "Agents view own subscription"
ON subscriptions FOR SELECT
TO authenticated
USING (agent_id = public.current_agent_id() OR public.is_admin());

-- Agents view their own payment history
CREATE POLICY "Agents view own payments"
ON payment_history FOR SELECT
TO authenticated
USING (agent_id = public.current_agent_id() OR public.is_admin());

-- =========================================
-- 11. COMMENTS
-- =========================================

COMMENT ON TABLE subscriptions IS 'Agent subscriptions - single plan model with monthly/yearly billing';
COMMENT ON VIEW vw_agent_subscription_status IS 'Dashboard view showing subscription status and renewal alerts';
COMMENT ON INDEX idx_subscriptions_one_active_per_agent IS 'Ensures only one active subscription per agent';

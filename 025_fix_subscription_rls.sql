-- 025_fix_subscription_rls.sql
-- Fix RLS policies for subscriptions table to use correct function names
-- current_agent_id() -> get_my_agent_id()
-- is_admin() -> check_is_admin()

-- =========================================
-- 1. DROP INCORRECT POLICIES
-- =========================================

DROP POLICY IF EXISTS "Agents view own subscription" ON subscriptions;
DROP POLICY IF EXISTS "Agents view own payments" ON payment_history;

-- =========================================
-- 2. CREATE CORRECT POLICIES FOR SUBSCRIPTIONS
-- =========================================

-- Agents can view their own subscription, Admins can view all
CREATE POLICY "Agents view own subscription"
ON subscriptions FOR SELECT
TO authenticated
USING (
  agent_id = public.get_my_agent_id() 
  OR 
  public.check_is_admin()
);

-- Only admins can update subscriptions (implicitly, usually via backend, but let's be safe)
-- Or maybe we don't need an update policy if updates happen via service role. 
-- But if we want admins to update via UI:
CREATE POLICY "Admins can update subscriptions"
ON subscriptions FOR UPDATE
TO authenticated
USING (public.check_is_admin());

-- =========================================
-- 3. CREATE CORRECT POLICIES FOR PAYMENT HISTORY
-- =========================================

-- Agents can view their own payment history, Admins can view all
CREATE POLICY "Agents view own payments"
ON payment_history FOR SELECT
TO authenticated
USING (
  agent_id = public.get_my_agent_id() 
  OR 
  public.check_is_admin()
);

-- =========================================
-- 4. VERIFICATION INSTRUCTIONS
-- =========================================
-- Run this in Supabase SQL Editor.
-- Then verify by checking the Agents Page as an admin.

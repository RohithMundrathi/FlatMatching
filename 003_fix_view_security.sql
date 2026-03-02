-- =========================================
-- MATCH_RESULTS TABLE - RLS POLICIES
-- =========================================

ALTER TABLE match_results ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Agents view own matches" ON match_results;
DROP POLICY IF EXISTS "Admins view all matches" ON match_results;
DROP POLICY IF EXISTS "Agents insert own matches" ON match_results;
DROP POLICY IF EXISTS "Admins insert matches" ON match_results;
DROP POLICY IF EXISTS "Agents update own matches" ON match_results;
DROP POLICY IF EXISTS "Admins update matches" ON match_results;
DROP POLICY IF EXISTS "Agents delete own matches" ON match_results;
DROP POLICY IF EXISTS "Admins delete matches" ON match_results;

-- SELECT Policies
CREATE POLICY "Agents view own matches"
ON match_results FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM tenants
    WHERE tenants.id = match_results.tenant_id
    AND tenants.agent_id = auth.uid()
  )
);

CREATE POLICY "Admins view all matches"
ON match_results FOR SELECT
TO authenticated
USING (public.is_admin());

-- INSERT Policies (for generate_all_matches function)
CREATE POLICY "Agents insert own matches"
ON match_results FOR INSERT
TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1 FROM tenants
    WHERE tenants.id = match_results.tenant_id
    AND tenants.agent_id = auth.uid()
  )
);

CREATE POLICY "Admins insert matches"
ON match_results FOR INSERT
TO authenticated
WITH CHECK (public.is_admin());

-- UPDATE Policies
CREATE POLICY "Agents update own matches"
ON match_results FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM tenants
    WHERE tenants.id = match_results.tenant_id
    AND tenants.agent_id = auth.uid()
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM tenants
    WHERE tenants.id = match_results.tenant_id
    AND tenants.agent_id = auth.uid()
  )
);

CREATE POLICY "Admins update matches"
ON match_results FOR UPDATE
TO authenticated
USING (public.is_admin());

-- DELETE Policies
CREATE POLICY "Agents delete own matches"
ON match_results FOR DELETE
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM tenants
    WHERE tenants.id = match_results.tenant_id
    AND tenants.agent_id = auth.uid()
  )
);

CREATE POLICY "Admins delete matches"
ON match_results FOR DELETE
TO authenticated
USING (public.is_admin());


-- =========================================
-- FUNCTION SECURITY
-- =========================================

-- Update functions to use agent_id from auth.uid()
DROP FUNCTION IF EXISTS public.calculate_tenant_flat_matches(uuid, uuid);
DROP FUNCTION IF EXISTS public.generate_all_matches(uuid);

-- Recreate calculate_tenant_flat_matches (no p_agent_id needed)
CREATE OR REPLACE FUNCTION public.calculate_tenant_flat_matches(
  p_tenant_id uuid
)
RETURNS TABLE(
  flat_id uuid,
  match_score numeric,
  match_color text,
  breakdown jsonb
) 
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_tenant RECORD;
  v_flat RECORD;
  v_agent_id uuid;
  v_location_score numeric := 0;
  v_availability_score numeric := 0;
  v_budget_score numeric := 0;
  v_tenant_type_score numeric := 0;
  v_bhk_score numeric := 0;
  v_furnishing_score numeric := 0;
  v_facing_score numeric := 0;
  v_sft_score numeric := 0;
  v_floor_score numeric := 0;
  v_move_in_score numeric := 0;
  v_total_score numeric := 0;
  v_tenant_type text;
  v_allowed_tenant_type text;
  v_furnishing_pref text;
  v_preferred_floor text;
  v_preferred_floor_num int;
  v_breakdown jsonb;
BEGIN
  -- Get current agent ID
  v_agent_id := auth.uid();
  
  -- Get tenant details (must belong to current agent)
  SELECT * INTO v_tenant 
  FROM tenants 
  WHERE id = p_tenant_id 
  AND agent_id = v_agent_id;

  IF v_tenant IS NULL THEN
    RAISE EXCEPTION 'Tenant not found or access denied';
  END IF;

  -- Loop through all flats for this agent
  FOR v_flat IN 
    SELECT * FROM flats 
    WHERE agent_id = v_agent_id
  LOOP
    v_location_score := 0;
    v_availability_score := 0;
    v_budget_score := 0;
    v_tenant_type_score := 0;
    v_bhk_score := 0;
    v_furnishing_score := 0;
    v_facing_score := 0;
    v_sft_score := 0;
    v_floor_score := 0;
    v_move_in_score := 0;
    v_total_score := 0;

    -- ============================================
    -- HARD FILTERS (Skip flat if these fail)
    -- ============================================
    
    -- 1) Location filter
    IF v_tenant.preferred_locations IS NOT NULL 
       AND array_length(v_tenant.preferred_locations, 1) > 0 THEN
      IF NOT (v_flat.location = ANY(v_tenant.preferred_locations)) THEN
        CONTINUE;
      END IF;
    END IF;

    -- 2) Availability filter
    IF NOT v_flat.available THEN
      CONTINUE;
    END IF;

    -- 3) BHK hard filter (OPTIONAL - uncomment if 2+ BHK difference should be excluded)
    -- IF ABS(v_tenant.bhk_type - v_flat.bhk_type) > 1 THEN
    --   CONTINUE;
    -- END IF;

    -- ============================================
    -- SCORING (Total: 110 points)
    -- ============================================

    -- Location (10 points) - Auto-awarded if passed filter
    v_location_score := 10;

    -- Availability (10 points) - Auto-awarded if passed filter
    v_availability_score := 10;

    -- Budget (25 points) - IMPROVED with stricter tolerance
    IF v_tenant.budget_min IS NOT NULL AND v_tenant.budget_max IS NOT NULL THEN
      IF v_flat.rent BETWEEN v_tenant.budget_min AND v_tenant.budget_max THEN
        v_budget_score := 25; -- Perfect fit within budget
      ELSIF v_flat.rent BETWEEN (v_tenant.budget_min - 3000) AND (v_tenant.budget_max + 3000) THEN
        v_budget_score := 12; -- Close but outside stated range
      ELSE
        v_budget_score := 0; -- Too far off
      END IF;
    ELSIF v_tenant.budget_max IS NOT NULL THEN
      -- Only max specified
      IF v_flat.rent <= v_tenant.budget_max THEN
        v_budget_score := 25;
      ELSIF v_flat.rent <= (v_tenant.budget_max + 3000) THEN
        v_budget_score := 12;
      END IF;
    ELSIF v_tenant.budget_min IS NOT NULL THEN
      -- Only min specified
      IF v_flat.rent >= v_tenant.budget_min THEN
        v_budget_score := 25;
      ELSIF v_flat.rent >= (v_tenant.budget_min - 3000) THEN
        v_budget_score := 12;
      END IF;
    ELSE
      -- No budget specified
      v_budget_score := 25;
    END IF;

    -- Tenant type (10 points)
    v_tenant_type := COALESCE((v_tenant.metadata->>'tenant_type'), NULL);
    v_allowed_tenant_type := COALESCE((v_flat.metadata->>'allowed_tenant_type'), NULL);

    IF v_tenant_type IS NULL OR v_tenant_type = '' THEN
      v_tenant_type_score := 10;
    ELSIF v_allowed_tenant_type IS NULL OR v_allowed_tenant_type = '' THEN
      v_tenant_type_score := 10;
    ELSIF lower(v_tenant_type) = lower(v_allowed_tenant_type) THEN
      v_tenant_type_score := 10;
    ELSE
      v_tenant_type_score := 0; -- Mismatch
    END IF;

    -- BHK (15 points) - IMPROVED weight
    IF v_tenant.bhk_type = v_flat.bhk_type THEN
      v_bhk_score := 15; -- Exact match
    ELSIF ABS(v_tenant.bhk_type - v_flat.bhk_type) = 1 THEN
      v_bhk_score := 7; -- One BHK difference
    ELSE
      v_bhk_score := 0; -- 2+ BHK difference (or use hard filter above)
    END IF;

    -- Furnishing type (10 points)
    v_furnishing_pref := COALESCE((v_tenant.metadata->>'furnishing_preference'), NULL);
    IF v_furnishing_pref IS NULL OR v_furnishing_pref = '' OR lower(v_furnishing_pref) = 'any' THEN
      v_furnishing_score := 10; -- No preference
    ELSIF v_flat.furnishing_type IS NOT NULL AND lower(v_flat.furnishing_type) = lower(v_furnishing_pref) THEN
      v_furnishing_score := 10; -- Exact match
    ELSE
      v_furnishing_score := 0; -- Mismatch
    END IF;

    -- Facing (10 points) - Adjusted logic to penalize mismatches
    IF v_tenant.facing IS NULL OR v_tenant.facing = '' THEN
      v_facing_score := 10; -- No preference
    ELSIF v_flat.facing IS NOT NULL AND lower(v_flat.facing) = lower(v_tenant.facing) THEN
      v_facing_score := 10; -- Exact match
    ELSIF v_flat.facing IS NOT NULL AND 
          substring(lower(v_flat.facing) FROM 1 FOR 1) = substring(lower(v_tenant.facing) FROM 1 FOR 1) THEN
      v_facing_score := 5; -- Partial match (e.g., N and NE)
    ELSE
      v_facing_score := 0; -- Mismatch
    END IF;

    -- SFT (10 points) - Adjust logic to exclude sft_max
    IF v_flat.sft IS NOT NULL AND v_tenant.sft_min IS NOT NULL THEN
      IF v_flat.sft >= v_tenant.sft_min THEN
        v_sft_score := 10; -- Meets minimum square footage
      ELSE
        v_sft_score := 0; -- Below minimum square footage
      END IF;
    ELSE
      v_sft_score := 10; -- No preference or data
    END IF;

    -- Floor (10 points) - IMPROVED with special cases
    v_preferred_floor := COALESCE(v_tenant.metadata->>'preferred_floor', v_tenant.metadata->>'floor_preference');
    IF v_preferred_floor IS NULL OR v_preferred_floor = '' OR v_flat.floor IS NULL THEN
      v_floor_score := 10; -- No preference
    ELSIF lower(v_preferred_floor) = 'ground' AND v_flat.floor = 0 THEN
      v_floor_score := 10;
    ELSIF lower(v_preferred_floor) LIKE 'top%' AND v_flat.metadata->>'is_top_floor' = 'true' THEN
      v_floor_score := 10;
    ELSIF v_preferred_floor ~ '^[0-9]+' THEN
      v_preferred_floor_num := (substring(v_preferred_floor FROM '^[0-9]+'))::int;
      IF v_flat.floor = v_preferred_floor_num THEN
        v_floor_score := 10;
      ELSIF ABS(v_flat.floor - v_preferred_floor_num) = 1 THEN
        v_floor_score := 5;
      ELSE
        v_floor_score := 0;
      END IF;
    END IF;

    -- Move-in date compatibility (10 points) - NEW!
    IF v_tenant.move_in_date IS NOT NULL AND v_flat.available_from IS NOT NULL THEN
      IF v_flat.available_from <= v_tenant.move_in_date THEN
        v_move_in_score := 10; -- Available when needed
      ELSIF v_flat.available_from <= (v_tenant.move_in_date + INTERVAL '15 days') THEN
        v_move_in_score := 5; -- Slightly delayed but workable
      ELSE
        v_move_in_score := 0; -- Too late
      END IF;
    ELSE
      v_move_in_score := 10; -- No constraint
    END IF;

    -- Calculate total score (0-110)
    v_total_score := v_location_score
                    + v_availability_score
                    + v_budget_score
                    + v_tenant_type_score
                    + v_bhk_score
                    + v_furnishing_score
                    + v_facing_score
                    + v_sft_score
                    + v_floor_score
                    + v_move_in_score;

    -- Build breakdown
    v_breakdown := jsonb_build_object(
      'location_score', v_location_score,
      'availability_score', v_availability_score,
      'budget_score', v_budget_score,
      'tenant_type_score', v_tenant_type_score,
      'bhk_score', v_bhk_score,
      'furnishing_score', v_furnishing_score,
      'facing_score', v_facing_score, -- Include facing score in breakdown
      'sft_score', v_sft_score,
      'floor_score', v_floor_score,
      'move_in_score', v_move_in_score,
      'tenant_bhk', v_tenant.bhk_type,
      'flat_bhk', v_flat.bhk_type,
      'tenant_budget_min', v_tenant.budget_min,
      'tenant_budget_max', v_tenant.budget_max,
      'flat_rent', v_flat.rent,
      'tenant_locations', v_tenant.preferred_locations,
      'flat_community_name', v_flat.community_name, -- Updated from flat_location
      'tenant_type', v_tenant_type,
      'flat_allowed_tenant_type', v_allowed_tenant_type,
      'tenant_furnishing_preference', v_furnishing_pref,
      'flat_furnishing_type', v_flat.furnishing_type,
      'tenant_facing', v_tenant.facing,
      'flat_facing', v_flat.facing,
      'tenant_sft_min', v_tenant.sft_min,
      'flat_sft', v_flat.sft,
      'flat_available', v_flat.available,
      'flat_floor', v_flat.floor,
      'tenant_preferred_floor', v_preferred_floor,
      'flat_available_from', v_flat.available_from,
      'tenant_move_in_date', v_tenant.move_in_date
    );

    -- Normalize score to 0-100 scale and clamp to valid range
    v_total_score := ROUND((v_total_score / 110.0) * 100, 2);
    v_total_score := GREATEST(0, LEAST(v_total_score, 100)); -- Clamp to 0-100

    -- Return result with adjusted color thresholds
    RETURN QUERY SELECT
      v_flat.id,
      v_total_score,
      CASE 
        WHEN v_total_score >= 85 THEN 'green'::text  -- Excellent match
        WHEN v_total_score >= 70 THEN 'yellow'::text -- Good match
        ELSE 'red'::text                              -- Poor match
      END,
      v_breakdown;
  END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Recreate generate_all_matches (no p_agent_id needed)
CREATE OR REPLACE FUNCTION public.generate_all_matches()
RETURNS TABLE(
  total_matches_created integer,
  high_matches integer,
  medium_matches integer,
  low_matches integer,
  cumulative_green_matches integer
) 
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_tenant RECORD;
  v_match RECORD;
  v_agent_id uuid;
  v_total integer := 0;
  v_high integer := 0;
  v_medium integer := 0;
  v_low integer := 0;
  v_cumulative_green integer := 0;
BEGIN
  -- Get current agent ID
  v_agent_id := auth.uid();
  
  -- Check if user is an agent
  IF NOT EXISTS (SELECT 1 FROM agents WHERE id = v_agent_id) THEN
    RAISE EXCEPTION 'Only agents can generate matches';
  END IF;

  -- Delete existing matches for this agent
  DELETE FROM match_results 
  WHERE tenant_id IN (SELECT id FROM tenants WHERE agent_id = v_agent_id);

  -- Generate matches for each tenant
  FOR v_tenant IN 
    SELECT id FROM tenants WHERE agent_id = v_agent_id
  LOOP
    FOR v_match IN 
      SELECT * FROM public.calculate_tenant_flat_matches(v_tenant.id)
      WHERE match_score >= 70  -- CHANGED: Only store good matches (70+)
    LOOP
      INSERT INTO match_results (tenant_id, flat_id, match_score, match_color, breakdown)
      VALUES (v_tenant.id, v_match.flat_id, v_match.match_score, v_match.match_color, v_match.breakdown)
      ON CONFLICT (tenant_id, flat_id) DO UPDATE SET
        match_score = v_match.match_score,
        match_color = v_match.match_color,
        breakdown = v_match.breakdown,
        calculated_at = NOW();

      v_total := v_total + 1;
      
      -- Only green (85+) and yellow (70-84) matches stored now
      IF v_match.match_color = 'green' THEN
        v_high := v_high + 1;
      ELSIF v_match.match_color = 'yellow' THEN
        v_medium := v_medium + 1;
      ELSE
        -- This should never happen with threshold 70, but keep for safety
        v_low := v_low + 1;
      END IF;
    END LOOP;
  END LOOP;

  -- Count cumulative green matches
  SELECT COUNT(*) INTO v_cumulative_green
  FROM match_results
  WHERE match_color = 'green';

  RETURN QUERY SELECT v_total, v_high, v_medium, v_low, v_cumulative_green;
END;
$$ LANGUAGE plpgsql;

-- Grant permissions
GRANT EXECUTE ON FUNCTION public.calculate_tenant_flat_matches(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.generate_all_matches() TO authenticated;

-- =========================================
-- USAGE EXAMPLES
-- =========================================

-- As an agent, generate matches for your tenants
SELECT * FROM public.generate_all_matches();

-- As an agent, view your match statistics
SELECT * FROM vw_match_statistics WHERE agent_id = auth.uid();

-- As an agent, view top matches
SELECT 
  mr.id,
  t.name as tenant_name,
  f.flat_no,
  f.community_name, -- Updated from f.location
  mr.match_score,
  mr.match_color,
  mr.breakdown
FROM match_results mr
JOIN tenants t ON mr.tenant_id = t.id
JOIN flats f ON mr.flat_id = f.id
WHERE t.agent_id = auth.uid()
ORDER BY mr.match_score DESC
LIMIT 10;

-- As admin, view all match statistics
SELECT * FROM vw_match_statistics ORDER BY total_matches DESC;

-- =========================================
-- VW_AGENT_DASHBOARD (ENHANCED)
-- =========================================
-- Purpose: Quick metrics for agent's home screen
-- Shows: Inventory, tenants, matches, and alerts

DROP VIEW IF EXISTS vw_agent_dashboard CASCADE;

CREATE VIEW vw_agent_dashboard
WITH (security_invoker = true)
AS
WITH
  flats_agg AS (
    SELECT agent_id,
           COUNT(*) AS total_flats,
           COUNT(*) FILTER (WHERE available) AS available_flats,
           COUNT(*) FILTER (WHERE NOT available) AS occupied_flats,
           -- NEW: Flats with no matches yet
           COUNT(*) FILTER (WHERE available AND id NOT IN (
             SELECT DISTINCT flat_id FROM match_results
           )) AS unmatched_available_flats,
           COUNT(*) FILTER (WHERE location IS NOT NULL) AS flats_with_location -- Updated from community_name
    FROM flats
    GROUP BY agent_id
  ),
  tenants_agg AS (
    SELECT agent_id, 
           COUNT(*) AS total_tenants,
           -- NEW: Tenants with no matches found
           COUNT(*) FILTER (WHERE id NOT IN (
             SELECT DISTINCT tenant_id FROM match_results
           )) AS tenants_without_matches,
           -- NEW: Active tenants (move-in date in next 60 days or null)
           COUNT(*) FILTER (WHERE 
             move_in_date IS NULL OR 
             move_in_date >= CURRENT_DATE AND 
             move_in_date <= CURRENT_DATE + INTERVAL '60 days'
           ) AS active_tenants
    FROM tenants
    GROUP BY agent_id
  ),
  matches_agg AS (
    SELECT t.agent_id,
           COUNT(DISTINCT mr.id) AS total_matches,
           -- By color
           SUM(CASE WHEN mr.match_color='green'  THEN 1 ELSE 0 END) AS green_matches,
           SUM(CASE WHEN mr.match_color='yellow' THEN 1 ELSE 0 END) AS yellow_matches,
           -- NEW: Average score
           ROUND(AVG(mr.match_score)::numeric, 1) AS avg_match_score,
           -- NEW: Tenants with at least one green match
           COUNT(DISTINCT CASE WHEN mr.match_color='green' THEN mr.tenant_id END) AS tenants_with_green_matches,
           -- NEW: Last calculation time
           MAX(mr.calculated_at) AS last_match_calculation
    FROM match_results mr
    JOIN tenants t ON t.id = mr.tenant_id
    GROUP BY t.agent_id
  )
SELECT 
  a.id,
  a.name,
  a.email,
  a.phone,
  a.created_at AS agent_since,
  -- Flats metrics
  COALESCE(fa.total_flats, 0) AS total_flats,
  COALESCE(fa.available_flats, 0) AS available_flats,
  COALESCE(fa.occupied_flats, 0) AS occupied_flats,
  COALESCE(fa.unmatched_available_flats, 0) AS unmatched_available_flats,
  COALESCE(fa.flats_with_location, 0) AS flats_with_location, -- Updated from community_name
  -- Tenants metrics
  COALESCE(ta.total_tenants, 0) AS total_tenants,
  COALESCE(ta.active_tenants, 0) AS active_tenants,
  COALESCE(ta.tenants_without_matches, 0) AS tenants_without_matches,
  -- Matches metrics
  COALESCE(ma.total_matches, 0) AS total_matches,
  COALESCE(ma.green_matches, 0) AS green_matches,
  COALESCE(ma.yellow_matches, 0) AS yellow_matches,
  COALESCE(ma.avg_match_score, 0) AS avg_match_score,
  COALESCE(ma.tenants_with_green_matches, 0) AS tenants_with_green_matches,
  ma.last_match_calculation,
  -- NEW: Health indicators
  CASE 
    WHEN COALESCE(ma.total_matches, 0) = 0 THEN 'needs_matching'
    WHEN ma.last_match_calculation < NOW() - INTERVAL '7 days' THEN 'stale_matches'
    WHEN COALESCE(ta.tenants_without_matches, 0) > 0 THEN 'has_unmatched_tenants'
    ELSE 'healthy'
  END AS dashboard_status
FROM agents a
LEFT JOIN flats_agg fa ON fa.agent_id = a.id
LEFT JOIN tenants_agg ta ON ta.agent_id = a.id
LEFT JOIN matches_agg ma ON ma.agent_id = a.id;

GRANT SELECT ON vw_agent_dashboard TO authenticated;

-- =========================================
-- VW_TENANT_MATCHES_DETAILED (ENHANCED)
-- =========================================
-- Purpose: Detailed view of tenant-flat matches for showing to clients
-- Shows: All match details with key attributes extracted from breakdown

DROP VIEW IF EXISTS vw_tenant_matches_detailed CASCADE;

CREATE VIEW vw_tenant_matches_detailed
WITH (security_invoker = true)
AS
SELECT 
  -- Tenant info
  t.id AS tenant_id,
  t.name AS tenant_name,
  t.phone AS tenant_phone,
  t.bhk_type AS tenant_bhk,
  t.budget_min,
  t.budget_max,
  t.move_in_date,
  t.preferred_locations,
  
  -- Flat info
  f.id AS flat_id,
  f.flat_no,
  f.bhk_type AS flat_bhk,
  f.rent AS flat_rent,
  f.sft AS flat_sft,
  f.location AS flat_location, -- Updated from community_name
  f.community_name AS flat_community_name, -- Updated from address
  f.furnishing_type AS flat_furnishing,
  f.facing AS flat_facing,
  f.floor AS flat_floor,
  f.available_from,
  f.available AS flat_available,
  
  -- Match info
  mr.match_score,
  mr.match_color,
  mr.calculated_at,
  
  -- NEW: Extract key scores from breakdown for quick filtering
  (mr.breakdown->>'budget_score')::numeric AS budget_score,
  (mr.breakdown->>'bhk_score')::numeric AS bhk_score,
  (mr.breakdown->>'location_score')::numeric AS location_score,
  (mr.breakdown->>'move_in_score')::numeric AS move_in_score,
  (mr.breakdown->>'furnishing_score')::numeric AS furnishing_score,
  
  -- NEW: Budget analysis
  CASE
    WHEN (mr.breakdown->>'budget_score')::numeric >= 25 THEN 'within_budget'
    WHEN (mr.breakdown->>'budget_score')::numeric >= 12 THEN 'slightly_over'
    ELSE 'out_of_budget'
  END AS budget_status,
  
  -- NEW: Move-in compatibility
  CASE
    WHEN f.available_from IS NULL THEN 'available_now'
    WHEN f.available_from <= t.move_in_date THEN 'available_on_time'
    WHEN f.available_from <= t.move_in_date + INTERVAL '15 days' THEN 'slight_delay'
    ELSE 'significant_delay'
  END AS move_in_compatibility,
  
  -- Full breakdown for detailed view
  mr.breakdown,
  
  -- Agent info
  a.name AS agent_name,
  a.phone AS agent_phone,
  a.email AS agent_email
FROM tenants t
JOIN match_results mr ON t.id = mr.tenant_id
JOIN flats f ON mr.flat_id = f.id
JOIN agents a ON t.agent_id = a.id
WHERE mr.match_color IN ('green', 'yellow')  -- Only show good matches
ORDER BY mr.match_score DESC, mr.calculated_at DESC;

GRANT SELECT ON vw_tenant_matches_detailed TO authenticated;

-- =========================================
-- VW_MATCH_STATISTICS (ENHANCED)
-- =========================================
-- Purpose: Analytics dashboard for agent performance tracking
-- Shows: Comprehensive matching statistics and trends

DROP VIEW IF EXISTS vw_match_statistics CASCADE;

CREATE VIEW vw_match_statistics
WITH (security_invoker = true)
AS
SELECT 
  a.id AS agent_id,
  a.name AS agent_name,
  a.email AS agent_email,
  
  -- Inventory stats
  COUNT(DISTINCT f.id) AS total_flats,
  COUNT(DISTINCT f.id) FILTER (WHERE f.available) AS available_flats,
  COUNT(DISTINCT t.id) AS total_tenants,
  
  -- Match stats
  COUNT(DISTINCT mr.tenant_id) AS tenants_with_matches,
  COUNT(DISTINCT mr.flat_id) AS flats_with_matches,
  COUNT(mr.id) AS total_matches,
  COUNT(mr.id) FILTER (WHERE mr.match_color = 'green') AS green_matches,
  COUNT(mr.id) FILTER (WHERE mr.match_color = 'yellow') AS yellow_matches,
  
  -- NEW: Match quality metrics
  ROUND(AVG(mr.match_score)::numeric, 2) AS avg_match_score,
  ROUND(AVG(mr.match_score) FILTER (WHERE mr.match_color = 'green')::numeric, 2) AS avg_green_score,
  ROUND(AVG(mr.match_score) FILTER (WHERE mr.match_color = 'yellow')::numeric, 2) AS avg_yellow_score,
  
  -- NEW: Success metrics
  ROUND(
    COUNT(DISTINCT mr.tenant_id)::numeric / 
    NULLIF(COUNT(DISTINCT t.id), 0) * 100, 
    1
  ) AS match_success_rate_pct,
  
  ROUND(
    COUNT(mr.id) FILTER (WHERE mr.match_color = 'green')::numeric / 
    NULLIF(COUNT(mr.id), 0) * 100, 
    1
  ) AS green_match_rate_pct,
  
  -- NEW: Average matches per tenant/flat
  ROUND(
    COUNT(mr.id)::numeric / NULLIF(COUNT(DISTINCT mr.tenant_id), 0), 
    1
  ) AS avg_matches_per_tenant,
  
  ROUND(
    COUNT(mr.id)::numeric / NULLIF(COUNT(DISTINCT mr.flat_id), 0), 
    1
  ) AS avg_matches_per_flat,
  
  -- NEW: Unmatched entities (potential issues)
  COUNT(DISTINCT t.id) FILTER (WHERE t.id NOT IN (
    SELECT DISTINCT tenant_id FROM match_results
  )) AS tenants_without_matches,
  
  COUNT(DISTINCT f.id) FILTER (WHERE f.available AND f.id NOT IN (
    SELECT DISTINCT flat_id FROM match_results
  )) AS available_flats_without_matches,
  
  -- Timestamps
  MAX(mr.calculated_at) AS last_calculated_at,
  MAX(mr.calculated_at) < NOW() - INTERVAL '7 days' AS matches_are_stale
FROM agents a
LEFT JOIN tenants t ON a.id = t.agent_id
LEFT JOIN flats f ON a.id = f.agent_id
LEFT JOIN match_results mr ON t.id = mr.tenant_id
GROUP BY a.id, a.name, a.email;

GRANT SELECT ON vw_match_statistics TO authenticated;

-- =========================================
-- NEW: VW_TENANT_MATCH_SUMMARY
-- =========================================
-- Purpose: Quick summary per tenant showing best matches
-- Shows: Top 3 matches per tenant with key info

DROP VIEW IF EXISTS vw_tenant_match_summary CASCADE;

CREATE VIEW vw_tenant_match_summary
WITH (security_invoker = true)
AS
WITH ranked_matches AS (
  SELECT 
    mr.tenant_id,
    mr.flat_id,
    mr.match_score,
    mr.match_color,
    f.flat_no,
    f.community_name AS flat_community_name, -- Updated from flat_location
    f.rent,
    f.bhk_type,
    ROW_NUMBER() OVER (
      PARTITION BY mr.tenant_id 
      ORDER BY mr.match_score DESC, mr.calculated_at DESC
    ) AS match_rank
  FROM match_results mr
  JOIN flats f ON mr.flat_id = f.id
  WHERE mr.match_color IN ('green', 'yellow')
)
SELECT 
  t.id AS tenant_id,
  t.name AS tenant_name,
  t.phone AS tenant_phone,
  t.bhk_type AS tenant_bhk,
  t.budget_min,
  t.budget_max,
  -- Best match
  rm1.flat_id AS best_match_flat_id,
  rm1.flat_no AS best_match_flat_no,
  rm1.flat_community_name AS best_match_community_name, -- Updated from address
  rm1.rent AS best_match_rent,
  rm1.match_score AS best_match_score,
  rm1.match_color AS best_match_color,
  -- Total matches count
  COUNT(mr.id) AS total_matches,
  COUNT(mr.id) FILTER (WHERE mr.match_color = 'green') AS green_count,
  COUNT(mr.id) FILTER (WHERE mr.match_color = 'yellow') AS yellow_count,
  -- Agent info
  a.name AS agent_name,
  a.id AS agent_id
FROM tenants t
LEFT JOIN ranked_matches rm1 ON t.id = rm1.tenant_id AND rm1.match_rank = 1
LEFT JOIN match_results mr ON t.id = mr.tenant_id
LEFT JOIN agents a ON t.agent_id = a.id
GROUP BY 
  t.id, t.name, t.phone, t.bhk_type, t.budget_min, t.budget_max,
  rm1.flat_id, rm1.flat_no, rm1.flat_community_name, rm1.rent, rm1.match_score, rm1.match_color,
  a.name, a.id
ORDER BY rm1.match_score DESC NULLS LAST;

GRANT SELECT ON vw_tenant_match_summary TO authenticated;



-- =========================================
-- COMMENTS
-- =========================================

COMMENT ON VIEW vw_agent_dashboard IS 
'Dashboard stats view with SECURITY INVOKER - respects RLS policies of underlying tables';

COMMENT ON VIEW vw_tenant_matches_detailed IS 
'Tenant-flat matches view with SECURITY INVOKER - respects RLS policies of underlying tables';

COMMENT ON VIEW vw_match_statistics IS 
'Match statistics view with SECURITY INVOKER - respects RLS policies of underlying tables';
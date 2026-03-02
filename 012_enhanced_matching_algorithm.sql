-- =========================================
-- 012_enhanced_matching_algorithm.sql
-- IMPROVED TENANT-PROPERTY MATCHING ALGORITHM
-- =========================================
-- 
-- This file contains enhancements to the matching algorithm with:
-- 1. More granular scoring criteria
-- 2. Weighted scoring based on tenant priorities
-- 3. Community/Society matching
-- 4. Balcony preferences
-- 5. Amenity matching
-- 6. Pet-friendly matching
-- 7. Freshness scoring (newer listings preferred)
-- 8. Decay for stale matches
--
-- Run this AFTER 003_fix_view_security.sql
-- =========================================


-- =========================================
-- ENHANCED MATCHING FUNCTION
-- =========================================

DROP FUNCTION IF EXISTS public.calculate_tenant_flat_matches_v2(uuid);

CREATE OR REPLACE FUNCTION public.calculate_tenant_flat_matches_v2(
  p_tenant_id uuid
)
RETURNS TABLE(
  flat_id uuid,
  match_score numeric,
  match_color text,
  breakdown jsonb,
  match_reasons text[],
  deal_breakers text[]
) 
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_tenant RECORD;
  v_flat RECORD;
  v_agent_id uuid;
  
  -- Score variables (Total: 150 points for normalization to 100)
  v_location_score numeric := 0;
  v_community_score numeric := 0;
  v_availability_score numeric := 0;
  v_budget_score numeric := 0;
  v_tenant_type_score numeric := 0;
  v_bhk_score numeric := 0;
  v_furnishing_score numeric := 0;
  v_facing_score numeric := 0;
  v_sft_score numeric := 0;
  v_floor_score numeric := 0;
  v_move_in_score numeric := 0;
  v_balcony_score numeric := 0;
  v_amenity_score numeric := 0;
  v_pet_score numeric := 0;
  v_freshness_score numeric := 0;
  v_total_score numeric := 0;
  
  -- Metadata variables
  v_tenant_type text;
  v_allowed_tenant_type text;
  v_furnishing_pref text;
  v_preferred_floor text;
  v_preferred_floor_num int;
  v_preferred_community text;
  v_preferred_balconies int;
  v_facing_preferences text[];
  v_tenant_amenities text[];
  v_flat_amenities text[];
  v_matched_amenities int := 0;
  
  -- Output helpers
  v_breakdown jsonb;
  v_reasons text[] := '{}';
  v_deal_breakers text[] := '{}';
  v_days_since_listed int;
  
  -- Configurable weights (can be moved to tenant preferences later)
  v_weight_location numeric := 1.0;
  v_weight_budget numeric := 1.5;    -- Budget is most important
  v_weight_bhk numeric := 1.3;       -- BHK is very important
  v_weight_furnishing numeric := 0.8;
BEGIN
  v_agent_id := auth.uid();
  
  -- Get tenant details
  SELECT * INTO v_tenant 
  FROM tenants 
  WHERE id = p_tenant_id 
  AND agent_id = v_agent_id;

  IF v_tenant IS NULL THEN
    RAISE EXCEPTION 'Tenant not found or access denied';
  END IF;

  -- Extract tenant preferences from metadata
  v_preferred_community := COALESCE(v_tenant.metadata->>'preferred_community', NULL);
  v_preferred_balconies := COALESCE((v_tenant.metadata->>'balcony_preference')::int, NULL);
  v_facing_preferences := COALESCE(
    ARRAY(SELECT jsonb_array_elements_text(v_tenant.metadata->'facing_preferences')),
    CASE WHEN v_tenant.facing IS NOT NULL THEN ARRAY[v_tenant.facing] ELSE NULL END
  );
  v_tenant_amenities := COALESCE(
    ARRAY(SELECT jsonb_array_elements_text(v_tenant.metadata->'preferred_amenities')),
    '{}'::text[]
  );

  -- Loop through all available flats
  FOR v_flat IN 
    SELECT f.*, 
           EXTRACT(day FROM (NOW() - f.created_at)) as days_old
    FROM flats f
    WHERE f.agent_id = v_agent_id
  LOOP
    -- Reset scores and arrays for each flat
    v_location_score := 0;
    v_community_score := 0;
    v_availability_score := 0;
    v_budget_score := 0;
    v_tenant_type_score := 0;
    v_bhk_score := 0;
    v_furnishing_score := 0;
    v_facing_score := 0;
    v_sft_score := 0;
    v_floor_score := 0;
    v_move_in_score := 0;
    v_balcony_score := 0;
    v_amenity_score := 0;
    v_pet_score := 0;
    v_freshness_score := 0;
    v_total_score := 0;
    v_reasons := '{}';
    v_deal_breakers := '{}';

    -- ============================================
    -- HARD FILTERS (Deal Breakers)
    -- ============================================
    
    -- 1) Location filter
    IF v_tenant.preferred_locations IS NOT NULL 
       AND array_length(v_tenant.preferred_locations, 1) > 0 THEN
      IF NOT (v_flat.location = ANY(v_tenant.preferred_locations)) THEN
        CONTINUE; -- Skip this flat
      END IF;
    END IF;

    -- 2) Availability filter
    IF NOT v_flat.available THEN
      CONTINUE;
    END IF;

    -- 3) Strict budget filter (can't exceed max by more than 20%)
    IF v_tenant.budget_max IS NOT NULL AND v_flat.rent > (v_tenant.budget_max * 1.2) THEN
      CONTINUE;
    END IF;

    -- ============================================
    -- SCORING SYSTEM (Total: 150 points → normalized to 100)
    -- ============================================

    -- 1) LOCATION MATCH (15 points)
    IF v_tenant.preferred_locations IS NOT NULL 
       AND array_length(v_tenant.preferred_locations, 1) > 0 THEN
      IF v_flat.location = ANY(v_tenant.preferred_locations) THEN
        v_location_score := 15;
        v_reasons := array_append(v_reasons, 'Location matches preference');
      END IF;
    ELSE
      v_location_score := 15; -- No preference = full score
    END IF;

    -- 2) COMMUNITY/SOCIETY MATCH (10 points) - NEW!
    IF v_preferred_community IS NOT NULL AND v_preferred_community != '' THEN
      IF v_flat.community_name IS NOT NULL AND 
         lower(v_flat.community_name) LIKE '%' || lower(v_preferred_community) || '%' THEN
        v_community_score := 10;
        v_reasons := array_append(v_reasons, 'Preferred community match');
      ELSE
        v_community_score := 0;
      END IF;
    ELSE
      v_community_score := 10; -- No preference
    END IF;

    -- 3) AVAILABILITY (5 points)
    v_availability_score := 5; -- Already filtered, so always available

    -- 4) BUDGET MATCH (30 points - heavily weighted)
    IF v_tenant.budget_min IS NOT NULL AND v_tenant.budget_max IS NOT NULL THEN
      IF v_flat.rent BETWEEN v_tenant.budget_min AND v_tenant.budget_max THEN
        v_budget_score := 30;
        v_reasons := array_append(v_reasons, 'Within budget');
      ELSIF v_flat.rent BETWEEN (v_tenant.budget_min * 0.9) AND v_tenant.budget_min THEN
        v_budget_score := 28; -- Slightly under budget (might be less desirable area)
        v_reasons := array_append(v_reasons, 'Below budget range');
      ELSIF v_flat.rent BETWEEN v_tenant.budget_max AND (v_tenant.budget_max * 1.05) THEN
        v_budget_score := 22; -- 5% over max
        v_reasons := array_append(v_reasons, 'Slightly over budget (5%)');
      ELSIF v_flat.rent BETWEEN (v_tenant.budget_max * 1.05) AND (v_tenant.budget_max * 1.1) THEN
        v_budget_score := 15; -- 5-10% over max
        v_reasons := array_append(v_reasons, 'Over budget (5-10%)');
      ELSIF v_flat.rent BETWEEN (v_tenant.budget_max * 1.1) AND (v_tenant.budget_max * 1.2) THEN
        v_budget_score := 8; -- 10-20% over max
        v_deal_breakers := array_append(v_deal_breakers, 'Over budget by 10-20%');
      ELSE
        v_budget_score := 0;
      END IF;
    ELSE
      v_budget_score := 30; -- No budget specified
    END IF;

    -- 5) TENANT TYPE MATCH (10 points)
    v_tenant_type := COALESCE(v_tenant.metadata->>'tenant_type', v_tenant.tenant_type, NULL);
    v_allowed_tenant_type := COALESCE(v_flat.metadata->>'allowed_tenant_type', NULL);

    IF v_tenant_type IS NULL OR v_tenant_type = '' THEN
      v_tenant_type_score := 10;
    ELSIF v_allowed_tenant_type IS NULL OR v_allowed_tenant_type = '' OR 
          lower(v_allowed_tenant_type) = 'any' THEN
      v_tenant_type_score := 10;
    ELSIF lower(v_tenant_type) = lower(v_allowed_tenant_type) THEN
      v_tenant_type_score := 10;
      v_reasons := array_append(v_reasons, 'Tenant type matches');
    ELSIF lower(v_allowed_tenant_type) = 'family' AND lower(v_tenant_type) = 'bachelors' THEN
      v_tenant_type_score := 0;
      v_deal_breakers := array_append(v_deal_breakers, 'Property requires family tenant');
    ELSE
      v_tenant_type_score := 0;
      v_deal_breakers := array_append(v_deal_breakers, 'Tenant type mismatch');
    END IF;

    -- 6) BHK MATCH (20 points - important)
    IF v_tenant.bhk_type = v_flat.bhk_type THEN
      v_bhk_score := 20;
      v_reasons := array_append(v_reasons, 'Exact BHK match');
    ELSIF ABS(v_tenant.bhk_type - v_flat.bhk_type) = 1 THEN
      v_bhk_score := 12; -- One BHK off
      IF v_flat.bhk_type > v_tenant.bhk_type THEN
        v_reasons := array_append(v_reasons, 'Larger BHK available (+1)');
      ELSE
        v_reasons := array_append(v_reasons, 'Smaller BHK (-1)');
      END IF;
    ELSE
      v_bhk_score := 0;
      v_deal_breakers := array_append(v_deal_breakers, 'BHK difference > 1');
    END IF;

    -- 7) FURNISHING MATCH (10 points)
    v_furnishing_pref := COALESCE(
      v_tenant.metadata->>'furnishing_preference',
      v_tenant.furnishing_type,
      NULL
    );
    
    IF v_furnishing_pref IS NULL OR v_furnishing_pref = '' OR lower(v_furnishing_pref) = 'any' THEN
      v_furnishing_score := 10;
    ELSIF v_flat.furnishing_type IS NOT NULL THEN
      IF lower(v_flat.furnishing_type) = lower(v_furnishing_pref) THEN
        v_furnishing_score := 10;
        v_reasons := array_append(v_reasons, 'Furnishing matches preference');
      ELSIF (lower(v_furnishing_pref) = 'furnished' OR lower(v_furnishing_pref) = 'fully_furnished') 
            AND lower(v_flat.furnishing_type) = 'semi_furnished' THEN
        v_furnishing_score := 6; -- Semi is partial match for furnished
        v_reasons := array_append(v_reasons, 'Semi-furnished (wanted fully)');
      ELSIF lower(v_furnishing_pref) = 'semi_furnished' 
            AND (lower(v_flat.furnishing_type) = 'fully_furnished' OR lower(v_flat.furnishing_type) = 'furnished') THEN
        v_furnishing_score := 8; -- Fully is acceptable for semi preference
        v_reasons := array_append(v_reasons, 'Fully furnished (wanted semi)');
      ELSE
        v_furnishing_score := 0;
      END IF;
    ELSE
      v_furnishing_score := 10; -- No furnishing info on flat
    END IF;

    -- 8) FACING MATCH (8 points)
    IF v_facing_preferences IS NULL OR array_length(v_facing_preferences, 1) = 0 THEN
      v_facing_score := 8; -- No preference
    ELSIF 'ANY' = ANY(v_facing_preferences) THEN
      v_facing_score := 8; -- Any facing accepted
    ELSIF v_flat.facing IS NOT NULL THEN
      IF v_flat.facing = ANY(v_facing_preferences) THEN
        v_facing_score := 8;
        v_reasons := array_append(v_reasons, 'Facing direction matches');
      ELSIF substring(v_flat.facing FROM 1 FOR 1) = ANY(
        SELECT substring(f FROM 1 FOR 1) FROM unnest(v_facing_preferences) AS f
      ) THEN
        v_facing_score := 4; -- Partial match (N matches NE, NW)
      ELSE
        v_facing_score := 0;
      END IF;
    ELSE
      v_facing_score := 8; -- No facing info on flat
    END IF;

    -- 9) SQUARE FOOTAGE MATCH (10 points)
    IF v_flat.sft IS NOT NULL AND v_tenant.sft_min IS NOT NULL THEN
      IF v_flat.sft >= v_tenant.sft_min THEN
        v_sft_score := 10;
        v_reasons := array_append(v_reasons, 'Meets minimum size requirement');
      ELSIF v_flat.sft >= (v_tenant.sft_min * 0.9) THEN
        v_sft_score := 5; -- Within 10% of minimum
        v_reasons := array_append(v_reasons, 'Slightly smaller than minimum');
      ELSE
        v_sft_score := 0;
        v_deal_breakers := array_append(v_deal_breakers, 'Too small');
      END IF;
    ELSE
      v_sft_score := 10;
    END IF;

    -- 10) FLOOR PREFERENCE (8 points)
    v_preferred_floor := COALESCE(
      v_tenant.metadata->>'preferred_floor', 
      v_tenant.preferred_floor::text,
      NULL
    );
    
    IF v_preferred_floor IS NULL OR v_preferred_floor = '' THEN
      v_floor_score := 8;
    ELSIF v_flat.floor IS NULL AND v_flat.metadata->>'floor' IS NULL THEN
      v_floor_score := 8; -- No floor info
    ELSE
      CASE lower(v_preferred_floor)
        WHEN 'ground', 'lower' THEN
          IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) <= 2 THEN
            v_floor_score := 8;
            v_reasons := array_append(v_reasons, 'Lower floor as preferred');
          ELSE
            v_floor_score := 2;
          END IF;
        WHEN 'middle' THEN
          IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) BETWEEN 3 AND 10 THEN
            v_floor_score := 8;
          ELSE
            v_floor_score := 4;
          END IF;
        WHEN 'upper', 'top', 'high' THEN
          IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) > 10 OR
             (v_flat.metadata->>'is_top_floor')::boolean = true THEN
            v_floor_score := 8;
            v_reasons := array_append(v_reasons, 'High floor as preferred');
          ELSE
            v_floor_score := 3;
          END IF;
        ELSE
          -- Numeric floor preference
          IF v_preferred_floor ~ '^[0-9]+' THEN
            v_preferred_floor_num := (substring(v_preferred_floor FROM '^[0-9]+'))::int;
            IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) = v_preferred_floor_num THEN
              v_floor_score := 8;
            ELSIF ABS(COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) - v_preferred_floor_num) <= 2 THEN
              v_floor_score := 5;
            ELSE
              v_floor_score := 2;
            END IF;
          END IF;
      END CASE;
    END IF;

    -- 11) MOVE-IN DATE COMPATIBILITY (8 points)
    IF v_tenant.move_in_date IS NOT NULL THEN
      IF v_flat.available_from IS NULL OR v_flat.available_from <= v_tenant.move_in_date THEN
        v_move_in_score := 8;
        v_reasons := array_append(v_reasons, 'Available when needed');
      ELSIF v_flat.available_from <= (v_tenant.move_in_date + INTERVAL '7 days') THEN
        v_move_in_score := 6;
        v_reasons := array_append(v_reasons, 'Available within a week');
      ELSIF v_flat.available_from <= (v_tenant.move_in_date + INTERVAL '30 days') THEN
        v_move_in_score := 3;
        v_reasons := array_append(v_reasons, 'Available within a month');
      ELSE
        v_move_in_score := 0;
        v_deal_breakers := array_append(v_deal_breakers, 'Not available until much later');
      END IF;
    ELSE
      v_move_in_score := 8;
    END IF;

    -- 12) BALCONY MATCH (6 points) - NEW!
    IF v_preferred_balconies IS NOT NULL THEN
      IF v_flat.balconies IS NOT NULL THEN
        IF v_flat.balconies >= v_preferred_balconies THEN
          v_balcony_score := 6;
          IF v_flat.balconies > v_preferred_balconies THEN
            v_reasons := array_append(v_reasons, 'Extra balconies');
          ELSE
            v_reasons := array_append(v_reasons, 'Balcony count matches');
          END IF;
        ELSIF v_flat.balconies = v_preferred_balconies - 1 THEN
          v_balcony_score := 3;
        ELSE
          v_balcony_score := 0;
        END IF;
      ELSE
        v_balcony_score := 3; -- Unknown balcony count
      END IF;
    ELSE
      v_balcony_score := 6; -- No preference
    END IF;

    -- 13) AMENITY MATCH (10 points) - NEW!
    IF array_length(v_tenant_amenities, 1) > 0 AND v_flat.amenities IS NOT NULL THEN
      v_flat_amenities := v_flat.amenities;
      v_matched_amenities := (
        SELECT COUNT(*) 
        FROM unnest(v_tenant_amenities) AS wanted
        WHERE wanted = ANY(v_flat_amenities)
      );
      
      IF v_matched_amenities >= array_length(v_tenant_amenities, 1) THEN
        v_amenity_score := 10;
        v_reasons := array_append(v_reasons, 'All amenities available');
      ELSIF v_matched_amenities > 0 THEN
        v_amenity_score := ROUND((v_matched_amenities::numeric / array_length(v_tenant_amenities, 1)) * 10);
        v_reasons := array_append(v_reasons, v_matched_amenities || ' of ' || array_length(v_tenant_amenities, 1) || ' amenities');
      ELSE
        v_amenity_score := 0;
      END IF;
    ELSE
      v_amenity_score := 10; -- No amenity preference or flat has no amenities listed
    END IF;

    -- 14) PET FRIENDLY MATCH (5 points) - NEW!
    IF v_tenant.pet_friendly THEN
      IF (v_flat.metadata->>'pet_friendly')::boolean = true THEN
        v_pet_score := 5;
        v_reasons := array_append(v_reasons, 'Pet friendly');
      ELSIF (v_flat.metadata->>'pet_friendly') IS NULL THEN
        v_pet_score := 2; -- Unknown
      ELSE
        v_pet_score := 0;
        v_deal_breakers := array_append(v_deal_breakers, 'Not pet friendly');
      END IF;
    ELSE
      v_pet_score := 5; -- No pet = no concern
    END IF;

    -- 15) FRESHNESS SCORE (5 points) - NEW!
    -- Prefer recently listed properties
    v_days_since_listed := COALESCE(v_flat.days_old::int, 0);
    IF v_days_since_listed <= 7 THEN
      v_freshness_score := 5;
      v_reasons := array_append(v_reasons, 'Recently listed');
    ELSIF v_days_since_listed <= 30 THEN
      v_freshness_score := 4;
    ELSIF v_days_since_listed <= 60 THEN
      v_freshness_score := 2;
    ELSE
      v_freshness_score := 0;
    END IF;

    -- ============================================
    -- CALCULATE TOTAL SCORE
    -- ============================================
    -- Max possible: 150 points
    v_total_score := v_location_score
                    + v_community_score
                    + v_availability_score
                    + v_budget_score
                    + v_tenant_type_score
                    + v_bhk_score
                    + v_furnishing_score
                    + v_facing_score
                    + v_sft_score
                    + v_floor_score
                    + v_move_in_score
                    + v_balcony_score
                    + v_amenity_score
                    + v_pet_score
                    + v_freshness_score;

    -- Normalize to 0-100 scale
    v_total_score := ROUND((v_total_score / 150.0) * 100, 2);
    v_total_score := GREATEST(0, LEAST(v_total_score, 100));

    -- ============================================
    -- BUILD BREAKDOWN
    -- ============================================
    v_breakdown := jsonb_build_object(
      'scores', jsonb_build_object(
        'location', v_location_score,
        'community', v_community_score,
        'availability', v_availability_score,
        'budget', v_budget_score,
        'tenant_type', v_tenant_type_score,
        'bhk', v_bhk_score,
        'furnishing', v_furnishing_score,
        'facing', v_facing_score,
        'sft', v_sft_score,
        'floor', v_floor_score,
        'move_in', v_move_in_score,
        'balcony', v_balcony_score,
        'amenities', v_amenity_score,
        'pet', v_pet_score,
        'freshness', v_freshness_score
      ),
      'comparison', jsonb_build_object(
        'tenant_bhk', v_tenant.bhk_type,
        'flat_bhk', v_flat.bhk_type,
        'tenant_budget', jsonb_build_object('min', v_tenant.budget_min, 'max', v_tenant.budget_max),
        'flat_rent', v_flat.rent,
        'tenant_sft_min', v_tenant.sft_min,
        'flat_sft', v_flat.sft,
        'tenant_locations', v_tenant.preferred_locations,
        'flat_location', v_flat.location,
        'flat_community', v_flat.community_name
      ),
      'meta', jsonb_build_object(
        'calculated_at', NOW(),
        'days_since_listed', v_days_since_listed,
        'matched_amenities', v_matched_amenities
      )
    );

    -- ============================================
    -- RETURN RESULT
    -- ============================================
    RETURN QUERY SELECT
      v_flat.id,
      v_total_score,
      CASE 
        WHEN v_total_score >= 85 THEN 'green'::text
        WHEN v_total_score >= 70 THEN 'yellow'::text
        ELSE 'red'::text
      END,
      v_breakdown,
      v_reasons,
      v_deal_breakers;
  END LOOP;
END;
$$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION public.calculate_tenant_flat_matches_v2(uuid) TO authenticated;


-- =========================================
-- ENHANCED GENERATE ALL MATCHES
-- =========================================

DROP FUNCTION IF EXISTS public.generate_all_matches_v2();

CREATE OR REPLACE FUNCTION public.generate_all_matches_v2()
RETURNS TABLE(
  total_matches_created integer,
  high_matches integer,
  medium_matches integer,
  low_matches integer,
  tenants_processed integer,
  avg_score numeric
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
  v_tenants integer := 0;
  v_score_sum numeric := 0;
BEGIN
  v_agent_id := auth.uid();
  
  IF NOT EXISTS (SELECT 1 FROM agents WHERE id = v_agent_id) THEN
    RAISE EXCEPTION 'Only agents can generate matches';
  END IF;

  -- Delete existing matches for this agent (cleanup)
  DELETE FROM match_results 
  WHERE tenant_id IN (SELECT id FROM tenants WHERE agent_id = v_agent_id);

  -- Generate matches for each tenant
  FOR v_tenant IN 
    SELECT id FROM tenants WHERE agent_id = v_agent_id
  LOOP
    v_tenants := v_tenants + 1;
    
    FOR v_match IN 
      SELECT * FROM public.calculate_tenant_flat_matches_v2(v_tenant.id)
      WHERE match_score >= 50  -- Store all reasonable matches
    LOOP
      INSERT INTO match_results (tenant_id, flat_id, match_score, match_color, breakdown)
      VALUES (v_tenant.id, v_match.flat_id, v_match.match_score, v_match.match_color, v_match.breakdown)
      ON CONFLICT (tenant_id, flat_id) DO UPDATE SET
        match_score = v_match.match_score,
        match_color = v_match.match_color,
        breakdown = v_match.breakdown,
        calculated_at = NOW(),
        expires_at = NOW() + INTERVAL '7 days';

      v_total := v_total + 1;
      v_score_sum := v_score_sum + v_match.match_score;
      
      IF v_match.match_color = 'green' THEN
        v_high := v_high + 1;
      ELSIF v_match.match_color = 'yellow' THEN
        v_medium := v_medium + 1;
      ELSE
        v_low := v_low + 1;
      END IF;
    END LOOP;
  END LOOP;

  RETURN QUERY SELECT 
    v_total, 
    v_high, 
    v_medium, 
    v_low,
    v_tenants,
    CASE WHEN v_total > 0 THEN ROUND(v_score_sum / v_total, 2) ELSE 0 END;
END;
$$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION public.generate_all_matches_v2() TO authenticated;


-- =========================================
-- NEW VIEW: MATCH INSIGHTS
-- =========================================
-- Shows why matches succeed or fail

CREATE OR REPLACE VIEW vw_match_insights
WITH (security_invoker = true)
AS
SELECT 
  t.id AS tenant_id,
  t.name AS tenant_name,
  f.id AS flat_id,
  f.flat_no,
  f.community_name,
  mr.match_score,
  mr.match_color,
  -- Extract individual scores
  (mr.breakdown->'scores'->>'budget')::numeric AS budget_score,
  (mr.breakdown->'scores'->>'bhk')::numeric AS bhk_score,
  (mr.breakdown->'scores'->>'location')::numeric AS location_score,
  (mr.breakdown->'scores'->>'furnishing')::numeric AS furnishing_score,
  (mr.breakdown->'scores'->>'amenities')::numeric AS amenity_score,
  -- Identify weak areas (score < 50% of max)
  CASE WHEN (mr.breakdown->'scores'->>'budget')::numeric < 15 THEN 'budget' END AS weak_budget,
  CASE WHEN (mr.breakdown->'scores'->>'bhk')::numeric < 10 THEN 'bhk' END AS weak_bhk,
  CASE WHEN (mr.breakdown->'scores'->>'furnishing')::numeric < 5 THEN 'furnishing' END AS weak_furnishing,
  -- Overall insight
  CASE
    WHEN mr.match_score >= 85 THEN 'Excellent match - proceed'
    WHEN mr.match_score >= 70 THEN 'Good match - minor compromises'
    WHEN mr.match_score >= 50 THEN 'Acceptable - significant compromises'
    ELSE 'Poor match - not recommended'
  END AS recommendation,
  mr.calculated_at
FROM match_results mr
JOIN tenants t ON mr.tenant_id = t.id
JOIN flats f ON mr.flat_id = f.id;

GRANT SELECT ON vw_match_insights TO authenticated;


-- =========================================
-- COMMENTS & DOCUMENTATION
-- =========================================

COMMENT ON FUNCTION public.calculate_tenant_flat_matches_v2(uuid) IS
'Enhanced matching algorithm v2 with:
- 15 scoring criteria (150 points normalized to 100)
- Community matching
- Balcony preferences
- Amenity matching
- Pet-friendly matching
- Freshness scoring
- Match reasons and deal breakers';

COMMENT ON FUNCTION public.generate_all_matches_v2() IS
'Generate matches using v2 algorithm for all tenants of the current agent';

COMMENT ON VIEW vw_match_insights IS
'Provides insights into why matches scored the way they did';


-- =========================================
-- USAGE EXAMPLES
-- =========================================

-- Generate matches with v2 algorithm:
-- SELECT * FROM public.generate_all_matches_v2();

-- View match insights:
-- SELECT * FROM vw_match_insights WHERE tenant_id = 'your-tenant-id';

-- Compare v1 vs v2 scores for a tenant:
-- SELECT 'v1' as version, * FROM public.calculate_tenant_flat_matches('tenant-id')
-- UNION ALL
-- SELECT 'v2' as version, flat_id, match_score, match_color, breakdown FROM public.calculate_tenant_flat_matches_v2('tenant-id');


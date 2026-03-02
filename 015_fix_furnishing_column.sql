-- =============================================
-- PRODUCTION-READY ENHANCED MATCHING ALGORITHM v3.0
-- Location-Based Property-Tenant Matching System
-- =============================================

-- Step 1: Create configuration tables
-- =============================================

CREATE TABLE IF NOT EXISTS matching_config (
  key text PRIMARY KEY,
  value numeric NOT NULL,
  description text NOT NULL,
  updated_at timestamptz DEFAULT NOW(),
  updated_by uuid REFERENCES auth.users(id)
);

-- Insert default configuration
INSERT INTO matching_config (key, value, description) VALUES
  ('budget_tolerance_max', 1.15, 'Maximum budget overage allowed (15%)'),
  ('budget_tolerance_preferred', 1.10, 'Preferred budget overage (10%)'),
  ('size_tolerance_min', 0.90, 'Minimum size tolerance (90%)'),
  ('score_threshold_min', 50, 'Minimum score to be considered a match'),
  ('score_excellent', 85, 'Score threshold for excellent match'),
  ('score_good', 70, 'Score threshold for good match'),
  ('min_budget_score', 8, 'Minimum budget score required'),
  ('min_bhk_score', 0, 'Minimum BHK score (0 = allow any)'),
  ('min_tenant_type_score', 0, 'Minimum tenant type score'),
  ('freshness_days_new', 7, 'Days to consider listing "new"'),
  ('freshness_days_recent', 30, 'Days to consider listing "recent"'),
  ('freshness_days_stale', 60, 'Days after which listing is "stale"')
ON CONFLICT (key) DO NOTHING;

CREATE TABLE IF NOT EXISTS matching_weights (
  criterion text PRIMARY KEY,
  max_points numeric NOT NULL,
  weight_multiplier numeric DEFAULT 1.0,
  category text NOT NULL,
  description text,
  is_active boolean DEFAULT true
);

-- Insert scoring weights
INSERT INTO matching_weights (criterion, max_points, category, description) VALUES
  ('location', 0, 'hard_filter', 'Location is a hard filter, not scored'),
  ('community', 10, 'preference', 'Preferred community/society match'),
  ('availability', 5, 'hard_filter', 'Property availability'),
  ('budget', 30, 'critical', 'Budget compatibility'),
  ('tenant_type', 10, 'critical', 'Tenant type allowed'),
  ('bhk', 20, 'critical', 'BHK configuration match'),
  ('furnishing', 10, 'preference', 'Furnishing type match'),
  ('facing', 8, 'preference', 'Property facing direction'),
  ('sft', 10, 'important', 'Square footage requirement'),
  ('floor', 8, 'preference', 'Floor preference'),
  ('move_in', 8, 'important', 'Move-in date compatibility'),
  ('balcony', 6, 'preference', 'Balcony count'),
  ('amenities', 10, 'preference', 'Amenity matches'),
  ('pet_friendly', 5, 'important', 'Pet policy match'),
  ('freshness', 5, 'meta', 'Listing freshness')
ON CONFLICT (criterion) DO NOTHING;

-- Step 2: Create performance indexes
-- =============================================

CREATE INDEX IF NOT EXISTS idx_flats_active_location 
  ON flats(agent_id, location, available) 
  WHERE available = true;

CREATE INDEX IF NOT EXISTS idx_flats_active_bhk_rent 
  ON flats(agent_id, bhk_type, rent) 
  WHERE available = true;

CREATE INDEX IF NOT EXISTS idx_flats_created_at 
  ON flats(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_tenants_locations_gin 
  ON tenants USING gin(preferred_locations);

CREATE INDEX IF NOT EXISTS idx_tenants_agent_active 
  ON tenants(agent_id) 
  WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_match_results_tenant_score 
  ON match_results(tenant_id, match_score DESC);


-- Step 3: Add new columns to tables
-- =============================================

ALTER TABLE tenants 
  ADD COLUMN IF NOT EXISTS furnishing_type TEXT,
  ADD COLUMN IF NOT EXISTS family_size INTEGER,
  ADD COLUMN IF NOT EXISTS notes TEXT,
  ADD COLUMN IF NOT EXISTS budget_flexibility NUMERIC DEFAULT 1.15;

ALTER TABLE flats 
  ADD COLUMN IF NOT EXISTS owner_name TEXT,
  ADD COLUMN IF NOT EXISTS notes TEXT;

ALTER TABLE match_results 
  ADD COLUMN IF NOT EXISTS quality_tier TEXT,
  ADD COLUMN IF NOT EXISTS has_deal_breakers BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS deal_breaker_count INTEGER DEFAULT 0,
  ADD COLUMN IF NOT EXISTS recommendation_priority INTEGER;

-- Step 4: Create helper functions
-- =============================================

CREATE OR REPLACE FUNCTION get_config_value(config_key text)
RETURNS numeric
LANGUAGE sql
STABLE
AS $$
  SELECT value FROM matching_config WHERE key = config_key;
$$;

CREATE OR REPLACE FUNCTION get_weight(criterion_name text)
RETURNS numeric
LANGUAGE sql
STABLE
AS $$
  SELECT max_points FROM matching_weights 
  WHERE criterion = criterion_name AND is_active = true;
$$;

-- Step 5: Main matching function
-- =============================================

-- Drop old version if exists
DROP FUNCTION IF EXISTS public.calculate_tenant_flat_matches_v3(uuid);
DROP FUNCTION IF EXISTS public.calculate_tenant_flat_matches(uuid);

CREATE OR REPLACE FUNCTION public.calculate_tenant_flat_matches(
  p_tenant_id uuid
)
RETURNS TABLE(
  flat_id uuid,
  match_score numeric,
  match_color text,
  quality_tier text,
  breakdown jsonb,
  match_reasons text[],
  deal_breakers text[],
  has_deal_breakers boolean,
  recommendation_priority integer
) 
SECURITY DEFINER
SET search_path = public
LANGUAGE plpgsql
AS $$
DECLARE
  v_tenant RECORD;
  v_flat RECORD;
  v_agent_id uuid;
  
  -- Configuration values
  v_budget_tolerance_max numeric;
  v_budget_tolerance_pref numeric;
  v_size_tolerance_min numeric;
  v_score_threshold_min numeric;
  v_score_excellent numeric;
  v_score_good numeric;
  v_min_budget_score numeric;
  
  -- Score variables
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
  v_max_possible_score numeric := 145;
  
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
  v_has_deal_breakers boolean := false;
  v_deal_breaker_count int := 0;
  v_days_since_listed int;
  v_quality_tier text;
  v_match_color text;
  v_priority int;
  
BEGIN
  v_agent_id := auth.uid();
  
  SELECT * INTO v_tenant 
  FROM tenants 
  WHERE id = p_tenant_id 
  AND agent_id = v_agent_id;

  IF v_tenant IS NULL THEN
    RAISE EXCEPTION 'Tenant not found or access denied';
  END IF;

  -- Load configuration
  v_budget_tolerance_max := get_config_value('budget_tolerance_max');
  v_budget_tolerance_pref := get_config_value('budget_tolerance_preferred');
  v_size_tolerance_min := get_config_value('size_tolerance_min');
  v_score_threshold_min := get_config_value('score_threshold_min');
  v_score_excellent := get_config_value('score_excellent');
  v_score_good := get_config_value('score_good');
  v_min_budget_score := get_config_value('min_budget_score');

  -- Extract tenant preferences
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

  FOR v_flat IN 
    SELECT f.*, 
           EXTRACT(day FROM (NOW() - f.created_at))::int as days_old
    FROM flats f
    WHERE f.agent_id = v_agent_id
      AND f.available = true
      AND (
        v_tenant.preferred_locations IS NULL 
        OR array_length(v_tenant.preferred_locations, 1) = 0
        OR f.location = ANY(v_tenant.preferred_locations)
      )
      AND (
        v_tenant.budget_max IS NULL 
        OR f.rent <= (v_tenant.budget_max * v_budget_tolerance_max)
      )
    ORDER BY f.created_at DESC
  LOOP
    -- Reset scores
    v_community_score := 0; v_availability_score := 0; v_budget_score := 0;
    v_tenant_type_score := 0; v_bhk_score := 0; v_furnishing_score := 0;
    v_facing_score := 0; v_sft_score := 0; v_floor_score := 0;
    v_move_in_score := 0; v_balcony_score := 0; v_amenity_score := 0;
    v_pet_score := 0; v_freshness_score := 0; v_total_score := 0;
    v_reasons := '{}'; v_deal_breakers := '{}';
    v_has_deal_breakers := false; v_deal_breaker_count := 0;

    -- LOCATION (already filtered)
    IF v_tenant.preferred_locations IS NOT NULL 
       AND array_length(v_tenant.preferred_locations, 1) > 0 THEN
      v_reasons := array_append(v_reasons, 'Located in: ' || v_flat.location);
    END IF;

    -- COMMUNITY (10 points)
    IF v_preferred_community IS NOT NULL AND v_preferred_community != '' THEN
      IF v_flat.community_name IS NOT NULL AND 
         lower(v_flat.community_name) LIKE '%' || lower(v_preferred_community) || '%' THEN
        v_community_score := 10;
        v_reasons := array_append(v_reasons, 'Community: ' || v_flat.community_name);
      END IF;
    ELSE
      v_community_score := 10;
    END IF;

    -- AVAILABILITY (5 points)
    v_availability_score := 5;

    -- BUDGET (30 points)
    IF v_tenant.budget_min IS NOT NULL AND v_tenant.budget_max IS NOT NULL THEN
      IF v_flat.rent BETWEEN v_tenant.budget_min AND v_tenant.budget_max THEN
        v_budget_score := 30;
        v_reasons := array_append(v_reasons, 'Perfect budget: ₹' || v_flat.rent);
      ELSIF v_flat.rent BETWEEN (v_tenant.budget_min * 0.85) AND v_tenant.budget_min THEN
        v_budget_score := 27;
        v_reasons := array_append(v_reasons, 'Below budget');
      ELSIF v_flat.rent BETWEEN v_tenant.budget_max AND (v_tenant.budget_max * 1.05) THEN
        v_budget_score := 22;
        v_reasons := array_append(v_reasons, '5% over budget');
      ELSIF v_flat.rent BETWEEN (v_tenant.budget_max * 1.05) AND (v_tenant.budget_max * v_budget_tolerance_pref) THEN
        v_budget_score := 15;
      ELSIF v_flat.rent BETWEEN (v_tenant.budget_max * v_budget_tolerance_pref) AND (v_tenant.budget_max * v_budget_tolerance_max) THEN
        v_budget_score := 8;
        v_deal_breakers := array_append(v_deal_breakers, 'Over budget: ₹' || v_flat.rent);
        v_has_deal_breakers := true;
        v_deal_breaker_count := v_deal_breaker_count + 1;
      ELSE
        v_budget_score := 0;
        v_deal_breakers := array_append(v_deal_breakers, 'Significantly over budget');
        v_has_deal_breakers := true;
        v_deal_breaker_count := v_deal_breaker_count + 1;
      END IF;
    ELSE
      v_budget_score := 30;
    END IF;

    IF v_budget_score < v_min_budget_score THEN
      CONTINUE;
    END IF;

    -- TENANT TYPE (10 points)
    v_tenant_type := COALESCE(v_tenant.metadata->>'tenant_type', v_tenant.tenant_type, NULL);
    v_allowed_tenant_type := COALESCE(v_flat.metadata->>'allowed_tenant_type', NULL);

    IF v_tenant_type IS NULL OR v_tenant_type = '' THEN
      v_tenant_type_score := 10;
    ELSIF v_allowed_tenant_type IS NULL OR v_allowed_tenant_type = '' OR 
          lower(v_allowed_tenant_type) = 'any' THEN
      v_tenant_type_score := 10;
    ELSIF lower(v_tenant_type) = lower(v_allowed_tenant_type) THEN
      v_tenant_type_score := 10;
      v_reasons := array_append(v_reasons, 'Tenant type: ' || v_tenant_type);
    ELSIF lower(v_allowed_tenant_type) = 'family' AND lower(v_tenant_type) = 'bachelors' THEN
      v_tenant_type_score := 0;
      v_deal_breakers := array_append(v_deal_breakers, 'Family tenants only');
      v_has_deal_breakers := true;
      v_deal_breaker_count := v_deal_breaker_count + 1;
      CONTINUE;
    ELSE
      v_tenant_type_score := 0;
      v_deal_breakers := array_append(v_deal_breakers, 'Tenant type mismatch');
      v_has_deal_breakers := true;
      v_deal_breaker_count := v_deal_breaker_count + 1;
    END IF;

    -- BHK (20 points)
    IF v_tenant.bhk_type = v_flat.bhk_type THEN
      v_bhk_score := 20;
      v_reasons := array_append(v_reasons, 'Perfect BHK: ' || v_tenant.bhk_type);
    ELSIF v_flat.bhk_type = v_tenant.bhk_type + 1 THEN
      v_bhk_score := 15;
      v_reasons := array_append(v_reasons, 'Larger by 1 BHK');
    ELSIF v_flat.bhk_type = v_tenant.bhk_type - 1 THEN
      v_bhk_score := 10;
    ELSIF ABS(v_tenant.bhk_type - v_flat.bhk_type) = 2 THEN
      v_bhk_score := 5;
      v_deal_breakers := array_append(v_deal_breakers, 'BHK mismatch');
      v_has_deal_breakers := true;
      v_deal_breaker_count := v_deal_breaker_count + 1;
    ELSE
      v_bhk_score := 0;
      v_deal_breakers := array_append(v_deal_breakers, 'BHK difference too large');
      v_has_deal_breakers := true;
      v_deal_breaker_count := v_deal_breaker_count + 1;
    END IF;

    -- FURNISHING (10 points)
    v_furnishing_pref := COALESCE(
      v_tenant.metadata->>'furnishing_preference',
      v_tenant.furnishing_type,
      NULL
    );
    
    IF v_furnishing_pref IS NULL OR v_furnishing_pref = '' OR lower(v_furnishing_pref) = 'any' THEN
      v_furnishing_score := 10;
    ELSIF v_flat.furnishing_type IS NOT NULL THEN
      IF lower(v_flat.furnishing_type) = lower(v_furnishing_pref) 
         OR (lower(v_flat.furnishing_type) IN ('furnished', 'fully_furnished', 'fully') 
             AND lower(v_furnishing_pref) IN ('furnished', 'fully_furnished', 'fully'))
         OR (lower(v_flat.furnishing_type) IN ('semi_furnished', 'semi') 
             AND lower(v_furnishing_pref) IN ('semi_furnished', 'semi')) THEN
        v_furnishing_score := 10;
        v_reasons := array_append(v_reasons, 'Furnishing: ' || v_flat.furnishing_type);
      ELSIF (lower(v_furnishing_pref) IN ('furnished', 'fully_furnished', 'fully'))
            AND (lower(v_flat.furnishing_type) IN ('semi_furnished', 'semi')) THEN
        v_furnishing_score := 6;
      ELSIF (lower(v_furnishing_pref) IN ('semi_furnished', 'semi'))
            AND (lower(v_flat.furnishing_type) IN ('fully_furnished', 'furnished', 'fully')) THEN
        v_furnishing_score := 8;
      ELSIF lower(v_furnishing_pref) = 'unfurnished' AND lower(v_flat.furnishing_type) != 'unfurnished' THEN
        v_furnishing_score := 3;
      ELSE
        v_furnishing_score := 0;
      END IF;
    ELSE
      v_furnishing_score := 10;
    END IF;

    -- FACING (8 points)
    IF v_facing_preferences IS NULL OR array_length(v_facing_preferences, 1) = 0 THEN
      v_facing_score := 8;
    ELSIF 'ANY' = ANY(v_facing_preferences) THEN
      v_facing_score := 8;
    ELSIF v_flat.facing IS NOT NULL THEN
      IF v_flat.facing = ANY(v_facing_preferences) THEN
        v_facing_score := 8;
        v_reasons := array_append(v_reasons, 'Facing: ' || v_flat.facing);
      ELSIF substring(v_flat.facing FROM 1 FOR 1) = ANY(
        SELECT substring(f FROM 1 FOR 1) FROM unnest(v_facing_preferences) AS f
      ) THEN
        v_facing_score := 5;
      ELSE
        v_facing_score := 0;
      END IF;
    ELSE
      v_facing_score := 8;
    END IF;

    -- SFT (10 points)
    IF v_flat.sft IS NOT NULL AND v_tenant.sft_min IS NOT NULL THEN
      IF v_flat.sft >= v_tenant.sft_min THEN
        v_sft_score := 10;
        v_reasons := array_append(v_reasons, 'Size: ' || v_flat.sft || ' sqft');
      ELSIF v_flat.sft >= (v_tenant.sft_min * v_size_tolerance_min) THEN
        v_sft_score := 6;
      ELSE
        v_sft_score := 0;
        v_deal_breakers := array_append(v_deal_breakers, 'Too small');
        v_has_deal_breakers := true;
        v_deal_breaker_count := v_deal_breaker_count + 1;
      END IF;
    ELSE
      v_sft_score := 10;
    END IF;

    -- FLOOR (8 points)
    v_preferred_floor := COALESCE(
      v_tenant.metadata->>'preferred_floor', 
      v_tenant.preferred_floor::text,
      NULL
    );
    
    IF v_preferred_floor IS NULL OR v_preferred_floor = '' THEN
      v_floor_score := 8;
    ELSIF v_flat.floor IS NULL AND v_flat.metadata->>'floor' IS NULL THEN
      v_floor_score := 8;
    ELSE
      CASE lower(v_preferred_floor)
        WHEN 'ground' THEN
          IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) <= 2 THEN
            v_floor_score := 8;
          ELSE
            v_floor_score := 2;
          END IF;
        WHEN 'lower' THEN
          IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) <= 2 THEN
            v_floor_score := 8;
          ELSIF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) <= 5 THEN
            v_floor_score := 4;
          ELSE
            v_floor_score := 1;
          END IF;
        WHEN 'middle' THEN
          IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) BETWEEN 3 AND 10 THEN
            v_floor_score := 8;
          ELSE
            v_floor_score := 4;
          END IF;
        WHEN 'upper' THEN
          IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) > 10 THEN
            v_floor_score := 8;
          ELSE
            v_floor_score := 3;
          END IF;
        WHEN 'top' THEN
          IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) > 10 OR
             (v_flat.metadata->>'is_top_floor')::boolean = true THEN
            v_floor_score := 8;
          ELSE
            v_floor_score := 2;
          END IF;
        WHEN 'high' THEN
          IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) > 5 THEN
            v_floor_score := 8;
          ELSE
            v_floor_score := 3;
          END IF;
        ELSE
          IF v_preferred_floor ~ '^[0-9]+$' THEN
            v_preferred_floor_num := v_preferred_floor::int;
            IF COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) = v_preferred_floor_num THEN
              v_floor_score := 8;
            ELSIF ABS(COALESCE(v_flat.floor, (v_flat.metadata->>'floor')::int) - v_preferred_floor_num) <= 2 THEN
              v_floor_score := 5;
            ELSE
              v_floor_score := 2;
            END IF;
          ELSE
            v_floor_score := 8;
          END IF;
      END CASE;
    END IF;

    -- MOVE-IN DATE (8 points)
    IF v_tenant.move_in_date IS NOT NULL THEN
      IF v_flat.available_from IS NULL OR v_flat.available_from <= v_tenant.move_in_date THEN
        v_move_in_score := 8;
        v_reasons := array_append(v_reasons, 'Available when needed');
      ELSIF v_flat.available_from <= (v_tenant.move_in_date + INTERVAL '7 days') THEN
        v_move_in_score := 6;
      ELSIF v_flat.available_from <= (v_tenant.move_in_date + INTERVAL '15 days') THEN
        v_move_in_score := 4;
      ELSIF v_flat.available_from <= (v_tenant.move_in_date + INTERVAL '30 days') THEN
        v_move_in_score := 2;
      ELSE
        v_move_in_score := 0;
        v_deal_breakers := array_append(v_deal_breakers, 'Not available until later');
        v_has_deal_breakers := true;
        v_deal_breaker_count := v_deal_breaker_count + 1;
      END IF;
    ELSE
      v_move_in_score := 8;
    END IF;

    -- BALCONY (6 points)
    IF v_preferred_balconies IS NOT NULL THEN
      IF v_flat.balconies IS NOT NULL THEN
        IF v_flat.balconies >= v_preferred_balconies THEN
          v_balcony_score := 6;
          v_reasons := array_append(v_reasons, v_flat.balconies || ' balconies');
        ELSIF v_flat.balconies = v_preferred_balconies - 1 THEN
          v_balcony_score := 4;
        ELSE
          v_balcony_score := 1;
        END IF;
      ELSE
        v_balcony_score := 3;
      END IF;
    ELSE
      v_balcony_score := 6;
    END IF;

    -- AMENITIES (10 points)
    IF array_length(v_tenant_amenities, 1) > 0 THEN
      v_flat_amenities := COALESCE(v_flat.amenities, '{}'::text[]);
      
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
        v_reasons := array_append(v_reasons, v_matched_amenities || ' amenities matched');
      ELSE
        v_amenity_score := 0;
      END IF;
    ELSE
      v_amenity_score := 10;
    END IF;

    -- PET FRIENDLY (5 points)
    IF v_tenant.pet_friendly = true THEN
      IF (v_flat.metadata->>'pet_friendly')::boolean = true THEN
        v_pet_score := 5;
        v_reasons := array_append(v_reasons, 'Pet friendly');
      ELSIF (v_flat.metadata->>'pet_friendly') IS NULL THEN
        v_pet_score := 2;
      ELSE
        v_pet_score := 0;
        v_deal_breakers := array_append(v_deal_breakers, 'No pets allowed');
        v_has_deal_breakers := true;
        v_deal_breaker_count := v_deal_breaker_count + 1;
      END IF;
    ELSE
      v_pet_score := 5;
    END IF;

    -- FRESHNESS (5 points)
    v_days_since_listed := COALESCE(v_flat.days_old, 0);
    IF v_days_since_listed <= get_config_value('freshness_days_new') THEN
      v_freshness_score := 5;
      v_reasons := array_append(v_reasons, 'New listing');
    ELSIF v_days_since_listed <= get_config_value('freshness_days_recent') THEN
      v_freshness_score := 4;
    ELSIF v_days_since_listed <= get_config_value('freshness_days_stale') THEN
      v_freshness_score := 2;
    ELSE
      v_freshness_score := 1;
    END IF;

    -- CALCULATE TOTAL
    v_total_score := v_community_score + v_availability_score + v_budget_score +
                     v_tenant_type_score + v_bhk_score + v_furnishing_score +
                     v_facing_score + v_sft_score + v_floor_score +
                     v_move_in_score + v_balcony_score + v_amenity_score +
                     v_pet_score + v_freshness_score;

    v_total_score := ROUND((v_total_score / v_max_possible_score) * 100, 2);
    
    IF v_has_deal_breakers THEN
      v_total_score := v_total_score * (1 - (v_deal_breaker_count * 0.10));
      v_total_score := GREATEST(v_total_score, 0);
    END IF;
    
    v_total_score := LEAST(v_total_score, 100);

    IF v_total_score < v_score_threshold_min THEN
      CONTINUE;
    END IF;

    -- DETERMINE QUALITY
    IF v_total_score >= v_score_excellent AND NOT v_has_deal_breakers THEN
      v_quality_tier := 'excellent';
      v_match_color := 'green';
      v_priority := 1;
    ELSIF v_total_score >= v_score_good AND v_deal_breaker_count <= 1 THEN
      v_quality_tier := 'good';
      v_match_color := 'yellow';
      v_priority := 2;
    ELSIF v_total_score >= v_score_threshold_min THEN
      v_quality_tier := 'acceptable';
      v_match_color := 'orange';
      v_priority := 3;
    ELSE
      v_quality_tier := 'poor';
      v_match_color := 'red';
      v_priority := 4;
      CONTINUE;
    END IF;

    -- BUILD BREAKDOWN
    v_breakdown := jsonb_build_object(
      'scores', jsonb_build_object(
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
        'freshness', v_freshness_score,
        'total_raw', v_total_score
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
        'flat_community', v_flat.community_name,
        'tenant_furnishing', v_furnishing_pref,
        'flat_furnishing', v_flat.furnishing_type
      ),
      'quality', jsonb_build_object(
        'tier', v_quality_tier,
        'color', v_match_color,
        'priority', v_priority,
        'has_deal_breakers', v_has_deal_breakers,
        'deal_breaker_count', v_deal_breaker_count,
        'is_recommendable', v_total_score >= v_score_good AND v_deal_breaker_count <= 1
      ),
      'recommendation', jsonb_build_object(
        'location_matched', true,
        'passes_hard_filters', true,
        'recommendation_status', CASE 
          WHEN v_quality_tier = 'excellent' THEN 'Highly Recommended'
          WHEN v_quality_tier = 'good' THEN 'Recommended'
          WHEN v_quality_tier = 'acceptable' THEN 'Consider with reservations'
          ELSE 'Not recommended'
        END
      ),
      'meta', jsonb_build_object(
        'calculated_at', NOW(),
        'days_since_listed', v_days_since_listed,
        'matched_amenities', v_matched_amenities,
        'total_possible_score', v_max_possible_score
      )
    );

    RETURN QUERY SELECT
      v_flat.id,
      v_total_score,
      v_match_color,
      v_quality_tier,
      v_breakdown,
      v_reasons,
      v_deal_breakers,
      v_has_deal_breakers,
      v_priority;
  END LOOP;
END;
$$;

GRANT EXECUTE ON FUNCTION public.calculate_tenant_flat_matches(uuid) TO authenticated;

-- Step 6: Batch processing function
-- =============================================

CREATE OR REPLACE FUNCTION public.refresh_all_matches_for_tenant(p_tenant_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  DELETE FROM match_results WHERE tenant_id = p_tenant_id;
  
  INSERT INTO match_results (
    tenant_id, flat_id, match_score, match_color, quality_tier,
    breakdown, has_deal_breakers, deal_breaker_count,
    recommendation_priority, calculated_at, expires_at
  )
  SELECT 
    p_tenant_id, m.flat_id, m.match_score, m.match_color, m.quality_tier,
    m.breakdown, m.has_deal_breakers, (array_length(m.deal_breakers, 1))::int,
    m.recommendation_priority, NOW(), NOW() + INTERVAL '7 days'
  FROM calculate_tenant_flat_matches(p_tenant_id) m;
END;
$$;

GRANT EXECUTE ON FUNCTION public.refresh_all_matches_for_tenant(uuid) TO authenticated;

-- Step 7: Enhanced view
-- =============================================

DROP VIEW IF EXISTS vw_tenant_matches_detailed;

CREATE OR REPLACE VIEW vw_tenant_matches_detailed AS
SELECT 
  mr.id, mr.tenant_id, t.name AS tenant_name, t.phone AS tenant_phone,
 t.bhk_type AS tenant_bhk, t.budget_min, t.budget_max,
  t.preferred_locations AS tenant_locations, t.move_in_date AS tenant_move_in,
  t.tenant_type, t.furnishing_type AS tenant_furnishing_pref, t.agent_id AS tenant_agent_id,
  mr.flat_id, f.flat_no, f.location AS flat_location, f.community_name,
  f.bhk_type AS flat_bhk, f.rent AS flat_rent, f.sft AS flat_sft,
  f.facing AS flat_facing, f.floor AS flat_floor, f.furnishing_type AS flat_furnishing,
  f.available AS flat_available, f.available_from AS flat_available_from,
  f.amenities AS flat_amenities,
  f.owner_name, f.agent_id AS flat_agent_id,
  mr.match_score, mr.match_color, mr.quality_tier, mr.has_deal_breakers,
  mr.deal_breaker_count, mr.recommendation_priority, mr.breakdown,
  mr.calculated_at, mr.expires_at,
  (mr.breakdown->'scores'->>'budget')::numeric AS budget_score,
  (mr.breakdown->'scores'->>'bhk')::numeric AS bhk_score,
  (mr.breakdown->'scores'->>'furnishing')::numeric AS furnishing_score,
  (mr.breakdown->'scores'->>'amenities')::numeric AS amenity_score,
  (mr.breakdown->'scores'->>'facing')::numeric AS facing_score,
  (mr.breakdown->'scores'->>'floor')::numeric AS floor_score,
  ta.name AS tenant_agent_name, fa.name AS flat_agent_name,
  CASE 
    WHEN mr.quality_tier = 'excellent' THEN 1
    WHEN mr.quality_tier = 'good' THEN 2
    WHEN mr.quality_tier = 'acceptable' THEN 3
    ELSE 4
  END AS sort_priority,
  (mr.breakdown->'quality'->>'is_recommendable')::boolean AS is_recommendable,
  (mr.breakdown->'recommendation'->>'recommendation_status')::text AS recommendation_status
FROM match_results mr
JOIN tenants t ON t.id = mr.tenant_id
JOIN flats f ON f.id = mr.flat_id
LEFT JOIN agents ta ON ta.id = t.agent_id
LEFT JOIN agents fa ON fa.id = f.agent_id
WHERE mr.match_score >= 50
ORDER BY mr.recommendation_priority, mr.match_score DESC;

GRANT SELECT ON vw_tenant_matches_detailed TO authenticated;

-- Step 8: Materialized view
-- =============================================

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_top_matches AS
SELECT 
  tenant_id, flat_id, match_score, quality_tier,
  recommendation_priority, has_deal_breakers, calculated_at,
  ROW_NUMBER() OVER (PARTITION BY tenant_id ORDER BY recommendation_priority, match_score DESC) as match_rank
FROM match_results
WHERE match_score >= 70
  AND (quality_tier = 'excellent' OR quality_tier = 'good');

CREATE UNIQUE INDEX ON mv_top_matches (tenant_id, flat_id);
CREATE INDEX ON mv_top_matches (tenant_id, match_rank);
CREATE INDEX ON mv_top_matches (quality_tier, match_score DESC);

GRANT SELECT ON mv_top_matches TO authenticated;

-- Step 9: Triggers
-- =============================================

CREATE OR REPLACE FUNCTION trigger_refresh_matches()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  UPDATE match_results 
  SET expires_at = NOW() 
  WHERE (tenant_id = NEW.id AND TG_TABLE_NAME = 'tenants')
     OR (flat_id = NEW.id AND TG_TABLE_NAME = 'flats');
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_tenant_changed ON tenants;
CREATE TRIGGER trg_tenant_changed
  AFTER UPDATE ON tenants
  FOR EACH ROW
  WHEN (OLD.bhk_type IS DISTINCT FROM NEW.bhk_type 
    OR OLD.budget_min IS DISTINCT FROM NEW.budget_min
    OR OLD.budget_max IS DISTINCT FROM NEW.budget_max
    OR OLD.preferred_locations IS DISTINCT FROM NEW.preferred_locations)
  EXECUTE FUNCTION trigger_refresh_matches();

DROP TRIGGER IF EXISTS trg_flat_changed ON flats;
CREATE TRIGGER trg_flat_changed
  AFTER UPDATE ON flats
  FOR EACH ROW
  WHEN (OLD.rent IS DISTINCT FROM NEW.rent 
    OR OLD.available IS DISTINCT FROM NEW.available
    OR OLD.bhk_type IS DISTINCT FROM NEW.bhk_type
    OR OLD.location IS DISTINCT FROM NEW.location)
  EXECUTE FUNCTION trigger_refresh_matches();

-- Step 10: Utility functions
-- =============================================

CREATE OR REPLACE FUNCTION get_top_matches(
  p_tenant_id uuid,
  p_limit int DEFAULT 10
)
RETURNS TABLE(
  flat_id uuid,
  match_score numeric,
  quality_tier text,
  flat_location text,
  flat_rent numeric,
  flat_bhk int,
  recommendation_status text
)
LANGUAGE sql
STABLE
AS $$
  SELECT 
    f.id, mr.match_score, mr.quality_tier, f.location, f.rent, f.bhk_type,
    mr.breakdown->'recommendation'->>'recommendation_status'
  FROM match_results mr
  JOIN flats f ON f.id = mr.flat_id
  WHERE mr.tenant_id = p_tenant_id
    AND mr.quality_tier IN ('excellent', 'good')
  ORDER BY mr.recommendation_priority, mr.match_score DESC
  LIMIT p_limit;
$$;

GRANT EXECUTE ON FUNCTION get_top_matches(uuid, int) TO authenticated;

CREATE OR REPLACE FUNCTION get_match_statistics(p_tenant_id uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'total_matches', COUNT(*),
    'excellent_matches', COUNT(*) FILTER (WHERE quality_tier = 'excellent'),
    'good_matches', COUNT(*) FILTER (WHERE quality_tier = 'good'),
    'acceptable_matches', COUNT(*) FILTER (WHERE quality_tier = 'acceptable'),
    'avg_score', ROUND(AVG(match_score), 2),
    'top_score', MAX(match_score),
    'matches_with_deal_breakers', COUNT(*) FILTER (WHERE has_deal_breakers = true),
    'last_calculated', MAX(calculated_at)
  )
  FROM match_results
  WHERE tenant_id = p_tenant_id;
$$;

GRANT EXECUTE ON FUNCTION get_match_statistics(uuid) TO authenticated;

-- Step 11: Admin functions
-- =============================================

CREATE OR REPLACE FUNCTION update_matching_config(
  p_key text,
  p_value numeric,
  p_user_id uuid DEFAULT auth.uid()
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  UPDATE matching_config
  SET value = p_value, updated_at = NOW(), updated_by = p_user_id
  WHERE key = p_key;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Configuration key % not found', p_key;
  END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION update_matching_config(text, numeric, uuid) TO authenticated;

CREATE OR REPLACE FUNCTION refresh_top_matches()
RETURNS void
LANGUAGE sql
SECURITY DEFINER
AS $$
  REFRESH MATERIALIZED VIEW CONCURRENTLY mv_top_matches;
$$;

GRANT EXECUTE ON FUNCTION refresh_top_matches() TO authenticated;



/*
-- 1. Calculate matches for a tenant
SELECT * FROM calculate_tenant_flat_matches('your-tenant-uuid');

-- 2. Refresh all matches for a tenant
SELECT refresh_all_matches_for_tenant('your-tenant-uuid');

-- 3. Get top 5 matches
SELECT * FROM get_top_matches('your-tenant-uuid', 5);

-- 4. Get match statistics
SELECT get_match_statistics('your-tenant-uuid');

-- 5. View all matches with details
SELECT * FROM vw_tenant_matches_detailed 
WHERE tenant_id = 'your-tenant-uuid'
ORDER BY sort_priority, match_score DESC;

-- 6. Update configuration
SELECT update_matching_config('budget_tolerance_max', 1.20);

-- 7. Refresh materialized view
SELECT refresh_top_matches();

-- 8. Get configuration
SELECT * FROM matching_config ORDER BY key;

-- 9. Get scoring weights
SELECT * FROM matching_weights WHERE is_active = true ORDER BY max_points DESC;

-- 10. View top matches only
SELECT * FROM mv_top_matches WHERE tenant_id = 'your-tenant-uuid';
*/
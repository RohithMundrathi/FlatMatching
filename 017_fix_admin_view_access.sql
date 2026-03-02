-- =========================================
-- 017_fix_admin_view_access.sql
-- Fix views to properly allow admin access to all data
-- =========================================

-- Drop and recreate the vw_tenant_matches_detailed view with admin support
DROP VIEW IF EXISTS vw_tenant_matches_detailed;

CREATE OR REPLACE VIEW vw_tenant_matches_detailed
WITH (security_invoker = true)  -- CRITICAL: Respects RLS policies
AS
SELECT 
  mr.id,
  -- Tenant details
  mr.tenant_id,
  t.name AS tenant_name,
  t.phone AS tenant_phone,
  t.email AS tenant_email,
  t.bhk_type AS tenant_bhk,
  t.budget_min,
  t.budget_max,
  t.preferred_locations AS tenant_locations,
  t.move_in_date AS tenant_move_in,
  t.tenant_type,
  t.furnishing_type AS tenant_furnishing_pref,
  t.agent_id AS tenant_agent_id,
  -- Flat details
  mr.flat_id,
  f.flat_no,
  f.location AS flat_location,
  f.community_name,
  f.bhk_type AS flat_bhk,
  f.rent AS flat_rent,
  f.sft AS flat_sft,
  f.facing AS flat_facing,
  f.floor AS flat_floor,
  f.furnishing_type AS flat_furnishing,
  f.available AS flat_available,
  f.available_from AS flat_available_from,
  f.balconies AS flat_balconies,
  f.amenities AS flat_amenities,
  f.agent_id AS flat_agent_id,
  -- Match details
  mr.match_score,
  mr.match_color,
  mr.breakdown,
  mr.calculated_at,
  mr.expires_at,
  -- Extracted scores from breakdown
  (mr.breakdown->'scores'->>'budget')::numeric AS budget_score,
  (mr.breakdown->'scores'->>'bhk')::numeric AS bhk_score,
  (mr.breakdown->'scores'->>'location')::numeric AS location_score,
  (mr.breakdown->'scores'->>'furnishing')::numeric AS furnishing_score,
  (mr.breakdown->'scores'->>'amenities')::numeric AS amenity_score,
  (mr.breakdown->'scores'->>'facing')::numeric AS facing_score,
  (mr.breakdown->'scores'->>'floor')::numeric AS floor_score,
  -- Agent info
  ta.name AS tenant_agent_name,
  fa.name AS flat_agent_name
FROM match_results mr
JOIN tenants t ON t.id = mr.tenant_id
JOIN flats f ON f.id = mr.flat_id
LEFT JOIN agents ta ON ta.id = t.agent_id
LEFT JOIN agents fa ON fa.id = f.agent_id
WHERE mr.match_score >= 50;

-- Grant access
GRANT SELECT ON vw_tenant_matches_detailed TO authenticated;

-- Also update vw_agent_dashboard to use security_invoker
DROP VIEW IF EXISTS vw_agent_dashboard;

CREATE OR REPLACE VIEW vw_agent_dashboard
WITH (security_invoker = true)
AS
SELECT 
  a.id,
  a.name,
  a.email,
  a.phone,
  a.role,
  a.created_at AS agent_since,
  -- Flat statistics (respects RLS via security_invoker)
  COALESCE(f.total_flats, 0) AS total_flats,
  COALESCE(f.available_flats, 0) AS available_flats,
  COALESCE(f.rented_flats, 0) AS rented_flats,
  COALESCE(f.avg_rent, 0) AS avg_rent,
  -- Tenant statistics
  COALESCE(t.total_tenants, 0) AS total_tenants,
  COALESCE(t.active_tenants, 0) AS active_tenants,
  -- Match statistics
  COALESCE(m.total_matches, 0) AS total_matches,
  COALESCE(m.green_matches, 0) AS green_matches,
  COALESCE(m.yellow_matches, 0) AS yellow_matches,
  COALESCE(m.red_matches, 0) AS red_matches,
  COALESCE(m.avg_match_score, 0) AS avg_match_score,
  -- Recent activity
  f.latest_flat_added,
  t.latest_tenant_added,
  m.latest_match_calculated
FROM agents a
LEFT JOIN (
  SELECT 
    agent_id, 
    COUNT(*) AS total_flats, 
    COUNT(*) FILTER (WHERE available = true) AS available_flats,
    COUNT(*) FILTER (WHERE available = false) AS rented_flats,
    ROUND(AVG(rent)::numeric, 0) AS avg_rent,
    MAX(created_at) AS latest_flat_added
  FROM flats 
  GROUP BY agent_id
) f ON f.agent_id = a.id
LEFT JOIN (
  SELECT 
    agent_id, 
    COUNT(*) AS total_tenants,
    COUNT(*) FILTER (WHERE status = 'active' OR status IS NULL) AS active_tenants,
    MAX(created_at) AS latest_tenant_added
  FROM tenants 
  GROUP BY agent_id
) t ON t.agent_id = a.id
LEFT JOIN (
  SELECT 
    COALESCE(ten.agent_id, fl.agent_id) AS agent_id,
    COUNT(*) AS total_matches,
    COUNT(*) FILTER (WHERE mr.match_color = 'green') AS green_matches,
    COUNT(*) FILTER (WHERE mr.match_color = 'yellow') AS yellow_matches,
    COUNT(*) FILTER (WHERE mr.match_color = 'red') AS red_matches,
    ROUND(AVG(mr.match_score)::numeric, 1) AS avg_match_score,
    MAX(mr.calculated_at) AS latest_match_calculated
  FROM match_results mr
  LEFT JOIN tenants ten ON ten.id = mr.tenant_id
  LEFT JOIN flats fl ON fl.id = mr.flat_id
  GROUP BY COALESCE(ten.agent_id, fl.agent_id)
) m ON m.agent_id = a.id;
-- No WHERE clause - access is controlled by agents table RLS

GRANT SELECT ON vw_agent_dashboard TO authenticated;

-- =============================================
-- VERIFICATION: Test admin access
-- =============================================
-- After running this, login as admin and check:
-- SELECT * FROM vw_tenant_matches_detailed;
-- SELECT * FROM vw_agent_dashboard;
-- 
-- Admin should see ALL rows
-- Agent should see only their own rows


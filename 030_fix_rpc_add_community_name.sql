-- =============================================
-- 030_fix_rpc_add_community_name.sql
-- Fix: Add community_name to match_flats_by_embedding RPC
-- and lower the minimum similarity floor for better recall.
-- =============================================
-- Run this in Supabase SQL Editor.
-- =============================================

DROP FUNCTION IF EXISTS public.match_flats_by_embedding(vector, uuid, int, float);

CREATE OR REPLACE FUNCTION public.match_flats_by_embedding(
  query_embedding   vector(1536),
  p_agent_id        uuid,
  match_count       int     DEFAULT 5,
  p_min_similarity  float   DEFAULT 0.0
)
RETURNS TABLE (
  id              uuid,
  flat_no         varchar,
  location        varchar,
  community_name  varchar,   -- ← ADDED: so bot can display community name
  bhk_type        int,
  rent            numeric,
  sft             int,
  facing          varchar,
  furnishing_type text,
  floor           int,
  amenities       text[],
  notes           text,
  available       boolean,
  agent_id        uuid,
  similarity      float
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    id, flat_no, location, community_name, bhk_type, rent, sft, facing,
    furnishing_type, floor, amenities, notes, available, agent_id, similarity
  FROM (
    SELECT
      f.id,
      f.flat_no,
      f.location,
      f.community_name,
      f.bhk_type,
      f.rent,
      f.sft,
      f.facing,
      f.furnishing_type,
      f.floor,
      f.amenities,
      f.notes,
      f.available,
      f.agent_id,
      1 - (f.embedding <=> query_embedding) AS similarity
    FROM flats f
    WHERE
      f.available  = TRUE
      AND f.agent_id   = p_agent_id
      AND f.embedding  IS NOT NULL
    ORDER BY f.embedding <=> query_embedding
    LIMIT match_count * 8  -- over-fetch more candidates
  ) candidates
  WHERE similarity > p_min_similarity
  ORDER BY similarity DESC
  LIMIT match_count;
$$;

GRANT EXECUTE ON FUNCTION public.match_flats_by_embedding(vector, uuid, int, float)
  TO anon, authenticated, service_role;

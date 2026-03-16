-- =============================================
-- 031_optimize_vector_search.sql
-- Optimizes response times for the WhatsApp bot by adding
-- vector indexing and efficient filtering indexes.
-- =============================================
-- Run this in Supabase SQL Editor.
-- =============================================

-- 1. Create a B-Tree index for the common filters (agent_id and available)
-- This allows Postgres to quickly narrow down to a single agent's available flats
-- before performing vector similarity matches.
CREATE INDEX IF NOT EXISTS idx_flats_agent_available 
ON flats (agent_id, available);

-- 2. Create the HNSW index on the embedding column for extremely fast vector search
-- We use vector_cosine_ops because the match_flats_by_embedding RPC uses the <=> operator
-- m=16 and ef_construction=64 are good default parameters for 1536 dim vectors (OpenAI)
CREATE INDEX IF NOT EXISTS idx_flats_embedding_hnsw 
ON flats USING hnsw (embedding vector_cosine_ops) 
WITH (m = 16, ef_construction = 64);

-- Note: Depending on the number of flats, replacing an HNSW index could take some seconds or minutes.
-- If the table is very large, consider using CONCURRENTLY but it requires no transaction block.

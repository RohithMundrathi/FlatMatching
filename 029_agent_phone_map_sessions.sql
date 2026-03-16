-- =============================================
-- 029_agent_phone_map_sessions.sql
-- Agent-Only WhatsApp Bot: Phone Map + Sessions
-- =============================================

-- 1. AGENT PHONE MAP
-- Maps each agent's registered WhatsApp number to their agent_id.
-- The bot identifies agents by who is SENDING (the `from` field),
-- so this uses the agent's own personal/business WhatsApp number.
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS agent_phone_map (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id     uuid NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  phone_number text NOT NULL,        -- E.164 format without +, e.g. "919876543210"
  status       text NOT NULL DEFAULT 'active'
                    CHECK (status IN ('active', 'inactive', 'suspended')),
  description  text,                 -- e.g. "Rajesh's primary number"
  created_at   timestamptz DEFAULT now(),
  updated_at   timestamptz DEFAULT now(),
  UNIQUE (phone_number)              -- one phone = one agent, no sharing
);

-- Index for the hot-path lookup: from → agent_id
CREATE INDEX IF NOT EXISTS idx_agent_phone_map_phone
  ON agent_phone_map (phone_number)
  WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_agent_phone_map_agent
  ON agent_phone_map (agent_id);

-- ─────────────────────────────────────────────────────────────
-- 2. AGENT SESSIONS TABLE
-- Database-backed session store for shared hosting environments
-- (better than file sessions on Hostinger — survives server restarts,
--  is queryable, and can be cleaned up with a SQL cron job).
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS agent_sessions (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phone        text NOT NULL,                    -- sender phone, matches agent_phone_map.phone_number
  agent_id     uuid REFERENCES agents(id) ON DELETE CASCADE,
  -- Conversation history stored as JSONB array of {role, content} objects
  history      jsonb NOT NULL DEFAULT '[]'::jsonb,
  -- Pagination cursor: stores the embedding vector and offset for "show more"
  pagination   jsonb DEFAULT NULL,
  last_message text,                             -- last user message (for debug/analytics)
  updated_at   timestamptz DEFAULT now(),
  created_at   timestamptz DEFAULT now(),
  UNIQUE (phone)                                 -- one session file per agent number
);

-- Index for fast phone lookup
CREATE INDEX IF NOT EXISTS idx_agent_sessions_phone ON agent_sessions (phone);
CREATE INDEX IF NOT EXISTS idx_agent_sessions_updated ON agent_sessions (updated_at DESC);

-- ─────────────────────────────────────────────────────────────
-- 3. HELPER FUNCTION: get_agent_by_phone
-- Used by the PHP webhook to identify the agent in one DB call.
-- Returns NULL if the phone is not registered or is inactive.
-- ─────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_agent_by_phone(p_phone text)
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  -- Normalise: strip leading + if present, then look up
  SELECT agent_id
  FROM   agent_phone_map
  WHERE  phone_number = ltrim(p_phone, '+')
    AND  status = 'active'
  LIMIT  1;
$$;

GRANT EXECUTE ON FUNCTION public.get_agent_by_phone(text)
  TO anon, authenticated, service_role;

-- ─────────────────────────────────────────────────────────────
-- 4. SESSION UPSERT FUNCTION
-- Atomic upsert of session data: creates if new, updates if exists.
-- Keeps the history trimmed to the last 10 messages.
-- ─────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.upsert_agent_session(
  p_phone      text,
  p_agent_id   uuid,
  p_history    jsonb,
  p_pagination jsonb DEFAULT NULL,
  p_last_msg   text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_trimmed jsonb;
BEGIN
  -- Keep last 10 messages only
  v_trimmed := (
    SELECT jsonb_agg(elem)
    FROM (
      SELECT elem
      FROM   jsonb_array_elements(p_history) AS elem
      LIMIT  10 OFFSET GREATEST(0, jsonb_array_length(p_history) - 10)
    ) sub
  );

  INSERT INTO agent_sessions (phone, agent_id, history, pagination, last_message, updated_at)
  VALUES (p_phone, p_agent_id, COALESCE(v_trimmed, '[]'), p_pagination, p_last_msg, now())
  ON CONFLICT (phone) DO UPDATE
    SET history      = COALESCE(v_trimmed, '[]'),
        pagination   = p_pagination,
        agent_id     = p_agent_id,
        last_message = p_last_msg,
        updated_at   = now();
END;
$$;

GRANT EXECUTE ON FUNCTION public.upsert_agent_session(text, uuid, jsonb, jsonb, text)
  TO anon, authenticated, service_role;

-- ─────────────────────────────────────────────────────────────
-- 5. SEED: Register demo agents in the phone map
-- Replace UUIDs with real agent IDs from your agents table.
-- ─────────────────────────────────────────────────────────────
-- INSERT INTO agent_phone_map (agent_id, phone_number, description) VALUES
--   ('11111111-1111-1111-1111-111111111111', '919876543210', 'Rajesh Kumar - Agent 1'),
--   ('22222222-2222-2222-2222-222222222222', '919111111111', 'Priya Sharma - Agent 2'),
--   ('33333333-3333-3333-3333-333333333333', '919222222222', 'Amit Patel - Agent 3');

-- ─────────────────────────────────────────────────────────────
-- 6. SESSION CLEANUP (run as a scheduled job or pg_cron)
-- Deletes sessions older than 30 days to prevent table bloat.
-- ─────────────────────────────────────────────────────────────
-- DELETE FROM agent_sessions WHERE updated_at < now() - INTERVAL '30 days';

-- ─────────────────────────────────────────────────────────────
-- 7. RLS POLICIES
-- ─────────────────────────────────────────────────────────────
ALTER TABLE agent_phone_map  ENABLE ROW LEVEL SECURITY;
ALTER TABLE agent_sessions   ENABLE ROW LEVEL SECURITY;

-- Service role bypasses RLS (used by the bot webhook)
CREATE POLICY "service_role_all_phone_map"
  ON agent_phone_map FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE POLICY "service_role_all_sessions"
  ON agent_sessions FOR ALL TO service_role USING (true) WITH CHECK (true);

-- Agents can only read/manage their own phone map entries
CREATE POLICY "agent_phone_map_own_read"
  ON agent_phone_map FOR SELECT TO authenticated
  USING (agent_id = auth.uid());

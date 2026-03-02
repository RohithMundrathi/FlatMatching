-- =============================================
-- 019_add_serial_number.sql
-- Add Serial Number (S.NO) to Flats and Tenants Tables
-- =============================================

-- Step 1: Add S.NO column to flats table
-- =============================================

ALTER TABLE flats 
  ADD COLUMN IF NOT EXISTS s_no INTEGER;

-- Step 2: Add S.NO column to tenants table
-- =============================================

ALTER TABLE tenants 
  ADD COLUMN IF NOT EXISTS s_no INTEGER;

-- Step 3: Create function to assign S.NO for flats
-- =============================================

CREATE OR REPLACE FUNCTION assign_flat_s_no()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_max_s_no INTEGER;
  v_lock_key BIGINT;
BEGIN
  -- Only assign if s_no is not already set
  IF NEW.s_no IS NOT NULL THEN
    RETURN NEW;
  END IF;
  
  -- Create a unique lock key based on agent_id hash
  -- Convert UUID to bigint using hash function
  v_lock_key := abs(hashtext(NEW.agent_id::text))::bigint;
  
  -- Acquire advisory lock for this agent (prevents concurrent inserts)
  -- This ensures only one insert per agent can assign S.NO at a time
  PERFORM pg_advisory_xact_lock(v_lock_key);
  
  -- Get the maximum S.NO for this agent's flats
  -- Lock ensures no other transaction can read/write at the same time
  SELECT COALESCE(MAX(s_no), 0) INTO v_max_s_no
  FROM flats
  WHERE agent_id = NEW.agent_id;
  
  -- Assign next S.NO (guaranteed unique due to lock)
  NEW.s_no := v_max_s_no + 1;
  
  RETURN NEW;
END;
$$;

-- Step 4: Create function to assign S.NO for tenants
-- =============================================

CREATE OR REPLACE FUNCTION assign_tenant_s_no()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_max_s_no INTEGER;
  v_lock_key BIGINT;
BEGIN
  -- Only assign if s_no is not already set
  IF NEW.s_no IS NOT NULL THEN
    RETURN NEW;
  END IF;
  
  -- Create a unique lock key based on agent_id hash
  -- Add 'tenant' suffix to avoid conflict with flats lock key
  -- Convert UUID to bigint using hash function
  v_lock_key := abs(hashtext(NEW.agent_id::text || 'tenant'))::bigint;
  
  -- Acquire advisory lock for this agent (prevents concurrent inserts)
  -- This ensures only one insert per agent can assign S.NO at a time
  PERFORM pg_advisory_xact_lock(v_lock_key);
  
  -- Get the maximum S.NO for this agent's tenants
  -- Lock ensures no other transaction can read/write at the same time
  SELECT COALESCE(MAX(s_no), 0) INTO v_max_s_no
  FROM tenants
  WHERE agent_id = NEW.agent_id;
  
  -- Assign next S.NO (guaranteed unique due to lock)
  NEW.s_no := v_max_s_no + 1;
  
  RETURN NEW;
END;
$$;

-- Step 5: Create triggers to auto-assign S.NO
-- =============================================

DROP TRIGGER IF EXISTS trg_assign_flat_s_no ON flats;
CREATE TRIGGER trg_assign_flat_s_no
  BEFORE INSERT ON flats
  FOR EACH ROW
  EXECUTE FUNCTION assign_flat_s_no();

DROP TRIGGER IF EXISTS trg_assign_tenant_s_no ON tenants;
CREATE TRIGGER trg_assign_tenant_s_no
  BEFORE INSERT ON tenants
  FOR EACH ROW
  EXECUTE FUNCTION assign_tenant_s_no();

-- Step 6: Backfill S.NO for existing records
-- =============================================

-- Backfill flats
DO $$
DECLARE
  v_agent RECORD;
  v_flat RECORD;
  v_counter INTEGER;
BEGIN
  FOR v_agent IN SELECT DISTINCT agent_id FROM flats LOOP
    v_counter := 0;
    
    -- Update flats for this agent in order of creation
    FOR v_flat IN 
      SELECT id
      FROM flats
      WHERE agent_id = v_agent.agent_id AND s_no IS NULL
      ORDER BY created_at, id
    LOOP
      v_counter := v_counter + 1;
      UPDATE flats
      SET s_no = v_counter
      WHERE id = v_flat.id;
    END LOOP;
  END LOOP;
END $$;

-- Backfill tenants
DO $$
DECLARE
  v_agent RECORD;
  v_tenant RECORD;
  v_counter INTEGER;
BEGIN
  FOR v_agent IN SELECT DISTINCT agent_id FROM tenants LOOP
    v_counter := 0;
    
    -- Update tenants for this agent in order of creation
    FOR v_tenant IN 
      SELECT id
      FROM tenants
      WHERE agent_id = v_agent.agent_id AND s_no IS NULL
      ORDER BY created_at, id
    LOOP
      v_counter := v_counter + 1;
      UPDATE tenants
      SET s_no = v_counter
      WHERE id = v_tenant.id;
    END LOOP;
  END LOOP;
END $$;

-- Step 7: Set S.NO to NOT NULL and add unique constraints
-- =============================================

-- Re-backfill any remaining NULLs (in case new records were inserted during migration)
DO $$
DECLARE
  v_agent RECORD;
  v_flat RECORD;
  v_counter INTEGER;
BEGIN
  FOR v_agent IN SELECT DISTINCT agent_id FROM flats WHERE s_no IS NULL LOOP
    SELECT COALESCE(MAX(s_no), 0) INTO v_counter FROM flats WHERE agent_id = v_agent.agent_id;
    
    FOR v_flat IN 
      SELECT id FROM flats WHERE agent_id = v_agent.agent_id AND s_no IS NULL ORDER BY created_at, id
    LOOP
      v_counter := v_counter + 1;
      UPDATE flats SET s_no = v_counter WHERE id = v_flat.id;
    END LOOP;
  END LOOP;
END $$;

DO $$
DECLARE
  v_agent RECORD;
  v_tenant RECORD;
  v_counter INTEGER;
BEGIN
  FOR v_agent IN SELECT DISTINCT agent_id FROM tenants WHERE s_no IS NULL LOOP
    SELECT COALESCE(MAX(s_no), 0) INTO v_counter FROM tenants WHERE agent_id = v_agent.agent_id;
    
    FOR v_tenant IN 
      SELECT id FROM tenants WHERE agent_id = v_agent.agent_id AND s_no IS NULL ORDER BY created_at, id
    LOOP
      v_counter := v_counter + 1;
      UPDATE tenants SET s_no = v_counter WHERE id = v_tenant.id;
    END LOOP;
  END LOOP;
END $$;

-- Now make s_no NOT NULL (all records should have values now)
ALTER TABLE flats ALTER COLUMN s_no SET NOT NULL;
ALTER TABLE tenants ALTER COLUMN s_no SET NOT NULL;

-- Add unique constraint to prevent duplicate S.NO per agent
-- This provides database-level protection against duplicates
ALTER TABLE flats 
  DROP CONSTRAINT IF EXISTS flats_agent_s_no_unique;
ALTER TABLE flats 
  ADD CONSTRAINT flats_agent_s_no_unique UNIQUE (agent_id, s_no);

ALTER TABLE tenants 
  DROP CONSTRAINT IF EXISTS tenants_agent_s_no_unique;
ALTER TABLE tenants 
  ADD CONSTRAINT tenants_agent_s_no_unique UNIQUE (agent_id, s_no);

-- Create indexes for S.NO filtering
CREATE INDEX IF NOT EXISTS idx_flats_s_no ON flats(agent_id, s_no);
CREATE INDEX IF NOT EXISTS idx_tenants_s_no ON tenants(agent_id, s_no);

-- Step 8: Add comments
-- =============================================

COMMENT ON COLUMN flats.s_no IS 'Serial number unique per agent, auto-assigned on insert';
COMMENT ON COLUMN tenants.s_no IS 'Serial number unique per agent, auto-assigned on insert';

-- Done!
SELECT 'Serial number (S.NO) columns added successfully!' as status;


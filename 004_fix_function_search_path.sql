-- 004_fix_function_search_path.sql (corrected)

-- =========================================
-- Drop existing functions with old signatures
-- =========================================

DROP FUNCTION IF EXISTS upsert_flat_from_staging(uuid);
DROP FUNCTION IF EXISTS upsert_tenant_from_staging(uuid);

-- =========================================
-- Recreate with new return types and fixed search_path
-- =========================================

CREATE OR REPLACE FUNCTION upsert_flat_from_staging(p_staging_id UUID)
RETURNS TABLE(success BOOLEAN, message TEXT, flat_id UUID)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_staging_row RECORD;
  v_agent_record RECORD;
  v_flat_id UUID;
  v_error_msg TEXT;
BEGIN
  -- Fetch staging record with row lock
  SELECT * INTO v_staging_row FROM staging_intakes
  WHERE id = p_staging_id 
  AND form_type = 'flats' 
  AND status = 'pending'
  FOR UPDATE;

  IF v_staging_row IS NULL THEN
    RETURN QUERY SELECT false, 'Staging record not found or already processed'::TEXT, NULL::UUID;
    RETURN;
  END IF;

  -- Verify agent exists and is active
  SELECT * INTO v_agent_record FROM agents
  WHERE id = v_staging_row.agent_id::UUID
  AND status = 'active';

  IF v_agent_record IS NULL THEN
    UPDATE staging_intakes 
    SET status = 'rejected', error_message = 'Agent not found or inactive'
    WHERE id = p_staging_id;
    RETURN QUERY SELECT false, 'Agent not found or inactive'::TEXT, NULL::UUID;
    RETURN;
  END IF;

  -- Validate required fields
  IF (v_staging_row.data->>'flat_no') IS NULL OR 
     (v_staging_row.data->>'flat_no')::TEXT = '' THEN
    v_error_msg := 'flat_no is required';
  ELSIF (v_staging_row.data->>'bhk_type')::INT < 1 OR (v_staging_row.data->>'bhk_type')::INT > 5 THEN
    v_error_msg := 'bhk_type must be between 1 and 5';
  ELSIF (v_staging_row.data->>'rent')::DECIMAL <= 0 THEN
    v_error_msg := 'rent must be greater than 0';
  ELSIF (v_staging_row.data->>'sft')::INT <= 0 THEN
    v_error_msg := 'sft must be greater than 0';
  END IF;

  IF v_error_msg IS NOT NULL THEN
    UPDATE staging_intakes 
    SET status = 'rejected', error_message = v_error_msg
    WHERE id = p_staging_id;
    RETURN QUERY SELECT false, v_error_msg, NULL::UUID;
    RETURN;
  END IF;

  -- UPSERT into flats table
  INSERT INTO flats (
    agent_id, flat_no, bhk_type, rent, sft, facing, location, -- Updated from community_name
    amenities, notes
  ) VALUES (
    v_staging_row.agent_id::UUID,
    (v_staging_row.data->>'flat_no')::VARCHAR(50),
    (v_staging_row.data->>'bhk_type')::INT,
    (v_staging_row.data->>'rent')::DECIMAL,
    (v_staging_row.data->>'sft')::INT,
    v_staging_row.data->>'facing',
    (v_staging_row.data->>'location')::VARCHAR(255), -- Updated from community_name
    (v_staging_row.data->'amenities')::TEXT[],
    v_staging_row.data->>'notes'
  )
  ON CONFLICT (agent_id, flat_no) DO UPDATE SET
    bhk_type = EXCLUDED.bhk_type,
    rent = EXCLUDED.rent,
    sft = EXCLUDED.sft,
    facing = EXCLUDED.facing,
    location = EXCLUDED.location, -- Updated from community_name
    amenities = EXCLUDED.amenities,
    notes = EXCLUDED.notes,
    updated_at = NOW()
  RETURNING flats.id INTO v_flat_id;

  -- Mark staging as processed
  UPDATE staging_intakes
  SET status = 'processed', 
      processed_at = NOW(),
      processed_by = v_staging_row.agent_id::UUID
  WHERE id = p_staging_id;

  RETURN QUERY SELECT true, 'Flat upserted successfully'::TEXT, v_flat_id;

EXCEPTION WHEN OTHERS THEN
  UPDATE staging_intakes 
  SET status = 'rejected', error_message = 'Database error: ' || SQLERRM
  WHERE id = p_staging_id;
  RETURN QUERY SELECT false, ('Database error: ' || SQLERRM)::TEXT, NULL::UUID;
END;
$$;

CREATE OR REPLACE FUNCTION upsert_tenant_from_staging(p_staging_id UUID)
RETURNS TABLE(success BOOLEAN, message TEXT, tenant_id UUID)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_staging_row RECORD;
  v_agent_record RECORD;
  v_tenant_id UUID;
  v_error_msg TEXT;
BEGIN
  -- Fetch staging record with row lock
  SELECT * INTO v_staging_row FROM staging_intakes
  WHERE id = p_staging_id 
  AND form_type = 'tenants' 
  AND status = 'pending'
  FOR UPDATE;

  IF v_staging_row IS NULL THEN
    RETURN QUERY SELECT false, 'Staging record not found or already processed'::TEXT, NULL::UUID;
    RETURN;
  END IF;

  -- Verify agent exists and is active
  SELECT * INTO v_agent_record FROM agents
  WHERE id = v_staging_row.agent_id::UUID
  AND status = 'active';

  IF v_agent_record IS NULL THEN
    UPDATE staging_intakes 
    SET status = 'rejected', error_message = 'Agent not found or inactive'
    WHERE id = p_staging_id;
    RETURN QUERY SELECT false, 'Agent not found or inactive'::TEXT, NULL::UUID;
    RETURN;
  END IF;

  -- Validate required fields
  IF (v_staging_row.data->>'name') IS NULL OR 
     (v_staging_row.data->>'name')::TEXT = '' THEN
    v_error_msg := 'name is required';
  ELSIF (v_staging_row.data->>'bhk_type')::INT < 1 OR (v_staging_row.data->>'bhk_type')::INT > 5 THEN
    v_error_msg := 'bhk_type must be between 1 and 5';
  ELSIF (v_staging_row.data->>'budget_min')::DECIMAL <= 0 THEN
    v_error_msg := 'budget_min must be greater than 0';
  ELSIF (v_staging_row.data->>'budget_max')::DECIMAL <= 0 THEN
    v_error_msg := 'budget_max must be greater than 0';
  ELSIF (v_staging_row.data->>'budget_min')::DECIMAL > (v_staging_row.data->>'budget_max')::DECIMAL THEN
    v_error_msg := 'budget_min cannot be greater than budget_max';
  END IF;

  IF v_error_msg IS NOT NULL THEN
    UPDATE staging_intakes 
    SET status = 'rejected', error_message = v_error_msg
    WHERE id = p_staging_id;
    RETURN QUERY SELECT false, v_error_msg, NULL::UUID;
    RETURN;
  END IF;

  -- Insert tenant
  INSERT INTO tenants (
    agent_id, name, phone, email, bhk_type, 
    budget_min, budget_max, sft_min, sft_max, 
    facing, preferred_locations, family_size, notes
  ) VALUES (
    v_staging_row.agent_id::UUID,
    (v_staging_row.data->>'name')::VARCHAR(255),
    v_staging_row.data->>'phone',
    v_staging_row.data->>'email',
    (v_staging_row.data->>'bhk_type')::INT,
    (v_staging_row.data->>'budget_min')::DECIMAL,
    (v_staging_row.data->>'budget_max')::DECIMAL,
    COALESCE((v_staging_row.data->>'sft_min')::INT, 0),
    COALESCE((v_staging_row.data->>'sft_max')::INT, 10000),
    v_staging_row.data->>'facing',
    (v_staging_row.data->'preferred_locations')::TEXT[],
    (v_staging_row.data->>'family_size')::INT,
    v_staging_row.data->>'notes'
  )
  RETURNING tenants.id INTO v_tenant_id;

  -- Mark staging as processed
  UPDATE staging_intakes
  SET status = 'processed', 
      processed_at = NOW(),
      processed_by = v_staging_row.agent_id::UUID
  WHERE id = p_staging_id;

  RETURN QUERY SELECT true, 'Tenant created successfully'::TEXT, v_tenant_id;

EXCEPTION WHEN OTHERS THEN
  UPDATE staging_intakes 
  SET status = 'rejected', error_message = 'Database error: ' || SQLERRM
  WHERE id = p_staging_id;
  RETURN QUERY SELECT false, ('Database error: ' || SQLERRM)::TEXT, NULL::UUID;
END;
$$;

-- =========================================
-- Fix other functions (helper functions + audit trigger)
-- =========================================

CREATE OR REPLACE FUNCTION public.current_agent_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT NULLIF(COALESCE(
    auth.jwt() -> 'app_metadata' ->> 'agent_id',
    auth.jwt() ->> 'agent_id'
  ), '')::uuid;
$$;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT COALESCE(
    (auth.jwt() -> 'app_metadata' ->> 'role') = 'admin' OR
    (auth.jwt() -> 'user_metadata' ->> 'role') = 'admin',
    false
  );
$$;

CREATE OR REPLACE FUNCTION audit_trigger_func()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_old jsonb;
  v_new jsonb;
BEGIN
  IF TG_OP='DELETE' THEN
    v_old := to_jsonb(OLD);
    INSERT INTO audit_log(table_name,record_id,operation,old_data,changed_by,ip_address)
    VALUES (TG_TABLE_NAME,OLD.id,'DELETE',v_old, auth.uid(), inet_client_addr());
    RETURN OLD;
  ELSIF TG_OP='UPDATE' THEN
    v_old := to_jsonb(OLD);
    v_new := to_jsonb(NEW);
    IF v_old IS DISTINCT FROM v_new THEN
      INSERT INTO audit_log(table_name,record_id,operation,old_data,new_data,changed_by,ip_address)
      VALUES (TG_TABLE_NAME,NEW.id,'UPDATE',v_old,v_new, auth.uid(), inet_client_addr());
    END IF;
    RETURN NEW;
  ELSE
    v_new := to_jsonb(NEW);
    INSERT INTO audit_log(table_name,record_id,operation,new_data,changed_by,ip_address)
    VALUES (TG_TABLE_NAME,NEW.id,'INSERT',v_new, auth.uid(), inet_client_addr());
    RETURN NEW;
  END IF;

  -- Example of handling changes in flats table
  IF TG_TABLE_NAME = 'flats' THEN
    IF TG_OP = 'UPDATE' THEN
      v_old := to_jsonb(OLD);
      v_new := to_jsonb(NEW);
      IF v_old->>'location' IS DISTINCT FROM v_new->>'location' THEN -- Updated from community_name
        INSERT INTO audit_log(table_name, record_id, operation, old_data, new_data, changed_by, ip_address)
        VALUES (TG_TABLE_NAME, NEW.id, 'UPDATE', v_old, v_new, auth.uid(), inet_client_addr());
      END IF;
    END IF;
  END IF;
END;
$$;

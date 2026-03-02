-- 023_allow_duplicates.sql
-- Remove unique constraints to allow duplicate flats and tenants per agent

-- 1. Drop constraints on FLATS table
-- Try dropping common names for the agent_id + flat_no constraint
ALTER TABLE flats DROP CONSTRAINT IF EXISTS flats_agent_id_flat_no_key;
ALTER TABLE flats DROP CONSTRAINT IF EXISTS flats_agent_id_flat_no_community_name_key; -- In case it included community/location
DROP INDEX IF EXISTS flats_agent_id_flat_no_idx;

-- 2. Drop constraints on TENANTS table
ALTER TABLE tenants DROP CONSTRAINT IF EXISTS tenants_agent_id_phone_key;
ALTER TABLE tenants DROP CONSTRAINT IF EXISTS tenants_phone_key; -- Sometimes just phone is unique
DROP INDEX IF EXISTS tenants_agent_id_phone_idx;

-- 3. Redefine upsert_flat_from_staging to INSERT ONLY (No ON CONFLICT)
DROP FUNCTION IF EXISTS upsert_flat_from_staging(uuid);

CREATE OR REPLACE FUNCTION upsert_flat_from_staging(staging_id UUID)
RETURNS TABLE(flat_id UUID) AS $$
DECLARE
  v_staging_record RECORD;
  v_flat_id UUID;
BEGIN
  -- Get staging record
  SELECT * INTO v_staging_record FROM staging_intakes WHERE id = staging_id;
  
  IF v_staging_record IS NULL THEN
    RAISE EXCEPTION 'Staging record not found';
  END IF;

  -- Insert flat (Allow duplicates)
  INSERT INTO flats (
    agent_id,
    flat_no,
    bhk_type,
    rent,
    sft,
    facing,
    community_name, 
    amenities,
    floor,
    available_from,
    deposit,
    furnishing,
    photos,
    created_at,
    updated_at
  ) VALUES (
    v_staging_record.agent_id,
    v_staging_record.data->>'flat_no',
    (v_staging_record.data->>'bhk_type')::INTEGER,
    (v_staging_record.data->>'rent')::NUMERIC,
    (v_staging_record.data->>'sft')::NUMERIC,
    v_staging_record.data->>'facing',
    v_staging_record.data->>'community_name',
    (v_staging_record.data->'amenities')::TEXT[],
    (v_staging_record.data->>'floor')::INTEGER,
    (v_staging_record.data->>'available_from')::TIMESTAMP WITH TIME ZONE,
    (v_staging_record.data->>'deposit')::NUMERIC,
    v_staging_record.data->>'furnishing',
    (v_staging_record.data->'photos')::TEXT[],
    NOW(),
    NOW()
  )
  RETURNING id INTO v_flat_id;

  -- Update staging record
  UPDATE staging_intakes 
  SET status = 'processed', processed_at = NOW()
  WHERE id = staging_id;

  RETURN QUERY SELECT v_flat_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Redefine upsert_tenant_from_staging to INSERT ONLY (No ON CONFLICT)
DROP FUNCTION IF EXISTS upsert_tenant_from_staging(uuid);

CREATE OR REPLACE FUNCTION upsert_tenant_from_staging(staging_id UUID)
RETURNS TABLE(tenant_id UUID) AS $$
DECLARE
  v_staging_record RECORD;
  v_tenant_id UUID;
BEGIN
  -- Get staging record
  SELECT * INTO v_staging_record FROM staging_intakes WHERE id = staging_id;
  
  IF v_staging_record IS NULL THEN
    RAISE EXCEPTION 'Staging record not found';
  END IF;

  -- Insert tenant (Allow duplicates)
  INSERT INTO tenants (
    agent_id,
    name,
    phone,
    email,
    bhk_preference,
    budget_min,
    budget_max,
    move_in_date,
    occupation,
    family_size,
    preferred_locations,
    preferences,
    created_at,
    updated_at
  ) VALUES (
    v_staging_record.agent_id,
    v_staging_record.data->>'name',
    v_staging_record.data->>'phone',
    v_staging_record.data->>'email',
    (v_staging_record.data->>'bhk_preference')::INTEGER,
    (v_staging_record.data->>'budget_min')::NUMERIC,
    (v_staging_record.data->>'budget_max')::NUMERIC,
    (v_staging_record.data->>'move_in_date')::TIMESTAMP WITH TIME ZONE,
    v_staging_record.data->>'occupation',
    (v_staging_record.data->>'family_size')::INTEGER,
    (v_staging_record.data->'preferred_locations')::TEXT[],
    v_staging_record.data->'preferences',
    NOW(),
    NOW()
  )
  RETURNING id INTO v_tenant_id;

  -- Update staging record
  UPDATE staging_intakes 
  SET status = 'processed', processed_at = NOW()
  WHERE id = staging_id;

  RETURN QUERY SELECT v_tenant_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

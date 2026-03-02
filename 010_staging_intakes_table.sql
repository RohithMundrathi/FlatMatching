-- Create staging_intakes table for intake form submissions
CREATE TABLE IF NOT EXISTS staging_intakes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  form_type TEXT NOT NULL CHECK (form_type IN ('flats', 'tenants')),
  data JSONB NOT NULL,
  token_id UUID NOT NULL REFERENCES intake_tokens(token_id) ON DELETE CASCADE,
  received_at TIMESTAMP WITH TIME ZONE NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'processed', 'failed')),
  error_message TEXT,
  processed_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for common queries
CREATE INDEX idx_staging_intakes_agent_id ON staging_intakes(agent_id);
CREATE INDEX idx_staging_intakes_form_type ON staging_intakes(form_type);
CREATE INDEX idx_staging_intakes_token_id ON staging_intakes(token_id);
CREATE INDEX idx_staging_intakes_status ON staging_intakes(status);
CREATE INDEX idx_staging_intakes_created_at ON staging_intakes(created_at);

-- Enable RLS
ALTER TABLE staging_intakes ENABLE ROW LEVEL SECURITY;

-- RLS Policy: Admins can view all staging records
CREATE POLICY "Admins can view all staging intakes"
  ON staging_intakes FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM agents
      WHERE agents.id = auth.uid()
      AND agents.role = 'admin'
    )
  );

-- RLS Policy: Agents can view their own staging records
CREATE POLICY "Agents can view their own staging intakes"
  ON staging_intakes FOR SELECT
  USING (
    agent_id = (
      SELECT id FROM agents WHERE id = auth.uid()
    )
  );

-- RLS Policy: Service role can insert (via Edge Function)
CREATE POLICY "Service role can insert staging intakes"
  ON staging_intakes FOR INSERT
  WITH CHECK (true);

-- RLS Policy: Service role can update (via Edge Function)
CREATE POLICY "Service role can update staging intakes"
  ON staging_intakes FOR UPDATE
  USING (true);

-- Create function to auto-update updated_at
CREATE OR REPLACE FUNCTION update_staging_intakes_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for updated_at
CREATE TRIGGER staging_intakes_updated_at_trigger
BEFORE UPDATE ON staging_intakes
FOR EACH ROW
EXECUTE FUNCTION update_staging_intakes_updated_at();

-- Add used_count column to intake_tokens if it doesn't exist
ALTER TABLE intake_tokens
ADD COLUMN IF NOT EXISTS used_count INTEGER DEFAULT 0,
ADD COLUMN IF NOT EXISTS last_used_at TIMESTAMP WITH TIME ZONE;

-- Create function to upsert flat from staging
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

  -- Upsert flat
  INSERT INTO flats (
    agent_id,
    flat_no,
    bhk_type,
    rent,
    sft,
    facing,
    community_name, -- Updated from location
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
    v_staging_record.data->>'community_name', -- Updated from location
    (v_staging_record.data->'amenities')::TEXT[],
    (v_staging_record.data->>'floor')::INTEGER,
    (v_staging_record.data->>'available_from')::TIMESTAMP WITH TIME ZONE,
    (v_staging_record.data->>'deposit')::NUMERIC,
    v_staging_record.data->>'furnishing',
    (v_staging_record.data->'photos')::TEXT[],
    NOW(),
    NOW()
  )
  ON CONFLICT (agent_id, flat_no, community_name) -- Updated from location
  DO UPDATE SET
    bhk_type = EXCLUDED.bhk_type,
    rent = EXCLUDED.rent,
    sft = EXCLUDED.sft,
    facing = EXCLUDED.facing,
    community_name = EXCLUDED.community_name, -- Updated from location
    amenities = EXCLUDED.amenities,
    floor = EXCLUDED.floor,
    available_from = EXCLUDED.available_from,
    deposit = EXCLUDED.deposit,
    furnishing = EXCLUDED.furnishing,
    photos = EXCLUDED.photos,
    updated_at = NOW()
  RETURNING id INTO v_flat_id;

  -- Update staging record
  UPDATE staging_intakes 
  SET status = 'processed', processed_at = NOW()
  WHERE id = staging_id;

  RETURN QUERY SELECT v_flat_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create function to upsert tenant from staging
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

  -- Upsert tenant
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
  ON CONFLICT (agent_id, phone) 
  DO UPDATE SET
    name = EXCLUDED.name,
    email = EXCLUDED.email,
    bhk_preference = EXCLUDED.bhk_preference,
    budget_min = EXCLUDED.budget_min,
    budget_max = EXCLUDED.budget_max,
    move_in_date = EXCLUDED.move_in_date,
    occupation = EXCLUDED.occupation,
    family_size = EXCLUDED.family_size,
    preferred_locations = EXCLUDED.preferred_locations,
    preferences = EXCLUDED.preferences,
    updated_at = NOW()
  RETURNING id INTO v_tenant_id;

  -- Update staging record
  UPDATE staging_intakes 
  SET status = 'processed', processed_at = NOW()
  WHERE id = staging_id;

  RETURN QUERY SELECT v_tenant_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create function to find matches for tenant
CREATE OR REPLACE FUNCTION find_matches_for_tenant(p_tenant_id UUID)
RETURNS TABLE(
  flat_id UUID,
  match_score INTEGER,
  flat_no TEXT,
  rent NUMERIC,
  bhk_type INTEGER,
  community_name TEXT -- Updated from location
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    f.id,
    CAST(
      (CASE WHEN f.bhk_type = t.bhk_preference THEN 30 ELSE 0 END) +
      (CASE WHEN f.rent BETWEEN t.budget_min AND t.budget_max THEN 40 ELSE 0 END) +
      (CASE WHEN t.preferred_locations IS NULL OR f.community_name = ANY(t.preferred_locations) THEN 30 ELSE 0 END)
      AS INTEGER
    ) as score,
    f.flat_no,
    f.rent,
    f.bhk_type,
    f.community_name -- Updated from location
  FROM flats f
  CROSS JOIN tenants t
  WHERE t.id = p_tenant_id
    AND f.agent_id = t.agent_id
    AND f.bhk_type = t.bhk_preference
    AND f.rent BETWEEN t.budget_min AND t.budget_max
  ORDER BY score DESC
  LIMIT 10;
END;
$$ LANGUAGE plpgsql;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION upsert_flat_from_staging TO service_role;
GRANT EXECUTE ON FUNCTION upsert_tenant_from_staging TO service_role;
GRANT EXECUTE ON FUNCTION find_matches_for_tenant TO authenticated;

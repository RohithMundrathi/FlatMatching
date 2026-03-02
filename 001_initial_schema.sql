-- 001_initial_schema.sql
-- =========================================
-- 1. AGENTS (root)
CREATE TABLE IF NOT EXISTS agents (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email        varchar(255) UNIQUE NOT NULL CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'),
  name         varchar(255) NOT NULL,
  phone        varchar(20) CHECK (phone IS NULL OR phone ~* '^\\+?[0-9]{10,15}$'),
  commission_rate numeric(5,2) DEFAULT 5.00 CHECK (commission_rate BETWEEN 0 AND 100),
  status       text NOT NULL CHECK (status IN ('active','inactive','suspended')),
  metadata     jsonb          DEFAULT '{}'::jsonb,
  created_at   timestamptz    DEFAULT now(),
  updated_at   timestamptz    DEFAULT now(),
  created_by   uuid REFERENCES agents(id) ON DELETE SET NULL
);

-- 2. FLATS
CREATE TABLE IF NOT EXISTS flats (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id   uuid NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  flat_no    varchar(50) NOT NULL,
  bhk_type   int NOT NULL CHECK (bhk_type BETWEEN 1 AND 5),
  rent       numeric(10,2) NOT NULL CHECK (rent > 0),
  sft        int NOT NULL CHECK (sft > 0),
  facing     varchar(20) CHECK (facing IN ('N','S','E','W','NE','NW','SE','SW')),
  location   varchar(255) NOT NULL,
  address    text,
  amenities  text[],
  photos_url text[],
  available  boolean DEFAULT true,
  notes      text,
  metadata   jsonb DEFAULT '{}'::jsonb,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE (agent_id, flat_no)
);

-- 3. TENANTS
CREATE TABLE IF NOT EXISTS tenants (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id   uuid NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  name       varchar(255) NOT NULL,
  phone      varchar(20) CHECK (phone IS NULL OR phone ~* '^\\+?[0-9]{10,15}$'),
  email      varchar(255) CHECK (email IS NULL OR email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'),
  occupation varchar(255),
  bhk_type   int NOT NULL CHECK (bhk_type BETWEEN 1 AND 5),
  budget_min numeric(10,2) NOT NULL CHECK (budget_min > 0),
  budget_max numeric(10,2) NOT NULL CHECK (budget_max >= budget_min),
  sft_min    int NOT NULL CHECK (sft_min >= 0),
  sft_max    int NOT NULL CHECK (sft_max >= sft_min),
  facing     varchar(20),
  preferred_locations text[],
  move_in_date date,
  family_size int CHECK (family_size IS NULL OR family_size > 0),
  pet_friendly boolean DEFAULT false,
  notes      text,
  metadata   jsonb DEFAULT '{}'::jsonb,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- 4. STAGING_INTAKES
CREATE TABLE IF NOT EXISTS staging_intakes (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id     uuid NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  form_type    text NOT NULL CHECK (form_type IN ('flats','tenants')),
  data         jsonb NOT NULL CHECK (data <> '{}'::jsonb),
  received_at  timestamptz DEFAULT now(),
  processed_at timestamptz,
  status       text DEFAULT 'pending' CHECK (status IN ('pending','processed','rejected','invalid')),
  error_message text,
  processed_by uuid REFERENCES agents(id) ON DELETE SET NULL
);

-- 5. MATCH_RESULTS (junction)
CREATE TABLE IF NOT EXISTS match_results (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id    uuid NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  flat_id      uuid NOT NULL REFERENCES flats(id)   ON DELETE CASCADE,
  match_score  numeric(5,2) NOT NULL CHECK (match_score BETWEEN 0 AND 100),
  match_color  text NOT NULL CHECK (match_color IN ('green','yellow','red')),
  breakdown    jsonb DEFAULT '{}'::jsonb,
  calculated_at timestamptz DEFAULT now(),
  expires_at   timestamptz DEFAULT (now() + interval '7 days'),
  UNIQUE (tenant_id, flat_id)
);

-- 6. AUDIT_LOG
CREATE TABLE IF NOT EXISTS audit_log (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  table_name  text NOT NULL,
  record_id   uuid NOT NULL,
  operation   text NOT NULL CHECK (operation IN ('INSERT','UPDATE','DELETE')),
  old_data    jsonb,
  new_data    jsonb,
  changed_by  uuid REFERENCES agents(id) ON DELETE SET NULL,
  changed_at  timestamptz DEFAULT now(),
  ip_address  inet,
  CHECK (
    (operation='INSERT' AND new_data IS NOT NULL) OR
    (operation='UPDATE' AND old_data IS NOT NULL AND new_data IS NOT NULL) OR
    (operation='DELETE' AND old_data IS NOT NULL)
  )
);

-- 7. CONTACT_SUBMISSIONS
CREATE TABLE IF NOT EXISTS contact_submissions (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id      uuid NOT NULL REFERENCES flats(id)   ON DELETE CASCADE,
  tenant_id    uuid NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  agent_id     uuid NOT NULL REFERENCES agents(id)  ON DELETE CASCADE,
  status       text DEFAULT 'pending' CHECK (status IN ('pending','contacted','interested','rejected','deal_closed')),
  submitted_at timestamptz DEFAULT now(),
  contacted_at timestamptz
);

-- 8. TRANSACTIONS
CREATE TABLE IF NOT EXISTS transactions (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id    uuid NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  flat_id     uuid REFERENCES flats(id)   ON DELETE SET NULL,
  tenant_id   uuid REFERENCES tenants(id) ON DELETE SET NULL,
  transaction_type text NOT NULL CHECK (transaction_type IN ('commission','refund','payment','adjustment')),
  amount      numeric(12,2) NOT NULL,
  status      text DEFAULT 'pending' CHECK (status IN ('pending','completed','failed','cancelled')),
  description text,
  created_at  timestamptz DEFAULT now(),
  completed_at timestamptz,
  CHECK (amount > 0 OR transaction_type IN ('refund','adjustment'))
);

-- =========================================
-- INDEXES (FK + query patterns)
CREATE INDEX IF NOT EXISTS idx_agents_email        ON agents(email);
CREATE INDEX IF NOT EXISTS idx_agents_status       ON agents(status);
CREATE INDEX IF NOT EXISTS idx_agents_created_at   ON agents(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_flats_agent         ON flats(agent_id);
CREATE INDEX IF NOT EXISTS idx_flats_available     ON flats(available) WHERE available = true;
CREATE INDEX IF NOT EXISTS idx_flats_bhk_type      ON flats(bhk_type);
CREATE INDEX IF NOT EXISTS idx_flats_rent          ON flats(rent);
CREATE INDEX IF NOT EXISTS idx_flats_location      ON flats(location);
CREATE INDEX IF NOT EXISTS idx_flats_combo         ON flats(location,bhk_type,available);
CREATE INDEX IF NOT EXISTS idx_flats_created_at    ON flats(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_tenants_agent       ON tenants(agent_id);
CREATE INDEX IF NOT EXISTS idx_tenants_bhk_type    ON tenants(bhk_type);
CREATE INDEX IF NOT EXISTS idx_tenants_budget      ON tenants(budget_min,budget_max);
CREATE INDEX IF NOT EXISTS idx_tenants_locations   ON tenants USING gin(preferred_locations);
CREATE INDEX IF NOT EXISTS idx_tenants_combo       ON tenants(bhk_type,budget_min,budget_max,sft_min,sft_max);
CREATE INDEX IF NOT EXISTS idx_tenants_created_at  ON tenants(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_staging_agent       ON staging_intakes(agent_id);
CREATE INDEX IF NOT EXISTS idx_staging_status      ON staging_intakes(status);
CREATE INDEX IF NOT EXISTS idx_staging_form_type   ON staging_intakes(form_type);
CREATE INDEX IF NOT EXISTS idx_staging_received    ON staging_intakes(received_at DESC);
CREATE INDEX IF NOT EXISTS idx_staging_pending     ON staging_intakes(status,received_at DESC) WHERE status='pending';

CREATE INDEX IF NOT EXISTS idx_match_tenant        ON match_results(tenant_id);
CREATE INDEX IF NOT EXISTS idx_match_flat          ON match_results(flat_id);
CREATE INDEX IF NOT EXISTS idx_match_score         ON match_results(match_score DESC);
CREATE INDEX IF NOT EXISTS idx_match_color         ON match_results(match_color);
CREATE INDEX IF NOT EXISTS idx_match_green_yellow  ON match_results(tenant_id,match_color) WHERE match_color IN ('green','yellow');
CREATE INDEX IF NOT EXISTS idx_match_expires       ON match_results(expires_at) WHERE expires_at < now();

CREATE INDEX IF NOT EXISTS idx_audit_table_record  ON audit_log(table_name,record_id);
CREATE INDEX IF NOT EXISTS idx_audit_changed_at    ON audit_log(changed_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_changed_by    ON audit_log(changed_by);
CREATE INDEX IF NOT EXISTS idx_audit_operation     ON audit_log(operation);

-- =========================================
-- AUDIT TRIGGER FUNCTION
CREATE OR REPLACE FUNCTION audit_trigger_func() RETURNS trigger AS $$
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
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Apply triggers
DROP TRIGGER IF EXISTS audit_trigger_agents  ON agents;
DROP TRIGGER IF EXISTS audit_trigger_flats   ON flats;
DROP TRIGGER IF EXISTS audit_trigger_tenants ON tenants;

CREATE TRIGGER audit_trigger_agents  AFTER INSERT OR UPDATE OR DELETE ON agents  FOR EACH ROW EXECUTE FUNCTION audit_trigger_func();
CREATE TRIGGER audit_trigger_flats   AFTER INSERT OR UPDATE OR DELETE ON flats   FOR EACH ROW EXECUTE FUNCTION audit_trigger_func();
CREATE TRIGGER audit_trigger_tenants AFTER INSERT OR UPDATE OR DELETE ON tenants FOR EACH ROW EXECUTE FUNCTION audit_trigger_func();

-- =========================================
-- VIEWS
-- Pre-aggregate dashboard (avoids row multiplication)
CREATE OR REPLACE VIEW vw_agent_dashboard AS
WITH
  flats_agg AS (
    SELECT agent_id,
           COUNT(*) AS total_flats,
           COUNT(*) FILTER (WHERE available) AS available_flats
    FROM flats
    GROUP BY agent_id
  ),
  tenants_agg AS (
    SELECT agent_id, COUNT(*) AS total_tenants
    FROM tenants
    GROUP BY agent_id
  ),
  matches_agg AS (
    SELECT t.agent_id,
           COUNT(DISTINCT mr.id) AS active_matches,
           SUM(CASE WHEN mr.match_color='green'  THEN 1 ELSE 0 END) AS green_matches,
           SUM(CASE WHEN mr.match_color='yellow' THEN 1 ELSE 0 END) AS yellow_matches
    FROM match_results mr
    JOIN tenants t ON t.id = mr.tenant_id
    GROUP BY t.agent_id
  )
SELECT a.id,
       a.name,
       a.email,
       COALESCE(fa.total_flats,0)     AS total_flats,
       COALESCE(fa.available_flats,0) AS available_flats,
       COALESCE(ta.total_tenants,0)   AS total_tenants,
       COALESCE(ma.active_matches,0)  AS active_matches,
       COALESCE(ma.green_matches,0)   AS green_matches,
       COALESCE(ma.yellow_matches,0)  AS yellow_matches
FROM agents a
LEFT JOIN flats_agg   fa ON fa.agent_id = a.id
LEFT JOIN tenants_agg ta ON ta.agent_id = a.id
LEFT JOIN matches_agg ma ON ma.agent_id = a.id
WHERE a.status = 'active';

-- Tenant-to-flat matches view
CREATE OR REPLACE VIEW vw_tenant_matches_detailed AS
SELECT t.id     AS tenant_id,
       t.name   AS tenant_name,
       t.phone,
       t.email,
       f.id     AS flat_id,
       f.flat_no,
       f.bhk_type,
       f.rent,
       f.sft,
       f.location,
       mr.match_score,
       mr.match_color,
       mr.breakdown,
       mr.calculated_at,
       a.name  AS agent_name,
       a.phone AS agent_phone
FROM tenants t
JOIN match_results mr ON t.id = mr.tenant_id
JOIN flats f         ON mr.flat_id = f.id
JOIN agents a        ON f.agent_id = a.id
WHERE mr.match_color IN ('green','yellow')
ORDER BY mr.match_score DESC;

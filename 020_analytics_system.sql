-- 020_analytics_system.sql
-- Analytics System - Deal Tracking & Monthly Analytics

-- Main deal tracking table
CREATE TABLE IF NOT EXISTS deal_closures (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    agent_id UUID NOT NULL,
    
    -- Property/Tenant info (using existing table names)
    property_id UUID REFERENCES flats(id) ON DELETE SET NULL,
    tenant_id UUID REFERENCES tenants(id) ON DELETE SET NULL,
    
    -- Deal details
    bhk_type TEXT NOT NULL,
    furnishing_type TEXT NOT NULL CHECK (furnishing_type IN ('fully', 'semi', 'unfurnished')),
    location TEXT NOT NULL,
    rent_amount DECIMAL(10,2) NOT NULL,
    property_size INTEGER,
    
    -- Deal status
    deal_status TEXT NOT NULL CHECK (deal_status IN ('closed', 'not_closed')),
    deal_type TEXT NOT NULL CHECK (deal_type IN ('property_rented', 'tenant_matched')),
    
    -- Timing
    deal_closed_date DATE NOT NULL,
    deal_month INTEGER NOT NULL,
    deal_year INTEGER NOT NULL,
    recorded_at TIMESTAMPTZ DEFAULT NOW(),
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Monthly analytics summary
CREATE TABLE IF NOT EXISTS monthly_analytics_summary (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    agent_id UUID NOT NULL,
    
    month INTEGER NOT NULL,
    year INTEGER NOT NULL,
    
    total_deals_closed INTEGER DEFAULT 0,
    total_deals_not_closed INTEGER DEFAULT 0,
    total_revenue DECIMAL(12,2) DEFAULT 0,
    avg_rent DECIMAL(10,2) DEFAULT 0,
    
    bhk_1_count INTEGER DEFAULT 0,
    bhk_2_count INTEGER DEFAULT 0,
    bhk_3_count INTEGER DEFAULT 0,
    bhk_4_plus_count INTEGER DEFAULT 0,
    
    fully_furnished_count INTEGER DEFAULT 0,
    semi_furnished_count INTEGER DEFAULT 0,
    unfurnished_count INTEGER DEFAULT 0,
    
    top_bhk_furnishing_combos JSONB,
    top_locations JSONB,
    
    last_updated TIMESTAMPTZ DEFAULT NOW(),
    
    UNIQUE(agent_id, month, year)
);

-- Add deal tracking columns to existing tables
ALTER TABLE flats 
ADD COLUMN IF NOT EXISTS deal_status TEXT DEFAULT 'available' CHECK (deal_status IN ('available', 'closed', 'not_closed')),
ADD COLUMN IF NOT EXISTS deal_closed_date DATE,
ADD COLUMN IF NOT EXISTS deal_closure_id UUID REFERENCES deal_closures(id);

ALTER TABLE tenants 
ADD COLUMN IF NOT EXISTS deal_status TEXT DEFAULT 'searching' CHECK (deal_status IN ('searching', 'closed', 'not_closed')),
ADD COLUMN IF NOT EXISTS deal_closed_date DATE,
ADD COLUMN IF NOT EXISTS deal_closure_id UUID REFERENCES deal_closures(id);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_deal_closures_agent ON deal_closures(agent_id);
CREATE INDEX IF NOT EXISTS idx_deal_closures_date ON deal_closures(deal_closed_date);
CREATE INDEX IF NOT EXISTS idx_deal_closures_month_year ON deal_closures(deal_month, deal_year);
CREATE INDEX IF NOT EXISTS idx_analytics_agent_month ON monthly_analytics_summary(agent_id, month, year);

-- Enable RLS
ALTER TABLE deal_closures ENABLE ROW LEVEL SECURITY;
ALTER TABLE monthly_analytics_summary ENABLE ROW LEVEL SECURITY;

-- RLS Policies for deal_closures
DROP POLICY IF EXISTS "Agents can view own deals" ON deal_closures;
CREATE POLICY "Agents can view own deals"
ON deal_closures FOR SELECT
TO authenticated
USING (agent_id = auth.uid());

DROP POLICY IF EXISTS "Agents can insert own deals" ON deal_closures;
CREATE POLICY "Agents can insert own deals"
ON deal_closures FOR INSERT
TO authenticated
WITH CHECK (agent_id = auth.uid());

DROP POLICY IF EXISTS "Agents can update own deals" ON deal_closures;
CREATE POLICY "Agents can update own deals"
ON deal_closures FOR UPDATE
TO authenticated
USING (agent_id = auth.uid())
WITH CHECK (agent_id = auth.uid());

DROP POLICY IF EXISTS "Agents can delete own deals" ON deal_closures;
CREATE POLICY "Agents can delete own deals"
ON deal_closures FOR DELETE
TO authenticated
USING (agent_id = auth.uid());

-- RLS Policies for monthly_analytics_summary
DROP POLICY IF EXISTS "Agents can view own analytics" ON monthly_analytics_summary;
CREATE POLICY "Agents can view own analytics"
ON monthly_analytics_summary FOR SELECT
TO authenticated
USING (agent_id = auth.uid());

DROP POLICY IF EXISTS "Agents can insert own analytics" ON monthly_analytics_summary;
CREATE POLICY "Agents can insert own analytics"
ON monthly_analytics_summary FOR INSERT
TO authenticated
WITH CHECK (agent_id = auth.uid());

DROP POLICY IF EXISTS "Agents can update own analytics" ON monthly_analytics_summary;
CREATE POLICY "Agents can update own analytics"
ON monthly_analytics_summary FOR UPDATE
TO authenticated
USING (agent_id = auth.uid())
WITH CHECK (agent_id = auth.uid());


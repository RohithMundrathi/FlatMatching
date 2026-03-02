-- 018_public_form_tracking.sql
-- Add tracking columns for public form submissions

-- Add tracking columns to flats table
ALTER TABLE flats 
ADD COLUMN IF NOT EXISTS submitted_via_public_form BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS submitted_at TIMESTAMPTZ;

-- Add tracking columns to tenants table
ALTER TABLE tenants 
ADD COLUMN IF NOT EXISTS submitted_via_public_form BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS submitted_at TIMESTAMPTZ;

-- Create index for filtering public submissions
CREATE INDEX IF NOT EXISTS idx_flats_public_form ON flats(submitted_via_public_form) WHERE submitted_via_public_form = true;
CREATE INDEX IF NOT EXISTS idx_tenants_public_form ON tenants(submitted_via_public_form) WHERE submitted_via_public_form = true;

-- Comment on columns
COMMENT ON COLUMN flats.submitted_via_public_form IS 'True if this property was submitted via public intake form';
COMMENT ON COLUMN flats.submitted_at IS 'Timestamp when the property was submitted via public form';
COMMENT ON COLUMN tenants.submitted_via_public_form IS 'True if this tenant was submitted via public intake form';
COMMENT ON COLUMN tenants.submitted_at IS 'Timestamp when the tenant was submitted via public form';


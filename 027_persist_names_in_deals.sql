-- Add persistent name info to deal_closures
ALTER TABLE deal_closures 
ADD COLUMN IF NOT EXISTS tenant_name TEXT,
ADD COLUMN IF NOT EXISTS property_info TEXT;

COMMENT ON COLUMN deal_closures.tenant_name IS 'Captured tenant name at the time of closing';
COMMENT ON COLUMN deal_closures.property_info IS 'Captured property identifier (flat_no) at the time of closing';

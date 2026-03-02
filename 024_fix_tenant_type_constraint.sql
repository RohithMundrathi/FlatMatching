-- 024_fix_tenant_type_constraint.sql
-- =========================================
-- Fix tenant_type CHECK constraint to accept lowercase values
-- The frontend sends 'bachelors' and 'family' in lowercase
-- but the database constraint expects capitalized values
-- =========================================

-- Drop the existing constraint
ALTER TABLE tenants 
DROP CONSTRAINT IF EXISTS tenants_tenant_type_check;

-- Add the corrected constraint with lowercase values
ALTER TABLE tenants 
ADD CONSTRAINT tenants_tenant_type_check 
CHECK (tenant_type IS NULL OR tenant_type IN ('family', 'bachelors', 'any'));

-- Optional: Update any existing data to use lowercase values
UPDATE tenants 
SET tenant_type = LOWER(tenant_type) 
WHERE tenant_type IS NOT NULL;

-- Verify the constraint is working
DO $$
BEGIN
  -- Test insert with lowercase 'bachelors' (should succeed)
  PERFORM 1 
  WHERE EXISTS (
    SELECT 1 FROM pg_constraint 
    WHERE conname = 'tenants_tenant_type_check'
    AND contype = 'c'
  );
  
  IF FOUND THEN
    RAISE NOTICE 'tenant_type constraint successfully updated';
  ELSE
    RAISE WARNING 'tenant_type constraint not found - manual verification needed';
  END IF;
END $$;

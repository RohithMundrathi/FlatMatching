-- 005_fix_email_validation.sql

-- Drop the incorrect constraint
ALTER TABLE agents DROP CONSTRAINT IF EXISTS agents_email_check;

-- Add corrected email validation constraint
ALTER TABLE agents ADD CONSTRAINT agents_email_check 
CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

-- Also fix phone validation if it has the same issue
ALTER TABLE agents DROP CONSTRAINT IF EXISTS agents_phone_check;
ALTER TABLE agents ADD CONSTRAINT agents_phone_check
CHECK (phone IS NULL OR phone ~ '^\+?[0-9]{10,15}$');

-- Fix tenants table as well
ALTER TABLE tenants DROP CONSTRAINT IF EXISTS tenants_email_check;
ALTER TABLE tenants ADD CONSTRAINT tenants_email_check
CHECK (email IS NULL OR email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

ALTER TABLE tenants DROP CONSTRAINT IF EXISTS tenants_phone_check;
ALTER TABLE tenants ADD CONSTRAINT tenants_phone_check
CHECK (phone IS NULL OR phone ~ '^\+?[0-9]{10,15}$');

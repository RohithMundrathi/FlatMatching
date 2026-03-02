-- =============================================
-- 020_fix_phone_validation.sql
-- Fix phone number validation to allow spaces and common formatting
-- =============================================

-- Step 1: Update phone validation for tenants table
-- =============================================

-- Drop existing constraint
ALTER TABLE tenants DROP CONSTRAINT IF EXISTS tenants_phone_check;

-- Add updated constraint that allows spaces, dashes, and parentheses
-- Validates: optional +, then 10-15 digits (formatting characters allowed but don't count)
ALTER TABLE tenants ADD CONSTRAINT tenants_phone_check
CHECK (
  phone IS NULL OR (
    phone ~ '^\+?[\s0-9\-()]{10,20}$' AND  -- Allow formatting: spaces, dashes, parentheses
    LENGTH(REGEXP_REPLACE(phone, '[^0-9]', '', 'g')) BETWEEN 10 AND 15  -- Must have 10-15 digits
  )
);

-- Step 2: Update phone validation for flats table (if phone column exists)
-- Note: Flats table might use 'phone' column for owner contact
-- =============================================

-- Check if phone column exists and update if it does
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'flats' AND column_name = 'phone'
  ) THEN
    ALTER TABLE flats DROP CONSTRAINT IF EXISTS flats_phone_check;
    
    ALTER TABLE flats ADD CONSTRAINT flats_phone_check
    CHECK (
      phone IS NULL OR (
        phone ~ '^\+?[\s0-9\-()]{10,20}$' AND  -- Allow formatting: spaces, dashes, parentheses
        LENGTH(REGEXP_REPLACE(phone, '[^0-9]', '', 'g')) BETWEEN 10 AND 15  -- Must have 10-15 digits
      )
    );
  END IF;
END $$;

-- Step 3: Update phone validation for agents table
-- =============================================

ALTER TABLE agents DROP CONSTRAINT IF EXISTS agents_phone_check;

ALTER TABLE agents ADD CONSTRAINT agents_phone_check
CHECK (
  phone IS NULL OR (
    phone ~ '^\+?[\s0-9\-()]{10,20}$' AND  -- Allow formatting: spaces, dashes, parentheses
    LENGTH(REGEXP_REPLACE(phone, '[^0-9]', '', 'g')) BETWEEN 10 AND 15  -- Must have 10-15 digits
  )
);

-- Done!
SELECT 'Phone validation constraints updated successfully!' as status;

